import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/data/secrets.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/pages/collections_page.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:crispfolio/parts/reader_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  test('route parser and formatter handle tabs, search queries, marks, and reader refs', () {
    expect(parseFolioRoute('/'), isA<HomeTabRoute>().having((r) => r.index, 'index', 0));
    expect(parseFolioRoute('/texts'), isA<HomeTabRoute>().having((r) => r.index, 'index', 0));
    expect(
      parseFolioRoute('/search?q=%CE%BB%CE%BF%CE%B3%CE%BF%CF%82'),
      isA<HomeTabRoute>()
          .having((r) => r.index, 'index', 1)
          .having((r) => r.query, 'query', 'λογος'),
    );
    expect(
      parseFolioRoute('#/dictionaries'),
      isA<HomeTabRoute>().having((r) => r.index, 'index', 2),
    );
    expect(parseFolioRoute('/quotations'), isA<HomeTabRoute>().having((r) => r.index, 'index', 3));
    expect(parseFolioRoute('/settings'), isA<HomeTabRoute>().having((r) => r.index, 'index', 4));
    expect(parseFolioRoute('/marks'), isA<MarksRoute>());

    final read = parseFolioRoute('/read/sblgnt/JHN.1.1?q=%CE%BB%CE%BF%CE%B3%CE%BF%CF%82');
    expect(
      read,
      isA<ReadRoute>()
          .having((r) => r.id, 'id', 'sblgnt')
          .having((r) => r.ref, 'ref', 'JHN.1.1')
          .having((r) => r.query, 'query', isNotNull),
    );
    // Invalid query string in URL does not crash parsing.
    expect(
      parseFolioRoute('/read/sblgnt/JHN.1.1?q=%22unclosed'),
      isA<ReadRoute>().having((r) => r.query, 'query', isNull),
    );
    expect(
      parseFolioRoute('/unknown/path'),
      isA<HomeTabRoute>().having((r) => r.index, 'index', 0),
    );

    for (final damaged in ['/read/sblgnt/%E0%A4%A', '/search?q=%FF', '#/read/%FF/1']) {
      expect(parseFolioRoute(damaged), isA<HomeTabRoute>(), reason: damaged);
    }

    expect(tabRouteName(0), '/');
    expect(tabRouteName(1, query: 'λογος'), '/search?q=%CE%BB%CE%BF%CE%B3%CE%BF%CF%82');
    expect(readerRouteName('sblgnt', ref: 'Joh 1,1'), '/read/sblgnt/Joh%201%2C1');
    expect(
      readerRouteName('luther', compared: ['vulgata', 'sblgnt'], ref: 'GEN.1.1'),
      '/read/luther,vulgata,sblgnt/GEN.1.1',
    );
    expect(
      parseFolioRoute('/read/luther,vulgata,sblgnt/GEN.1.1'),
      isA<ReadRoute>()
          .having((r) => r.id, 'id', 'luther')
          .having((r) => r.compared, 'compared', ['vulgata', 'sblgnt'])
          .having((r) => r.ref, 'ref', 'GEN.1.1'),
    );
  });

  test('catalogue share URLs preserve the deployment path and encoded filter parameters', () {
    final state = CatalogueFilterState(
      query: 'أرسطو & Plato + 1',
      groupBy: 'work',
      collectionId: ':catalogue',
      arabicCoverage: const CatalogueArabicCoverage(
        metric: 'letters',
        min: 25,
        max: 75,
        excludeOcr: true,
      ),
      dateCoverage: HistoricalDateCoverage.known,
      dateThrough: HistoricalYear(1, HistoricalDateEra.bce),
    );
    final link = catalogueShareUrl(
      Uri.parse('https://example.org/reader/?unused=1#/read/plato'),
      state,
    );
    expect(link.path, '/reader/');
    expect(link.hasQuery, isFalse);
    final parsed = parseFolioRoute(link.fragment) as CatalogueRoute;
    expect(parsed.filter.toQueryParameters(), state.toQueryParameters());
    expect(parseFolioRoute('/catalogue?df=100001:ce'), isA<CatalogueRoute>());
    expect(parseFolioRoute('/catalogue?df=3:ce&dt=2:ce'), isA<CatalogueRoute>());
    expect(parseFolioRoute('/catalogue?q=%FF'), isA<HomeTabRoute>());
  });

  testWidgets('catalogue link opens the filtered catalogue and backs to HomePage', (tester) async {
    final state = CatalogueFilterState(
      query: 'Plato Republic',
      dateCoverage: HistoricalDateCoverage.known,
      dateFrom: HistoricalYear(400, HistoricalDateEra.bce),
      dateThrough: HistoricalYear(300, HistoricalDateEra.bce),
    );
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    await show(tester, shelf, desktop, route: state.toShareUri().toString());

    expect(find.byType(CollectionsPage), findsOneWidget);
    expect(find.text('Historical dates · Death year'), findsOneWidget);
    expect(find.byType(OfferTile), findsWidgets);
    final copied = find.byKey(const ValueKey('copy-catalogue-filter-link'));
    expect(copied, findsOneWidget);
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
    await tapVisible(tester, copied);
    final parsed = parseFolioRoute(Uri.parse(clipboard!).fragment) as CatalogueRoute;
    expect(parsed.filter.toQueryParameters(), state.toQueryParameters());

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deep link to /read/<id>/<ref> opens passage and backs to HomePage', (tester) async {
    final shelf = await shelfWith([greek()]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/gnt/JHN.2.1'));
    await tester.pumpAndSettle();
    expect(find.text('Title of gnt'), findsOneWidget);
    expect(find.textContaining('2:1'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('deep link to /search?q= opens Search tab and runs the query', (tester) async {
    final shelf = await shelfWith([greek()]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/search?q=λογος'));
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 1);
    expect(find.textContaining('λόγος', findRichText: true), findsWidgets);
  });

  testWidgets('shared Genesis link downloads the companion before opening both editions', (
    tester,
  ) async {
    final installed = <String>[];
    final shelf = Shelf(
      MemoryStorage(),
      secrets: MemorySecretStore(),
      openModels: (_) => FakeModels(),
      downloader: (ticket, onBytes, {cancel}) async {
        final edition = entryOf(ticket).info();
        installed.add(edition.id);
        final verses = importVerseLines(
          edition.id == 'luther' ? 'Am Anfang' : 'In principio',
          'GEN 1:1',
          edition,
        );
        return (bytes: verses.pack.build(), warnings: const <String, int>{});
      },
    );
    addTearDown(shelf.dispose);
    await shelf.load();
    await show(tester, shelf, desktop, route: '/read/vulgata,luther/GEN.1.1');
    expect(installed, isEmpty);
    await tapVisible(tester, find.text('Download and compare'));
    expect(installed, ['luther', 'vulgata']);
    expect(find.byTooltip('Choose edition for column 1'), findsOneWidget);
    expect(find.byTooltip('Choose edition for column 2'), findsOneWidget);
    expect(find.textContaining('In principio', findRichText: true), findsWidgets);
    expect(find.textContaining('Am Anfang', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edition menus replace one column and swap the base at the current verse', (
    tester,
  ) async {
    final shelf = await shelfWith([
      greek(),
      for (final id in ['one', 'two', 'three'])
        importVerseLines('first-$id\nsecond-$id', 'JHN 1:1\nJHN 1:2', info(id, 'la', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/one,two,gnt/JHN.1.2');
    Future<void> choose(String column, String id) async {
      await tester.tap(find.byKey(ValueKey('column-$column')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(
          of: find.text('Title of $id (la)'),
          matching: find.bySubtype<CheckedPopupMenuItem<Object?>>(),
        ),
      );
      await tester.pumpAndSettle();
    }

    await choose('two', 'three');
    expect(find.byKey(const ValueKey('column-two')), findsNothing);
    expect(find.byKey(const ValueKey('column-gnt')), findsOneWidget);
    expect(shelf.beside['one'], 'three');
    await choose('one', 'three');
    expect(shelf.beside['three'], 'one');
    expect(find.byKey(const ValueKey('column-gnt')), findsOneWidget);
    expect(find.textContaining('second-three', findRichText: true), findsWidgets);
    expect(tester.widget<ReaderBar>(find.byType(ReaderBar)).current.value, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multi-column Bible deep link /read/a,b,c/REF opens parallel columns', (
    tester,
  ) async {
    final shelf = await shelfWith([
      greek(),
      importVerseLines('In principio erat verbum', 'JHN 1:1', info('vul', 'la', 'bible')),
      importVerseLines('Im Anfang war das Wort', 'JHN 1:1', info('lut', 'de', 'bible')),
    ]);
    // The link wins over how the text was read the last time.
    shelf.views['lut'] = ReadingView.text;
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/lut,vul,gnt/JHN.1.1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Im Anfang', findRichText: true), findsWidgets);
    expect(find.textContaining('In principio', findRichText: true), findsWidgets);
    expect(find.textContaining('ἀρχῇ', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multi-column non-Bible deep link opens three parallel editions', (tester) async {
    final shelf = await shelfWith([
      importPlain('Δοκῶ μοι περὶ ὧν πυνθάνεσθε.', info('symp', 'grc', 'plain')),
      importPlain('In my belief I am well rehearsed.', info('loeb', 'en', 'plain')),
      importPlain('Concerning the things you ask.', info('jowett', 'en', 'plain')),
    ]);
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/symp,loeb,jowett/1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Δοκῶ μοι', findRichText: true), findsWidgets);
    expect(find.textContaining('well rehearsed', findRichText: true), findsWidgets);
    expect(find.textContaining('Concerning the things', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('cited-range links round-trip edition, compared editions, start, and end', () {
    final cases = <({String id, List<String> compared, String ref, String endRef, String url})>[
      (
        id: 'wlc',
        compared: ['luther', 'rashi'],
        ref: 'PSA.51.3',
        endRef: 'PSA.51.5',
        url: '/read/wlc,luther,rashi/PSA.51.3-PSA.51.5',
      ),
      (
        id: 'plato-grc',
        compared: ['plato-loeb'],
        ref: '327a',
        endRef: '327c',
        url: '/read/plato-grc,plato-loeb/327a-327c',
      ),
      (
        id: 'comm',
        compared: const [],
        ref: 'frag-1',
        endRef: 'frag-3',
        url: '/read/comm/frag-1?to=frag-3',
      ),
    ];

    for (final c in cases) {
      final formatted = readerRouteName(c.id, compared: c.compared, ref: c.ref, endRef: c.endRef);
      expect(formatted, c.url);
      final parsed = parseFolioRoute(formatted);
      expect(
        parsed,
        isA<ReadRoute>()
            .having((r) => r.id, 'id', c.id)
            .having((r) => r.compared, 'compared', c.compared)
            .having((r) => r.ref, 'ref', c.ref)
            .having((r) => r.endRef, 'endRef', c.endRef)
            .having((r) => r.rangeRef, 'rangeRef', '${c.ref}-${c.endRef}'),
      );
      final read = parsed as ReadRoute;
      expect(
        readerRouteName(read.id, compared: read.compared, ref: read.ref, endRef: read.endRef),
        formatted,
      );
    }

    // Identical start and end collapses to a single-passage link.
    expect(readerRouteName('wlc', ref: 'PSA.51.3', endRef: 'PSA.51.3'), '/read/wlc/PSA.51.3');
    expect(
      parseFolioRoute('/read/wlc/PSA.51.3–PSA.51.5'),
      isA<ReadRoute>()
          .having((r) => r.ref, 'ref', 'PSA.51.3')
          .having((r) => r.endRef, 'endRef', 'PSA.51.5'),
    );
  });

  testWidgets(
    'DID-03: Hebrew RTL cited range opens alongside mismatched-numbering translation and commentary and copies round-trip link',
    (tester) async {
      ImportResult buildPack(PackInfo meta, Map<String, String> verses) {
        final b = PackBuilder(meta);
        for (final MapEntry(:key, :value) in verses.entries) {
          b.passage(key);
          final words = value.split(' ');
          for (var i = 0; i < words.length; i++) {
            b.token(words[i], after: i + 1 < words.length ? ' ' : '');
          }
        }
        return ImportResult(b);
      }

      final wlc = buildPack(
        PackInfo(
          id: 'wlc',
          title: 'Hebrew Bible',
          language: 'hbo',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'WLC',
          source: 'none',
          references: 'bible',
        ),
        {
          'PSA.51.1': 'לַמְנַצֵּחַ מִזְמוֹר לְדָוִד',
          'PSA.51.2': 'בְּבוֹא אֵלָיו נָתָן הַנָּבִיא',
          'PSA.51.3': 'חָנֵּנִי אֱלֹהִים כְּחַסְדֶּךָ',
          'PSA.51.4': 'הֶרֶב כַּבְּסֵנִי מֵעֲוֺנִי',
          'PSA.51.5': 'כִּי פְשָׁעַי אֲנִי אֵדָע',
          'PSA.51.6': 'לְךָ לְבַדְּךָ חָטָאתִי',
          'PSA.51.7': 'הֵן בְּעָווֹן חוֹלָלְתִּי',
        },
      );
      final eng = buildPack(
        PackInfo(
          id: 'eng',
          title: 'English Bible',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'ENG',
          source: 'none',
          references: 'bible',
          numbering: 'eng',
        ),
        {
          'PSA.51.1': 'Have mercy on me O God',
          'PSA.51.2': 'Wash me thoroughly from my iniquity',
          'PSA.51.3': 'For I know my transgressions',
          'PSA.51.4': 'Against you only have I sinned',
          'PSA.51.5': 'Behold I was brought forth in iniquity',
        },
      );
      final comm = buildPack(
        PackInfo(
          id: 'comm',
          title: 'Psalms Commentary',
          language: 'en',
          licence: Licence.parse('CC-BY-4.0'),
          attribution: 'Commentary Credit',
          source: 'none',
          references: 'commentary',
          numbering: 'eng',
        ),
        {
          'PSA.51.1-PSA.51.2': 'Plea for mercy and cleansing',
          'PSA.51.3': 'Confession of sin',
          'PSA.51.5': 'Outside the Hebrew 51:3-5 range',
        },
      );

      final shelf = await shelfWith([wlc, eng, comm]);
      tester.view
        ..physicalSize = const Size(1400, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final link = readerRouteName(
        'wlc',
        compared: ['eng', 'comm'],
        ref: 'PSA.51.3',
        endRef: 'PSA.51.5',
      );
      await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: link));
      await tester.pumpAndSettle();

      // Cited range banner shows Hebrew range Ps 51:3–5.
      expect(find.text('Cited range: Psalms 51:3–5'), findsOneWidget);

      // Hebrew RTL text renders with TextDirection.rtl.
      final hebrewRich = tester
          .widgetList<RichText>(find.byType(RichText))
          .where((r) => r.text.toPlainText().contains('חָנֵּנִי'));
      expect(hebrewRich, isNotEmpty);
      expect(hebrewRich.first.textDirection, TextDirection.rtl);

      // Mismatched verse numbering aligns Hebrew 51:3–5 with English 51:1–3 in columns.
      expect(find.textContaining('Have mercy on me', findRichText: true), findsWidgets);
      expect(find.textContaining('Wash me thoroughly', findRichText: true), findsWidgets);
      expect(find.text('Psalms 51:1'), findsWidgets);

      // The range DetailView recounts Hebrew 51:3–5 to English 51:1–3 (NOT English 51:3–5).
      final detailPane = find.byType(DetailView);
      expect(detailPane, findsOneWidget);
      expect(find.descendant(of: detailPane, matching: find.text('Psalms 51:1–3')), findsOneWidget);
      expect(
        find.descendant(
          of: detailPane,
          matching: find.textContaining('Have mercy on me', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailPane,
          matching: find.textContaining('brought forth', findRichText: true),
        ),
        findsNothing,
      );

      // Commentary notes in the range panel recount to English 51:1–3 and exclude 51:5.
      expect(find.descendant(of: detailPane, matching: find.text('Study notes')), findsOneWidget);
      expect(
        find.descendant(
          of: detailPane,
          matching: find.textContaining('Plea for mercy and cleansing'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailPane, matching: find.textContaining('Confession of sin')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailPane,
          matching: find.textContaining('Outside the Hebrew 51:3-5 range'),
        ),
        findsNothing,
      );

      // Copying the link from the range bar round-trips edition, compared, start, and end.
      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
      expect(copied, link);
      final reparsed = parseFolioRoute(copied) as ReadRoute;
      expect(reparsed.id, 'wlc');
      expect(reparsed.compared, ['eng', 'comm']);
      expect(reparsed.ref, 'PSA.51.3');
      expect(reparsed.endRef, 'PSA.51.5');

      // Chapter browsing should include the rest of the chapter, preserving
      // the commentary's own numbering on its links.
      await selectStudyTask(tester, 'Notes');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Browse chapter notes'));
      await tester.pumpAndSettle();
      expect(find.text('Plea for mercy and cleansing'), findsOneWidget);
      expect(find.text('Outside the Hebrew 51:3-5 range'), findsOneWidget);
      expect(find.text('Psalms 51:1–2'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Ps 51:2');
      await tester.pumpAndSettle();
      expect(find.text('Plea for mercy and cleansing'), findsOneWidget);
      expect(find.text('Outside the Hebrew 51:3-5 range'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Ps 51:5');
      await tester.pumpAndSettle();
      expect(find.text('Outside the Hebrew 51:3-5 range'), findsOneWidget);
      await tester.tap(find.text('Use verse numbers from Hebrew Bible'));
      await tester.pumpAndSettle();
      expect(find.text('Confession of sin'), findsOneWidget);
      expect(find.text('Psalms 51:3'), findsOneWidget);
      expect(find.text('Outside the Hebrew 51:3-5 range'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DID-03: missing primary and compared editions report explicitly without silent substitution',
    (tester) async {
      final shelf = await shelfWith([
        greek(),
        importVerseLines('In principio erat verbum', 'JHN 1:1', info('vul', 'la', 'bible')),
      ]);
      // Even if a prior parallel text was saved on gnt, a link naming a missing
      // edition must NOT silently substitute the saved or installed edition.
      shelf.beside['gnt'] = 'vul';
      tester.view
        ..physicalSize = desktop
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // 1. Missing primary edition: explicit error, no silent fallback to gnt.
      await tester.pumpWidget(
        FolioApp(shelf: shelf, initialRoute: '/read/missing-primary/JHN.1.1-JHN.1.3'),
      );
      await tester.pumpAndSettle();
      expect(find.text('The text "missing-primary" is not installed'), findsOneWidget);
      expect(find.textContaining('ἀρχῇ', findRichText: true), findsNothing);

      // 2. Missing compared edition: base opens at range, missing edition is
      //    named explicitly, and saved/installed 'vul' is NOT silently substituted.
      await tester.pumpWidget(
        FolioApp(
          key: const ValueKey('missing-compared'),
          shelf: shelf,
          initialRoute: '/read/gnt,missing-parallel/JHN.1.1-JHN.1.3',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cited range: John 1:1–3'), findsOneWidget);
      expect(find.textContaining('The text "missing-parallel" is not installed'), findsWidgets);
      // A selected range still lists partial matches in study. No substitute
      // may appear in the reading columns or in the reader's active pair.
      expect(find.byKey(const ValueKey('column-vul')), findsNothing);
      final latin = find.textContaining('In principio', findRichText: true);
      expect(latin, findsOneWidget);
      expect(find.ancestor(of: latin, matching: find.byType(DetailView)), findsOneWidget);

      // 3. Missing ref in installed edition reports explicitly.
      await tester.pumpWidget(
        FolioApp(
          key: const ValueKey('missing-ref'),
          shelf: shelf,
          initialRoute: '/read/gnt/PSA.99.1-PSA.99.3',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('"PSA.99.1-PSA.99.3" is not in this text'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
