import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/data/build.dart' show ArabicEditionPredictor;
import 'package:crispfolio/data/model_catalogue.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:crispfolio/parts/crisp_nlp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class _CliticModels extends FakeModels {
  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) async {
    cancel.throwIfCancelled();
    return parseCrispNlp(
      text,
      jsonEncode({
        'text': text,
        'tokens': [
          {
            'start': 0,
            'end': utf8.encode(text).length,
            'text': text,
            'pos': 'VERB',
            'dep': 'root',
            'head': 0,
            'segments': ['וַ', text.substring(2)],
            'segment_pos': ['CCONJ', 'VERB'],
          },
        ],
      }),
    );
  }
}

class _ArabicBrowserModels extends FakeModels {
  @override
  bool canHold(LocalModel model) => browserModelRequirement(model, 1) == null;

  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) async {
    expect(model.language, 'ar');
    return parseCrispNlp(
      text,
      jsonEncode({
        'text': text,
        'tokens': [
          for (final (i, start) in [0, 9].indexed)
            {
              'start': start,
              'end': start + 8,
              'text': 'الحق',
              'pos': 'NOUN',
              'selected': i == 1 ? 0 : -1,
              'analyses': [
                {'diac': 'الحَقِّ', 'lex': 'حَقّ', 'pos': 'noun'},
              ],
              'segments': const <Object?>[],
              'dep': i == 0 ? 'root' : 'nmod',
              'head': 0,
            },
        ],
      }),
    );
  }
}

class _RankedArabic extends _ArabicBrowserModels implements ArabicEditionPredictor {
  @override
  Future<Json> predictArabic(
    CrispNlpModel model,
    String text,
    CancellationToken cancel,
    String candidates,
  ) async {
    expect((jsonDecode(candidates) as List).length, 2);
    final doc = await predictPassage(model, text, cancel);
    (doc['tokens'] as List).last['editionRank'] = [1, 'prepositional-case'];
    return doc;
  }
}

