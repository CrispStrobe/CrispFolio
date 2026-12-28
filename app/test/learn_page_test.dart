import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/learn_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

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
