import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_analysis/folio_analysis.dart';
import 'package:folio_analysis/src/edit_trees.dart';
import 'package:folio_analysis/src/features.dart';
import 'package:folio_analysis/src/hash.dart';
import 'package:folio_analysis/src/json_table.dart';
import 'package:folio_analysis/src/latin.dart';
import 'package:folio_analysis/src/msgpack.dart';
import 'package:folio_analysis/src/names.dart';
import 'package:folio_analysis/src/parser.dart';
import 'package:folio_analysis/src/rules.dart';
import 'package:folio_analysis/src/text.dart';
import 'package:folio_analysis/src/word.dart';
import 'package:test/test.dart';

import 'tiny.dart';

/// Writes MessagePack. [Hash64] becomes a number of 64 bits.
Uint8List pack(Object? value) {
  final out = BytesBuilder();
  void u32(int n) => out.add([n >>> 24 & 255, n >>> 16 & 255, n >>> 8 & 255, n & 255]);
  void write(Object? value) {
    switch (value) {
      case null:
        out.addByte(0xC0);
      case final bool b:
        out.addByte(b ? 0xC3 : 0xC2);
      case final int n when n >= 0 && n < 128:
        out.addByte(n);
      case final int n when n < 0:
        out.addByte(0xD2);
        u32(n);
      case final int n:
        out.addByte(0xCE);
        u32(n);
      case final Hash64 id:
        out.addByte(0xCF);
        u32(id.high);
        u32(id.low);
      case final String s:
        final bytes = utf8.encode(s);
        out
          ..addByte(0xD9)
          ..addByte(bytes.length)
          ..add(bytes);
      case final List<Object?> list:
        out.addByte(0xDD);
        u32(list.length);
        list.forEach(write);
      case final Map<Object?, Object?> map:
        out.addByte(0xDF);
        u32(map.length);
        map.forEach((key, value) {
          write(key);
          write(value);
        });
      default:
        throw ArgumentError(value);
    }
  }

  write(value);
  return out.toBytes();
}

Uint8List json(Object? value) => utf8.encode(jsonEncode(value));

List<Word> run(Component component, List<Word> words) {
  component.run(Document(words)).forEach((_) {});
  return words;
}

