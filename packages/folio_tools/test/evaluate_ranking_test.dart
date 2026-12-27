import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/benchmark_metre.dart' show scheme;
import '../tool/evaluate_ranking.dart';

void main() {
  test('a learned vote cannot bypass the mixed screen', () {
    // Hypotactic, Sermones 1, source row 898.
    const line = 'si me amas inquit paulum hic ades inteream si';
    const hints = {'me': 'mē', 'ades': 'ădes'};
    final before = scanLatinHexameter(line, mixedText: true);
    expect(before.resolved, isFalse);
    final after = scanLatinHexameter(line, mixedText: true, quantityHints: hints, ref: 'Hor');
    expect(after.ref, 'Hor');
    expect(after.resolved, isFalse);
    expect(after.unresolvedReason, before.unresolvedReason);
  });

  test('learned quantities rank unmarked words without overriding written lengths', () {
    // Hypotactic, Thebaid 1.12. See docs/HEXAMETER.md.
    const line = 'quod saevae Iunonis opus cui sumpserit arcus';
    const hints = {'iunonis': 'iūnōnĭs', 'opus': 'ŏpŭs'};
    String? read(String text, Map<String, String> words) =>
        scheme(scanLatinHexameter(text, quantityHints: words));
    expect(read(line, {}), 'SDSSD');
    expect(read(line, hints), 'SSDSD');
    expect(read(line, {'iunonis': 'iūnōnĭ', 'opus': 'ŏpŭm'}), 'SDSSD');
    final marked = line.replaceFirst('Iunonis opus', 'Iūnōnĭs ŏpŭs');
    expect(read(marked, {}), 'SSDSD');
    expect(read(marked, {'iunonis': 'iŭnŏnīs', 'opus': 'ōpūs'}), 'SSDSD');
  });

  test('training counts use only validated five-foot patterns', () {
    expect(frequencies(['{"scheme":"DSDDD"}', '{"scheme":"DSDDD"}']), {'DSDDD': 2});
    expect(() => frequencies([]), throwsFormatException);
    expect(() => frequencies(['{"scheme":"DSXDD"}']), throwsFormatException);
  });

  // Hypotactic, Posthomerica 1.36 and Eclogues row 665. See docs/HEXAMETER.md.
  test('frequency can resolve an exact tie in either direction', () {
    for (final mixed in [false, true]) {
      const greek = 'ἀλλ ἄρα πασάων μέγ ὑπείρεχε Πενθεσίλεια';
      const latin = 'Me puto vicinus Stimichon me proximus Aegon';
      expect(scheme(scanGreekHexameter(greek, mixedText: mixed)), 'SDDDD');
      expect(
        scheme(scanGreekHexameter(greek, mixedText: mixed, schemePrior: {'DSDDD': 1})),
        'DSDDD',
      );
      expect(scheme(scanLatinHexameter(latin, mixedText: mixed)), 'SDDSD');
      expect(
        scheme(scanLatinHexameter(latin, mixedText: mixed, schemePrior: {'DSDSD': 1})),
        'DSDSD',
      );
      expect(
        scheme(scanLatinHexameter(latin, mixedText: mixed, schemePrior: {'DSDSD': 1, 'SDDSD': 1})),
        'SDDSD',
      );
    }
  });

  test('independent quantity evidence outranks frequent schemes', () {
    // Hypotactic, Punica 1 and Calpurnius. See docs/HEXAMETER.md.
    for (final (text, gold, rival) in [
      ('a Belo numerabat avos namque orba marito', 'SDDSD', 'DDSSD'),
      ('tertia qui tulerit sublimis opima Tonanti', 'DDSDD', 'DDDSD'),
      ('frangere equum et famam letalis amare lacerti', 'DSSDD', 'DSDSD'),
      ('Non minus arte mea mutabilis induit arbos', 'DDSDD', 'DDDSD'),
      ('tu quoque mutata seu Iuppiter ipse figura', 'DSSDD', 'DDSSD'),
      ('et sucos adhibere novos ne torrida nimbis', 'SDDSD', 'DDSSD'),
      ('scit frenos et ferre iugum sequiturque vocantem', 'SSDDD', 'DSSDD'),
      ('adspicis ut fruticat late caput utque sub ipsis', 'DDSDD', 'DDDSD'),
      ('spectavi vitulos et equorum nomine dictum', 'SDDSD', 'DSDSD'),
    ]) {
      for (final mixed in [false, true]) {
        final reading = scanLatinHexameter(text, mixedText: mixed, schemePrior: {rival: 10000});
        expect(scheme(reading), gold, reason: text);
      }
    }
  });

  test('late permits both an adverb and a verb', () {
    for (final (text, gold) in [
      ('rege late positamque procul fortuna mariti', 'DDDSD'),
      ('post clipeumque late et mecum contende sub illo', 'DDSSD'),
    ]) {
      expect(scheme(scanLatinHexameter(text, mixedText: true)), gold);
    }
  });

  test('even an extreme frequency cannot force an impossible pattern', () {
    const prior = {'DDDDD': 1000000};
    expect(
      scheme(scanLatinHexameter(List.filled(12, 'mā').join(' '), schemePrior: prior)),
      'SSSSS',
    );
    expect(scanGreekHexameter('μῆνιν', schemePrior: prior).resolved, isFalse);
  });
}
