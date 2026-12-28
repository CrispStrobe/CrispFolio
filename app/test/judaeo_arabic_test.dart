import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _judaeoArabicPack() {
  final builder = PackBuilder(info('kuzari-jrb', 'jrb', 'numbers'));
  builder
    ..passage('1.1')
    ..token('אלעקל', after: ' ')
    ..token('צׄרב', after: ' ')
    ..token('מקאלה', after: '.');
  builder
    ..passage('1.2')
    ..token('דלאלהׄ', after: ' ')
    ..token('אלכׄלק', after: '.');
  return ImportResult(builder);
}

String _renderedPassageText(WidgetTester tester, String id) {
  final out = StringBuffer();
  for (final element in find.byType(PassageText).evaluate()) {
    final widget = element.widget as PassageText;
    if (widget.pack.info.id != id) continue;
    final rich = tester.widget<RichText>(
      find.descendant(of: find.byWidget(widget), matching: find.byType(RichText)),
    );
    out.write(rich.text.toPlainText());
  }
  return out.toString();
}

void main() {
  testWidgets(
    'reader toggles reversible Judaeo-Arabic Arabic script view and exposes ambiguities',
    (tester) async {
      final shelf = await shelfWith([_judaeoArabicPack()]);
      await show(tester, shelf, desktop);

      await tester.tap(find.text('Title of kuzari-jrb'));
      await tester.pumpAndSettle();

      // Default view preserves original Hebrew-script Judaeo-Arabic source code points.
      expect(_renderedPassageText(tester, 'kuzari-jrb'), contains('אלעקל צׄרב מקאלה.'));
      expect(shelf.showJudaeoArabicScript, isFalse);

      // Tapping an undotted Judaeo-Arabic word shows both Arabic script and ambiguous letters.
      await tapWord(tester, 'מקאלה');
      expect(find.text('Arabic script: مقاله'), findsOneWidget);
      expect(find.text('Ambiguous letters: ה → ه / ة'), findsOneWidget);

      // Tapping a dotted word shows unambiguous Arabic script with no ambiguity line.
      await tapWord(tester, 'צׄרב');
      expect(find.text('Arabic script: ضرب'), findsOneWidget);
      expect(find.textContaining('Ambiguous letters:'), findsNothing);

      // Toggle Arabic script view in Options menu.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arabic script view').last);
      await tester.pumpAndSettle();

      expect(shelf.showJudaeoArabicScript, isTrue);
      final arabicRendered = _renderedPassageText(tester, 'kuzari-jrb');
      expect(arabicRendered, contains('العقل ضرب مقاله.'));
      expect(arabicRendered, contains('دلالة الخلق.'));

      // Underlying pack code points remain untouched; toggling back restores exact Hebrew script.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arabic script view').last);
      await tester.pumpAndSettle();
      expect(shelf.showJudaeoArabicScript, isFalse);
      expect(_renderedPassageText(tester, 'kuzari-jrb'), contains('אלעקל צׄרב מקאלה.'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cross-script Arabic search finds Judaeo-Arabic passages in SearchPage', (
    tester,
  ) async {
    final shelf = await shelfWith([_judaeoArabicPack()]);
    await show(tester, shelf, desktop);

    // Navigate to Search tab and search with Arabic script for a Judaeo-Arabic word.
    await tester.tap(find.text('Search').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'الخلق');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.textContaining('1.2'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
