import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Interactive Passim / TRACER / Tesserae-style text-reuse explorer across
/// installed corpus packs.
class ReusePage extends StatefulWidget {
  const ReusePage({super.key, required this.pack});

  final Pack pack;

  @override
  State<ReusePage> createState() => _ReusePageState();
}

class _ReusePageState extends State<ReusePage> {
  final Set<String> _selectedIds = {};
  bool _initialized = false;
  ReuseMode _mode = ReuseMode.hybrid;
  ReuseFeature _feature = ReuseFeature.auto;
  int _minTokens = 4;
  bool _showClusters = false;
  bool _working = false;
  Object? _error;

  int _indexedShingles = 0;
  List<ReuseMatch> _matches = const [];
  List<ReuseCluster> _clusters = const [];
  IntertextualGraph? _citationGraph;
  Map<String, PackInfo> _infoById = const {};
  Map<String, Pack> _scannedPacks = const {};
  final Set<String> _recorded = {};
  final Set<String> _expandedDiffs = {};

  String _matchKey(ReuseMatch m) =>
      '${m.sourceId}:${m.sourceStart}-${m.sourceEnd}->${m.targetId}:${m.targetStart}-${m.targetEnd}';

  Future<void> _recordFontium(Shelf shelf, ReuseMatch m) async {
    try {
      final targetPack = m.targetId == widget.pack.info.id
          ? widget.pack
          : await shelf.open(m.targetId);
      final builder = PackBuilder.from(targetPack);
      addFontiumAnnotation(builder, m);
      await shelf.add(builder.build());
      if (!mounted) return;
      setState(() => _recorded.add(_matchKey(m)));
      shelf.notices.say('Recorded apparatus fontium on ${_titleFor(m.targetId)} ${m.targetRef}');
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _recordAllFontium(Shelf shelf) async {
    if (_matches.isEmpty) return;
    try {
      var totalAdded = 0;
      final targetIds = {for (final m in _matches) m.targetId};
      for (final tid in targetIds) {
        final targetPack = tid == widget.pack.info.id ? widget.pack : await shelf.open(tid);
        final res = promoteReuseMatchesToFontium(targetPack, _matches);
        if (res.added > 0) {
          await shelf.add(res.builder.build());
          totalAdded += res.added;
        }
      }
      if (!mounted) return;
      setState(() {
        for (final m in _matches) {
          _recorded.add(_matchKey(m));
        }
      });
      shelf.notices.say(
        totalAdded > 0
            ? 'Recorded $totalAdded apparatus fontium entries'
            : 'All matches already recorded in apparatus fontium',
      );
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _copyCsv(Shelf shelf) {
    unawaited(Clipboard.setData(ClipboardData(text: exportReuseCsv(_matches))));
    shelf.notices.say('Copied ${_matches.length} reuse matches as CSV');
  }

  void _copyCitationGraphMl(Shelf shelf) {
    final graph = _citationGraph;
    if (graph == null) return;
    unawaited(Clipboard.setData(ClipboardData(text: graph.toGraphMl())));
    shelf.notices.say(
      'Copied citation network GraphML (${graph.nodes.length} nodes, ${graph.edges.length} edges)',
    );
  }

  String get _baseLang => widget.pack.info.language.split('-').first;

  List<PackInfo> _candidates(Shelf shelf) => [
    for (final item in shelf.items)
      if (isText(item.info) && item.info.language.split('-').first == _baseLang) item.info,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final shelf = ShelfScope.of(context);
    final cands = _candidates(shelf);
    _infoById = {for (final p in cands) p.id: p};
    _selectedIds.add(widget.pack.info.id);
    for (final p in cands) {
      if (p.id != widget.pack.info.id && _selectedIds.length < 6) {
        _selectedIds.add(p.id);
      }
    }
    if (_selectedIds.length >= 2) {
      unawaited(_scan(shelf));
    }
  }

  ReuseRecipe _buildRecipe() =>
      ReuseRecipe(mode: _mode, feature: _feature, minAlignedTokens: _minTokens, maxResults: 120);

  Future<void> _scan(Shelf shelf) async {
    if (_selectedIds.length < 2) {
      setState(() {
        _matches = const [];
        _clusters = const [];
        _citationGraph = null;
        _scannedPacks = const {};
        _indexedShingles = 0;
        _error = null;
      });
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final packs = <Pack>[];
      for (final id in _selectedIds) {
        if (id == widget.pack.info.id) {
          packs.add(widget.pack);
        } else {
          packs.add(await shelf.openTransient(id));
        }
      }
      if (!mounted) return;
      final recipe = _buildRecipe();
      final index = ReuseIndex.build(packs, recipe: recipe);
      final matches = index.scanAll();
      final clusters = clusterReuses(matches);
      final graph = buildCitationGraph(packs, reuseMatches: matches);
      if (!mounted) return;
      setState(() {
        _indexedShingles = index.indexedShingles;
        _matches = matches;
        _clusters = clusters;
        _citationGraph = graph;
        _scannedPacks = {for (final p in packs) p.info.id: p};
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  String _titleFor(String id) => _infoById[id]?.shownTitle ?? id;

  Color _tierColor(ColorScheme colors, String tier) => switch (tier) {
    'verbatim' => colors.primary,
    'fuzzy' => colors.tertiary,
    _ => colors.secondary,
  };

  void _copyRecipe(Shelf shelf) {
    final jsonText = const JsonEncoder.withIndent('  ').convert(_buildRecipe().toJson());
    unawaited(Clipboard.setData(ClipboardData(text: jsonText)));
    shelf.notices.say('Copied reuse recipe JSON');
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cands = _candidates(shelf);
    _infoById = {for (final p in cands) p.id: p};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Text reuse', overflow: TextOverflow.ellipsis),
        actions: [
          if (_matches.isNotEmpty)
            IconButton(
              key: const ValueKey('record-all-fontium'),
              tooltip: 'Record all fontium',
              icon: const Icon(Icons.bookmarks_outlined),
              onPressed: () => unawaited(_recordAllFontium(shelf)),
            ),
          if (_citationGraph != null && _citationGraph!.edges.isNotEmpty)
            IconButton(
              tooltip: 'Copy Citation GraphML',
              icon: const Icon(Icons.hub_outlined),
              onPressed: () => _copyCitationGraphMl(shelf),
            ),
          if (_matches.isNotEmpty)
            IconButton(
              tooltip: 'Copy CSV',
              icon: const Icon(Icons.table_chart_outlined),
              onPressed: () => _copyCsv(shelf),
            ),
          IconButton(
            tooltip: 'Copy recipe JSON',
            icon: const Icon(Icons.code),
            onPressed: () => _copyRecipe(shelf),
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Text(
                'Detect verbatim, OCR-fuzzy, and lemma-allusion reuse across texts and group shared traditions into clusters.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text('Texts (${_selectedIds.length} selected)', style: theme.textTheme.labelMedium),
              const SizedBox(height: 6),
              if (cands.length < 2)
                const Message(
                  'Install at least two texts in the same language to scan for text reuse.',
                )
              else ...[
                if (shelf.searchScopes.scopes.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final sc in shelf.searchScopes.scopes)
                        ActionChip(
                          avatar: const Icon(Icons.filter_alt_outlined, size: 16),
                          label: Text('Scope: ${sc.name}'),
                          onPressed: () {
                            final candIds = {for (final p in cands) p.id};
                            final matched = sc
                                .resolve(shelf.packs)
                                .matchedIds
                                .where(candIds.contains)
                                .toSet();
                            setState(() {
                              _selectedIds
                                ..clear()
                                ..addAll(matched);
                            });
                            if (_selectedIds.length >= 2) unawaited(_scan(shelf));
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final p in cands)
                      FilterChip(
                        label: Text(p.shownTitle),
                        selected: _selectedIds.contains(p.id),
                        onSelected: (on) {
                          setState(() {
                            if (on) {
                              _selectedIds.add(p.id);
                            } else {
                              _selectedIds.remove(p.id);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final m in ReuseMode.values)
                      ChoiceChip(
                        label: Text(m.name),
                        selected: _mode == m,
                        onSelected: (_) => setState(() => _mode = m),
                      ),
                    const SizedBox(width: 8),
                    for (final f in const [
                      ReuseFeature.auto,
                      ReuseFeature.spelling,
                      ReuseFeature.lemma,
                      ReuseFeature.surface,
                    ])
                      ChoiceChip(
                        label: Text(f.name),
                        selected: _feature == f,
                        onSelected: (_) => setState(() => _feature = f),
                      ),
                    DropdownMenu<int>(
                      initialSelection: _minTokens,
                      label: const Text('Min tokens'),
                      requestFocusOnTap: false,
                      dropdownMenuEntries: const [
                        DropdownMenuEntry(value: 3, label: '3+'),
                        DropdownMenuEntry(value: 4, label: '4+'),
                        DropdownMenuEntry(value: 6, label: '6+'),
                        DropdownMenuEntry(value: 8, label: '8+'),
                      ],
                      onSelected: (v) {
                        if (v != null) setState(() => _minTokens = v);
                      },
                    ),
                    FilledButton.icon(
                      onPressed: _working || _selectedIds.length < 2 ? null : () => _scan(shelf),
                      icon: const Icon(Icons.search, size: 18),
                      label: Text(_working ? 'Scanning…' : 'Scan'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_working) const LinearProgressIndicator(),
                if (_error case final e?)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Message(explain(e), icon: Icons.error_outline),
                  ),
                if (!_working && _error == null) ...[
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${_matches.length} matches · ${_clusters.length} clusters · $_indexedShingles shingles',
                        style: theme.textTheme.bodySmall,
                      ),
                      ChoiceChip(
                        label: Text('Matches (${_matches.length})'),
                        selected: !_showClusters,
                        onSelected: (_) => setState(() => _showClusters = false),
                      ),
                      ChoiceChip(
                        label: Text('Clusters (${_clusters.length})'),
                        selected: _showClusters,
                        onSelected: (_) => setState(() => _showClusters = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_matches.isEmpty)
                    const Message('No shared passages found under this recipe.')
                  else if (!_showClusters)
                    for (final m in _matches)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _tierColor(colors, m.tier).withValues(alpha: 0.15),
                                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                                    ),
                                    child: Text(
                                      m.tier,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: _tierColor(colors, m.tier),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'score ${m.score.toStringAsFixed(1)} · '
                                    '${(m.identity * 100).round()}% · ${m.alignedTokens} words',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  TextButton.icon(
                                    icon: Icon(
                                      _recorded.contains(_matchKey(m))
                                          ? Icons.bookmark_added
                                          : Icons.bookmark_add_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      _recorded.contains(_matchKey(m))
                                          ? 'Recorded'
                                          : 'Record fontium',
                                    ),
                                    onPressed: _recorded.contains(_matchKey(m))
                                        ? null
                                        : () => unawaited(_recordFontium(shelf, m)),
                                  ),
                                  if (_scannedPacks.containsKey(m.sourceId) &&
                                      _scannedPacks.containsKey(m.targetId))
                                    TextButton.icon(
                                      icon: Icon(
                                        _expandedDiffs.contains(_matchKey(m))
                                            ? Icons.compare_arrows
                                            : Icons.difference_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        _expandedDiffs.contains(_matchKey(m))
                                            ? 'Hide diff'
                                            : 'Align diff',
                                      ),
                                      onPressed: () => setState(() {
                                        final k = _matchKey(m);
                                        if (!_expandedDiffs.remove(k)) _expandedDiffs.add(k);
                                      }),
                                    ),
                                ],
                              ),
                              if (_expandedDiffs.contains(_matchKey(m)) &&
                                  _scannedPacks.containsKey(m.sourceId) &&
                                  _scannedPacks.containsKey(m.targetId)) ...[
                                const SizedBox(height: 8),
                                _ReuseDiffStrip(
                                  tokens: alignReuseMatch(
                                    m,
                                    _scannedPacks[m.sourceId]!,
                                    _scannedPacks[m.targetId]!,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              _SnippetRow(
                                label: '${_titleFor(m.sourceId)} · ${m.sourceRef}',
                                text: m.sourceText,
                                language: widget.pack.info.language,
                                onOpen: () =>
                                    unawaited(openReader(context, m.sourceId, ref: m.sourceRef)),
                              ),
                              const Divider(height: 14),
                              _SnippetRow(
                                label: '${_titleFor(m.targetId)} · ${m.targetRef}',
                                text: m.targetText,
                                language: widget.pack.info.language,
                                onOpen: () =>
                                    unawaited(openReader(context, m.targetId, ref: m.targetRef)),
                              ),
                            ],
                          ),
                        ),
                      )
                  else
                    for (final c in _clusters)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Cluster #${c.id} · ${c.members.length} passages (${c.edges.length} links)',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              for (final (idx, mem) in c.members.indexed) ...[
                                if (idx > 0) const Divider(height: 12),
                                _SnippetRow(
                                  label: '${_titleFor(mem.packId)} · ${mem.ref}',
                                  text: mem.text,
                                  language: widget.pack.info.language,
                                  onOpen: () =>
                                      unawaited(openReader(context, mem.packId, ref: mem.ref)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SnippetRow extends StatelessWidget {
  const _SnippetRow({
    required this.label,
    required this.text,
    required this.language,
    required this.onOpen,
  });

  final String label;
  final String text;
  final String language;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.labelMedium)),
            IconButton(
              tooltip: 'Open passage',
              icon: const Icon(Icons.open_in_new, size: 18),
              onPressed: onOpen,
            ),
          ],
        ),
        Text(
          text,
          style: readingStyle(context, language, 16).copyWith(height: 1.35),
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ReuseDiffStrip extends StatelessWidget {
  const _ReuseDiffStrip({required this.tokens});

  final List<AlignedReuseToken> tokens;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final tok in tokens)
            Builder(
              builder: (context) {
                final (label, bg, fg) = switch (tok.kind) {
                  ReuseAlignmentKind.exact => (
                    tok.sourceToken,
                    colors.primaryContainer.withValues(alpha: 0.45),
                    colors.onSurface,
                  ),
                  ReuseAlignmentKind.normalized => (
                    '${tok.sourceToken}≈${tok.targetToken}',
                    colors.secondaryContainer,
                    colors.onSecondaryContainer,
                  ),
                  ReuseAlignmentKind.substitution => (
                    '${tok.sourceToken}→${tok.targetToken}',
                    colors.tertiaryContainer,
                    colors.onTertiaryContainer,
                  ),
                  ReuseAlignmentKind.deletion => (
                    '-${tok.sourceToken}',
                    colors.errorContainer.withValues(alpha: 0.7),
                    colors.onErrorContainer,
                  ),
                  ReuseAlignmentKind.insertion => (
                    '+${tok.targetToken}',
                    colors.errorContainer.withValues(alpha: 0.7),
                    colors.onErrorContainer,
                  ),
                };
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                  ),
                  child: Text(label, style: theme.textTheme.labelSmall?.copyWith(color: fg)),
                );
              },
            ),
        ],
      ),
    );
  }
}
