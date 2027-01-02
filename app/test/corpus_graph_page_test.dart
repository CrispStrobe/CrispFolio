import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/corpus_graph_page.dart';

Pack _samplePack() {
  final pb = PackBuilder(
    PackInfo(
      id: 'ui-bhsa',
      title: 'Genesis Graph Demo',
      language: 'hbo',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'local',
    ),
  );
  pb.passage('GEN.1.1');
  pb.token('בְּ', after: '', layers: {'sp': 'prep'});
  pb.token('רֵאשִׁית', after: ' ', layers: {'sp': 'subs'});
  pb.token('בָּרָא', after: ' ', layers: {'sp': 'verb'});
  pb.passage('GEN.1.2');
  pb.token('אֱלֹהִים', after: ' ', layers: {'sp': 'subs'});

  final gb = CorpusGraphBuilder(slotCount: pb.tokenCount, slotType: 'word');
  final v1 = gb.addContiguousNode('verse', 0, 3);
  final v2 = gb.addContiguousNode('verse', 3, 4);
  gb.setIntNodeFeature('verse_no', v1, 1);
  gb.setIntNodeFeature('verse_no', v2, 2);
  final c = gb.addContiguousNode('clause', 1, 4);
  gb.setNodeFeature('typ', c, 'WayX');
  gb.writeTo(pb);
  return Pack.open(pb.build());
}

