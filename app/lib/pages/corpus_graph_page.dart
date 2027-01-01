import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart' show explain;
import '../words/words.dart';

/// Interactive Corpus Graph Schema, Structural Query & Auto-Documentation view
/// (`GRAPH-08`, surfacing `GRAPH-04`, `GRAPH-06`, and `GRAPH-07`).
class CorpusGraphPage extends StatefulWidget {
  const CorpusGraphPage({
    super.key,
    required this.pack,
    this.overlays = const [],
    this.library,
    this.forStore = storeBuild,
    this.doc,
    this.service,
    this.llmCall,
    this.initialRef,
    this.onOpenRef,
  });

  final Pack pack;
  final bool forStore;
  final GraphOverlayLibrary? library;

  /// Optional stand-off `.folio-layer` overlays attached to [pack].
  final List<GraphOverlay> overlays;

  /// Optional precomputed [CorpusDoc] (e.g. with opt-in LLM explanations).
  final CorpusDoc? doc;

  /// Optional configured AI service for opt-in Doc4CF enrichment (`GRAPH-07`).
  final TranslationService? service;

  /// Optional injectable LLM callback (primarily for offline/deterministic tests).
  final CorpusDocLlmCall? llmCall;

  /// Optional passage reference (e.g. `GEN.1.1`) to focus in the node inspector
  /// immediately on open.
  final String? initialRef;

  /// Optional callback invoked when the user taps a hit's passage reference.
  final void Function(String ref)? onOpenRef;

  @override
  State<CorpusGraphPage> createState() => _CorpusGraphPageState();
}

