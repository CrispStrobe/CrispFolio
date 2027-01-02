import 'dart:convert';

import 'package:crispfolio/data/dh_worker.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/collation_page.dart';
import 'package:crispfolio/pages/console_page.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:crispfolio/pages/family_page.dart';
import 'package:crispfolio/pages/hypotheses_page.dart';
import 'package:crispfolio/pages/reuse_page.dart';
import 'package:crispfolio/pages/statistics_page.dart';
import 'package:crispfolio/pages/word_sketch_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show CancelledException;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _richLatinPack(
  String id,
  String title,
  List<(String ref, List<String> words)> passages, {
  bool withSyntax = false,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: 'plain',
    ),
  );
  var globalIdx = 0;
  for (final (ref, words) in passages) {
    b.passage(ref);
    final pStart = globalIdx;
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      b.token(
        w,
        after: i + 1 == words.length ? '.' : ' ',
        layers: withSyntax
            ? {
                'lemma': w.toLowerCase(),
                'pos': i == 0 ? 'VERB' : 'NOUN',
                'head': i == 0 ? '' : '$pStart',
                'relation': i == 0 ? 'root' : (i == 1 ? 'nsubj' : 'obj'),
              }
            : const {},
      );
      globalIdx++;
    }
  }
  return ImportResult(b);
}