void main() {
  // Expected values were recorded from spaCy 3.8.
  group('hashes', () {
    test('number strings as spaCy does', () {
      const known = {
        '': '0x0000000000000000',
        'NOUN': '0x000000000000005c',
        'mark': '0x00000000000001a7',
        'Haus': '0xfe554444bc2275a2',
        'ein längeres Wort': '0x12045fe58275c887',
        'ἀγάπη': '0x224fa795e8c7b913',
        '12345678': '0x890060166fadafa0',
        '😀': '0xc0e8dfba091d8f01',
      };
      known.forEach((text, id) => expect('${idOf(text)}', id, reason: text));
    });

    test('choose the rows of an embedding', () {
      List<int> rows(String text, int seed) {
        final out = List.filled(4, 0);
        embeddingRows(idOf(text), seed, 5000, out, 0);
        return out;
      }

      expect(rows('Haus', 8), [3364, 1197, 1194, 1999]);
      expect(rows('NOUN', 8), [3692, 4333, 1686, 1499]);
      expect(rows('ἀγάπη', 8), [4144, 4293, 2568, 292]);
      expect(rows('', 11), [2976, 2225, 725, 2857]);
      expect(rows('😀', 11), [3299, 251, 239, 3807]);
    });

    test('choose the rows of pieces of words', () {
      List<String> hash(String text) => [
        for (final n in murmur128(utf8.encode(text), 2166136261))
          n.toRadixString(16).padLeft(8, '0'),
      ];
      expect(hash('ab'), ['ab2acfff', '873376fe', '3d9bc0b2', 'a6761579']);
      expect(hash('ἀγάπη'), ['0e398075', '9aeaba3e', '389b0373', '9925e73c']);
      expect(hash('abcdefghijklmnop'), ['7a38135d', 'be48abe0', 'ef425fc1', 'b584bf28']);
      expect(hash('abcdefghijklmnopqrstu'), ['e05fc8db', '131cf016', '1ce53ba1', '17d82a5a']);
    });
  });

  test('words look as they do to spaCy', () {
    const known = {
      'McDonald1799': ('mcdonald1799', 'XxXxxxxdddd'),
      'x²': ('x²', 'xd'),
      'ὈΔΥΣΣΕΎΣ': ('ὀδυσσεύς', 'XXXX'),
      'ΣΑΣ': ('σας', 'XXX'),
      'Σ': ('σ', 'X'),
      'a.Σ': ('a.ς', 'x.X'),
      'İx': ('i̇x', 'Xx'),
      'Ǆ': ('ǆ', 'X'),
      'aaaaaBBBBB': ('aaaaabbbbb', 'xxxxXXXX'),
      '😀😀😀😀😀': ('😀😀😀😀😀', '😀😀😀😀'),
    };
    known.forEach((word, looks) => expect((lower(word), shape(word)), looks, reason: word));
    expect(shape('a' * 120), 'LONG');
    expect(slice('a😀bc', 1, 3), '😀b');
    expect(isSpace(' \n'), isTrue);
    expect(isSpace(''), isFalse);
  });

  group('files', () {
    test('MessagePack', () {
      final long = 'x' * 200;
      final value = {
        'a': [1, 300, -5, null, true, const Hash64(0xFE554444, 0xBC2275A2)],
        'b': {'c': long},
      };
      expect(MsgpackReader(pack(value)).read(), value);
      final reader = MsgpackReader(Uint8List.fromList([...pack(value), 7]))..skip();
      expect(reader.read(), 7);
      expect(reader.atEnd, isTrue);
      // Single precision and long whole numbers.
      expect(MsgpackReader(Uint8List.fromList([0xCA, 0x3F, 0xC0, 0, 0])).read(), 1.5);
      expect(MsgpackReader(Uint8List.fromList([0xD3, ...List.filled(7, 255), 254])).read(), -2);
    });

    test('tables with numbers of strings', () {
      final table = MsgpackTable(
        pack({
          for (final word in ['Haus', 'NOUN', 'ἀγάπη']) keyOf(idOf(word)): word,
        }),
        0,
      );
      expect(table['ἀγάπη'], 'ἀγάπη');
      expect(table['NOUN'], 'NOUN');
      expect(table['Maus'], isNull);
    });

    test('tables in JSON', () {
      final table = JsonTable(
        utf8.encode(r'{"a": {"x": [1, "}"]}, "\u1f00\"": "b\u00e9", "c" : 3 , "": []}'),
      );
      expect(table.length, 4);
      expect(table['a'], {
        'x': [1, '}'],
      });
      expect(table['ἀ"'], 'bé');
      expect(table['c'], 3);
      expect(table[''], isEmpty);
      expect(table['b'], isNull);
      expect(JsonTable(json(<String, String>{}))['a'], isNull);
    });

    test('strings by their numbers', () {
      final wanted = <Hash64, String?>{idOf('ä\n😀'): null, idOf('z'): null};
      findStrings(utf8.encode(r'["b", "\u00e4\n\ud83d\ude00", "c\\"]'), wanted).forEach((_) {});
      expect(wanted, {idOf('ä\n😀'): 'ä\n😀', idOf('z'): null});
    });
  });

  test('edit trees change the ends of words', () {
    // ge-kauf-t becomes kauf-en: cut ge off, put en for t.
    final trees = EditTrees(
      pack({
        'trees': [
          {'orig': idOf('ge'), 'subst': 0},
          {'orig': idOf('t'), 'subst': idOf('en')},
          {'prefix_len': 2, 'suffix_len': 1, 'prefix_tree': 0, 'suffix_tree': 1},
          {'prefix_len': 0, 'suffix_len': 0, 'prefix_tree': 0xFFFFFFFF, 'suffix_tree': 0xFFFFFFFF},
        ],
      }),
    );
    final wanted = trees.wanted;
    expect(wanted.keys, {idOf('ge'), idOf('t'), idOf('en')});
    findStrings(json(['en', 'ge', 't']), wanted).forEach((_) {});
    trees.fill(wanted);
    expect(trees.apply(2, 'gekauft'), 'kaufen');
    expect(trees.apply(2, 'verkauft'), isNull);
    expect(trees.apply(2, 'ge'), isNull);
    expect(trees.apply(3, '😀'), '😀');
  });

  group('trees', () {
    test('moves build a tree', () {
      // The cat sleeps. It snores.
      final state = ParserState(4);
      state
        ..apply(Move.shift, '')
        ..apply(Move.left, 'det')
        ..apply(Move.shift, '')
        ..apply(Move.left, 'nsubj');
      expect(state.allows(Move.reduce), isFalse);
      expect(state.allows(Move.left), isFalse);
      expect(state.allows(Move.stop), isTrue);
      state
        ..apply(Move.shift, '')
        ..apply(Move.reduce, '')
        ..apply(Move.shift, '')
        ..apply(Move.reduce, '');
      expect(state.isFinal, isTrue);
      final tree = state.tree;
      expect(tree.heads, [1, 2, 2, 3]);
      expect(tree.labels, ['det', 'nsubj', 'ROOT', 'ROOT']);
      expect(tree.starts, [true, false, false, true]);
    });

    test('a word without a head goes back to the buffer', () {
      final state = ParserState(3)
        ..apply(Move.shift, '')
        ..apply(Move.shift, '')
        ..apply(Move.reduce, '');
      expect(state.buffer(0), 1);
      expect(state.stack(0), 0);
      expect(state.allows(Move.shift), isFalse, reason: 'it would go round in circles');
      expect(state.allows(Move.right), isTrue);
    });

    test('known sentences are kept', () {
      final state = ParserState(3, [true, false, true])..apply(Move.shift, '');
      expect(state.allows(Move.reduce), isFalse);
      state.apply(Move.right, 'x');
      expect(
        [state.allows(Move.shift), state.allows(Move.left), state.allows(Move.right)],
        [false, false, false],
      );
      expect(state.allows(Move.reduce), isTrue);
    });

    test('branches that cross go to their true heads', () {
      final tree = Tree([1, 1, 1, 1], ['nsubj', 'ROOT', 'xcomp', 'obj||xcomp'])
        ..uncross((_) => false);
      expect(tree.heads, [1, 1, 1, 2]);
      expect(tree.labels.last, 'obj');
      expect(tree.starts, [true, false, false, false]);
    });

    test('moves are in the order of the training', () {
      final file = pack({
        'moves': jsonEncode({
          '0': {'': 5},
          '1': {'': 5},
          '2': {'a': 2, 'b': 7, 'c': 2, 'new': -1},
          '3': {'a': 1, 'new': -1},
          '4': {'ROOT': 3},
        }),
      });
      expect(readMoves(file).map((m) => '${m.$1.name} ${m.$2}'.trim()), [
        ...['shift', 'reduce', 'left b', 'left c', 'left a', 'right a', 'stop ROOT'],
        ...['left new', 'right new'],
      ]);
    });
  });

  group('names', () {
    const moves = [
      (NameMove.unknown, ''),
      (NameMove.begin, 'PER'),
      (NameMove.inside, 'PER'),
      (NameMove.inside, 'LOC'),
      (NameMove.last, 'PER'),
      (NameMove.alone, 'LOC'),
      (NameMove.alone, ''),
      (NameMove.none, ''),
    ];
    NameBuilding names(int length, {Set<int> starts = const {0}, Set<int> spaces = const {}}) =>
        NameBuilding(length, moves, starts: starts.contains, isSpace: spaces.contains);
    List<int> allowed(NameBuilding names) {
      final marks = Uint8List(moves.length);
      names.mark(marks);
      return [
        for (final (i, m) in marks.indexed)
          if (m == 1) i,
      ];
    }

    List<int> seen(NameBuilding names) {
      final out = Int32List(3);
      names.look(out);
      return out;
    }

    test('are built word by word', () {
      final four = names(4);
      expect(
        [allowed(four), seen(four)],
        [
          [1, 5, 7],
          [0, -1, -1],
        ],
      );
      four.take(1);
      // A name that has begun goes on, with the same label.
      expect(
        [allowed(four), seen(four)],
        [
          [2, 4],
          [1, 0, 0],
        ],
      );
      four.take(2);
      expect(
        [allowed(four), seen(four)],
        [
          [2, 4],
          [2, 0, 1],
        ],
      );
      four.take(4);
      expect(
        [allowed(four), seen(four)],
        [
          [5, 7],
          [3, -1, -1],
        ],
        reason: 'nothing can follow',
      );
      four.take(5);
      expect(
        [four.isFinal, seen(four)],
        [
          true,
          [-1, -1, -1],
        ],
      );
      expect(four.labels, ['PER', 'PER', 'PER', 'LOC']);
    });

    test('end with the sentence, and do not begin with a space', () {
      expect(allowed(names(2, starts: {0, 1})), [5, 7]);
      expect(allowed(names(2, spaces: {0})), [7]);
      final open = names(3, starts: {0, 2})..take(1);
      expect(allowed(open), [4]);
    });
  });

  test('Latin names are looked for without the difference of u and v', () {
    final document = Document([Word('Iuvenalis', true), Word('Jovem', false)]);
    document.features = [for (final w in document.words) Lexicon(null).of(w.text, w.space)];
    LatinNorms().run(document).toList();
    expect(document.features.map((f) => f.norm), ['iuuenalis', 'iouem']);
    expect(document.features.first[Feature.norm], idOf('iuuenalis'));
    expect(document.features.first[Feature.lower], idOf('iuvenalis'));
  });

  group('rules', () {
    Word word(String text, String pos, [String morph = '']) => Word(text, true)
      ..pos = pos
      ..morph = morph;

    test('for English lemmas', () {
      final file = pack({
        'lemma_rules': {
          keyOf(idOf('noun')): [
            ['s', ''],
            ['ses', 's'],
          ],
        },
        'lemma_index': {
          keyOf(idOf('noun')): ['house', 'bus'],
        },
        'lemma_exc': {
          keyOf(idOf('noun')): {
            'mice': ['mouse'],
          },
        },
      });
      final rules = RuleLemmatizer(Lookups(file), 'en', byRules: true, overwrite: false);
      final words = run(rules, [
        word('Houses', 'NOUN', 'Number=Plur'),
        word('buses', 'NOUN', 'Number=Plur'),
        word('mice', 'NOUN', 'Number=Plur'),
        word('Glass', 'NOUN', 'Number=Sing'),
        word('Rome', 'PROPN'),
        word('Of', 'ADP'),
        word('done', 'VERB')..lemma = 'do',
      ]);
      expect(words.map((w) => w.lemma), ['house', 'bus', 'mouse', 'glass', 'Rome', 'of', 'do']);
    });

    test('for lemmas by frequency', () {
      Map<String, Object?> entry(String lemma, String pos, int n, [String? tense]) => {
        'form': 'x',
        'lemma': lemma,
        'upos': pos,
        'frequency': n,
        'Tense': ?tense,
      };
      final table = JsonTable(
        json({
          'x': [
            entry('a', 'NOUN', 9),
            entry('b', 'VERB', 1, 'Past'),
            entry('c', 'VERB', 5, 'Pres'),
          ],
        }),
      );
      final part = FrequencyLemmatizer(
        table,
        JsonTable(json({'y': 'why'})),
        overwrite: true,
        lookupFirst: true,
      );
      final words = run(part, [
        word('X', 'NOUN'),
        word('x', 'VERB', 'Tense=Past'),
        word('x', 'VERB', 'Tense=Fut'),
        word('x', 'ADJ'),
        word('Y', 'ADJ')..lemma = 'u',
        word('Z', 'ADJ')..lemma = 'u',
      ]);
      expect(words.map((w) => w.lemma), ['a', 'b', 'c', 'a', 'why', 'u']);
    });

    test('that change attributes', () {
      final part = AttributeRuler(
        pack([
          {
            'patterns': [
              [
                {
                  'LOWER': {
                    'IN': ['to'],
                  },
                },
                {'TAG': 'VB'},
              ],
            ],
            'attrs': {'POS': 'PART', 'MORPH': 'X=Y'},
            'index': 0,
          },
          {
            'patterns': [
              [
                {'IS_SPACE': true},
              ],
              [
                {
                  'ORTH': {'REGEX': r'^\d+$'},
                },
              ],
            ],
            'attrs': {'POS': 'NUM', 'MORPH': '_'},
            'index': 0,
          },
        ]),
      );
      final words = run(part, [
        word('To', 'ADP'),
        word('go', 'VERB')..tag = 'VB',
        word('to', 'ADP'),
        word('17', 'X', 'A=B'),
      ]);
      expect(words.map((w) => '${w.pos} ${w.morph}'), ['PART X=Y', 'VERB ', 'ADP ', 'NUM ']);
    });
  });

  group('Latin', () {
    test('spelling and endings', () {
      expect(plainLatin('Jūlĭæ Vœ'), 'Iuliae Uoe');
      expect(encliticIn('uirumque'), 5);
      expect(encliticIn('Itaque'), -1);
      expect(encliticIn('que'), -1);
      expect(latinNorm('Vjx'), 'uix');
    });

    test('sentences begin after quotes and not within brackets', () {
      List<bool> starts(List<(String, bool, bool)> words) => run(SentenceFixes(), [
        for (final (text, space, start) in words) Word(text, space)..starts = start,
      ]).map((w) => w.starts!).toList();

      expect(
        starts([
          ('sum', false, true),
          ('.', false, false),
          ('"', true, true),
          ('Quos', true, false),
        ]),
        [true, false, false, true],
      );
      expect(
        starts([('sum', false, true), ('?', false, false), ("'", true, false), ('Q', true, false)]),
        [true, false, false, true],
      );
      expect(
        starts([('(', false, true), ('o', false, false), ('!', false, false), (')', true, true)]),
        [true, false, false, false],
      );
      expect(
        starts([('a', false, true), ('.', true, false), ('"', false, false), ('Q', true, true)]),
        [true, false, true, false],
      );
    });

    test('corrections', () {
      final words = run(LatinFixes(), [
        Word('uirum', false)..lemma = 'uir',
        Word('que', true)..isEnclitic = true,
        Word('est', true)
          ..lemma = 'sum'
          ..pos = 'VERB',
        Word('sequi', true)
          ..lemma = 'sequor'
          ..pos = 'VERB'
          ..tag = 'verb',
      ]);
      expect(words.map((w) => w.pos), ['', 'CCONJ', 'AUX', 'VERB']);
      expect(words[1].head, 0);
      expect(words[3].tag, 'verb/deponent');
    });
  });

  group('a whole pipeline', () {
    final wheel = base64Decode(tinyWheel);
    final expected = (jsonDecode(tinyResults) as List<Object?>).cast<Map<String, Object?>>();
    List<List<Object?>> rows(List<TokenAnalysis> tokens) => [
      for (final t in tokens)
        [t.lemma, t.upos, t.feats, t.tag, t.head, t.relation, t.startsSentence, t.name],
    ];

    test('finds the same as spaCy', () {
      final pipeline = SpacyPipeline(wheel);
      expect((pipeline.name, pipeline.version, pipeline.licence), ('de_tiny', '0.0.1', 'CC0'));
      expect(pipeline.skipped, isEmpty);
      expect(pipeline.findsNames, isTrue);
      for (final text in expected) {
        final found = pipeline.analyse(
          (text['words']! as List<Object?>).cast(),
          (text['spaces']! as List<Object?>).cast(),
          sentences: (text['sentences'] as List<Object?>?)?.cast(),
        );
        expect(rows(found), text['tokens']);
      }
      expect(pipeline.analyse([], []), isEmpty);
      expect(() => pipeline.analyse(['a'], []), throwsArgumentError);
    });

    test('and also step by step', () async {
      final pipeline = await SpacyPipeline.open(wheel);
      final text = expected.first;
      final words = (text['words']! as List<Object?>).cast<String>();
      final spaces = (text['spaces']! as List<Object?>).cast<bool>();
      expect(rows(await pipeline.analyseGently(words, spaces)), text['tokens']);
      final job = pipeline.begin(words, spaces);
      expect(() => job.result, throwsStateError);
      while (job.step()) {}
      expect(rows(job.result), text['tokens']);
    });

    test('refuses other files', () {
      expect(() => SpacyPipeline(Uint8List(30)), throwsA(anything));
    });
  });
}
