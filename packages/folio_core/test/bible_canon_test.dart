import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _biblePack(String id, List<String> refs, {List<String> notes = const []}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Title $id',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'bible',
      notes: notes,
    ),
  );
  for (final ref in refs) {
    b.passage(ref);
    b.token('word');
  }
  return Pack.open(b.build());
}

void main() {
  group('BIB-07: biblical canon and tradition metadata', () {
    test('defines accurate canonical book orders and sections across traditions', () {
      expect(canonBookOrder(BibleCanon.tanakh), hasLength(39));
      expect(canonBookOrder(BibleCanon.tanakh).last, '2CH');
      expect(canonBookOrder(BibleCanon.protestant), hasLength(66));
      expect(canonBookOrder(BibleCanon.catholic), hasLength(73));
      expect(canonBookOrder(BibleCanon.orthodox).length, greaterThan(73));
      expect(canonBookOrder(BibleCanon.syriacPeshitta), isNot(contains('REV')));

      expect(bibleSectionOf('GEN', canon: BibleCanon.tanakh), BibleSection.torah);
      expect(bibleSectionOf('JOS', canon: BibleCanon.tanakh), BibleSection.neviim);
      expect(bibleSectionOf('2CH', canon: BibleCanon.tanakh), BibleSection.ketuvim);
      expect(bibleSectionOf('2CH', canon: BibleCanon.protestant), BibleSection.historical);
      expect(bibleSectionOf('SIR'), BibleSection.deuterocanon);
      expect(bibleSectionOf('3MA'), BibleSection.orthodoxAnagignoskomena);
      expect(bibleSectionOf('ROM'), BibleSection.paulineEpistles);
      expect(bibleSectionOf('REV'), BibleSection.apocalypse);
    });

    test('classifies Tanakh, Protestant, Catholic, Orthodox, and Peshitta editions', () {
      final wlc = classifyBibleBooks(hebrewBibleOrder, editionId: 'wlc');
      expect(wlc.primaryCanon, BibleCanon.tanakh);
      expect(wlc.hasOldTestament, isTrue);
      expect(wlc.hasNewTestament, isFalse);
      expect(wlc.missingFor(BibleCanon.tanakh), isEmpty);
      expect(wlc.psalmNumbering, PsalmNumberingTradition.hebrewMasoretic);

      final kjv = classifyBibleBooks(canonBookOrder(BibleCanon.protestant), editionId: 'kjv');
      expect(kjv.primaryCanon, BibleCanon.protestant);
      expect(kjv.hasDeuterocanon, isFalse);
      expect(kjv.missingFor(BibleCanon.catholic), containsAll(deuterocanonicalBooks));

      final vulg = classifyBibleBooks(canonBookOrder(BibleCanon.catholic), editionId: 'vulgata');
      expect(vulg.primaryCanon, BibleCanon.catholic);
      expect(vulg.hasDeuterocanon, isTrue);
      expect(vulg.psalmNumbering, PsalmNumberingTradition.septuagintVulgate);

      final lxx = classifyBibleBooks([
        ...hebrewBibleOrder,
        'TOB',
        '3MA',
        'ODA',
      ], editionId: 'lxx-swete');
      expect(lxx.primaryCanon, BibleCanon.orthodox);
      expect(lxx.hasOrthodoxExtras, isTrue);
      expect(lxx.psalmNumbering, PsalmNumberingTradition.septuagintVulgate);

      final peshitta = classifyBibleBooks(peshittaNtOrder, editionId: 'peshitta-nt');
      expect(peshitta.primaryCanon, BibleCanon.syriacPeshitta);
      expect(peshitta.orderedBooks(BibleCanon.syriacPeshitta).first, 'MAT');
    });

    test('detects Septuagint/Vulgate Psalm 9+10 merge and Psalm 151 directly from pack refs', () {
      final mergedPsalter = _biblePack('custom-psalter', ['PSA.9.1', 'PSA.9.38', 'PSA.151.1']);
      final profile = classifyBiblePack(mergedPsalter);
      expect(profile.psalmNumbering, PsalmNumberingTradition.septuagintVulgate);
      expect(profile.hasOrthodoxExtras, isTrue);
      expect(profile.books, contains('PS2'));
      expect(profile.orderedBooks(BibleCanon.tanakh), ['PSA', 'PS2']);
      expect(profile.toJson()['psalmNumbering'], 'septuagintVulgate');
    });
  });
}
