import 'dart:typed_data';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  test('TSV parsing counts identical duplicate links and preserves punctuation offsets', () {
    final result = parseAlignmentGoldTsv('a , b\tx y ,\t0-0 2-1 1-2 0-0\n', refPrefix: 'dev');
    expect(result.duplicateLinks, 1);
    expect(result.rows.single.sure, {(0, 0), (2, 1), (1, 2)});
    expect(result.rows.single.ref, 'dev:1');
    for (final invalid in ['a\tx', 'a\tx\t1-0', 'a\tx\t0-1', 'a\tx\t0-0S', '\tx\t']) {
      expect(() => parseAlignmentGoldTsv(invalid, refPrefix: 'dev'), throwsFormatException);
    }
  });

  test('local JSON rows preserve possible links and reject ambiguous coordinates', () {
    const row = '{"ref":"p1:s1","source":"a b","target":"x y","sure":[[0,0]],"possible":[[1,0]]}';
    final parsed = parseAlignmentGoldJson('[$row]').single;
    expect(parsed.ref, 'p1:s1');
    expect(parsed.sure, {(0, 0)});
    expect(parsed.possible, {(1, 0)});
    for (final invalid in [
      '[$row,$row]',
      '[${row.replaceFirst('[1,0]', '[0,0]')}]',
      '[${row.replaceFirst('[1,0]', '[2,0]')}]',
      '[${row.replaceFirst('[1,0]', '[1.0,0]')}]',
      '[${row.replaceFirst('[1,0]', '[1]')}]',
    ]) {
      expect(() => parseAlignmentGoldJson(invalid), throwsFormatException);
    }
  });

  test('detects overlapping source OR target sentences across splits', () {
    final dev = parseAlignmentGoldTsv('a b\tx y\t0-0', refPrefix: 'dev').rows;
    final test = parseAlignmentGoldTsv('a  b\tp q\t0-0', refPrefix: 'test').rows;
    expect(() => verifyDisjointAlignmentSplits(dev, test), throwsArgumentError);
    final test2 = parseAlignmentGoldTsv('c d\tx y\t0-0', refPrefix: 'test').rows;
    expect(() => verifyDisjointAlignmentSplits(dev, test2), throwsArgumentError);
    final other = parseAlignmentGoldTsv('c d\tp q\t0-0', refPrefix: 'test').rows;
    verifyDisjointAlignmentSplits(dev, other);
  });

  test('thresholding respects original shape and abstains on NaN', () {
    final gold = parseAlignmentGoldTsv('a b\tx y\t0-0 1-1', refPrefix: 'dev').rows.single;
    final row = ScoredAlignmentRow(gold, Float32List.fromList([.9, .3, double.nan, .8]));
    expect(row.unknownCells, 1);
    expect(row.linksAt(.5), {(0, 0), (1, 1)});
    expect(row.linksAt(.2), {(0, 0), (0, 1), (1, 1)});
    expect(() => row.linksAt(0), throwsArgumentError);
    expect(() => ScoredAlignmentRow(gold, Float32List(3)), throwsArgumentError);
    expect(
      () => ScoredAlignmentRow(gold, Float32List.fromList([1, 0, 0, 1.1])),
      throwsArgumentError,
    );
  });

  test('model matrices cannot be reused for a different row or revised text', () {
    final original = parseAlignmentGoldTsv('a b\tx y\t0-0', refPrefix: 'dev').rows.single;
    final row = ScoredAlignmentRow(original, Float32List.fromList([.8, 0, 0, 0]));
    final changed = parseAlignmentGoldTsv('a c\tx y\t0-0', refPrefix: 'dev').rows.single;
    final differentRef = parseAlignmentGoldTsv('a b\tx y\t0-0', refPrefix: 'test').rows.single;
    for (final gold in [changed, differentRef]) {
      expect(row.matches(gold), isFalse);
      expect(
        () => alignmentThresholdSweep(pair: 'a-b', gold: [gold], scored: [row], thresholds: [.5]),
        throwsArgumentError,
      );
    }
    expect(row.matches(original), isTrue);
  });

  test('grouped split keeps transitively duplicated source or target rows together', () {
    final rows = parseAlignmentGoldTsv(
      'a b\tx y\t0-0\nc d\tp q\t0-0\na  b\tr s\t0-0\ne f\tr s\t0-0\ng h\tz w\t0-0',
      refPrefix: 'all',
    ).rows;
    final split = groupedAlignmentSplit(rows);
    expect(split.development, [0, 2, 3]);
    expect(split.test, [1, 4]);
    expect(() => groupedAlignmentSplit([rows[0], rows[2]]), throwsArgumentError);
  });

  test('raw statistical matrices preserve punctuation offsets and ignore labels', () {
    final gold = [
      for (var i = 0; i < 4; i++)
        GoldSentence(
          ref: '${i + 1}',
          source: 'a , b',
          target: 'x y .',
          sure: const {(0, 0), (2, 1)},
        ),
    ];
    final wrong = [
      for (final g in gold)
        GoldSentence(ref: g.ref, source: g.source, target: g.target, sure: const {(0, 1)}),
    ];
    final first = scoreFoldedStatisticalAlignment(gold, sourceLang: 'en', targetLang: 'es');
    final second = scoreFoldedStatisticalAlignment(wrong, sourceLang: 'en', targetLang: 'es');
    for (var i = 0; i < gold.length; i++) {
      expect(first[i].sourceCount, 3);
      expect(first[i].targetCount, 3);
      final links = first[i].linksAt(.025);
      expect(links, isNotEmpty);
      expect(links.every((l) => l.$1 != 1 && l.$2 != 2), isTrue);
      expect(links, second[i].linksAt(.025));
    }
  });

  test('operating point only selected from supported development results', () {
    final gold = parseAlignmentGoldTsv('a b\tx y\t0-0 1-1', refPrefix: 'dev').rows;
    final scored = [
      ScoredAlignmentRow(gold.single, Float32List.fromList([.9, .3, 0, .8])),
    ];
    final sweep = alignmentThresholdSweep(
      pair: 'a-b',
      gold: gold,
      scored: scored,
      thresholds: [.1, .5, .85, .99],
    );
    expect(chooseAlignmentThreshold(sweep)?.threshold, .5);
    expect(chooseAlignmentThreshold(sweep, minPrecision: .9)?.threshold, .5);
    expect(chooseAlignmentThreshold(sweep, minPrecision: .9, minPredictions: 3), isNull);
    expect(sweep.last.score.sentencesWithPredictions, 0);
    expect(
      () => alignmentThresholdSweep(pair: 'a-b', gold: gold, scored: [], thresholds: [.5]),
      throwsArgumentError,
    );
  });
}
