import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String language,
  List<(String, List<(String, Map<String, String>)>)> passages, {
  String references = 'plain',
  String? revision,
  String source = 'fixture',
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      references: references,
      source: source,
      revision: revision,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'synthetic',
    ),
  );
  for (final (ref, words) in passages) {
    b.passage(ref);
    for (final (word, layers) in words) {
      b.token(word, layers: layers);
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('visible word uses exact stored links in both directions, with multiword and omissions', () {
    final a = _pack('original', 'grc', [
      ('1', [('λόγος', {}), ('φῶς', {}), ('ἀρχή', {})]),
    ]);
    final b = _pack('translation', 'en', [
      (
        '1',
        [
          ('the', {linkLayer('original'): '1'}),
          ('word', {linkLayer('original'): '1'}),
          ('light', {linkLayer('original'): '2?'}),
          ('beginning', {linkLayer('original'): '3'}),
        ],
      ),
    ]);
    final i = ParallelScrollIndex(a, b), reverse = ParallelScrollIndex(b, a);
    expect(i.at(0, 0), (passage: 0, token: 0, method: 'word'));
    expect(i.at(0, 1), isNull);
    expect(i.at(0, 2), (passage: 0, token: 3, method: 'word'));
    expect(reverse.at(0, 1), (passage: 0, token: 0, method: 'word'));
    expect(reverse.at(0, 3), (passage: 0, token: 2, method: 'word'));
    expect(i.at(0, 3), isNull);
  });
  test('disjoint word matches abstain and saved links override weak or conflicting matches', () {
    final a = _pack('orig', 'la', [
      ('1', [('lux', {})]),
    ]);
    final b = _pack('trans', 'en', [
      (
        '1',
        [
          ('light', {linkLayer('orig'): '1'}),
          ('of', {}),
          ('sun', {linkLayer('orig'): '1'}),
        ],
      ),
      ('2', [('day', {})]),
    ]);
    final i = ParallelScrollIndex(a, b);
    expect(i.at(0, 0), isNull);
    expect(i.at(0, 0, saved: {1}), (passage: 1, token: null, method: 'saved'));
    expect(i.at(0, 0, saved: {0, 1}), isNull);
    expect(i.at(0, 0, saved: {2}), isNull);
  });
  test('language-wide layers cannot map unrelated texts by matching numbering', () {
    final a = _pack('a.grc', 'grc', [
      ('1', [('λόγος', {})]),
    ]);
    final b = _pack('b.en', 'en', [
      (
        '1',
        [
          ('word', {wordLinkLayer('grc'): '1:λογοσ'}),
        ],
      ),
    ]);
    expect(ParallelScrollIndex(a, b).at(0, 0), isNull);
  });
  test('verse references without words locate passages but not invented word positions', () {
    final a = _pack('a', 'grc', [
      ('JHN.1.1', [('λόγος', {})]),
    ], references: 'bible');
    final b = _pack('b', 'en', [
      ('JHN.1.1', [('word', {}), ('here', {})]),
    ], references: 'bible');
    expect(ParallelScrollIndex(a, b).at(0, 0), (passage: 0, token: null, method: 'reference'));
  });
  test('Wroot addresses respect reordered chunks and omissions without word guesses', () {
    Pack witness(String l, List<String> refs) => _pack(
      'wroot-bonaventure.bon-a-$l',
      l,
      [
        for (final r in refs) (r, [('word', {}), ('more', {})]),
      ],
      revision: 'same',
      source: 'https://bonaventure.wrootpress.com/a',
    );
    final a = witness('la', ['bon-a-1', 'bon-a-2', 'bon-a-3']);
    final b = witness('en', ['bon-a-3', 'bon-a-1']);
    final i = ParallelScrollIndex(a, b);
    expect(i.at(0, 1), (passage: 1, token: null, method: 'address'));
    expect(i.at(1, 2), isNull);
    expect(i.at(2, 5), (passage: 0, token: null, method: 'address'));
  });
}
