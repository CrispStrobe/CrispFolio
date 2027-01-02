import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo info(String id, String language, {String? numbering, String references = 'bible'}) =>
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: id,
      source: 'test',
      references: references,
      numbering: numbering,
    );

/// A pack with one passage for each entry, words divided at spaces.
Pack pack(PackInfo info, Map<String, String> passages, {Map<int, Map<String, String>>? layers}) {
  final builder = PackBuilder(info);
  var n = 0;
  for (final MapEntry(key: ref, value: text) in passages.entries) {
    final words = text.split(' ');
    builder.passage(ref);
    for (final (i, w) in words.indexed) {
      final stop = w.endsWith('.');
      builder.token(
        stop ? w.substring(0, w.length - 1) : w,
        after: '${stop ? '.' : ''}${i + 1 == words.length ? '' : ' '}',
        layers: layers?[n++] ?? const {},
      );
    }
  }
  return Pack.open(builder.build());
}

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('alignment forms group only supported Latin and German readings', () {
    final la = pack(info('la', 'la'), {'1': 'creavit creaverunt ignotissimumxyz'});
    final de = pack(info('de', 'de'), {'1': 'lieben liebt liebte geliebt fragen fragst frei'});
    final keys = alignmentForms(la);
    expect(keys['creauit'], 'creo');
    expect(keys['creauerunt'], 'creo');
    expect(keys.containsKey('ignotissimumxyz'), isFalse);
    final forms = alignmentForms(de);
    expect(forms['geliebt'], 'lieben');
    expect(forms['liebt'], 'lieben');
    expect(forms.containsKey('fragst'), isFalse);
    expect(alignmentForms(pack(info('en', 'en'), {'1': 'lieben liebt liebte'})), isEmpty);
    expect(la.passageText(0), contains('creavit'));
  });

  group('verse numbering', () {
    final hebrew = info('h', 'hbo'), english = info('e', 'en', numbering: 'eng');
    final greek = info('g', 'grc', numbering: 'lxx');

    test('psalm titles and moved chapters', () {
      expect(correspondingRefs('PSA.3.1', english, hebrew), ['PSA.3.2']);
      expect(correspondingRefs('PSA.3.2', hebrew, english), ['PSA.3.1']);
      expect(correspondingRefs('MAL.4.1', english, hebrew), ['MAL.3.19']);
      expect(correspondingRefs('JOL.3.1', hebrew, english), ['JOL.2.28']);
      expect(correspondingRefs('GEN.1.1', hebrew, english), ['GEN.1.1']);
    });

    test('Greek psalms, by way of the Hebrew count', () {
      expect(correspondingRefs('PSA.22.1', greek, hebrew), ['PSA.23.1']);
      expect(correspondingRefs('PSA.23.1', english, greek), ['PSA.22.1']);
    });
  });

  test('some editions mix two ways of counting', () {
    final mixed = info('m', 'fr', numbering: 'eng;PSA=original'), hebrew = info('h', 'hbo');
    expect(correspondingRefs('PSA.3.2', mixed, hebrew), ['PSA.3.2']);
    expect(correspondingRefs('MAL.4.1', mixed, hebrew), ['MAL.3.19']);
    expect(correspondingRefs('MAL.3.19', hebrew, mixed), ['MAL.4.1']);
  });

  test('a psalm title printed within the first verse', () {
    final h = pack(info('h', 'hbo'), {'PSA.3.1': 'title', 'PSA.3.2': 'Lord'});
    final t = pack(info('t', 'de', numbering: 'eng'), {'PSA.3.1': 'Titel Herr'});
    expect(alongside(t, 0, h), [0, 1]);
    expect(alongside(h, 0, t), [0]);
    expect(alongside(h, 1, t), [0]);
  });

  test('untranslated words retain supplied glosses and transliteration without a translation', () {
    final s = pack(
      info('q', 'ar'),
      {'1.1': 'بسم الله'},
      layers: {
        0: {'gloss': 'in the name', 'translit': 'bismi-'},
        1: {'translit': 'Allāh:'},
      },
    );
    final units = interlinear(s, 0);
    expect(units.map((u) => u.transliteration(s)), ['bismi', 'Allāh']);
    expect(units.map((u) => u.gloss(s)), ['in the name', null]);
    expect(units.every((u) => u.words.isEmpty && u.again.isEmpty), isTrue);
  });

  group('links', () {
    test('by Strong’s numbers, with repeated words and articles', () {
      final s = pack(
        info('s', 'grc'),
        {'JHN.1.1': 'ἦν ὁ λόγος καὶ ὁ λόγος'},
        layers: {
          for (final (i, n) in ['G2258', 'G3588', 'G3056', 'G2532', 'G3588', 'G3056'].indexed)
            i: {'strong': n},
        },
      );
      final t = pack(
        info('t', 'de'),
        {'JHN.1.1': 'war das Wort und das Wort'},
        layers: {
          0: {'strong': 'G2258'},
          2: {'strong': 'G3056'},
          3: {'strong': 'G2532'},
          5: {'strong': 'G3056'},
        },
      );
      expect(
        [for (final u in interlinear(s, 0, t)) u.translationText(t)],
        ['war', '', 'das Wort', 'und', '', 'das Wort'],
      );
    });

    test('a replacement pack gets its own links and corrupt numbers never link a word', () {
      final s = pack(info('s', 'grc'), {'JHN.1.1': 'ἐν ἀρχῇ'});
      final old = pack(info('t', 'de'), {'JHN.1.1': 'Anfang'});
      expect(linkLayerBetween(s, old), isNull);
      final replacement = pack(
        info('t', 'de'),
        {'JHN.1.1': 'Anfang'},
        layers: {
          0: {'link:s': '  0  3  1x  2??  18446744073709551617  2?  1 '},
        },
      );
      expect(linksOf(s, 0, replacement), [
        (source: 1, word: 0, sure: false),
        (source: 0, word: 0, sure: true),
      ]);
      expect(linkLayerBetween(s, old), isNull);
    });

    test('by number, with doubt', () {
      final s = pack(info('s', 'grc'), {'JHN.1.1': 'ἐν ἀρχῇ ἦν ὁ λόγος'});
      final t = pack(
        info('t', 'de'),
        {'JHN.1.1': 'Im Anfang war das Wort'},
        layers: {
          0: {'link:s': '1'},
          1: {'link:s': '2'},
          2: {'link:s': '3?'},
          3: {'link:s': '4 5'},
          4: {'link:s': '4 5'},
        },
      );
      expect(linked(s, t), isTrue);
      final units = interlinear(s, 0, t);
      expect(
        [for (final u in units) (u.text(s), u.translationText(t), u.sure)],
        [
          ('ἐν', 'Im', true),
          ('ἀρχῇ', 'Anfang', true),
          ('ἦν', 'war', false),
          ('ὁ λόγος', 'das Wort', true),
        ],
      );
      // The other way round, too.
      expect(
        [for (final u in interlinear(t, 0, s)) u.translationText(s)],
        ['ἐν', 'ἀρχῇ', 'ἦν', 'ὁ λόγος'],
      );
    });

    test('a reverse interlinear has the original below the translation', () {
      final s = pack(
        info('s', 'hbo'),
        {'GEN.1.1': 'בראשית ברא אלהים והארץ'},
        layers: {
          0: {'lemma': 'ראשית', 'strong': 'H7225', 'morph': 'Ncfsa', 'translit': 'bᵉrēʾšîṯ'},
          1: {'lemma': 'ברא', 'strong': 'H1254', 'morph': 'Vqp3ms', 'translit': 'bārāʾ-'},
        },
      );
      final t = pack(
        info('t', 'de'),
        {'GEN.1.1': 'Am Anfang hat Gott geschaffen und die Erde'},
        layers: {
          0: {'link:s': '1'},
          1: {'link:s': '1'},
          2: {'link:s': '2'},
          3: {'link:s': '3'},
          4: {'link:s': '2'},
        },
      );
      expect([rendersWordsOf(t, s), rendersWordsOf(s, t)], [true, false]);
      final words = OriginalWords(t, 0, s), units = interlinear(t, 0, s);
      expect(
        [for (final u in units) (u.text(t).trim(), words.text(u))],
        [
          ('Am Anfang', 'בראשית¹'),
          ('hat', 'ברא²'),
          ('Gott', 'אלהים³'),
          // Its word stands below another one already.
          ('geschaffen', '²'),
          ('und', ''),
          ('die', ''),
          ('Erde', ''),
        ],
      );
      expect(
        [for (final l in OriginalLine.values) words.line(units[1], l)],
        ['bārāʾ', 'ברא', 'Vqp3ms', 'H1254'],
      );
      expect(words.grammar, {
        'Ncfsa': 'noun, feminine singular absolute',
        'Vqp3ms': 'verb, Qal perfect, 3rd person masculine singular',
      });
      expect(shortMorphology('Case=Nom|Number=Sing'), 'Nom.Sing');
    });

    group('corrected by a reader', () {
      final s = pack(info('s', 'grc'), {'JHN.1.1': 'θεὸς ἔκτισεν τὸν οὐρανόν'});
      var t = pack(
        info('t', 'de'),
        {'JHN.1.1': 'Gott schuf nun den Himmel'},
        layers: {
          0: {'link:s': '1'},
          1: {'link:s': '1?'},
          2: {'link:s': '2'},
          3: {'link:s': '3'},
          4: {'link:s': '4'},
        },
      );
      final program = t;
      setUp(() => t = program);
      Pack change(Pack s, Pack t, LinkChange c) => Pack.open(
        withCorrectedLinks(
          PackBuilder.from(s).build(),
          PackBuilder.from(t).build(),
          linksToJson(c.links),
        ),
      );
      Map<String, String> shown(Pack s, Pack t) => {
        for (final u in interlinear(s, 0, t))
          if (u.translationText(t).isNotEmpty) u.text(s): u.translationText(t),
      };

      test('from the source', () {
        final c = linkChange(s, 1, 2, t, {1});
        expect((c.stored, c.source), ('t', 's'));
        // What the program had linked it to is given up.
        expect(c.links, {
          1: [1],
          2: isEmpty,
        });
        t = change(s, t, c);
        expect(shown(s, t), {
          'θεὸς': 'Gott',
          'ἔκτισεν': 'schuf',
          'τὸν': 'den',
          'οὐρανόν': 'Himmel',
        });
        expect(unlinkedWords(s, 0, t), [2]);
        expect(linksOf(s, 0, t).every((l) => l.sure), isTrue);
        // The other way round, too.
        expect(shown(t, s)['schuf'], 'ἔκτισεν');
        // A word can render two, if the reader says so twice.
        t = change(s, t, linkChange(s, 2, 3, t, {3, 1}));
        expect(
          [for (final l in linksOf(s, 0, t)) (l.word, l.source)],
          [(0, 0), (1, 1), (1, 2), (3, 2), (4, 3)],
        );
      });

      test('from the translation, which keeps the links', () {
        final c = linkChange(t, 2, 3, s, const {});
        expect((c.stored, c.source), ('t', 's'));
        t = change(s, t, c);
        expect(unlinkedWords(s, 0, t), [2]);
        t = change(s, t, linkChange(t, 2, 3, s, {1, 2}));
        expect(
          [
            for (final l in linksOf(s, 0, t))
              if (l.word == 2) l.source,
          ],
          [1, 2],
        );
      });

      test('what is right already is not stored', () {
        expect(linkChange(s, 0, 1, t, {0, 1}).links, {
          1: [0],
        });
        expect(linkChange(s, 3, 4, t, {4}).links, isEmpty);
      });

      test('stays when a program links the texts anew, and can be taken back', () {
        expect(linkUndo(s, 1, 2, t), isNull);
        t = change(s, t, linkChange(s, 1, 2, t, {1}));
        t = Pack.open((PackBuilder.from(t)..layer('link:s', ['1', '1', '1', '3', '4'])).build());
        expect(shown(s, t)['ἔκτισεν'], 'schuf');
        t = change(s, t, linkUndo(s, 1, 2, t)!);
        expect(linkUndo(s, 1, 2, t), isNull);
        expect(shown(s, t)['ἔκτισεν'], isNull);
      });

      test('where numbers link the words', () {
        final s = pack(
          info('s', 'grc'),
          {'JHN.1.1': 'ἦν λόγος'},
          layers: {
            0: {'strong': 'G2258'},
            1: {'strong': 'G3056'},
          },
        );
        var t = pack(
          info('t', 'de'),
          {'JHN.1.1': 'war das Wort'},
          layers: {
            0: {'strong': 'G2258'},
            2: {'strong': 'G3056'},
          },
        );
        expect(shown(s, t), {'ἦν': 'war', 'λόγος': 'das Wort'});
        t = change(s, t, linkChange(s, 1, 2, t, {2}));
        expect(shown(s, t), {'ἦν': 'war', 'λόγος': 'Wort'});
        expect(t.searchLayers, isNot(contains(startsWith('link:'))));
      });
    });

    test('by word, in an edition that adds and respells words', () {
      final s = pack(info('any', 'grc'), {'JHN.1.1': 'καὶ ἐν ἀρχῆι ἦν λόγος'});
      final t = pack(
        info('t', 'en'),
        {'JHN.1.1': 'In beginning was the Word'},
        layers: {
          0: {'link:@grc': wordLink(1, 'Ἐν', 'grc')},
          1: {'link:@grc': wordLink(2, 'ἀρχῇ', 'grc')},
          2: {'link:@grc': wordLink(3, 'ἦν', 'grc')},
          4: {'link:@grc': wordLink(5, 'λόγος', 'grc')},
        },
      );
      expect(
        [for (final u in interlinear(s, 0, t)) u.translationText(t)],
        ['', 'In', 'beginning', 'was', 'Word'],
      );
      expect(unlinkedWords(s, 0, t), [3]);
    });

    test('links are no layer to search in', () {
      final t = pack(
        info('t', 'de'),
        {'JHN.1.1': 'Wort'},
        layers: {
          0: {'link:s': '1'},
        },
      );
      expect(t.searchLayers, isNot(contains('link:s')));
      expect(Pack.open(PackBuilder.from(t).build()).layer('link:s')!.value(0), '1');
    });
  });

  test('transliteration keeps script rules and optional case endings separate', () {
    for (var pass = 0; pass < 2; pass++) {
      expect(transliterate('و', 'ar'), 'w');
      expect(transliterate('و', 'fa'), 'v');
      expect(transliterate('الْحَمْدُ', 'ar'), 'al-ḥamdu');
      expect(transliterate('الْحَمْدُ', 'ar', caseEndings: false), 'al-ḥamd');
      expect(transliterate('ο\u0314', 'grc'), 'ho');
      expect(transliterate('ο\u0314', 'cop'), isNull);
      for (var i = 0; i < 520; i++) {
        expect(transliterate('λόγος $i', 'grc'), 'logos $i');
      }
    }
    expect(
      transliterate(List.filled(50, 'λόγος').join(' '), 'grc'),
      List.filled(50, 'logos').join(' '),
    );
  });

  test('transliteration', () {
    expect(transliterate('Ἐν ἀρχῇ ἦν ὁ λόγος', 'grc'), 'En archē ēn ho logos');
    expect(transliterate('υἱός', 'grc'), 'huios');
    expect(transliterate('ἄγγελος', 'grc'), 'angelos');
    expect(transliterate('αὐτοῦ', 'grc'), 'autou');
    expect(transliterate('الرَّحْمَٰنِ', 'ar'), 'ar-raḥmāni');
    expect(transliterate('الْحَمْدُ', 'ar'), 'al-ḥamdu');
    expect(transliterate('بِسْمِ اللَّهِ', 'ar'), 'bismi allāhi');
    expect(transliterate('لِلَّهِ', 'ar'), 'lillāhi');
    expect(transliterate('اهْدِنَا', 'ar'), 'ihdinā');
    expect(transliterate('وَالْأَرْضِ', 'ar'), 'wal-ʾarḍi');
    expect(transliterate('الضَّالِّينَ', 'ar'), 'aḍ-ḍāllīna');
    expect(transliterate('כל', 'hbo'), isNull);
  });

  group('the word aligner', () {
    // A small language with a different word order and an article.
    final random = Random(3);
    final nouns = {for (var i = 0; i < 40; i++) 'n$i': 'N$i'};
    final verbs = {for (var i = 0; i < 25; i++) 'v$i': 'V$i'};
    String any(Iterable<String> of) => of.elementAt(random.nextInt(of.length));
    final source = <String, String>{}, target = <String, String>{};
    final truth = <List<String>>[];
    for (var i = 0; i < 400; i++) {
      final a = any(nouns.keys), v = any(verbs.keys), b = any(nouns.keys);
      source['GEN.${i ~/ 20 + 1}.${i % 20 + 1}'] = '$a $b $v';
      target['GEN.${i ~/ 20 + 1}.${i % 20 + 1}'] = 'the ${nouns[a]} ${verbs[v]} the ${nouns[b]}';
      truth.add(['1', '1', '3', '2', '2']);
    }

    test('finds the words, and gives articles to their nouns', () {
      final s = pack(info('s', 'la'), source), t = pack(info('t', 'en'), target);
      final aligner = TextAligner(s, t);
      final steps = aligner.run().toList();
      expect(steps, everyElement(inInclusiveRange(0, 1)));
      final links = [for (final l in aligner.links) l.replaceAll('?', '')];
      final wanted = truth.expand((l) => l).toList();
      final right = [for (var i = 0; i < wanted.length; i++) wanted[i] == links[i] ? 1 : 0];
      expect(right.reduce((a, b) => a + b) / wanted.length, greaterThan(0.95));
    });

    test('learns a short text from a longer one', () {
      final refs = source.keys.take(3).toList();
      final s = pack(info('s', 'la'), {for (final r in refs) r: source[r]!});
      final t = pack(info('t', 'en'), {for (final r in refs) r: target[r]!});
      final aligner = TextAligner(
        s,
        t,
        helpers: [
          (source: pack(info('hs', 'la'), source), translation: pack(info('ht', 'en'), target)),
        ],
      );
      aligner.run().forEach((_) {});
      expect([
        for (final l in aligner.links) l.replaceAll('?', ''),
      ], truth.take(3).expand((l) => l).toList());
    });

    test('learns from the links that people gave another translation', () {
      // Two words that never stand without each other: only people can tell
      // which is which.
      final verses = {for (var i = 1; i <= 5; i++) 'GEN.1.$i': 'a b'};
      final other = {for (final r in verses.keys) r: 'X Y'};
      final s = pack(info('s', 'la'), verses);
      final t = pack(info('t', 'en'), {'GEN.1.1': 'X Y'});
      List<String> links(Pack helper) {
        final aligner = TextAligner(s, t, helpers: [(source: s, translation: helper)]);
        aligner.run().forEach((_) {});
        return [for (final l in aligner.links) l.replaceAll('?', '')];
      }

      expect(links(pack(info('h', 'en'), other)), ['1', '2']);
      final linked = PackBuilder.from(pack(info('h', 'en'), other))
        ..layer(wordLinkLayer('la'), [
          for (var i = 0; i < 5; i++) ...['2:b', '1:a'],
        ]);
      expect(links(Pack.open(linked.build())), ['2', '1']);
      // What a program has linked is not taken for true.
      final guessed = PackBuilder.from(pack(info('h', 'en'), other))
        ..layer(linkLayer('s'), [
          for (var i = 0; i < 5; i++) ...['2', '1'],
        ]);
      expect(links(Pack.open(guessed.build())), ['1', '2']);
    });

    test('takes the judgement of a model where there is one', () {
      final s = pack(info('s', 'la'), source), t = pack(info('t', 'en'), target);
      final aligner = TextAligner(s, t)..learn().forEach((_) {});
      final pairs = aligner.sentences;
      expect(pairs, hasLength(400));
      expect(pairs.first.source.words.join(' '), source['GEN.1.1']);
      expect(pairs.first.target.words.join(' '), target['GEN.1.1']);
      expect(pairs.first.target.gaps, hasLength(5));

      // All words of the source beside 0 = nothing, 1 = sure, 2 = likely.
      List<Float32List> all(List<double> of) => [
        for (var i = 0; i < 400; i++) Float32List.fromList(of),
      ];
      const no = 0.0, some = 1e-5, likely = 0.01;
      aligner.link(all([no, 1, no, likely, no, no, no, no, no, likely, no, no, some, no, no]));
      final links = aligner.links.take(5).toList();
      // What was learnt counts only where the model thinks it possible.
      expect((links[1], links[2]), ('1', '3?'));
      expect(aligner.scores[1], '1.000000');
      expect(aligner.scores[2], '0.000010');
      expect(aligner.scores[3], '0.010000');
      // It is sure if both agree, even if the model is not.
      expect((links[3], links[4]), ('1?', '2'));

      // Where the model knows nothing, all is as without it.
      aligner.link();
      final alone = aligner.links;
      aligner.link(all(List.filled(15, double.nan)));
      expect(aligner.links, alone);
    });

    test('finds the words in long passages by their sentences', () {
      Pack pages(PackInfo info, Map<String, String> verses) {
        final all = verses.values.toList();
        return pack(info, {
          for (var i = 0; i < all.length; i += 40)
            '${i ~/ 40 + 1}': [for (final v in all.skip(i).take(40)) '$v.'].join(' '),
        });
      }

      final s = pages(info('s', 'la', references: 'plain'), source);
      final t = pages(info('t', 'en', references: 'plain'), target);
      final aligner = TextAligner(s, t)..run().forEach((_) {});
      final wanted = [
        for (final (i, l) in truth.indexed)
          for (final n in l) '${i % 40 * 3 + int.parse(n)}',
      ];
      var right = 0;
      for (final (i, l) in aligner.links.indexed) {
        if (l.replaceAll('?', '') == wanted[i]) right++;
      }
      expect(aligner.links, hasLength(wanted.length));
      expect(right / wanted.length, greaterThan(0.9));
    });

    test('says so when the texts share no passages', () {
      final s = pack(info('s', 'la'), {'GEN.1.1': 'a'});
      final t = pack(info('t', 'en'), {'EXO.1.1': 'b'});
      expect(() => TextAligner(s, t), throwsFormatException);
    });
  });

  group('texts divided differently', () {
    // Made up of words that render each other, in another order.
    final random = Random(3);
    final sentences = [
      for (var i = 0; i < 150; i++) List.generate(4 + random.nextInt(9), (_) => random.nextInt(80)),
    ];
    String say(String prefix, Iterable<int> words) =>
        [for (final w in words) '$prefix$w'].join(' ');
    final source = pack(info('s', 'la', references: 'plain'), {
      for (final (i, s) in sentences.indexed) '1.${i + 1}': '${say('ba', s)}.',
    });
    Pack translation(Iterable<int> which, int size) => pack(info('t', 'de', references: 'plain'), {
      for (var k = 0; k < which.length; k += size)
        'ch${k ~/ size}': [
          for (final j in which.skip(k).take(size)) '${say('zo', sentences[j].reversed)}.',
        ].join(' '),
    });
    int right(Pack made) => [
      for (var p = 0; p < made.passageCount; p++)
        if (made.passageText(p).trim() ==
            '${say('zo', sentences[int.parse(made.refs[p].substring(2)) - 1].reversed)}.')
          p,
    ].length;

    test('are matched sentence by sentence', () {
      final all = translation([for (var i = 0; i < 150; i++) i], 7);
      expect(dividedAlike(source, all), isFalse);
      final matcher = TextMatcher(source, all)..run().forEach((_) {});
      final made = Pack.open(matcher.build(id: 'new'));
      expect(right(made), greaterThan(140));
      expect(matcher.reliable, isTrue);
      expect(made.info.id, 'new');
      // Nothing is lost, and the old places are still known.
      String plain(Pack p) =>
          [for (var i = 0; i < p.passageCount; i++) p.passageText(i).trim()].join(' ');
      expect(plain(made), plain(all));
      expect(made.annotations.where((a) => a.type == 'milestone').length, all.passageCount);
      expect(made.resolve('ch3'), isNotEmpty);
    });

    test('also when a part is missing', () {
      final part = translation([
        for (var i = 0; i < 150; i++)
          if (i < 50 || i >= 80) i,
      ], 5);
      final matcher = TextMatcher(source, part)..run().forEach((_) {});
      expect(right(Pack.open(matcher.build(id: 'new'))), greaterThan(105));
    });

    test('also when it has a long passage of its own', () {
      final other = Random(4);
      final long = [
        for (var i = 0; i < 900; i++)
          List.generate(4 + other.nextInt(9), (_) => other.nextInt(200)),
      ];
      final original = pack(info('s', 'la', references: 'plain'), {
        for (final (i, s) in long.indexed) '1.${i + 1}': '${say('ba', s)}.',
      });
      final all = [
        for (final (i, s) in long.indexed) ...[
          if (i == 450)
            for (var k = 0; k < 175; k++)
              '${say('xu', List.generate(8, (_) => other.nextInt(400)))}.',
          '${say('zo', s.reversed)}.',
        ],
      ];
      final longer = pack(info('t', 'de', references: 'plain'), {
        for (var k = 0; k < all.length; k += 5) 'p${k ~/ 5}': all.skip(k).take(5).join(' '),
      });
      final matcher = TextMatcher(original, longer)..run().forEach((_) {});
      final made = Pack.open(matcher.build(id: 'new'));
      final found = [
        for (final (i, s) in long.indexed)
          if (made.resolve('1.${i + 1}') case [final p, ...])
            if (made.passageText(p).contains('${say('zo', s.reversed)}.')) i,
      ];
      expect(found.where((i) => i < 450), hasLength(greaterThan(430)));
      expect(found.where((i) => i >= 450), hasLength(greaterThan(430)));
    });

    test('and texts that do not belong together are noticed', () {
      final other = pack(info('t', 'de', references: 'plain'), {
        for (var i = 0; i < 90; i++)
          'a$i': '${say('xu', List.generate(8, (_) => random.nextInt(400)))}.',
      });
      expect((TextMatcher(source, other)..run().forEach((_) {})).trust, MatchTrust.doubtful);
    });

    /// The translation of [which], between so many other sentences. They share a
    /// few words with it, as works of the same author do.
    Pack volume(
      Iterable<int> which,
      int before,
      int after, {
      String Function(int)? number,
      Set<int> strange = const {},
    }) {
      final other = Random(8);
      String filler() =>
          '${say('zo', List.generate(8, (_) => other.nextInt(5) == 0 ? other.nextInt(80) : 100 + other.nextInt(200)))}.';
      final all = [
        for (var i = 0; i < before; i++) filler(),
        for (final j in which)
          strange.contains(j)
              ? '${[for (final w in sentences[j]) 'O$w'].join('. ')}.'
              : '${number?.call(j) ?? ''}${say('zo', sentences[j].reversed)}.',
        for (var i = 0; i < after; i++) filler(),
      ];
      return pack(info('t', 'de', references: 'plain'), {
        for (var k = 0; k < all.length; k += 9) 'p${k ~/ 9}': all.skip(k).take(9).join(' '),
      });
    }

    test('a work is found in a volume of several, and the others left out', () {
      final names = pack(info('s', 'la', references: 'plain'), {
        for (final (i, s) in sentences.indexed)
          '1.${i + 1}': '${say('ba', s)}${i % 6 == 0 ? ' Name${'klmnp'[i ~/ 6 % 5] * 5}' : ''}.',
      });
      final all = volume(
        [for (var i = 0; i < 150; i++) i],
        200,
        150,
        number: (j) => j % 6 == 0 ? 'Name${'klmnp'[j ~/ 6 % 5] * 5} ' : '',
        strange: {0, 1, 148, 149},
      );
      final matcher = TextMatcher(names, all)..run().forEach((_) {});
      expect(matcher.reliable, isTrue);
      // Nor is a sentence lost at either end that a scan has broken to pieces.
      final text = Pack.open(matcher.build(id: 'new')).layer('text')!;
      final words = {for (var t = 0; t < matcher.part.to - matcher.part.from; t++) text.value(t)};
      for (final j in [0, 1, 148, 149]) {
        expect(words, contains('O${sentences[j].first}'));
      }
      expect(matcher.covered, greaterThan(0.95));
      final part = matcher.part, made = Pack.open(matcher.build(id: 'new'));
      expect(part.from, closeTo(200 * 8, 20));
      expect(made.tokenCount, part.to - part.from);
      expect(made.layer('text')!.value(0), all.layer('text')!.value(part.from));
      expect(made.info.notes.last, contains('${part.from} words before'));
      // The places of the volume are where they were.
      final place = made.annotations.where((a) => a.data['n'] == 'p30').single;
      expect(place.start, all.start(all.resolve('p30').single) - part.from);
      expect(made.annotations.every((a) => a.start >= 0 && a.end <= made.tokenCount), isTrue);
    });

    test('a model that knows what sentences mean finds what is missing', () {
      final which = [
        for (var i = 0; i < 150; i++)
          if (i % 10 != 4) i,
      ];
      final part = translation(which, 5);
      int rightWith(double Function(int, int)? similarity) {
        final matcher = TextMatcher(source, part, similarity: similarity);
        expect(matcher.sourcePieces, hasLength(150));
        expect(matcher.translationPieces.first, '${say('zo', sentences[0].reversed)}.');
        matcher.run().forEach((_) {});
        return right(Pack.open(matcher.build(id: 'new')));
      }

      final noise = Random(2);
      final chance = [
        for (var i = 0; i < 150; i++) [for (final _ in which) noise.nextDouble() * 0.3 - 0.15],
      ];
      final alone = rightWith(null);
      final helped = rightWith((i, j) => chance[i][j] + (which[j] == i ? 0.4 : 0));
      expect(helped, greaterThanOrEqualTo(alone));
      expect(helped, greaterThan(130));
    });

    test('global semantic alternatives can reject locally supported beads', () {
      final all = translation([for (var i = 0; i < 150; i++) i], 7);
      final matcher = TextMatcher(source, all, similarity: (i, j) => i == j ? .6 : 0)
        ..run().forEach((_) {});
      final navigation = matcher.sentences.toList();
      // A distant competing reference can be stronger without changing the
      // already chosen navigation beads or the local neighbourhood evidence.
      matcher.similarity = (i, j) => i == j ? .6 : (j == (i + 15) % 150 ? .9 : 0);
      final local = matcher.semanticMatches.toList();
      expect(local, isNotEmpty);
      expect(matcher.semanticMatchesWithAlternatives(radius: 4), local);
      final global = matcher.semanticMatchesWithAlternatives(radius: null).toList();
      expect(local.toSet().containsAll(global), isTrue);
      expect(global.length, lessThan(local.length));
      final anchors = matcher.semanticGlobalAnchors.toList();
      expect(anchors.toSet().containsAll(global), isTrue);
      for (var k = 1; k < anchors.length; k++) {
        expect(anchors[k].from, greaterThanOrEqualTo(anchors[k - 1].to));
        expect(anchors[k].start, greaterThanOrEqualTo(anchors[k - 1].end));
      }
      expect(matcher.sentences, navigation);
      expect(
        () => matcher.semanticMatchesWithAlternatives(radius: -1).toList(),
        throwsArgumentError,
      );
    });

    test('global evidence scores each required pair once and fails closed at budget', () {
      final part = translation([
        for (var i = 0; i < 150; i++)
          if (i % 10 != 4) i,
      ], 5);
      final matcher = TextMatcher(source, part, similarity: (i, j) => i == j ? .6 : 0)
        ..run().forEach((_) {});
      final navigation = matcher.sentences.toList();
      final noise = Random(23);
      final grid = [
        for (final _ in matcher.sourcePieces)
          [for (final _ in matcher.translationPieces) noise.nextInt(7) / 10],
      ];
      // Nonfinite competitors invalidate evidence, ties abstain, omitted
      // pieces still compete across the full eligible opposite side.
      grid[0][0] = double.nan;
      grid[1][1] = double.infinity;
      double score(int i, int j) => grid[i][j];
      matcher.similarity = score;
      final expected = matcher.semanticMatchesWithAlternatives(radius: null).toList();
      final seen = <(int, int)>{};
      matcher.similarity = (i, j) {
        expect(seen.add((i, j)), isTrue, reason: 'duplicate similarity call');
        return score(i, j);
      };
      final result = matcher.globalSemanticEvidence();
      expect(result.supported, expected);
      expect(result.anchors.toSet().containsAll(expected), isTrue);
      expect(result.comparisons, seen.length);
      expect(result.requiredComparisons, result.comparisons);
      expect(result.budgetExceeded, isFalse);
      expect(result.comparisons, lessThanOrEqualTo(grid.length * grid.first.length));
      expect(result.comparisons, greaterThan(0));
      seen.clear();
      final over = matcher.globalSemanticEvidence(maxComparisons: result.comparisons - 1);
      expect(over.budgetExceeded, isTrue);
      expect(over.comparisons, 0);
      expect(over.supported, isEmpty);
      expect(over.anchors, isEmpty);
      expect(seen, isEmpty);
      final exact = matcher.globalSemanticEvidence(maxComparisons: result.comparisons);
      expect(exact.supported, result.supported);
      expect(exact.anchors, result.anchors);
      expect(exact.comparisons, result.comparisons);
      expect(matcher.sentences, navigation);
      expect(() => matcher.globalSemanticEvidence(maxComparisons: -1), throwsArgumentError);
      matcher.similarity = null;
      expect(matcher.globalSemanticEvidence().comparisons, 0);
      expect(matcher.semanticGlobalAnchors, isEmpty);
    });

    test('one-pass anchors match exhaustive reciprocal and crossing reference', () {
      final which = [
        for (var i = 0; i < 150; i++)
          if (i % 10 != 4) i,
      ];
      final part = translation(which, 5);
      final matcher = TextMatcher(source, part, similarity: (i, j) => i == which[j] ? .7 : 0)
        ..run().forEach((_) {});
      List<({int from, int to, int letters})> pieces(Pack p, List<String> strings) {
        final out = <({int from, int to, int letters})>[];
        var start = 0;
        for (final s in strings) {
          final end = start + s.split(RegExp(r'\s+')).length;
          var letters = 0;
          for (var t = start; t < end; t++) {
            letters += p.layer('text')!.value(t).length;
          }
          out.add((from: start, to: end, letters: letters));
          start = end;
        }
        expect(start, p.tokenCount);
        return out;
      }

      final a = pieces(source, matcher.sourcePieces), b = pieces(part, matcher.translationPieces);
      // Independent, straightforward reference: repeated global scans, then
      // pairwise crossing checks, matching the original anchor implementation.
      List<SemanticRegion> reference(double Function(int, int) compare) {
        final full = matcher.semanticMatchesWithAlternatives(radius: null).toSet();
        int? best(int i, bool reverse) {
          final own = reverse ? b : a, other = reverse ? a : b;
          if (own[i].letters < 20) return null;
          final scores = <(int, double)>[];
          for (var j = 0; j < other.length; j++) {
            if (other[j].letters < 20) continue;
            final s = reverse ? compare(j, i) : compare(i, j);
            if (!s.isFinite) return null;
            scores.add((j, s));
          }
          scores.sort((x, y) => y.$2.compareTo(x.$2));
          if (scores.length < 2 || scores[0].$2 < .18 || scores[0].$2 - scores[1].$2 < .08) {
            return null;
          }
          return scores.first.$1;
        }

        final out = <SemanticRegion>[];
        for (final span in matcher.sentences) {
          if (full.contains(span)) {
            out.add(span);
            continue;
          }
          final pairs = <(int, int)>[];
          for (var i = 0; i < a.length; i++) {
            if (a[i].from < span.from || a[i].to > span.to) continue;
            final j = best(i, false);
            if (j != null && b[j].from >= span.start && b[j].to <= span.end && best(j, true) == i) {
              pairs.add((i, j));
            }
          }
          for (final (i, j) in pairs) {
            if (pairs.any((p) => (p.$1 < i && p.$2 >= j) || (p.$1 > i && p.$2 <= j))) continue;
            out.add((from: a[i].from, to: a[i].to, start: b[j].from, end: b[j].to));
          }
        }
        return out;
      }

      double adversarial(int i, int j) {
        if (i == 0 && j == 0) return double.nan;
        if (i % 11 == 0 && j == (i + 19) % b.length) return .9;
        if (i % 13 == 0 && j == (i + 7) % b.length) return .7;
        return which[j] == i ? .7 : .1;
      }

      for (final score in <double Function(int, int)>[
        (i, j) => which[j] == i ? .7 : .1,
        adversarial,
      ]) {
        matcher.similarity = score;
        final expected = reference(score);
        expect(expected, isNotEmpty);
        expect(matcher.globalSemanticEvidence().anchors, expected);
      }
    });

    test('the weak part of a result is named', () {
      // From the middle on, the translation is that of something else.
      final half = pack(info('t', 'de', references: 'plain'), {
        for (var i = 0; i < 150; i++)
          'a$i': i < 75
              ? '${say('zo', sentences[i].reversed)}.'
              : '${say('zo', List.generate(sentences[i].length, (_) => 100 + random.nextInt(200)))}.',
      });
      final matcher = TextMatcher(source, half)..run().forEach((_) {});
      expect(matcher.reliable, isFalse);
      expect(source.passageOf(matcher.doubtful.first.from), greaterThan(40));
    });

    test('places that are known show the way', () {
      // Without them, nothing tells where a text without names begins.
      final all = volume([for (var i = 0; i < 150; i++) i], 200, 150);
      ({int source, int translation, double weight}) at(int sentence) => (
        source: source.start(sentence),
        translation:
            [
              for (var t = 0; t < all.tokenCount; t++)
                if (all.layer('text')!.value(t) == 'zo${sentences[sentence].last}') t,
            ].firstWhere(
              (t) =>
                  [
                    for (var k = 0; k < sentences[sentence].length; k++)
                      all.layer('text')!.value(t + k),
                  ].join(' ') ==
                  say('zo', sentences[sentence].reversed),
            ),
        weight: 0,
      );
      final matcher = TextMatcher(source, all, anchors: [at(10), at(140)])..run().forEach((_) {});
      expect(right(Pack.open(matcher.build(id: 'new'))), greaterThan(135));
    });

    test('numbers in the translation are suggested, but not those of its pages', () {
      final stephanus = pack(info('s', 'la', references: 'plain'), {
        for (final (i, s) in sentences.indexed)
          '${20 + i ~/ 5}${'abcde'[i % 5]}': '${say('ba', s)}.',
      });
      final printed = volume(
        [for (var i = 0; i < 150; i++) i],
        0,
        0,
        // 49 is also the number of a page near the beginning.
        number: (j) => j % 5 == 0 ? '${20 + j ~/ 5} ' : (j == 7 ? '49 ' : ''),
      );
      final found = suggestAnchors(stephanus, printed);
      expect(found.length, greaterThan(25));
      for (final a in found) {
        final ref = stephanus.refs[stephanus.passageOf(a.source)];
        expect(ref, '${printed.layer('text')!.value(a.translation)}a');
      }
      expect([
        for (final a in found)
          if (a.translation < 200) stephanus.refs[stephanus.passageOf(a.source)],
      ], isNot(contains('49a')));
      expect(suggestAnchors(source, printed), isEmpty);
    });
  });

  group('parallel passages', () {
    final random = Random(9);
    String filler() => List.generate(8, (_) => 'w${random.nextInt(300)} et').join(' ');
    final a = pack(info('a', 'la', references: 'plain'), {
      for (var i = 0; i < 400; i++) '$i': filler(),
      'x': 'ait michi et lucernam pedibus meis sicut dicitur',
    });
    final b = pack(info('b', 'la', references: 'plain'), {
      for (var i = 0; i < 400; i++) '$i': filler(),
      'y': 'Lucerna pedibus et lucernam pedibus mihi meis verbum',
    });

    test('are found in whatever order and spelling', () {
      final f = ParallelFinder(a, b, from: a.start(400))..run().forEach((_) {});
      final p = f.found.first;
      expect(b.refs[b.passageOf(p.otherStart)], 'y');
      expect(
        [for (final t in p.shared) a.layer('text')!.value(t)],
        [
          'michi', 'et', 'lucernam', 'pedibus', 'meis', //
        ],
      );
      expect(p.otherShared.length, p.shared.length);
    });

    test('a text is not compared with itself in the same place', () {
      final f = ParallelFinder(a, a)..run().forEach((_) {});
      expect(f.found.every((p) => p.otherStart > p.end), isTrue);
    });

    test('other languages have nothing in common', () {
      final greek = pack(info('g', 'grc', references: 'plain'), {'1': 'pedibus lucernam meis'});
      expect((ParallelFinder(a, greek)..run().forEach((_) {})).found, isEmpty);
    });
  });

  test('dictionary forms are learnt from forms and endings', () {
    const verbs = ['am', 'laud', 'port', 'cant', 'voc', 'don', 'par', 'st'];
    final list = PackBuilder(info('f', 'la', references: 'forms'));
    void word(String lemma, Map<String, int> forms) {
      list.passage(lemma);
      forms.forEach((f, n) => list.token(f, layers: {'n': '$n'}));
    }

    for (final v in verbs) {
      word('${v}o', {'${v}at': 1, '${v}abat': 1, '${v}averunt': 1});
    }
    word('cum', {'cum': 9});
    word('qui', {'cum': 1, 'quem': 2});
    final text = pack(info('t', 'la', references: 'plain'), {
      '1': 'laudabat cum michi speraverunt laudatque xyz',
    });
    expect(Lemmatizer('la', [Pack.open(list.build())]).run(text), [
      'laudo', 'cum', '', 'spero', 'laudo', '', //
    ]);
  });

  test('accents tell Greek words apart', () {
    final known = pack(
      info('k', 'grc', references: 'plain'),
      {'1': 'ἡ ἡ ἡ ἤ'},
      layers: {
        0: {'lemma': 'ὁ'},
        1: {'lemma': 'ὁ'},
        2: {'lemma': 'ὁ'},
        3: {'lemma': 'ἤ'},
      },
    );
    final text = pack(info('t', 'grc', references: 'plain'), {'1': 'Ἡ ἢ'});
    expect(Lemmatizer('grc', [known]).run(text), ['ὁ', 'ἤ']);
  });

  group('word statistics', () {
    final text = pack(info('t', 'la', references: 'plain'), {
      for (var i = 1; i <= 20; i++) 'a.$i': 'pax et lux',
      for (var i = 1; i <= 5; i++) 'b.$i': 'Mare magnum est et',
      'b.6': 'mare mare',
    });
    final statistics = WordStatistics(text);

    test('frequent and characteristic words', () {
      final first = statistics.frequent(limit: 1).single;
      expect((first.word, first.count), ('et', 25));
      final b = [
        for (var p = 0; p < text.passageCount; p++)
          if (text.partOf(p) == 'b') p,
      ];
      final telling = statistics.characteristicOf(b);
      expect(telling.first.word, 'Mare');
      expect(telling.first.count, 7);
      expect(telling.map((w) => w.word), isNot(contains('et')));
    });

    test('words that stand together, and where', () {
      final hits = Query.parse('mare').run(text);
      expect(statistics.near(hits, distance: 1).map((w) => w.word), ['magnum']);
      final b = spread(text, hits).single;
      expect((b.part, b.matches, b.words), ('b', 7, 22));
    });

    test('the most telling passage comes first', () {
      final hits = byRelevance(text, Query.parse('mare').run(text));
      expect(text.refs[hits.first.passage], 'b.6');
      expect(hits, hasLength(6));
    });

    test('compared with another text', () {
      final other = pack(info('o', 'la', references: 'plain'), {'1': 'pax et lux ' * 200 + 'mare'});
      final words = WordStatistics.characteristic(other, [text]);
      expect(words, isEmpty);
      expect(WordStatistics.characteristic(text, [other]).map((w) => w.word), contains('magnum'));
    });
  });

  test('a word that comes twice in a row renders two words', () {
    Pack numbered(String id, String language, String text, String numbers) => pack(
      info(id, language),
      {'MAT.1.2': text},
      layers: {
        for (final (i, n) in numbers.split(' ').indexed) i: {'strong': n},
      },
    );
    final source = numbered('a', 'grc', 'ἐγέννησεν Ἰσαάκ Ἰσαὰκ ἐγέννησεν', 'G1 G2 G2 G1');
    final translation = numbered('b', 'de', 'zeugte Isaak. Isaak zeugte', 'G1 G2 G2 G1');
    expect(linksInNumbers(source, translation, 0), [
      [0], [1], [2], [3], //
    ]);
    // But two words for one stay together.
    final two = numbered('c', 'de', 'hat gezeugt Isaak und', 'G1 G1 G2 G9');
    expect(linksInNumbers(source, two, 0).take(2), [
      [0], [0], //
    ]);
  });
}
