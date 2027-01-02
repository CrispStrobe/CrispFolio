import 'package:crispfolio/pages/reader/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bible offers follow book coverage, store restrictions and the shelf', () async {
    final shelf = await shelfWith([
      importVerseLines(
        'Genesis\nPsalm\nJohn\nRomans\nTobit',
        'GEN 1:1\nPSA 1:1\nJHN 1:1\nROM 1:1\nTOB 1:1',
        info('vulgata', 'la', 'bible'),
      ),
      importVerseLines('Anfang', 'GEN 1:1', info('luther', 'de', 'bible')),
    ], forStore: true);
    final reader = ReaderController(pack: await shelf.open('vulgata'), shelf: shelf);
    addTearDown(reader.dispose);
    Set<String> choices() => reader.suggestedEditions.map((entry) => entry.info().id).toSet();
    expect(choices(), containsAll(['elberfelder', 'wlc', 'onkelos', 'wycliffe', 'kjv', 'segond']));
    expect(choices().intersection({'sblgnt', 'tagnt', 'lxx-swete', 'luther', 'vulgata'}), isEmpty);
    expect(reader.suggestedEditions.every((entry) => entry.info().licence.storeSafe), isTrue);
    reader.trackPassage(1);
    expect(choices().intersection({'wycliffe', 'onkelos'}), isEmpty);
    reader.trackPassage(2);
    expect(choices(), containsAll(['elberfelder', 'wycliffe', 'sblgnt', 'tagnt', 'byz']));
    expect(choices().intersection({'wlc', 'jps1917', 'brenton'}), isEmpty);
    reader.trackPassage(3);
    expect(choices(), isNot(contains('wycliffe')));
    reader.trackPassage(4);
    expect(choices(), containsAll(['kjv', 'douay']));
    expect(choices(), isNot(contains('elberfelder')));
    reader.trackPassage(0);
    await shelf.remove('luther');
    expect(choices(), contains('luther'));
  });

  testWidgets('a verse and the toolbar offer searchable Elberfelder downloads', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('In principio', 'GEN 1:1', info('vulgata', 'la', 'bible')),
      importVerseLines('Am Anfang', 'GEN 1:1', info('luther', 'de', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/vulgata,luther/GEN.1.1');
    Future<void> checkSearch() async {
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      await tester.enterText(
        find.descendant(of: dialog, matching: find.byType(TextField)),
        'elberfelder',
      );
      await tester.pumpAndSettle();
      expect(find.text('Elberfelder Bibel'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(shelf.has('elberfelder'), isFalse);
    }

    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Elberfelder Bibel ('), findsOneWidget);
    await tapVisible(tester, find.textContaining('Find editions ('));
    await checkSearch();
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.textContaining('Texts to download ('));
    await checkSearch();
  });

  testWidgets('a merged psalm heading aligns with the title in another edition', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('Title\nVerse', 'PSA 3:1\nPSA 3:2', info('hebrew', 'hbo', 'bible')),
      importVerseLines('Merged title and verse', 'PSA 3:1', entryOf('elberfelder').info()),
    ]);
    await show(tester, shelf, desktop, route: '/read/hebrew/PSA.3.1');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    expect(find.text('Merged title and verse', findRichText: true), findsWidgets);
  });
}
