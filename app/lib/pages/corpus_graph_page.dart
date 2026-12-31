import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

/// Interactive Corpus Graph Schema, Structural Query & Auto-Documentation view
/// (`GRAPH-08`, surfacing `GRAPH-04`, `GRAPH-06`, and `GRAPH-07`).
class CorpusGraphPage extends StatefulWidget {
  const CorpusGraphPage({super.key, required this.pack, this.doc, this.onOpenRef});

  final Pack pack;

  /// Optional precomputed [CorpusDoc] (e.g. with opt-in LLM explanations).
  final CorpusDoc? doc;

  /// Optional callback invoked when the user taps a hit's passage reference.
  final void Function(String ref)? onOpenRef;

  @override
  State<CorpusGraphPage> createState() => _CorpusGraphPageState();
}

class _CorpusGraphPageState extends State<CorpusGraphPage> {
  late final CorpusGraph _graph;
  late final CorpusProfile _profile;
  late final TextEditingController _queryController;

  List<GraphMatch> _matches = const [];
  int? _totalCount;
  String? _queryError;
  int? _inspectedNode;

  @override
  void initState() {
    super.initState();
    _graph = CorpusGraph.of(widget.pack);
    _profile = widget.doc?.profile ?? CorpusProfile.of(widget.pack);
    final initialQuery = _profile.recipes.isNotEmpty
        ? _profile.recipes.first.query
        : (_graph.nodeTypes.length > 1 ? _graph.nodeTypes[1] : _graph.slotType);
    _queryController = TextEditingController(text: initialQuery);
    _runQuery();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _runQuery() {
    final text = _queryController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _matches = const [];
        _totalCount = 0;
        _queryError = null;
      });
      return;
    }
    try {
      final q = GraphQuery.parse(text);
      q.validate(_graph);
      final hits = q.run(_graph, limit: 100).toList();
      final total = hits.length < 100 ? hits.length : q.count(_graph);
      setState(() {
        _matches = hits;
        _totalCount = total;
        _queryError = null;
        _inspectedNode = hits.isNotEmpty ? hits.first.nodes.first : null;
      });
    } on Object catch (e) {
      setState(() {
        _matches = const [];
        _totalCount = null;
        _queryError = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.pack.info.title} — Schema & Graph'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Schema & Features'),
              Tab(text: 'Structural Query'),
              Tab(text: 'Corpus Docs'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildSchemaTab(context),
            _buildQueryTab(context),
            _buildDocsTab(context, doc),
          ],
        ),
      ),
    );
  }

  Widget _buildSchemaTab(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_profile.info.title} (${_profile.info.id})', style: textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  '${_profile.isNativeGraph ? 'Native FOLIO1 corpus graph' : 'Projected FOLIO1 pack'} · '
                  '${_profile.slotCount} ${_profile.slotType} slots · '
                  '${_profile.nodeCount} nodes · ${_profile.passageCount} passages',
                ),
                const SizedBox(height: 4),
                Text(
                  'Licence: ${_profile.info.licence.id} · ${_profile.info.attribution}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Node types (otype)', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final t in _profile.nodeTypes)
          ListTile(
            dense: true,
            title: Text(t.type),
            subtitle: Text(
              '${t.count} nodes · slots min ${t.minSlots} / med ${t.medianSlots} / max ${t.maxSlots}'
              '${t.discontinuousCount > 0 ? ' · ${t.discontinuousCount} discontinuous' : ''}',
            ),
          ),
        if (_profile.hierarchy.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Hierarchy & overlapping spans', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final h in _profile.hierarchy)
            ListTile(
              dense: true,
              title: Text('${h.typeA} ↔ ${h.typeB}: ${h.relation}'),
              subtitle: Text(
                'A nests B: ${h.nestedAB} · B nests A: ${h.nestedBA} · crossing: ${h.crossingCount}',
              ),
            ),
        ],
        const SizedBox(height: 16),
        Text('Features (${_profile.features.length})', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final f in _profile.features)
          ExpansionTile(
            title: Text('${f.name} (${f.kind}, ${f.valueType})'),
            subtitle: Text(
              '${f.populatedCount} populated · ${f.distinctCount} distinct'
              '${f.description.isEmpty ? '' : ' · ${f.description}'}',
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final v in f.topValues.take(12))
                      Chip(
                        label: Text(
                          v.gloss == null
                              ? '${v.value} (${v.count})'
                              : '${v.value} · ${v.gloss} (${v.count})',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        if (_profile.edges.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Edge features (${_profile.edges.length})', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final e in _profile.edges)
            ListTile(
              dense: true,
              title: Text('${e.name} (${e.populatedCount} edges)'),
              subtitle: Text(e.topValues.take(6).map((v) => '${v.value} (${v.count})').join(', ')),
            ),
        ],
      ],
    );
  }

  Widget _buildQueryTab(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final recipes = widget.doc?.verifiedRecipes ?? _profile.recipes;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (recipes.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final r in recipes)
                ActionChip(
                  label: Text('${r.title} (${r.hitCount ?? 0})'),
                  onPressed: () {
                    _queryController.text = r.query;
                    _runQuery();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _queryController,
          maxLines: 5,
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(
            labelText: 'Structural GraphQuery template',
            hintText: 'clause typ=WayX\n  word pos=verb',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.icon(
              onPressed: _runQuery,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run query'),
            ),
            const SizedBox(width: 12),
            if (_totalCount != null) Text('$_totalCount matches', style: textTheme.titleSmall),
          ],
        ),
        if (_queryError case final err?) ...[
          const SizedBox(height: 8),
          Text(err, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 12),
        if (_inspectedNode case final nodeId?) _buildNodeInspector(context, nodeId),
        const SizedBox(height: 12),
        for (final m in _matches.take(50))
          Card(
            child: ListTile(
              title: Text(
                [for (final n in m.nodes) '${_graph.nodeType(n)}#$n "${_graph.textOf(n)}"']
                    .join('  →  '),
              ),
              subtitle: Text(
                _graph.passageRefOf(m.nodes.first) ?? 'slot ${_graph.firstSlot(m.nodes.first)}',
              ),
              onTap: () => setState(() => _inspectedNode = m.nodes.first),
              trailing: widget.onOpenRef != null && _graph.passageRefOf(m.nodes.first) != null
                  ? IconButton(
                      icon: const Icon(Icons.open_in_new),
                      tooltip: 'Open passage',
                      onPressed: () => widget.onOpenRef!(_graph.passageRefOf(m.nodes.first)!),
                    )
                  : null,
            ),
          ),
      ],
    );
  }

  Widget _buildNodeInspector(BuildContext context, int node) {
    final features = _graph.nodeFeaturesOf(node);
    final up = _graph.levUp(node).take(12).toList();
    final outs = _graph.allEdgesOut(node);
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Node #$node · ${_graph.nodeType(node)} '
              '(slots ${_graph.firstSlot(node)}..${_graph.lastSlot(node)}'
              '${_graph.isDiscontinuous(node) ? ', discontinuous' : ''})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            SelectableText(_graph.textOf(node)),
            if (features.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final e in features.entries) Chip(label: Text('${e.key}=${e.value}')),
                ],
              ),
            ],
            if (up.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Enclosing (levUp): ${up.map((u) => '${_graph.nodeType(u)}#$u').join(', ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (outs.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Edges out: ${outs.entries.map((e) => '${e.key}→${e.value.map((x) => '#${x.to}').join(',')}').join(' · ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDocsTab(BuildContext context, CorpusDoc? doc) {
    final markdown = doc?.toMarkdown() ?? _profile.toMarkdown();
    final aiGenerated = doc?.aiGenerated ?? false;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Chip(label: Text(aiGenerated ? aiUnreviewedProvenance : 'Measured offline schema')),
            const Spacer(),
            TextButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: markdown)),
              icon: const Icon(Icons.copy),
              label: const Text('Copy Markdown'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SelectableText(markdown, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      ],
    );
  }
}
