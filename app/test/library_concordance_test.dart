import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/bilingual_concordance_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('library bilingual search opens with selected languages and finds stored links', (
    tester,
  ) async {
    final a = ImportResult(
      PackBuilder(info('g', 'grc', 'plain'))
        ..passage('1')
        ..token('λόγος', layers: {'lemma': 'λόγος'}),
    );
    final b = ImportResult(
      PackBuilder(info('l', 'la', 'plain'))
        ..passage('1')
        ..token('verbum', layers: {linkLayer('g'): '1'}),
    );
    final shelf = await shelfWith([a, b]);
    tester.view
      ..physicalSize = const Size(1000, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: LibraryConcordancePage(sourceLanguage: 'grc', targetLanguage: 'la'),
        ),
      ),
    );
    final search = find.widgetWithText(FilledButton, 'Search');
    expect(tester.widget<FilledButton>(search).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'λογος');
    await tester.pump();
    expect(tester.widget<FilledButton>(search).onPressed, isNotNull);
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(find.text('Linked edition pairs searched: 1'), findsOneWidget);
    final rendering = '${fold('λόγος', 'grc')} → verbum';
    expect(find.text(rendering), findsOneWidget);
    await tester.tap(find.text(rendering));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Open source occurrence'), findsOneWidget);
    expect(find.byTooltip('Open target occurrence'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
