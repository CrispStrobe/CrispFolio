import 'dart:typed_data';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

MeaningIndex fixture(
  String lang, {
  String model = finishedModel,
  bool partial = false,
  bool swap = false,
  int width = 2,
}) {
  final b = PackBuilder(
    PackInfo(
      id: lang,
      title: lang,
      language: lang,
      licence: Licence.parse('CC0-1.0'),
      source: 'test',
      attribution: 'test',
    ),
  );
  for (final ref in ['a', 'b', 'c']) {
    b.passage(ref);
    for (final word in ['one', 'two', 'three', 'four', 'five']) {
      b.token(word);
    }
  }
  final index = MeaningIndex(Pack.open(b.build()), model);
  for (final n in (swap ? [1, 0, 2] : [0, 1, 2]).take(partial ? 2 : 3)) {
    final v = Float32List(width);
    v[0] = [1.0, 0.0, -1.0][n];
    v[1] = n == 1 ? 1 : 0;
    index.add(v);
  }
  return index;
}

MeaningIndex quotationTarget(String first, String second) {
  final b = PackBuilder(
    PackInfo(
      id: 'target',
      title: 'Target',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    ),
  );
  for (final (i, text) in [
    'scarlet thread binds the gate',
    first,
    second,
    'orchards blossom under blue skies',
    'winter winds and summer rain',
    'build a shelter from stones',
  ].indexed) {
    b.passage('p$i');
    for (final word in text.split(' ')) {
      b.token(word);
    }
  }
  final index = MeaningIndex(Pack.open(b.build()), finishedModel);
  for (final v in <List<double>>[
    [1, 0],
    [1, 1],
    [1, 1],
    [-1, 0],
    [-1, -1],
    [-1, -1],
  ]) {
    index.add(Float32List.fromList(v));
  }
  return index;
}

void main() {
  test('a reporting cue breaks a tie only with independent quotation evidence', () {
    final q = fixture('fr');
    for (final (phrase, expected) in [('scarlet thread binds', 2), ('scarlet alone appears', 1)]) {
      final target = quotationTarget('today they repeat $phrase', 'written they repeat $phrase');
      final hits = q.crossLanguageRankings(0, target);
      expect(hits.counterpart, 0);
      expect(hits.related.first.passage, expected, reason: phrase);
      expect(hits.related.first.score, hits.related[1].score);
    }
  });

  final source = fixture('en');
  test('context can reorder neighbours without changing their raw scores', () {
    MeaningIndex make(String lang, List<List<double>> vectors) {
      final b = PackBuilder(
        PackInfo(
          id: lang,
          title: lang,
          language: lang,
          licence: Licence.parse('CC0-1.0'),
          source: 'test',
          attribution: 'test',
        ),
      );
      for (final (i, word) in [
        'forest',
        'harbour',
        'desert',
        'river',
        'winter',
        'summer',
      ].indexed) {
        b.passage('p$i');
        for (var n = 0; n < 5; n++) {
          b.token(word);
        }
      }
      final index = MeaningIndex(Pack.open(b.build()), finishedModel);
      for (final v in vectors) {
        index.add(Float32List.fromList(v));
      }
      return index;
    }

    final a = make('en', [
      [1, 0],
      [0, 1],
      [-1, 0],
      [0, -1],
      [1, 1],
      [-1, -1],
    ]);
    final b = make('de', [
      [1, 0],
      [0, -1],
      [1, 0.1],
      [0, 1],
      [-1, 0],
      [-1, -0.1],
    ]);
    final ranks = a.crossLanguageRankings(0, b, limit: 2);
    expect(ranks.semantic.first.passage, 0);
    expect(ranks.contextual.first.passage, 2);
    expect(ranks.counterpart, 2);
    expect(ranks.related, isNotEmpty);
    expect(ranks.related.map((h) => h.passage), isNot(contains(2)));
    expect(ranks.related.length, lessThanOrEqualTo(2));
    expect(ranks.related.map((h) => h.passage).toSet().length, ranks.related.length);
    expect(a.crossLanguageRankings(0, b, minimum: 1.1).related, isEmpty);
    expect(ranks.contextual.first.score, ranks.semantic.last.score);
    expect(a.crossLanguageRankings(0, b, minimum: 1.1).contextual, isEmpty);
    expect(a.crossLanguageRankings(0, b, limit: 0).semantic, isEmpty);
    expect(a.crossLanguageRankings(0, fixture('fr', partial: true)).contextual, isEmpty);
  });
  test('scores the passage vector even when reference labels disagree', () {
    final target = fixture('fr', swap: true);
    expect(source.crossLanguageHits(0, target).single.passage, 1);
    expect(source.crossLanguageHits(0, target, minimum: 1.1), isEmpty);
  });
  test('skips partial, incompatible or same-language indexes', () {
    for (final target in [
      fixture('en'),
      fixture('de', model: 'meaning-large'),
      fixture('fr', partial: true),
      fixture('la', width: 3),
    ]) {
      expect(source.crossLanguageHits(0, target), isEmpty);
    }
  });
}
