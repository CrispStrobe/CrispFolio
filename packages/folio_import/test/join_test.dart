import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'syc',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

ImportResult part(String ref, List<String> words, {Map<String, int>? warnings}) {
  final b = PackBuilder(info());
  b.passage(ref, lead: '«');
  for (final w in words) {
    b.token(w, layers: {'lemma': 'lemma-$w'});
  }
  b.annotations.add(Annotation('note', 0, words.length, {'text': ref}));
  return ImportResult(b, warnings);
}

void main() {
  test('packs are joined, and passages numbered by their part', () {
    final joined = joinPacks(info(), [
      part('a', ['x', 'y']),
      part('a', ['z']),
    ]);
    final pack = Pack.open(joined.pack.build());
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['1.a', '2.a']);
    expect(pack.tokenCount, 3);
    expect(pack.passageText(0), '«x y');
    expect(pack.passageText(1), '«z');
    expect(pack.layer('lemma')!.value(2), 'lemma-z');
    expect(pack.layer('form')!.value(0), 'x', reason: 'derived layers are made again');
  });

  test('annotations move with their text, and warnings are added up', () {
    final joined = joinPacks(info(), [
      part('a', ['x', 'y'], warnings: {'lost code': 1}),
      part('b', ['z'], warnings: {'lost code': 2, 'other': 1}),
    ]);
    final pack = Pack.open(joined.pack.build());
    expect(pack.annotationsOf(1).single.start, 2);
    expect(pack.annotationsOf(1).single.data, {'text': 'b'});
    expect(joined.warnings, {'lost code': 3, 'other': 1});
  });
}
