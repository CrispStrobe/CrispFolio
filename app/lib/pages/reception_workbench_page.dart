import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart' show tr;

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
  final _textBController = TextEditingController(
    text: 'ܩܪܝܢܐ ܘܦܘܪܩܢܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ',
  );
  SemiticLanguage _langA = SemiticLanguage.arabic;
  SemiticLanguage _langB = SemiticLanguage.syriac;
  String _importKind = 'tuk';
  String _importStatus = '';

  @override
  void dispose() {
    _refController.dispose();
    _importController.dispose();
    _textAController.dispose();
    _textBController.dispose();
    super.dispose();
  }

  IntertextGraph get _activeGraph {
    final ref = _refController.text.trim();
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
        nodes: [for (final id in usedIds) if (g.nodes[id] != null) g.nodes[id]!],
        edges: filteredEdges,
      );
    }
    return g;
  }

  void _copyExport(String label, String content) {
    unawaited(Clipboard.setData(ClipboardData(text: content)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${tr('Copied')} $label (${content.length} chars)')),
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
        _importStatus =
            'Merged ${incoming.nodes.length} nodes & ${incoming.edges.length} edges ($_importKind).';
      });
    } on Object catch (e) {
      setState(() => _importStatus = 'Import error: $e');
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
      var totalNodes = 0;
      var totalEdges = 0;
      var merged = _graph;
      for (final file in files) {
        final content = await file.readAsString();
        final incoming = _parseIncoming(content, 'auto');
        merged = merged.merge(incoming);
        totalNodes += incoming.nodes.length;
        totalEdges += incoming.edges.length;
      }
      if (!mounted) return;
      setState(() {
        _graph = merged;
        _importStatus =
            'Merged ${files.length} file(s): +$totalNodes nodes & +$totalEdges edges.';
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _importStatus = 'File import error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeGraph;
    final guardrails = active.auditGuardrails();
    final chains = active.traceReceptionChains(maxDepth: 4);
    final cognates = alignSemiticCognates(
      _textAController.text,
      _langA,
      _textBController.text,
      _langB,
    );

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
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'markdown', child: Text('Copy Markdown report')),
              PopupMenuItem(value: 'turtle', child: Text('Copy RDF/Turtle')),
              PopupMenuItem(value: 'tei', child: Text('Copy TEI <linkGrp>')),
              PopupMenuItem(value: 'graphml', child: Text('Copy GraphML')),
              PopupMenuItem(value: 'dot', child: Text('Copy Graphviz DOT')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Nodes: ${active.nodes.length} · Typed edges: ${active.edges.length} · '
            'Chains: ${chains.length} · Guardrail alerts: ${guardrails.length}',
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
                  label: Text(kind.label),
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
                  label: Text(stratum.id),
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
                        title: Text('${g.kind.name} · ${g.severity.name}'),
                        subtitle: Text(g.message),
                      ),
                  ],
                ),
              ),
            ),
          ExpansionTile(
            initiallyExpanded: true,
            tilePadding: EdgeInsets.zero,
            title: Text('${tr('Typed intertextual edges')} (${active.edges.length})'),
            children: [
              for (final edge in active.edges)
                Builder(
                  builder: (context) {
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
                              Chip(label: Text(edge.kind.label)),
                              Chip(label: Text('rarity ${edge.rarityScore.toStringAsFixed(2)}')),
                              if (src != null)
                                Chip(label: Text('${src.dateRangeLabel} · ${src.datingStratum.id}')),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
          if (chains.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${tr('Multi-hop reception chains')} (${chains.length})'),
              children: [
                for (final c in chains)
                  ListTile(
                    dense: true,
                    title: Text(
                      c.nodeIds.map((id) => active.nodes[id]?.label ?? id).join(' → '),
                    ),
                    subtitle: Text('${c.edges.length} hops · ${c.edges.map((e) => e.kind.id).join(' → ')}'),
                  ),
              ],
            ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('Layer 2: Comparative Semitic Cognate Aligner')),
            subtitle: Text(
              'Distinctive: ${cognates.distinctiveCount} · Common tropes: ${cognates.commonTropeCount} · '
              'Parallelomania risk: ${cognates.parallelomaniaRisk}',
            ),
            children: [
              Row(
                children: [
                  DropdownButton<SemiticLanguage>(
                    value: _langA,
                    items: [
                      for (final l in SemiticLanguage.values)
                        DropdownMenuItem(value: l, child: Text(l.label)),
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
                        DropdownMenuItem(value: l, child: Text(l.label)),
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
                child: Text(cognates.caution, style: Theme.of(context).textTheme.bodySmall),
              ),
              for (final m in cognates.matches)
                ListTile(
                  dense: true,
                  title: Text('${m.wordA} ↔ ${m.wordB} [${m.skeleton}]'),
                  subtitle: Text(m.lexiconEntry?.phonologicalNote ?? m.matchKind),
                  trailing: Text('w=${m.rarityWeight.toStringAsFixed(2)}'),
                ),
            ],
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('Import local TUK TEI / Sefaria / BIBLINDEX links')),
            children: [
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
          ),
        ],
      ),
    );
  }
}
