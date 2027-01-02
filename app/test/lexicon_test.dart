import 'package:crispfolio/pages/lexicon_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Two words that differ only in their accents.
ImportResult _into() => importMacula([
  head,
  for (var v = 1; v < 4; v++) 'MRK 1:$v!1\tεἰς\t.\tεἰς\t1519\tPREP\tinto',
  'MRK 1:4!1\tεἷς\t.\tεἷς\t1520\tA-NSM\tone',
], info('mark', 'grc', 'bible'));

void main() {
  for (final size in [phone, desktop]) {
    testWidgets('the lexicon lists dictionary forms and leads to their places ($size)', (
      tester,
    ) async {
      final shelf = await shelfWith([
        greek(),
        _into(),
        latin(),
        importPlain('λόγος', info('plain', 'grc', 'plain')),
      ]);
      await show(tester, shelf, size);
      await tester.tap(find.byIcon(Icons.search_outlined).first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Lexicon'),
        200,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical).last,
      );
      await tester.tap(find.text('Lexicon'));
      await tester.pumpAndSettle();
      expect(find.byType(LexiconPage), findsOneWidget);
      expect(find.text('λόγος'), findsOneWidget);
      expect(find.text('principium'), findsNothing);
      expect(find.text('6 words · from 2 texts · 1 text has no dictionary forms'), findsOneWidget);

      // Without accents both are found, and each by its meaning.
      final field = find.descendant(of: find.byType(LexiconPage), matching: find.byType(TextField));
      await tester.enterText(field, 'εις');
      await tester.pumpAndSettle();
      expect(find.textContaining('2 words'), findsOneWidget);
      await tester.enterText(field, 'one');
      await tester.pumpAndSettle();
      expect(find.text('εἰς'), findsNothing);

      await tester.tap(find.text('εἷς'));
      await tester.pumpAndSettle();
      expect(find.text('Title of mark'), findsOneWidget);
      expect(find.textContaining('Mark 1:4'), findsWidgets);
      expect(find.textContaining('Mark 1:1'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
