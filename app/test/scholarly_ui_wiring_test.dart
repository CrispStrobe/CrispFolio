import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/authors_page.dart';
import 'package:crispfolio/pages/lookup_page.dart';
import 'package:crispfolio/pages/names_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/pages/search_all_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/pages/terminology_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/parts/status_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets(
    'SCH-08: Entries surfaces historical dictionary author, edition, licence, and primary citation count',
    (tester) async {
      final lex = PackBuilder(
        PackInfo(
          id: 'lewis-short',
          title: 'A Latin Dictionary (Lewis and Short)',
          language: 'la',
          licence: Licence.parse('CC-BY-SA-3.0'),
          attribution: 'Lewis & Short (1879), via Perseus Digital Library',
          source: 'https://github.com/PerseusDL/lexica',
          references: 'lexicon',
        ),
      );
      lex
        ..passage('ratio')
        ..token('ratio', after: ': ')
        ..token('reckoning, ', after: '')
        ..token('Cic. Tusc. 1.10');

      final shelf = await shelfWith([ImportResult(lex)]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Entries([
                  {
                    'dictionary': 'lewis-short',
                    'ref': 'ratio',
                    'headword': 'ratio',
                    'text': 'ratio: reckoning, Cic. Tusc. 1.10',
                    'places': [
                      {'work': 'Cic. Tusc.', 'ref': '1.10', 'start': 18, 'end': 33},
                    ],
                  },
                ]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final provenance = find.byKey(const ValueKey('historical-dict-provenance-lewis-short'));
      expect(provenance, findsOneWidget);
      final text = tester.widget<Text>(provenance).data!;
      expect(text, contains('Charlton T. Lewis & Charles Short'));
      expect(text, contains('Oxford: Clarendon Press, 1879'));
      expect(text, contains('1 primary citation'));
    },
  );

  testWidgets(
    'Entries renders homograph articleLabel, OCR needs_review badge, and distinct numbered senses',
    (tester) async {
      final lex = PackBuilder(
        PackInfo(
          id: 'forcellini-devit-ocr',
          title: 'Forcellini Lexicon Totius Latinitatis',
          language: 'la',
          licence: Licence.parse('LicenseRef-Public-Domain'),
          attribution: 'Forcellini De-Vit PDM 1.0 OCR',
          source: 'https://archive.org/details/forcellini2',
          references: 'lexicon',
        ),
      );
      lex
        ..passage('ratio')
        ..token('ratio', after: '\n')
        ..token('reckoning', after: '');

      final shelf = await shelfWith([ImportResult(lex)]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Entries([
                  {
                    'dictionary': 'forcellini-devit-ocr',
                    'ref': 'ratio',
                    'headword': 'ratio',
                    'articleLabel': '1. RATIO',
                    'reviewStatus': 'needs_review',
                    'text': '1. reckoning, account\n2. reason, judgment',
                    'senses': [
                      {'id': 'I', 'gloss': 'reckoning, account', 'domain': 'commerce'},
                      {'id': 'II', 'gloss': 'reason, judgment', 'domain': 'philosophy'},
                    ],
                  },
                ]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ratio · 1. RATIO'), findsOneWidget);
      expect(find.byKey(const ValueKey('ocr-review-badge-forcellini-devit-ocr')), findsOneWidget);
      expect(find.text('I. (commerce) reckoning, account'), findsOneWidget);
      expect(find.text('II. (philosophy) reason, judgment'), findsOneWidget);
    },
  );

  testWidgets(
    'LookupPage searches lemmata and individual senses with POS filter and opens full entry on tap',
    (tester) async {
      const tei = '''
<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
<entry xml:id="f1" n="1. RATIO">
  <form><orth xml:lang="la">ratio</orth></form>
  <gramGrp><pos>noun</pos></gramGrp>
  <sense n="I"><def>reckoning, calculation, account</def></sense>
  <sense n="II"><def>reason, judgment, understanding</def></sense>
  <note type="review">needs_review</note>
</entry>
<entry xml:id="f2" n="CREO">
  <form><orth xml:lang="la">creo</orth></form>
  <gramGrp><pos>verb</pos></gramGrp>
  <sense n="1"><def>to bring forth, create</def></sense>
  <sense n="2"><def>to elect, appoint</def></sense>
  <note type="review">needs_review</note>
</entry>
</body></text></TEI>
''';
      final imported = importTeiDictionary(
        tei,
        PackInfo(
          id: 'forcellini-devit-ocr',
          title: 'Forcellini Lexicon Totius Latinitatis',
          language: 'la',
          licence: Licence.parse('LicenseRef-Public-Domain'),
          attribution: 'Forcellini De-Vit PDM 1.0 OCR',
          source: 'https://archive.org/details/forcellini2',
          references: 'lexicon',
        ),
      );
      final shelf = await shelfWith([imported]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: LookupPage(dictionary: 'forcellini-devit-ocr')),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Lemmata mode and search with wildcard + POS filter.
      await tester.tap(find.text('Lemmata'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'rat*');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('ratio · 1. RATIO'), findsOneWidget);
      expect(find.textContaining('2 senses'), findsOneWidget);

      // Filter to Verb: ratio (noun) disappears.
      await tester.tap(find.byKey(const ValueKey('lookup-pos-verb')));
      await tester.pumpAndSettle();
      expect(find.text('No matching lemmata.'), findsOneWidget);

      // Switch to Senses mode (still filtered to Verb) and search 'elect'.
      await tester.tap(find.text('Senses'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'elect');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('creo · CREO'), findsOneWidget);
      expect(find.textContaining('Sense 2'), findsOneWidget);

      // Tapping the sense hit opens the full entry with distinct numbered senses.
      await tester.tap(find.text('creo · CREO'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ocr-review-badge-forcellini-devit-ocr')), findsOneWidget);
      expect(find.textContaining('to bring forth, create'), findsWidgets);
      expect(find.textContaining('to elect, appoint'), findsWidgets);
    },
  );

  testWidgets(
    'LookupPage deduplicates WordNet POS badges, resets form mode on hit tap, and highlights jumped synset',
    (tester) async {
      const wnTei = '''
<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
<entry xml:id="lwn2-000001" n="lwn2-000001">
  <form><orth xml:lang="la">creo</orth></form>
  <sense><def>[noun] a king
[verb] create or produce
[verb] elect</def></sense>
  <note>POS: noun, verb · Latin WordNet 2.0, CC BY-SA 4.0</note>
</entry>
</body></text></TEI>
''';
      final imported = importTeiDictionary(
        wnTei,
        PackInfo(
          id: 'latin-wordnet',
          title: 'Latin WordNet 2.0',
          language: 'la',
          licence: Licence.parse('CC-BY-SA-4.0'),
          attribution: 'Latin WordNet 2.0',
          source: 'https://github.com/ThomasK81/latinwordnet2',
          references: 'lexicon',
        ),
      );
      final shelf = await shelfWith([imported]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: LookupPage(dictionary: 'latin-wordnet')),
        ),
      );
      await tester.pumpAndSettle();

      // Enable "Find dictionary forms" in Entry mode first, then switch to Senses mode.
      await tester.tap(find.text('Find dictionary forms'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Senses'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('lookup-pos-verb')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'elect');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('creo · lwn2-000001'), findsOneWidget);
      expect(find.textContaining('verb · verb'), findsNothing);

      // Tapping the sense hit resets form mode, opens creo, and highlights synset 3.
      await tester.tap(find.text('creo · lwn2-000001'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('highlighted-sense-lwn2-000001.s1.3')), findsOneWidget);
      expect(find.textContaining('[verb] elect'), findsWidgets);
    },
  );

  testWidgets(
    'SCH-05: PassageDetails distinguishes Reviewed explicit quote annotations from unreviewed Candidate quotation matches',
    (tester) async {
      final src = PackBuilder(
        PackInfo(
          id: 'vulgate-ex',
          title: 'Vulgate Genesis',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Vulgate Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      src
        ..passage('1.1')
        ..token('In', after: ' ')
        ..token('principio', after: ' ')
        ..token('creavit', after: ' ')
        ..token('Deus', after: ' ')
        ..token('caelum', after: ' ')
        ..token('et', after: ' ')
        ..token('terram')
        ..passage('1.3')
        ..token('Fiat', after: ' ')
        ..token('lux', after: ' ')
        ..token('et', after: ' ')
        ..token('facta', after: ' ')
        ..token('est', after: ' ')
        ..token('lux');

      final comm = PackBuilder(
        PackInfo(
          id: 'schol-comm',
          title: 'Scholastic Commentary',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Commentary Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      comm
        ..passage('q1')
        ..token('Scriptura', after: ' ')
        ..token('dicit', after: ' ')
        ..token('In', after: ' ')
        ..token('principio', after: ' ')
        ..token('creavit', after: ' ')
        ..token('Deus', after: ' ')
        ..token('caelum', after: ' ')
        ..token('et', after: ' ')
        ..token('terram', after: ' ')
        ..token('item', after: ' ')
        ..token('Fiat', after: ' ')
        ..token('lux', after: ' ')
        ..token('et', after: ' ')
        ..token('facta', after: ' ')
        ..token('est', after: ' ')
        ..token('lux');
      // Only Genesis 1.1 is explicitly reviewed; Genesis 1.3 remains an unreviewed candidate.
      comm.annotations.add(
        Annotation('quote', 2, 9, const {
          'source': 'vulgate-ex',
          'ref': '1.1',
          'status': 'verified',
        }),
      );

      final shelf = await shelfWith([ImportResult(src), ImportResult(comm)]);
      addTearDown(shelf.dispose);
      final commPack = await shelf.open('schol-comm');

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

      // Open Related passages section if collapsed, or scroll directly to Quotation candidates.
      final related = find.text('Related passages');
      if (related.evaluate().isNotEmpty) {
        await tester.scrollUntilVisible(related, 200, scrollable: find.byType(Scrollable).first);
        if (find.text('Quotation candidates').evaluate().isEmpty) {
          await tester.tap(related);
          await tester.pumpAndSettle();
        }
      }

      expect(find.text('Quotation candidates'), findsOneWidget);
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('Candidate'), findsOneWidget);
    },
  );

  testWidgets(
    'SCH-03: PassageDetails and WordDetails surface philosophical concepts in German, Greek, and Sanskrit and jump to TerminologyPage',
    (tester) async {
      final deBuilder = PackBuilder(
        PackInfo(
          id: 'ethics-de',
          title: 'Ethik-Vorlesung',
          language: 'de',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      deBuilder
        ..passage('1')
        ..token('Tugend', after: ' ')
        ..token('und', after: ' ')
        ..token('Glückseligkeit', after: '.');

      final grcBuilder = PackBuilder(
        PackInfo(
          id: 'aristotle-grc',
          title: 'Metaphysica',
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      grcBuilder
        ..passage('1')
        ..token('ἀληθείας', after: ' ')
        ..token('καὶ', after: ' ')
        ..token('οὐσίας')
        ..layer('lemma', ['ἀλήθεια', 'καί', 'οὐσία']);

      final shelf = await shelfWith([ImportResult(deBuilder), ImportResult(grcBuilder)]);
      addTearDown(shelf.dispose);
      final dePack = await shelf.open('ethics-de');
      final grcPack = await shelf.open('aristotle-grc');

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // 1) PassageDetails detects Tugend (virtue-arete) and Glückseligkeit (happiness-eudaimonia).
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: DetailView(detail: Detail.passage(dePack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final related = find.text('Related passages');
      if (related.evaluate().isNotEmpty && find.text('Philosophical terms').evaluate().isEmpty) {
        await tester.ensureVisible(related.first);
        await tester.tap(related.first);
        await tester.pumpAndSettle();
      }
      expect(find.text('Philosophical terms'), findsOneWidget);
      expect(find.byKey(const ValueKey('passage-term-virtue-arete')), findsOneWidget);
      expect(find.byKey(const ValueKey('passage-term-happiness-eudaimonia')), findsOneWidget);

      // Tapping a detected concept opens TerminologyPage focused on that concept.
      await tester.ensureVisible(find.byKey(const ValueKey('passage-term-virtue-arete')));
      await tester.tap(find.byKey(const ValueKey('passage-term-virtue-arete')));
      await tester.pumpAndSettle();
      expect(find.text('Terminology concordance'), findsOneWidget);
      expect(find.textContaining('ἀρετή'), findsWidgets);
      expect(find.textContaining('الفضيلة'), findsOneWidget);

      // 2) WordDetails matches inflected Greek ἀληθείας via its lemma ἀλήθεια -> truth-aletheia.
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('word-detail-term'),
            home: Scaffold(
              body: DetailView(detail: Detail.word(grcPack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final termChip = find.byKey(const ValueKey('word-term-truth-aletheia'));
      await tester.scrollUntilVisible(termChip, 200, scrollable: find.byType(Scrollable).first);
      expect(termChip, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SCH-03: TerminologyPage filters concepts by domain and attestations by language chip',
    (tester) async {
      final fa =
          PackBuilder(
              PackInfo(
                id: 'akhlagh-fa',
                title: 'Akhlaq-i Nasiri',
                language: 'fa',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Tusi Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('فضیلت', after: ' ')
            ..token('و', after: ' ')
            ..token('سعادت');

      final de =
          PackBuilder(
              PackInfo(
                id: 'tugend-de',
                title: 'Tugendlehre',
                language: 'de',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Kant Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('Die', after: ' ')
            ..token('Tugend', after: ' ')
            ..token('ist', after: ' ')
            ..token('stark');

      final shelf = await shelfWith([ImportResult(fa), ImportResult(de)]);
      addTearDown(shelf.dispose);

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: TerminologyPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Filter to Ethics domain -> shows Virtue / Excellence, hides Metaphysics Active Intellect.
      await tapVisible(tester, find.byKey(const ValueKey('domain-filter-Ethics')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Virtue / Excellence'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Active Intellect'), findsNothing);

      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Virtue / Excellence'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Akhlaq-i Nasiri · 1'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Akhlaq-i Nasiri · 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tugendlehre · 1'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tugendlehre · 1'), findsOneWidget);

      // Tap German expression chip -> keeps German attestation, hides Persian.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('expr-de-')),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.byKey(const ValueKey('expr-de-')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tugendlehre · 1'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tugendlehre · 1'), findsOneWidget);
      expect(find.text('Akhlaq-i Nasiri · 1'), findsNothing);

      // Tap All -> restores both attestations.
      await tester.scrollUntilVisible(
        find.widgetWithText(FilterChip, 'All'),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.widgetWithText(FilterChip, 'All'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Akhlaq-i Nasiri · 1'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Akhlaq-i Nasiri · 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tugendlehre · 1'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tugendlehre · 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SCH-03: TerminologyPage persists custom concepts and review status across Shelf reload and surfaces custom terms in PassageDetails',
    (tester) async {
      final storage = MemoryStorage();
      final latin =
          PackBuilder(
              PackInfo(
                id: 'scotus-la',
                title: 'Ordinatio',
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('Haecceitas', after: ' ')
            ..token('est', after: ' ')
            ..token('natura');

      final shelf = await shelfWith([ImportResult(latin)], storage: storage);
      addTearDown(shelf.dispose);

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: TerminologyPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Add a custom multilingual philosophical concept ("Haecceity").
      await tester.tap(find.byKey(const ValueKey('add-custom-term')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('custom-term-label')), 'Haecceity');
      await tester.enterText(find.byKey(const ValueKey('custom-term-domain')), 'Metaphysics');
      await tester.enterText(
        find.byKey(const ValueKey('custom-term-sense')),
        'Scotist principle of individuation',
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom-term-expressions')),
        'la: haecceitas; de: Diesheit; en: haecceity',
      );
      await tester.tap(find.byKey(const ValueKey('custom-term-save')));
      await tester.pumpAndSettle();

      expect(find.text('Haecceity'), findsWidgets);
      expect(find.text('Ordinatio · 1'), findsOneWidget);

      // Mark the attestation reviewed and reload a fresh Shelf from the same storage.
      await tapVisible(tester, find.text('Mark reviewed').first);
      await tester.pumpAndSettle();
      expect(shelf.terminologyReviews.values, contains(TermReviewStatus.reviewed));

      final reloaded = Shelf(storage, openModels: (_) => FakeModels());
      await reloaded.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.customTerms.map((c) => c.id), contains('custom-haecceity'));
      expect(reloaded.terminologyReviews.values, contains(TermReviewStatus.reviewed));

      // Custom concept is automatically detected inside PassageDetails in the Reader GUI.
      final pack = await reloaded.open('scotus-la');
      await tester.pumpWidget(
        ShelfScope(
          shelf: reloaded,
          child: MaterialApp(
            key: const ValueKey('custom-passage-details'),
            home: Scaffold(
              body: DetailView(detail: Detail.passage(pack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final related = find.text('Related passages');
      if (related.evaluate().isNotEmpty && find.text('Philosophical terms').evaluate().isEmpty) {
        await tester.ensureVisible(related.first);
        await tester.tap(related.first);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('passage-term-custom-haecceity')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SCH-03: TerminologyPage Compare editions audits terminology consistency and Imports TSV glossaries',
    (tester) async {
      final grc =
          PackBuilder(
              PackInfo(
                id: 'phys-grc',
                title: 'Physica (Greek)',
                language: 'grc',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('κινήσεσι', after: ' ')
            ..token('καὶ', after: ' ')
            ..token('ἀληθείας')
            ..layer('lemma', ['κίνησις', 'καί', 'ἀλήθεια']);

      final de =
          PackBuilder(
              PackInfo(
                id: 'phys-de',
                title: 'Physik (Deutsch)',
                language: 'de',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('Von', after: ' ')
            ..token('der', after: ' ')
            ..token('Bewegung');

      final shelf = await shelfWith([ImportResult(grc), ImportResult(de)]);
      addTearDown(shelf.dispose);

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: TerminologyPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Compare editions mode -> finds matched Bewegung and unmatched Truth.
      await tester.tap(find.byKey(const ValueKey('toggle-compare-mode')));
      await tester.pumpAndSettle();
      expect(find.textContaining('κινήσεσι → Bewegung'), findsOneWidget);
      expect(find.textContaining('Truth: ἀληθείας'), findsOneWidget);
      expect(find.byKey(const ValueKey('compare-copy-tsv')), findsOneWidget);
      expect(find.byKey(const ValueKey('compare-copy-markdown')), findsOneWidget);

      // Filter to Unmatched only -> hides matched Bewegung row.
      await tapVisible(tester, find.byKey(const ValueKey('compare-filter-unmatched')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Truth: ἀληθείας'), findsOneWidget);
      expect(find.textContaining('κινήσεσι → Bewegung'), findsNothing);

      // Open Import/Export glossary dialog and import a TSV entry.
      await tester.tap(find.byKey(const ValueKey('glossary-exchange')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('glossary-copy-tsv')), findsOneWidget);
      expect(find.byKey(const ValueKey('glossary-copy-json')), findsOneWidget);
      expect(find.byKey(const ValueKey('glossary-copy-markdown')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('glossary-import-input')),
        'custom-dasein\tDasein\tOntology\tla: existentia; de: Dasein; en: being-there',
      );
      await tester.tap(find.byKey(const ValueKey('glossary-import-submit')));
      await tester.pumpAndSettle();
      expect(shelf.customTerms.map((c) => c.id), contains('custom-dasein'));

      // Switch to Study terms flashcard mode -> flip card, advance, and jump to View passages.
      await tester.tap(find.byKey(const ValueKey('toggle-study-mode')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('study-card-answer')), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('study-flip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('study-card-answer')), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('study-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('study-card-answer')), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('study-view-passages')));
      await tester.pumpAndSettle();
      expect(find.text('Cross-language expressions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BIB-10: PassageDetails surfaces MT ↔ LXX structural divergence notice on divergent biblical refs only',
    (tester) async {
      final mt = PackBuilder(
        PackInfo(
          id: 'mt-ui',
          title: 'Hebrew Bible Fixture',
          language: 'he',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'MT Fixture',
          source: 'fixture',
          references: 'bible',
          numbering: 'original',
        ),
      );
      mt
        ..passage('GEN.1.1')
        ..token('בְּרֵאשִׁית', after: ' ')
        ..token('בָּרָא')
        ..passage('JER.46.1')
        ..token('אֲשֶׁר', after: ' ')
        ..token('הָיָה');

      final shelf = await shelfWith([ImportResult(mt)]);
      addTearDown(shelf.dispose);
      final pack = await shelf.open('mt-ui');

      // Non-divergent GEN.1.1 shows no LXX structural divergence banner
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('bib10-gen'),
            home: Scaffold(
              body: DetailView(detail: Detail.passage(pack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('lxx-divergence-banner')), findsNothing);

      // Divergent JER.46.1 surfaces the MT ↔ LXX structural divergence banner
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('bib10-jer'),
            home: Scaffold(
              body: DetailView(detail: Detail.passage(pack, 1), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final compareTab = find.text('Compare');
      if (compareTab.evaluate().isNotEmpty &&
          find.byKey(const ValueKey('lxx-divergence-banner')).evaluate().isEmpty) {
        await tester.ensureVisible(compareTab.first);
        await tester.tap(compareTab.first);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('lxx-divergence-banner')), findsOneWidget);
      expect(find.textContaining('MT JER 46–51 ↔ LXX JER 25:14–31:44'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SCH-03: TerminologyPage Work Concept Index ranks concepts, filters domains, and PassageText renders opt-in dotted term underlines',
    (tester) async {
      final storage = MemoryStorage();
      final eth =
          PackBuilder(
              PackInfo(
                id: 'ethica-de',
                title: 'Ethik',
                language: 'de',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('Pflicht', after: ' ')
            ..token('und', after: ' ')
            ..token('Gewissen')
            ..passage('2')
            ..token('Pflicht', after: ' ')
            ..token('und', after: ' ')
            ..token('Bewusstsein');

      final shelf = await shelfWith([ImportResult(eth)], storage: storage);
      addTearDown(shelf.dispose);

      // Persist opt-in showTerms toggle through Shelf reload.
      expect(shelf.showTerms, isFalse);
      shelf.showTerms = true;
      await shelf.saveSettings();
      final reloaded = Shelf(storage, openModels: (_) => FakeModels());
      await reloaded.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.showTerms, isTrue);

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Launch TerminologyPage directly in Work Concept Index mode for ethica-de.
      await tester.pumpWidget(
        ShelfScope(
          shelf: reloaded,
          child: const MaterialApp(home: TerminologyPage(initialWorkId: 'ethica-de')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Concepts in this text'), findsOneWidget);
      expect(find.byKey(const ValueKey('index-copy-markdown')), findsOneWidget);
      expect(find.text('Moral Duty / Appropriate Action'), findsOneWidget);
      expect(find.text('2×'), findsOneWidget);
      expect(find.byKey(const ValueKey('index-ref-duty-kathekon-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('index-ref-duty-kathekon-2')), findsOneWidget);

      // Filter by Philosophy of Mind domain -> keeps Consciousness, hides Duty.
      await tapVisible(tester, find.byKey(const ValueKey('index-domain-Philosophy of Mind')));
      await tester.pumpAndSettle();
      expect(find.text('Consciousness / Self-Awareness'), findsOneWidget);
      expect(find.text('Moral Duty / Appropriate Action'), findsNothing);

      // Inspect term switches back to Browse mode focused on that concept.
      await tapVisible(tester, find.byKey(const ValueKey('index-inspect-consciousness-cit')));
      await tester.pumpAndSettle();
      expect(find.text('Cross-language expressions'), findsOneWidget);

      // PassageText renders dotted underlines for detected philosophical term spans.
      final pack = await reloaded.open('ethica-de');
      final hits = reloaded.terminology.conceptsInPassage(pack, 0);
      expect(hits, hasLength(2));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PassageText(
              pack: pack,
              from: pack.start(0),
              to: pack.end(0),
              passage: 0,
              style: const TextStyle(fontSize: 16),
              termHighlights: [for (final h in hits) (start: h.start, end: h.end)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rich = tester.widget<RichText>(find.byType(RichText));
      final root = rich.text as TextSpan;
      final dotted = (root.children ?? const <InlineSpan>[])
          .whereType<TextSpan>()
          .where(
            (s) =>
                s.style?.decoration == TextDecoration.underline &&
                s.style?.decorationStyle == TextDecorationStyle.dotted,
          )
          .map((s) => s.text)
          .toList();
      expect(dotted, containsAll(['Pflicht', 'Gewissen']));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-05: PassageDetails Cite passage dialog shows Chicago/MLA styles and explicit page evidence',
    (tester) async {
      final packBuilder = PackBuilder(
        PackInfo(
          id: 'cat05-ui-test',
          title: 'Quaestiones disputatae',
          author: 'Thomas Aquinas',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Open Latin',
          source: 'https://example.org/qd',
          references: 'plain',
          revision: 'rev-1',
        ),
      );
      packBuilder
        ..passage('q1.a1')
        ..token('Veritas', after: ' ')
        ..token('est', after: ' ')
        ..token('adaequatio');

      final shelf = await shelfWith([ImportResult(packBuilder)]);
      addTearDown(shelf.dispose);
      final pack = await shelf.open('cat05-ui-test');

      tester.view
        ..physicalSize = const Size(900, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('cat05-dialog'),
            home: Scaffold(
              body: DetailView(detail: Detail.passage(pack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final citeButton = find.byTooltip('Cite passage');
      if (citeButton.evaluate().isNotEmpty) {
        await tester.tap(citeButton.first);
      } else {
        await tester.tap(find.byTooltip('Passage actions').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cite passage'));
      }
      await tester.pumpAndSettle();

      final evidenceCard = find.byKey(const ValueKey('citation-page-evidence'));
      expect(evidenceCard, findsOneWidget);
      expect(
        find.descendant(of: evidenceCard, matching: find.textContaining('Synthetic segmentation')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: evidenceCard,
          matching: find.textContaining('No verified print-edition page mapping'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('copy-chicago-note')), findsOneWidget);
      expect(find.byKey(const ValueKey('copy-chicago-bib')), findsOneWidget);
      expect(find.byKey(const ValueKey('copy-mla-intext')), findsOneWidget);
      expect(find.byKey(const ValueKey('copy-mla-works')), findsOneWidget);
      expect(find.byKey(const ValueKey('copy-citation-json')), findsOneWidget);
      expect(find.textContaining('Aquinas, Thomas. Quaestiones disputatae.'), findsWidgets);
      expect(find.textContaining('(Aquinas sec. q1.a1)'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-07: SearchAllPage saves/filters scopes, flags missing packs, and persists local query history',
    (tester) async {
      final storage = MemoryStorage();
      final greek =
          PackBuilder(
              PackInfo(
                id: 'plato-grc-ui',
                title: 'Republic',
                author: 'Plato',
                language: 'grc',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'Perseus',
                references: 'plain',
                revision: 'r1',
              ),
            )
            ..passage('1')
            ..token('logos', after: ' ')
            ..token('aletheia');

      final latin =
          PackBuilder(
              PackInfo(
                id: 'aquinas-la-ui',
                title: 'Summa',
                author: 'Thomas Aquinas',
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'Open Latin',
                references: 'plain',
                revision: 'r2',
              ),
            )
            ..passage('1')
            ..token('logos', after: ' ')
            ..token('veritas');

      final shelf = await shelfWith([ImportResult(greek), ImportResult(latin)], storage: storage);
      addTearDown(shelf.dispose);

      // Seed a saved scope containing an uninstalled pack to verify missing-pack warning.
      await shelf.upsertSearchScope(
        SearchScope(
          id: 'greek-missing',
          name: 'Greek + Missing',
          editionIds: ['plato-grc-ui', 'plotinus-uninstalled'],
        ),
      );

      tester.view
        ..physicalSize = const Size(1000, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: SearchAllPage()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open Save scope dialog and create a Greek-only scope.
      await tester.tap(find.byKey(const ValueKey('save-scope-chip')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('scope-name-field')), 'Plato Only');
      await tester.tap(find.byKey(const ValueKey('scope-edition-plato-grc-ui')));
      await tester.pumpAndSettle();
      expect(find.text('Matches 1 installed texts'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('scope-dialog-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('scope-chip-plato-only')), findsOneWidget);

      // 2. Search for "logos" under Plato Only -> hits Republic only, NOT Summa.
      await tester.enterText(find.byType(TextField).first, 'logos');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Republic'), findsWidgets);
      expect(find.text('Summa'), findsNothing);

      // 3. Switch to Greek + Missing -> shows missing-pack warning banner.
      await tester.tap(find.byKey(const ValueKey('scope-chip-greek-missing')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('scope-warning-banner')), findsOneWidget);
      expect(find.textContaining('plotinus-uninstalled'), findsOneWidget);

      // 4. Star current query, clear search field to view history, clear recents (starred stays), pause logging.
      await tester.tap(find.byKey(const ValueKey('star-current-query')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Starred queries'), findsOneWidget);
      expect(find.text('Recent queries'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('clear-recent-history')));
      await tester.pumpAndSettle();
      expect(shelf.searchScopes.recentQueries, isEmpty);
      expect(shelf.searchScopes.savedQueries, hasLength(1));

      await tester.tap(find.byKey(const ValueKey('toggle-history-logging')));
      await tester.pumpAndSettle();
      expect(shelf.searchScopes.historyEnabled, isFalse);
      expect(find.text('History paused'), findsOneWidget);

      // 5. Verify full persistence across Shelf reload (search_scopes.json).
      final reloaded = Shelf(storage, openModels: (_) => FakeModels());
      await reloaded.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.searchScopes.historyEnabled, isFalse);
      expect(reloaded.searchScopes.scopes.map((s) => s.id), contains('plato-only'));
      expect(reloaded.searchScopes.savedQueries.map((q) => q.query), ['logos']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-06: WorkPage groups base works, derivatives, and translations and opens SearchAllPage with related scope',
    (tester) async {
      final guideInfo = PackInfo(
        id: 'guide-he-cat06',
        title: 'Guide for the Perplexed',
        author: 'Maimonides',
        language: 'he',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'fixture',
        references: 'plain',
      );
      final summaInfo = PackInfo(
        id: 'summa-la-cat06',
        title: 'Summa Theologiae',
        author: 'Thomas Aquinas',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'fixture',
        references: 'plain',
      );
      final unrelatedInfo = PackInfo(
        id: 'unrelated-grc-cat06',
        title: 'Unrelated Poem',
        author: 'Anonymous',
        language: 'grc',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'fixture',
        references: 'plain',
      );

      final shelf = await shelfWith([
        ImportResult(
          PackBuilder(guideInfo)
            ..passage('1')
            ..token('intellectus'),
        ),
        ImportResult(
          PackBuilder(summaInfo)
            ..passage('1')
            ..token('intellectus'),
        ),
        ImportResult(
          PackBuilder(unrelatedInfo)
            ..passage('1')
            ..token('intellectus'),
        ),
      ]);
      addTearDown(shelf.dispose);

      final corpus = corpusOf([
        CorpusText.single(
          CatalogueEntry(0.1, () => guideInfo, (_, _) async => throw UnimplementedError()),
        ),
      ]);
      final guide = corpus.authors.first.works.first;

      tester.view
        ..physicalSize = const Size(900, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: WorkPage(guide)),
        ),
      );
      await tester.pumpAndSettle();

      // Directional groups keep base works, derivatives, and translations cleanly distinct.
      expect(find.text('Base works'), findsOneWidget);
      expect(find.text('Derivatives'), findsOneWidget);
      expect(find.text('Translations'), findsOneWidget);
      expect(
        find.text('Search scope only — does not assert alignment, authorship, or dependence.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('reception-copy-tsv')), findsOneWidget);
      expect(find.byKey(const ValueKey('reception-copy-graphml')), findsOneWidget);

      // Tapping "Search related texts" saves a CAT-07 scope and opens SearchAllPage pre-scoped.
      await tester.tap(find.byKey(const ValueKey('search-related-scope')));
      await tester.pumpAndSettle();
      expect(find.byType(SearchAllPage), findsOneWidget);
      expect(shelf.searchScopes.scopes, hasLength(1));
      final savedScope = shelf.searchScopes.scopes.single;
      expect(savedScope.editionIds, containsAll(['guide-he-cat06', 'summa-la-cat06']));
      expect(savedScope.editionIds, isNot(contains('unrelated-grc-cat06')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-08: NamesPage structured Arabic personal-name panel explains matched and incompatible components across loose/strict modes',
    (tester) async {
      final arBuilder =
          PackBuilder(
              PackInfo(
                id: 'fasl-ar-cat08',
                title: 'Fasl al-Maqal',
                author: 'أبو الوليد محمد بن رشد القرطبي',
                language: 'ar',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'plain',
              ),
            )
            ..passage('1')
            ..token('رشد');
      final pack = Pack.open(arBuilder.build());
      final shelf = await shelfWith([ImportResult(arBuilder)]);
      addTearDown(shelf.dispose);

      tester.view
        ..physicalSize = const Size(900, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: NamesPage(pack: pack)),
        ),
      );
      await tester.pumpAndSettle();

      // Auto-visible on Arabic packs with non-verdict notice.
      expect(find.byKey(const ValueKey('arabic-name-query-panel')), findsOneWidget);
      expect(find.text('Component evidence only — not an identity verdict.'), findsOneWidget);

      // Query ambiguous Ibn Rushd + al-Hafid in Loose mode -> surfaces both matched and incompatible components.
      await tester.enterText(find.byKey(const ValueKey('ar-name-nasab')), 'ibn Rushd');
      await tester.enterText(find.byKey(const ValueKey('ar-name-laqab')), 'al-Ḥafīd');
      await tester.pumpAndSettle();
      expect(find.text('Matched evidence'), findsWidgets);
      expect(find.text('Incompatible components'), findsOneWidget);
      expect(find.textContaining('Averroes'), findsOneWidget);
      expect(find.textContaining('al-Jadd'), findsWidgets);

      // Switching to Strict mode excludes the contradictory Grandfather candidate.
      await tester.tap(find.byKey(const ValueKey('ar-name-mode-strict')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Averroes'), findsOneWidget);
      expect(find.textContaining('al-Jadd'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-09: SearchPage guided query builder builds clitic-aware ordered proximity query and shows TSV/XLSX export controls',
    (tester) async {
      final arBuilder =
          PackBuilder(
              PackInfo(
                id: 'nafs-ar-cat09',
                title: 'Kitab al-Nafs',
                author: 'Ibn Sina',
                language: 'ar',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'plain',
                revision: 'rev-1',
              ),
            )
            ..passage('1')
            ..token('والعلم', after: ' ')
            ..token('بالعقل', after: ' ')
            ..token('نور');
      final pack = Pack.open(arBuilder.build());
      final shelf = await shelfWith([ImportResult(arBuilder)]);
      addTearDown(shelf.dispose);

      tester.view
        ..physicalSize = const Size(900, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: SearchPage(pack: pack)),
        ),
      );
      await tester.pumpAndSettle();

      // Open Query builder dialog.
      await tester.tap(find.byKey(const ValueKey('open-query-builder')));
      await tester.pumpAndSettle();

      // Enter Arabic term 1 with Clitic-aware enabled, add term 2 with Clitic-aware, set Ordered proximity.
      await tester.enterText(find.byKey(const ValueKey('builder-term-0')), 'علم');
      await tester.tap(find.byKey(const ValueKey('builder-clitic-0')));
      await tester.tap(find.byKey(const ValueKey('builder-add-term')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('builder-term-1')), 'عقل');
      await tester.tap(find.byKey(const ValueKey('builder-clitic-1')));
      await tester.tap(find.byKey(const ValueKey('builder-prox-ordered')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('builder-gap-2')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('query-builder-preview')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('query-builder-apply')));
      await tester.pumpAndSettle();

      // Compiled query executes against unsegmented Arabic pack and exposes TSV + XLSX export controls.
      expect(find.textContaining('Found in 1 passage'), findsOneWidget);
      expect(find.byKey(const ValueKey('export-search-tsv')), findsOneWidget);
      expect(find.byKey(const ValueKey('export-search-xlsx')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-10: PassageDetails Research variants dialog seeds terms, edits synonyms, and labels unreviewed retrieval candidates',
    (tester) async {
      final sourceBuilder = PackBuilder(
        PackInfo(
          id: 'cat10-ui-source',
          title: 'De anima (source)',
          author: 'Source Author',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test corpus',
          source: 'https://example.org/src',
          references: 'plain',
          revision: 'rev-1',
        ),
      );
      sourceBuilder
        ..passage('1.1')
        ..token('soul', after: ' ')
        ..token('governs', after: ' ')
        ..token('body', after: ' ')
        ..token('through', after: ' ')
        ..token('reason');

      final witnessBuilder = PackBuilder(
        PackInfo(
          id: 'cat10-ui-witness',
          title: 'Treatise on the Mind (witness)',
          author: 'Later Witness',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test corpus',
          source: 'https://example.org/wit',
          references: 'plain',
          revision: 'rev-1',
        ),
      );
      witnessBuilder
        ..passage('2.4')
        ..token('The', after: ' ')
        ..token('spirit', after: ' ')
        ..token('directs', after: ' ')
        ..token('the', after: ' ')
        ..token('body', after: ' ')
        ..token('by', after: ' ')
        ..token('intellect');

      final shelf = await shelfWith([ImportResult(sourceBuilder), ImportResult(witnessBuilder)]);
      addTearDown(shelf.dispose);
      final sourcePack = await shelf.open('cat10-ui-source');

      tester.view
        ..physicalSize = const Size(960, 960)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('cat10-dialog'),
            home: Scaffold(
              body: DetailView(detail: Detail.passage(sourcePack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final researchButton = find.byTooltip('Research variants');
      if (researchButton.evaluate().isNotEmpty) {
        await tester.tap(researchButton.first);
      } else {
        await tester.tap(find.byTooltip('Passage actions').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Research variants'));
      }
      await tester.pumpAndSettle();

      // Seeded term 0 should start with "soul"; add synonym "spirit".
      expect(find.byKey(const ValueKey('variant-term-input-0')), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('variant-term-input-0')), 'soul, spirit');
      await tester.enterText(
        find.byKey(const ValueKey('variant-term-input-1')),
        'governs, directs',
      );
      await tester.pumpAndSettle();

      // Run variant passage search across installed editions.
      await tester.tap(find.byKey(const ValueKey('variant-run-search')));
      await tester.pumpAndSettle();

      // Verify explicit unreviewed-candidate notice and witness hit.
      expect(find.byKey(const ValueKey('variant-candidate-notice')), findsOneWidget);
      expect(find.textContaining('not proven textual variants or dependence'), findsOneWidget);
      expect(find.textContaining('Treatise on the Mind (witness)'), findsWidgets);
      expect(find.textContaining('2.4'), findsWidgets);
      expect(find.byKey(const ValueKey('variant-open-0')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-04: AuthorPage and WorkPage display measured author and edition dossiers with source IDs and deep links',
    (tester) async {
      final origInfo = PackInfo(
        id: 'aristotle-metaph-grc-ui',
        author: 'Aristotle',
        title: 'Metaphysics',
        language: 'grc',
        edition: 'Oxford: Clarendon, 1924 CE, ed. W. D. Ross',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'Perseus',
        source: 'urn:cts:greekLit:tlg0086.tlg025.perseus-grc2',
        revision: 'v2026',
        notes: const ['Reviewed Greek witness'],
      );
      final origBuilder = PackBuilder(origInfo)
        ..passage('1.1')
        ..token('πάντες', after: ' ')
        ..token('ἄνθρωποι', after: '.');
      origBuilder.annotations.add(Annotation('page', 0, 2, {'n': '980a'}));

      final trInfo = PackInfo(
        id: 'aristotle-metaph-en-ui',
        author: 'Aristotle',
        title: 'Metaphysics',
        language: 'en',
        translator: 'W. D. Ross',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Ross 1924',
        source: 'https://archive.org/details/aristotlesmetaph00aris',
      );

      final shelf = await shelfWith([ImportResult(origBuilder)]);
      addTearDown(shelf.dispose);

      final corpus = corpusOf([
        CorpusText.single(
          CatalogueEntry(0.1, () => origInfo, (_, _) async => throw UnimplementedError()),
        ),
        CorpusText.single(
          CatalogueEntry(0.1, () => trInfo, (_, _) async => throw UnimplementedError()),
        ),
      ]);
      final authorGroup = corpus.authors.single;
      final work = authorGroup.works.single;

      tester.view
        ..physicalSize = const Size(1000, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: AuthorPage(authorGroup)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('author-dossier-card')), findsOneWidget);
      await tester.tap(find.text('Author dossier'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Distinct works: 1'), findsOneWidget);
      expect(find.textContaining('Originals: 1'), findsOneWidget);
      expect(find.textContaining('Translations: 1'), findsOneWidget);
      expect(find.textContaining('Measured tokens: 2'), findsOneWidget);
      expect(find.textContaining('Partial'), findsOneWidget);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: WorkPage(work)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('edition-dossier-card')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('edition-dossier-card')), findsOneWidget);
      await tester.ensureVisible(find.text('Edition dossier'));
      await tester.tap(find.text('Edition dossier'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('copy-deep-link-aristotle-metaph-grc-ui')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('cts:urn:cts:greekLit:tlg0086.tlg025.perseus-grc2'),
        findsOneWidget,
      );
      expect(find.textContaining('Source release: v2026'), findsOneWidget);
      expect(find.textContaining('Printed pages: 1'), findsOneWidget);
      expect(find.textContaining('Not installed'), findsWidgets);
      expect(find.byKey(const ValueKey('copy-deep-link-aristotle-metaph-grc-ui')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-12: ParallelPanesPage temporary independent scroll toggle preserves sync lock and responds to Alt+L / Alt+P',
    (tester) async {
      final leftBuilder = PackBuilder(
        PackInfo(
          id: 'cat12-par-left',
          title: 'Source Edition',
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'https://example.org/l',
          references: 'plain',
        ),
      );
      leftBuilder
        ..passage('1.1')
        ..token('λόγος')
        ..passage('1.2')
        ..token('νοῦς');

      final rightBuilder = PackBuilder(
        PackInfo(
          id: 'cat12-par-right',
          title: 'Target Edition',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'https://example.org/r',
          references: 'plain',
        ),
      );
      rightBuilder
        ..passage('1.1')
        ..token('word')
        ..passage('1.2')
        ..token('intellect');

      final shelf = await shelfWith([ImportResult(leftBuilder), ImportResult(rightBuilder)]);
      addTearDown(shelf.dispose);
      final left = await shelf.open('cat12-par-left');
      final right = await shelf.open('cat12-par-right');

      tester.view
        ..physicalSize = const Size(1000, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: ParallelPanesPage(
              source: left,
              target: right,
              sourcePassage: 0,
              targetPassage: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially unlocked: temporary independent scroll chip is hidden.
      expect(find.byKey(const ValueKey('parallel-temp-independent')), findsNothing);

      // Alt+L enables linked scrolling and reveals the temporary independent scroll chip.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('parallel-temp-independent')), findsOneWidget);

      // Alt+P pauses linked scrolling temporarily without turning off the lock switch.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(find.textContaining('Linked scrolling paused temporarily'), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byKey(const ValueKey('parallel-sync-switch'))).value,
        isTrue,
      );

      // Tapping the chip resumes linked scrolling cleanly.
      await tester.tap(find.byKey(const ValueKey('parallel-temp-independent')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Linked scrolling paused temporarily'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CAT-12: SearchAllPage retains side-by-side reader across query switches, separates resultTextSize, isolates RTL footnote markers, and exposes StatusBar availability',
    (tester) async {
      final storage = MemoryStorage();
      final arabicBuilder = PackBuilder(
        PackInfo(
          id: 'cat12-ar-pack',
          title: 'Kitab al-Nafs',
          author: 'Ibn Sina',
          language: 'ar',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Open Arabic',
          source: 'https://example.org/ar',
          references: 'plain',
        ),
      );
      arabicBuilder
        ..passage('1.1')
        ..token('العقل', after: ' ')
        ..token('المستفاد', after: '.')
        ..passage('1.2')
        ..token('البرهان', after: ' ')
        ..token('اليقيني', after: '.');
      arabicBuilder.annotations.add(
        Annotation('note', 0, 1, {'n': '1', 'text': 'Editorial footnote on al-aql'}),
      );

      final shelf = await shelfWith([ImportResult(arabicBuilder)], storage: storage);
      addTearDown(shelf.dispose);
      shelf
        ..textSize = 24
        ..resultTextSize = 14
        ..panelWidth = 460;
      await shelf.saveSettings();

      // Reload verifies persistence of resultTextSize and panelWidth.
      final reloaded = Shelf(storage);
      await reloaded.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.resultTextSize, 14);
      expect(reloaded.panelWidth, 460);

      // Verify BiDi isolation helper and PassageText rendering of Arabic RTL footnote marker.
      expect(isolateBidiMarker('[1]', rtl: true), '\u2066[1]\u2069');
      expect(isolateBidiMarker('[1]', rtl: false), '[1]');

      final arabicPack = await shelf.open('cat12-ar-pack');

      tester.view
        ..physicalSize = const Size(1200, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  PassageText(
                    pack: arabicPack,
                    from: arabicPack.start(0),
                    to: arabicPack.end(0),
                    passage: 0,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const Expanded(child: SearchAllPage(initialQuery: 'العقل')),
                ],
              ),
              bottomNavigationBar: const StatusBar(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Arabic RTL footnote marker is BiDi-isolated inside the rendered PassageText.
      final rich = tester.widget<RichText>(
        find.descendant(of: find.byType(PassageText).first, matching: find.byType(RichText)),
      );
      expect(rich.text.toPlainText(), contains('\u2066[1]\u2069'));

      // 2. StatusBar exposes live Online / Offline-only toggle.
      expect(find.byKey(const ValueKey('status-bar-availability')), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('status-bar-availability')));
      await tester.pumpAndSettle();
      expect(shelf.offlineOnly, isTrue);
      expect(find.text('Offline-only'), findsOneWidget);

      // 3. Tapping a search hit opens the docked side-by-side reader on wide screens.
      expect(find.byKey(const ValueKey('search-keep-reader-beside')), findsOneWidget);
      await tester.tap(find.text('1.1').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('search-docked-reader')), findsOneWidget);

      // 4. Switching to a completely different query retains the docked side-by-side reader!
      await tester.enterText(find.byType(TextField).first, 'البرهان');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('search-docked-reader')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('search-docked-reader')),
          matching: find.textContaining('Side-by-side reader · 1.1'),
        ),
        findsOneWidget,
      );

      // 5. SettingsPage exposes separate Result text size slider.
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('settings-result-text-size')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-38 SearchPage surfaces adaptive CQP examples and runs agreement and dep() queries',
    (tester) async {
      final b = PackBuilder(
        PackInfo(
          id: 'dh38-ui-lat',
          title: 'DH-38 UI Latin',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
      );
      b.passage('1.1');
      b.token(
        'Bonus',
        layers: {
          'lemma': 'bonus',
          'pos': 'ADJ',
          'morph': 'Case=Nom|Number=Sing',
          'relation': 'amod',
        },
      );
      b.token(
        'vir',
        layers: {
          'lemma': 'vir',
          'pos': 'NOUN',
          'morph': 'Case=Nom|Number=Sing',
          'relation': 'nsubj',
        },
      );
      b.token(
        'legit',
        layers: {
          'lemma': 'lego',
          'pos': 'VERB',
          'morph': 'Tense=Pres|Number=Sing',
          'relation': 'root',
        },
      );
      b.token(
        'librum',
        after: '.',
        layers: {
          'lemma': 'liber',
          'pos': 'NOUN',
          'morph': 'Case=Acc|Number=Sing',
          'relation': 'obj',
        },
      );
      b.layer('head', ['1', '2', '', '2']);
      final shelf = await shelfWith([ImportResult(b)]);
      addTearDown(shelf.dispose);
      final pack = await shelf.open('dh38-ui-lat');

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: SearchPage(pack: pack)),
        ),
      );
      await tester.pumpAndSettle();

      // Adaptive CQP examples appear for POS + morph + UD head packs.
      final depFinder = find.text('v:[pos="VERB"] []* n:[pos="NOUN"] :: dep(v, n, "obj")');
      await tester.scrollUntilVisible(
        depFinder,
        200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)),
      );
      expect(find.text('([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]'), findsOneWidget);
      expect(
        find.text('a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within s'),
        findsOneWidget,
      );
      expect(depFinder, findsOneWidget);

      // Tapping the dep() example runs it and displays the matching passage.
      await tester.tap(depFinder);
      await tester.pumpAndSettle();
      expect(find.text('1.1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
