import 'dart:convert';

import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/reader/controller.dart';
import 'package:crispfolio/parts/interlinear_text.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Each word is a line of the source; a stop ends a sentence.
ImportResult verses(String id, String language, Map<String, String> verses) => importMacula([
  head,
  for (final MapEntry(key: ref, value: text) in verses.entries)
    for (final (i, w) in text.split(' ').indexed)
      'JHN $ref!${i + 1}\t${w.replaceAll('.', '')}\t${w.endsWith('.') ? '. ' : ' '}\t\t\t\t',
], info(id, language, 'bible'));

Rect at(WidgetTester tester, String text) => tester.getRect(
  find.byWidgetPredicate((w) => w is PassageText && w.pack.text(w.from, w.to).startsWith(text)),
);

void main() {
  final texts = [
    verses('gr', 'grc', {
      '1:1': 'λόγος ἦν ἐκεῖ. ζωὴ ἦν φῶς ἀνθρώπων.',
      '1:2': 'τέλος ἦν τοῦτο.',
      '1:4': 'πάλιν ἦν ἐκεῖ.',
    }),
    verses('de', 'de', {
      '1:1': 'Wort war dort. Leben war Licht den Menschen.',
      '1:2': 'Ende war dies.',
      '1:3': 'Nur hier steht das.',
      '1:4': 'Wieder war es dort.',
    }),
  ];

  Future<Shelf> open(WidgetTester tester, Size size) async {
    final shelf = await shelfWith(texts);
    await show(tester, shelf, size);
    await tester.tap(find.text('Title of gr'));
    await tester.pumpAndSettle();
    return shelf;
  }

  Future<void> choose(WidgetTester tester, String view) async {
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(view).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> toggleOption(WidgetTester tester, String option) async {
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  for (final (size, view) in [
    (desktop, ReadingView.columns),
    (phone, ReadingView.columns),
    (const Size(320, 844), ReadingView.columns),
    (phone, ReadingView.lines),
    (desktop, ReadingView.words),
  ]) {
    testWidgets('paired link keeps both edition selectors and the layout ($view, $size)', (
      tester,
    ) async {
      final shelf = await shelfWith([
        importVerseLines('In principio', 'GEN 1:1', info('vulgata', 'la', 'bible')),
        importVerseLines('Am Anfang', 'GEN 1:1', info('luther', 'de', 'bible')),
        importVerseLines('In the beginning', 'GEN 1:1', info('kjv', 'en', 'bible')),
      ]);
      shelf.views['vulgata'] = view;
      await show(tester, shelf, size, route: '/read/vulgata,luther/GEN.1.1');

      Finder selector(int n) => find.byTooltip('Choose edition for column $n');
      Finder choice(String id) =>
          find.byWidgetPredicate((w) => w is CheckedPopupMenuItem<String> && w.value == id);
      double left(String id) => tester.getTopLeft(find.byKey(ValueKey('column-$id'))).dx;

      expect(left('vulgata'), lessThan(left('luther')));
      expect(selector(1).hitTestable(), findsOneWidget);
      expect(selector(2).hitTestable(), findsOneWidget);
      expect(tester.getRect(selector(2)).right, lessThanOrEqualTo(size.width));
      await tapVisible(tester, find.text('Title of luther (de)').hitTestable());
      await tapVisible(tester, find.text('Independent parallel panes'));
      expect(find.byTooltip('Save or share both panes'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Title of vulgata (la)').hitTestable());
      await tapVisible(tester, choice('luther'));
      expect(left('luther'), lessThan(left('vulgata')));
      expect(shelf.beside['luther'], 'vulgata');
      expect(shelf.views['luther'], view);

      await tapVisible(tester, find.text('Title of vulgata (la)').hitTestable());
      await tapVisible(tester, choice('kjv'));
      expect(left('luther'), lessThan(left('kjv')));
      expect(find.byKey(const ValueKey('column-vulgata')), findsNothing);
      expect(shelf.beside['luther'], 'kjv');
      expect(shelf.views['luther'], view);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large-text edition strip supports keyboard, swipe and semantic actions', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final shelf = await shelfWith([
      for (final id in ['one', 'two', 'three', 'four', 'five'])
        importVerseLines('A', 'GEN 1:1', info(id, 'la', 'bible')),
    ]);
    shelf.linkAlone = false;
    await show(tester, shelf, phone, route: '/read/one,two,three,four/GEN.1.1');
    Finder column(String id) => find.byKey(ValueKey('column-$id'));
    expect(column('four').hitTestable(), findsNothing);
    expect(tester.getSize(column('one')).width, greaterThan(140));
    expect(
      find.bySemanticsLabel(RegExp(r'Choose edition for column 1, Title of one \(la\)')),
      findsWidgets,
    );

    // Tab through the real popup controls; focus must reveal the hidden end.
    final arrow = find.descendant(of: column('one'), matching: find.byIcon(Icons.arrow_drop_down));
    Focus.of(tester.element(arrow)).requestFocus();
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(column('four').hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Close · Title of four (la)'), findsOneWidget);
    await tapVisible(
      tester,
      find.byWidgetPredicate((w) => w is CheckedPopupMenuItem<String> && w.value == 'five'),
    );
    expect(column('four'), findsNothing);
    expect(column('five'), findsOneWidget);

    await tester.drag(column('five'), const Offset(900, 0));
    await tester.pumpAndSettle();
    expect(column('one').hitTestable(), findsOneWidget);
    await tester.drag(column('one'), const Offset(-900, 0));
    await tester.pumpAndSettle();
    final last = tester.getSemantics(
      find.bySemanticsLabel(RegExp(r'Choose edition for column 4, Title of five \(la\)')).first,
    );
    last.owner!.performAction(last.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Close · Title of five (la)'));
    expect(column('five'), findsNothing);
    expect(column('three').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(390, 1600), const Size(320, 1600), desktop]) {
    testWidgets('every view shows what belongs together ($size)', (tester) async {
      final shelf = await open(tester, size);
      // A view that needs a translation asks which.
      await choose(tester, 'Side by side');
      await tester.tap(find.text('Title of de').last);
      await tester.pumpAndSettle();
      expect(shelf.views, {'gr': ReadingView.columns});
      expect(shelf.beside, {'gr': 'de'});
      var second = at(tester, 'ζωὴ'), translation = at(tester, 'Leben');
      expect((second.top - translation.top).abs(), lessThan(8));
      expect(translation.left, greaterThan(second.right));

      // A verse that only the translation has stands in its place.
      final only = at(tester, 'Nur hier');
      expect(only.top, greaterThan(at(tester, 'Ende').top));
      expect(only.top, lessThan(at(tester, 'Wieder').top));
      expect(only.left, closeTo(translation.left, 1));
      expect(find.text('John 1:3'), findsOneWidget);

      await choose(tester, 'Line by line');
      second = at(tester, 'ζωὴ');
      translation = at(tester, 'Leben');
      expect(translation.top, greaterThanOrEqualTo(second.bottom));
      expect(at(tester, 'Wort').bottom, lessThan(second.top));

      await toggleOption(tester, 'Sentence by sentence');
      expect(at(tester, 'Wort war dort. Leben').top, greaterThan(at(tester, 'λόγος').top));

      await choose(tester, 'Word by word');
      expect(find.byType(InterlinearText), findsNWidgets(3));
      final logosRects = interlinearRects(tester, 'logos');
      expect(logosRects, hasLength(1));
      expect(at(tester, 'Wort').top, greaterThan(logosRects.single.bottom));

      await choose(tester, 'Text');
      expect(find.textContaining('Wort', findRichText: true), findsNothing);
      expect(shelf.beside, {'gr': 'de'}, reason: 'the translation comes back with the next view');
      await choose(tester, 'Line by line');
      expect(at(tester, 'Wort').top, greaterThan(at(tester, 'λόγος').top));
    });
  }

  testWidgets('word view uses the chosen edition and opts in to its embedded glosses separately', (
    tester,
  ) async {
    ImportResult make(String id, String language, String word) => ImportResult(
      PackBuilder(info(id, language, 'bible'))
        ..passage('JHN.1.1')
        ..token(word, layers: id == 'gr' ? {'gloss': 'unrequested'} : {'link:gr': '1'}),
    );
    final shelf = await shelfWith([
      make('gr', 'grc', 'λόγος'),
      make('en', 'en', 'word'),
      make('de', 'de', 'Wort'),
    ]);
    shelf
      ..views['gr'] = ReadingView.words
      ..beside['gr'] = 'en';
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of gr'));
    InterlinearText line() => tester.widget<InterlinearText>(find.byType(InterlinearText).first);
    expect(line().glosses, isFalse);
    await tapVisible(tester, find.byTooltip('Show another text beside this one'));
    await tapVisible(
      tester,
      find.byWidgetPredicate((w) => w is PopupMenuItem<String> && w.value == 'de'),
    );
    expect(line().translation?.info.id, 'de');
    expect(shelf.beside['gr'], 'de');
    await tapVisible(tester, find.byTooltip('Options'));
    await tapVisible(tester, find.text('Glosses · Title of gr'));
    expect(line().glosses, isTrue);
    await toggleOption(tester, 'Transliteration');
    expect(line().glosses, isTrue);
    expect(line().translation?.info.id, 'de');
  });

  for (final accessible in [false, true]) {
    testWidgets('independent form and syntax rows (semantics $accessible)', (tester) async {
      final source = PackBuilder(info('forms', 'grc', 'plain'))
        ..passage('1')
        ..token(
          'λόγος',
          after: ' ',
          layers: {
            'pos': 'NOUN',
            'morph': 'Number=Sing|Case=Nom',
            'relation': 'nsubj',
            'head': '1',
          },
        )
        ..token('ἦν', layers: {'pos': 'VERB', 'relation': 'root'});
      final shelf = await shelfWith([ImportResult(source)]);
      shelf.views['forms'] = ReadingView.words;
      await show(tester, shelf, desktop, route: '/read/forms/1');
      expect(interlinearRects(tester, 'noun nom.sg'), isEmpty);
      await toggleOption(tester, 'Morphology');
      expect(interlinearRects(tester, 'noun nom.sg'), hasLength(1));
      await toggleOption(tester, 'Syntax');
      expect(interlinearRects(tester, 'nsubj → ἦν'), hasLength(1));
      await toggleOption(tester, 'Morphology');
      expect(interlinearRects(tester, 'noun nom.sg'), isEmpty);
      expect(interlinearRects(tester, 'root'), hasLength(1));
      await tapInterlinear(tester, 'nsubj → ἦν');
      expect(find.text('λόγος'), findsWidgets);
    }, semanticsEnabled: accessible);
  }

  testWidgets('turning off the last word aid restores paragraph spacing', (tester) async {
    final shelf = await shelfWith([
      verses('gr', 'grc', {
        '1:1': ['φῶς', ...List.filled(6, 'λόγος ἦν ἐκεῖ')].join(' '),
      }),
    ]);
    shelf.views['gr'] = ReadingView.text;
    await show(tester, shelf, phone, route: '/read/gr/JHN.1.1');
    final paragraph = find.byType(PassageText).first;
    final original = tester.getSize(paragraph);
    await choose(tester, 'Word by word');
    for (var i = 0; i < 2; i++) {
      if (i > 0) await toggleOption(tester, 'Transliteration');
      expect(interlinearRects(tester, 'logos'), isNotEmpty);
      expect(
        tester.getSize(find.byType(InterlinearText).first).height,
        greaterThan(original.height),
      );
      await toggleOption(tester, 'Transliteration');
      expect(find.byType(InterlinearText), findsNothing);
      expect(tester.getSize(paragraph), original);
    }
    await tapWord(tester, 'φῶς');
    expect(find.text('φῶς'), findsWidgets);
  });

  testWidgets('a translation read word by word has the original below', (tester) async {
    ImportResult text(String id, String language, List<String> words) {
      final builder = PackBuilder(info(id, language, 'bible'))..passage('JHN.1.1');
      for (final (i, w) in words.indexed) {
        builder.token(w, layers: {if (id == 'de') 'link:gr': '${words.length - i}'});
      }
      return ImportResult(builder);
    }

    final shelf = await shelfWith([
      text('de', 'de', ['Anfang', 'im']),
      text('gr', 'grc', ['ἐν', 'ἀρχῇ']),
    ]);
    shelf.beside = {'de': 'gr'};
    shelf.views = {'de': ReadingView.words};
    await show(tester, shelf, phone);
    await tapVisible(tester, find.text('Title of de'));
    expect(interlinearRects(tester, 'ἀρχῇ²'), hasLength(1));
    expect(interlinearRects(tester, 'archē'), hasLength(1));
    await toggleOption(tester, 'Transliteration');
    expect(interlinearRects(tester, 'ἀρχῇ²'), hasLength(1));
    expect(interlinearRects(tester, 'archē'), isEmpty);
  });

  testWidgets('closing the choice changes nothing', (tester) async {
    final shelf = await open(tester, phone);
    await choose(tester, 'Line by line');
    expect(find.text('Which text shall stand beside it?'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(shelf.views, isEmpty);
    expect(find.byType(PassageText), findsNWidgets(3));
  });

  testWidgets('a chosen word shows its place, also in a sentence', (tester) async {
    await open(tester, desktop);
    await choose(tester, 'Side by side');
    await tester.tap(find.text('Title of de').last);
    await tester.pumpAndSettle();
    await tapWord(tester, 'φῶς');
    expect(find.text('φῶς'), findsWidgets);
  });

  testWidgets('a corrected word shows what had been read', (tester) async {
    final scan = verses('scan', 'de', {'1:1': 'Er sprach.'});
    scan.pack.layer(misreadLayer, ['', 'spracli']);
    await show(tester, await shelfWith([scan]), desktop);
    await tester.tap(find.text('Title of scan'));
    await tester.pumpAndSettle();
    await tapWord(tester, 'sprach');
    expect(find.text('Corrected by a program; “spracli” had been read'), findsOneWidget);
    await tapWord(tester, 'Er');
    expect(find.textContaining('had been read'), findsNothing);
  });

  test('views are kept, and those of earlier versions too', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith(texts, storage: storage)
      ..views = {'gr': ReadingView.lines}
      ..bySentence = false;
    await shelf.saveSettings();
    final again = await shelfWith(const [], storage: storage);
    expect(again.views, {'gr': ReadingView.lines});
    expect(again.bySentence, isFalse);
    storage.files['settings.json'] = utf8.encode('{"interlinear": ["gr"]}');
    expect((await shelfWith(const [], storage: storage)).views, {'gr': ReadingView.words});
  });

  testWidgets('multi-column Bible comparison shows three editions side by side', (tester) async {
    final shelf = await shelfWith([
      verses('luther', 'de', {'1:1': 'Im Anfang war das Wort.'}),
      verses('vulgata', 'la', {'1:1': 'In principio erat Verbum.'}),
      verses('gnt', 'grc', {'1:1': 'Ἐν ἀρχῇ ἦν ὁ λόγος.'}),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of luther'));
    await tester.pumpAndSettle();

    // Open Compare dropdown and enable Vulgata, then Greek NT.
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of vulgata').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of gnt').last);
    await tester.pumpAndSettle();

    final deRect = at(tester, 'Im Anfang');
    final laRect = at(tester, 'In principio');
    final grcRect = at(tester, 'Ἐν ἀρχῇ');
    expect((deRect.top - laRect.top).abs(), lessThan(8));
    expect((laRect.top - grcRect.top).abs(), lessThan(8));
    expect(laRect.left, greaterThan(deRect.right));
    expect(grcRect.left, greaterThan(laRect.right));

    // Technical metadata dialog opens from the (i) button in the AppBar.
    await tester.tap(
      find.descendant(of: find.byType(AppBar), matching: find.byTooltip('Technical metadata')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Identifier'), findsOneWidget);
    expect(find.text('luther'), findsOneWidget);
    expect(find.text('Reference scheme'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'de', 'fr']) {
    testWidgets('a narrow phone shows every menu of the reader, also while linking ($language)', (
      tester,
    ) async {
      final shelf = await open(tester, const Size(320, 700));
      addTearDown(() => appLanguage = 'en');
      shelf
        ..language = language
        ..speak();
      shelf.beside['gr'] = 'de';
      shelf.linking[('gr', 'de')] = 0.4;
      Navigator.of(tester.element(find.byType(PassageText).first)).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Title of gr'));
      await tester.pumpAndSettle();
      for (final menu in [
        'Reading view',
        'Show another text beside this one',
        'Options',
        'Cancel',
      ]) {
        final at = tester.getRect(find.byTooltip(tr(menu)));
        expect(at.left, greaterThanOrEqualTo(0), reason: menu);
        expect(at.right, lessThanOrEqualTo(320), reason: menu);
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('only columns show more than one edition, and none stands there twice', () async {
    final shelf = await shelfWith([
      verses('luther', 'de', {'1:1': 'Im Anfang war das Wort.'}),
      verses('vulgata', 'la', {'1:1': 'In principio erat Verbum.'}),
      verses('gnt', 'grc', {'1:1': 'Ἐν ἀρχῇ ἦν ὁ λόγος.'}),
    ]);
    final reader = ReaderController(shelf: shelf, pack: await shelf.open('luther'));
    addTearDown(reader.dispose);
    List<String> shown() => [
      for (final p in reader.comparedIn(reader.viewFor(roomy: false))) p.info.id,
    ];

    // The first one stands line by line on a phone, as before.
    await reader.toggleBibleColumn('vulgata', roomy: false);
    expect(reader.viewFor(roomy: false), ReadingView.lines);
    expect(shown(), ['vulgata']);

    // The second one needs columns. Two quick taps add it once.
    await Future.wait([
      reader.toggleBibleColumn('gnt', roomy: false),
      reader.toggleBibleColumn('gnt', roomy: false),
    ]);
    expect(reader.viewFor(roomy: false), ReadingView.columns);
    expect(shown(), ['vulgata', 'gnt']);

    // Line by line there is only the first. Choosing the other brings it back.
    await reader.setView(ReadingView.lines);
    expect(shown(), ['vulgata']);
    await reader.toggleBibleColumn('gnt', roomy: false);
    expect(shown(), ['vulgata', 'gnt']);

    // In the text alone nothing is chosen, so a choice shows that one text.
    await reader.setView(ReadingView.text);
    expect(shown(), isEmpty);
    await reader.toggleBibleColumn('vulgata', roomy: false);
    expect(shown(), ['vulgata']);
  });

  test('non-Bible parallel texts also support three-column comparison and deep links', () async {
    ImportResult plain(String id, String language, String text) =>
        importPlain(text, info(id, language, 'plain'));
    final shelf = await shelfWith([
      plain('symp', 'grc', 'Δοκῶ μοι περὶ ὧν πυνθάνεσθε.\n\nΚαὶ γὰρ ἐτύγχανον.'),
      plain('symp-loeb', 'en', 'In my belief I am well rehearsed.\n\nFor the other day.'),
      plain('symp-jowett', 'en', 'Concerning the things about which you ask.\n\nThe other day.'),
      // The same number stands for much more text.
      plain('other', 'de', 'Ein einziger Absatz ohne Entsprechung. ' * 8),
    ]);
    final reader = ReaderController(shelf: shelf, pack: await shelf.open('symp'));
    addTearDown(reader.dispose);

    // Three-column comparison via compareWith (e.g. URL deep link).
    await reader.compareWith(const ['symp-loeb', 'symp-jowett'], roomy: true);
    expect(reader.viewFor(roomy: true), ReadingView.columns);
    expect([for (final p in reader.compared) p.info.id], ['symp-loeb', 'symp-jowett']);

    // Removing the primary column promotes the remaining extra column.
    await reader.toggleColumn('symp-loeb', roomy: true);
    expect([for (final p in reader.compared) p.info.id], ['symp-jowett']);

    // Adding back a compatible edition works; an incompatible plain text asks for matching.
    await reader.toggleColumn('symp-loeb', roomy: true);
    expect([for (final p in reader.compared) p.info.id], ['symp-jowett', 'symp-loeb']);
    final mismatch = await reader.toggleColumn('other', roomy: true);
    expect(mismatch, isA<BesideNeedsMatching>());
  });

  testWidgets('revising a link updates interlinear text in place and after remount', (
    tester,
  ) async {
    final source = Pack.open(
      (PackBuilder(info('g', 'grc', 'plain'))
            ..passage('1')
            ..token('λόγος'))
          .build(),
    );
    final target = Pack.open(
      (PackBuilder(info('l', 'la', 'plain'))
            ..passage('1')
            ..token('verbum', layers: {linkLayer('g'): '1'}))
          .build(),
    );
    Future<void> display(bool linked) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SelectionArea(
            child: InterlinearText(
              pack: source,
              translation: target,
              units: interlinear(source, 0, linked ? target : null),
              size: 18,
              onWord: (_) {},
            ),
          ),
        ),
      ),
    );
    await display(false);
    expect(interlinearRects(tester, 'verbum'), isEmpty);
    await display(true);
    expect(interlinearRects(tester, 'verbum'), hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await display(false);
    expect(interlinearRects(tester, 'verbum'), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('enabling accessibility exposes word buttons on an already painted row', (
    tester,
  ) async {
    final pack = Pack.open(
      (PackBuilder(info('ar', 'ar', 'plain'))
            ..passage('1')
            ..token('النبوة'))
          .build(),
    );
    final tapped = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InterlinearText(
            pack: pack,
            units: interlinear(pack, 0),
            size: 18,
            onWord: tapped.add,
          ),
        ),
      ),
    );
    expect(find.text('النبوة'), findsNothing);
    await tapInterlinear(tester, 'النبوة');
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpAndSettle();
      expect(find.text('النبوة'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('النبوة')), findsWidgets);
      await tester.tap(find.text('النبوة'));
    } finally {
      handle.dispose();
    }
    await tester.pumpAndSettle();
    expect(find.text('النبوة'), findsNothing);
    await tapInterlinear(tester, 'النبوة');
    expect(tapped, [0, 0, 0]);
  }, semanticsEnabled: false);

  for (final accessible in [false, true]) {
    testWidgets(
      'tapping any word column in InterlinearText selects its exact token (semantics $accessible)',
      (tester) async {
        final pack = Pack.open(
          (PackBuilder(info('gr', 'grc', 'bible'))
                ..passage('JHN.1.1')
                ..token('ἐν', after: ' ')
                ..token(
                  'ἀρχῇ',
                  after: ' ',
                  layers: const {'lemma': 'ἀρχή', 'relation': 'obl', 'head': '2'},
                )
                ..token('λόγος', after: '.'))
              .build(),
        );
        final tapped = <int>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: InterlinearText(
                pack: pack,
                units: interlinear(pack, 0),
                size: 18,
                lemmas: true,
                syntax: true,
                onWord: tapped.add,
              ),
            ),
          ),
        );
        await tapInterlinear(tester, 'ἐν');
        await tapInterlinear(tester, 'archē');
        await tapInterlinear(tester, 'ἀρχή');
        await tapInterlinear(tester, 'obl → λόγος');
        await tapInterlinear(tester, 'λόγος.');
        expect(tapped, [0, 1, 1, 1, 2]);
      },
      semanticsEnabled: accessible,
    );
  }
}
