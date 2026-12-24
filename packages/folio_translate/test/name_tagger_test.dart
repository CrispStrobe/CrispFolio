import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

import 'tiny_bert.dart';
import 'tiny_roberta.dart';

const _labels = ['O', 'B-PER', 'I-LOC', 'B-MISC', 'B-NORP'];

Future<Uint8List> _model() => convertRoberta(
  robertaAsTorch(
    more: {
      'classifier.weight': [_labels.length, tinySize],
      'classifier.bias': [_labels.length],
    },
  ),
  labels: _labels,
);

void main() {
  late NameTagger tagger;
  setUpAll(() async => tagger = NameTagger(GgufFile(await _model())));

  test('models that name classes are known', () async {
    expect(NameTagger.fits(GgufFile(await _model())), isTrue);
    expect(NameTagger.fits(GgufFile(await convertRoberta(robertaAsTorch()))), isFalse);
  });

  test('each word has the class of its first piece, as in the original', () {
    expect(tagger.steps(['θεὸς', 'god', 'said', ',', 'x12', 'θε', 'good', '.']).last, [
      'people', 'people', 'place', 'people', 'people', 'people', 'place', 'place', //
    ]);
  });

  test('pieces of other scripts are left out if only one is wanted', () async {
    final pieces = sentencePieces({
      '\u2581θεὸς': -1, '\u2581god': -1, '\u2581': -3, 'θ': -4, 'ʼ': -4, '.': -4, //
      for (var i = 0; i < 1689; i++) 'w$i': -9,
    });
    Future<GgufFile> model([String? script]) async => GgufFile(
      await convertRoberta(robertaAsTorch(), pieces: pieces, kind: 'xlm-roberta', script: script),
    );
    final all = await model(), greek = await model('Greek');
    final tokens = greek.values['tokenizer.ggml.tokens'] as List;
    expect(tokens, [
      '<s>', '<pad>', '</s>', '<unk>', '\u2581θεὸς', '\u2581', 'θ', 'ʼ', '.', '<mask>', //
    ]);
    final rows = [0, 1, 2, 3, 4, 6, 7, 8, 9, 1699];
    final before = all.matrices['token_embd.weight']!.toList();
    final after = greek.matrices['token_embd.weight']!.toList();
    final wide = before.length ~/ 1700;
    expect(after, [for (final r in rows) ...before.sublist(r * wide, (r + 1) * wide)]);
    for (final name in ['position_embd.weight', 'token_embd_norm.weight']) {
      expect(greek.matrices[name]!.toList(), all.matrices[name]!.toList());
    }
  });

  test('long sentences are divided, and nothing gives nothing', () {
    // There are 32 places, two of them for the marks at the ends.
    final words = List.filled(70, 'god');
    final found = tagger.steps(words).last!, one = tagger.steps(words.sublist(0, 30)).last!;
    expect(found, hasLength(70));
    expect(found.sublist(0, 30), one);
    expect(found.sublist(30, 60), one);
    expect(tagger.steps(['a' * 50, 'god']).last, hasLength(2));
    expect(tagger.steps([]).last, isEmpty);
  });
}
