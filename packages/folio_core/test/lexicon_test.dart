import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

final _info = PackInfo(
  id: 't',
  language: 'grc',
  title: 'T',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

Pack _pack(List<(String lemma, String pos, String gloss)> words) {
  final b = PackBuilder(_info)..passage('1');
  for (final (lemma, pos, gloss) in words) {
    b.token('x', after: ' ', layers: {'lemma': lemma, 'pos': pos, 'gloss': gloss});
  }
  return Pack.open(b.build());
}

void main() {
  test('words that differ only in accents are different words', () {
    final l = Lexicon([
      _pack([
        for (var i = 0; i < 3; i++) ('εἰς', 'prep', 'into'),
        ('εἷς', 'num', 'one'),
        ('', '', ''),
      ]),
      _pack([('εἷς', 'num', 'a single one'), ('εἷς', 'num', 'one')]),
    ]);
    expect(l.texts, 2);
    expect(
      [for (final e in l.entries) (e.lemma, e.gloss, e.pos, e.count, e.texts)],
      [('εἰς', 'into', 'prep', 3, 1), ('εἷς', 'one', 'num', 3, 2)],
    );
    // A search without accents finds both.
    expect(l.find('ΕΙΣ', 'grc'), hasLength(2));
    expect(l.find('εἷς', 'grc').single.lemma, 'εἷς');
    expect(l.find('ΕΙΣ', 'grc', alphabetical: true), hasLength(2));
    expect(l.find('single', 'grc'), isEmpty);
    expect(l.find('on', 'grc').single.lemma, 'εἷς');
    expect(l.find('ne', 'grc'), isEmpty);
    expect(l.find(' ', 'grc'), hasLength(2));
  });

  test('alphabetical ordering is accent-folded, separate from frequency', () {
    final l = Lexicon([
      _pack([('λόγος', '', ''), ('λόγος', '', ''), ('ἀρετή', '', '')]),
    ]);
    expect(l.find('', 'grc').map((e) => e.lemma), ['λόγος', 'ἀρετή']);
    expect(l.find('', 'grc', alphabetical: true).map((e) => e.lemma), ['ἀρετή', 'λόγος']);
  });

  test('the same word in another encoding is one word', () {
    // The first has the accent as an oxia, the second as a tonos.
    final pack = _pack([('κα\u1f77', '', ''), ('κα\u03af', '', '')]);
    final word = Lexicon([pack]).entries.single;
    expect(word.count, 2);
    expect(Query.parse('lemma=${word.lemma}').run(pack).single.spans, hasLength(2));
  });

  test('counts only words of one class, and texts without dictionary forms', () {
    final plain = PackBuilder(_info)
      ..passage('1')
      ..token('x', after: ' ');
    final l = Lexicon([
      _pack([('a', 'NOUN', ''), ('a', 'VERB', ''), ('b', 'VERB', ''), ('c', 'name', '')]),
      Pack.open(plain.build()),
    ], pos: 'noun');
    expect([for (final e in l.entries) (e.lemma, e.count)], [('a', 1)]);
    expect((l.texts, l.without), (1, 1));
    final names = Lexicon([
      _pack([('c', 'name', ''), ('a', 'noun', '')]),
    ], pos: 'PROPN');
    expect(names.entries.single.lemma, 'c');
    expect(Lexicon(const []).entries, isEmpty);
  });
}
