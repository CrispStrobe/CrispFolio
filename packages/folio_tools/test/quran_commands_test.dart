import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

class _MemLibrary implements Library {
  _MemLibrary(List<Pack> packs)
    : _byId = {for (final p in packs) p.info.id: p},
      packs = [for (final p in packs) p.info];

  final Map<String, Pack> _byId;
  @override
  final List<PackInfo> packs;

  @override
  Future<Pack> open(String id) async => _byId[id]!;
}

Pack _miniQuran() {
  final b = PackBuilder(
    PackInfo(
      id: 'quran-ar-test',
      title: 'القرآن الكريم',
      language: 'ar',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test://quran',
      references: 'plain',
    ),
  );
  for (final s in suras) {
    for (var v = 1; v <= s.verses; v++) {
      b.passage('${s.number}.$v');
      if (s.number == 1 && v == 1) {
        b
          ..token('بِسْمِ')
          ..token('ٱللَّهِ')
          ..token('ٱلرَّحْمَٰنِ')
          ..token('ٱلرَّحِيمِ');
      } else {
        b.token('كلمة');
      }
    }
  }
  return Pack.open(b.build());
}

Pack _miniTafsir() {
  final b = PackBuilder(
    PackInfo(
      id: 'tafsir.al-tabari.test.ar',
      title: 'Ǧāmiʿ al-bayān',
      author: 'al-Ṭabarī',
      edition: '10th c. · Tradition · Tafsir Center',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Tafsir Center',
      source: 'https://tafsir.net',
      references: 'tafsir',
    ),
  );
  b
    ..passage('1.1')
    ..token('حدثنا')
    ..token('ابن')
    ..token('عباس')
    ..token('﴿بسم الله﴾');
  return Pack.open(b.build());
}

Command _cmd(String name) => commands.singleWhere((c) => c.name == name);

void main() {
  test('quran command resolves verses, rasm, weak roots, and presets', () async {
    final lib = _MemLibrary([_miniQuran(), _miniTafsir()]);
    final res = await _cmd('quran').call(lib, {
      'ref': '1:1',
      'rasm': 'yes',
      'roots': 'yes',
      'presets': 'yes',
    });
    final passages = (res['passages'] as List).cast<Map<String, Object?>>();
    expect(passages, hasLength(1));
    expect(passages.single['ref'], '1.1');
    expect(passages.single['rasm'], isNotEmpty);
    expect((passages.single['weakRootEstimates'] as List), isNotEmpty);
    expect((res['localPresets'] as List), isNotEmpty);
    expect((res['editionRegistry'] as List), isNotEmpty);
  });

  test('tafsir command filters by tradition/century and extracts authorities', () async {
    final lib = _MemLibrary([_miniQuran(), _miniTafsir()]);
    final res = await _cmd('tafsir').call(lib, {
      'ref': '1:1',
      'century': 10,
      'tradition': 'Tradition',
      'analyze': 'yes',
    });
    expect(res['count'], 1);
    final c = (res['commentaries'] as List).single as Map<String, Object?>;
    final entry = (c['entries'] as List).single as Map<String, Object?>;
    final analysis = entry['analysis'] as Map<String, Object?>;
    expect(analysis['authorities'], contains('Ibn ʿAbbās'));
    expect(analysis['reportVerbs'], contains('حدثنا'));
  });

  test('qiraat command parses TSV apparatus, computes agreement matrix and TEI', () async {
    final lib = _MemLibrary(const []);
    final res = await _cmd('qiraat').call(lib, {
      'apparatus': 'ref\tbase\tvariant\twitnesses\n1:4\tمَالِكِ\tمَلِكِ\tnafi,hamza\n',
      'readers': 'yes',
      'agreement': 'yes',
      'format': 'tei',
    });
    expect(res['variantCount'], 1);
    expect((res['readers'] as List).length, greaterThanOrEqualTo(14));
    expect(res['tei'], contains('<listApp type="qiraat">'));
    expect((res['agreement'] as Map)['nafi'], isNotNull);
  });

  test('quran-witnesses and quran-parallels commands work offline', () async {
    final lib = _MemLibrary(const []);
    final w = await _cmd('quran-witnesses').call(lib, {
      'url': 'https://gallica.bnf.fr/ark:/12148/btv1b8415207g',
      'year_ce': 700,
    });
    expect((w['resolved'] as Map)['scopedId'], 'gallica:btv1b8415207g');
    expect((w['ceConversion'] as Map)['ahApprox'], isA<int>());

    final p = await _cmd('quran-parallels').call(lib, {
      'ref': '5:32',
      'tradition': 'rabbinic',
      'format': 'markdown',
    });
    expect(p['count'], 1);
    expect(_cmd('quran-parallels').show(p), contains('Sanhedrin'));
  });

  test('mutashabihat, tajwid, isnad, and 10-stage quran-research pipeline work offline', () async {
    final lib = _MemLibrary([_miniQuran(), _miniTafsir()]);
    final tj = await _cmd('tajwid').call(lib, {'arabic': 'إِنَّ مِنْ بَعْدِ ٱلشَّمْسُ'});
    expect((tj['count'] as int), greaterThanOrEqualTo(3));

    final isn = await _cmd('isnad').call(lib, {
      'arabic': 'حدثنا وكيع عن سفيان عن مجاهد عن ابن عباس في قوله',
      'from': 'وكيع',
      'to': 'ابن عباس',
      'format': 'graphml',
    });
    expect(isn['chainsCount'], 1);
    expect(isn['shortestPath'], ['وكيع', 'سفيان', 'مجاهد', 'ابن عباس']);
    expect(isn['graphml'], contains('<graphml'));

    final dossier = await _cmd('quran-research').call(lib, {'ref': '1:1', 'format': 'markdown'});
    expect(dossier['readOnly'], isTrue);
    final stages = dossier['stages'] as Map<String, Object?>;
    expect(stages.keys, hasLength(10));
    final md = _cmd('quran-research').show(dossier);
    expect(md, contains('# Audited Quranic Research Dossier · Q 1:1'));
    expect(md, contains('## Adversarial Verification Audit'));
  });
}
