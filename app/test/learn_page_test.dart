import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/learn_page.dart';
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

void main() {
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
    expect(find.text('1/4 · gnt · JHN.1.2'), findsOneWidget);
    expect(find.text('λόγος'), findsOneWidget);

    // Answer correctly via typed input (moves to learning; still not mastered on day 1).
    await tester.enterText(find.byType(TextField), 'word');
    await tapVisible(tester, find.text('Check'));
    expect(find.text('Correct'), findsOneWidget);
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
    final toggle = find.byType(SwitchListTile);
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
      expect(find.text('Vocabulary status: declared'), findsOneWidget);
      await tapVisible(tester, find.text('Learn this word'));
      expect(find.byType(LearnPage), findsOneWidget);
      expect(find.text('ἀρχή · beginning'), findsOneWidget);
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
}
