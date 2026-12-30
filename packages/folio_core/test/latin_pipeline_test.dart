import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('diacritic changes use UTF-16 offsets and only substitute vowels', () {
    const lead = '🌍 «';
    final edits = latinQuantityChanges(
      'Creavit',
      latinReadings('Creavit'),
      (start, end, text) => (start, end, text),
      offset: lead.length,
    ).toList();
    expect(edits, [(7, 8, 'ā')]);
    expect(
      latinQuantityChanges('Creāvit', latinReadings('Creāvit'), (a, b, c) => (a, b, c)),
      isEmpty,
    );
  });

  test('rare forms are a fallback and keep productive endings', () {
    for (final w in ['abaculus', 'abaculum', 'abaculumque']) {
      expect(latinReadings(w, includeRare: false), isEmpty, reason: w);
      expect(latinReadings(w).map((r) => r.lemma), contains('abaculus'), reason: w);
    }
    for (final w in ['creavit', 'vis', 'puella', 'Dixitque', 'sum', 'Romae']) {
      expect(latinReadings(w), latinReadings(w, includeRare: false), reason: w);
    }
  });
  test('unattested endings never enter dictionary readings', () {
    expect(latinReadings('reformulizaverunt'), isEmpty);
    final proposed = latinHypotheses('reformulizaverunt').single;
    expect(proposed.variant, isNull);
    expect(proposed.support, greaterThan(100));
    expect(proposed.reading.lemma, 'reformulizo');
    expect(proposed.reading.features, contains('Person=3|Number=Plur'));
    expect(latinHypotheses('creavit'), isEmpty);
    expect(latinHypotheses('12345avit'), isEmpty);
    expect(latinHypotheses('reformulizationibus').length, 2);
  });
  test('preposition and address cues transfer beyond the original names', () {
    List<LatinReading> lookup(String previous, String surface, {String after = ' '}) {
      final b =
          PackBuilder(
              PackInfo(
                id: 'sample',
                title: 'sample',
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'test',
                source: 'test',
              ),
            )
            ..passage('1')
            ..token(previous, after: after)
            ..token(surface);
      final ranked = latinReadingsAt(Pack.open(b.build()), 1);
      expect(ranked, unorderedEquals(latinReadings(surface)));
      return ranked;
    }

    expect(lookup('cum', 'puella').first.features, contains('Case=Abl'));
    expect(lookup('cum', 'puella', after: '. '), latinReadings('puella'));
    expect(lookup('ab', 'Roma').first.features, contains('Case=Abl'));
    expect(lookup('Vade', 'Roma', after: ', ').first.features, contains('Case=Voc'));
  });
  test('quantity suggestions cannot change source spelling or override a choice', () {
    final forms = latinReadings('Legimus');
    final perfect = forms.firstWhere((r) => r.features.contains('Tense=Perf'));
    expect(latinQuantityPrediction('Legimus', forms, choice: perfect), 'Lēgimus');
    expect(latinQuantityConsensus('Legimus', forms), 'Legimus');
    for (final word in ['Cæsar', 'creavit', 'legimus', 'lūx', 'aqua', 'rēgīna', 'Juda', 'Ø']) {
      expect(fold(latinQuantityPrediction(word, latinReadings(word)), 'la'), fold(word, 'la'));
    }
  });
}
