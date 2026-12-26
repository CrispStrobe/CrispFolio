import 'package:crispfolio/pages/collections_page.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Finder heading(String title) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(title));

void main() {
  testWidgets('an author search can reach a facsimile without a downloadable text', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Browse by author and work'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Wrocław 724');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    // The only text of its author stands there without the levels between.
    expect(find.textContaining('Aldobrandinus de Tuscanella'), findsOneWidget);
    await tester.tap(find.text('Opus sermonum de tempore'));
    await tester.pumpAndSettle();
    expect(find.textContaining('163ra'), findsWidgets);
    expect(find.byType(OfferTile), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a search for a single volume offers it at once', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.enterText(find.byType(TextField), 'Patrologia Latina, vol. 199');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Search collections for'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Download Patrologia Latina, vol. 199'), findsOneWidget);
    // All volumes stand under one author, each with a single text.
    await tester.enterText(find.byType(TextField), 'Patrologia Latina, vol. 19');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsNothing);
    await tester.tap(find.text('Patres Ecclesiae Latinae'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Download Patrologia Latina, vol. 19'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('author search drills into a work, language, source and variant', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Browse by author and work'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'De mystica theologia');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    for (final title in [
      'Pseudo-Dionysius',
      'De mystica theologia',
      'Latin (la)',
      'Vetera Novis: scholastic texts',
    ]) {
      await tester.tap(find.text(title).last);
      await tester.pumpAndSettle();
    }
    expect(find.byType(OfferTile), findsOneWidget);
    expect(
      tester.widget<OfferTile>(find.byType(OfferTile)).entry.info().id,
      'vetera-novis.mystical-theology.la',
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [phone, desktop]) {
    testWidgets('find a work in all collections, download it and open it ($size)', (tester) async {
      final shelf = await shelfWith([greek()]);
      await show(tester, shelf, size);
      await tester.scrollUntilVisible(
        find.text('Find a work in the collections'),
        200,
        // The field above the texts scrolls too.
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Find a work in the collections'));
      await tester.pumpAndSettle();
      expect(heading('Collections'), findsOneWidget);
      expect(find.byType(OfferTile), findsNothing);

      await tester.enterText(find.byType(TextField), 'plato ion burnet perseus');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('1 work'), findsOneWidget);
      expect(find.textContaining('Perseus: Greek · CC BY-SA 4.0'), findsOneWidget);

      await tester.tap(find.byTooltip('Download Ion'));
      await tester.pumpAndSettle();
      expect(shelf.has('tlg0059.tlg027.perseus-grc2'), isTrue);
      await tester.tap(find.byTooltip('Read Ion'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Read Ion'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a collection lists its works', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    final collection = collections.firstWhere((c) => c.id == 'diorisis');
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(collection.title),
      200,
      scrollable: find
          .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
          .last,
    );
    await tester.ensureVisible(find.text(collection.title));
    await tester.pumpAndSettle();
    await tester.tap(find.text(collection.title));
    await tester.pumpAndSettle();
    expect(heading(collection.title), findsOneWidget);
    expect(find.byType(OfferTile), findsWidgets);

    await tester.enterText(find.byType(TextField), 'nothing like this');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Nothing found'), findsOneWidget);
  });

  test('works of closed servers are only hidden in browsers', () {
    expect(collectionsHere, hasLength(collections.length));
  });

  testWidgets('source search filters by language and shows collection metadata', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();

    // Open (i) technical metadata for the first collection.
    await tester.tap(find.byTooltip('Technical metadata').first);
    await tester.pumpAndSettle();
    expect(find.text('Identifier'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Filter by language dropdown and reset.
    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('(grc)').first);
    await tester.pumpAndSettle();
    expect(find.text('Reset'), findsOneWidget);
    // The row of filters scrolls sideways, and this comes last.
    await tester.ensureVisible(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Reset'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
