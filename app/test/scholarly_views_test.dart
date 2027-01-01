import 'package:crispfolio/data/secrets.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/authors_page.dart';
import 'package:crispfolio/pages/collation_page.dart';
import 'package:crispfolio/pages/eiw_witness_page.dart';
import 'package:crispfolio/pages/search_all_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/pages/terminology_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:crispfolio/parts/folio_scan.dart';
import 'package:crispfolio/theme.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _packText(String id, String title, String lang, String ref, String text) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: lang,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Editorial fixture ($id)',
      source: 'fixture',
      references: 'plain',
    ),
  );
  addPassage(b, ref, text);
  return ImportResult(b);
}

void main() {
  tearDown(() => appLanguage = 'en');

  testWidgets(
    'SCH-03: TerminologyPage and folio terms browse Active Intellect, distinguish reviewed vs automatic and open exact passage',
    (tester) async {
      final shelf = await shelfWith([
        _packText('farabi-ar', 'Al-Fārābī', 'ar', '1.4', 'وهو العقل الفعال الذي يخرج المعقولات'),
        _packText('guide-ja', 'Guide (Judaeo-Arabic)', 'jrb', '2.4', 'פי אלעקל אלפעאל ואלנבוה'),
        _packText(
          'aquinas-la',
          'De unitate intellectus',
          'la',
          '1.2',
          'Et hic est intellectus agens',
        ),
      ]);
      addTearDown(shelf.dispose);

      // CLI command `terms` returns structured concept and real attributed attestations.
      final cli = await runCommand(shelf, 'terms', {'query': 'אלעקל אלפעאל'});
      final concepts = (cli['concepts'] as List).cast<Map<String, Object?>>();
      expect(concepts.single['id'], 'active-intellect');
      final cliAtts = (concepts.single['attestations'] as List).cast<Map<String, Object?>>();
      expect(
        cliAtts.map((a) => a['editionId']),
        containsAll(['farabi-ar', 'guide-ja', 'aquinas-la']),
      );

      // Seed one reviewed attestation alongside automatic candidates.
      final concordance = TerminologyConcordance(
        attestations: const [
          TermAttestation(
            conceptId: 'active-intellect',
            language: 'la',
            matchedForm: 'intellectus agens',
            editionId: 'aquinas-la',
            editionTitle: 'De unitate intellectus',
            ref: '1.2',
            passageExcerpt: 'Et hic est intellectus agens',
            attribution: 'Leonine review',
            licence: 'CC-BY-4.0',
            confidence: 1.0,
            status: TermReviewStatus.reviewed,
          ),
        ],
      );

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Entry point from SearchAllPage opens TerminologyPage.
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: SearchAllPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terminology concordance'));
      await tester.pumpAndSettle();
      expect(find.byType(TerminologyPage), findsOneWidget);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('terminology-direct'),
            theme: folioTheme(Brightness.light),
            home: TerminologyPage(concordance: concordance),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Active Intellect'), findsWidgets);
      expect(find.byKey(const ValueKey('concept-copy-tsv')), findsOneWidget);
      expect(find.textContaining('العقل الفعّال'), findsOneWidget);
      expect(find.textContaining('השכל הפועל'), findsOneWidget);
      expect(find.textContaining('νοῦς ποιητικός'), findsOneWidget);
      expect(find.textContaining('intellectus agens'), findsWidgets);
      expect(find.textContaining('Reviewed equivalent'), findsWidgets);
      expect(find.textContaining('Automatic suggestion'), findsWidgets);

      // Judaeo-Arabic (`jrb`) excerpt renders RTL.
      final jrbFinder = find.textContaining('פי אלעקל אלפעאל');
      await tester.scrollUntilVisible(
        jrbFinder,
        200,
        scrollable: find
            .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
            .first,
      );
      final jrbExcerpt = tester.widget<Text>(jrbFinder.first);
      expect(jrbExcerpt.textDirection, TextDirection.rtl);

      // Filter by Reviewed equivalent hides automatic candidates; resetting restores them.
      await tapVisible(tester, find.widgetWithText(FilterChip, 'Reviewed equivalent'));
      await tester.pumpAndSettle();
      expect(find.text('De unitate intellectus · 1.2'), findsOneWidget);
      expect(find.text('Al-Fārābī · 1.4'), findsNothing);
      await tapVisible(tester, find.widgetWithText(FilterChip, 'All'));
      await tester.pumpAndSettle();

      // In-session Mark reviewed toggles a candidate and supports Undo.
      await tapVisible(tester, find.text('Mark reviewed').first);
      await tester.pumpAndSettle();
      expect(find.text('Reset to suggestion'), findsOneWidget);

      // Tapping an attestation navigates directly to that exact passage in ReaderPage.
      await tapVisible(tester, find.text('De unitate intellectus · 1.2'));
      await tester.pumpAndSettle();
      expect(find.textContaining('intellectus agens', findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('SCH-03: TerminologyPage renders cleanly in German and French on a narrow phone', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _packText('farabi-ar', 'Al-Fārābī', 'ar', '1.4', 'وهو العقل الفعال الذي يخرج المعقولات'),
    ]);
    addTearDown(shelf.dispose);
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (lang, title, chip) in const [
      ('de', 'Terminologiekonkordanz', 'Automatischer Vorschlag'),
      ('fr', 'Concordance terminologique', 'Suggestion automatique'),
    ]) {
      appLanguage = lang;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: TerminologyPage(key: ValueKey(lang))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.scrollUntilVisible(
        find.widgetWithText(FilterChip, chip),
        200,
        scrollable: find
            .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
            .first,
      );
      expect(find.widgetWithText(FilterChip, chip), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'SCH-09: PassageDetails filters variants (including same-span), overlapping spans, and non-destructive abbreviation expansion',
    (tester) async {
      final b = PackBuilder(
        PackInfo(
          id: 'ms-filter',
          title: 'Codex F',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      b.passage('1');
      b.token('verbum', after: ' ');
      b.token('erat', after: ' ');
      b.token('pncipio', after: ' ');
      b.token('Deum', after: '.');
      b.annotations.addAll([
        // Two readings sharing the exact same span [0, 2): transposition vs substitution.
        Annotation('reading', 0, 2, {'wit': '#A', 'text': 'erat verbum'}),
        Annotation('reading', 0, 2, {'wit': '#C', 'text': 'sermo fuit'}),
        Annotation('reading', 3, 4, {'wit': '#B', 'text': 'Dominum'}), // non-overlapping
        Annotation('alternative', 2, 3, {'kind': 'expan', 'text': 'principio'}), // expansion
        Annotation('unclear', 1, 2, {'reason': 'faded'}), // overlaps [0, 2)
      ]);

      final shelf = await shelfWith([ImportResult(b)]);
      addTearDown(shelf.dispose);

      tester.view
        ..physicalSize = const Size(1200, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/ms-filter/1'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Details of 1').first);
      await tester.pumpAndSettle();

      // All variants are visible initially, plus filter chips.
      expect(find.text('All variants'), findsOneWidget);
      expect(find.text('Transposition'), findsOneWidget);
      expect(find.text('Substitution'), findsOneWidget);
      expect(find.text('Uncertain'), findsOneWidget);
      expect(find.text('Overlapping only'), findsOneWidget);
      expect(find.text('Show expanded abbreviations'), findsOneWidget);
      expect(find.textContaining('erat verbum'), findsOneWidget);
      expect(find.textContaining('sermo fuit'), findsOneWidget);
      expect(find.textContaining('Dominum'), findsOneWidget);

      // Filter to Transposition only — distinguishes same-span transposition from substitution.
      await tapVisible(tester, find.text('Transposition'));
      await tester.pumpAndSettle();
      expect(find.textContaining('erat verbum'), findsOneWidget);
      expect(find.textContaining('sermo fuit'), findsNothing);
      expect(find.textContaining('Dominum'), findsNothing);

      // Reset to All variants, then filter Overlapping only — hides non-overlapping Dominum.
      await tapVisible(tester, find.text('All variants'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Overlapping only'));
      await tester.pumpAndSettle();
      expect(find.textContaining('erat verbum'), findsOneWidget);
      expect(find.textContaining('sermo fuit'), findsOneWidget);
      expect(find.textContaining('Dominum'), findsNothing);

      // Non-destructive abbreviation expansion preview preserves diplomatic base text.
      await tapVisible(tester, find.text('Show expanded abbreviations'));
      await tester.pumpAndSettle();
      expect(find.text('verbum erat principio Deum.'), findsOneWidget);
      final pack = await shelf.openTransient('ms-filter');
      expect(pack.passageText(0), 'verbum erat pncipio Deum.');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MED-32: CollationPage Witness apparatus renders folio anchors, non-destructive expansion and overlaps',
    (tester) async {
      final base = PackBuilder(
        PackInfo(
          id: 'ms-base',
          title: 'Codex Base',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      base.passage('1');
      base.token('quonia', after: ' ');
      base.token('verbum', after: ' ');
      base.token('erat', after: '.');
      base.annotations.addAll([
        Annotation('page', 0, 0, {
          'folio': '12r',
          'column': 'b',
          'canvas': 'https://example.org/iiif/ms/canvas/12r#xywh=100,200,400,60',
        }),
        Annotation('alternative', 0, 1, {'kind': 'expan', 'text': 'quoniam'}),
        Annotation('reading', 1, 3, {'wit': '#P', 'text': 'erat verbum'}),
        Annotation('unclear', 1, 2, {'reason': 'rubbed'}),
      ]);

      final witness = PackBuilder(
        PackInfo(
          id: 'ms-wit',
          title: 'Codex Witness',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      witness.passage('1');
      witness.token('quonia', after: ' ');
      witness.token('erat', after: ' ');
      witness.token('verbum', after: '.');

      final third = PackBuilder(
        PackInfo(
          id: 'ms-third',
          title: 'Codex Tertius',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      third.passage('1');
      third.token('quonia', after: ' ');
      third.token('sermo', after: ' ');
      third.token('erat', after: '.');

      final shelf = await shelfWith([
        ImportResult(base),
        ImportResult(witness),
        ImportResult(third),
      ]);
      addTearDown(shelf.dispose);
      final basePack = await shelf.open('ms-base');

      tester.view
        ..physicalSize = const Size(1200, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: CollationPage(pack: basePack, initialWitnessId: 'ms-wit'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Witness apparatus mode.
      await tapVisible(tester, find.text('Witness apparatus'));
      await tester.pumpAndSettle();

      // Diplomatic text, folio anchor, IIIF canvas badge, transposition and overlapping badges shown.
      expect(find.text('fol. 12r, col. b'), findsOneWidget);
      expect(find.text('IIIF'), findsOneWidget);
      expect(find.text('Transposition'), findsWidgets);
      expect(find.text('Overlapping'), findsWidgets);
      expect(find.textContaining('quonia verbum erat.', findRichText: true), findsOneWidget);

      // Add a 3rd witness via Additional witnesses chip.
      expect(find.text('Additional witnesses'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(FilterChip, 'Codex Tertius'));
      await tester.pumpAndSettle();
      expect(find.textContaining('quonia sermo erat.', findRichText: true), findsOneWidget);

      // Toggle Expand abbreviations non-destructively.
      await tapVisible(tester, find.text('Expand abbreviations'));
      await tester.pumpAndSettle();
      expect(find.text('Expanded'), findsOneWidget);
      expect(find.textContaining('quoniam verbum erat.', findRichText: true), findsOneWidget);
      // Underlying diplomatic pack remains untouched.
      expect(basePack.passageText(0), 'quonia verbum erat.');

      // Toggle Overlapping only.
      await tapVisible(tester, find.text('Overlapping only'));
      await tester.pumpAndSettle();
      expect(find.text('Overlapping'), findsWidgets);

      // Tapping the IIIF badge opens FolioScanView focused on the cited #xywh region.
      await tapVisible(tester, find.text('IIIF'));
      await tester.pumpAndSettle();
      final scanView = tester.widget<FolioScanView>(find.byType(FolioScanView));
      expect(scanView.highlightRegion, const Rect.fromLTWH(100, 200, 400, 60));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SCH-04: AuthorPage and WorkPage show canonical IDs, script/title variants, and cross-script search on narrow phones',
    (tester) async {
      PackInfo maimonidesInfo(String id, String title, String lang, {String? translator}) =>
          PackInfo(
            id: id,
            title: title,
            author: 'Maimonides',
            translator: translator,
            language: lang,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Fixture',
            source: 'fixture',
            references: 'plain',
          );

      const extraTitles = [
        'Mishneh Torah',
        'Book of Commandments',
        'Treatise on Logic',
        'Treatise on Resurrection',
        'Epistle to Yemen',
        'Letter on Astrology',
        'Eight Chapters',
        'Laws of Repentance',
        'Laws of Kings',
        'Medical Aphorisms',
        'Regimen of Health',
        'Treatise on Asthma',
      ];
      final infos = [
        maimonidesInfo('guide-jrb', 'Guide for the Perplexed', 'jrb'),
        maimonidesInfo(
          'guide-he',
          'Guide for the Perplexed',
          'he',
          translator: 'Samuel ibn Tibbon',
        ),
        for (var i = 0; i < extraTitles.length; i++)
          maimonidesInfo('maim-w$i', extraTitles[i], 'he'),
      ];
      final packs = [
        for (final info in infos)
          ImportResult(
            PackBuilder(info)
              ..passage('1')
              ..token('text'),
          ),
      ];
      final shelf = await shelfWith(packs);
      addTearDown(shelf.dispose);

      final corpus = corpusOf([
        for (final info in infos)
          CorpusText.single(
            CatalogueEntry(0.1, () => info, (_, _) async => throw UnimplementedError()),
          ),
      ]);
      final maimonides = corpus.authors.firstWhere((a) => a.author == 'Maimonides');
      final guide = maimonides.works.firstWhere((w) => w.title == 'Guide for the Perplexed');

      tester.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: AuthorPage(maimonides)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Canonical ID: author:maimonides'), findsOneWidget);
      expect(find.text('Date evidence'), findsOneWidget);
      expect(find.textContaining('1204 CE'), findsOneWidget);
      expect(find.text('Script variants'), findsOneWidget);
      expect(find.textContaining('מורה', findRichText: true), findsNothing);
      expect(find.textContaining('רמב״ם'), findsOneWidget);

      // Cross-script Arabic title search finds Guide for the Perplexed.
      await tester.enterText(find.byType(TextField), 'دلالة الحائرين');
      await tester.pumpAndSettle();
      expect(find.text('1 work'), findsOneWidget);
      expect(find.widgetWithText(WorkTile, 'Guide for the Perplexed'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // WorkPage in German on narrow phone shows canonical work ID & localized title variants.
      appLanguage = 'de';
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: WorkPage(guide)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kanonische ID: work:maimonides/guide-for-the-perplexed'), findsOneWidget);
      expect(find.text('Titelvarianten'), findsOneWidget);
      expect(find.textContaining('מורה נבוכים'), findsOneWidget);
      expect(find.textContaining('دلالة الحائرين'), findsOneWidget);
      expect(find.text('Übersetzung und Rezeption'), findsOneWidget);
      expect(find.textContaining('Samuel ibn Tibbon (1204)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SCH-05: PassageDetails surfaces reviewed vs candidate quotation badges in Related passages',
    (tester) async {
      final source = PackBuilder(
        PackInfo(
          id: 'lombard-sent',
          title: 'Sententiae',
          author: 'Peter Lombard',
          language: 'la',
          references: 'numbers',
          attribution: 'Peter Lombard, Sententiae',
          source: 'test',
          licence: Licence.parse('CC0-1.0'),
        ),
      );
      source.passage('1.1');
      for (final w in ['omnis', 'doctrina', 'vel', 'rerum', 'est', 'vel', 'signorum']) {
        source.token(w, after: w == 'signorum' ? '' : ' ');
      }
      source.passage('1.2');
      for (final w in ['res', 'autem', 'per', 'signa', 'discuntur', 'in', 'sapientia']) {
        source.token(w, after: w == 'sapientia' ? '' : ' ');
      }

      final commentary = PackBuilder(
        PackInfo(
          id: 'aquinas-comm',
          title: 'Scriptum super Sententiis',
          author: 'Thomas Aquinas',
          language: 'la',
          references: 'numbers',
          attribution: 'Thomas Aquinas',
          source: 'test',
          licence: Licence.parse('CC0-1.0'),
        ),
      );
      commentary.passage('1');
      final words = [
        'Respondeo',
        'quod',
        'omnis',
        'doctrina',
        'vel',
        'rerum',
        'est',
        'vel',
        'signorum',
        'et',
        'res',
        'autem',
        'per',
        'signa',
        'discuntur',
      ];
      for (var i = 0; i < words.length; i++) {
        commentary.token(words[i], after: i + 1 < words.length ? ' ' : '');
      }
      commentary.annotations.add(
        Annotation('quote', 2, 9, const {
          'source': 'lombard-sent',
          'ref': '1.1',
          'status': 'reviewed',
          'attribution': 'Peter Lombard, Sententiae',
          'licence': 'CC0-1.0',
        }),
      );

      final shelf = await shelfWith([ImportResult(source), ImportResult(commentary)]);
      addTearDown(shelf.dispose);
      final commPack = await shelf.open('aquinas-comm');

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: DetailView(detail: Detail.passage(commPack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open the Related passages section (or verify it directly if expanded).
      final relatedHeader = find.text('Related passages');
      if (relatedHeader.evaluate().isNotEmpty) {
        await tester.ensureVisible(relatedHeader.first);
        await tester.tap(relatedHeader.first);
        await tester.pumpAndSettle();
      }

      expect(find.text('Quotation candidates'), findsOneWidget);
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('Candidate'), findsOneWidget);
      expect(find.textContaining('omnis doctrina vel rerum est vel signorum'), findsOneWidget);
      expect(find.textContaining('res autem per signa discuntur'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('PARITY-03: PassageDetails links shared topics distinct from quotation/reception', (
    tester,
  ) async {
    final genesis = PackBuilder(
      PackInfo(
        id: 'kjv-demo',
        title: 'King James Version',
        language: 'en',
        references: 'bible',
        attribution: 'Public domain',
        source: 'test',
        licence: Licence.parse('CC0-1.0'),
      ),
    );
    addPassage(genesis, 'GEN.1.1', 'In the beginning God created the heaven and the earth.');

    final shelf = await shelfWith([ImportResult(genesis)]);
    addTearDown(shelf.dispose);
    final pack = await shelf.open('kjv-demo');

    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: DetailView(detail: Detail.passage(pack, 0), onSearch: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final relatedHeader = find.text('Related passages');
    if (relatedHeader.evaluate().isNotEmpty) {
      await tester.ensureVisible(relatedHeader.first);
      await tester.tap(relatedHeader.first);
      await tester.pumpAndSettle();
    }

    expect(find.text('Comparative reading topics'), findsOneWidget);
    expect(find.text('Creation'), findsOneWidget);
    expect(find.text('Shared topic'), findsOneWidget);
    expect(find.textContaining('New Testament · JHN.1.3'), findsOneWidget);
    expect(find.textContaining('Quran · 21.30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'PARITY-08: Offline-only switch in SettingsPage persists and blocks remote downloads',
    (tester) async {
      var downloadCalls = 0;
      final storage = MemoryStorage();
      final shelf = Shelf(
        storage,
        secrets: MemorySecretStore(),
        openModels: (_) => FakeModels(),
        downloader: (ticket, onProgress, {cancel}) async {
          downloadCalls++;
          throw StateError('Network download must not run in offline-only mode');
        },
      );
      await shelf.load();
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.byKey(const ValueKey('offline-only-switch'));
      await tester.scrollUntilVisible(toggle, 200, scrollable: find.byType(Scrollable).first);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(shelf.offlineOnly, isTrue);

      // Remote pack install is blocked with zero downloader invocations.
      final dummyEntry = CatalogueEntry(
        0.1,
        () => PackInfo(
          id: 'remote-demo',
          title: 'Remote Demo',
          language: 'en',
          references: 'plain',
          attribution: 'Test',
          source: 'test',
          licence: Licence.parse('CC0-1.0'),
        ),
        (_, _) async => throw UnimplementedError(),
      );
      await expectLater(shelf.install(dummyEntry), throwsA(isA<UserError>()));
      expect(downloadCalls, 0);

      // Remote semantic index fetch returns null without opening a network client.
      expect(await shelf.finishedDirections(Uri.https('example.org', '/index.meaning')), isNull);

      // Preference persists across a fresh Shelf reload on the same storage.
      final reloaded = Shelf(
        storage,
        secrets: MemorySecretStore(),
        openModels: (_) => FakeModels(),
      );
      await reloaded.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.offlineOnly, isTrue);

      // FolioScanView skips remote NetworkImage loads in offline-only mode.
      final scanPack = Pack.open(
        (PackBuilder(
                PackInfo(
                  id: 'scan-offline',
                  title: 'Scan Offline',
                  language: 'la',
                  references: 'plain',
                  attribution: 'Test',
                  source: 'test',
                  licence: Licence.parse('CC0-1.0'),
                ),
              )
              ..passage('1r.1')
              ..token('text'))
            .build(),
      );
      await tester.pumpWidget(
        ShelfScope(
          shelf: reloaded,
          child: MaterialApp(
            home: Scaffold(
              body: FolioScanView(
                pack: scanPack,
                pages: [
                  FolioPage(
                    folio: '1r',
                    image: 'https://example.org/iiif/1r/full/max/0/default.jpg',
                    width: 800,
                    height: 1200,
                    firstPassage: 0,
                    lastPassage: 0,
                    lines: const [],
                    margins: const [],
                  ),
                ],
                currentPassage: 0,
                onSelectPassage: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.textContaining('Scan unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('EIW-10: EiwWitnessPage supports AH/CE dates and timeline/regions overview', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EiwWitnessPage(reference: '1:1')));
    await tester.pumpAndSettle();

    expect(find.text('CE'), findsOneWidget);
    expect(find.text('AH'), findsOneWidget);
    await tester.tap(find.text('AH'));
    await tester.pumpAndSettle();
    expect(find.text('Dated by year AH (optional)'), findsOneWidget);

    final timelineSwitch = find.text('Show timeline and regions');
    await tester.scrollUntilVisible(timelineSwitch, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(timelineSwitch);
    await tester.pumpAndSettle();

    expect(find.text('Timeline (CE / AH)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Holding regions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Holding regions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'SCH-03 × CAT-07: TerminologyPage Work Concept Index profiles All editions and drills into one edition',
    (tester) async {
      final shelf = await shelfWith([
        _packText('eth-de', 'Ethik DE', 'de', '1', 'Tugend und Gerechtigkeit'),
        _packText('eth-grc', 'Ethica GRC', 'grc', '1', 'ἀρετή καὶ εὐδαιμονία'),
      ]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: TerminologyPage(initialWorkId: 'eth-de')),
        ),
      );
      await tester.pumpAndSettle();

      // Single edition index loads first.
      expect(find.text('1×'), findsWidgets);
      expect(find.text('Virtue / Excellence'), findsOneWidget);

      // Switch Edition dropdown to All (2) to profile across German + Greek subcorpus.
      await tester.tap(find.byKey(const ValueKey('index-work-eth-de')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All (2)').last);
      await tester.pumpAndSettle();

      expect(find.text('2w · 2×'), findsOneWidget);
      expect(find.byKey(const ValueKey('index-copy-matrix-csv')), findsOneWidget);
      expect(find.byKey(const ValueKey('index-copy-graphml')), findsOneWidget);
      expect(find.byKey(const ValueKey('index-similar-eth-de-eth-grc')), findsOneWidget);
      expect(find.textContaining('de: Tugend'), findsOneWidget);
      expect(find.textContaining('grc: ἀρετή'), findsOneWidget);

      // Tapping an edition chip drills straight into that single edition's concept index.
      await tester.tap(find.byKey(const ValueKey('index-corpus-ed-virtue-arete-eth-grc')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('index-work-eth-grc')), findsOneWidget);
      expect(find.text('Happiness / Beatitude'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
