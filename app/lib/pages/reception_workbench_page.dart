import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart' show tr, trMessage;

/// Interactive Cross-Tradition Textual Reception & Semitic Cognate Workbench.
///
/// Reachable from both Bible and Quran readers (or standalone) so scholars can:
/// - Filter the typed [IntertextGraph] by [IntertextEdgeKind] and [DatingStratum]
/// - Inspect all 3 automated methodological guardrails (parallelomania,
///   orality vs. written dependence, and dating-strata anachronism)
/// - Merge local Corpus Coranicum TUK TEI-XML, Sefaria links CSV/JSON, or
///   BIBLINDEX CSV directly into the live graph
/// - Run Layer 2 comparative Semitic cognate alignment (`ar`/`hbo`/`arc`/`syr`/`gez`)
/// - Copy/export RDF/Turtle, TEI `<linkGrp>`, GraphML, DOT, or Markdown.
class ReceptionWorkbenchPage extends StatefulWidget {
  const ReceptionWorkbenchPage({super.key, this.initialQuranRef = ''});

  final String initialQuranRef;

  @override
  State<ReceptionWorkbenchPage> createState() => _ReceptionWorkbenchState();
}

class _ReceptionWorkbenchState extends State<ReceptionWorkbenchPage> {
  late IntertextGraph _graph = canonicalCrossTraditionGraph;
  IntertextEdgeKind? _edgeFilter;
  DatingStratum? _stratumFilter;
  late final TextEditingController _refController = TextEditingController(
    text: widget.initialQuranRef,
  );
  final _importController = TextEditingController();
  final _textAController = TextEditingController(
    text: 'الْقُرْآنُ وَالْفُرْقَانُ وَالصَّلَاةُ وَالْمَلَكُوتُ',
  );
  final _textBController = TextEditingController(text: 'ܩܪܝܢܐ ܘܦܘܪܩܢܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ');
  SemiticLanguage _langA = SemiticLanguage.arabic;
  SemiticLanguage _langB = SemiticLanguage.syriac;
  bool _edgesExpanded = true;
  bool _chainsExpanded = false;
  bool _cognatesExpanded = false;
  bool _importExpanded = false;

  String _importKind = 'tuk';
  String _importStatus = '';

  (IntertextGraph, String, IntertextEdgeKind?, DatingStratum?)? _graphCacheKey;
  late IntertextGraph _cachedActiveGraph;
  late List<GuardrailFinding> _cachedGuardrails;
  late List<ReceptionChain> _cachedChains;

  (String, SemiticLanguage, String, SemiticLanguage)? _cognateCacheKey;
  late SemiticCognateAnalysis _cachedCognates;

  @override
  void dispose() {
    _refController.dispose();
    _importController.dispose();
    _textAController.dispose();
    _textBController.dispose();
    super.dispose();
  }

  void _ensureGraphCache() {
    final ref = _refController.text.trim();
    final key = (_graph, ref, _edgeFilter, _stratumFilter);
    if (_graphCacheKey == key) return;
    _graphCacheKey = key;
    var g = ref.isEmpty ? _graph : _graph.subgraphForQuran(ref, hops: 2);
    if (_edgeFilter != null || _stratumFilter != null) {
      final filteredEdges = [
        for (final e in g.edges)
          if ((_edgeFilter == null || e.kind == _edgeFilter) &&
              (_stratumFilter == null ||
                  g.nodes[e.sourceId]?.datingStratum == _stratumFilter ||
                  g.nodes[e.targetId]?.datingStratum == _stratumFilter))
            e,
      ];
      final usedIds = {
        for (final e in filteredEdges) ...[e.sourceId, e.targetId],
      };
      g = IntertextGraph(
        nodes: [
          for (final id in usedIds)
            if (g.nodes[id] != null) g.nodes[id]!,
        ],
        edges: filteredEdges,
      );
    }
    _cachedActiveGraph = g;
    _cachedGuardrails = g.auditGuardrails();
    _cachedChains = g.traceReceptionChains(maxDepth: 4);
  }

  SemiticCognateAnalysis _ensureCognates() {
    final key = (_textAController.text, _langA, _textBController.text, _langB);
    if (_cognateCacheKey != key) {
      _cognateCacheKey = key;
      _cachedCognates = alignSemiticCognates(key.$1, key.$2, key.$3, key.$4);
    }
    return _cachedCognates;
  }

