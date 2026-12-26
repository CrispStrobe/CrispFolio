import 'package:test/test.dart';

import '../tool/evaluate_passages.dart';

void main() {
  const verse = (ordinary: 'DDSSD', strict: 'DDSSD', gold: 'DDSSD');
  const weak = (ordinary: 'DDSSD', strict: null, gold: 'DDSSD');
  const blank = (ordinary: null, strict: null, gold: null);
  const accidental = (ordinary: 'DDSSD', strict: 'DDSSD', gold: null);

  test('book changes and omitted lines interrupt context', () {
    final groups = verses([
      for (final ref in ['a.1', 'a.2', 'a.4', 'b.5'])
        '{"ref":"$ref","text":"arma","scheme":"DDSSD"}',
    ], (text, gold) => verse);
    expect(groups.map((g) => g.length), [2, 1, 1]);
  });

  test('a new poem in the same file interrupts consecutive line numbers', () {
    final groups = verses([
      '{"ref":"book.94","text":"a","scheme":"DDSSD"}',
      '{"ref":"book.95","newPoem":true,"text":"b","scheme":"DDSSD"}',
    ], (text, gold) => verse);
    expect(groups.map((g) => g.length), [1, 1]);
  });

  test('isolated readings and unseen bins keep the mixed decision', () {
    final model = PassageRanker();
    expect(model.predict([verse], 0), verse.strict);
    expect(model.predict([weak], 0), isNull);
    expect(model.predict([verse, weak, verse], 1), isNull);
    expect(PassageRanker.bin([blank, blank, blank], 1), isNull);
  });

  test('ranker uses only predictions at inference, rescue keeps quotations', () {
    final model = PassageRanker()
      ..train([verse, weak, verse])
      ..train([blank, accidental, blank]);
    expect(model.predict([verse, weak, verse], 1), 'DDSSD');
    expect(model.predict([blank, verse, blank], 1), isNull);
    expect(model.predict([blank, accidental, blank], 1), isNull);
    final counts = evaluate(model, [
      [blank, verse, blank],
      [verse, weak, verse],
    ]);
    const wrong = (ordinary: 'SSSSD', strict: null, gold: 'DDSSD');
    final bad = evaluate(model, [
      [verse, wrong, verse],
    ]);
    expect(bad['rescueAddedWrong'], 1);
    expect(bad['rescueOnly'], 2);
    expect(counts['added'], 1);
    expect(counts['removed'], 1);
    expect(counts['rescueOnly'], 4);
    expect(() => evaluate(model, []), throwsFormatException);
  });
}