void main() {
  testWidgets('a saved annotation layer can be reopened and detached from the schema', (
    tester,
  ) async {
    final pack = _samplePack();
    final storage = MemoryStorage();
    final original = Shelf(storage, forStore: false);
    await original.store(pack.bytes);
    final builder = GraphOverlayBuilder(
      info: PackInfo(
        id: 'notes',
        title: 'Discourse Notes',
        language: 'hbo',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Editor',
        source: 'local',
      ),
      baseId: pack.info.id,
      tokenCount: pack.tokenCount,
    );
    builder.graph.setNodeFeature('discourse', 2, 'peak');
    await attachGraphOverlay(original, builder.build());
    original.dispose();
    final shelf = Shelf(storage, forStore: false);
    addTearDown(shelf.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: CorpusGraphPage(pack: pack, library: shelf),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Attach annotation layer (.folio-layer)'), findsOneWidget);
    expect(find.text('Discourse Notes'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove Discourse Notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Discourse Notes'), findsNothing);
    expect(await shelf.overlaysOf(pack.info.id), isEmpty);
    expect(await storage.read('${pack.info.id}.folio'), orderedEquals(pack.bytes));
  });

  testWidgets('CorpusGraphPage shows schema, runs structural query, and shows docs', (
    tester,
  ) async {
    final pack = _samplePack();
    final ob = GraphOverlayBuilder(
      info: PackInfo(
        id: 'ui-overlay',
        title: 'Discourse Notes',
        language: 'hbo',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Overlay Editor',
        source: 'local',
      ),
      baseId: pack.info.id,
      tokenCount: pack.tokenCount,
    );
    ob.graph.setNodeFeature('discourse', 2, 'peak');
    final overlay = GraphOverlay.open(ob.build());
    final doc = CorpusDoc(
      profile: CorpusProfile.of(pack, overlays: [overlay]),
      aiOverview: 'Sample AI overview.',
      aiGenerated: true,
    );

    final jumped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CorpusGraphPage(pack: pack, overlays: [overlay], doc: doc, onOpenRef: jumped.add),
      ),
    );
    await tester.pumpAndSettle();

    // Schema & Features tab
    expect(find.textContaining('Native FOLIO1 corpus graph'), findsOneWidget);
    expect(find.text('Overlay: Discourse Notes [CC-BY-SA-4.0]'), findsOneWidget);
    expect(find.textContaining('overlaps_crossing'), findsOneWidget);
    expect(find.text('clause'), findsOneWidget);

    // Structural Query tab
    await tester.tap(find.text('Structural Query'));
    await tester.pumpAndSettle();
    expect(find.text('Run query'), findsOneWidget);
    expect(find.text('Copy TSV'), findsOneWidget);
    expect(find.textContaining('matches'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Result columns'));
    await tester.tap(find.byTooltip('Result columns'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sp').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'sp'), findsOneWidget);
    await tester.tap(find.byTooltip('Result columns'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sp').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'sp'), findsNothing);

    // Inline Group-by aggregation
    await tester.ensureVisible(find.text('No grouping'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No grouping'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Group: @type').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Aggregation by @type'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Aggregation by @type'), findsOneWidget);
    expect(find.text('Copy counts TSV'), findsOneWidget);

    // Clickable embedded (levDown) chip navigates the node inspector
    final embeddedChip = find.widgetWithText(ActionChip, 'word#1');
    await tester.scrollUntilVisible(embeddedChip, 150, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(embeddedChip.first);
    await tester.pumpAndSettle();
    expect(find.text('Embedded (levDown):'), findsOneWidget);
    await tester.tap(embeddedChip.first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Node #1 · word'), findsOneWidget);

    // Sibling stepping via Next / Previous buttons in Node Inspector
    await tester.tap(find.byTooltip('Next word'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Node #2 · word'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous word'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Node #1 · word'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byIcon(Icons.open_in_new).first,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    final openBtn = find.byIcon(Icons.open_in_new).first;
    await tester.ensureVisible(openBtn);
    await tester.pumpAndSettle();
    await tester.tap(openBtn);
    await tester.pumpAndSettle();
    expect(jumped, isNotEmpty);

    // Corpus Docs tab
    await tester.tap(find.text('Corpus Docs'));
    await tester.pumpAndSettle();
    expect(find.text(aiUnreviewedProvenance), findsOneWidget);
    expect(find.textContaining('Sample AI overview.'), findsOneWidget);
  });

  testWidgets('CorpusGraphPage supports opt-in Doc4CF enrichment and enforces AI licence guard', (
    tester,
  ) async {
    final pack = _samplePack();
    await tester.pumpWidget(
      MaterialApp(
        home: CorpusGraphPage(
          pack: pack,
          llmCall: (system, user) async => '''
{
  "overview": "Live AI overview of Genesis Graph Demo.",
  "featureExplanations": { "typ": "Clause grammatical type code." },
  "disambiguationNotes": ["Clauses may cross verse boundaries."],
  "queryRecipes": [
    { "title": "All verbs in WayX", "query": "clause typ=WayX\\n  word sp=verb" },
    { "title": "Hallucinated feature", "query": "word nonexistent=foo" }
  ]
}''',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Corpus Docs'));
    await tester.pumpAndSettle();
    expect(find.text('Measured offline schema'), findsOneWidget);
    expect(find.text('Enrich with AI docs'), findsOneWidget);

    await tester.tap(find.text('Enrich with AI docs'));
    await tester.pumpAndSettle();
    expect(find.text(aiUnreviewedProvenance), findsOneWidget);
    expect(find.textContaining('Live AI overview of Genesis Graph Demo.'), findsOneWidget);
    expect(find.textContaining('Hallucinated feature'), findsOneWidget);

    // Verified AI recipe is now surfaced directly in Structural Query tab
    await tester.tap(find.text('Structural Query'));
    await tester.pumpAndSettle();
    expect(find.text('All verbs in WayX (1)'), findsOneWidget);

    // Edition with no-AI licence guard (e.g. SuttaCentral/Bilara) disables AI enrichment
    final scPb = PackBuilder(
      PackInfo(
        id: 'sc-dn1',
        title: 'Brahmajāla Sutta',
        language: 'pi',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'SuttaCentral / Bilara',
        source: 'https://suttacentral.net/dn1',
      ),
    );
    scPb.passage('dn1:1.1');
    scPb.token('evaṁ', after: ' ');
    scPb.token('me', after: ' ');
    final scPack = Pack.open(scPb.build());

    await tester.pumpWidget(
      MaterialApp(
        home: CorpusGraphPage(
          pack: scPack,
          llmCall: (_, _) async => throw StateError('must not invoke LLM'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Corpus Docs'));
    await tester.pumpAndSettle();
    expect(find.text('Enrich with AI docs'), findsNothing);
    expect(find.text('AI documentation disabled by edition licence'), findsOneWidget);
  });

  testWidgets('CorpusGraphPage supports clickable edge drill-down and otext format picker', (
    tester,
  ) async {
    final pb = PackBuilder(
      PackInfo(
        id: 'ui-fmt-edge',
        title: 'Format & Edge Demo',
        language: 'hbo',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'local',
      ),
    );
    pb.passage('GEN.1.1');
    pb.token('בָּרָא', after: ' ', layers: {'lemma': 'ברא', 'sp': 'verb'});
    pb.token('אֱלֹהִים', after: '.', layers: {'lemma': 'אלהים', 'sp': 'subs'});
    final gb = CorpusGraphBuilder(
      slotCount: pb.tokenCount,
      slotType: 'word',
      config: const {'fmt:text-orig-full': '{text}{after}', 'fmt:lex-orig-plain': '{lemma} '},
    );
    gb.addContiguousNode('clause', 0, 2);
    gb.addEdge('dep', 1, 0, value: 'subj');
    gb.writeTo(pb);
    final pack = Pack.open(pb.build());

    await tester.pumpWidget(MaterialApp(home: CorpusGraphPage(pack: pack)));
    await tester.pumpAndSettle();

    // Schema tab shows Text formats (otext) chips and clickable edge row
    expect(find.text('Text formats (otext)'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'lex-orig-plain'), findsOneWidget);

    final edgeTile = find.text('dep (1 edges)');
    await tester.scrollUntilVisible(edgeTile, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(edgeTile);
    await tester.pumpAndSettle();

    // Clicking the edge pre-fills the edge query and switches to Structural Query tab
    expect(find.text('1 matches'), findsOneWidget);
    expect(find.textContaining('אֱלֹהִים'), findsWidgets);

    // Switch text display format via the Format dropdown
    final fmtDropdown = find.text('Format: default');
    await tester.ensureVisible(fmtDropdown);
    await tester.tap(fmtDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Format: lex-orig-plain').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('אלהים'), findsWidgets);
  });

  testWidgets('CorpusGraphPage supports 2D cross-tabulation DataTable and multi-atom match chips', (
    tester,
  ) async {
    final pack = _samplePack();
    await tester.pumpWidget(MaterialApp(home: CorpusGraphPage(pack: pack)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Structural Query'));
    await tester.pumpAndSettle();

    // Run a 2-atom query (clause containing words)
    await tester.enterText(find.byType(TextField), 'clause\n  word');
    await tester.tap(find.text('Run query'));
    await tester.pumpAndSettle();
    expect(find.text('3 matches'), findsOneWidget);

    // Group by typ (atom #1), then Cross by sp (auto-selects atom #2 = word)
    final groupDropdown = find.text('No grouping');
    await tester.ensureVisible(groupDropdown);
    await tester.tap(groupDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Group: typ').last);
    await tester.pumpAndSettle();

    final crossDropdown = find.text('No cross-tab');
    await tester.ensureVisible(crossDropdown);
    await tester.tap(crossDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cross: sp').last);
    await tester.pumpAndSettle();

    expect(find.text('Aggregation by typ × sp (3 matches)'), findsOneWidget);
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text(r'typ \ sp'), findsOneWidget);
    expect(find.text('Copy counts CSV'), findsOneWidget);
    expect(find.text('Cross atom #2'), findsOneWidget);

    // Tap the second atom chip (word#2) inside a match card to inspect it directly
    final matchChip = find.widgetWithText(ActionChip, 'word#2').last;
    await tester.scrollUntilVisible(matchChip, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(matchChip);
    await tester.pumpAndSettle();
    expect(find.textContaining('Node #2 · word'), findsOneWidget);
  });

  testWidgets('CorpusGraphPage opens directly on focused passage nodes when initialRef is set', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1000, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pack = _samplePack();
    await tester.pumpWidget(
      MaterialApp(
        home: CorpusGraphPage(pack: pack, initialRef: 'GEN.1.2'),
      ),
    );
    await tester.pumpAndSettle();

    // Opens directly on the Structural Query tab with the focused passage card visible.
    expect(find.byKey(const ValueKey('focused-passage-card')), findsOneWidget);
    expect(find.text('Passage GEN.1.2 (3 nodes)'), findsOneWidget);
    expect(find.textContaining('אֱלֹהִים'), findsWidgets);

    // Switch directly to word#3 via the focused passage ChoiceChip.
    final wordChip = find.widgetWithText(ChoiceChip, 'word#3');
    expect(wordChip, findsOneWidget);
    await tester.ensureVisible(wordChip);
    await tester.tap(wordChip);
    await tester.pumpAndSettle();
    expect(find.textContaining('Node #3 · word'), findsOneWidget);

    // Clear passage focus hides the banner.
    await tester.tap(find.byTooltip('Clear passage focus'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('focused-passage-card')), findsNothing);
  });
}
