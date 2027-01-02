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

void main() {
  final source = fixture('en');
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
