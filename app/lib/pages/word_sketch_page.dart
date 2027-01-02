import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show buildStatisticsReceipt;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'console_page.dart';
import 'reader_page.dart';
import 'search_page.dart';

/// Interactive Sketch Engine-style Word Sketch, Sketch Diff, and #LancsBox-style
/// 2-hop Collocation Network explorer (DH-14, DH-17).
class WordSketchPage extends StatefulWidget {
  const WordSketchPage({super.key, required this.pack, this.initialWord, this.initialStructure});

  final Pack pack;
  final String? initialWord;
  final String? initialStructure;

  @override
  State<WordSketchPage> createState() => _WordSketchPageState();
}

class _WordSketchPageState extends State<WordSketchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialWord ?? '',
  );
  final TextEditingController _compareController = TextEditingController();
  late final List<String> _teiTags = StructureIndex.of(widget.pack).tags;
  late String? _structureTag = widget.initialStructure;
  AssociationMetric _metric = AssociationMetric.logDice;
  int _window = 5;
  String? _posFilter;
  bool _useGdex = true;
  bool _showDiachronic = false;
  bool _showNetwork = false;
  bool _showThesaurus = false;
  WordSketchResult? _sketch;
  DiachronicSketchResult? _diachronic;
  SketchDiffResult? _diff;
  CollocationNetwork? _network;
  ThesaurusResult? _thesaurus;
  CollocationContextResult? _collocContext;
  List<CollocationScore> _collocations = const [];
  String? _queryError;

  @override
  void initState() {
    super.initState();
    if (_controller.text.trim().isNotEmpty) {
      _run();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _compareController.dispose();
    super.dispose();
  }

  Set<int>? _scopeTokens() => _structureTag == null
      ? null
      : SubcorpusSlice(widget.pack, structureSelector: _structureTag).tokens().toSet();

  void _run() {
    final raw = _controller.text.trim();
    final cmp = _compareController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _sketch = null;
        _diachronic = null;
        _diff = null;
        _network = null;
        _thesaurus = null;
        _collocContext = null;
        _collocations = const [];
        _queryError = null;
      });
      return;
    }
    try {
      final allowed = _scopeTokens();
      final tokenScope = allowed == null ? null : {widget.pack: allowed};
      final sketch = wordSketch(
        [widget.pack],
        raw,
        limitPerRelation: 15,
        pos: _posFilter,
        structure: _structureTag,
        useGdex: _useGdex,
      );
      final diachronic = _showDiachronic
          ? diachronicWordSketch(
              [widget.pack],
              raw,
              bins: 3,
              limitPerRelation: 10,
              pos: _posFilter,
              useGdex: _useGdex,
            )
          : null;
      final diff = cmp.isEmpty ? null : sketchDiff([widget.pack], raw, cmp, limitPerRelation: 15);
      final qStr = WordStatistics.hasLemmas(widget.pack) && !raw.contains(':') ? 'lemma:$raw' : raw;
      final q = Query.parse(qStr);
      final collocContext = collocationContextAnalysis(
        [widget.pack],
        q,
        window: _window,
        sortBy: _metric,
        minFreq: 1,
        limit: 30,
        tokenScope: tokenScope,
      );
      final collocs = [for (final row in collocContext.rows) row.score];
      final net = _showNetwork
          ? collocationNetwork(
              [widget.pack],
              raw,
              depth: 2,
              window: _window,
              maxNeighbors: 6,
              metric: _metric,
              minFreq: 1,
            )
          : null;
      final thes = _showThesaurus
          ? distributionalThesaurus([widget.pack], raw, window: _window, limit: 15)
          : null;
      setState(() {
        _sketch = sketch;
        _diachronic = diachronic;
        _diff = diff;
        _network = net;
        _thesaurus = thes;
        _collocContext = collocContext;
        _collocations = collocs;
        _queryError = null;
      });
    } catch (e) {
      setState(() => _queryError = explain(e));
    }
  }

  void _copyReceipt(Shelf shelf) {
    final sketch = _sketch;
    final ctx = _collocContext;
    if (sketch == null && ctx == null) return;
    final allowed = _scopeTokens();
    final hasScope = allowed != null;
    final out = <String, Object?>{
      'word': _controller.text.trim(),
      if (_structureTag != null) 'structure': _structureTag,
      if (_posFilter != null) 'pos': _posFilter,
      'window': _window,
      'metric': _metric.name,
      if (sketch != null)
        'sketch': {
          'target': sketch.target,
          'total_occurrences': sketch.totalOccurrences,
          'has_syntax': sketch.hasSyntax,
          'relations': {
            for (final entry in sketch.relations.entries)
              entry.key: [
                for (final item in entry.value)
                  {
                    'word': item.word,
                    'count': item.count,
                    'log_dice': item.logDice,
                    'sample_ref': ?item.sampleRef,
                  },
              ],
          },
        },
      if (ctx != null) ...{
        'collocation_opportunity': 'token-context',
        'collocation_population': {
          'query_matches': ctx.queryMatches,
          'excluded_node_tokens': ctx.excludedNodeTokens,
          'eligible_tokens': ctx.eligibleTokens,
          'context_tokens': ctx.contextTokens,
          'background_tokens': ctx.eligibleTokens - ctx.contextTokens,
        },
        'collocations': [
          for (final row in ctx.rows)
            {
              'word': row.score.word,
              'cooccurrence': row.score.cooccurrence,
              'corpus_freq': row.score.corpusFreq,
              'log_dice': row.score.logDice,
              'mi': row.score.mi,
              'mi3': row.score.mi3,
              't_score': row.score.tScore,
              'll': row.score.logLikelihood,
              'contingency': row.table.toJson(),
            },
        ],
      },
    };
    final payloadText = jsonEncode(out);
    out['methods_receipt'] = buildStatisticsReceipt(
      'sketch',
      {
        'text': widget.pack.info.id,
        'word': _controller.text.trim(),
        if (_structureTag != null) 'structure': _structureTag,
        if (_posFilter != null) 'pos': _posFilter,
        'window': _window,
        'metric': _metric.name,
        'opportunity': 'token-context',
        'gdex': _useGdex ? 'yes' : 'no',
      },
      {
        'text': [widget.pack],
      },
      normalization: 'pack-search-fold-v1',
      selection: hasScope
          ? 'scope-original-tokens-contiguous-windows-v1'
          : 'unfiltered-original-tokens-contiguous-windows-v1',
      effectiveSelection: hasScope ? {widget.pack.info.id: allowed.length} : null,
      output: _network?.toGraphMl() ?? payloadText,
      surface: 'reader',
    );
    unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(out))));
    shelf.notices.say('Copied Word Sketch JSON receipt');
  }

  String _metricLabel(AssociationMetric m) => switch (m) {
    AssociationMetric.logDice => 'Context LogDice',
    AssociationMetric.mi => 'MI',
    AssociationMetric.mi3 => 'MI³',
    AssociationMetric.tScore => 't-score',
    AssociationMetric.logLikelihood => 'Signed G²',
  };

  double _metricValue(CollocationScore c, AssociationMetric m) => switch (m) {
    AssociationMetric.logDice => c.logDice,
    AssociationMetric.mi => c.mi,
    AssociationMetric.mi3 => c.mi3,
    AssociationMetric.tScore => c.tScore,
    AssociationMetric.logLikelihood => c.logLikelihood,
  };

  void _searchWord(String word) {
    final q = WordStatistics.hasLemmas(widget.pack) ? 'lemma:$word' : word;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SearchPage(pack: widget.pack, query: q),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final info = widget.pack.info;
    final sketch = _sketch;
    final diachronic = _diachronic;
    final diff = _diff;
    final net = _network;
    final thes = _thesaurus;
    final hasPos = widget.pack.hasLayer('pos');

    return Scaffold(
      appBar: AppBar(
        title: Text('Word Sketch · ${info.shownTitle}', overflow: TextOverflow.ellipsis),
        actions: [
          if (sketch != null || _collocContext != null)
            IconButton(
              tooltip: 'Copy Word Sketch JSON receipt',
              icon: const Icon(Icons.receipt_long_outlined),
              onPressed: () => _copyReceipt(shelf),
            ),
          IconButton(
            tooltip: 'Open in Workbench Console',
            icon: const Icon(Icons.terminal),
            onPressed: () {
              final w = _controller.text.trim();
              final args = <String>[
                if (_posFilter != null) 'pos=$_posFilter',
                if (_structureTag != null) 'structure=$_structureTag',
                if (_showDiachronic) 'over_time=yes',
                if (!_useGdex) 'gdex=no',
                if (_showNetwork) 'network=yes',
              ];
              final suffix = args.isEmpty ? '' : ' ${args.join(' ')}';
              final cmd = w.isEmpty ? 'sketch ${info.id} deus' : 'sketch ${info.id} "$w"$suffix';
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConsolePage(pack: widget.pack, initialScript: cmd),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverList.list(
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 260,
                          child: TextField(
                            controller: _controller,
                            decoration: const InputDecoration(
                              labelText: 'Word or lemma',
                              hintText: 'Primary word / lemma',
                              prefixIcon: Icon(Icons.hub_outlined),
                            ),
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _run(),
                          ),
                        ),
                        SizedBox(
                          width: 240,
                          child: TextField(
                            controller: _compareController,
                            decoration: const InputDecoration(
                              labelText: 'Compare with (Sketch Diff)',
                              hintText: 'Optional 2nd word',
                              prefixIcon: Icon(Icons.compare_arrows),
                            ),
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _run(),
                          ),
                        ),
                        if (_teiTags.isNotEmpty)
                          DropdownMenu<String?>(
                            key: ValueKey('sketch-tei $_structureTag'),
                            label: const Text('TEI tag'),
                            initialSelection: _structureTag,
                            requestFocusOnTap: false,
                            dropdownMenuEntries: [
                              const DropdownMenuEntry(value: null, label: 'All text'),
                              for (final t in _teiTags) DropdownMenuEntry(value: t, label: '<$t>'),
                            ],
                            onSelected: (t) {
                              setState(() => _structureTag = t);
                              _run();
                            },
                          ),
                        FilledButton(onPressed: _run, child: const Text('Sketch')),
                        if (sketch != null) ...[
                          FilterChip(
                            label: const Text('Over time'),
                            selected: _showDiachronic,
                            onSelected: (v) {
                              setState(() => _showDiachronic = v);
                              _run();
                            },
                          ),
                          FilterChip(
                            label: const Text('GDEX'),
                            selected: _useGdex,
                            onSelected: (v) {
                              setState(() => _useGdex = v);
                              _run();
                            },
                          ),
                          FilterChip(
                            label: const Text('Collocation Network'),
                            selected: _showNetwork,
                            onSelected: (v) {
                              setState(() => _showNetwork = v);
                              _run();
                            },
                          ),
                          FilterChip(
                            label: const Text('Thesaurus'),
                            selected: _showThesaurus,
                            onSelected: (v) {
                              setState(() => _showThesaurus = v);
                              _run();
                            },
                          ),
                        ],
                      ],
                    ),
                    if (hasPos) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('POS:', style: theme.textTheme.bodySmall),
                          for (final posOpt in const [null, 'NOUN', 'VERB', 'ADJ'])
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(posOpt ?? 'All'),
                              selected: _posFilter == posOpt,
                              onSelected: (_) {
                                setState(() => _posFilter = posOpt);
                                if (_controller.text.trim().isNotEmpty) _run();
                              },
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (_queryError case final e?)
                      Message(e, icon: Icons.error_outline)
                    else if (sketch == null)
                      const Message(
                        'Enter any word or lemma above to inspect its grammatical partners (declarative UD '
                        'Sketch Grammar with 2-hop prepositional & active/passive rules), rank examples by '
                        'GDEX, track diachronic shifts Over time, compare with Sketch Diff, or render a '
                        '2-hop Collocation Network.',
                      )
                    else ...[
                      Text(
                        '${sketch.target} · ${sketch.totalOccurrences} occurrences · '
                        '${sketch.hasSyntax ? 'dependency syntax · grammar: ${sketch.grammarName}' : 'positional context (no syntax layer)'}'
                        '${sketch.usedGdex ? ' · GDEX examples' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (_showDiachronic && diachronic != null) ...[
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Diachronic Word Sketch · ${diachronic.eras.join(' → ')}',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                if (diachronic.shifts.isEmpty)
                                  const Text(
                                    'Not enough grammatical collocates across slices to measure shifts.',
                                  )
                                else
                                  for (final s in diachronic.shifts.take(12))
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 110,
                                            child: Text(
                                              s.relation,
                                              style: theme.textTheme.labelSmall?.copyWith(
                                                color: colors.primary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              s.word,
                                              style: readingStyle(
                                                context,
                                                info.language,
                                                15,
                                              ).copyWith(height: 1.2),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Text(
                                            '${s.earlyLogDice.toStringAsFixed(1)} → ${s.lateLogDice.toStringAsFixed(1)} '
                                            '(Δ${s.deltaLogDice >= 0 ? '+' : ''}${s.deltaLogDice.toStringAsFixed(1)})',
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              color: s.deltaLogDice > 0.5
                                                  ? colors.primary
                                                  : s.deltaLogDice < -0.5
                                                  ? colors.tertiary
                                                  : colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (_showThesaurus && thes != null) ...[
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Distributional Thesaurus · ${thes.word} '
                                  '(${thes.usedSyntax ? 'dependency similarity' : 'collocate similarity'})',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                if (thes.entries.isEmpty)
                                  const Text(
                                    'No distributionally similar words found in this text.',
                                  )
                                else
                                  for (final e in thes.entries)
                                    InkWell(
                                      onTap: () {
                                        _controller.text = e.word;
                                        _run();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 5),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    e.word,
                                                    style: readingStyle(
                                                      context,
                                                      info.language,
                                                      16,
                                                    ).copyWith(height: 1.2),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Text(
                                                  '${(e.similarity * 100).toStringAsFixed(0)}% · freq ${e.frequency}',
                                                  style: theme.textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            LinearProgressIndicator(
                                              value: e.similarity.clamp(0.0, 1.0),
                                              minHeight: 4,
                                            ),
                                            if (e.sharedFeatures.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 2),
                                                child: Text(
                                                  'Shared: ${e.sharedFeatures.take(4).join(', ')}',
                                                  style: theme.textTheme.bodySmall?.copyWith(
                                                    color: colors.onSurfaceVariant,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (diff != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Sketch Diff: ${diff.wordA} (${diff.occurrencesA}) vs ${diff.wordB} (${diff.occurrencesB})',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (diff.relations.isEmpty)
                          const Message('No grammatical partners to compare.')
                        else
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final MapEntry(key: rel, value: entries)
                                  in diff.relations.entries)
                                SizedBox(
                                  width: 260,
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            rel,
                                            style: theme.textTheme.titleSmall?.copyWith(
                                              color: colors.primary,
                                            ),
                                          ),
                                          const Divider(height: 12),
                                          for (final e in entries)
                                            Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 3),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      e.word,
                                                      style: readingStyle(
                                                        context,
                                                        info.language,
                                                        16,
                                                      ).copyWith(height: 1.2),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${e.countA}/${e.countB} · '
                                                    'Δ${e.deltaLogDice >= 0 ? '+' : ''}${e.deltaLogDice.toStringAsFixed(1)}',
                                                    style: theme.textTheme.bodySmall?.copyWith(
                                                      color: e.deltaLogDice > 0.5
                                                          ? colors.primary
                                                          : e.deltaLogDice < -0.5
                                                          ? colors.tertiary
                                                          : colors.onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                      if (_showNetwork && net != null && net.edges.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Legacy window network (${net.nodes.length} nodes · ${net.edges.length} edges)',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    OutlinedButton.icon(
                                      icon: const Icon(Icons.hub_outlined, size: 16),
                                      label: const Text('Copy GraphML'),
                                      onPressed: () {
                                        unawaited(
                                          Clipboard.setData(ClipboardData(text: net.toGraphMl())),
                                        );
                                        shelf.notices.say('Copied collocation network GraphML');
                                      },
                                    ),
                                    OutlinedButton.icon(
                                      icon: const Icon(Icons.code, size: 16),
                                      label: const Text('Copy DOT'),
                                      onPressed: () {
                                        unawaited(
                                          Clipboard.setData(ClipboardData(text: net.toDot())),
                                        );
                                        shelf.notices.say('Copied collocation network DOT');
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 280,
                                  child: CustomPaint(
                                    painter: _CollocationNetworkPainter(
                                      network: net,
                                      seedColor: colors.primary,
                                      hop1Color: colors.secondary,
                                      hop2Color: colors.tertiary,
                                      edgeColor: colors.outlineVariant,
                                      textColor: colors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text('Grammatical relations', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      if (sketch.relations.isEmpty)
                        const Message('No grammatical or positional partners found for this term.')
                      else
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final MapEntry(key: rel, value: partners)
                                in sketch.relations.entries)
                              SizedBox(
                                width: 245,
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          rel,
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            color: colors.primary,
                                          ),
                                        ),
                                        const Divider(height: 12),
                                        for (final p in partners)
                                          InkWell(
                                            onTap: () => p.sampleRef != null
                                                ? unawaited(
                                                    openReader(context, info.id, ref: p.sampleRef),
                                                  )
                                                : _searchWord(p.word),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 4),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      p.word,
                                                      style: readingStyle(
                                                        context,
                                                        info.language,
                                                        16,
                                                      ).copyWith(height: 1.25),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${p.count} · ${p.logDice.toStringAsFixed(1)}',
                                                    style: theme.textTheme.bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(height: 24),
                      Text('Collocations (±$_window words)', style: theme.textTheme.titleMedium),
                      const Text(
                        'Unique context tokens; scores describe enrichment, not statistical significance.',
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final m in AssociationMetric.values)
                            ChoiceChip(
                              label: Text(_metricLabel(m)),
                              selected: _metric == m,
                              onSelected: (_) {
                                setState(() => _metric = m);
                                _run();
                              },
                            ),
                          DropdownMenu<int>(
                            initialSelection: _window,
                            label: const Text('Window'),
                            requestFocusOnTap: false,
                            dropdownMenuEntries: const [
                              DropdownMenuEntry(value: 3, label: '±3'),
                              DropdownMenuEntry(value: 5, label: '±5'),
                              DropdownMenuEntry(value: 10, label: '±10'),
                            ],
                            onSelected: (v) {
                              if (v != null) {
                                setState(() => _window = v);
                                _run();
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_collocations.isEmpty)
                        const Message('No collocates found in this window.'),
                    ],
                  ],
                ),
              ),
              if (sketch != null && _collocations.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                  sliver: SliverList.builder(
                    itemCount: _collocations.length,
                    itemBuilder: (context, index) {
                      final c = _collocations[index];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          c.word,
                          style: readingStyle(context, info.language, 17).copyWith(height: 1.25),
                        ),
                        subtitle: Text(
                          'f=${c.cooccurrence} (corpus ${c.corpusFreq}) · '
                          'Context LogDice ${c.logDice.toStringAsFixed(2)} · '
                          'MI ${c.mi.toStringAsFixed(2)} · '
                          'Signed G² ${c.logLikelihood.toStringAsFixed(1)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: Text(
                          _metricValue(c, _metric).toStringAsFixed(2),
                          style: theme.textTheme.titleSmall,
                        ),
                        onTap: () => _searchWord(c.word),
                      );
                    },
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollocationNetworkPainter extends CustomPainter {
  _CollocationNetworkPainter({
    required this.network,
    required this.seedColor,
    required this.hop1Color,
    required this.hop2Color,
    required this.edgeColor,
    required this.textColor,
  });

  final CollocationNetwork network;
  final Color seedColor, hop1Color, hop2Color, edgeColor, textColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (network.nodes.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.42;

    final positions = <String, Offset>{network.seed: center};
    final hop1 = [
      for (final n in network.nodes)
        if (network.nodeDepth[n] == 1) n,
    ];
    final hop2 = [
      for (final n in network.nodes)
        if ((network.nodeDepth[n] ?? 2) >= 2) n,
    ];

    for (var i = 0; i < hop1.length; i++) {
      final a = (2 * math.pi * i) / math.max(1, hop1.length) - math.pi / 2;
      positions[hop1[i]] = Offset(
        center.dx + math.cos(a) * radius * 0.52,
        center.dy + math.sin(a) * radius * 0.52,
      );
    }
    for (var i = 0; i < hop2.length; i++) {
      final a = (2 * math.pi * i) / math.max(1, hop2.length) - math.pi / 3;
      positions[hop2[i]] = Offset(
        center.dx + math.cos(a) * radius * 0.94,
        center.dy + math.sin(a) * radius * 0.94,
      );
    }

    var maxScore = 1.0;
    for (final e in network.edges) {
      maxScore = math.max(maxScore, e.score.abs());
    }

    for (final e in network.edges) {
      final a = positions[e.source];
      final b = positions[e.target];
      if (a == null || b == null) continue;
      final w = 0.8 + 2.4 * (e.score.abs() / maxScore).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = e.hop == 1 ? seedColor.withValues(alpha: 0.45) : edgeColor
        ..strokeWidth = w;
      canvas.drawLine(a, b, paint);
    }

    for (final n in network.nodes) {
      final pos = positions[n];
      if (pos == null) continue;
      final d = network.nodeDepth[n] ?? 2;
      final color = d == 0
          ? seedColor
          : d == 1
          ? hop1Color
          : hop2Color;
      final r = d == 0
          ? 7.0
          : d == 1
          ? 5.0
          : 3.5;
      canvas.drawCircle(pos, r, Paint()..color = color);

      final tp = TextPainter(
        text: TextSpan(
          text: n,
          style: TextStyle(
            color: textColor,
            fontSize: d == 0 ? 12 : 10,
            fontWeight: d == 0 ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 100);
      final dx = (pos.dx - tp.width / 2).clamp(2.0, math.max(2.0, size.width - tp.width - 2));
      final dy = (pos.dy + r + 2).clamp(2.0, math.max(2.0, size.height - tp.height - 2));
      tp.paint(canvas, Offset(dx.toDouble(), dy.toDouble()));
    }
  }

  @override
  bool shouldRepaint(covariant _CollocationNetworkPainter oldDelegate) =>
      oldDelegate.network != network;
}
