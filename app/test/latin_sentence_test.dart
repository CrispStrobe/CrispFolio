import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/latin_bert.dart';
import 'package:crispfolio/parts/crisp_nlp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class _Offline extends FakeModels {
  @override
  bool canHold(LocalModel model) => false;
}

class _Syntax extends FakeModels {
  final inputs = <String>[];

  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) async {
    inputs.add(text);
    return parseCrispNlp(
      text,
      jsonEncode({
        'text': text,
        'tokens': [
          for (final (word, start, end, pos, dep)
              in text == 'Legi potest.'
                  ? [
                      ('Legi', 0, 4, 'VERB', 'other'),
                      ('potest', 5, 11, 'VERB', 'root'),
                      ('.', 11, 12, 'PUNCT', 'punct'),
                    ]
                  : text.startsWith('«')
                  ? [
                      ('«', 0, 2, 'PUNCT', 'punct'),
                      ('terra', 2, 7, 'NOUN', 'nsubj'),
                      ('movet', 8, 13, 'VERB', 'root'),
                      ('terra.»', 14, 22, 'NOUN', 'obl'),
                    ]
                  : text == 'omnis terra.'
                  ? [
                      ('omnis', 0, 5, 'ADJ', 'amod'),
                      ('terra', 6, 11, 'NOUN', 'root'),
                      ('.', 11, 12, 'PUNCT', 'punct'),
                    ]
                  : text == 'inter maria.'
                  ? [
                      ('inter', 0, 5, 'ADP', 'case'),
                      ('maria', 6, 11, 'PROPN', 'obl'),
                      ('.', 11, 12, 'PUNCT', 'punct'),
                    ]
                  : text == 'Ne volent.'
                  ? [
                      ('Ne', 0, 2, 'SCONJ', 'mark'),
                      ('volent', 3, 9, 'VERB', 'root'),
                      ('.', 9, 10, 'PUNCT', 'punct'),
                    ]
                  : text == 'Isaac autem genuit Jacob.'
                  ? [
                      ('Isaac', 0, 5, 'PROPN', 'nsubj'),
                      ('autem', 6, 11, 'PART', 'other'),
                      ('genuit', 12, 18, 'VERB', 'root'),
                      ('Jacob', 19, 24, 'NOUN', 'nsubj'),
                      ('.', 24, 25, 'PUNCT', 'punct'),
                    ]
                  : text == 'Terra bona est.'
                  ? [
                      ('Terra', 0, 5, 'NOUN', 'nsubj'),
                      ('bona', 6, 10, 'ADJ', 'root'),
                      ('est', 11, 14, 'AUX', 'other'),
                      ('.', 14, 15, 'PUNCT', 'punct'),
                    ]
                  : [
                      ('Deus', 0, 4, 'NOUN', 'nsubj'),
                      ('creavit', 5, 12, 'VERB', 'root'),
                      ('.', 12, 13, 'PUNCT', 'punct'),
                    ])
            {
              'text': word,
              'start': start,
              'end': end,
              'pos': pos,
              'dep': dep,
              'head': text.startsWith('«') || text.startsWith('Isaac ') ? 2 : 1,
              'segments': <String>[],
            },
        ],
      }),
    );
  }
}

