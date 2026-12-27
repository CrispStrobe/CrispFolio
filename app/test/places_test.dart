import 'package:crispfolio/main.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Four chapters of six words, with [marks] by the number of the word.
ImportResult _text(String id, List<(int, String, String, String?)> marks) {
  final pack = PackBuilder(info(id, 'la', 'plain'));
  for (var c = 1; c <= 4; c++) {
    pack.passage('$c');
    for (final w in ['primum', 'verbum', 'tertium', 'quartum', 'quintum', 'sextum']) {
      pack.token('$w$c');
    }
  }
  for (final (at, unit, n, witness) in marks) {
    pack.annotations.add(
      Annotation('milestone', at, at, {'unit': unit, 'n': n, 'witness': ?witness}),
    );
  }
  return ImportResult(pack);
}

Finder _shown(String text) => find.textContaining(text, findRichText: true);

void main() {
  testWidgets('columns stand in the text, lead to it and are copied with it', (tester) async {
    final shelf = await shelfWith([
      _text('metalogicon', [
        (0, 'PL', '199.823', null),
        (2, 'PL', '199.823B', null),
        (8, 'PL', '199.823C', null),
        (14, 'PL', '199.824', null),
      ]),
    ]);
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/metalogicon/1'));
    await tester.pumpAndSettle();
    expect(_shown('verbum1 823\u00a0B\u2002tertium1'), findsOneWidget);
    expect(_shown('verbum2 823\u00a0C\u2002tertium2'), findsOneWidget);

    // A word behind a mark is still the word that is tapped.
    final text = tester
        .widgetList<PassageText>(find.byType(PassageText))
        .firstWhere((t) => t.from == 0);
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: PassageText(
              pack: text.pack,
              from: 0,
              to: 6,
              style: const TextStyle(fontSize: 20),
              places: true,
              onWord: (t) => tapped = t,
            ),
          ),
        ),
      ),
    );
    await tester.tapOnText(find.textRange.ofSubstring('quartum1'));
    expect(tapped, 3);
    tapped = null;
    await tester.tapOnText(find.textRange.ofSubstring('823\u00a0B'));
    expect(tapped, isNull);
  });

  testWidgets('a link to a part of a column opens it', (tester) async {
    final shelf = await shelfWith([
      _text('metalogicon', [
        (0, 'PL', '199.823', null),
        (6, 'PL', '199.823B', null),
        (18, 'PL', '199.823C', null),
      ]),
    ]);
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final place = Uri.encodeComponent('PL 199, 823 B');
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/metalogicon/$place'));
    await tester.pumpAndSettle();
    expect(find.text('Cited range: 2–3 · PL 199, 823 B'), findsOneWidget);
  });

  testWidgets('the marks can be hidden', (tester) async {
    final shelf = await shelfWith([
      _text('ordinatio', [
        (0, leafUnit, '7r', 'S'),
        (2, leafUnit, '7v', 'S'),
        (2, leafUnit, '12rb', 'P'),
      ]),
    ]);
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/ordinatio/1'));
    await tester.pumpAndSettle();
    // Two books have the text, so each mark says which it is from.
    expect(_shown('S\u00a07v\u00a0·\u00a0P\u00a012rb'), findsOneWidget);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Columns and leaves'));
    await tester.pumpAndSettle();
    expect(shelf.showPlaces, isFalse);
    expect(_shown('12rb'), findsNothing);
    expect(_shown('verbum1 tertium1'), findsOneWidget);
  });

  testWidgets('a passage is copied with its column', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final shelf = await shelfWith([
      _text('metalogicon', [(0, 'PL', '199.823', null), (2, 'PL', '199.823B', null)]),
    ]);
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/metalogicon/1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').first);
    await tester.pumpAndSettle();
    expect(find.text('PL 199, 823 A–B'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy with reference'));
    await tester.pumpAndSettle();
    expect(copied, contains('1, Title of metalogicon, PL 199, 823 A–B)'));
  });

  testWidgets('a volume of Migne has the columns beside it', (tester) async {
    ImportResult volume(String id, String language, int column) {
      final pack = PackBuilder(info(id, language, 'plain'));
      var at = 0;
      for (var page = 0; page < 3; page++) {
        for (final letter in ['', 'B', 'C', 'D']) {
          final n = '${column + 2 * page}$letter';
          pack
            ..annotations.add(Annotation('milestone', at, at, {'unit': 'PG', 'n': '124.$n'}))
            ..passage('$id${at ~/ 5}');
          for (var w = 0; w < 5; w++, at++) {
            // Two words that render each other, not at the same height.
            final told = language == 'grc' ? (3, 'εἰρήνη') : (1, 'pax');
            pack.token(page == 0 && letter == 'B' && w == told.$1 ? told.$2 : '$language$n$w');
          }
        }
      }
      return ImportResult(pack);
    }

    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = await shelfWith([volume('pg.124', 'grc', 501)]);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/pg.124'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side by side'));
    await tester.pumpAndSettle();
    expect(find.text('The columns beside it in Migne'), findsOneWidget);
    expect(find.text('Patrologia Graeca, vol. 124'), findsWidgets);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Once it is here, it needs no matching.
    await shelf.add((volume('migne-graeca.124', 'la', 502).pack).build());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side by side'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of migne-graeca.124'));
    await tester.pumpAndSettle();
    expect(_shown('la502B0'), findsOneWidget);
    expect(find.textContaining('divided differently'), findsNothing);

    // A tap on a word shows which one renders it. These links are in no file, so they cannot be corrected.
    await tester.tapOnText(find.textRange.ofSubstring('εἰρήνη').first);
    await tester.pumpAndSettle();
    expect(find.text('pax'), findsOneWidget);
    expect(find.text('Correct the link'), findsNothing);

    // And how it is rendered in the whole volume, with the places.
    await tester.ensureVisible(find.text('Its counterparts throughout the text'));
    await tester.tap(find.text('Its counterparts throughout the text'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 places have a linked word'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('pax  1', findRichText: true));
    await tester.tap(find.textContaining('pax  1', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'pg.1241'), findsOneWidget);
  });
}
