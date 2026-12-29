import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'en',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

const source = '1\ten\tHello there\n2\ten\tGoodbye\n3\ten\tUnlinked\n';
const translation = '10\tde\tHallo\n11\tde\tAuf Wiedersehen\n';
const links = '10\t1\n11\t2\n99\t3\n';

ImportResult imported({int limit = 20000}) => importTatoeba(
  info(),
  source: source,
  translation: translation,
  links: links,
  sourceLanguage: 'en',
  translationLanguage: 'de',
  limit: limit,
);

void main() {
  test('Arabic examples are optional downloads from a pinned, credited snapshot', () {
    for (final language in ['en', 'de']) {
      final id = 'tatoeba-ar-$language';
      final entry = entryOf(id);
      final info = entry.info();
      expect(entry.canBuild, isFalse);
      expect(entry.made!.host, 'huggingface.co');
      expect(entry.made!.pathSegments, [
        'datasets',
        'cstr',
        'crispfolio-sources',
        'resolve',
        matches(RegExp(r'^[0-9a-f]{40}$')),
        'packs',
        '$id.folio.gz',
      ]);
      expect(info.language, 'ar');
      expect(info.revision, '2026-12-26');
      expect(info.licence.id, 'CC-BY-2.0-FR');
      expect(info.licence.distribution, Distribution.download);
      expect(info.attribution, contains('CC0'));
    }
  });

  test('linked sentences become two passages each', () {
    final r = imported();
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['1.en', '1.de', '2.en', '2.de']);
    expect(p.passageText(0), 'Hello there');
    expect(p.passageText(1), 'Hallo');
    expect(r.warnings, {'link to a sentence that is not in the files': 1});
  });

  test('the columns may come in either order', () {
    final r = importTatoeba(
      info(),
      source: source,
      translation: translation,
      links: '1\t10\n',
      sourceLanguage: 'en',
      translationLanguage: 'de',
    );
    expect(Pack.open(r.pack.build()).passageText(0), 'Hello there');
  });

  test('the limit stops the reading', () {
    final r = imported(limit: 1);
    final p = Pack.open(r.pack.build());
    expect(p.passageCount, 2);
    expect([p.refs[0], p.refs[1]], ['1.en', '1.de']);
  });

  test('preserves both sentence IDs, contributor credits and per-sentence licences', () {
    const detailedEn =
        '101\teng\tPeace be upon you.\talice\t2020-01-02 03:04:05\t2020-01-02 03:04:05\n'
        '102\teng\tGood morning.\t\\N\t2021-05-06 07:08:09\t\\N\n';
    const detailedDe =
        '201\tdeu\tFriede sei mit dir.\tbob\t2020-01-03 04:05:06\t2020-01-03 04:05:06\n'
        '202\tdeu\tFriede sei mit euch.\tcarol\t2020-02-01 00:00:00\t2020-02-01 00:00:00\n'
        '203\tdeu\tGuten Morgen.\tdave\t2021-05-07 08:09:10\t2021-05-07 08:09:10\n';
    const pairLinks = '101\t201\n201\t101\n101\t202\n102\t203\n';
    final cc0 = parseTatoebaCc0Ids('102\teng\tGood morning.\n202\tdeu\tFriede sei mit euch.\n');

    final packInfo = PackInfo(
      id: 'tatoeba-attributed',
      title: 'Tatoeba Attributed',
      language: 'en',
      licence: Licence.parse('CC-BY-2.0-FR'),
      attribution: 'Tatoeba contributors',
      source: 'https://tatoeba.org',
    );
    final r = importTatoeba(
      packInfo,
      source: detailedEn,
      translation: detailedDe,
      links: pairLinks,
      sourceLanguage: 'en',
      translationLanguage: 'de',
      cc0SentenceIds: cc0,
      requireAttribution: true,
    );
    final p = Pack.open(r.pack.build());
    // Duplicate symmetrical link (101->201 and 201->101) is emitted once.
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
      ['101.en', '101.de', '101.de~2', '102.en', '102.de'],
    );
    final byPassage = {
      for (final a in p.annotations.where((a) => a.type == 'tatoeba'))
        p.refs[p.passageOf(a.start)]: a.data,
    };
    expect(byPassage['101.en'], {
      'id': '101',
      'language': 'en',
      'role': 'source',
      'links': '201 202',
      'source_language': 'eng',
      'author': 'alice',
      'licence': 'CC-BY-2.0-FR',
      'created': '2020-01-02 03:04:05',
      'modified': '2020-01-02 03:04:05',
    });
    expect(byPassage['101.de'], {
      'id': '201',
      'source_id': '101',
      'language': 'de',
      'role': 'translation',
      'source_language': 'deu',
      'author': 'bob',
      'licence': 'CC-BY-2.0-FR',
      'created': '2020-01-03 04:05:06',
      'modified': '2020-01-03 04:05:06',
    });
    expect(byPassage['101.de~2']!['id'], '202');
    expect(byPassage['101.de~2']!['source_id'], '101');
    expect(byPassage['101.de~2']!['author'], 'carol');
    expect(byPassage['101.de~2']!['licence'], 'CC0-1.0');
    // Sentence 102 has \N author, allowed under requireAttribution because it is CC0.
    expect(byPassage['102.en']!.containsKey('author'), isFalse);
    expect(byPassage['102.en']!['licence'], 'CC0-1.0');
    expect(byPassage['102.de']!['id'], '203');
    expect(byPassage['102.de']!['author'], 'dave');
    expect(byPassage['102.de']!['licence'], 'CC-BY-2.0-FR');
  });

  test('fails closed on disallowed licences and missing non-CC0 attribution', () {
    const ar =
        '501\tara\tالسلام عليكم\tlayla\t2023-01-01 00:00:00\t2023-01-01 00:00:00\tCC-BY-2.0-FR\n'
        '502\tara\tصباح الخير\t\\N\t2023-01-02 00:00:00\t2023-01-02 00:00:00\tCC-BY-2.0-FR\n'
        '503\tara\tمساء الخير\tzayd\t2023-01-03 00:00:00\t2023-01-03 00:00:00\tCC-BY-NC-4.0\n';
    const en =
        '601\teng\tPeace be upon you.\tnadia\t2023-01-01 00:00:00\t2023-01-01 00:00:00\tCC0-1.0\n'
        '602\teng\tGood morning.\tomar\t2023-01-02 00:00:00\t2023-01-02 00:00:00\tCC-BY-2.0-FR\n'
        '603\teng\tGood evening.\tsara\t2023-01-03 00:00:00\t2023-01-03 00:00:00\tCC0-1.0\n';
    const pairLinks = '501\t601\n502\t602\n503\t603\n';

    final r = importTatoeba(
      info(),
      source: ar,
      translation: en,
      links: pairLinks,
      sourceLanguage: 'ar',
      translationLanguage: 'en',
      allowedLicences: const {'CC0-1.0', 'CC-BY-2.0-FR'},
      requireAttribution: true,
    );
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['501.ar', '501.en']);
    expect(r.warnings, {
      'sentence missing contributor attribution': 1,
      'sentence licence outside allowed list': 1,
    });
    final ann = p.annotations.where((a) => a.type == 'tatoeba').toList();
    expect(ann, hasLength(2));
    expect(ann[0].data['id'], '501');
    expect(ann[0].data['author'], 'layla');
    expect(ann[0].data['licence'], 'CC-BY-2.0-FR');
    expect(ann[1].data['id'], '601');
    expect(ann[1].data['source_id'], '501');
    expect(ann[1].data['author'], 'nadia');
    expect(ann[1].data['licence'], 'CC0-1.0');
  });
}
