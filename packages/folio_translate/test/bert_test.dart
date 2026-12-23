import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

import 'tiny_bert.dart';

void main() {
  test('only the kind of model that is known is converted', () async {
    await expectLater(
      convertBert(
        config: tinyConfig('roberta'),
        tokenizer: tinyTokenizer(own: false),
        weights: const Stream.empty(),
        write: (_) async {},
      ),
      throwsA(isA<FormatException>()),
    );
  });

  group('the analysis of Hebrew', () {
    late HebrewModel model;
    setUpAll(
      () async =>
          model = HebrewModel(GgufFile(await tinyBert({...tinyEncoder, ...tinyParser}, own: true))),
    );
    const words = ['בְּרֵאשִׁ֖ית', 'ברא', 'אלהים', ',', 'ואת', 'הארץ', 'א"ב', 'αβγ', '.'];

    test('gives the same as the Python code of the model', () {
      final found = model.analyse(words);
      // As the original says it, with the same numbers in its matrices.
      expect(
        [for (final w in found) w.pos],
        ['ADP', 'DET', 'ADP', 'ADP', 'ADV', 'ADV', 'PUNCT', 'PUNCT', 'ADV'],
      );
      expect([for (final w in found) w.head], [3, 6, 1, 7, 2, 2, -1, 6, 2]);
      expect(
        [for (final w in found) w.relation],
        ['obl', 'nmod:poss', 'root', 'nmod:poss', 'det', 'det', 'det', 'det', 'det'],
      );
      expect(
        [for (final w in found) w.segments.map((s) => s.text).join('-')],
        ['ב-ראשית', 'ב-רא', 'אלהים', ',', 'ואת', 'הארץ', 'א"ב', 'αβγ', '.'],
      );
      expect((found[2].lemma, found[5].lemma), ('אלהים', 'ארץ'));
      // The model knows no form for these, so it is what is left of the word.
      expect((found[0].lemma, found[1].lemma), ('ראשית', 'רא'));
      expect(found[0].features, {
        'Gender': 'Fem,Masc', 'Number': 'Sing', 'Person': '1,2,3', 'Tense': 'Fut', //
      });
      expect(found[0].suffix, {'Number': 'Dual', 'Person': '2', 'Tense': 'Pres'});
      expect(found[6].suffix, isNull);
      expect(found[0].morph, contains('Number=Sing|Number[suffix]=Dual|'));
      expect(found[2].entity, endsWith('-ANG'));
    });

    test('points and accents do not matter', () {
      final plain = model.analyse(['בראשית', ...words.skip(1)]);
      expect(plain.map((w) => w.morph), model.analyse(words).map((w) => w.morph));
      expect(plain.map((w) => w.head), model.analyse(words).map((w) => w.head));
    });

    test('long sentences are divided, and no word is lost', () {
      final long = [for (var i = 0; i < 9; i++) ...words, '', ' ', '\u05C3'];
      final found = model.analyse(long);
      expect(found, hasLength(long.length));
      expect(found.where((w) => w.head < 0).length, greaterThan(3));
      for (final (i, w) in found.indexed) {
        expect(w.head, allOf(lessThan(long.length), isNot(i)));
      }
      expect(model.analyse([]), isEmpty);
    });

    test('from each word one gets to a root', () {
      final found = model.analyse([...words, ...words]);
      for (var i = 0; i < found.length; i++) {
        var at = i, steps = 0;
        while (found[at].head >= 0) {
          at = found[at].head;
          expect(++steps, lessThan(found.length));
        }
      }
    });
  });

  group('directions from a BERT model', () {
    late MeaningModel model;
    setUpAll(() async => model = MeaningModel(GgufFile(await tinyBert(tinyEncoder, own: false))));

    test('cuts text into pieces', () {
      List<String> pieces(String text) => [for (final i in model.encode(text)) tinyWords[i]];
      expect(pieces('אֱלֹהִים ברא.'), ['[CLS]', 'אלהים', 'ברא', '.', '[SEP]']);
      expect(pieces('אלים את־השמים'), [
        '[CLS]', 'אל', '##ים', 'את', '[UNK]', 'ה', '##שמים', '[SEP]', //
      ]);
      expect(model.encode('ברא ברא ברא ברא', longest: 4), [1, 9, 9, 2]);
    });

    test('gives the same as the original', () {
      // The mean of what the original gives for the pieces, at length 1.
      const expected = [-0.14018, -0.01818, 0.07220, 0.03880, -0.09740, 0.21772];
      final found = model.vector('בראשית ברא אלהים , ואת הארץ α β .');
      expect(found, hasLength(tinySize));
      for (final (i, x) in expected.indexed) {
        expect(found[i], closeTo(x, 0.004));
      }
    });
  });
}
