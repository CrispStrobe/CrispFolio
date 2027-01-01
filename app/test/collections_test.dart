import 'package:crispfolio/data/corpus.dart';
import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/authors_page.dart';
import 'package:crispfolio/pages/collections_page.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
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
    // The only text of its work stands there without the levels between.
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
    await tester.enterText(find.byType(TextField), 'Patrologia Latina, vol. 19');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Download Patrologia Latina, vol. 19'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the books of a work stand below it in order', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Browse by author and work'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Lingua Latina');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'De lingua Latina').first);
    await tester.pumpAndSettle();
    double top(String title) => tester.getTopLeft(find.text(title, skipOffstage: false)).dy;
    expect(top('Lingua Latina V'), lessThan(top('Lingua Latina VI')));
    expect(top('Lingua Latina VIII'), lessThan(top('Lingua Latina VIIII')));
    expect(top('Lingua Latina VIIII'), lessThan(top('Lingua Latina X')));

    // All at once, without the fragments, which are no book.
    final all = find.textContaining('Download all 6 books', skipOffstage: false);
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(all, findsNothing);
    expect(find.byTooltip('Read Lingua Latina V', skipOffstage: false), findsOneWidget);
    expect(find.byTooltip('Read Lingua Latina X', skipOffstage: false), findsOneWidget);
    expect(
      find.byTooltip('Download Lingua Latina, Fragmenta', skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('author search leads to a work with its languages, sources and variants', (
    tester,
  ) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Browse by author and work'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'De mystica theologia');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.textContaining('Pseudo-Dionysius'),
        matching: find.widgetWithText(ListTile, 'De mystica theologia'),
      ),
    );
    await tester.pumpAndSettle();
    for (final heading in ['Ancient Greek', 'Latin', 'Vetera Novis: scholastic texts']) {
      expect(find.text(heading, skipOffstage: false), findsWidgets);
    }
    expect(
      tester
          .widgetList<OfferTile>(find.byType(OfferTile, skipOffstage: false))
          .map((t) => t.entry.info().id),
      contains('vetera-novis.mystical-theology.la'),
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
      expect(find.text('1 edition'), findsOneWidget);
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

  testWidgets('filtered edition count and saved scope use the same edition', (tester) async {
    final shelf = await shelfWith([]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'plato ion burnet perseus');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('1 edition'), findsOneWidget);
    final id = tester.widget<OfferTile>(find.byType(OfferTile)).entry.info().id;
    await tester.tap(find.byKey(const ValueKey('save-catalogue-scope')));
    await tester.pumpAndSettle();
    expect(find.text('Matching editions: 1'), findsOneWidget);
    expect(find.text('1 edition needs downloading before searching.'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(shelf.searchScopes.scopes.single.editionIds, [id]);
    expect(shelf.searchScopes.scopes.single.resolve(shelf.packs).missingIds, [id]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reviewed author aliases give identical offers across scripts', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();
    Future<(String, List<String>)> results(String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      final count = tester.widget<Text>(find.textContaining(RegExp(r'^\d+ editions?$'))).data!;
      final ids = tester
          .widgetList<OfferTile>(find.byType(OfferTile))
          .map((tile) => tile.entry.info().id)
          .toList();
      expect(ids, isNotEmpty);
      return (count, ids);
    }

    for (final aliases in [
      ['Alfarabi', 'al-Fārābī', 'Alpharabius', 'الفارابي', 'אלפאראבי'],
      ['Ibn Rusd', 'Ibn Rushd', 'Averroes', 'ابن رشد', 'אבן רשד'],
    ]) {
      final expected = await results(aliases.first);
      for (final alias in aliases.skip(1)) {
        final actual = await results(alias);
        expect(actual.$1, expected.$1, reason: alias);
        expect(actual.$2, orderedEquals(expected.$2), reason: alias);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('exact reviewed author queries keep grouped browsing on the same identity', (
    tester,
  ) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Browse by author and work'));
    await tester.pumpAndSettle();
    for (final alias in ['Alfarabi', 'al-Fārābī', 'الفارابي', 'אלפאראבי']) {
      await tester.enterText(find.byType(TextField), alias);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.textContaining('Matching editions:'), findsOneWidget);
      expect(find.byKey(const ValueKey('save-catalogue-scope')), findsOneWidget);
      expect(find.textContaining('1 author · Matching editions:'), findsOneWidget, reason: alias);
      final tile = tester.widget<AuthorTile>(find.byType(AuthorTile));
      final count = tile.matchingEditions!;
      expect(find.text('1 author · Matching editions: $count'), findsOneWidget, reason: alias);
      expect(find.byType(AuthorTile), findsOneWidget, reason: alias);
      expect(find.byType(WorkTile), findsNothing, reason: alias);
    }
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('catalogue facets narrow searchable editions and reset with the other filters', (
    tester,
  ) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Plato Republic');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catalogue facets'));
    await tester.pumpAndSettle();
    final political = find.textContaining('Philosophy › Political philosophy ·');
    expect(political, findsOneWidget);
    await tester.ensureVisible(political);
    await tester.tap(political);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply facets'));
    await tester.pumpAndSettle();
    expect(find.text('Catalogue facets (1)'), findsOneWidget);
    expect(find.byType(OfferTile), findsWidgets);
    expect(find.text('Export (TSV)'), findsOneWidget);
    expect(
      tester
          .widgetList<OfferTile>(find.byType(OfferTile))
          .every(
            (tile) =>
                CataloguePilotIndex(forStore: false)
                    .claimsFor(tile.entry.info())
                    .any((c) => c.path == 'philosophy/political-philosophy'),
          ),
      isTrue,
    );
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Catalogue facets'), findsOneWidget);
    expect(find.byType(OfferTile), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalogue chronology includes BCE editions, excludes CE dates and resets', (
    tester,
  ) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Plato Republic');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsWidgets);

    await tester.tap(find.text('Historical dates'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    final years = find.descendant(of: dialog, matching: find.byType(TextField));
    await tester.enterText(years.first, '400');
    await tester.enterText(years.last, '300');
    await tester.tap(find.text('Apply date filters'));
    await tester.pumpAndSettle();
    expect(find.text('The date range is reversed.'), findsOneWidget);

    final eras = find.descendant(
      of: dialog,
      matching: find.byType(DropdownButton<HistoricalDateEra>),
    );
    for (final era in [eras.first, eras.last]) {
      await tester.ensureVisible(era);
      await tester.tap(era);
      await tester.pumpAndSettle();
      await tester.tap(find.text('BCE').last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Apply date filters'));
    await tester.pumpAndSettle();
    expect(find.text('Historical dates · Death year'), findsOneWidget);
    expect(find.text('Death year · 400 BCE – 300 BCE'), findsOneWidget);
    expect(find.byType(OfferTile), findsWidgets);
    expect(find.text('Export (TSV)'), findsOneWidget);
    expect(find.text('More formats'), findsOneWidget);
    await tester.tap(find.text('More formats'));
    await tester.pumpAndSettle();
    expect(find.text('Workbook (XLSX)'), findsOneWidget);
    expect(find.text('Editions (JSONL)'), findsOneWidget);
    expect(find.text('Authors (TSV)'), findsOneWidget);
    expect(find.text('Authors (JSONL)'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Historical dates · Death year'));
    await tester.pumpAndSettle();
    final ce = find.descendant(
      of: dialog,
      matching: find.byType(DropdownButton<HistoricalDateEra>),
    );
    for (final era in [ce.first, ce.last]) {
      await tester.ensureVisible(era);
      await tester.tap(era);
      await tester.pumpAndSettle();
      await tester.tap(find.text('CE').last);
      await tester.pumpAndSettle();
    }
    await tester.enterText(years.first, '300');
    await tester.enterText(years.last, '400');
    await tester.tap(find.text('Apply date filters'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing found'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Historical dates'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

  testWidgets('CAT-03 catalogue sort modes reorder results and reset cleanly', (tester) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Find a work in the collections'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Plato Republic');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsWidgets);

    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    expect(find.text('Author A–Z'), findsOneWidget);
    expect(find.text('Title A–Z'), findsOneWidget);
    expect(find.text('Most editions'), findsOneWidget);

    await tester.tap(find.text('Title A–Z'));
    await tester.pumpAndSettle();
    expect(find.text('Title A–Z'), findsOneWidget);
    expect(find.byType(OfferTile), findsWidgets);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Sort'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('most editions follows the distinct text counts shown on author tiles', (
    tester,
  ) async {
    await show(tester, await shelfWith([]), desktop);
    await tester.tap(find.text('Browse by author and work'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Most editions'));
    await tester.pumpAndSettle();
    final counts = tester
        .widgetList<AuthorTile>(find.byType(AuthorTile))
        .map((tile) => tile.author.variantCount)
        .toList();
    expect(counts.length, greaterThan(1));
    expect(counts, [...counts]..sort((a, b) => b.compareTo(a)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('CAT-01/CAT-03 By work grouping and Copy filter link work with initialFilter', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    final initial = CatalogueFilterState(
      query: 'Republic',
      groupBy: 'work',
      sort: 'titleAsc',
      facets: {
        CatalogueFacetDimension.tradition: CatalogueFacetSelection(
          dimension: CatalogueFacetDimension.tradition,
          paths: const ['platonic'],
        ),
      },
    );
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: CollectionsPage(initialFilter: initial)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('By work'), findsOneWidget);
    expect(find.text('Catalogue facets (1)'), findsOneWidget);
    expect(find.byKey(const ValueKey('copy-catalogue-filter-link')), findsOneWidget);
    expect(find.byType(WorkTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('copying a collection-specific catalogue link retains its source', (tester) async {
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    final collection = collectionsHere.first;
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: CollectionsPage(collection: collection)),
      ),
    );
    await tester.pumpAndSettle();

    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map<Object?, Object?>)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('copy-catalogue-filter-link')));
    final parsed = parseFolioRoute(Uri.parse(clipboard!).fragment) as CatalogueRoute;
    expect(parsed.filter.collectionId, collection.id);
    expect(tester.takeException(), isNull);
  });
}
