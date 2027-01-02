import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String language) => PackInfo(
  id: id,
  title: id,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'test · $id',
  source: 'https://example.org/$id',
  references: 'lexicon',
);

Pack _target(String id, String language) {
  final net = Wordnet('''
<LexicalResource>
  <Lexicon id="$id" language="$language">
    <LexicalEntry id="ambiguous">
      <Lemma writtenForm="${language == 'de' ? 'Wesen' : 'entity'}" partOfSpeech="n"/>
      <Sense synset="physical" id="a"/>
      <Sense synset="entity" id="b"/>
    </LexicalEntry>
    <LexicalEntry id="second">
      <Lemma writtenForm="${language == 'de' ? 'Entität' : 'being'}" partOfSpeech="n"/>
      <Sense synset="entity" id="c"/>
    </LexicalEntry>
    <LexicalEntry id="other">
      <Lemma writtenForm="unrelated" partOfSpeech="n"/>
      <Sense synset="physical" id="d"/>
    </LexicalEntry>
    <LexicalEntry id="empty">
      <Lemma writtenForm="proposed" partOfSpeech="n"/>
      <Sense synset="placeholder" id="e"/>
    </LexicalEntry>
    <Synset id="physical" ili="i35546"><Definition>Different sense</Definition></Synset>
    <Synset id="entity" ili="i35545"><Definition>Same sense</Definition></Synset>
    <Synset id="placeholder" ili="in"><Definition>No mapping</Definition></Synset>
  </Lexicon>
</LexicalResource>''');
  return Pack.open(importWordnet(net, _info(id, language)).pack.build());
}

