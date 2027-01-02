import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('Semitic phonological sound-shift skeletons', () {
    test('normalizes regular Hebrew š ↔ Arabic s and Syriac p ↔ Arabic f shifts', () {
      // Hebrew šəḵīnā ↔ Arabic sakīna (š ↔ s)
      expect(semiticSkeleton('שכינה', SemiticLanguage.hebrew), equals('SKN'));
      expect(semiticSkeleton('سكينة', SemiticLanguage.arabic), equals('SKNT'));
      // Hebrew šālōm ↔ Arabic salām ↔ Syriac šlāmā
      expect(semiticSkeleton('שלום', SemiticLanguage.hebrew), equals('SLM'));
      expect(semiticSkeleton('سلام', SemiticLanguage.arabic), equals('SLM'));
      expect(semiticSkeleton('ܫܠܡܐ', SemiticLanguage.syriac), equals('SLM'));
      // Syriac purqānā ↔ Arabic furqān (p ↔ f)
      expect(semiticSkeleton('ܦܘܪܩܢܐ', SemiticLanguage.syriac), equals('PRQN'));
      expect(semiticSkeleton('فرقان', SemiticLanguage.arabic), equals('PRQN'));
      // Geʿez ḥawāryā
      expect(semiticSkeleton('ሐዋርያ', SemiticLanguage.geez), equals('HWRY'));
    });
  });

  group('Curated comparative lexicon & anti-parallelomania guardrail', () {
    test('aligns distinctive Syriac-Arabic liturgical cognates with low parallelomania risk', () {
      final result = alignSemiticCognates(
        'الْقُرْآنُ وَالْفُرْقَانُ وَالصَّلَاةُ وَالْمَلَكُوتُ',
        SemiticLanguage.arabic,
        'ܩܪܝܢܐ ܘܦܘܪܩܢܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ',
        SemiticLanguage.syriac,
      );
      expect(result.distinctiveCount, greaterThanOrEqualTo(4));
      expect(result.distinctiveScore, greaterThan(0.6));
      expect(result.parallelomaniaRisk, equals('low'));
      final ids = result.matches.map((m) => m.lexiconEntry?.id).whereType<String>().toSet();
      expect(ids, containsAll(['qra-lectionary', 'frq-salvation', 'slw-prayer', 'mlk-kingdom']));
    });

    test('aligns Geʿez-Arabic loanwords (ḥawāryā / māʾədd)', () {
      final result = alignSemiticCognates(
        'الْحَوَارِيُّونَ الْمَائِدَةَ الْإِنْجِيلَ',
        SemiticLanguage.arabic,
        'ሐዋርያት ማእድ ወንጌል',
        SemiticLanguage.geez,
      );
      expect(result.distinctiveCount, equals(3));
      expect(result.parallelomaniaRisk, equals('low'));
    });

    test('flags high parallelomania risk when only ubiquitous monotheistic tropes match', () {
      final result = alignSemiticCognates(
        'اللَّهُ رَبُّ الْيَوْمِ وَالْأَرْضِ',
        SemiticLanguage.arabic,
        'אלהים רב יום ארץ',
        SemiticLanguage.hebrew,
      );
      expect(result.distinctiveCount, equals(0));
      expect(result.commonTropeCount, greaterThanOrEqualTo(3));
      expect(result.distinctiveScore, equals(0.0));
      expect(result.parallelomaniaRisk, equals('high'));
      expect(result.caution.toLowerCase(), contains('parallelomania'));
    });

    test('discovers open-vocabulary phonological cognate outside curated lexicon', () {
      // Hebrew kātab (כתב) ↔ Arabic kataba (كتب) — open-vocabulary skeleton match
      final result = alignSemiticCognates(
        'كُتِبَ مَكْتُوبٌ ذَهَبَ',
        SemiticLanguage.arabic,
        'מכתוב זהב',
        SemiticLanguage.hebrew,
      );
      expect(
        result.matches.any((m) => m.skeleton == 'MKTB' && m.matchKind == 'phonological-skeleton'),
        isTrue,
      );
    });
  });
}
