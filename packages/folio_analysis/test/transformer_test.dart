import 'dart:typed_data';

import 'package:folio_analysis/src/transformer.dart';
import 'package:folio_analysis/src/word.dart';
import 'package:folio_translate/bert.dart';
import 'package:test/test.dart';

import '../../folio_translate/test/tiny_bert.dart';

void main() {
  late GgufFile file;
  setUpAll(() async => file = GgufFile(await tinyBert(tinyEncoder, own: false)));

  Float32List vectors(List<Word> words, {int window = 128, int stride = 96}) {
    final document = Document(words);
    Transformer(file, window: window, stride: stride).run(document).forEach((_) {});
    return document.shared!;
  }

  /// What the model says of each piece, with the marks at both ends.
  List<Float32List> pieces(String text) {
    final all = BertEncoder(file).steps(WordPieces(file).encode(text, longest: 32)).last!;
    return [
      for (var i = 0; i < all.length; i += tinySize) Float32List.sublistView(all, i, i + tinySize),
    ];
  }

  List<double> mean(List<Float32List> of) => [
    for (var j = 0; j < tinySize; j++) of.map((v) => v[j]).reduce((a, b) => a + b) / of.length,
  ];

  void same(Float32List found, int word, List<double> wanted) {
    for (var j = 0; j < tinySize; j++) {
      expect(found[word * tinySize + j], closeTo(wanted[j], 1e-5));
    }
  }

  test('a word is the mean of its pieces, in every window that has it', () {
    // The last word is cut in two pieces, the first is unknown.
    final words = [Word('αβγ', true), Word('ברא', true), Word('אלים', false), Word('.', false)];
    final whole = pieces('αβγ ברא אלים.');
    expect(whole, hasLength(7));
    final found = vectors(words);
    same(found, 0, whole[1]);
    same(found, 1, whole[2]);
    same(found, 2, mean([whole[3], whole[4]]));
    same(found, 3, whole[5]);

    final first = pieces('αβγ ברא אלים'), second = pieces('אלים.');
    final cut = vectors(words, window: 3, stride: 2);
    same(cut, 1, first[2]);
    same(cut, 2, mean([first[3], first[4], second[1], second[2]]));
    same(cut, 3, second[3]);
  });

  test('a piece of two words that are written together belongs to both', () {
    final words = [Word('ה', false), Word('ארץ', true), Word('את', false)];
    final whole = pieces('הארץ את'), found = vectors(words);
    same(found, 0, whole[1]);
    same(found, 1, whole[1]);
    same(found, 2, whole[2]);
  });
}
