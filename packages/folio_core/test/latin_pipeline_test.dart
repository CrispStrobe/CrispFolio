import 'package:crisp_language/classical.dart' show analyzeLatin;
import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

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

  test('NFD combining marks on vowels are never overwritten or double-macronized', () {
    final ablativeVita = latinReadings('vita').firstWhere((r) => r.features.contains('Case=Abl'));
    // Precomposed and decomposed marks on the final vowel must stay untouched,
    // while bare vowels in the same word remain eligible.
    expect(latinQuantityForm('vita\u0304', ablativeVita), 'vīta\u0304');
    expect(latinQuantityForm('vita\u0301', ablativeVita), 'vīta\u0301');
    expect(latinQuantityForm('vita\u0306', ablativeVita), 'vīta\u0306');
    expect(
      latinQuantityChanges(
        'vita\u0304',
        [ablativeVita],
        (s, e, t) => (s, e, t),
        choice: ablativeVita,
      ).toList(),
      [(1, 2, 'ī')],
    );
    expect(
      latinQuantityChanges('a\u0304', latinReadings('a'), (s, e, t) => (s, e, t)).toList(),
      isEmpty,
    );
    expect(
      latinQuantityChanges('a\u0301', latinReadings('a'), (s, e, t) => (s, e, t)).toList(),
      isEmpty,
    );
  });

  test(
    'latinQuantityChanges and crisp_language edits satisfy crisp_diacritics latinMarkChanges contract',
    () {
      const bases = 'aeiouyAEIOUY';
      const macrons = 'āēīōūȳĀĒĪŌŪȲ';
      final combining = RegExp(r'\p{M}', unicode: true);

      String applyAndVerify(
        String text,
        Iterable<({int start, int end, String replacement})> edits,
      ) {
        var limit = 0;
        final out = StringBuffer();
        final inverse = <({int start, int end, String replacement})>[];
        for (final e in edits) {
          expect(e.start, greaterThanOrEqualTo(limit));
          expect(e.end, e.start + 1);
          expect(e.end, lessThanOrEqualTo(text.length));
          final idx = bases.indexOf(text[e.start]);
          expect(idx, greaterThanOrEqualTo(0), reason: 'Non-vowel at ${e.start} in "$text"');
          expect(macrons[idx], e.replacement);
          if (e.end < text.length) {
            expect(
              combining.matchAsPrefix(text, e.end),
              isNull,
              reason: 'Combining mark after ${e.start} in "$text"',
            );
          }
          out
            ..write(text.substring(limit, e.start))
            ..write(e.replacement);
          inverse.add((start: e.start, end: e.end, replacement: text[e.start]));
          limit = e.end;
        }
        out.write(text.substring(limit));
        final marked = out.toString();
        // Exact reversal must restore the original text.
        var revAt = 0;
        final restored = StringBuffer();
        for (final e in inverse) {
          restored
            ..write(marked.substring(revAt, e.start))
            ..write(e.replacement);
          revAt = e.end;
        }
        restored.write(marked.substring(revAt));
        expect(restored.toString(), text);
        return marked;
      }

      for (final word in [
        'Creavit',
        'vita\u0304',
        'vita\u0301',
        'regina',
        'Legimus',
        'Cæsar',
        'lūx',
      ]) {
        for (final predict in [false, true]) {
          const prefix = '📜 ';
          final full = '$prefix$word';
          final edits = latinQuantityChanges(
            word,
            latinReadings(word),
            (start, end, replacement) => (start: start, end: end, replacement: replacement),
            offset: prefix.length,
            predict: predict,
          );
          applyAndVerify(full, edits);
        }
      }

      const sentence = '📜 In principio creavit Deus caelum et terram, vitā et a\u0301.';
      final analysis = analyzeLatin(sentence);
      for (final predict in [false, true]) {
        final edits = analysis.changes(predict: predict);
        final marked = applyAndVerify(sentence, edits);
        expect(marked, analysis.preview(predict: predict));
      }
    },
  );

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
