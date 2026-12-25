import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  test('evaluateAlignment computes exact Precision, Recall, F1, and AER', () {
    final gold = [
      const GoldSentence(
        ref: '1',
        source: 'a b c',
        target: 'x y z',
        sure: {(0, 0), (1, 1)},
        possible: {(2, 2)},
      ),
    ];
    final perfect = evaluateAlignment(
      pair: 'la-de',
      aligner: 'oracle',
      gold: gold,
      predicted: [
        const {(0, 0), (1, 1), (2, 2)},
      ],
    );
    expect(perfect.precision, 1.0);
    expect(perfect.recall, 1.0);
    expect(perfect.f1, 1.0);
    expect(perfect.aer, 0.0);

    final partial = evaluateAlignment(
      pair: 'la-de',
      aligner: 'test',
      gold: gold,
      predicted: [
        const {(0, 0), (1, 2)},
      ],
    );
    expect(partial.precision, closeTo(0.5, 1e-6));
    expect(partial.recall, closeTo(0.5, 1e-6));
    expect(partial.aer, closeTo(0.5, 1e-6));
    expect(partial.toMarkdownRow(), contains('| la-de | test |'));
  });

  test('benchmarkStatisticalAligner runs on ar-de with Arabic morphological stemming', () {
    final arDe = [
      const GoldSentence(
        ref: '1',
        source: 'الكتاب في البيت',
        target: 'Buch im Haus',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      const GoldSentence(
        ref: '2',
        source: 'والكتاب نور عظيم',
        target: 'Buch Licht gross',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      const GoldSentence(
        ref: '3',
        source: 'كتابهم في النور',
        target: 'Buch im Licht',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
      const GoldSentence(
        ref: '4',
        source: 'بالكتاب نور البيت',
        target: 'Buch Licht Haus',
        sure: {(0, 0), (1, 1), (2, 2)},
      ),
    ];
    final score = benchmarkStatisticalAligner(
      pair: 'ar-de',
      sourceLang: 'ar',
      targetLang: 'de',
      gold: arDe,
      alignerName: 'statistical+ar-stem',
    );
    expect(score.sentences, 4);
    expect(score.predicted, greaterThan(0));
    expect(score.f1, greaterThan(0.5));
  });
}