  void _copyExport(String label, String content) {
    unawaited(Clipboard.setData(ClipboardData(text: content)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${tr('Copied')} $label (${trMessage('${content.length} chars')})')),
    );
  }

  IntertextGraph _parseIncoming(String raw, String kind) {
    if (kind == 'auto') {
      if (isCorpusCoranicumTukTei(raw)) {
        return parseCorpusCoranicumTukTei(raw).toIntertextGraph();
      }
      final trimmed = raw.trim();
      if (trimmed.startsWith('[') || trimmed.toLowerCase().contains('citation 1')) {
        return parseSefariaLinks(raw);
      }
      return parseBiblindexCsv(raw);
    }
    if (kind == 'tuk') return parseCorpusCoranicumTukTei(raw).toIntertextGraph();
    if (kind == 'sefaria') return parseSefariaLinks(raw);
    return parseBiblindexCsv(raw);
  }

  void _mergeImport() {
    final raw = _importController.text.trim();
    if (raw.isEmpty) return;
    try {
      final incoming = _parseIncoming(raw, _importKind);
      setState(() {
        _graph = _graph.merge(incoming);
        _importStatus = trMessage(
          'Merged ${incoming.nodes.length} nodes & ${incoming.edges.length} edges ($_importKind).',
        );
      });
    } on Object catch (e) {
      setState(() => _importStatus = trMessage('Import error: $e'));
    }
  }

  Future<void> _pickAndMergeFiles() async {
    try {
      final files = await openFiles(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Intertext files (TUK TEI XML, Sefaria CSV/JSON, BIBLINDEX CSV/TSV)',
            extensions: ['xml', 'tei', 'csv', 'tsv', 'json'],
          ),
        ],
      );
      if (files.isEmpty || !mounted) return;
      final inputs = <IntertextGraph>[];
      for (final file in files) {
        final content = await file.readAsString();
        inputs.add(_parseIncoming(content, 'auto'));
      }
      if (!mounted) return;
      setState(() {
        final previous = _graph;
        for (final input in inputs) {
          _graph = _graph.merge(input);
        }
        _importStatus = tr('Imported files {0} · Added nodes {1} · Added edges {2}', [
          files.length,
          _graph.nodes.length - previous.nodes.length,
          _graph.edges.length - previous.edges.length,
        ]);
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _importStatus = trMessage('Import error: $e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensureGraphCache();
    final active = _cachedActiveGraph;
    final guardrails = _cachedGuardrails;
    final chains = _cachedChains;
    final cognates = _ensureCognates();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Cross-Tradition Reception Workbench')),
        actions: [
          PopupMenuButton<String>(
            tooltip: tr('Export graph'),
            icon: const Icon(Icons.download_outlined),
            onSelected: (fmt) {
              switch (fmt) {
                case 'turtle':
                  _copyExport('RDF/Turtle', active.toTurtleRdf());
                case 'tei':
                  _copyExport('TEI <linkGrp>', active.toTeiLinkGrp());
                case 'graphml':
                  _copyExport('GraphML', active.toGraphMl());
                case 'dot':
                  _copyExport('Graphviz DOT', active.toDot());
                case 'markdown':
                  _copyExport('Markdown', active.toMarkdown());
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'markdown', child: Text(trMessage('Copy Markdown report'))),
              PopupMenuItem(value: 'turtle', child: Text(trMessage('Copy RDF/Turtle'))),
              PopupMenuItem(value: 'tei', child: Text(trMessage('Copy TEI <linkGrp>'))),
              PopupMenuItem(value: 'graphml', child: Text(trMessage('Copy GraphML'))),
              PopupMenuItem(value: 'dot', child: Text(trMessage('Copy Graphviz DOT'))),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverList.list(
              children: [
                Text(
                  trMessage(
                    'Nodes: ${active.nodes.length} · Typed edges: ${active.edges.length} · '
                    'Chains: ${chains.length} · Guardrail alerts: ${guardrails.length}',
                  ),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _refController,
                  decoration: InputDecoration(
                    labelText: tr('Filter by Quran verse (e.g. 112:1, 5:32, 18:10; empty = all)'),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _refController.clear();
                        setState(() {});
                      },
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: Text(tr('All relations')),
                      selected: _edgeFilter == null,
                      onSelected: (_) => setState(() => _edgeFilter = null),
                    ),
                    for (final kind in IntertextEdgeKind.values)
                      ChoiceChip(
                        label: Text(trMessage(kind.label)),
                        selected: _edgeFilter == kind,
                        onSelected: (_) => setState(() => _edgeFilter = kind),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: Text(tr('All strata')),
                      selected: _stratumFilter == null,
                      onSelected: (_) => setState(() => _stratumFilter = null),
                    ),
                    for (final stratum in DatingStratum.values)
                      ChoiceChip(
                        label: Text(trMessage(stratum.id)),
                        selected: _stratumFilter == stratum,
                        onSelected: (_) => setState(() => _stratumFilter = stratum),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (guardrails.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${tr('Methodological guardrails')} (${guardrails.length})',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final g in guardrails)
                            ListTile(
                              dense: true,
                              leading: Icon(
                                g.severity == GuardrailSeverity.critical
                                    ? Icons.warning_amber_rounded
                                    : Icons.info_outline,
                              ),
                              title: Text(
                                '${trMessage(g.kind.name)} · ${trMessage(g.severity.name)}',
                              ),
                              subtitle: Text(trMessage(g.message)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${tr('Typed intertextual edges')} (${active.edges.length})'),
                  trailing: Icon(_edgesExpanded ? Icons.expand_less : Icons.expand_more),
                  onTap: () => setState(() => _edgesExpanded = !_edgesExpanded),
                ),
              ],
            ),
          ),
          if (_edgesExpanded)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: active.edges.length,
                itemBuilder: (context, index) {
                  final edge = active.edges[index];
                  final src = active.nodes[edge.sourceId];
                  final dst = active.nodes[edge.targetId];
                  return ListTile(
                    dense: true,
                    title: Text('${src?.label ?? edge.sourceId} → ${dst?.label ?? edge.targetId}'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(edge.motif),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Chip(label: Text(trMessage(edge.kind.label))),
                            Chip(
                              label: Text(
                                trMessage('rarity ${edge.rarityScore.toStringAsFixed(2)}'),
                              ),
                            ),
                            if (src != null)
                              Chip(
                                label: Text(
                                  '${src.dateRangeLabel} · ${trMessage(src.datingStratum.id)}',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          if (chains.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${tr('Multi-hop reception chains')} (${chains.length})'),
                  trailing: Icon(_chainsExpanded ? Icons.expand_less : Icons.expand_more),
                  onTap: () => setState(() => _chainsExpanded = !_chainsExpanded),
                ),
              ),
            ),
            if (_chainsExpanded)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.builder(
                  itemCount: chains.length,
                  itemBuilder: (context, index) {
                    final c = chains[index];
                    return ListTile(
                      dense: true,
                      title: Text(c.nodeIds.map((id) => active.nodes[id]?.label ?? id).join(' → ')),
                      subtitle: Text(
                        '${trMessage('${c.edges.length} hops')} · '
                        '${c.edges.map((e) => trMessage(e.kind.label)).join(' → ')}',
                      ),
                    );
                  },
                ),
              ),
          ],
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Layer 2: Comparative Semitic Cognate Aligner')),
                subtitle: Text(
                  trMessage(
                    'Distinctive: ${cognates.distinctiveCount} · Common tropes: ${cognates.commonTropeCount} · '
                    'Parallelomania risk: ${cognates.parallelomaniaRisk}',
                  ),
                ),
                trailing: Icon(_cognatesExpanded ? Icons.expand_less : Icons.expand_more),
                onTap: () => setState(() => _cognatesExpanded = !_cognatesExpanded),
              ),
            ),
          ),
          if (_cognatesExpanded) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      DropdownButton<SemiticLanguage>(
                        value: _langA,
                        items: [
                          for (final l in SemiticLanguage.values)
                            DropdownMenuItem(value: l, child: Text(trMessage(l.label))),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _langA = v);
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _textAController,
                          decoration: InputDecoration(labelText: tr('Passage A')),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      DropdownButton<SemiticLanguage>(
                        value: _langB,
                        items: [
                          for (final l in SemiticLanguage.values)
                            DropdownMenuItem(value: l, child: Text(trMessage(l.label))),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _langB = v);
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _textBController,
                          decoration: InputDecoration(labelText: tr('Passage B')),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      trMessage(cognates.caution),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: cognates.matches.length,
                itemBuilder: (context, index) {
                  final m = cognates.matches[index];
                  return ListTile(
                    dense: true,
                    title: Text('${m.wordA} ↔ ${m.wordB} [${m.skeleton}]'),
                    subtitle: Text(m.lexiconEntry?.phonologicalNote ?? trMessage(m.matchKind)),
                    trailing: Text('w=${m.rarityWeight.toStringAsFixed(2)}'),
                  );
                },
              ),
            ),
          ],
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList.list(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Import local TUK TEI / Sefaria / BIBLINDEX links')),
                  trailing: Icon(_importExpanded ? Icons.expand_less : Icons.expand_more),
                  onTap: () => setState(() => _importExpanded = !_importExpanded),
                ),
                if (_importExpanded) ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Corpus Coranicum TUK TEI'),
                        selected: _importKind == 'tuk',
                        onSelected: (_) => setState(() => _importKind = 'tuk'),
                      ),
                      ChoiceChip(
                        label: const Text('Sefaria CSV / JSON'),
                        selected: _importKind == 'sefaria',
                        onSelected: (_) => setState(() => _importKind = 'sefaria'),
                      ),
                      ChoiceChip(
                        label: const Text('BIBLINDEX CSV'),
                        selected: _importKind == 'biblindex',
                        onSelected: (_) => setState(() => _importKind = 'biblindex'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _importController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: tr('Paste TEI-XML, CSV, or JSON payload'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _mergeImport,
                        icon: const Icon(Icons.merge_type),
                        label: Text(tr('Merge into live graph')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => unawaited(_pickAndMergeFiles()),
                        icon: const Icon(Icons.folder_open),
                        label: Text(tr('Open TUK / Sefaria / BIBLINDEX files…')),
                      ),
                      if (_importStatus.isNotEmpty) Text(_importStatus),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