Future<Shelf> _open(
  WidgetTester tester,
  FakeModels models,
  String text,
  int token, {
  ValueChanged<int>? onWord,
  ImportResult? dictionary,
  String? editionGloss,
  String? focusWord,
}) async {
  final builder = PackBuilder(info('book', 'la', 'bible'));
  if (editionGloss == null) {
    addPassage(builder, 'GEN.1.1', text);
  } else {
    builder
      ..passage('GEN.1.1')
      ..token(text, layers: {'gloss': editionGloss});
  }
  final shelf = await shelfWith([ImportResult(builder), ?dictionary], models: models);
  final pack = await shelf.open('book');
  if (focusWord != null) {
    token = [
      for (var i = pack.start(0); i < pack.end(0); i++)
        if (pack.layer('text')!.value(i) == focusWord) i,
    ].single;
  }
  await tester.pumpWidget(
    ShelfScope(
      shelf: shelf,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 285,
              child: PassageNlp(pack, 0, selectedToken: token, onWord: onWord),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Study this sentence'));
  return shelf;
}

void main() {
  const fixture = String.fromEnvironment('GEORGES_PASSAGES_BASE64');
  if (fixture.isNotEmpty) {
    final cases = (jsonDecode(utf8.decode(base64Decode(fixture))) as List).cast<Json>();
    test('Passage sample includes both candidate errors and confirmed matches', () {
      expect(cases.where((row) => row['category'] == 'mismatch'), isNotEmpty);
      expect(cases.where((row) => row['matched'] == true), isNotEmpty);
    });
    for (final row in cases) {
      testWidgets('Passage target ${row['ref']}', (tester) async {
        final token = row['token'] as Json;
        final word = token['text'] as String;
        await _open(tester, _Offline(), row['text'] as String, 0, focusWord: word);
        await tapVisible(tester, find.text('Glosses'));
        List<Json> requests() {
          final hits = <Json>[];
          for (final request in tester.widgetList<LatinBert>(find.byType(LatinBert))) {
            final bytes = utf8.encode(request.text);
            for (final t in request.tokens) {
              expect(utf8.decode(bytes.sublist(t['start'] as int, t['end'] as int)), t['text']);
              if (t['text'] == word &&
                  (t['lemma'] as String).toLowerCase().replaceAll('v', 'u') == token['lemma']) {
                hits.add(t);
              }
            }
          }
          return hits;
        }

        var hits = requests();
        if (row['matched'] == true && hits.isEmpty) {
          // A form shared by distinct lemmas needs an explicit reading offline.
          final options = latinStudyReadings(word);
          expect(options.map((r) => r.lemma).toSet().length, greaterThan(1));
          final lemma = options
              .firstWhere((r) => r.lemma.toLowerCase().replaceAll('v', 'u') == token['lemma'])
              .lemma;
          await tapVisible(tester, find.byTooltip('Choose a reading for $word'));
          await tapVisible(
            tester,
            find
                .ancestor(
                  of: find.textContaining(' · $lemma · '),
                  matching: find.byType(CheckedPopupMenuItem<int>),
                )
                .first,
          );
          hits = requests();
        }
        if (row['category'] == 'mismatch') expect(hits, isEmpty);
        if (row['matched'] == true) expect(hits, hasLength(1));
      });
    }
  }

  testWidgets('aligned syntax narrows a cross-class homograph only while visible', (tester) async {
    await _open(tester, _Syntax(), 'Legi potest.', 0);
    await tapVisible(tester, find.text('Glosses'));
    Iterable<Json> hits() => tester
        .widgetList<LatinBert>(find.byType(LatinBert))
        .expand((b) => b.tokens)
        .where((t) => t['text'] == 'Legi');
    expect(hits(), isEmpty);
    await tapVisible(tester, find.textContaining('· Syntax'));
    expect(hits().single['lemma'], 'lego');
    expect(hits().single['pos'], 'VERB');
    await tapVisible(tester, find.text('Hide syntax'));
    expect(hits(), isEmpty);
  });

  testWidgets(
    'compare combines a supported WordNet reading with an independent Georges abstention',
    (tester) async {
      final requests = <String>[];
      await http.runWithClient(
        () async {
          final dictionary = PackBuilder(entryOf('lewis-short').info())
            ..passage('creo')
            ..token('creo', layers: {'lemma': 'creo'})
            ..token('creo (verb.)')
            ..token('I. produce, create')
            ..token('II. elect');
          final shelf = await _open(
            tester,
            _Offline(),
            'creavit et creavit.',
            0,
            dictionary: ImportResult(dictionary),
          );
          final wn = importTeiDictionary(
            '<TEI><entry><form><orth>creo</orth></form><sense><def>[noun] a king [verb] create or produce [verb] elect</def></sense></entry></TEI>',
            info('latin-wordnet', 'la', 'lexicon'),
          );
          await shelf.add(wn.pack.build());
          await tester.pumpAndSettle();
          await tapVisible(tester, find.text('Glosses'));
          expect(requests, isEmpty);
          await tapVisible(tester, find.textContaining('Send this sentence to local Latin BERT'));
          await tapVisible(tester, find.text('Georges · Lewis & Short · WordNet'));
          expect(requests, ['/v1/georges', '/v1/latin-senses']);
          expect(find.text('No clear meaning found in Georges.'), findsOneWidget);
          expect(find.text('creavit (#1) · I. produce, create'), findsOneWidget);
          expect(
            find.text('creavit (#1) · Possible WordNet sense · [verb] create or produce'),
            findsOneWidget,
          );
          expect(find.textContaining('creavit (#3) · Possible'), findsNothing);
          expect(find.text('WordNet · creo · 2'), findsOneWidget);
          await tapVisible(tester, find.byTooltip('Choose a dictionary'));
          await tapVisible(
            tester,
            find.widgetWithText(CheckedPopupMenuItem<int>, 'Title of latin-wordnet'),
          );
          await tapVisible(
            tester,
            find.byTooltip('Look up creavit in Title of latin-wordnet').last,
          );
          await tapVisible(tester, find.text('[verb] elect'));
          expect(find.text('Title of latin-wordnet · creo · [verb] elect'), findsOneWidget);
          expect(requests, hasLength(2));
        },
        () => MockClient((request) async {
          requests.add(request.url.path);
          if (request.url.path == '/v1/georges') {
            return http.Response(
              jsonEncode({
                'model': 'georges-1843-v1',
                'source': 'georges-1843',
                'results': <Json>[],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'model': 'latin-bert-ls-v1',
              'source': 'lewis-short',
              'results': [
                {
                  'start': 0,
                  'end': 7,
                  'text': 'creavit',
                  'lemma': 'creo',
                  'key': 'creo',
                  'section': 'I',
                  'gap': 0.04,
                },
              ],
            }),
            200,
          );
        }),
      );
    },
  );

  testWidgets('Georges abstention opens a local dictionary without another request', (
    tester,
  ) async {
    var requests = 0;
    await http.runWithClient(
      () async {
        await _open(
          tester,
          _Offline(),
          'Pompeius amat nos.',
          1,
          dictionary: importTeiDictionary(
            '<TEI><entry><form><orth>amo</orth></form><sense><def>lieben</def></sense></entry></TEI>',
            info('private', 'la', 'lexicon'),
          ),
        );
        await tapVisible(tester, find.text('Glosses'));
        await tapVisible(tester, find.textContaining('Send this sentence to local Latin BERT'));
        expect(find.text('No clear meaning found in Georges.'), findsOneWidget);
        await tapVisible(tester, find.byTooltip('Choose a dictionary'));
        await tapVisible(
          tester,
          find.widgetWithText(CheckedPopupMenuItem<int>, 'Title of private'),
        );
        await tapVisible(tester, find.byTooltip('Look up amat in Title of private'));
        await tapVisible(tester, find.text('lieben'));
        expect(find.text('Title of private · amo · lieben'), findsOneWidget);
        expect(requests, 1);
      },
      () => MockClient((request) async {
        requests++;
        expect(request.url.path, '/v1/georges');
        return http.Response(
          jsonEncode({'model': 'georges-1843-v1', 'source': 'georges-1843', 'results': <Json>[]}),
          200,
        );
      }),
    );
  });

  Future<void> openPrivate(WidgetTester tester, {String? editionGloss}) async {
    await _open(
      tester,
      _Offline(),
      editionGloss == null ? 'creavit et creavit.' : 'creavit',
      0,
      editionGloss: editionGloss,
      dictionary: importTeiDictionary(
        '<TEI><entry n="crĕo"><form><orth>creo</orth></form><gramGrp>avi, atum</gramGrp>'
        '<sense><def>erschaffen</def><note>source note</note></sense>'
        '<sense><cit type="translation"><quote>erwählen</quote></cit></sense></entry></TEI>',
        info('private', 'la', 'lexicon'),
      ),
    );
    await tapVisible(tester, find.text('Glosses'));
    await tapVisible(tester, find.byTooltip('Sentence dictionary'));
    await tapVisible(tester, find.widgetWithText(CheckedPopupMenuItem<int>, 'Title of private'));
    await tapVisible(tester, find.byTooltip('Look up creavit in Title of private').last);
  }

  testWidgets('a private definition applies to one occurrence until reset', (tester) async {
    await openPrivate(tester);
    expect(find.widgetWithText(TextButton, 'source note'), findsNothing);
    expect(find.widgetWithText(TextButton, 'avi, atum'), findsNothing);
    await tapVisible(tester, find.text('2. erwählen'));
    final chosen = find.text('Title of private · crĕo · 2. erwählen');
    expect(chosen, findsOneWidget);
    final targets = tester.widget<LatinBert>(find.byType(LatinBert)).tokens;
    expect(targets.where((t) => t['text'] == 'creavit').single['start'], 0);
    expect(jsonEncode(targets), isNot(contains('erwählen')));
    await tapVisible(tester, find.byTooltip('Sentence dictionary'));
    await tapVisible(tester, find.widgetWithText(CheckedPopupMenuItem<int>, 'Default glosses'));
    expect(chosen, findsOneWidget);
    await tapVisible(tester, find.byTooltip('Automatic suggestion'));
    expect(chosen, findsNothing);
    expect(
      tester.widget<LatinBert>(find.byType(LatinBert)).tokens.where((t) => t['text'] == 'creavit'),
      hasLength(2),
    );
  });
  testWidgets('an edition gloss keeps private definitions read-only', (tester) async {
    await openPrivate(tester, editionGloss: 'Edition gloss');
    expect(find.widgetWithText(TextButton, '2. erwählen'), findsNothing);
    await tapVisible(tester, find.text('Close'));
    expect(find.text('Edition gloss'), findsOneWidget);
  });
  testWidgets('Georges reveals model inputs for the selected sense locally', (tester) async {
    var requests = 0;
    await http.runWithClient(
      () async {
        await _open(tester, _Offline(), 'Deus creavit caelum.', 1);
        await tapVisible(tester, find.text('Glosses'));
        await tapVisible(tester, find.textContaining('Send this sentence to local Latin BERT'));
        expect(find.text('mundum creavit'), findsNothing);
        await tapVisible(tester, find.text('Why this meaning?'));
        expect(find.text('mundum creavit'), findsOneWidget);
        expect(find.text('Cosine similarity · 0.910'), findsOneWidget);
        expect(find.text('creavit terram'), findsOneWidget);
        expect(requests, 1);
      },
      () => MockClient((request) async {
        requests++;
        final payload = jsonDecode(request.body) as Json;
        final t = (payload['tokens'] as List).cast<Json>().singleWhere(
          (v) => v['text'] == 'creavit',
        );
        const id = 'georges-1843.28179890.tl513-7.1';
        return http.Response(
          jsonEncode({
            'model': 'georges-1843-v1',
            'source': 'georges-1843',
            'results': [
              {
                ...t,
                'id': id,
                'definition': 'erschaffen',
                'reviewed': true,
                'gap': .04,
                'url': 'https://www.e-rara.ch/zut/content/pageview/28180404',
                'alternatives': <Json>[],
                'model_examples': [
                  {'id': id, 'text': 'mundum creavit', 'cosine': .91},
                  {'id': id, 'text': 'creavit terram', 'cosine': .86},
                ],
              },
            ],
          }),
          200,
        );
      }),
    );
  });

  testWidgets('Georges is independent of Lewis and Short and validates source and bytes', (
    tester,
  ) async {
    await _open(tester, _Offline(), '«Deus creavit caelum et terram.»', 1);
    await tapVisible(tester, find.text('Glosses'));
    final targets = tester.widget<LatinBert>(find.byType(LatinBert)).tokens;
    final token = targets.singleWhere((t) => t['text'] == 'creavit');
    expect(token['start'], 7);
    expect(token['lemma'], 'creo');
    expect(token['pos'], 'VERB');
    const id = 'georges-1843.28179890.tl513-7';
    final row = <String, dynamic>{
      ...token,
      'id': '$id.1',
      'definition': 'erschaffen',
      'gap': 0.051,
      'reviewed': true,
      'url': 'https://www.e-rara.ch/zut/content/pageview/28180404',
      'alternatives': [
        {'id': '$id.4', 'definition': 'erwählen', 'reviewed': true},
      ],
    };
    List<GeorgesHint> resolve(List<Json> results) => georgesHints(targets, {
      'model': 'georges-1843-v1',
      'source': 'georges-1843',
      'results': results,
    });
    final hint = resolve([row]).single;
    expect(hint.examples, isEmpty);
    final first = {'id': '$id.1', 'text': 'mundum creavit', 'cosine': .9};
    final second = {'id': '$id.1', 'text': 'creavit terram', 'cosine': .7};
    for (final invalid in [
      [first],
      [first, first],
      [second, first],
      [
        first,
        {...second, 'id': '$id.4'},
      ],
      [
        first,
        {...second, 'cosine': double.nan},
      ],
    ]) {
      expect(
        resolve([
          {...row, 'model_examples': invalid},
        ]).single.examples,
        isEmpty,
      );
    }
    expect(
      resolve([
        {
          ...row,
          'reviewed': false,
          'model_examples': [first, second],
        },
      ]).single.examples,
      isEmpty,
    );
    expect(hint.definition, 'erschaffen');
    expect(hint.alternatives, ['erwählen']);
    expect(resolve([row, row]), isEmpty);
    for (final change in <Json>[
      {'start': 6},
      {'lemma': 'creon'},
      {'id': 'n11543.1'},
      {'url': 'https://example.org/'},
      {'gap': 0.003},
    ]) {
      expect(
        resolve([
          {...row, ...change},
        ]),
        isEmpty,
      );
    }
  });

  testWidgets('Latin BERT matches a numbered article and a unique byte range only', (tester) async {
    final dictionary = PackBuilder(entryOf('lewis-short').info())
      ..passage('in')
      ..token('in', layers: {'lemma': 'in'})
      ..token('1. in (prep.)')
      ..token('I. With abl.')
      ..token('II. With acc.');
    final shelf = await _open(
      tester,
      _Offline(),
      'In urbe manet et in urbem venit.',
      0,
      dictionary: ImportResult(dictionary),
    );
    expect(find.byType(LatinBert), findsNothing);
    await tapVisible(tester, find.text('Glosses'));
    final targets = tester.widget<LatinBert>(find.byType(LatinBert)).tokens;
    final occurrences = targets.where((t) => t['lemma'] == 'in').toList();
    expect(occurrences.map((t) => t['start']), [0, 17]);
    final pack = await shelf.open('lewis-short');
    final result = <String, dynamic>{
      ...occurrences.last,
      'key': 'in1',
      'section': 'II',
      'gap': 0.04,
    };
    List<String> resolve(List<Json> results) => latinBertHints(pack, targets, {
      'source': 'lewis-short',
      'model': 'latin-bert-ls-v1',
      'results': results,
    });
    expect(resolve([result]), ['in (#5) · II. With acc.']);
    expect(resolve([result, result]), isEmpty);
    for (final change in <Json>[
      {'key': 'in2'},
      {'key': 'in'},
      {'gap': 0.001},
      {'text': 'In'},
      {'end': 20},
      {'section': 'III'},
    ]) {
      expect(
        resolve([
          {...result, ...change},
        ]),
        isEmpty,
      );
    }
  });

  testWidgets('gender agreement stays separate from the common adjective', (tester) async {
    await _open(tester, _Offline(), 'omnis terra.', 0);
    expect(find.textContaining('nominative, singular, common'), findsOneWidget);
    expect(find.text('Possible agreement with terra (feminine)'), findsOneWidget);
  });

  testWidgets('a predicted adjective requires an aligned noun for agreement', (tester) async {
    await _open(tester, _Syntax(), 'omnis terra.', 0);
    await tapVisible(tester, find.textContaining('· Syntax'));
    expect(find.text('Possible agreement with terra (feminine)'), findsOneWidget);
  });

  testWidgets('the offline sentence gloss distinguishes Maria from the seas she sails', (
    tester,
  ) async {
    await _open(tester, _Offline(), 'Maria navigat et vos maria navigatis.', 0);
    await tapVisible(tester, find.text('Glosses'));
    expect(find.textContaining(' · seas'), findsOneWidget);
    expect(find.textContaining('Mary or Miriam'), findsOneWidget);
  });

  testWidgets('a reading choice changes only one occurrence and can be reset', (tester) async {
    final shelf = await _open(tester, _Offline(), 'maria et maria.', 0);
    await tapVisible(tester, find.text('Glosses'));
    final menus = find.byTooltip('Choose a reading for maria');
    expect(menus, findsNWidgets(2));
    expect(find.textContaining('Mary or Miriam'), findsNWidgets(2));
    await tapVisible(tester, menus.last);
    Finder menuItem(String label) => find.ancestor(
      of: find.textContaining(label),
      matching: find.byType(CheckedPopupMenuItem<int>),
    );
    await tapVisible(tester, menuItem('mare · noun · accusative'));
    expect(find.text('Your reading'), findsOneWidget);
    expect(find.textContaining('Mary or Miriam'), findsOneWidget);
    expect(find.textContaining(' · seas'), findsOneWidget);
    await tapVisible(tester, menus.last);
    await tapVisible(tester, menuItem('Automatic suggestion'));
    expect(find.text('Your reading'), findsNothing);
    expect(find.textContaining('Mary or Miriam'), findsNWidgets(2));
    expect((await shelf.open('book')).passageText(0), 'maria et maria.');
  });

  testWidgets('a list in Nehemiah gives seas as the offline sentence gloss', (tester) async {
    await _open(tester, _Offline(), 'maria, et omnia quæ in eis sunt.', 0);
    await tapVisible(tester, find.text('Glosses'));
    expect(find.textContaining(' · seas'), findsOneWidget);
    expect(find.textContaining('Mary or Miriam'), findsNothing);
  });

  testWidgets('a predicted proper name preserves the phrase gloss for inter maria', (tester) async {
    await _open(tester, _Syntax(), 'inter maria.', 1);
    await tapVisible(tester, find.text('Glosses'));
    await tapVisible(tester, find.textContaining('· Syntax'));
    expect(find.textContaining(' · seas'), findsOneWidget);
    expect(find.textContaining('Mary or Miriam'), findsNothing);
    expect(find.byTooltip('Suggestions ranked by CrispNLP syntax'), findsNothing);
  });

  testWidgets('a predicted ne clause changes only the order of the two volent readings', (
    tester,
  ) async {
    await _open(tester, _Syntax(), 'Ne volent.', 1);
    String senses() => tester.widget<Text>(find.textContaining('volāre · fly')).data!;
    final original = senses();
    expect(original.indexOf('velle · want'), lessThan(original.indexOf('volāre · fly')));
    await tapVisible(tester, find.textContaining('· Syntax'));
    final ranked = senses();
    expect(ranked.indexOf('volāre · fly'), lessThan(ranked.indexOf('velle · want')));
    await tapVisible(tester, find.text('Hide syntax'));
    expect(senses(), original);
  });

  testWidgets('sentence readings keep the sense of each volent analysis', (tester) async {
    await _open(tester, _Offline(), 'Volent.', 0);
    expect(find.textContaining('velle · want, be willing'), findsOneWidget);
    expect(find.textContaining('volāre · fly'), findsOneWidget);
    await tapVisible(tester, find.text('Glosses'));
    expect(find.textContaining('want or fly'), findsNothing);
  });

  testWidgets('capitalized noun homographs keep possible names unglossed until selected', (
    tester,
  ) async {
    String line(String gloss, String rank) =>
        "${'silv'.padRight(76)}${'N 1 1 F T'.padRight(24)}X X X $rank O $gloss;";
    final dictionary = importWordsLexicon(
      [line('forest', 'A'), line('woodland', 'D')].join('\n'),
      entryOf('whitaker-la').info(),
    );
    await _open(tester, _Offline(), 'Silvam vidit.', 0, dictionary: dictionary);
    await tapVisible(tester, find.text('Glosses'));
    final forest = find.text('WORDS (EN) · silva · forest');
    expect(forest, findsNothing);
    await tapVisible(tester, find.byTooltip('Choose a meaning for Silvam'));
    await tapVisible(
      tester,
      find.ancestor(of: find.text('forest'), matching: find.byType(CheckedPopupMenuItem<int>)),
    );
    expect(forest, findsOneWidget);
  });

  testWidgets('homograph choices are local to the selected occurrence and resettable', (
    tester,
  ) async {
    String line(String gloss, String rank) =>
        "${'silv'.padRight(76)}${'N 1 1 F T'.padRight(24)}X X X $rank O $gloss;";
    final dictionary = importWordsLexicon(
      [line('forest', 'A'), line('woodland', 'D')].join('\n'),
      entryOf('whitaker-la').info(),
    );
    final shelf = await _open(tester, _Offline(), 'silvam et silvam.', 0, dictionary: dictionary);
    await tapVisible(tester, find.text('Glosses'));
    final menus = find.byTooltip('Choose a meaning for silvam');
    final forest = find.text('WORDS (EN) · silva · forest');
    final woodland = find.text('WORDS (EN) · silva · woodland');
    expect(menus, findsNWidgets(2));
    expect(forest, findsNWidgets(2));
    await tapVisible(tester, menus.last);
    Finder meaning(String text) =>
        find.ancestor(of: find.text(text), matching: find.byType(CheckedPopupMenuItem<int>));
    await tapVisible(tester, meaning('woodland'));
    expect(woodland, findsOneWidget);
    expect(forest, findsOneWidget);
    await tapVisible(tester, menus.last);
    await tapVisible(tester, meaning('Automatic suggestion'));
    expect(forest, findsNWidgets(2));
    expect((await shelf.open('book')).passageText(0), 'silvam et silvam.');
  });

  testWidgets('sentence glosses use the installed dictionary only on request', (tester) async {
    final dictionary = importWordsLexicon(
      "${'silv'.padRight(76)}${'N 1 1 F T'.padRight(24)}X X X A O forest; wood;",
      entryOf('whitaker-la').info(),
    );
    final models = _Syntax();
    await _open(tester, models, 'Creavit silvam. Deus est.', 1, dictionary: dictionary);
    final toggle = find.text('Glosses');
    final forest = find.text('WORDS (EN) · silva · forest');
    expect(forest, findsNothing);
    await tapVisible(tester, toggle);
    expect(forest, findsOneWidget);
    expect(find.text('creo · create, bring into being'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Next sentence'));
    expect(forest, findsNothing);
    expect(find.text('deus · god, deity'), findsOneWidget);
    await tapVisible(tester, toggle);
    expect(find.text('deus · god, deity'), findsNothing);
    expect(models.inputs, isEmpty);
  });

  testWidgets('an edition gloss takes precedence even without a dictionary', (tester) async {
    await _open(tester, _Offline(), 'Deus', 0, editionGloss: 'edition meaning');
    await tapVisible(tester, find.text('Glosses'));
    expect(find.text('edition meaning'), findsOneWidget);
    expect(find.textContaining('For more English glosses'), findsNothing);
    expect(find.text('deus · god, deity'), findsNothing);
  });

  testWidgets('Latin sentences follow punctuation and token selection without native support', (
    tester,
  ) async {
    const source = 'Dixitque Deus: «Fiat lux!» “Creavit Deus.” Et facta est lux.';
    int? selected;
    final shelf = await _open(tester, _Offline(), source, 4, onWord: (t) => selected = t);
    expect(find.text('Sentence 2 of 3'), findsOneWidget);
    expect(find.text('“Creavit Deus.”'), findsOneWidget);
    expect(
      find.textContaining('creo · verb · perfect, indicative, active, 3rd person, singular'),
      findsOneWidget,
    );
    final explanation = find.textContaining('Sentence boundaries use punctuation');
    expect(explanation, findsNothing);
    await tapVisible(tester, find.byTooltip('Glosses'));
    expect(explanation, findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    expect(explanation, findsNothing);
    expect(find.textContaining('Download CrispNLP'), findsNothing);
    await tapVisible(tester, find.text('Deus'));
    expect(selected, 5);
    await tapVisible(tester, find.byTooltip('Previous sentence'));
    expect(find.text('Dixitque Deus: «Fiat lux!»'), findsOneWidget);
    expect(find.text('Creavit'), findsNothing);
    await tapVisible(tester, find.byTooltip('Next sentence'));
    await tapVisible(tester, find.byTooltip('Next sentence'));
    expect(find.text('Et facta est lux.'), findsOneWidget);
    final more = find.textContaining('More readings (').first;
    await tapVisible(tester, more);
    expect(find.text('Show less'), findsOneWidget);
    await tapVisible(tester, find.text('Show less'));
    expect(find.text('Show less'), findsNothing);
    expect(selected, 5);
    expect((await shelf.open('book')).passageText(0), source);
    expect(shelf.installedModels, isEmpty);
  });

  testWidgets('inferred quantities respect a reading choice and keep source text', (tester) async {
    final shelf = await _open(tester, _Offline(), 'Legimus.', 0);
    await tapVisible(tester, find.text('Show long vowels'));
    await tapVisible(tester, find.text('Include predicted lengths'));
    expect(find.text('Predicted vowel lengths may be wrong.'), findsNothing);
    await tapVisible(tester, find.byTooltip('Show long vowels'));
    expect(find.textContaining('Optional macrons use your reading'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    await tapVisible(tester, find.byTooltip('Choose a reading for Legimus'));
    await tapVisible(
      tester,
      find
          .ancestor(
            of: find.textContaining('lego · verb · perfect'),
            matching: find.byType(CheckedPopupMenuItem<int>),
          )
          .first,
    );
    expect(find.text('Lēgimus.'), findsOneWidget);
    await tapVisible(tester, find.text('Include predicted lengths'));
    expect(find.text('Lēgimus.'), findsNothing);
    expect((await shelf.open('book')).passageText(0), 'Legimus.');
  });

  testWidgets('unknown forms are labeled separately from dictionary readings', (tester) async {
    await _open(tester, _Offline(), 'Reformulizaverunt.', 0);
    expect(find.textContaining('Possible analysis from spelling'), findsOneWidget);
    expect(find.textContaining('reformulizo'), findsOneWidget);
  });

  testWidgets('Long vowel preview keeps punctuation and distinguishes ambiguous quantities', (
    tester,
  ) async {
    const source = 'Fiat lux. «Creavit,  legimus!» Et facta est lux.';
    final shelf = await _open(tester, _Offline(), source, 2);
    final toggle = find.text('Show long vowels');
    final preview = find.text('«Creāvit,  legimus!»');
    expect(preview, findsNothing);
    await tapVisible(tester, toggle);
    expect(preview, findsOneWidget);
    expect(find.text('«Creavit,  legimus!»'), findsOneWidget);
    expect(find.textContaining('legimus · lego · verb · present'), findsOneWidget);
    expect(find.textContaining('lēgimus · lego · verb · perfect'), findsOneWidget);
    expect(find.textContaining('legere · read, gather'), findsWidgets);
    expect(find.textContaining('bequeath'), findsNothing);
    await tapVisible(tester, toggle);
    expect(preview, findsNothing);
    expect(find.textContaining('lēgimus'), findsNothing);
    expect((await shelf.open('book')).passageText(0), source);
  });

  testWidgets('offline sentence study ranks the same neuter plural by its role', (tester) async {
    const source = 'Verba dedit, verba manent.';
    final shelf = await _open(tester, _Offline(), source, 0);
    final forms = tester
        .widgetList<Text>(find.textContaining('verbum · noun'))
        .map((w) => w.data!)
        .toList();
    expect(forms, hasLength(2));
    expect(forms.first, startsWith('verbum · noun · accusative, plural, neuter'));
    expect(forms.last, startsWith('verbum · noun · nominative, plural, neuter'));
    expect((await shelf.open('book')).passageText(0), source);
  });

  testWidgets('two identical tokens in one sentence get distinct local readings', (tester) async {
    const source = 'Ligna Setim et de Setim.';
    final shelf = await _open(tester, _Offline(), source, 1);
    expect(find.textContaining('acacia wood'), findsOneWidget);
    expect(find.textContaining('Shittim, a place'), findsOneWidget);
    expect((await shelf.open('book')).passageText(0), source);
  });

  testWidgets('numbered references stay with their clause', (tester) async {
    await _open(tester, _Offline(), 'Vide Ioan. 14:6 et cap. IV. Fiat lux.', 0);
    expect(find.text('Sentence 1 of 2'), findsOneWidget);
    expect(find.text('Vide Ioan. 14:6 et cap. IV.'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Next sentence'));
    expect(find.text('Fiat lux.'), findsOneWidget);
  });

  testWidgets('Latin ranking requires exact sentence UTF-8 ranges and clears when hidden', (
    tester,
  ) async {
    await _open(tester, _Syntax(), 'Fiat lux. «terra movet terra.»', 2);
    final label = find.byTooltip('Suggestions ranked by CrispNLP syntax');
    expect(label, findsNothing);
    await tapVisible(tester, find.textContaining('· Syntax'));
    // The second occurrence shares its model token with punctuation.
    expect(label, findsOneWidget);
    expect(find.textContaining('More readings ('), findsAtLeastNWidgets(2));
    await tapVisible(tester, find.text('Hide syntax'));
    expect(label, findsNothing);
  });

  testWidgets('genealogy shows the object and preserves the two raw subject labels in details', (
    tester,
  ) async {
    await _open(tester, _Syntax(), 'Isaac autem genuit Jacob.', 2);
    await tapVisible(tester, find.textContaining('· Syntax'));
    expect(find.textContaining('object*   → 3. genuit'), findsOneWidget);
    expect(find.textContaining('particle   particle'), findsNothing);
    expect(find.textContaining('Prediction ·'), findsNothing);
    expect(find.text('Analysis as JSON'), findsNothing);
    expect(find.textContaining('CrispNLP v3 distilled'), findsNothing);
    expect(find.textContaining('Offline suggestions'), findsNothing);
    expect(find.textContaining('CrispNLP predicts syntax'), findsNothing);
    final details = find.byTooltip('Syntax');
    await tapVisible(tester, details);
    expect(find.text('Analysis as JSON'), findsOneWidget);
    expect(find.textContaining('Jacob  [19, 24)  NOUN  nsubj → 2'), findsOneWidget);
  });

  testWidgets('unspecified Latin roles are marked as suggestions', (tester) async {
    await _open(tester, _Syntax(), 'Terra bona est.', 2);
    await tapVisible(tester, find.textContaining('· Syntax'));
    expect(find.textContaining('copula*   → 2. bona'), findsOneWidget);
    await tapVisible(tester, find.text('Hide syntax'));
    expect(find.textContaining('Possible role'), findsNothing);
  });

  testWidgets('CrispNLP predicts dependencies only for the chosen Latin sentence', (tester) async {
    final models = _Syntax();
    final shelf = await _open(tester, models, 'Lux est. Deus creavit.', 3);
    expect(models.inputs, isEmpty);
    expect(shelf.installedModels, isEmpty);
    expect(find.textContaining('These links can be wrong.'), findsNothing);
    await tapVisible(tester, find.text('Show long vowels'));
    expect(find.textContaining('creāvit'), findsWidgets);
    await tapVisible(tester, find.textContaining('· Syntax'));
    expect(models.inputs, ['Deus creavit.']);
    expect(find.textContaining('subject   → 2. creavit'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Previous sentence'));
    expect(find.textContaining('subject   → 2. creavit'), findsNothing);
    expect(find.text('Lux est.'), findsOneWidget);
    expect(models.inputs, hasLength(1));
  });

  testWidgets('non-TEI structured Latin dictionaries offer clickable senses in sentence lookup', (
    tester,
  ) async {
    const rammingerJsonl =
        '{"id":"creo-1","headword":"creo","pos":"verb","senses":['
        '{"definition":"erschaffen","attestations":["Deus creavit caelum."]},'
        '{"definition":"ernennen"}'
        ']}';
    await _open(
      tester,
      _Offline(),
      'creavit et creavit.',
      0,
      dictionary: importRammingerJsonl(rammingerJsonl, info('ramminger', 'la', 'lexicon')),
    );
    await tapVisible(tester, find.text('Glosses'));
    await tapVisible(tester, find.byTooltip('Sentence dictionary'));
    await tapVisible(tester, find.widgetWithText(CheckedPopupMenuItem<int>, 'Title of ramminger'));
    await tapVisible(tester, find.byTooltip('Look up creavit in Title of ramminger').last);
    expect(find.widgetWithText(TextButton, '· Deus creavit caelum.'), findsNothing);
    await tapVisible(tester, find.text('2. ernennen'));
    expect(find.text('Title of ramminger · creo · 2. ernennen'), findsOneWidget);
  });
}