Future<void> _pumpPage(WidgetTester tester, Shelf shelf, Widget page) async {
  tester.view
    ..physicalSize = const Size(1280, 960)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ShelfScope(
      shelf: shelf,
      child: MaterialApp(home: page),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('DH-13: ReusePage detects verbatim reuse matches and Passim clusters', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('src-a', 'Source A', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ]),
      _richLatinPack('src-b', 'Source B', const [
        ('2.1', ['nam', 'in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ]),
      _richLatinPack('src-c', 'Source C', const [
        ('3.1', ['dixit', 'in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ]),
    ]);
    final pack = await shelf.open('src-a');
    await _pumpPage(tester, shelf, ReusePage(pack: pack));

    expect(find.text('Text reuse'), findsOneWidget);
    expect(find.textContaining('matches ·'), findsOneWidget);
    expect(find.textContaining('creavit deus caelum'), findsWidgets);

    // Switch to Clusters view.
    await tester.tap(find.textContaining('Clusters ('));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cluster #1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-14: WordSketchPage displays dependency relations and 5-metric collocations', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('lat-syn', 'Syntax Corpus', const [
        ('1.1', ['creavit', 'deus', 'caelum']),
        ('1.2', ['creavit', 'deus', 'terram']),
        ('1.3', ['creavit', 'dominus', 'lucem']),
      ], withSyntax: true),
    ]);
    final pack = await shelf.open('lat-syn');
    await _pumpPage(tester, shelf, WordSketchPage(pack: pack, initialWord: 'creavit'));

    expect(find.textContaining('dependency syntax'), findsOneWidget);
    expect(find.text('nsubj'), findsOneWidget);
    expect(find.text('obj'), findsOneWidget);
    expect(find.text('deus'), findsWidgets);

    // Verify the opportunity model and switch to MI and signed G².
    expect(find.text('Context LogDice'), findsOneWidget);
    expect(find.textContaining('Unique context tokens'), findsOneWidget);
    await tester.tap(find.text('MI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signed G²'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-14: StatisticsPage shows richness, TEI aggregation, 2D CA plot, and hit dispersion',
    (tester) async {
      final tei = importTei(
        '<TEI><text><body>'
        '<div type="textpart" n="1"><p n="1"><cit><quote>in principio verbum</quote> <bibl corresp="Jn.1.1">Jn 1:1</bibl></cit> lux mundi.</p></div>'
        '<div type="textpart" n="2"><p n="1"><cit><quote>verbum caro factum</quote> <bibl corresp="Jn.1.14">Jn 1:14</bibl></cit> gloria patris.</p></div>'
        '<div type="textpart" n="3"><p n="1">pax vobis verbum veritatis.</p></div>'
        '</body></text></TEI>',
        info('tei-stat', 'la', 'TEI Study'),
      );
      final shelf = await shelfWith([tei]);
      final pack = await shelf.open('tei-stat');

      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));
      expect(find.textContaining('MATTR('), findsOneWidget);
      expect(find.byTooltip('Word Sketch'), findsOneWidget);
      expect(find.byTooltip('Text reuse'), findsOneWidget);

      // Toggle 2D Correspondence Analysis scatter plot.
      await tester.tap(find.text('Correspondence Analysis'));
      await tester.pumpAndSettle();
      expect(find.text('Correspondence Analysis (2D)'), findsOneWidget);
      expect(find.textContaining('Dim 1:'), findsOneWidget);
      final fullInput = correspondenceInput([pack], maxRows: 24);
      final fullCa = correspondenceAnalysis(fullInput.table, maxColumns: 60);
      final fullD1 = fullCa.explainedInertia.isEmpty ? 0.0 : fullCa.explainedInertia.first;
      expect(find.textContaining('Dim 1: ${fullD1.toStringAsFixed(1)}%'), findsOneWidget);
      expect(find.textContaining('First 24 nonempty parts'), findsOneWidget);

      // Changing the active TEI scope must recompute the plotted table.
      final selector = tester.widget<DropdownMenu<String?>>(find.byKey(const ValueKey('tei null')));
      selector.onSelected!('quote');
      await tester.pumpAndSettle();
      final scopedInput = correspondenceInput(
        [pack],
        tokenScope: {pack: SubcorpusSlice(pack, structureSelector: 'quote').tokens().toSet()},
        maxRows: 24,
      );
      final scopedCa = correspondenceAnalysis(scopedInput.table, maxColumns: 60);
      final scopedD1 = scopedCa.explainedInertia.isEmpty ? 0.0 : scopedCa.explainedInertia.first;
      expect(find.textContaining('Dim 1: ${scopedD1.toStringAsFixed(1)}%'), findsOneWidget);
      expect(
        find.textContaining(
          '${scopedCa.retainedTokens}/${scopedCa.inputTokens} input tokens retained',
        ),
        findsOneWidget,
      );

      // Supply only a subset of the search results, not every query hit.
      final allHits = Query.parse('verbum').run(pack);
      expect(allHits.length, 3);
      final hits = [allHits.first, allHits.last];
      await _pumpPage(
        tester,
        shelf,
        StatisticsPage(key: const ValueKey('hits'), pack: pack, query: 'verbum', hits: hits),
      );
      expect(find.textContaining('Juilland D'), findsOneWidget);
      expect(find.textContaining('Gries DP'), findsOneWidget);
      expect(find.textContaining('Scope: 2 of 2 supplied matches'), findsOneWidget);
      final hitSelector = tester.widget<DropdownMenu<String?>>(
        find.byKey(const ValueKey('hit-tei null')),
      );
      hitSelector.onSelected!('quote');
      await tester.pumpAndSettle();
      expect(find.textContaining('Scope: 1 of 2 supplied matches'), findsOneWidget);
      final allowed = SubcorpusSlice(pack, structureSelector: 'quote').tokens().toSet();
      final selected = hitsInTokenScope(hits, allowed);
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final copy = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Copy hit statistics JSON'),
      );
      copy.onPressed!();
      await tester.pumpAndSettle();
      final receipt = jsonDecode(copied!) as Map<String, dynamic>;
      expect(receipt['source_match_count'], 2);
      expect(receipt['scope'], {'part': null, 'structure': 'quote'});
      expect(receipt['selected_hits'], [
        {
          'passage': selected.single.passage,
          'spans': [
            for (final span in selected.single.spans) {'start': span.start, 'end': span.end},
          ],
        },
      ]);
      expect(
        receipt['collocation_context'],
        collocationContextJson(
          collocationContextFromHits(
            {pack: selected},
            tokenScope: {pack: allowed},
            minFreq: 1,
            limit: 25,
          ),
        ),
      );
      expect(
        receipt['dispersion'],
        dispersionJson(computeDispersion(pack, selected, allowedTokens: allowed)),
      );
      await tester.tap(find.text('Association metrics'));
      await tester.pumpAndSettle();
      expect(find.text('Collocation association metrics'), findsOneWidget);
      final partSelector = tester.widget<DropdownMenu<String?>>(
        find.byKey(const ValueKey('hit-part null')),
      );
      partSelector.onSelected!(pack.parts.last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Scope: 0 of 2 supplied matches · 0 eligible tokens'),
        findsOneWidget,
      );
      expect(find.text('No candidates in the selected context.'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-14: StatisticsPage scopes collocations and dispersion to TEI tags and emits provenance JSON receipts',
    (tester) async {
      final tei = importTei(
        '<TEI><text><body>'
        '<div type="textpart" n="1"><p n="1"><cit><quote>in principio verbum</quote> <bibl corresp="Jn.1.1">Jn 1:1</bibl></cit> lux mundi.</p></div>'
        '<div type="textpart" n="2"><p n="1"><cit><quote>verbum caro factum</quote> <bibl corresp="Jn.1.14">Jn 1:14</bibl></cit> gloria patris.</p></div>'
        '<div type="textpart" n="3"><p n="1">pax vobis verbum veritatis.</p></div>'
        '</body></text></TEI>',
        info('tei-scope', 'la', 'TEI Scoped Study'),
      );
      final shelf = await shelfWith([tei]);
      final pack = await shelf.open('tei-scope');
      final quoteTokens = SubcorpusSlice(pack, structureSelector: 'quote').tokens().toSet();
      final packDigest = sha256.convert(pack.bytes).toString();

      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

      final hits = Query.parse('verbum').run(pack);
      await _pumpPage(
        tester,
        shelf,
        StatisticsPage(key: const ValueKey('scoped-hits'), pack: pack, query: 'verbum', hits: hits),
      );

      // Unscoped hits cover all 3 supplied occurrences across all 3 parts.
      expect(find.textContaining('Scope: 3 of 3 supplied matches'), findsOneWidget);
      await tester.tap(find.text('Association metrics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy collocation JSON receipt'));
      await tester.pumpAndSettle();
      final unscopedDoc = jsonDecode(copied!) as Map<String, Object?>;
      final unscopedWords = ((unscopedDoc['collocations'] as List).cast<Map<String, Object?>>())
          .map((c) => c['word'])
          .toList();
      expect(unscopedWords, contains('veritatis'));

      // Select TEI <quote>: collocations and dispersion must restrict to quote tokens only.
      copied = null;
      final selector = tester.widget<DropdownMenu<String?>>(
        find.byKey(const ValueKey('hit-tei null')),
      );
      selector.onSelected!('quote');
      await tester.pumpAndSettle();

      final expectedDisp = computeDispersion(pack, hits, allowedTokens: quoteTokens);
      expect(find.textContaining('Scope: 2 of 3 supplied matches'), findsOneWidget);
      expect(
        find.textContaining('Juilland D ${expectedDisp.juillandD.toStringAsFixed(2)}'),
        findsOneWidget,
      );
      expect(find.text('veritatis'), findsNothing);
      expect(find.text('principio'), findsWidgets);

      // Copy collocation JSON receipt and verify folio.statistics-receipt v1 contract.
      await tester.tap(find.text('Copy collocation JSON receipt'));
      await tester.pumpAndSettle();
      expect(copied, isNotNull);
      final receiptDoc = jsonDecode(copied!) as Map<String, Object?>;
      final methods = receiptDoc['methods_receipt'] as Map<String, Object?>;
      expect(methods['schema'], 'folio.statistics-receipt');
      expect(methods['version'], 1);
      expect(methods['surface'], 'reader');
      expect(methods['operation'], 'textometry');
      expect(methods['effective_selection'], {'tei-scope': quoteTokens.length});
      expect((methods['output_sha256'] as String).length, 64);
      final inputs = ((methods['inputs'] as Map)['text'] as List).single as Map;
      expect(inputs['sha256'], packDigest);
      final pop = receiptDoc['collocation_population'] as Map<String, Object?>;
      expect(pop['query_matches'], 2);
      final colls = (receiptDoc['collocations'] as List).cast<Map<String, Object?>>();
      expect(colls.map((c) => c['word']), isNot(contains('veritatis')));
      expect(colls.map((c) => c['word']), contains('principio'));
      expect(colls.every((c) => c['contingency'] is Map), isTrue);

      // Also check CA JSON receipt in non-hit mode under TEI <quote> scope.
      copied = null;
      await _pumpPage(tester, shelf, StatisticsPage(key: const ValueKey('scoped-ca'), pack: pack));
      await tester.tap(find.text('Correspondence Analysis'));
      await tester.pumpAndSettle();
      final caSelector = tester.widget<DropdownMenu<String?>>(
        find.byKey(const ValueKey('tei null')),
      );
      caSelector.onSelected!('quote');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy CA JSON receipt'));
      await tester.pumpAndSettle();
      expect(copied, isNotNull);
      final caDoc = jsonDecode(copied!) as Map<String, Object?>;
      final caMethods = caDoc['methods_receipt'] as Map<String, Object?>;
      expect(caMethods['surface'], 'reader');
      expect(caMethods['effective_selection'], {'tei-scope': quoteTokens.length});
      final caMap = caDoc['correspondence_analysis'] as Map<String, Object?>;
      final caPop = caMap['population'] as Map<String, Object?>;
      expect(caPop['row_cap'], 24);
      expect(caPop['column_cap'], 60);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-14: WordSketchPage scopes TEI structures and emits provenance JSON receipt', (
    tester,
  ) async {
    final tei = importTei(
      '<TEI><text><body>'
      '<div type="textpart" n="1"><p n="1"><quote>in principio verbum</quote> lux mundi.</p></div>'
      '<div type="textpart" n="2"><p n="1"><quote>verbum caro factum</quote> gloria patris.</p></div>'
      '<div type="textpart" n="3"><p n="1">pax vobis verbum veritatis.</p></div>'
      '</body></text></TEI>',
      info('tei-ws', 'la', 'TEI Word Sketch'),
    );
    final shelf = await shelfWith([tei]);
    final pack = await shelf.open('tei-ws');
    final quoteTokens = SubcorpusSlice(pack, structureSelector: 'quote').tokens().toSet();
    final packDigest = sha256.convert(pack.bytes).toString();

    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await _pumpPage(tester, shelf, WordSketchPage(pack: pack, initialWord: 'verbum'));
    final selector = tester.widget<DropdownMenu<String?>>(
      find.byKey(const ValueKey('sketch-tei null')),
    );
    selector.onSelected!('quote');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Copy Word Sketch JSON receipt'));
    await tester.pumpAndSettle();
    expect(copied, isNotNull);
    final doc = jsonDecode(copied!) as Map<String, Object?>;
    final methods = doc['methods_receipt'] as Map<String, Object?>;
    expect(methods['schema'], 'folio.statistics-receipt');
    expect(methods['surface'], 'reader');
    expect(methods['operation'], 'sketch');
    expect(methods['effective_selection'], {'tei-ws': quoteTokens.length});
    final settings = methods['settings'] as Map<String, Object?>;
    expect(settings['structure'], 'quote');
    final inputs = ((methods['inputs'] as Map)['text'] as List).single as Map;
    expect(inputs['sha256'], packDigest);
    final pop = doc['collocation_population'] as Map<String, Object?>;
    expect(pop['query_matches'], 2);
    final colls = (doc['collocations'] as List).cast<Map<String, Object?>>();
    expect(colls.map((c) => c['word']), isNot(contains('veritatis')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-15: CollationPage multi-witness mode aligns 3 witnesses and exports formats', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('w-a', 'Codex A', const [
        ('1.1', ['in', 'principio', 'erat', 'verbum']),
      ]),
      _richLatinPack('w-b', 'Codex B', const [
        ('1.1', ['in', 'principio', 'fuit', 'verbum']),
      ]),
      _richLatinPack('w-c', 'Codex C', const [
        ('1.1', ['in', 'principio', 'erat', 'sermo']),
      ]),
    ]);
    final pack = await shelf.open('w-a');
    await _pumpPage(tester, shelf, CollationPage(pack: pack));

    await tester.tap(find.text('Multi-witness'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 witnesses ·'), findsOneWidget);
    expect(find.text('Copy TEI'), findsOneWidget);
    expect(find.text('Copy GraphML'), findsOneWidget);
    expect(find.text('Copy CSV'), findsOneWidget);

    // Add third witness Codex C.
    await tester.tap(find.widgetWithText(FilterChip, 'Codex C'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 witnesses ·'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-09/16: FamilyPage Phylogeny & splits toggle displays NJ Newick and splits', (
    tester,
  ) async {
    final tei = importTei(
      '<TEI><teiHeader><listWit>'
      '<witness n="A"/><witness n="B"/><witness n="C"/><witness n="D"/>'
      '</listWit></teiHeader><text><body><p n="1">'
      '<app><rdg n="a" wit="A B">unus</rdg><rdg n="b" wit="C D">duo</rdg></app> '
      '<app><rdg n="a" wit="A C">tres</rdg><rdg n="b" wit="B D">quattuor</rdg></app>'
      '</p></body></text></TEI>',
      info('fam-phylo', 'la', 'Stemma Test'),
    );
    final shelf = await shelfWith([tei]);
    final pack = await shelf.open('fam-phylo');

    await _pumpPage(tester, shelf, FamilyPage(pack: pack));
    await tester.tap(find.text('Phylogeny & splits'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Neighbor-Joining · Fitch parsimony:'), findsOneWidget);
    expect(find.textContaining('PAUP* diagnostics: CI='), findsOneWidget);
    expect(find.textContaining('NJ↔UPGMA RF='), findsOneWidget);
    expect(find.text('Midpoint'), findsOneWidget);
    expect(find.byKey(const ValueKey('copy-stemma-svg')), findsOneWidget);
    expect(find.textContaining('Contamination:'), findsOneWidget);
    expect(find.textContaining('incompatible split pairs'), findsOneWidget);
    expect(find.text('Copy Newick'), findsOneWidget);
    expect(find.text('Copy NEXUS'), findsOneWidget);
    expect(find.text('Copy SplitsTree'), findsOneWidget);
    expect(find.text('Publish edition'), findsOneWidget);

    await tester.tap(find.text('Publish edition'));
    await tester.pumpAndSettle();
    expect(find.byType(ExportPage), findsOneWidget);
    expect(find.text('Standalone interactive web edition (HTML)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-17: WordSketchPage supports Sketch Diff and 2-hop Collocation Network', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('lat-diff', 'Diff Corpus', const [
        ('1.1', ['creavit', 'deus', 'caelum']),
        ('1.2', ['creavit', 'deus', 'terram']),
        ('1.3', ['dixit', 'dominus', 'verbum']),
      ], withSyntax: true),
    ]);
    final pack = await shelf.open('lat-diff');
    await _pumpPage(tester, shelf, WordSketchPage(pack: pack, initialWord: 'creavit'));

    await tester.enterText(find.byType(TextField).at(1), 'dixit');
    await tester.tap(find.text('Sketch'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sketch Diff: creavit'), findsOneWidget);

    await tester.tap(find.text('Collocation Network'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Legacy window network ('), findsOneWidget);
    expect(find.text('Copy GraphML'), findsOneWidget);
    expect(find.text('Copy DOT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-18/20: ReusePage applies saved SearchScope chips, records fontium, and exposes Copy CSV',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('r-a', 'Alpha', const [
          ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
        ]),
        _richLatinPack('r-b', 'Beta', const [
          ('2.1', ['et', 'in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
        ]),
      ]);
      await shelf.upsertSearchScope(
        SearchScope(
          id: 'lat-pair',
          name: 'Latin Pair',
          facets: SearchScopeFacets(languages: ['la']),
        ),
      );
      final pack = await shelf.open('r-a');
      await _pumpPage(tester, shelf, ReusePage(pack: pack));

      expect(find.text('Scope: Latin Pair'), findsOneWidget);
      await tester.tap(find.text('Scope: Latin Pair'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Copy CSV'), findsOneWidget);
      expect(find.text('Record fontium'), findsWidgets);
      await tester.tap(find.text('Record fontium').first);
      await tester.pumpAndSettle();
      expect(find.text('Recorded'), findsWidgets);

      final updatedA = await shelf.open('r-a');
      final updatedB = await shelf.open('r-b');
      final hasFontes =
          updatedA.annotations.any((a) => a.type == 'fontes') ||
          updatedB.annotations.any((a) => a.type == 'fontes');
      expect(hasFontes, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-15: ExportPage exposes CoNLL-U, TEI-ling, Typst, reledmac, and web-edition', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('exp-a', 'Edition A', const [
        ('1.1', ['creavit', 'deus', 'caelum']),
      ], withSyntax: true),
    ]);
    String? savedName;
    Uint8List? savedBytes;
    await _pumpPage(
      tester,
      shelf,
      ExportPage(
        shelf.packs.first,
        onSaveFile: (name, bytes, {from}) async {
          savedName = name;
          savedBytes = bytes;
          return true;
        },
      ),
    );

    // Open format dropdown and pick Standalone interactive web edition (HTML).
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Universal Dependencies (CoNLL-U)').last, findsOneWidget);
    expect(find.text('Typst critical edition (PDF source)').last, findsOneWidget);
    expect(find.text('LaTeX reledmac critical edition').last, findsOneWidget);
    await tester.tap(find.text('Standalone interactive web edition (HTML)').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedName, endsWith('.html'));
    expect(utf8.decode(savedBytes!), contains('<!DOCTYPE html>'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-24: WordSketchPage renders Distributional Thesaurus and pivots on tap', (
    tester,
  ) async {
    final b = PackBuilder(
      PackInfo(
        id: 'thes-ui',
        title: 'Thesaurus UI',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
      ),
    );
    b
      ..passage('1.1')
      ..token('creavit')
      ..token('mundum')
      ..token('bonum')
      ..passage('1.2')
      ..token('creavit')
      ..token('caelum')
      ..token('bonum');
    b.layer('lemma', ['creo', 'mundus', 'bonus', 'creo', 'caelum', 'bonus']);
    b.layer('head', ['', '0', '1', '', '3', '4']);
    b.layer('relation', ['root', 'obj', 'amod', 'root', 'obj', 'amod']);
    final shelf = await shelfWith([ImportResult(b)]);
    final pack = await shelf.open('thes-ui');

    await _pumpPage(tester, shelf, WordSketchPage(pack: pack, initialWord: 'mundus'));
    await tester.tap(find.widgetWithText(FilterChip, 'Thesaurus'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Distributional Thesaurus · mundus'), findsOneWidget);
    expect(find.text('caelum'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-24: StatisticsPage renders Word Trends chart and Keywords (G²) panel', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('stat-t', 'Target Sermon', const [
        ('1.1', ['gratia', 'gratia', 'fides', 'deus', 'gratia']),
        ('2.1', ['gratia', 'fides', 'caritas', 'deus', 'gratia']),
      ]),
      _richLatinPack('stat-r', 'Reference Chronicle', const [
        ('1.1', ['bellum', 'bellum', 'gladius', 'rex', 'bellum']),
        ('2.1', ['bellum', 'miles', 'exercitus', 'rex', 'bellum']),
      ]),
    ]);
    await shelf.upsertSearchScope(
      SearchScope(id: 'chron-scope', name: 'Chronicles', editionIds: const {'stat-r'}),
    );
    final pack = await shelf.open('stat-t');
    await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

    await tester.tap(find.widgetWithText(FilterChip, 'Word trends'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Word Trends (relative frequency'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Keywords (G²)'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(find.textContaining('Keywords & Specificities'), findsOneWidget);
    expect(find.text('Scope: Chronicles'), findsOneWidget);
    expect(find.textContaining('G² +'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-22: CollationPage multi-witness mode supports variant reclassification and Run stemma',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('ms-a', 'Codex A', const [
          ('1.1', ['in', 'principio', 'erat', 'verbum']),
        ]),
        _richLatinPack('ms-b', 'Codex B', const [
          ('1.1', ['in', 'principio', 'erat', 'sermo']),
        ]),
        _richLatinPack('ms-c', 'Codex C', const [
          ('1.1', ['in', 'principio', 'fuit', 'verbum']),
        ]),
      ]);
      final packA = await shelf.open('ms-a');
      await _pumpPage(tester, shelf, CollationPage(pack: packA));

      await tester.tap(find.text('Multi-witness'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Codex C'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChip, 'Run stemma'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Multi-witness Stemma (3 witnesses'), findsOneWidget);
      expect(find.text('Copy Newick'), findsOneWidget);
      expect(find.text('Copy NEXUS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-23: WordDetails Edit UD treebank dialog persists token corrections to Shelf', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('ud-edit', 'Treebank Text', const [
        ('1.1', ['creavit', 'deus', 'caelum']),
      ], withSyntax: true),
    ]);
    final pack = await shelf.open('ud-edit');
    await _pumpPage(
      tester,
      shelf,
      Scaffold(
        body: DetailView(detail: Detail.word(pack, 1), onSearch: (_) {}),
      ),
    );

    final editBtn = find.byKey(const ValueKey('edit-ud-treebank'));
    expect(editBtn, findsNothing);
    final tools = find.byTooltip('Editing tools');
    await tester.ensureVisible(tools);
    await tester.tap(tools);
    await tester.pumpAndSettle();
    await tester.ensureVisible(editBtn);
    await tester.tap(editBtn);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('ud-lemma-field')), 'dominus');
    await tester.enterText(find.byKey(const ValueKey('ud-pos-field')), 'PROPN');
    await tester.enterText(find.byKey(const ValueKey('ud-relation-field')), 'nsubj');
    await tester.tap(find.byKey(const ValueKey('ud-save-button')));
    await tester.pumpAndSettle();

    final reloaded = await shelf.open('ud-edit');
    expect(reloaded.layer('lemma')?.value(1), 'dominus');
    expect(reloaded.layer('pos')?.value(1), 'PROPN');
    expect(reloaded.layer('relation')?.value(1), 'nsubj');
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-25/26: StatisticsPage renders N-grams & bundles and Stylometry (Delta)', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('sty-a', 'Sermon A', const [
        ('1.1', ['in', 'principio', 'et', 'in', 'principio', 'deus', 'et', 'non']),
        ('2.1', ['in', 'principio', 'et', 'in', 'principio', 'lux', 'et', 'non']),
      ]),
      _richLatinPack('sty-b', 'Chronicle B', const [
        ('1.1', ['sed', 'autem', 'rex', 'sed', 'autem', 'bellum', 'vero', 'nam']),
        ('2.1', ['sed', 'autem', 'miles', 'sed', 'autem', 'gladius', 'vero', 'nam']),
      ]),
    ]);
    final pack = await shelf.open('sty-a');
    await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

    await tester.tap(find.widgetWithText(FilterChip, 'N-grams & bundles'));
    await tester.pumpAndSettle();
    expect(find.text('N-grams & Lexical Bundles'), findsOneWidget);
    expect(find.textContaining('2-gram'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '2-gram'));
    await tester.pumpAndSettle();
    expect(find.textContaining('in principio'), findsWidgets);

    final stylometryChip = find.widgetWithText(FilterChip, 'Stylometry (Delta)');
    await tester.ensureVisible(stylometryChip);
    await tester.tap(stylometryChip);
    await tester.pumpAndSettle();
    final stylometryHeading = find.textContaining('Stylometry (Burrows');
    await tester.scrollUntilVisible(
      stylometryHeading,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(stylometryHeading, findsOneWidget);
    expect(find.text('Copy Newick'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-27/28: ReusePage exposes Copy Citation GraphML and CollationPage imports GraphML',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('cg-a', 'Alpha', const [
          ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
        ]),
        _richLatinPack('cg-b', 'Beta', const [
          ('1.1', ['in', 'principio', 'creavit', 'deus', 'mundum', 'et', 'terram']),
        ]),
      ]);
      final packA = await shelf.open('cg-a');
      await _pumpPage(tester, shelf, ReusePage(pack: packA));
      expect(find.byTooltip('Copy Citation GraphML'), findsOneWidget);

      await _pumpPage(tester, shelf, CollationPage(pack: packA));
      await tester.tap(find.text('Multi-witness'));
      await tester.pumpAndSettle();

      const externalGraphMl = '''
<graphml xmlns="http://graphml.graphdrawing.org/xmlns">
  <key id="k0" for="node" attr.name="t" attr.type="string"/>
  <key id="k1" for="edge" attr.name="witness" attr.type="string"/>
  <graph edgedefault="directed">
    <node id="start"><data key="k0">#start</data></node>
    <node id="n1"><data key="k0">Deus</data></node>
    <node id="n2"><data key="k0">bonus</data></node>
    <node id="n3"><data key="k0">magnus</data></node>
    <node id="end"><data key="k0">#end</data></node>
    <edge source="start" target="n1"><data key="k1">W1 W2 W3</data></edge>
    <edge source="n1" target="n2"><data key="k1">W1 W2</data></edge>
    <edge source="n1" target="n3"><data key="k1">W3</data></edge>
    <edge source="n2" target="end"><data key="k1">W1 W2</data></edge>
    <edge source="n3" target="end"><data key="k1">W3</data></edge>
  </graph>
</graphml>''';

      await tester.tap(find.byKey(const ValueKey('import-graphml-button')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('graphml-import-field')), externalGraphMl);
      await tester.tap(find.byKey(const ValueKey('graphml-import-confirm')));
      await tester.pumpAndSettle();

      expect(find.textContaining('3 witnesses · 2 segments · 1 variants'), findsOneWidget);
      expect(find.text('Clear imported GraphML'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-29: StatisticsPage renders sortable KWIC concordance and dispersion barcode', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('kwic-ui', 'KWIC Sermon', const [
        ('1.1', ['in', 'principio', 'deus', 'creavit', 'caelum']),
        ('2.1', ['et', 'dixit', 'deus', 'fiat', 'lux']),
      ]),
    ]);
    final pack = await shelf.open('kwic-ui');
    final hits = Query.parse('deus').run(pack);
    await _pumpPage(tester, shelf, StatisticsPage(pack: pack, query: 'deus', hits: hits));

    await tester.tap(find.widgetWithText(FilterChip, 'KWIC & dispersion'));
    await tester.pumpAndSettle();
    expect(find.textContaining('KWIC concordance & dispersion (2 hits)'), findsOneWidget);
    expect(find.text('Copy KWIC CSV'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sort L1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dispersion plot'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-31: StatisticsPage renders Word cloud and Vocabulary growth curve', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('vg-ui', 'Growth Text', const [
        ('1.1', ['in', 'principio', 'deus', 'creavit', 'caelum', 'et', 'terram', 'deus']),
        ('2.1', ['lux', 'in', 'tenebris', 'lucet', 'et', 'verbum', 'erat', 'apud', 'deus']),
      ]),
    ]);
    final pack = await shelf.open('vg-ui');
    await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

    await tester.tap(find.widgetWithText(FilterChip, 'Word cloud'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Word cloud (top'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Vocabulary growth'));
    await tester.pumpAndSettle();
    expect(find.text('Vocabulary growth curve (Heaps / Zipf)'), findsOneWidget);
    expect(find.textContaining('Heaps K='), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-30: WordDetails Add apparatus entry dialog persists to Shelf', (tester) async {
    final shelf = await shelfWith([
      _richLatinPack('app-ui', 'Apparatus Text', const [
        ('1.1', ['creavit', 'deus', 'caelum']),
      ], withSyntax: true),
    ]);
    final pack = await shelf.open('app-ui');
    await _pumpPage(
      tester,
      shelf,
      Scaffold(
        body: DetailView(detail: Detail.word(pack, 0), onSearch: (_) {}),
      ),
    );

    final addBtn = find.byKey(const ValueKey('add-apparatus-entry'));
    expect(addBtn, findsNothing);
    final tools = find.byTooltip('Editing tools');
    await tester.ensureVisible(tools);
    await tester.tap(tools);
    await tester.pumpAndSettle();
    await tester.ensureVisible(addBtn);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('apparatus-body-field')), 'fecit');
    await tester.enterText(find.byKey(const ValueKey('apparatus-witnesses-field')), 'B C');
    await tester.tap(find.byKey(const ValueKey('apparatus-save-button')));
    await tester.pumpAndSettle();

    final reloaded = await shelf.open('app-ui');
    final ed = CriticalEdition.fromPack(reloaded);
    expect(ed.stream(ApparatusStream.criticus).any((e) => e.body.contains('fecit')), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-33/34: ReusePage exposes All languages, Unattributed only, char feature, and inline diff',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('r33-a', 'Vulgate Gen', const [
          ('GEN.1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
        ]),
        _richLatinPack('r33-b', 'Augustine Comm', const [
          ('1.1', ['quomodo', 'in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
        ]),
      ]);
      final pack = await shelf.open('r33-a');
      await _pumpPage(tester, shelf, ReusePage(pack: pack));

      expect(find.widgetWithText(FilterChip, 'All languages'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Unattributed only'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'char'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'paraphrase'), findsOneWidget);
      expect(find.textContaining('unattributed'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-35/36: StatisticsPage renders DFM R/Python export and Dispersion Keyness Volcano Plot',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('dfm-a', 'Target Latin', const [
          ('1.1', ['deus', 'creavit', 'caelum', 'deus', 'verbum', 'caelum']),
        ], withSyntax: true),
        _richLatinPack('dfm-b', 'Reference Latin', const [
          ('1.1', ['terra', 'lux', 'terra', 'tenebrae', 'terra', 'aquae']),
        ], withSyntax: true),
      ]);
      final pack = await shelf.open('dfm-a');
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

      await tester.tap(find.widgetWithText(FilterChip, 'Matrix / R & Python'));
      await tester.pumpAndSettle();
      expect(find.text('Document-Feature Matrix & R / Python Export'), findsOneWidget);
      expect(find.text('Copy DFM CSV'), findsOneWidget);
      expect(find.text('Copy R (quanteda)'), findsOneWidget);
      expect(find.text('Copy Python (pandas)'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilterChip, 'Keywords (G²)'));
      await tester.pumpAndSettle();
      expect(find.text('Sort: Welch t'), findsOneWidget);
      expect(find.textContaining('Rng '), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-37: ConsolePage runs stateful script pipes and exposes bound \$vars', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('con-a', 'Console Latin A', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum']),
      ], withSyntax: true),
      _richLatinPack('con-b', 'Console Latin B', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum']),
      ], withSyntax: true),
    ]);
    final pack = await shelf.open('con-a');
    await _pumpPage(
      tester,
      shelf,
      ConsolePage(
        pack: pack,
        initialScript: '\$t = texts\n\$t | filter language==la | count',
        autoRun: true,
      ),
    );

    expect(find.text('Workbench console'), findsOneWidget);
    expect(find.text('\$t'), findsWidgets);
    expect(find.textContaining('2 rows'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DH-48: ReusePage expands word-by-word Align diff and batch Records all fontium', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('diff-a', 'Source A', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ]),
      _richLatinPack('diff-b', 'Target B', const [
        ('1.1', ['in', 'principio', 'fecit', 'deus', 'caelum', 'et', 'terram']),
      ]),
    ]);
    final packA = await shelf.open('diff-a');
    await _pumpPage(tester, shelf, ReusePage(pack: packA));

    expect(find.byKey(const ValueKey('record-all-fontium')), findsOneWidget);
    final diffBtn = find.text('Align diff');
    expect(diffBtn, findsWidgets);
    await tester.tap(diffBtn.first);
    await tester.pumpAndSettle();
    expect(find.text('Hide diff'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('record-all-fontium')));
    await tester.pumpAndSettle();
    expect(find.text('Recorded'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-39: WordSketchPage exposes POS filter chips, GDEX badge, and Over time diachronic card',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('ws39', 'Diachronic Sermon', const [
          ('1.1', ['creavit', 'deus', 'caelum']),
          ('2.1', ['creavit', 'deus', 'terram']),
          ('3.1', ['creavit', 'deus', 'lucem']),
        ], withSyntax: true),
      ]);
      final pack = await shelf.open('ws39');
      await _pumpPage(tester, shelf, WordSketchPage(pack: pack, initialWord: 'creo'));

      expect(find.widgetWithText(ChoiceChip, 'VERB'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'GDEX'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Over time'), findsOneWidget);
      expect(find.textContaining('grammar: ud-default'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilterChip, 'Over time'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Diachronic Word Sketch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-41: StatisticsPage KWIC card supports Sort GDEX, contextual breakdown, and inline coding',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('kw41', 'Coded Corpus', const [
          ('1.1', ['creavit', 'deus', 'caelum']),
          ('2.1', ['dixit', 'deus', 'terram']),
        ], withSyntax: true),
      ]);
      final pack = await shelf.open('kw41');
      final hits = Query.parse('deus').run(pack);
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack, query: 'deus', hits: hits));

      await tester.tap(find.widgetWithText(FilterChip, 'KWIC & dispersion'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Sort GDEX'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'R1 POS'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Sort GDEX'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'R1 POS'));
      await tester.pumpAndSettle();
      expect(find.textContaining('NOUN: 2'), findsOneWidget);

      // Tap inline `+ code` on first hit -> cycles to `metaphor` and shows `Copy Codes (1)`.
      await tester.tap(find.text('+ code').first);
      await tester.pumpAndSettle();
      expect(find.text('metaphor'), findsOneWidget);
      expect(find.text('Copy Codes (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-42: ReusePage renders Passim Consensus MSA in Clusters tab and blocks AI triage on no-AI packs',
    (tester) async {
      ImportResult makeWitness(
        String id,
        String title,
        List<String> words, {
        String source = 'test',
      }) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: title,
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: source,
          ),
        );
        b.passage('1.1');
        for (var i = 0; i < words.length; i++) {
          b.token(words[i], after: i + 1 < words.length ? ' ' : '\n');
        }
        return ImportResult(b);
      }

      final shelf = await shelfWith([
        makeWitness('w1', 'Witness One', [
          'in',
          'principio',
          'creavit',
          'deus',
          'caelum',
          'et',
          'terram',
        ]),
        makeWitness('w2', 'Witness Two (No-AI)', [
          'in',
          'principio',
          'fecit',
          'deus',
          'caelum',
          'et',
          'terram',
        ], source: 'https://suttacentral.net/bilara-data'),
      ]);
      final p1 = await shelf.open('w1');
      await _pumpPage(tester, shelf, ReusePage(pack: p1));

      // Match card shows AI blocked because w2 carries SuttaCentral/Bilara no-AI restriction.
      expect(find.text('AI blocked'), findsWidgets);

      // Switch to Clusters tab and expand Consensus MSA.
      await tester.tap(find.textContaining('Clusters ('));
      await tester.pumpAndSettle();
      final msaBtn = find.byKey(const ValueKey('cluster-msa-1'));
      expect(msaBtn, findsOneWidget);
      await tester.tap(msaBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('mean agreement'), findsOneWidget);
      expect(find.text('Copy MSA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-43: ConsolePage exposes Zenodo-ready Methods Appendix export button and recipe', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _richLatinPack('app43', 'Appendix Latin', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum']),
      ]),
    ]);
    final pack = await shelf.open('app43');
    await _pumpPage(
      tester,
      shelf,
      ConsolePage(pack: pack, initialScript: 'appendix app43 format=markdown', autoRun: true),
    );

    expect(find.byKey(const ValueKey('export-methods-appendix')), findsOneWidget);
    expect(find.text('Methods Appendix'), findsOneWidget);
    expect(find.textContaining('Corpus Sources, Licences'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DH-44: StatisticsPage displays OCR uncertainty banner and cross-linked visual brushing panel',
    (tester) async {
      final ocrBuilder = PackBuilder(
        PackInfo(
          id: 'ocr44',
          title: 'Provisional OCR Latin',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'ia-ocr',
          notes: const ['Provisional OCR from 1892 print scan'],
        ),
      );
      ocrBuilder.passage('1.1');
      for (final w in ['deus', 'creavit', 'caelum', 'et', 'terram', 'deus', 'dixit']) {
        ocrBuilder.token(w, after: ' ');
      }
      final shelf = await shelfWith([ImportResult(ocrBuilder)]);
      final pack = await shelf.open('ocr44');
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

      // OCR uncertainty banner appears automatically for provisional OCR pack.
      expect(find.byKey(const ValueKey('stats-ocr-warning')), findsOneWidget);
      expect(find.textContaining('OCR uncertainty'), findsOneWidget);

      // Open Word cloud and tap a term -> opens cross-linked visual brushing panel with GDEX KWIC + Word Sketch.
      await tester.tap(find.widgetWithText(FilterChip, 'Word cloud'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('deus').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('visual-brush-panel')), findsOneWidget);
      expect(find.text('Brushed: deus'), findsOneWidget);
      expect(find.text('Word Sketch'), findsOneWidget);
      expect(find.textContaining('GDEX KWIC'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DH-40: Background isolate DH workers stream progress and honor cancellation', (
    tester,
  ) async {
    final p1 = Pack.open(
      _richLatinPack('iso-a', 'Iso A', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ], withSyntax: true).pack.build(),
    );
    final p2 = Pack.open(
      _richLatinPack('iso-b', 'Iso B', const [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ], withSyntax: true).pack.build(),
    );

    await tester.runAsync(() async {
      // 1. Real native Isolate.spawn reuse job streams progress and completes cleanly.
      final progressEvents = <DhTaskProgress>[];
      final job = startReuseJob([p1.bytes, p2.bytes], const ReuseRecipe(minAlignedTokens: 4));
      final sub = job.progress.listen(progressEvents.add);
      final res = await job.result;
      await sub.cancel();
      expect(res.matches, isNotEmpty);
      expect(progressEvents, isNotEmpty);
      expect(progressEvents.last.fraction, closeTo(1.0, 1e-6));

      // 2. Real native Isolate.spawn sidecar build job produces valid .cidx & .ridx bytes.
      final sidecarJob = startSidecarBuildJob([p1.bytes, p2.bytes]);
      final sidecar = await sidecarJob.result;
      expect(sidecar.cidxBytes, isNotNull);
      expect(sidecar.ridxBytes, isNotNull);
      expect(CorpusSidecarIndex.open(sidecar.cidxBytes!).packs, hasLength(2));

      // 3. Cancellation immediately completes with CancelledException.
      final cancelledJob = startMatrixJob([p1.bytes, p2.bytes]);
      cancelledJob.cancel();
      expect(cancelledJob.isCancelled, isTrue);
      await expectLater(cancelledJob.result, throwsA(isA<CancelledException>()));
    });
  });

  testWidgets(
    'DH-52: StatisticsPage renders PCA & Cluster card, Rolling Stylometry, and Word Trends OLS/shift',
    (tester) async {
      final shelf = await shelfWith([
        _richLatinPack('w52a', 'Theology A', [
          ('1.1', List.filled(5, 'deus gratia fides spiritus caritas').join(' ').split(' ')),
          ('1.2', List.filled(5, 'gratia fides deus pax spiritus').join(' ').split(' ')),
        ]),
        _richLatinPack('w52b', 'History B', [
          ('1.1', List.filled(5, 'bellum gladius miles castra legio').join(' ').split(' ')),
          ('1.2', List.filled(5, 'miles castra bellum legio gladius').join(' ').split(' ')),
        ]),
        _richLatinPack('w52c', 'History C', [
          ('1.1', List.filled(5, 'legio castra bellum miles hostis').join(' ').split(' ')),
          ('1.2', List.filled(5, 'hostis gladius bellum legio miles').join(' ').split(' ')),
        ]),
      ]);
      final pack = await shelf.open('w52a');
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

      // Open PCA & Cluster card.
      await tester.tap(find.byKey(const ValueKey('stats-cluster-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stats-cluster-card')), findsOneWidget);
      expect(find.textContaining('cluster(s)'), findsOneWidget);
      expect(find.textContaining('PC1'), findsWidgets);

      // Open Stylometry card -> Rolling Stylometry renders alongside Burrows's Delta.
      await tester.tap(find.widgetWithText(FilterChip, 'Stylometry (Delta)'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Rolling Stylometry'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Rolling Stylometry'), findsOneWidget);
      expect(find.text('Copy Rolling CSV'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-53/54: ReusePage renders Heatmap tab and Corpus Sidecar Indexes dialog with feat.* query',
    (tester) async {
      final tb = PackBuilder(
        PackInfo(
          id: 'w53a',
          title: 'Treebank A',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      tb.passage('1.1');
      tb.token(
        'mundus',
        after: ' ',
        layers: {'lemma': 'mundus', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'},
      );
      tb.token(
        'creatur',
        after: ' ',
        layers: {'lemma': 'creo', 'pos': 'VERB', 'morph': 'Tense=Pres|Voice=Pass'},
      );
      for (final w in ['in', 'principio', 'deus', 'caelum', 'terram']) {
        tb.token(w, after: ' ', layers: {'lemma': w, 'pos': 'NOUN'});
      }

      final tb2 = PackBuilder(
        PackInfo(
          id: 'w53b',
          title: 'Treebank B',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      tb2.passage('2.1');
      for (final w in ['mundus', 'creatur', 'in', 'principio', 'deus', 'caelum', 'terram']) {
        tb2.token(w, after: ' ', layers: {'lemma': w, 'pos': 'NOUN'});
      }

      final shelf = await shelfWith([ImportResult(tb), ImportResult(tb2)]);
      final pack = await shelf.open('w53a');
      await _pumpPage(tester, shelf, ReusePage(pack: pack));

      // Switch to Heatmap tab and confirm SVG/CSV export actions.
      await tester.tap(find.byKey(const ValueKey('reuse-heatmap-tab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reuse-heatmap-card')), findsOneWidget);
      expect(find.text('Copy Heatmap SVG'), findsOneWidget);

      // Open Corpus Sidecar Indexes dialog, build sidecars, and run decomposed UD feat.* query.
      await tester.tap(find.byKey(const ValueKey('reuse-indexes-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sidecar-index-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sidecar-build-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('corpus.folio-cidx'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sidecar-query-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('creatur'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'STUDY-04: StatisticsPage Diachronic Corpus Explorer renders gaps, undated disclosure, 95% CI & exports',
    (tester) async {
      PackBuilder mkDated(String id, String? edition, String text) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id.toUpperCase(),
            language: 'la',
            edition: edition,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        b.passage('1.1');
        final ws = text.split(' ');
        for (var i = 0; i < ws.length; i++) {
          b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
        }
        return b;
      }

      final shelf = await shelfWith([
        ImportResult(mkDated('dia1050', '1050', 'deus gratia fides spiritus pax')),
        ImportResult(mkDated('dia1320', '1320', 'ratio natura ratio ratio bellum')),
        ImportResult(mkDated('dia_undated', null, 'ratio undated text')),
      ]);
      final pack = await shelf.open('dia1050');
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

      await tester.tap(find.byKey(const ValueKey('stats-diachronic-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stats-diachronic-card')), findsOneWidget);
      expect(find.textContaining('dated text(s)'), findsOneWidget);
      expect(find.textContaining('never fabricated'), findsOneWidget);
      expect(find.textContaining('[gap — 0 dated texts]'), findsWidgets);
      expect(find.text('Copy SVG'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'STUDY-06: ReusePage Review & Adjudicate dialog exports blinded JSONL, computes IAA & adjudicates disagreements',
    (tester) async {
      final tb1 = PackBuilder(
        PackInfo(
          id: 'adj1',
          title: 'Source Work',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      tb1.passage('1.1');
      final w1 = ['deus', 'gratia', 'fides', 'spiritus', 'caritas', 'pax', 'lumen'];
      for (var i = 0; i < w1.length; i++) {
        tb1.token(w1[i], after: i == w1.length - 1 ? '' : ' ');
      }
      final tb2 = PackBuilder(
        PackInfo(
          id: 'adj2',
          title: 'Target Work',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      tb2.passage('1.1');
      final w2 = ['deus', 'gratia', 'fides', 'spiritus', 'caritas', 'pax', 'amor'];
      for (var i = 0; i < w2.length; i++) {
        tb2.token(w2[i], after: i == w2.length - 1 ? '' : ' ');
      }

      final shelf = await shelfWith([ImportResult(tb1), ImportResult(tb2)]);
      final pack = await shelf.open('adj1');
      await _pumpPage(tester, shelf, ReusePage(pack: pack));

      await tester.tap(find.byKey(const ValueKey('reuse-adjudicate-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('adjudicate-dialog')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('adjudicate-copy-blind-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('detector scores stripped'), findsOneWidget);

      const csvReviews =
          'span_id,reviewer,verdict,source_id,source_ref,target_id,target_ref\n'
          's1,alice,confirmed,adj1,1.1,adj2,1.1\n'
          's1,bob,allusion,adj1,1.1,adj2,1.1\n'
          's2,alice,falsePositive,adj1,1.1,adj2,1.1\n'
          's2,bob,falsePositive,adj1,1.1,adj2,1.1\n';
      await tester.enterText(find.byKey(const ValueKey('adjudicate-reviews-field')), csvReviews);
      await tester.tap(find.byKey(const ValueKey('adjudicate-compute-btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Raw 50.0%'), findsOneWidget);
      expect(find.textContaining('Cohen κ='), findsOneWidget);
      expect(find.textContaining('Disagreements (1)'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'confirmed'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Adjudicated: confirmed'), findsOneWidget);
      expect(find.textContaining('alice=confirmed, bob=allusion'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('adjudicate-copy-gold-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('private notes stripped'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'STUDY-03: ConsolePage Research Notebook mode adds cells, replays commands, and exports sanitized public Markdown',
    (tester) async {
      final tb = PackBuilder(
        PackInfo(
          id: 'nb1',
          title: 'Patristic Treatise',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      tb.passage('1.1');
      tb.token('Deus', after: ' ');
      tb.token('gratia', after: '');

      final shelf = await shelfWith([ImportResult(tb)]);
      final pack = await shelf.open('nb1');
      await _pumpPage(tester, shelf, ConsolePage(pack: pack));

      await tester.tap(find.byKey(const ValueKey('console-notebook-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('console-notebook-view')), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('notebook-cell-body')), 'PRIVATE_UI_MEMO');
      await tester.tap(find.byKey(const ValueKey('notebook-add-private-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('[note · private]'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('notebook-replay-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('nb1'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('notebook-export-md-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Copy Public Bundle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'STUDY-05: ReusePage Network tab separates evidence channels, shows unmatched bridges & exports CSV/GraphML',
    (tester) async {
      final b1 = PackBuilder(
        PackInfo(
          id: 'net1',
          title: 'Source 405',
          language: 'la',
          edition: '405',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      b1.passage('1.1');
      final w1 = ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram'];
      for (var i = 0; i < w1.length; i++) {
        b1.token(w1[i], after: i == w1.length - 1 ? '' : ' ');
      }
      b1.annotations.add(
        Annotation(teiStructureType, 0, w1.length, {'tag': 'bibl', 'corresp': 'lost_work:4.2'}),
      );

      final b2 = PackBuilder(
        PackInfo(
          id: 'net2',
          title: 'Target 1270',
          language: 'la',
          edition: '1270',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'test',
        ),
      );
      b2.passage('1.1');
      final w2 = ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram'];
      for (var i = 0; i < w2.length; i++) {
        b2.token(w2[i], after: i == w2.length - 1 ? '' : ' ');
      }

      final shelf = await shelfWith([ImportResult(b1), ImportResult(b2)]);
      final pack = await shelf.open('net1');
      await _pumpPage(tester, shelf, ReusePage(pack: pack));

      await tester.tap(find.byKey(const ValueKey('reuse-network-tab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reuse-network-card')), findsOneWidget);
      expect(find.textContaining('Unmatched external bridges (1)'), findsOneWidget);
      expect(find.textContaining('lost_work:4.2'), findsWidgets);
      expect(find.byKey(const ValueKey('network-copy-csv-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('network-copy-graphml-btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'STUDY-07: HypothesesPage shows human-review banner, BH-FDR stats, alternative explanations & manual triage',
    (tester) async {
      PackBuilder mk(String id, String edition, String text) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id.toUpperCase(),
            language: 'la',
            edition: edition,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        b.passage('1.1');
        final ws = text.split(' ');
        for (var i = 0; i < ws.length; i++) {
          b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
        }
        return b;
      }

      final shelf = await shelfWith([
        ImportResult(
          mk(
            'h_target',
            '1320',
            'ratio ratio ratio ratio ratio intellectus gratia fides spiritus caritas pax',
          ),
        ),
        ImportResult(
          mk(
            'h_ref',
            '410',
            'deus deus deus deus gratia fides spiritus caritas pax bellum gladius',
          ),
        ),
      ]);
      final pack = await shelf.open('h_target');
      await _pumpPage(tester, shelf, HypothesesPage(pack: pack));

      expect(find.byKey(const ValueKey('hypotheses-review-banner')), findsOneWidget);
      expect(find.textContaining('Suggestions only — human review required'), findsOneWidget);
      expect(find.textContaining('pass BH-FDR'), findsOneWidget);
      expect(find.textContaining('Alternative explanations:'), findsWidgets);
      expect(find.text('unreviewedSuggestion'), findsWidgets);

      await tester.tap(find.text('Confirm').first);
      await tester.pumpAndSettle();
      expect(find.text('confirmedByHuman'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-55 & DH-56: StatisticsPage renders Topic Modeling (LDA/NMF) and Authorship (Zeta/Impostors/Consensus) cards',
    (tester) async {
      PackBuilder mk(String id, String author, String edition, List<String> lines) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: '$id ($edition)',
            author: author,
            language: 'la',
            edition: edition,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        for (var p = 0; p < lines.length; p++) {
          b.passage('1.${p + 1}');
          final ws = lines[p].split(' ');
          for (var i = 0; i < ws.length; i++) {
            b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
          }
        }
        return b;
      }

      final shelf = await shelfWith([
        ImportResult(
          mk('tm_meta', 'Author A', '1250', [
            'igitur quoniam essentia substantia forma materia actus potentia causa',
            'igitur quoniam forma substantia materia actus potentia essentia causa',
            'igitur quoniam actus potentia essentia substantia forma materia causa',
          ]),
        ),
        ImportResult(
          mk('tm_eth', 'Author B', '1450', [
            'namque quippe virtus iustitia prudentia temperantia fortitudo civitas lex',
            'namque quippe iustitia lex civitas virtus prudentia temperantia fortitudo',
            'namque quippe prudentia fortitudo virtus iustitia civitas lex temperantia',
          ]),
        ),
        ImportResult(
          mk('tm_ast', 'Author C', '1460', [
            'sane porro stella planeta sphaera motus caelum orbis luna',
            'sane porro sphaera caelum planeta motus stella orbis luna',
            'sane porro orbis luna stella caelum planeta motus sphaera',
          ]),
        ),
      ]);

      final pack = await shelf.open('tm_meta');
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

      // Open Topics (LDA/NMF) card
      final topicsChip = find.byKey(const ValueKey('stats-topics-chip'));
      await tester.ensureVisible(topicsChip);
      await tester.tap(topicsChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stats-topics-card')), findsOneWidget);
      expect(find.textContaining('mean NPMI'), findsOneWidget);

      // Switch to NMF
      await tester.tap(find.byKey(const ValueKey('stats-topics-alg-nmf')));
      await tester.pumpAndSettle();
      expect(find.textContaining('frobenius_error'), findsOneWidget);

      // Open Authorship & Zeta card
      final authChip = find.byKey(const ValueKey('stats-authorship-chip'));
      await tester.ensureVisible(authChip);
      await tester.tap(authChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stats-authorship-card')), findsOneWidget);
      expect(find.textContaining('Preferred (+Zeta):'), findsOneWidget);

      // Switch to General Impostors
      final impBtn = find.byKey(const ValueKey('stats-authorship-mode-impostors'));
      await tester.ensureVisible(impBtn);
      await tester.tap(impBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Impostor pool:'), findsOneWidget);

      // Switch to Bootstrap Consensus
      final consBtn = find.byKey(const ValueKey('stats-authorship-mode-consensus'));
      await tester.ensureVisible(consBtn);
      await tester.tap(consBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Stability across MFW bands'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DH-57: StatisticsPage renders Grammar Profiler with MDD/NDD, valency frames & comparative syntactic keyness',
    (tester) async {
      PackInfo mkInfo(String id, String title) => PackInfo(
        id: id,
        title: title,
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
      );
      const scholConllu = '''
# sent_id = 1.1
1\tRatio\tratio\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t2\tnsubj:pass\t_\t_
2\tdicitur\tdico\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t0\troot\t_\t_
3\tquod\tquod\tSCONJ\t_\t_\t5\tmark\t_\t_
4\tveritas\tveritas\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t5\tnsubj:pass\t_\t_
5\tcognoscitur\tcognosco\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t2\tccomp\t_\t_
''';
      const classConllu = '''
# sent_id = 1.1
1\tRex\trex\tNOUN\t_\tCase=Nom|Gender=Masc|Number=Sing\t3\tnsubj\t_\t_
2\turbem\turbs\tNOUN\t_\tCase=Acc|Gender=Fem|Number=Sing\t3\tobj\t_\t_
3\tvidit\tvideo\tVERB\t_\tMood=Ind|Tense=Past|VerbForm=Fin|Voice=Act\t0\troot\t_\t_
''';
      final shelf = await shelfWith([
        ImportResult(parseConllu(scholConllu, mkInfo('gp_schol', 'Scholastic'))),
        ImportResult(parseConllu(classConllu, mkInfo('gp_class', 'Classical'))),
      ]);
      final pack = await shelf.open('gp_schol');
      await _pumpPage(tester, shelf, StatisticsPage(pack: pack));

      final chip = find.byKey(const ValueKey('stats-grammar-chip'));
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('stats-grammar-card')), findsOneWidget);
      expect(find.textContaining('MDD 1.75'), findsOneWidget);
      expect(find.textContaining('Top Verb Valency Frames'), findsOneWidget);
      expect(find.textContaining('ccomp + nsubj:pass'), findsOneWidget);

      final refChip = find.byKey(const ValueKey('stats-grammar-ref-gp_class'));
      await tester.ensureVisible(refChip);
      await tester.tap(refChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('Comparative Syntactic Keyness'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