void main() {
  test('edition POS is a display hint for the matched word only', () async {
    const word = 'أوحي';
    final layer = {
      'camelCandidates': jsonEncode([
        {'diac': 'أُوْحِيَ', 'pos': 'verb', 'lex': 'أَوْحَى'},
      ]),
    };
    final book = Pack.open(
      (PackBuilder(info('context', 'ar', 'plain'))
            ..passage('1.8')
            ..token(word, after: ' ', layers: layer)
            ..token(word, after: '', layers: layer))
          .build(),
    );
    final shelf = await shelfWith([], models: _RankedArabic());
    final doc = <String, Object?>{
      'text': '$word $word',
      'tokens': [
        for (final offset in [0, 9])
          <String, Object?>{
            'start': offset,
            'end': offset + 8,
            'text': word,
            'pos': 'ADJ',
            if (offset > 0) 'editionRank': [0, 'passive-revelation'],
          },
      ],
    };
    final raw = jsonEncode(doc);
    shelf.rememberArabicPrediction(book, 0, doc);
    final display = shelf.arabicDisplayTokens(doc)!;
    expect(arabicNlpMorphology(display.first), isNull);
    expect(arabicNlpMorphology(display.last)!.stemHint, 'VERB');
    expect(jsonEncode(doc), raw);
    expect(shelf.arabicDisplayTokens({...doc}), isNull);
    shelf.rememberArabicPrediction(book, 0, null);
    expect(shelf.arabicDisplayTokens(doc), isNull);
  });

  testWidgets('sentence and word panels share only the matched live reading until hidden', (
    tester,
  ) async {
    final layer = {
      'camelCandidates': jsonEncode([
        {'diac': 'الحَقُّ', 'pos': 'noun', 'cas': 'n'},
        {'diac': 'الحَقِّ', 'pos': 'noun', 'cas': 'g'},
      ]),
    };
    final pack = Pack.open(
      (PackBuilder(info('context', 'ar', 'plain'))
            ..passage('1.8')
            ..token('الحق', after: ' ', layers: layer)
            ..token('الحق', after: '', layers: layer))
          .build(),
    );
    final shelf = await shelfWith([], models: _RankedArabic());
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: PassageNlp(pack, 0, selectedToken: 1))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Study this sentence'));
    await tester.pumpAndSettle();
    expect(shelf.liveArabicReading(pack, 0, 0), isNull);
    expect(shelf.liveArabicReading(pack, 0, 1), isNotNull);
    expect(find.text('الحَقِّ'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Hide syntax'));
    await tester.pumpAndSettle();
    expect(shelf.liveArabicReading(pack, 0, 1), isNull);
    expect(find.text('الحَقِّ'), findsNothing);
  });

  testWidgets('syntax uses the selected sentence, matching only that occurrence and its rankings', (
    tester,
  ) async {
    final layer = {
      'camelCandidates': jsonEncode([
        {'diac': 'الحَقُّ', 'pos': 'noun', 'cas': 'n'},
        {'diac': 'الحَقِّ', 'pos': 'noun', 'cas': 'g'},
      ]),
    };
    final pack = Pack.open(
      (PackBuilder(info('context', 'ar', 'plain'))
            ..passage('1.6')
            ..token('الحق', after: '؟ ', layers: layer)
            ..token('الحق', after: ' ', layers: layer)
            ..token('الحق', after: '', layers: layer))
          .build(),
    );
    final shelf = await shelfWith([], models: _RankedArabic());
    Future<void> select(int token) async {
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: PassageNlp(pack, 0, selectedToken: token)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await select(2);
    await tapVisible(tester, find.textContaining('Download CrispNLP v3'));
    final doc = shelf.arabicPrediction(pack, 0, shelf.passageModel('ar')!.id)!;
    expect(doc['text'], 'الحق الحق');
    expect(doc['sentenceByteStart'], utf8.encode('الحق؟ ').length);
    expect(shelf.liveArabicReading(pack, 0, 0), isNull);
    expect(shelf.liveArabicReading(pack, 0, 1), isNull);
    expect(shelf.liveArabicReading(pack, 0, 2), isNotNull);
    expect(find.textContaining('→ 1. الحق'), findsOneWidget);
    await select(1);
    expect(find.byTooltip('Hide syntax'), findsOneWidget);
    expect(find.textContaining('→ 1. الحق'), findsNothing);
    await select(0);
    expect(find.byTooltip('Show syntax'), findsOneWidget);
    await select(2);
    expect(find.textContaining('→ 1. الحق'), findsOneWidget);
  });

  testWidgets('the ranked reading of منها shows both parts despite competing nouns', (
    tester,
  ) async {
    final builder = PackBuilder(info('context', 'ar', 'plain'))..passage('1.8');
    builder.token(
      'منها',
      layers: {
        'camelCandidates': jsonEncode([
          {'diac': 'مِنْهَا', 'lex': 'مِنْ', 'pos': 'prep'},
          {'diac': 'مَنُّهَا', 'lex': 'مَنّ', 'pos': 'noun'},
        ]),
      },
    );
    builder.token(
      'عن',
      layers: {
        'camelCandidates': jsonEncode([
          {'diac': 'عَنَّ', 'pos': 'verb', 'modernOrder': 0, 'nativeRank': 0},
          {'diac': 'عَنْ', 'pos': 'prep', 'modernOrder': 1, 'nativeRank': 1},
        ]),
      },
    );
    builder.token(
      'الباطل',
      layers: {
        'camelCandidates': jsonEncode([
          {'diac': 'البَاطِلِ', 'pos': 'noun', 'cas': 'g'},
        ]),
      },
    );
    builder.token(
      'لم',
      layers: {
        'camelCandidates': jsonEncode([
          {'diac': 'لَمْ', 'pos': 'part_neg', 'nativeRank': 0, 'modernOrder': 0},
        ]),
      },
    );
    builder.token(
      'يحصل',
      layers: {
        'camelCandidates': jsonEncode([
          {
            'diac': 'يَحْصُلُ',
            'pos': 'verb',
            'lex': 'حَصَل',
            'mod': 'i',
            'nativeRank': 0,
            'modernOrder': 0,
          },
          {
            'diac': 'يَحْصُلْ',
            'pos': 'verb',
            'lex': 'حَصَل',
            'mod': 'j',
            'nativeRank': 1,
            'modernOrder': 1,
          },
        ]),
      },
    );
    builder.token('يعلم');
    builder.token(
      'أنه',
      layers: {
        'camelCandidates': jsonEncode([
          {'diac': 'أَنْهِ', 'pos': 'verb', 'nativeRank': 0, 'modernOrder': 0},
          {'diac': 'أَنَّهُ', 'pos': 'conj_sub', 'lex': 'أَنَّ', 'nativeRank': 1, 'modernOrder': 1},
        ]),
      },
    );
    builder.token('حق');
    final shelf = await shelfWith([], models: _ArabicBrowserModels());
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: PassageNlp(Pack.open(builder.build()), 0)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study this sentence'));
    await tester.pumpAndSettle();
    expect(find.text('مِنْ + هَا'), findsOneWidget);
    expect(find.text('أَنَّ + هُ'), findsOneWidget);
    expect(find.textContaining('masculine · singular · accusative'), findsOneWidget);
    expect(find.text('عَنْ'), findsOneWidget);
    expect(find.text('عَنَّ'), findsNothing);
    expect(find.text('يَحْصُلْ'), findsOneWidget);
    expect(find.textContaining('jussive'), findsOneWidget);
    expect(find.textContaining('feminine · singular · genitive'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
  });

  testWidgets('browser Arabic shows the selected occurrence and the complete syntax', (
    tester,
  ) async {
    final book = Pack.open(
      (PackBuilder(info('book', 'ar', 'plain'))
            ..passage('1.8')
            ..token('الحق', after: ' ')
            ..token('الحق', after: ''))
          .build(),
    );
    final shelf = await shelfWith([], models: _ArabicBrowserModels());
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: PassageNlp(book, 0, selectedToken: 1))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2. الحق', findRichText: true), findsOneWidget);
    expect(find.textContaining('حَقّ · noun · الحَقِّ', findRichText: true), findsOneWidget);
    expect(find.textContaining('→ 1. الحق', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('→ 1. الحق')), findsWidgets);
    await tester.ensureVisible(find.text('Syntax'));
    await tester.tap(find.text('Syntax'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2. الحق', findRichText: true), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp(r'1\. الحق.*\n2\. الحق')), findsWidgets);
    expect(book.passageText(0), 'الحق الحق');
  });

  testWidgets('Arabic sentences open at the selected occurrence without installing a model', (
    tester,
  ) async {
    final builder = PackBuilder(info('context', 'ar', 'plain'))..passage('1.8');
    for (var i = 0; i < 15; i++) {
      builder.token(
        'الحق',
        after: i == 12
            ? '؟ '
            : i == 14
            ? '.'
            : ' ',
      );
    }
    final book = Pack.open(builder.build());
    final shelf = await shelfWith([], models: _ArabicBrowserModels());
    int? chosen;
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PassageNlp(book, 0, selectedToken: 14, onWord: (i) => chosen = i),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study this sentence'));
    await tester.pumpAndSettle();
    expect(find.text('Sentence 2 of 2 · 14–15'), findsOneWidget);
    expect(find.text('الحق'), findsNWidgets(2));
    await tapVisible(tester, find.text('الحق').last);
    expect(chosen, 14);
    await tapVisible(tester, find.byTooltip('Previous'));
    expect(find.text('Sentence 1 of 2 · 13–13'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Previous'));
    expect(find.text('الحق'), findsNWidgets(12));
    expect(shelf.installedModels, isEmpty);
  });

  testWidgets(
    'Arabic passage results follow word focus but never another edition or hidden analysis',
    (tester) async {
      Pack book() => Pack.open(
        (PackBuilder(info('context', 'ar', 'plain'))
              ..passage('1.8')
              ..token('الحق', after: ' ')
              ..token('الحق', after: ''))
            .build(),
      );
      final original = book();
      final shelf = await shelfWith([], models: _ArabicBrowserModels());
      Future<void> show(Pack pack, int selected) async {
        await tester.pumpWidget(
          ShelfScope(
            shelf: shelf,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: PassageNlp(pack, 0, key: UniqueKey(), selectedToken: selected),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(original, 0);
      await tester.tap(find.textContaining('Download CrispNLP v3'));
      await tester.pumpAndSettle();
      await show(original, 1);
      expect(find.textContaining('→ 1. الحق'), findsOneWidget);
      await show(book(), 1);
      expect(find.byTooltip('Show syntax'), findsOneWidget);
      await show(original, 0);
      await tapVisible(tester, find.byTooltip('Hide syntax'));
      await show(original, 1);
      expect(find.byTooltip('Show syntax'), findsOneWidget);
    },
  );

  testWidgets('a passage prediction needs consent and preserves the edition', (tester) async {
    final shelf = await shelfWith([latin()]);
    final book = await shelf.open('vulgate');
    final lemma = book.layer('lemma')!.value(0);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: Scaffold(body: PassageNlp(book, 0))),
      ),
    );
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    final expected = switch (Platform.environment['CRISPNLP_REFINED']) {
      '0' || '1' => 'nlp-la-v3',
      _ => 'nlp-la-v3-distilled',
    };
    expect(shelf.installedModels, equals({expected}));
    expect(find.textContaining('   noun'), findsOneWidget);
    expect((await shelf.open('vulgate')).layer('lemma')!.value(0), lemma);
    final selected = shelf.passageModel('la')!;
    expect(find.text(selected.title), findsOneWidget);
    await tester.tap(find.byTooltip('Remove ${selected.title}'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    expect(find.textContaining('   noun'), findsNothing);
  });

  testWidgets('a saved helper model can be changed without downloading or changing languages', (
    tester,
  ) async {
    final shelf = await shelfWith([], models: _ArabicBrowserModels());
    final saved = crispNlpFor('ar-tafsir-encoder')!;
    await shelf.selectPassageModel(saved);
    final book = Pack.open(
      (PackBuilder(info('book', 'ara-SA', 'plain'))
            ..passage('1.1')
            ..token('الحق'))
          .build(),
    );
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: SizedBox(width: 270, child: PassageNlp(book, 0))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(saved.title), findsOneWidget);
    expect(find.textContaining('Download CrispNLP'), findsNothing);
    await tapVisible(tester, find.byTooltip('Technical metadata'));
    expect(find.text(saved.address), findsOneWidget);
    expect(find.text(saved.licence), findsOneWidget);
    expect(find.textContaining('Requires the CrispNLP helper'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));

    // The title itself opens the menu. Desktop-only options stay identifiable.
    await tapVisible(tester, find.text(saved.title));
    final entries = tester.widgetList<CheckedPopupMenuItem<CrispNlpModel>>(
      find.byType(CheckedPopupMenuItem<CrispNlpModel>),
    );
    expect(entries.map((e) => e.value), unorderedEquals(crispNlpOptions('ar')));
    expect(entries.singleWhere((e) => e.checked).value, saved);
    for (final entry in entries) {
      expect(entry.enabled, shelf.canHold(entry.value!));
    }
    final available = entries.first.value!;
    expect(shelf.canHold(available), isTrue);
    await tapVisible(
      tester,
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<CrispNlpModel> && w.value == available,
      ),
    );
    expect(shelf.passageModel('ar'), available);
    expect(find.text(available.title), findsOneWidget);
    expect(find.textContaining('Download CrispNLP'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both Ancient Greek models can be selected in a browser', (tester) async {
    final shelf = await shelfWith([], models: _ArabicBrowserModels());
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: PassageNlp.text('grc', () => 'καὶ εἶπαν πρὸς ἀλλήλους')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Download CrispNLP'), findsOneWidget);
    final first = shelf.passageModel('grc')!;
    await tapVisible(tester, find.byTooltip('Choose analysis model'));
    final items = find.byType(CheckedPopupMenuItem<CrispNlpModel>);
    final options = tester.widgetList<CheckedPopupMenuItem<CrispNlpModel>>(items).toList();
    expect(options.map((e) => e.value?.id), unorderedEquals(['nlp-grc-v3', 'nlp-grc-v3-expanded']));
    expect(options.every((e) => e.enabled), isTrue);
    expect(find.textContaining('Requires the CrispNLP helper'), findsNothing);
    final other = options.indexWhere((e) => e.value != first);
    await tapVisible(tester, items.at(other));
    expect(shelf.passageModel('grc'), options[other].value);
    expect(shelf.installedModels, isEmpty);
  });

  testWidgets('Hebrew models remain discoverable only for compatible languages', (tester) async {
    final shelf = await shelfWith([], models: _ArabicBrowserModels());
    Future<void> open(String language) async {
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: Scaffold(body: PassageNlp.text(language, () => 'אור'))),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open('hbo');
    expect(find.textContaining('Download CrispNLP'), findsNothing);
    await tapVisible(tester, find.byTooltip('Choose analysis model'));
    final entries = tester.widgetList<CheckedPopupMenuItem<CrispNlpModel>>(
      find.byType(CheckedPopupMenuItem<CrispNlpModel>),
    );
    expect(entries.map((e) => e.value), unorderedEquals(crispNlpOptions('he')));
    expect(entries.every((e) => !e.enabled), isTrue);
    expect(find.textContaining('Requires the CrispNLP helper'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await open('el');
    expect(find.byTooltip('Choose analysis model'), findsNothing);
    expect(shelf.installedModels, isEmpty);
  });

  testWidgets('switching a passage prediction remembers only that language and clears results', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([latin()], storage: storage);
    final book = await shelf.open('vulgate');
    final first = shelf.passageModel('la')!;
    final second = crispNlpOptions('lat').firstWhere((m) => m != first);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: PassageNlp(book, 0))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    expect(find.textContaining('   noun'), findsOneWidget);
    await tester.tap(find.byTooltip('Choose analysis model'));
    await tester.pumpAndSettle();
    final options = tester.widgetList<CheckedPopupMenuItem<CrispNlpModel>>(
      find.byType(CheckedPopupMenuItem<CrispNlpModel>),
    );
    expect(options.first.value, first);
    expect(find.textContaining('Downloaded'), findsOneWidget);
    await tester.tap(
      find.byWidgetPredicate((w) => w is CheckedPopupMenuItem<CrispNlpModel> && w.value == second),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('   noun'), findsNothing);
    expect(shelf.installedModels, {first.id});
    final reopened = await shelfWith([], storage: storage);
    expect(reopened.passageModel('lat-x-medieval'), second);
    expect(reopened.passageModel('hbo'), crispNlpFor('he'));
  });

  for (final (lang, alias, source) in [
    ('he', 'he-biblical', 'וַיְהִי'),
    ('he', 'he-biblical-broader', 'וַיְהִי'),
    ('he', 'he-biblical-library', 'וַיְהִי'),
    ('he', 'he-biblical-library-names', 'וַיְהִי'),
    ('he', 'he-biblical-expanded', 'וַיְהִי'),
    ('he', 'he-biblical-clitics', 'וַיְהִ֗י'),
    ('ar', 'ar-tafsir', 'نَصْرُ'),
    ('ar', 'ar-tafsir-encoder', 'نَصْرُ'),
  ]) {
    testWidgets('$alias can be selected and downloaded in the reader', (tester) async {
      final builder = PackBuilder(info('book', lang, 'probe'))
        ..passage('1.1')
        ..token(source, after: '');
      final book = Pack.open(builder.build());
      final clitics = alias == 'he-biblical-clitics';
      final shelf = await shelfWith([], models: clitics ? _CliticModels() : null);
      final selected = crispNlpFor(alias)!;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(body: SingleChildScrollView(child: PassageNlp(book, 0))),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(shelf.passageModel(lang), isNot(selected));
      await tester.tap(find.byTooltip('Choose analysis model'));
      await tester.pumpAndSettle();
      final option = find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<CrispNlpModel> && w.value == selected,
      );
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(shelf.passageModel(lang), selected);
      expect(shelf.installedModels, isEmpty);
      await tester.tap(find.textContaining('Download CrispNLP v3'));
      await tester.pumpAndSettle();
      expect(shelf.installedModels, {selected.id});
      expect(book.passageText(0), source);
      if (clitics) {
        expect(find.textContaining('וַ (CCONJ) + יְהִ֗י (VERB)'), findsOneWidget);
      }
    });
  }

  testWidgets('Arabic passage prediction compares the original spelling with supplied tags', (
    tester,
  ) async {
    final builder = PackBuilder(info('book', 'ar', 'quran'))
      ..passage('1.1')
      ..token('أَحَدٌ', after: '', layers: {'tag': 'PN'});
    final book = Pack.open(builder.build());
    final shelf = await shelfWith([]);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: PassageNlp(book, 0))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Input without vowel marks'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare with edition tags'));
    await tester.pumpAndSettle();
    expect(find.textContaining('أَحَدٌ   Edition · PN   CrispNLP · NOUN'), findsOneWidget);
    await tester.tap(find.byTooltip('Input with vowel marks'));
    await tester.pumpAndSettle();
    expect(find.text('Compare with edition tags'), findsNothing);
    expect(book.passageText(0), 'أَحَدٌ');
  });

  testWidgets('pasted Arabic needs no book or model and editing clears old results', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: InspectText())),
        ),
      ),
    );
    await tester.tap(find.text('Analyse text without a book'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'وَالْكِتَابُ');
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Possible root · كتب'), findsOneWidget);
    expect(find.text('Analysis as JSON'), findsOneWidget);
    expect(find.textContaining('Download CrispNLP v3'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
    await tester.enterText(find.byType(TextField), 'نور');
    await tester.pumpAndSettle();
    expect(find.textContaining('Possible root'), findsNothing);
    expect(find.textContaining('Download CrispNLP v3'), findsNothing);
  });

  testWidgets('Arabic metre preserves separators and ignores outdated replies', (tester) async {
    const draft = 'قَلَمٌ   كَتَبَ';
    final pending = Completer<List<Json>>();
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InspectText(
              arud: (text, cancel) async {
                sent.add(text);
                if (sent.length == 1) return pending.future;
                return [
                  {'status': 'needs_vowels'},
                ];
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Analyse text without a book'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), draft);
    await tester.tap(find.text('Scan Arabic metre'));
    await tester.pump();
    expect(sent, [draft]);
    await tester.enterText(find.byType(TextField), 'كتب # قلم');
    pending.complete([
      {'status': 'separator'},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('1. Separate the halves with # or three spaces'), findsNothing);
    await tester.tap(find.text('Scan Arabic metre'));
    await tester.pumpAndSettle();
    expect(find.text('1. Add vowels to both halves'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'كتب # قلم');
  });
}