class _CorpusGraphPageState extends State<CorpusGraphPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late CorpusGraph _graph;
  late CorpusProfile _profile;
  CorpusDoc? _doc;
  bool _busy = false;
  bool _generatingDoc = false;
  List<GraphOverlay> _stored = const [];
  late final TextEditingController _queryController;

  GraphQuery? _parsedQuery;
  List<GraphMatch> _matches = const [];
  int? _totalCount;
  String? _queryError;
  int? _inspectedNode;
  String? _focusedRef;
  List<int> _focusedRefNodes = const [];
  String? _groupBy;
  String? _crossBy;
  int _groupAtom = 0;
  int _crossAtom = 0;
  String? _textFormat;
  final _columns = <String>{};
  GraphAggregation? _aggregation;

  List<GraphOverlay> get _activeOverlays => widget.library != null
      ? _stored
      : widget.overlays
            .where(
              (layer) => !widget.forStore || layer.info.licence.availableInCorpus(forStore: true),
            )
            .toList();

  bool get _aiForbidden =>
      forbidsAiDocumentation(widget.pack.info) ||
      _activeOverlays.any((o) => forbidsAiDocumentation(o.info));

  bool get _canEnrichDoc =>
      !_aiForbidden &&
      (widget.llmCall != null || (widget.service != null && widget.service!.missing == null));

  @override
  void initState() {
    super.initState();
    final initial = widget.overlays
        .where((layer) => !widget.forStore || layer.info.licence.availableInCorpus(forStore: true))
        .toList();
    _doc = widget.doc;
    _graph = CorpusGraph.of(widget.pack, overlays: initial);
    _profile =
        (widget.forStore ? null : widget.doc?.profile) ??
        CorpusProfile.of(widget.pack, overlays: initial);
    final ref = widget.initialRef?.trim();
    if (ref != null && ref.isNotEmpty) {
      final nodes = _graph.nodesAtRef(ref);
      if (nodes.isNotEmpty) {
        _focusedRef = ref;
        _focusedRefNodes = nodes;
        _inspectedNode = nodes.first;
      }
    }
    _tabs = TabController(
      length: 3,
      initialIndex: _focusedRefNodes.isNotEmpty ? 1 : 0,
      vsync: this,
    );
    final initialQuery = _profile.recipes.isNotEmpty
        ? _profile.recipes.first.query
        : (_graph.nodeTypes.length > 1 ? _graph.nodeTypes[1] : _graph.slotType);
    _queryController = TextEditingController(text: initialQuery);
    _runQuery(preserveInspectedNode: _focusedRefNodes.isNotEmpty);
    if (widget.library != null) _changeLayers();
  }

  Future<void> _generateAiDoc() async {
    if (_generatingDoc || !_canEnrichDoc) return;
    setState(() => _generatingDoc = true);
    try {
      final generated = await generateCorpusDoc(
        widget.pack,
        overlays: _activeOverlays,
        service: widget.service,
        llmCall: widget.llmCall,
      );
      if (!mounted) return;
      setState(() {
        _doc = generated;
        _profile = generated.profile;
      });
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(explain(error))));
      }
    } finally {
      if (mounted) setState(() => _generatingDoc = false);
    }
  }

  Future<void> _changeLayers({bool attach = false, PackInfo? remove}) async {
    final library = widget.library!;
    final id = widget.pack.info.id;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (attach) {
        final file = await openFile();
        if (file == null || !mounted) return;
        final bytes = await file.readAsBytes();
        checkOverlayAnchor(widget.pack, GraphOverlay.open(bytes));
        await attachGraphOverlay(library, bytes, expectedText: id, forStore: widget.forStore);
      } else if (remove != null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr('Detach {0}?', [remove.title])),
            content: Text('${remove.licence.id} · ${remove.attribution}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Remove'))),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await library.deleteOverlay(id, remove.id);
      }
      final layers = await overlaysFor(library, id, forStore: widget.forStore);
      if (!mounted) return;
      _stored = layers;
      if (layers.isEmpty && !attach && remove == null) return;
      for (final layer in layers) {
        checkOverlayAnchor(widget.pack, layer);
      }
      final graph = CorpusGraph.of(widget.pack, overlays: layers);
      final profile = CorpusProfile.of(widget.pack, overlays: layers);
      _graph = graph;
      _profile = profile;
      _doc = null;
      _groupBy = null;
      _crossBy = null;
      _groupAtom = 0;
      _crossAtom = 0;
      _columns.retainAll(graph.nodeFeatureNames);
      if (_textFormat != null && !graph.textFormats.containsKey(_textFormat)) {
        _textFormat = null;
      }
      if (_focusedRef case final ref?) {
        _focusedRefNodes = graph.nodesAtRef(ref);
        _inspectedNode = _focusedRefNodes.isNotEmpty ? _focusedRefNodes.first : null;
      } else {
        _inspectedNode = null;
      }
      _runQuery(preserveInspectedNode: _focusedRefNodes.isNotEmpty);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(explain(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _queryController.dispose();
    super.dispose();
  }

  GraphAggregation? _computeAggregation(GraphQuery? q) {
    if (q == null || _groupBy == null) return null;
    final maxIdx = q.atomCount - 1;
    final gIdx = _groupAtom.clamp(0, maxIdx);
    final cIdx = _crossBy == null ? null : _crossAtom.clamp(0, maxIdx);
    return q.aggregate(
      _graph,
      groupBy: _groupBy!,
      crossBy: _crossBy,
      nodeIndex: gIdx,
      crossNodeIndex: cIdx,
    );
  }

  void _runQuery({bool preserveInspectedNode = false}) {
    final text = _queryController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _parsedQuery = null;
        _matches = const [];
        _totalCount = 0;
        _queryError = null;
        _aggregation = null;
      });
      return;
    }
    try {
      final q = GraphQuery.parse(text);
      q.validate(_graph);
      final hits = q.run(_graph, limit: 100).toList();
      final total = hits.length < 100 ? hits.length : q.count(_graph);
      final maxIdx = q.atomCount - 1;
      _groupAtom = _groupAtom.clamp(0, maxIdx);
      _crossAtom = _crossAtom.clamp(0, maxIdx);
      final agg = _computeAggregation(q);
      setState(() {
        _parsedQuery = q;
        _matches = hits;
        _totalCount = total;
        _queryError = null;
        if (!preserveInspectedNode || _inspectedNode == null) {
          _inspectedNode = hits.isNotEmpty ? hits.first.nodes.first : null;
        }
        _aggregation = agg;
      });
    } on Object catch (e) {
      setState(() {
        _parsedQuery = null;
        _matches = const [];
        _totalCount = null;
        _queryError = '$e';
        _aggregation = null;
      });
    }
  }

  void _setGroupBy(String? groupBy) {
    setState(() {
      _groupBy = groupBy;
      if (groupBy == null) _crossBy = null;
      _aggregation = _computeAggregation(_parsedQuery);
    });
  }

  void _setCrossBy(String? crossBy) {
    setState(() {
      final wasNull = _crossBy == null;
      _crossBy = crossBy;
      if (crossBy != null &&
          wasNull &&
          (_parsedQuery?.atomCount ?? 1) > 1 &&
          _crossAtom == _groupAtom) {
        _crossAtom = _groupAtom == 0 ? 1 : 0;
      }
      _aggregation = _computeAggregation(_parsedQuery);
    });
  }

  void _queryFeatureValue(FeatureProfile f, String value) {
    final targetType = f.kind == 'token_layer' ? _graph.slotType : '*';
    final quoted =
        RegExp(
          r'[\s"'
          "'"
          r']',
        ).hasMatch(value)
        ? '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"'
        : value;
    _queryController.text = '$targetType ${f.name}=$quoted';
    _runQuery();
    _tabs.animateTo(1);
  }

  void _queryEdge(FeatureProfile e) {
    _queryController.text = 'a:*\nb:*\na -${e.name}> b';
    _runQuery();
    _tabs.animateTo(1);
  }

  String _matchesTsv() {
    final features = _columns.toList();
    Json source(PackInfo info) => {
      'id': info.id,
      'licence': info.licence.id,
      'attribution': info.attribution,
    };
    return formatGraphMatchesTsv({
      'source': source(widget.pack.info),
      'overlays': [for (final overlay in _activeOverlays) source(overlay.info)],
      'features': features,
      'matches': [
        for (final match in _matches) match.toJson(_graph, fmt: _textFormat, features: features),
      ],
    });
  }

  String _aggregationDelimited(GraphAggregation agg, {required bool csv}) {
    Json source(PackInfo info) => {
      'id': info.id,
      'licence': info.licence.id,
      'attribution': info.attribution,
    };
    return formatGraphAggregationDelimited({
      'source': source(widget.pack.info),
      if (_activeOverlays.isNotEmpty)
        'overlays': [for (final overlay in _activeOverlays) source(overlay.info)],
      ...agg.toJson(),
    }, csv: csv);
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.pack.info.title} — Schema & Graph'),
        actions: [
          if (widget.library != null)
            IconButton(
              tooltip: tr('Attach annotation layer (.folio-layer)'),
              icon: const Icon(Icons.attach_file),
              onPressed: _busy ? null : () => _changeLayers(attach: true),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Schema & Features'),
            Tab(text: 'Structural Query'),
            Tab(text: 'Corpus Docs'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [_buildSchemaTab(context), _buildQueryTab(context), _buildDocsTab(context, doc)],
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
                if (widget.library != null)
                  for (final layer in _stored)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(layer.info.title),
                      subtitle: Text('${layer.info.licence.id} · ${layer.info.attribution}'),
                      trailing: IconButton(
                        tooltip: tr('Remove {0}', [layer.info.title]),
                        icon: const Icon(Icons.link_off),
                        onPressed: _busy ? null : () => _changeLayers(remove: layer.info),
                      ),
                    )
                else if (_profile.overlays.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final o in _profile.overlays)
                        Chip(label: Text('Overlay: ${o.title} [${o.licence.id}]')),
                    ],
                  ),
                ],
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
        if (_graph.textFormats.length > 1) ...[
          const SizedBox(height: 16),
          Text('Text formats (otext)', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final entry in _graph.textFormats.entries)
                ChoiceChip(
                  label: Text(entry.key),
                  tooltip: entry.value,
                  selected: _textFormat == entry.key,
                  onSelected: (selected) =>
                      setState(() => _textFormat = selected ? entry.key : null),
                ),
            ],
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
                      ActionChip(
                        label: Text(
                          v.gloss == null
                              ? '${v.value} (${v.count})'
                              : '${v.value} · ${v.gloss} (${v.count})',
                        ),
                        tooltip: 'Query ${f.name}=${v.value}',
                        onPressed: () => _queryFeatureValue(f, v.value),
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
              trailing: const Icon(Icons.search, size: 18),
              onTap: () => _queryEdge(e),
            ),
        ],
      ],
    );
  }

  Widget _buildQueryTab(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final seenQueries = {for (final r in _profile.recipes) r.query};
    final aiRecipes = (_doc?.verifiedRecipes ?? const <VerifiedQueryRecipe>[])
        .where((r) => r.verified && seenQueries.add(r.query))
        .toList();
    final recipes = [..._profile.recipes, ...aiRecipes];
    final groupChoices = <String>['@section', '@ref', '@type', ..._graph.nodeFeatureNames];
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
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _runQuery,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run query'),
            ),
            if (_totalCount != null) Text('$_totalCount matches', style: textTheme.titleSmall),
            if (_matches.isNotEmpty)
              TextButton.icon(
                onPressed: () => Clipboard.setData(ClipboardData(text: _matchesTsv())),
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Copy TSV'),
              ),
            if (_graph.nodeFeatureNames.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: tr('Result columns'),
                icon: const Icon(Icons.view_column_outlined),
                onSelected: (name) => setState(() {
                  if (!_columns.add(name)) _columns.remove(name);
                }),
                itemBuilder: (_) => [
                  for (final feature in _graph.nodeFeatureNames)
                    CheckedPopupMenuItem(
                      value: feature,
                      checked: _columns.contains(feature),
                      child: Text(feature),
                    ),
                ],
              ),
            for (final name in _columns)
              InputChip(label: Text(name), onDeleted: () => setState(() => _columns.remove(name))),
            if (_parsedQuery != null)
              DropdownButton<String?>(
                value: _groupBy,
                hint: const Text('Group by…'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('No grouping')),
                  for (final gName in groupChoices)
                    DropdownMenuItem<String?>(value: gName, child: Text('Group: $gName')),
                ],
                onChanged: _setGroupBy,
              ),
            if (_parsedQuery != null && _groupBy != null && _parsedQuery!.atomCount > 1)
              DropdownButton<int>(
                value: _groupAtom.clamp(0, _parsedQuery!.atomCount - 1),
                items: [
                  for (var i = 0; i < _parsedQuery!.atomCount; i++)
                    DropdownMenuItem<int>(value: i, child: Text('Group atom #${i + 1}')),
                ],
                onChanged: (idx) {
                  if (idx == null) return;
                  setState(() {
                    _groupAtom = idx;
                    _aggregation = _computeAggregation(_parsedQuery);
                  });
                },
              ),
            if (_parsedQuery != null && _groupBy != null)
              DropdownButton<String?>(
                value: _crossBy,
                hint: const Text('Cross by…'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('No cross-tab')),
                  for (final cName in groupChoices)
                    DropdownMenuItem<String?>(value: cName, child: Text('Cross: $cName')),
                ],
                onChanged: _setCrossBy,
              ),
            if (_parsedQuery != null && _crossBy != null && _parsedQuery!.atomCount > 1)
              DropdownButton<int>(
                value: _crossAtom.clamp(0, _parsedQuery!.atomCount - 1),
                items: [
                  for (var i = 0; i < _parsedQuery!.atomCount; i++)
                    DropdownMenuItem<int>(value: i, child: Text('Cross atom #${i + 1}')),
                ],
                onChanged: (idx) {
                  if (idx == null) return;
                  setState(() {
                    _crossAtom = idx;
                    _aggregation = _computeAggregation(_parsedQuery);
                  });
                },
              ),
            if (_graph.textFormats.length > 1)
              DropdownButton<String?>(
                value: _textFormat,
                hint: const Text('Format…'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Format: default')),
                  for (final fmtName in _graph.textFormats.keys)
                    DropdownMenuItem<String?>(value: fmtName, child: Text('Format: $fmtName')),
                ],
                onChanged: (value) => setState(() => _textFormat = value),
              ),
          ],
        ),
        if (_queryError case final err?) ...[
          const SizedBox(height: 8),
          Text(err, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        if (_aggregation case final agg?) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Aggregation by ${agg.groupBy}'
                        '${agg.crossBy == null ? '' : ' × ${agg.crossBy}'} '
                        '(${agg.totalMatches} matches)',
                        style: textTheme.titleSmall,
                      ),
                      TextButton.icon(
                        onPressed: () => Clipboard.setData(
                          ClipboardData(text: _aggregationDelimited(agg, csv: false)),
                        ),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy counts TSV'),
                      ),
                      TextButton.icon(
                        onPressed: () => Clipboard.setData(
                          ClipboardData(text: _aggregationDelimited(agg, csv: true)),
                        ),
                        icon: const Icon(Icons.grid_on, size: 18),
                        label: const Text('Copy counts CSV'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (agg.crossBy != null && agg.matrix != null)
                    _buildAggregationMatrix(agg)
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final e in agg.counts.entries.take(20))
                          Chip(label: Text('${e.key}: ${e.value}')),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
        if (_focusedRef case final ref? when _focusedRefNodes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            key: const ValueKey('focused-passage-card'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Passage $ref (${_focusedRefNodes.length} nodes)',
                          style: textTheme.titleSmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Clear passage focus',
                        icon: const Icon(Icons.close, size: 18),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _focusedRef = null;
                          _focusedRefNodes = const [];
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final n in _focusedRefNodes.take(24))
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: Text('${_graph.nodeType(n)}#$n'),
                          selected: _inspectedNode == n,
                          onSelected: (_) => setState(() => _inspectedNode = n),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (_inspectedNode case final nodeId?) _buildNodeInspector(context, nodeId),
        const SizedBox(height: 12),
        for (final m in _matches.take(50))
          Card(
            child: ListTile(
              title: Text(
                [
                  for (final n in m.nodes)
                    [
                      '${_graph.nodeType(n)}#$n "${_graph.formatText(n, fmt: _textFormat)}"',
                      for (final name in _columns)
                        if (_graph.featureValue(name, n) case final value?) '$name=$value',
                    ].join(' · '),
                ].join('  →  '),
              ),
              subtitle: m.nodes.length == 1
                  ? Text(
                      _graph.passageRefOf(m.nodes.first) ??
                          'slot ${_graph.firstSlot(m.nodes.first)}',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _graph.passageRefOf(m.nodes.first) ??
                              'slot ${_graph.firstSlot(m.nodes.first)}',
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final n in m.nodes)
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                label: Text('${_graph.nodeType(n)}#$n'),
                                onPressed: () => setState(() => _inspectedNode = n),
                              ),
                          ],
                        ),
                      ],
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

  Widget _buildAggregationMatrix(GraphAggregation agg) {
    final matrix = agg.matrix!;
    final colTotals = <String, int>{};
    for (final row in matrix.values) {
      for (final e in row.entries) {
        colTotals[e.key] = (colTotals[e.key] ?? 0) + e.value;
      }
    }
    final cols = colTotals.keys.toList()
      ..sort((a, b) {
        final cmp = (colTotals[b] ?? 0).compareTo(colTotals[a] ?? 0);
        return cmp != 0 ? cmp : a.compareTo(b);
      });
    final shownCols = cols.take(10).toList();
    final sortedRows = agg.counts.entries.toList()
      ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 36,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 40,
        columns: [
          DataColumn(label: Text('${agg.groupBy} \\ ${agg.crossBy}')),
          for (final c in shownCols) DataColumn(numeric: true, label: Text(c)),
          const DataColumn(numeric: true, label: Text('Total')),
        ],
        rows: [
          for (final entry in sortedRows.take(15))
            DataRow(
              cells: [
                DataCell(Text(entry.key)),
                for (final c in shownCols) DataCell(Text('${matrix[entry.key]?[c] ?? 0}')),
                DataCell(Text('${entry.value}')),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildNodeInspector(BuildContext context, int node) {
    final type = _graph.nodeType(node);
    final prevNode = _graph.prevNodes(node, limit: 1).firstOrNull;
    final nextNode = _graph.nextNodes(node, limit: 1).firstOrNull;
    final features = _graph.nodeFeaturesOf(node);
    final up = _graph.levUp(node).take(12).toList();
    final down = _graph.levDown(node).take(12).toList();
    final outs = _graph.allEdgesOut(node);
    final ins = _graph.allEdgesIn(node);
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Node #$node · $type '
                    '(slots ${_graph.firstSlot(node)}..${_graph.lastSlot(node)}'
                    '${_graph.isDiscontinuous(node) ? ', discontinuous' : ''})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Previous $type',
                  icon: const Icon(Icons.chevron_left),
                  visualDensity: VisualDensity.compact,
                  onPressed: prevNode == null
                      ? null
                      : () => setState(() => _inspectedNode = prevNode),
                ),
                IconButton(
                  tooltip: 'Next $type',
                  icon: const Icon(Icons.chevron_right),
                  visualDensity: VisualDensity.compact,
                  onPressed: nextNode == null
                      ? null
                      : () => setState(() => _inspectedNode = nextNode),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SelectableText(_graph.formatText(node, fmt: _textFormat)),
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
              const SizedBox(height: 8),
              Text('Enclosing (levUp):', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final u in up)
                    ActionChip(
                      label: Text('${_graph.nodeType(u)}#$u'),
                      onPressed: () => setState(() => _inspectedNode = u),
                    ),
                ],
              ),
            ],
            if (down.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Embedded (levDown):', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final d in down)
                    ActionChip(
                      label: Text('${_graph.nodeType(d)}#$d'),
                      onPressed: () => setState(() => _inspectedNode = d),
                    ),
                ],
              ),
            ],
            if (outs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Edges out:', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final entry in outs.entries)
                    for (final edge in entry.value.take(8))
                      ActionChip(
                        label: Text(
                          '${entry.key}${edge.value == null ? '' : '[${edge.value}]'} → '
                          '${_graph.nodeType(edge.to)}#${edge.to}',
                        ),
                        onPressed: () => setState(() => _inspectedNode = edge.to),
                      ),
                ],
              ),
            ],
            if (ins.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Edges in:', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final entry in ins.entries)
                    for (final edge in entry.value.take(8))
                      ActionChip(
                        label: Text(
                          '${_graph.nodeType(edge.from)}#${edge.from} → '
                          '${entry.key}${edge.value == null ? '' : '[${edge.value}]'}',
                        ),
                        onPressed: () => setState(() => _inspectedNode = edge.from),
                      ),
                ],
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
    final aiForbidden = _aiForbidden;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(label: Text(aiGenerated ? aiUnreviewedProvenance : 'Measured offline schema')),
            if (aiForbidden)
              Chip(label: Text(tr('AI documentation disabled by edition licence')))
            else if (_canEnrichDoc)
              FilledButton.tonalIcon(
                onPressed: _generatingDoc ? null : _generateAiDoc,
                icon: _generatingDoc
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(tr('Enrich with AI docs')),
              ),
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