void main() {
  final define = commands.singleWhere((c) => c.name == 'define');
  final oewn = _target('oewn', 'en');
  final odenet = _target('odenet', 'de');
  final arabic = Pack.open(
    importArabicWordNet(
      '00001740-n\tarb:lemma\tشيء\n00001930-n\tarb:lemma\tشيء',
      _info('arabic-wordnet', 'ar'),
    ).pack.build(),
  );

  test('each Arabic sense follows only its exact indexed ILI across installed wordnets', () async {
    final lib = MemoryLibrary([arabic, oewn, odenet]);
    final result = await define(lib, {'word': 'شيء', 'dictionary': 'arabic-wordnet'});
    final rows = (result['entries'] as List).cast<Json>();
    expect(rows, hasLength(2));
    final entity = rows.singleWhere((r) => r['pwn30'] == '00001740-n');
    expect(entity['ili'], 'i35545');
    final links = (entity['wordnetLinks'] as List).cast<Json>();
    expect(links, hasLength(2));
    expect(links.singleWhere((l) => l['language'] == 'en')['lemmas'], ['entity', 'being']);
    expect(links.singleWhere((l) => l['language'] == 'de')['lemmas'], ['Wesen', 'Entität']);
    expect(links.first['refs'], hasLength(2));
    expect(links.first['synset'], 'entity');
    final physical = rows.singleWhere((r) => r['pwn30'] == '00001930-n');
    final otherLinks = (physical['wordnetLinks'] as List).cast<Json>();
    expect(otherLinks.first['lemmas'], contains('unrelated'));
    expect(otherLinks.first['lemmas'], isNot(contains('being')));
    expect(define.show(result), contains('DE · Wesen, Entität'));
    expect(define.show(result), contains('Francis Bond'));
    expect(define.show(result), isNot(contains('proposed')));
    expect(define.show(result), isNot(contains('Different sense')));
  });

  test('Hebrew approximate, unknown and different POS offsets never cross-link', () async {
    final hebrew = Pack.open(
      importHebrewWordNet(
        '00001740-n\theb:lemma\tדבר\n00001930-n\theb:lemma\t!דבר\n'
        '00001740-v\theb:lemma\tדבר\n99999999-n\theb:lemma\tדבר',
        _info('hebrew-wordnet', 'he'),
      ).pack.build(),
    );
    final result = await define(MemoryLibrary([hebrew, oewn]), {'word': 'דבר', 'language': 'he'});
    final rows = (result['entries'] as List).cast<Json>();
    expect(rows, hasLength(4));
    expect(rows.where((r) => r.containsKey('wordnetLinks')).single['ili'], 'i35545');
    expect(rows.where((r) => r['ili'] == 'i21778'), hasLength(1));
    expect(rows.where((r) => r['ili'] == 'i35546'), isEmpty);
  });

  test('legacy Arabic articles use only the exact final importer line', () async {
    final old = PackBuilder(_info('arabic-wordnet', 'ar'))
      ..passage('شيء')
      ..token('شيء', after: '\n', layers: const {'lemma': 'شيء'})
      ..token('Princeton WordNet 3.0 synset: 00001740-n', after: '\n');
    final pack = Pack.open(old.build());
    final result = await define(MemoryLibrary([pack, odenet]), {'word': 'شيء', 'language': 'ar'});
    final row = (result['entries'] as List).single as Json;
    expect((row['wordnetLinks'] as List).cast<Json>().single['dictionary'], 'odenet');
    final alone = await define(MemoryLibrary([pack]), {'word': 'شيء', 'language': 'ar'});
    expect((alone['entries'] as List).cast<Json>().single['wordnetLinks'], isNull);
  });

  test(
    'WN-LMF entries link bidirectionally to OMW and additional installed WordNets without self-links',
    () async {
      final hebrew = Pack.open(
        importHebrewWordNet(
          '00001740-n\theb:lemma\tדבר\n00001930-n\theb:lemma\t!דבר',
          _info('hebrew-wordnet', 'he'),
        ).pack.build(),
      );
      final french = _target('french-wordnet', 'fr');
      final lib = MemoryLibrary([oewn, odenet, french, arabic, hebrew]);

      // 1. Starting from OEWN ("entity") links to OdeNet, French WordNet, Arabic, and exact Hebrew only.
      final fromEn = await define(lib, {'word': 'entity', 'dictionary': 'oewn'});
      final enRow = (fromEn['entries'] as List).cast<Json>().single;
      final enLinks = (enRow['wordnetLinks'] as List).cast<Json>();
      expect(enLinks.any((l) => l['dictionary'] == 'oewn'), isFalse);
      expect(enLinks.where((l) => l['dictionary'] == 'french-wordnet'), isNotEmpty);
      expect(enLinks.where((l) => l['dictionary'] == 'odenet'), isNotEmpty);
      final arLink = enLinks.singleWhere(
        (l) => l['dictionary'] == 'arabic-wordnet' && l['ili'] == 'i35545',
      );
      expect(arLink['lemmas'], ['شيء']);
      final heLinks = enLinks.where((l) => l['dictionary'] == 'hebrew-wordnet').toList();
      // Exact 00001740-n (i35545) links; approximate !דבר (00001930-n / i35546) must NOT link.
      expect(heLinks, hasLength(1));
      expect(heLinks.single['ili'], 'i35545');
      expect(heLinks.single['lemmas'], ['דבר']);

      // 2. Arabic <-> Hebrew and French WordNet cross-link directly via CILI.
      final fromAr = await define(lib, {'word': 'شيء', 'dictionary': 'arabic-wordnet'});
      final arEntity = (fromAr['entries'] as List).cast<Json>().singleWhere(
        (r) => r['pwn30'] == '00001740-n',
      );
      final arLinks = (arEntity['wordnetLinks'] as List).cast<Json>();
      expect(arLinks.any((l) => l['dictionary'] == 'arabic-wordnet'), isFalse);
      expect(arLinks.singleWhere((l) => l['dictionary'] == 'hebrew-wordnet')['lemmas'], ['דבר']);
      expect(arLinks.singleWhere((l) => l['dictionary'] == 'french-wordnet')['lemmas'], isNotEmpty);
    },
  );
}
