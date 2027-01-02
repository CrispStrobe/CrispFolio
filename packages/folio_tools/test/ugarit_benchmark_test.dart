import 'dart:convert';

import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

String fixture(String links, {String greek = 'a , b', String english = 'x y'}) => jsonEncode([
  {'grc': greek, 'eng': english, 'alignment': links},
]);

void main() {
  test('preserves zero-based punctuation coordinates and distinguishes possible links', () {
    final gold = parseUgaritGold(fixture('0-0S 2-1P'), targetLanguage: 'eng').single;
    expect(alignmentTokens(gold.source), ['a', ',', 'b']);
    expect(gold.sure, {(0, 0)});
    expect(gold.possible, {(2, 1)});
    expect(gold.reversed().allPossible, {(0, 0), (1, 2)});
    expect(gold.reversed().reversed().sure, gold.sure);
    final score = benchmarkPositionAligner(pair: 'grc-en', gold: [gold]);
    expect(score.predicted, 2);
    expect(score.precision, 1);
    expect(score.recall, 1);
    expect(score.aer, 0);
    expect(score.sentencesWithPredictions, 1);
  });

  test('accepts explicit no-link annotations without inventing gold', () {
    final gold = parseUgaritGold(fixture(''), targetLanguage: 'eng');
    final score = evaluateAlignment(
      pair: 'grc-en',
      aligner: 'test',
      gold: gold,
      predicted: [const {}],
    );
    expect(score.sureTotal, 0);
    expect(score.sentencesWithPredictions, 0);
    expect(score.aer, 0);
  });

  test('rejects invalid coordinates, malformed labels, duplicate and conflicting links', () {
    for (final links in [
      '3-0S',
      '0-2P',
      '-1-0S',
      '0-1',
      '0-1X',
      '00-1S',
      '0-0S 0-0P',
      '0-0S 0-0S',
      '0-99999999999999999999999999999999S',
    ]) {
      expect(
        () => parseUgaritGold(fixture(links), targetLanguage: 'eng'),
        throwsFormatException,
        reason: links,
      );
    }
    expect(
      () => parseUgaritGold(fixture('', greek: '  '), targetLanguage: 'eng'),
      throwsFormatException,
    );
    expect(() => parseUgaritGold('[{}]', targetLanguage: 'eng'), throwsFormatException);
    expect(() => parseUgaritGold('[]', targetLanguage: 'eng'), throwsFormatException);
    expect(() => parseUgaritGold(fixture(''), targetLanguage: 'unknown'), throwsArgumentError);
  });

  test('score rejects invalid predictions, duplicate refs and reports missed/false links', () {
    final gold = parseUgaritGold(fixture('0-0S 2-1P'), targetLanguage: 'eng');
    AlignmentScore score(List<GoldSentence> g, List<Set<(int, int)>> p) =>
        evaluateAlignment(pair: 'grc-en', aligner: 'test', gold: g, predicted: p);
    final partial = score(gold, [
      {(1, 0), (2, 1)},
    ]);
    expect(partial.falseLinks, 1);
    expect(partial.missedSure, 1);
    expect(partial.possibleHit, 1);
    expect(partial.sureHit, 0);
    expect(partial.toJson()['falseLinks'], 1);
    expect(
      () => score(gold, [
        {(3, 0)},
      ]),
      throwsArgumentError,
    );
    expect(() => score([...gold, ...gold], [{}, {}]), throwsArgumentError);
  });

  test('statistical sure subset is scored without treating doubt as gold', () {
    final rows = [
      for (var i = 0; i < 5; i++)
        GoldSentence(
          ref: '${i + 1}',
          source: 'a , b c',
          target: 'x y z',
          sure: const {(0, 0), (2, 1), (3, 2)},
        ),
    ];
    final stats = benchmarkStatisticalAlignment(
      pair: 'grc-en',
      sourceLang: 'grc',
      targetLang: 'en',
      gold: rows,
    );
    expect(stats.all.predicted, greaterThan(0));
    expect(stats.sure.predicted, lessThanOrEqualTo(stats.all.predicted));
    expect(stats.sure.sureTotal, stats.all.sureTotal);
    expect(stats.sure.falseLinks, lessThanOrEqualTo(stats.all.falseLinks));
  });
  test('direction agreement flips coordinates without adding labels or cross-row links', () {
    final forward = [
      {(0, 1), (2, 0)},
      {(1, 0)},
    ];
    final reverse = [
      {(1, 0), (1, 2)},
      <(int, int)>{},
    ];
    expect(combineAlignmentDirections(forward, reverse), [
      {(0, 1)},
      <(int, int)>{},
    ]);
    expect(combineAlignmentDirections(forward, reverse, intersection: false), [
      {(0, 1), (2, 0), (2, 1)},
      {(1, 0)},
    ]);
    expect(() => combineAlignmentDirections(forward, []), throwsArgumentError);
  });
}
