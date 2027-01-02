import 'dart:convert';

import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/learn_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _secondGreek() => importMacula([
  head,
  'JHN 1:1!1\tθεός\t \tθεός\t2316\tN-NSM\tGod',
  'JHN 1:1!2\tλόγος\t.\tλόγος\t3056\tN-NSM\tword',
], info('gnt2', 'grc', 'bible'));

ImportResult plain() => ImportResult(
  PackBuilder(info('plain', 'en', 'plain'))
    ..passage('1')
    ..token('word', after: '.'),
);

Future<void> openStudy(WidgetTester tester, Shelf shelf, {Pack? initial}) async {
  tester.view
    ..physicalSize = const Size(1200, 1600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ShelfScope(
      shelf: shelf,
      child: MaterialApp(home: LearnPage(initialPack: initial)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guided practice starts a supported drill without changing preferences', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()]);
    await openStudy(tester, shelf, initial: await shelf.open('gnt'));
    final semantics = tester.ensureSemantics();
    await tester.tap(find.byKey(const ValueKey('learning-menu')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Guided practice'));
    expect(find.textContaining('Review boxes'), findsOneWidget);
    await tapVisible(
      tester,
      find.descendant(of: find.byType(SimpleDialog), matching: find.text('Word → meaning')),
    );
    expect(shelf.study.pendingSession!.skill, LearningSkill.recognition);
    await tester.ensureVisible(find.byKey(const ValueKey('learning-answer')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Word → meaning · 1/4')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('restart resumes the second question without losing revealed state', (tester) async {
    final files = MemoryStorage();
    final first = await shelfWith([greek()], storage: files);
    await openStudy(tester, first, initial: await first.open('gnt'));
    await tapVisible(tester, find.text('Start review session'));
    await tester.enterText(find.byKey(const ValueKey('learning-answer')), 'word');
    await tapVisible(tester, find.text('Check'));
    await tapVisible(tester, find.text('Show answer'));
    await tester.pumpWidget(const SizedBox.shrink());
    first.dispose();

    final second = await shelfWith([], storage: files);
    await openStudy(tester, second);
    await tapVisible(tester, find.text('Resume review · 2/4'));
    expect(second.study.pendingSession!.correct, 1);
    expect(find.byKey(const ValueKey('learning-answer')), findsNothing);
    await tapVisible(tester, find.text('Continue (assisted)'));
    expect(second.study.pendingSession!.cursor, 2);
    expect(second.study.pendingSession!.correct, 1);
  });

  test('legacy progress, named profiles and overlay survive independent shelf loads', () async {
    final store = MemoryStorage();
    const key = LearningKey('grc', 'λόγος', 'G3056');
    final original = LearningProfile()
      ..setMnemonic(key, 'my own')
      ..saveWord(key, true);
    await store.write('learning-profile.json', utf8.encode(jsonEncode(original.toJson())));
    final a = await shelfWith([], storage: store);
    expect((await a.openLearningProfile()).saved(key), isTrue);
    await a.selectLearner('Second');
    expect(a.learningProfile!.mnemonic(key), isNull);
    await Future.wait([
      a.updateLearningProfile((p) => p.declare(key, true)),
      a.updateLearningProfile(
        (p) =>
            p.setPreferences(const LearningPreferences(skill: LearningSkill.syntax, newLimit: 0)),
      ),
      a.toggleLearningOverlay(),
    ]);
    final b = await shelfWith([], storage: store);
    expect(b.learningProfiles, ['Default', 'Second']);
    expect(b.activeLearner, 'Second');
    expect(b.learningOverlay, isTrue);
    expect(b.learningProfile!.isDeclared(key), isTrue);
    expect(b.learningProfile!.preferences.skill, LearningSkill.syntax);
    await b.selectLearner('Default');
    expect(b.learningOverlay, isFalse);
    expect(b.learningProfile!.toJson(), original.toJson());
    expect(() => b.selectLearner('  '), throwsArgumentError);
  });

  test('broken profile index does not block reading or replace existing progress', () async {
    final store = MemoryStorage();
    await store.write('learning-profiles.json', utf8.encode('{"version":99}'));
    final shelf = await shelfWith([greek()], storage: store);
    expect((await shelf.open('gnt')).passageCount, greaterThan(0));
    await expectLater(shelf.openLearningProfile(), throwsA(anything));
    await expectLater(shelf.updateLearningProfile((_) {}), throwsA(anything));
    expect(await store.read('learning-profile.json'), isNull);
  });

  testWidgets('overlapping passages stay scoped when comparing chapter coverage', (tester) async {
    final shelf = await shelfWith([greek()]);
    await openStudy(tester, shelf, initial: await shelf.open('gnt'));
    await tapVisible(tester, find.text('Study a passage'));
    final field = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(field, 'John 1:1-2; John 1:2; John 2:1');
    await tapVisible(tester, find.text('Open'));
    expect(find.textContaining('3 selected passages'), findsOneWidget);
    expect(find.textContaining('0/4 mastered running tokens'), findsOneWidget);
    await tapVisible(tester, find.text('Compare sections'));
    final row = find.descendant(of: find.byType(AlertDialog), matching: find.byType(ListTile));
    expect(row, findsNWidgets(2));
    await tapVisible(tester, row.first);
    expect(find.textContaining('2 selected passages'), findsOneWidget);
    expect(find.textContaining('0/3 mastered running tokens'), findsOneWidget);
  });

  test('route parser and formatter handle /learn tab', () {
    expect(parseFolioRoute('/learn'), isA<HomeTabRoute>().having((r) => r.index, 'index', 5));
    expect(parseFolioRoute('#/learn'), isA<HomeTabRoute>().having((r) => r.index, 'index', 5));
    expect(tabRouteName(5), '/learn');
  });

  testWidgets('deep link to /learn opens workspace and runs typed and multiple-choice reviews', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/learn'));
    await tester.pumpAndSettle();
    expect(find.byType(LearnPage), findsOneWidget);
    expect(find.text('Choose an installed text'), findsOneWidget);

    // Choose the installed Greek edition.
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of gnt').last);
    await tester.pumpAndSettle();

    // Verify exact coverage denominator (81 running tokens, 4 unique lemmas).
    expect(find.text('Measured vocabulary coverage · 0.0%'), findsOneWidget);
    expect(find.text('0/81 mastered running tokens'), findsOneWidget);
    expect(
      find.text('0 declared known · 0 learning · 0 unanalysed · 4 unknown lemmas'),
      findsOneWidget,
    );

    // Start a typed recognition session: λόγος (78 occurrences) comes first.
    await tapVisible(tester, find.text('Start review session'));
    expect(find.text('1/4 · Title of gnt · JHN.1.2'), findsOneWidget);
    expect(find.text('λόγος'), findsOneWidget);

    // Answer correctly via typed input (moves to learning; still not mastered on day 1).
    await tester.enterText(find.byKey(const ValueKey('learning-answer')), 'word');
    await tapVisible(tester, find.text('Check'));
    expect(find.textContaining('Correct · Next review'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('declared known'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('0 declared known · 78 learning · 0 unanalysed · 4 unknown lemmas'),
      findsOneWidget,
    );

    // Reveal the next answer and continue (assisted).
    await tapVisible(tester, find.text('Show answer'));
    await tapVisible(tester, find.text('Continue (assisted)'));
    await tester.scrollUntilVisible(
      find.textContaining('declared known'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('0 declared known · 79 learning · 0 unanalysed · 4 unknown lemmas'),
      findsOneWidget,
    );

    // Switch to multiple choice and start a fresh session for remaining words.
    final toggle = find.widgetWithText(SwitchListTile, 'Multiple choice');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Start review session'));
    expect(find.byType(OutlinedButton), findsWidgets);

    // Declare γάμος known from its vocabulary list popup menu.
    final gamosRow = find.widgetWithText(ListTile, 'γάμος · wedding');
    await tester.scrollUntilVisible(gamosRow, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: gamosRow, matching: find.byType(PopupMenuButton<String>)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Declare known').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('1 declared known'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('1 declared known'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('collection study and reading readiness comparison work across editions', (
    tester,
  ) async {
    final shelf = await shelfWith([greek(), _secondGreek()]);
    final pack = await shelf.openTransient('gnt');
    final logosKey = LearningKey.at(pack, 2)!;
    await shelf.updateLearningProfile((p) => p.declare(logosKey, true));

    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/learn'));
    await tester.pumpAndSettle();

    // Open collection picker and select both Greek editions.
    await tapVisible(tester, find.text('Study a collection'));
    expect(find.text('Choose editions to study together'), findsOneWidget);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Title of gnt'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Title of gnt2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Both editions share λόγος (G3056), so 78 + 1 = 79 tokens are declared known.
    expect(find.textContaining('2 · '), findsOneWidget);
    expect(find.text('0/83 mastered running tokens'), findsOneWidget);
    expect(find.textContaining('79 declared known'), findsOneWidget);

    // Compare reading readiness across installed editions.
    await tapVisible(tester, find.text('Compare reading readiness'));
    expect(find.text('96.3%'), findsOneWidget); // 78/81 for gnt
    expect(find.text('50.0%'), findsOneWidget); // 1/2 for gnt2
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader mastery overlay, interlinear labels, and word details jump to LearnPage', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final shelf = await shelfWith([greek(), lexicon()]);
      final pack = await shelf.openTransient('gnt');
      final archeKey = LearningKey.at(pack, 1)!; // ἀρχή (G0746)
      await shelf.updateLearningProfile((p) => p.declare(archeKey, true));

      await show(tester, shelf, desktop);
      await tester.tap(find.text('Title of gnt'));
      await tester.pumpAndSettle();

      // Enable vocabulary mastery overlay from the reader menu.
      await chooseInMenu(tester, 'Show vocabulary mastery');
      expect(shelf.learningOverlay, isTrue);
      expect(find.textContaining('Vocabulary: green mastered'), findsOneWidget);

      // Switch to word-by-word interlinear view and verify accessible mastery labels.
      await tester.tap(find.byTooltip('Reading view'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Word by word').last);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(r'\bdeclared\b')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp(r'\bunknown\b')), findsWidgets);

      // Switch back to text view, tap ἀρχῇ, check status in WordDetails, and jump to LearnPage.
      await tester.tap(find.byTooltip('Reading view'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Text').last);
      await tester.pumpAndSettle();
      await tapWord(tester, 'ἀρχῇ');
      expect(find.textContaining('Vocabulary status'), findsNothing);
      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byTooltip('Learn this word'),
          matching: find.byIcon(Icons.school_outlined),
        ),
      );
      expect(icon.color, Colors.blue);
      expect(icon.semanticLabel, 'declared');
      await tapVisible(tester, find.byTooltip('Learn this word'));
      expect(find.byType(LearnPage), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ἀρχή · beginning'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ἀρχή · beginning'), findsOneWidget);
      await tester.tap(find.text('ἀρχή · beginning'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Device pronunciation · ἀρχή')), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('1 declared known'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('1 declared known'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('LearnPage renders cleanly in German and French on a narrow phone', (tester) async {
    final shelf = await shelfWith([greek()]);
    final pack = await shelf.openTransient('gnt');
    addTearDown(() => appLanguage = 'en');

    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (lang, title, coverage, collection) in const [
      ('de', 'Lernen', 'Gemessene Wortschatzabdeckung', 'Eine Sammlung lernen'),
      ('fr', 'Apprendre', 'Couverture lexicale mesurée', 'Étudier une collection'),
    ]) {
      appLanguage = lang;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: LearnPage(initialPack: pack)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.textContaining(coverage), findsOneWidget);
      expect(find.text(collection), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a shelf without lemma layers offers no empty collection chooser', (tester) async {
    final shelf = await shelfWith([plain()]);
    await openStudy(tester, shelf, initial: await shelf.open('plain'));
    expect(find.text('Study a collection'), findsNothing);
    expect(find.textContaining('No supplied lemma layer'), findsOneWidget);
  });

  testWidgets('study only selected editions and follow a revealed gloss to its exact token', (
    tester,
  ) async {
    final shelf = await shelfWith([plain(), greek(), latin(), lexicon()]);
    await openStudy(tester, shelf, initial: await shelf.open('plain'));
    await tapVisible(tester, find.text('Study a collection'));
    final dialog = find.byType(AlertDialog);
    Finder inside(String text) => find.descendant(of: dialog, matching: find.text(text));
    expect(inside('Title of plain'), findsNothing);
    expect(inside('Title of lex'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Open')).onPressed,
      isNull,
    );
    await tapVisible(tester, inside('Title of gnt'));
    await tapVisible(tester, inside('Title of vulgate'));
    await tapVisible(tester, inside('Open'));
    expect(find.text('2 · Title of gnt · Title of vulgate'), findsOneWidget);
    await tapVisible(tester, find.text('Start review session'));
    expect(find.text('Edition gloss'), findsOneWidget);
    expect(find.text('Open source occurrence'), findsNothing);
    await tapVisible(tester, find.text('Show answer'));
    await tapVisible(tester, find.text('Open source occurrence'));
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    final pack = await shelf.open('gnt');
    expect(reader.id, 'gnt');
    expect(reader.ref, pack.refs[1]);
    expect(reader.word?.resolve(pack), pack.start(1));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Continue (assisted)'), findsOneWidget);
  });
}
