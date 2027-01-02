import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/src/byte_pieces.dart';
import 'package:folio_translate/src/word_cutter.dart';
import 'package:test/test.dart';

import 'random_gguf.dart';
import 'tiny_roberta.dart';

void main() {
  Sentence sentence(List<String> words, [List<String>? gaps]) =>
      (words: words, gaps: gaps ?? List.filled(words.length, ' '));

  test('CrispEmbed Unigram word alignment accepts scores without token types', () {
    final file = GgufFile(
      gguf({
        'tokenizer.ggml.type': 2,
        'tokenizer.ggml.bos_token_id': 0,
        'tokenizer.ggml.padding_token_id': 1,
        'tokenizer.ggml.eos_token_id': 2,
        'tokenizer.ggml.unknown_token_id': 3,
        'tokenizer.ggml.tokens': ['<s>', '<pad>', '</s>', '<unk>', '▁ὁ', '▁παῖ', 'ς', '▁παῖς'],
        'tokenizer.ggml.scores': <double>[0, 0, 0, 0, -2, -3, -1, -6],
      }, {}),
    );
    final cut = wordCutter(file);
    expect(cut('ὁ'), [4]);
    expect(cut('παῖς'), [5, 6]);
    expect(cut('ξ'), [3]);
    file.values['tokenizer.ggml.type'] = 1;
    expect(() => wordCutter(file), throwsFormatException);
    file.values['tokenizer.ggml.token_type'] = [3, 3, 3, 2, 1, 3, 1, 1];
    expect(wordCutter(file)('παῖς'), [7]);
  });

  group('a RoBERTa model', () {
    late Uint8List file;
    setUpAll(() async => file = await convertRoberta(robertaAsTorch(), layers: 1));

    test('is the same from both kinds of file', () async {
      final one = GgufFile(file).matrices;
      final other = GgufFile(await convertRoberta(robertaAsSafetensors(), layers: 1)).matrices;
      expect(other.keys.toSet(), one.keys.toSet());
      for (final MapEntry(:key, :value) in one.entries) {
        expect(other[key]!.toList(), value.toList(), reason: key);
      }
      // The second layer, which is left out here.
      final whole = GgufFile(await convertRoberta(robertaAsTorch())).matrices;
      expect(whole, hasLength(one.length + 16));
    });

    test('cuts text into pieces', () {
      // As the library of the original says it.
      expect(BytePieces(GgufFile(file)).encode(" god's θε12!? x"), [
        267, 11, 87, 264, 21, 22, 5, 35, 225, 92, //
      ]);
    });

    test('gives the same as the original', () {
      final found = WordMatcher.ofFile(
        file,
      ).judge(sentence(['θεὸς', 'εἶπεν']), sentence(['god', '.', 'said'])).last!;
      const expected = [0.0285, 0.7900, 0.6463, 0.0034, 0.0896, 0.8760];
      for (final (i, x) in expected.indexed) {
        expect(found[i], closeTo(x, 0.02));
      }
    });

    test('takes marks into account, but links only words', () {
      final matcher = WordMatcher.ofFile(file);
      final found = matcher
          .judge(sentence(['θεὸς', 'εἶπεν']), sentence(['god', 'said'], ['. ', ' ']))
          .last!;
      expect(found, hasLength(4));
      expect(found[0], closeTo(0.0285, 0.02));
      expect(found[3], closeTo(0.8760, 0.02));
      expect(matcher.judge(sentence([]), sentence(['god'])).last, isEmpty);
    });

    test('says that it does not know words beyond what it can read', () {
      // There are 32 places, two of them for the marks at the ends.
      final found = WordMatcher.ofFile(
        file,
      ).judge(sentence(['god']), sentence(List.filled(40, 'god'))).last!;
      expect(found.take(30).any((v) => v.isNaN), isFalse);
      expect(found.skip(30).every((v) => v.isNaN), isTrue);
    });

    test('compares matching methods with one encoding and unchanged coordinates', () {
      final matcher = WordMatcher.ofFile(file);
      final source = sentence(['θεὸς', 'εἶπεν']);
      final target = sentence(List.filled(40, 'god'));
      final many = matcher.judgeMethods(source, target, WordMatching.values.toSet()).toList();
      expect(many.last!.keys, unorderedEquals(WordMatching.values));
      for (final method in WordMatching.values) {
        final single = matcher.judge(source, target, matching: method).toList();
        expect(many.length, single.length);
        expect(many.take(many.length - 1), everyElement(isNull));
        final actual = many.last![method]!, expected = single.last!;
        expect(actual.length, expected.length);
        for (var i = 0; i < actual.length; i++) {
          if (expected[i].isNaN) {
            expect(actual[i].isNaN, isTrue);
          } else {
            expect(actual[i], expected[i]);
          }
        }
      }
      final empty = matcher.judgeMethods(sentence([]), target, {WordMatching.softmax}).last!;
      expect(empty[WordMatching.softmax], isEmpty);
      expect(() => matcher.judgeMethods(source, target, {}).last, throwsArgumentError);
    });

    test('is refused if its file wants anything else to be done', () async {
      await expectLater(
        convertRoberta(robertaAsTorch(function: 'os\nsystem')),
        throwsA(isA<FormatException>()),
      );
      final whole = robertaAsTorch();
      await expectLater(
        convertRoberta(Uint8List.sublistView(whole, 0, whole.length ~/ 2)),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test('an XLM-RoBERTa model has the pieces of SentencePiece', () async {
    final pieces = sentencePieces({
      '\u2581θεὸς': -1, '\u2581god': -1, '\u2581': -3, 'g': -4, 'od': -4, //
      for (var i = 0; i < 1690; i++) 'w$i': -9,
    });
    final file = await convertRoberta(robertaAsSafetensors(), pieces: pieces, kind: 'xlm-roberta');
    final tokens = GgufFile(file).values['tokenizer.ggml.tokens'] as List;
    expect(tokens.take(6), ['<s>', '<pad>', '</s>', '<unk>', '\u2581θεὸς', '\u2581god']);
    expect(tokens, hasLength(1700));
    final found = WordMatcher.ofFile(file).judge(sentence(['θεὸς']), sentence(['god'])).last!;
    expect(found, [1]);
    await expectLater(
      convertRoberta(robertaAsSafetensors(), pieces: sentencePieces({'a': -1})),
      throwsA(isA<FormatException>()),
    );
  });
}
