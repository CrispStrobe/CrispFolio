import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart'
    show CancelledException, LibraryIndexManager, openMeaning;
import 'package:material_ui/material_ui.dart';

import '../data/dh_worker.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'console_page.dart';
import 'reader_page.dart';
import 'reuse_budget_page.dart';

/// Interactive Passim / Text-PAIR / TRACER / Tesserae + cross-lingual paraphrase
/// text-reuse explorer across installed corpus packs (DH-18, DH-33, DH-34).
class ReusePage extends StatefulWidget {
  const ReusePage({super.key, required this.pack});

  final Pack pack;

  @override
  State<ReusePage> createState() => _ReusePageState();
}

class _ReusePageState extends State<ReusePage> {
  final Set<String> _selectedIds = {};
  final Set<String> _commonSourceIds = {};
  bool _initialized = false;
  bool _crossLingual = false;
  bool _unattributedOnly = false;
  bool _directed = false;
  ReuseRecipe? _completedRecipe;
  TesseraeAnchorProfile? _anchorProfile;
  List<String> _missingVectorIndexes = const [];
  ReuseMode _mode = ReuseMode.hybrid;
  ReuseFeature _feature = ReuseFeature.auto;
  int _minTokens = 4;
  int _viewTab = 0; // 0 = Matches, 1 = Clusters, 2 = Heatmap
  bool _working = false;
  Object? _error;
  DhBackgroundJob<DhReuseTaskResult>? _activeJob;
  StreamSubscription<DhTaskProgress>? _progressSub;
  DhTaskProgress? _progress;

  @override
  void dispose() {
    _activeJob?.cancel();
    unawaited(_progressSub?.cancel());
    super.dispose();
  }

  void _cancelScan() {
    _activeJob?.cancel();
    unawaited(_progressSub?.cancel());
    _activeJob = null;
    _progressSub = null;
    if (mounted) {
      setState(() {
        _working = false;
        _progress = null;
      });
    }
  }

  int _indexedShingles = 0;
  int _semanticPacksIndexed = 0;
  List<ReuseMatch> _matches = const [];
  List<ReuseCluster> _clusters = const [];
  IntertextualGraph? _citationGraph;
  Map<String, PackInfo> _infoById = const {};
  Map<String, Pack> _scannedPacks = const {};
  final Set<String> _recorded = {};
  final Map<String, ReuseVerdict> _triage = {};
  final Set<String> _expandedDiffs = {};
  final Set<int> _expandedClusterMsa = {};
  final Set<IntertextEvidenceKind> _netEvidenceKinds = IntertextEvidenceKind.values.toSet();
  bool _netUncertainOnly = false;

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
      setState(() {
        _recorded.add(_matchKey(m));
        _triage[_matchKey(m)] = ReuseVerdict.confirmed;
      });
      shelf.notices.say('Recorded apparatus fontium on ${_titleFor(m.targetId)} ${m.targetRef}');
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _recordTriage(Shelf shelf, ReuseMatch m, ReuseVerdict verdict) async {
    try {
      final targetPack = m.targetId == widget.pack.info.id
          ? widget.pack
          : await shelf.open(m.targetId);
      final builder = PackBuilder.from(targetPack);
      addReuseTriageAnnotation(builder, m, verdict);
      await shelf.add(builder.build());
      if (!mounted) return;
      setState(() => _triage[_matchKey(m)] = verdict);
      shelf.notices.say('Marked ${verdict.name} on ${_titleFor(m.targetId)} ${m.targetRef}');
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

  SavedReuseRanking? _savedRanking() {
    final recipe = _completedRecipe;
    if (recipe == null) return null;
    return SavedReuseRanking.capture(
      _matches,
      _scannedPacks,
      mode: recipe.mode.name,
      directed: recipe.directed,
      missingVectorIndexes: _missingVectorIndexes,
    );
  }

  void _copyRanking(Shelf shelf) {
    final ranking = _savedRanking();
    if (ranking == null) return;
    final json = const JsonEncoder.withIndent('  ').convert(ranking.toJson());
    unawaited(Clipboard.setData(ClipboardData(text: json)));
    shelf.notices.say('Copied ranked candidates (no passage text or review notes)');
  }

  Future<void> _evaluateRanking(Shelf shelf) async {
    final ranking = _savedRanking();
    if (ranking == null) return;
    try {
      final file = await openFile();
      if (file == null || !mounted) return;
      final raw = await file.readAsString();
      final report = evaluateSavedReuseRanking(ranking, raw, installedPacks: _scannedPacks);
      if (!mounted) return;
      final json = const JsonEncoder.withIndent('  ').convert(report);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Held-out ranked reuse evaluation'),
          content: SizedBox(width: 560, child: SingleChildScrollView(child: SelectableText(json))),
          actions: [
            TextButton(
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: json)));
                shelf.notices.say('Copied evaluation JSON');
              },
              child: const Text('Copy JSON'),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _copyCitationGraphMl(Shelf shelf) {
    final graph = _citationGraph;
    if (graph == null) return;
    unawaited(Clipboard.setData(ClipboardData(text: graph.toGraphMl())));
    shelf.notices.say(
      'Copied citation network GraphML (${graph.nodes.length} nodes, ${graph.edges.length} edges)',
    );
  }

  String _consoleCommand() {
    final ids = _selectedIds.join(',');
    final parts = <String>[
      'reuse',
      ids,
      'mode=${_mode.name}',
      'feature=${_feature.name}',
      'min_tokens=$_minTokens',
      if (_unattributedOnly) 'unattributed=yes',
      if (_directed) 'directed=yes',
      if (_commonSourceIds.isNotEmpty) 'common_source=${_commonSourceIds.join(',')}',
    ];
    return parts.join(' ');
  }

  void _copyCommand(Shelf shelf) {
    final cmd = _consoleCommand();
    unawaited(Clipboard.setData(ClipboardData(text: 'folio $cmd')));
    shelf.notices.say('Copied CLI/Console command');
  }

  String get _baseLang => widget.pack.info.language.split('-').first;

  List<PackInfo> _candidates(Shelf shelf) => [
    for (final item in shelf.items)
      if (isText(item.info) &&
          (_crossLingual ||
              _mode == ReuseMode.paraphrase ||
              _mode == ReuseMode.all ||
              item.info.language.split('-').first == _baseLang))
        item.info,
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

  ReuseRecipe _buildRecipe() => ReuseRecipe(
    mode: _mode,
    feature: _feature,
    minAlignedTokens: _minTokens,
    maxResults: 120,
    unattributedOnly: _unattributedOnly,
    commonSourceIds: _commonSourceIds.toList(),
    directed: _directed,
    tesseraeAnchorProfile: _mode == ReuseMode.tesserae ? _anchorProfile : null,
  );

  Future<void> _pasteAnchorProfile(Shelf shelf) async {
    try {
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      final decoded = jsonDecode(text ?? '');
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Expected Tesserae anchor profile JSON');
      }
      final profile = TesseraeAnchorProfile.fromJson(decoded);
      profile.check([widget.pack.info.language]);
      if (!mounted) return;
      setState(() {
        _anchorProfile = profile;
        _mode = ReuseMode.tesserae;
      });
    } on FormatException catch (error) {
      if (mounted) shelf.notices.say(error.message);
    }
  }

  void _copyAnchorProfile(Shelf shelf) {
    final recipe = _completedRecipe;
    final languages = _scannedPacks.values.map((p) => p.info.language).toSet();
    if (recipe == null || recipe.mode != ReuseMode.tesserae || languages.length != 1) {
      return;
    }
    final profile =
        recipe.tesseraeAnchorProfile ??
        TesseraeAnchorProfile(
          language: languages.single,
          stopwordCount: recipe.tesseraeStopwordCount,
          excludeTerms: recipe.tesseraeExcludeTerms,
          maxSourceDfRatio: recipe.tesseraeMaxSourceDfRatio,
        );
    unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(profile.toJson()))));
    shelf.notices.say(tr('Copied Tesserae anchor profile'));
  }

  Future<void> _scan(Shelf shelf) async {
    _activeJob?.cancel();
    unawaited(_progressSub?.cancel());
    _activeJob = null;
    _progressSub = null;

    if (_selectedIds.length < 2) {
      setState(() {
        _matches = const [];
        _clusters = const [];
        _citationGraph = null;
        _scannedPacks = const {};
        _completedRecipe = null;
        _missingVectorIndexes = const [];
        _indexedShingles = 0;
        _semanticPacksIndexed = 0;
        _progress = null;
        _error = null;
      });
      return;
    }
    setState(() {
      _working = true;
      _progress = const DhTaskProgress(fraction: 0.05, stage: 'Preparing selected texts…');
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
      recipe.tesseraeAnchorProfile?.check(packs.map((p) => p.info.language));
      final combined = <ReuseMatch>[];
      var shingles = 0;
      List<ReuseCluster>? bgClusters;
      IntertextualGraph? bgGraph;

      if (recipe.mode != ReuseMode.paraphrase) {
        final inWidgetTest = WidgetsBinding.instance.runtimeType.toString().contains('Test');
        final job = startReuseJob(
          [for (final p in packs) p.bytes],
          recipe,
          commonSourceIds: _commonSourceIds,
          forceCooperative: inWidgetTest,
        );
        _activeJob = job;
        _progressSub = job.progress.listen((p) {
          if (mounted && identical(_activeJob, job)) setState(() => _progress = p);
        });
        final bg = await job.result;
        if (!mounted || !identical(_activeJob, job)) return;
        shingles = bg.indexedShingles;
        combined.addAll(bg.matches);
        if (recipe.mode != ReuseMode.all) {
          bgClusters = bg.clusters;
          bgGraph = bg.citationGraph;
        }
      }

      var semPacks = 0;
      final missing = <String>[];
      if (recipe.mode == ReuseMode.paraphrase || recipe.mode == ReuseMode.all) {
        if (mounted) {
          setState(
            () => _progress = const DhTaskProgress(
              fraction: 0.78,
              stage: 'Matching cross-lingual semantic vectors…',
            ),
          );
        }
        final vectors = <String, List<EmbeddedPiece>>{};
        for (final p in packs) {
          final idx = await openMeaning(shelf, p);
          if (idx != null && idx.done > 0) {
            final pieces = idx.pieceVectors();
            if (pieces.isNotEmpty) {
              vectors[p.info.id] = pieces;
              semPacks++;
            }
          }
          if (idx == null || !idx.complete || !vectors.containsKey(p.info.id)) {
            missing.add(p.info.id);
          }
        }
        for (var i = 0; i < packs.length; i++) {
          final va = vectors[packs[i].info.id];
          if (va == null || va.isEmpty) continue;
          for (var j = recipe.directed ? 0 : i + 1; j < packs.length; j++) {
            if (i == j) continue;
            final vb = vectors[packs[j].info.id];
            if (vb == null || vb.isEmpty) continue;
            combined.addAll(
              semanticParaphrasePieceMatches(
                packs[i],
                packs[j],
                va,
                vb,
                minCosine: recipe.minCosine,
                limit: recipe.maxResults,
                unattributedOnly: _unattributedOnly,
              ),
            );
          }
        }
      }
      var matches = combined;
      if (_commonSourceIds.isNotEmpty) {
        matches = annotateCommonSources(matches, _commonSourceIds);
      }
      matches.sort(ReuseMatch.byScore);
      matches = matches.take(recipe.maxResults).toList();

      final packYears = <String, int>{for (final p in packs) p.info.id: ?inferPackYear(p.info)};
      final clusters = bgClusters ?? clusterReuses(matches, packYears: packYears);
      final graph = bgGraph ?? buildCitationGraph(packs, reuseMatches: matches);
      if (!mounted) return;
      setState(() {
        _indexedShingles = shingles;
        _semanticPacksIndexed = semPacks;
        _matches = matches;
        _clusters = clusters;
        _citationGraph = graph;
        _scannedPacks = {for (final p in packs) p.info.id: p};
        _completedRecipe = recipe;
        _missingVectorIndexes = missing;
      });
    } on CancelledException {
      // User cancelled or widget disposed cleanly.
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _activeJob = null;
      unawaited(_progressSub?.cancel());
      _progressSub = null;
      if (mounted) {
        setState(() {
          _working = false;
          _progress = null;
        });
      }
    }
  }

  String _titleFor(String id) => _infoById[id]?.shownTitle ?? id;
  String _langFor(String id) => _infoById[id]?.language ?? widget.pack.info.language;

  Color _tierColor(ColorScheme colors, String tier) => switch (tier) {
    'verbatim' => colors.primary,
    'fuzzy' => colors.tertiary,
    'paraphrase' => colors.primaryContainer,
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
          IconButton(
            tooltip: 'Open in Workbench Console',
            icon: const Icon(Icons.terminal),
            onPressed: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ConsolePage(pack: widget.pack, initialScript: _consoleCommand()),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copy CLI command',
            icon: const Icon(Icons.content_copy_outlined),
            onPressed: () => _copyCommand(shelf),
          ),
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
            key: const ValueKey('reuse-adjudicate-btn'),
            tooltip: 'Blinded Review & Multi-Reviewer Adjudication',
            icon: const Icon(Icons.fact_check_outlined),
            onPressed: () => unawaited(_showAdjudicateDialog(context, shelf)),
          ),
          IconButton(
            key: const ValueKey('reuse-budget-eval-btn'),
            tooltip: 'Fixed-Budget Reuse Evaluation (STUDY-13)',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => unawaited(
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ReuseBudgetPage())),
            ),
          ),
          IconButton(
            key: const ValueKey('reuse-indexes-btn'),
            tooltip: 'Corpus Sidecar Indexes (.folio-cidx / .folio-ridx)',
            icon: const Icon(Icons.storage_outlined),
            onPressed: () => unawaited(_showSidecarIndexDialog(context, shelf)),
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
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Text(
                'Detect verbatim, character-k-gram OCR-fuzzy, Tesserae literary/conceptual allusions, and cross-lingual semantic paraphrase reuse across texts; mask explicit citations and tag shared common sources.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Texts (${_selectedIds.length} selected)',
                    style: theme.textTheme.labelMedium,
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.translate, size: 16),
                    label: const Text('All languages'),
                    selected:
                        _crossLingual ||
                        _mode == ReuseMode.paraphrase ||
                        _mode == ReuseMode.all ||
                        _mode == ReuseMode.tesserae,
                    onSelected: (on) => setState(() => _crossLingual = on),
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.visibility_off_outlined, size: 16),
                    label: const Text('Unattributed only'),
                    selected: _unattributedOnly,
                    onSelected: (on) => setState(() => _unattributedOnly = on),
                  ),
                  FilterChip(
                    key: const ValueKey('reuse-directed'),
                    label: const Text('Directed ranking'),
                    selected: _directed,
                    onSelected: _working ? null : (on) => setState(() => _directed = on),
                  ),
                ],
              ),
              if (_completedRecipe != null && !_working)
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      key: const ValueKey('reuse-copy-ranking'),
                      onPressed: () => _copyRanking(shelf),
                      child: const Text('Copy ranking JSON'),
                    ),
                    OutlinedButton(
                      key: const ValueKey('reuse-evaluate-ranking'),
                      onPressed: _completedRecipe!.directed ? () => _evaluateRanking(shelf) : null,
                      child: const Text('Evaluate test gold JSON'),
                    ),
                    if (_completedRecipe!.mode == ReuseMode.tesserae &&
                        _scannedPacks.values.map((p) => p.info.language).toSet().length == 1)
                      OutlinedButton(
                        onPressed: () => _copyAnchorProfile(shelf),
                        child: Text(tr('Copy anchor profile')),
                      ),
                    OutlinedButton(
                      onPressed: () {
                        final receipt = {
                          'recipe': _completedRecipe!.toJson(),
                          'input_sha256': {
                            for (final id in (_scannedPacks.keys.toList()..sort()))
                              id: sha256Hex(_scannedPacks[id]!.bytes),
                          },
                        };
                        unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(receipt))));
                        shelf.notices.say(tr('Copied reuse methods receipt'));
                      },
                      child: Text(tr('Copy methods receipt')),
                    ),
                    if (_missingVectorIndexes.isNotEmpty)
                      Text('Missing vector indexes: ${_missingVectorIndexes.join(', ')}'),
                  ],
                ),
              const SizedBox(height: 6),
              if (cands.length < 2)
                const Message(
                  'Install at least two texts (or toggle All languages for cross-lingual paraphrase reuse).',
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
                        label: Text(
                          _crossLingual || _mode == ReuseMode.paraphrase || _mode == ReuseMode.all
                              ? '${p.shownTitle} (${p.language})'
                              : p.shownTitle,
                        ),
                        selected: _selectedIds.contains(p.id),
                        onSelected: (on) {
                          setState(() {
                            if (on) {
                              _selectedIds.add(p.id);
                            } else {
                              _selectedIds.remove(p.id);
                              _commonSourceIds.remove(p.id);
                            }
                          });
                        },
                      ),
                  ],
                ),
                if (_selectedIds.length >= 3) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Common-source anchor:', style: theme.textTheme.labelSmall),
                      for (final id in _selectedIds)
                        FilterChip(
                          label: Text(_titleFor(id)),
                          selected: _commonSourceIds.contains(id),
                          onSelected: (on) => setState(() {
                            if (on) {
                              _commonSourceIds.add(id);
                            } else {
                              _commonSourceIds.remove(id);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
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
                        onSelected: (_) => setState(() {
                          _mode = m;
                          if (m == ReuseMode.paraphrase ||
                              m == ReuseMode.all ||
                              m == ReuseMode.tesserae) {
                            _crossLingual = true;
                          }
                        }),
                      ),
                    if (_mode == ReuseMode.tesserae) ...[
                      TextButton(
                        onPressed: _working ? null : () => unawaited(_pasteAnchorProfile(shelf)),
                        child: Text(tr('Paste anchor profile')),
                      ),
                      if (_anchorProfile != null)
                        TextButton(
                          onPressed: _working ? null : () => setState(() => _anchorProfile = null),
                          child: Text(tr('Clear anchor profile')),
                        ),
                    ],
                    const SizedBox(width: 8),
                    for (final f in const [
                      ReuseFeature.auto,
                      ReuseFeature.char,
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
                    if (_working)
                      OutlinedButton.icon(
                        key: const ValueKey('reuse-cancel-btn'),
                        onPressed: _cancelScan,
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Cancel'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_working) ...[
                  LinearProgressIndicator(value: _progress?.fraction),
                  if (_progress case final p?)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${p.stage} (${(p.fraction * 100).round()}%)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ],
                if (_error case final e?)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Message(explain(e), icon: Icons.error_outline),
                  ),
                if (!_working && _error == null) ...[
                  if (_scannedPacks.isNotEmpty)
                    () {
                      final ocrWarn = assessCorpusOcrShare(_scannedPacks.values.toList());
                      if (!ocrWarn.hasWarning) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          key: const ValueKey('ocr-uncertainty-banner'),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.errorContainer.withValues(alpha: 0.45),
                            borderRadius: const BorderRadius.all(Radius.circular(8)),
                            border: Border.all(color: colors.error.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.warning_amber_rounded, size: 18, color: colors.error),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  ocrWarn.message,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }(),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${_matches.length} matches · ${_clusters.length} clusters'
                        '${_indexedShingles > 0 ? ' · $_indexedShingles shingles' : ''}'
                        '${_semanticPacksIndexed > 0 ? ' · $_semanticPacksIndexed semantic indexes' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                      ChoiceChip(
                        label: Text('Matches (${_matches.length})'),
                        selected: _viewTab == 0,
                        onSelected: (_) => setState(() => _viewTab = 0),
                      ),
                      ChoiceChip(
                        label: Text('Clusters (${_clusters.length})'),
                        selected: _viewTab == 1,
                        onSelected: (_) => setState(() => _viewTab = 1),
                      ),
                      ChoiceChip(
                        key: const ValueKey('reuse-heatmap-tab'),
                        label: const Text('Heatmap'),
                        selected: _viewTab == 2,
                        onSelected: (_) => setState(() => _viewTab = 2),
                      ),
                      ChoiceChip(
                        key: const ValueKey('reuse-network-tab'),
                        label: const Text('Network'),
                        selected: _viewTab == 3,
                        onSelected: (_) => setState(() => _viewTab = 3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_viewTab == 3)
                    _IntertextNetworkCard(
                      network: buildIntertextualityNetwork(
                        _scannedPacks.values.toList(),
                        reuseMatches: _matches,
                        clusters: _clusters,
                        commonSourceIds: _commonSourceIds,
                        filter: IntertextFilter(
                          evidenceKinds: _netEvidenceKinds,
                          uncertainDirectionOnly: _netUncertainOnly,
                        ),
                      ),
                      activeKinds: _netEvidenceKinds,
                      uncertainOnly: _netUncertainOnly,
                      installedIds: _scannedPacks.keys.toSet(),
                      onToggleKind: (k) => setState(() {
                        if (_netEvidenceKinds.contains(k)) {
                          if (_netEvidenceKinds.length > 1) _netEvidenceKinds.remove(k);
                        } else {
                          _netEvidenceKinds.add(k);
                        }
                      }),
                      onToggleUncertain: (v) => setState(() => _netUncertainOnly = v),
                      onCopyCsv: (csv) {
                        unawaited(Clipboard.setData(ClipboardData(text: csv)));
                        shelf.notices.say('Copied filtered intertextuality network CSV');
                      },
                      onCopyGraphMl: (xml) {
                        unawaited(Clipboard.setData(ClipboardData(text: xml)));
                        shelf.notices.say('Copied filtered intertextuality network GraphML');
                      },
                      onOpenAligned: (edge) => unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ReaderPage(
                              id: edge.sourceId,
                              ref: edge.sourceRef.isEmpty ? null : edge.sourceRef,
                              compared: _scannedPacks.containsKey(edge.targetId)
                                  ? [edge.targetId]
                                  : const [],
                              parallelRef: edge.targetRef.isEmpty ? null : edge.targetRef,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (_matches.isEmpty)
                    Message(
                      (_mode == ReuseMode.paraphrase && _semanticPacksIndexed < 2)
                          ? 'Prepare semantic meaning indexes for at least two selected texts (Search by meaning) to detect paraphrases.'
                          : 'No shared passages found under this recipe.',
                    )
                  else if (_viewTab == 2)
                    _HeatmapCard(
                      heatmap: buildReuseHeatmap(_matches),
                      onCopySvg: (svg) {
                        unawaited(Clipboard.setData(ClipboardData(text: svg)));
                        shelf.notices.say('Copied intertextual reuse heatmap SVG');
                      },
                      onCopyCsv: (csv) {
                        unawaited(Clipboard.setData(ClipboardData(text: csv)));
                        shelf.notices.say('Copied intertextual reuse heatmap CSV');
                      },
                    )
                  else if (_viewTab == 0)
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
                                  _Badge(label: m.tier, color: _tierColor(colors, m.tier)),
                                  _Badge(
                                    label: m.isAttributed ? 'attributed' : 'unattributed',
                                    color: m.isAttributed ? colors.outline : colors.primary,
                                  ),
                                  if (m.commonSource case final cs?)
                                    _Badge(label: 'shared: $cs', color: colors.tertiary),
                                  if (_triage[_matchKey(m)] case final v?)
                                    _Badge(label: v.name, color: colors.secondary),
                                  Text(
                                    'score ${m.score.toStringAsFixed(1)} · '
                                    'sig ${m.significance.toStringAsFixed(1)} · '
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
                                  TextButton(
                                    onPressed: () => unawaited(
                                      _recordTriage(shelf, m, ReuseVerdict.falsePositive),
                                    ),
                                    child: const Text('False positive'),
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
                                  if (_scannedPacks.containsKey(m.sourceId) &&
                                      _scannedPacks.containsKey(m.targetId))
                                    () {
                                      final prompt = buildReuseVerificationPrompt(
                                        m,
                                        sourceInfo: _scannedPacks[m.sourceId]!.info,
                                        targetInfo: _scannedPacks[m.targetId]!.info,
                                      );
                                      return Tooltip(
                                        message: prompt.allowed
                                            ? 'Copy opt-in AI triage prompt (mark outputs ai-generated / unreviewed)'
                                            : prompt.blockedReason ?? 'Blocked by source licence',
                                        child: TextButton.icon(
                                          icon: Icon(
                                            prompt.allowed
                                                ? Icons.psychology_alt_outlined
                                                : Icons.lock_outline,
                                            size: 16,
                                          ),
                                          label: Text(
                                            prompt.allowed ? 'AI triage prompt' : 'AI blocked',
                                          ),
                                          onPressed: prompt.allowed
                                              ? () {
                                                  final payload =
                                                      'SYSTEM:\n${prompt.systemPrompt}\n\n'
                                                      'USER:\n${prompt.userPrompt}';
                                                  unawaited(
                                                    Clipboard.setData(ClipboardData(text: payload)),
                                                  );
                                                  shelf.notices.say(
                                                    'Copied licence-screened AI triage prompt (mark results ai-generated / unreviewed)',
                                                  );
                                                }
                                              : null,
                                        ),
                                      );
                                    }(),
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
                                language: _langFor(m.sourceId),
                                onOpen: () =>
                                    unawaited(openReader(context, m.sourceId, ref: m.sourceRef)),
                              ),
                              const Divider(height: 14),
                              _SnippetRow(
                                label: '${_titleFor(m.targetId)} · ${m.targetRef}',
                                text: m.targetText,
                                language: _langFor(m.targetId),
                                onOpen: () =>
                                    unawaited(openReader(context, m.targetId, ref: m.targetRef)),
                              ),
                              if (m.alignment.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _AlignmentDiffStrip(ops: m.alignment),
                              ],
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
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Cluster #${c.id} · ${c.members.length} passages '
                                    '(${c.edges.length} links · density ${(c.density * 100).round()}%)',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  if (c.commonSource case final cs?)
                                    _Badge(label: 'shared: $cs', color: colors.tertiary),
                                  TextButton.icon(
                                    key: ValueKey('cluster-msa-${c.id}'),
                                    icon: Icon(
                                      _expandedClusterMsa.contains(c.id)
                                          ? Icons.view_headline
                                          : Icons.align_horizontal_left,
                                      size: 16,
                                    ),
                                    label: Text(
                                      _expandedClusterMsa.contains(c.id)
                                          ? 'Hide consensus'
                                          : 'Consensus MSA',
                                    ),
                                    onPressed: () => setState(() {
                                      if (!_expandedClusterMsa.remove(c.id)) {
                                        _expandedClusterMsa.add(c.id);
                                      }
                                    }),
                                  ),
                                ],
                              ),
                              if (_expandedClusterMsa.contains(c.id)) ...[
                                const SizedBox(height: 8),
                                _ClusterConsensusView(
                                  alignment: alignReuseCluster(c, _scannedPacks),
                                  titleFor: _titleFor,
                                  onCopyMarkdown: (md) {
                                    unawaited(Clipboard.setData(ClipboardData(text: md)));
                                    shelf.notices.say(
                                      'Copied Cluster #${c.id} consensus alignment Markdown',
                                    );
                                  },
                                ),
                              ],
                              const SizedBox(height: 8),
                              for (final (idx, mem) in c.members.indexed) ...[
                                if (idx > 0) const Divider(height: 12),
                                _SnippetRow(
                                  label: '${_titleFor(mem.packId)} · ${mem.ref}',
                                  text: mem.text,
                                  language: _langFor(mem.packId),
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

  Future<void> _showSidecarIndexDialog(BuildContext context, Shelf shelf) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _SidecarIndexDialog(shelf: shelf),
    );
  }

  Future<void> _showAdjudicateDialog(BuildContext context, Shelf shelf) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AdjudicateDialog(shelf: shelf, matches: _matches, packsById: _scannedPacks),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      child: Text(label, style: theme.textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}

class _AlignmentDiffStrip extends StatelessWidget {
  const _AlignmentDiffStrip({required this.ops});

  final List<AlignmentOp> ops;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final op in ops.take(36))
          () {
            final (text, bg, fg) = switch (op.kind) {
              AlignmentKind.match => (
                op.target,
                colors.primary.withValues(alpha: 0.10),
                colors.onSurface,
              ),
              AlignmentKind.fuzzy => (
                '${op.source}≈${op.target}',
                colors.tertiary.withValues(alpha: 0.16),
                colors.tertiary,
              ),
              AlignmentKind.substitute => (
                '${op.source}→${op.target}',
                colors.error.withValues(alpha: 0.12),
                colors.error,
              ),
              AlignmentKind.deleteSource => (
                '−${op.source}',
                colors.error.withValues(alpha: 0.10),
                colors.error,
              ),
              AlignmentKind.insertTarget => (
                '+${op.target}',
                colors.secondary.withValues(alpha: 0.14),
                colors.secondary,
              ),
            };
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
              child: Text(text, style: theme.textTheme.labelSmall?.copyWith(color: fg)),
            );
          }(),
      ],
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

class _ClusterConsensusView extends StatelessWidget {
  const _ClusterConsensusView({
    required this.alignment,
    required this.titleFor,
    required this.onCopyMarkdown,
  });

  final ClusterAlignment alignment;
  final String Function(String packId) titleFor;
  final ValueChanged<String> onCopyMarkdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (alignment.witnesses.isEmpty || alignment.consensusTokens.isEmpty) {
      return Text('No tokens to align.', style: theme.textTheme.bodySmall);
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Consensus (${alignment.consensusTokens.length} cols · '
                  '${(alignment.meanAgreement * 100).round()}% mean agreement)',
                  style: theme.textTheme.labelMedium?.copyWith(color: colors.primary),
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.copy_all_outlined, size: 15),
                label: const Text('Copy MSA'),
                onPressed: () => onCopyMarkdown(alignment.toMarkdown()),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var c = 0; c < alignment.consensusTokens.length && c < 40; c++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: alignment.columnAgreement[c] >= 0.999
                        ? colors.primary.withValues(alpha: 0.14)
                        : colors.tertiary.withValues(alpha: 0.16),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                  child: Text(
                    alignment.consensusTokens[c].isEmpty ? '—' : alignment.consensusTokens[c],
                    style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const Divider(height: 12),
          for (final row in alignment.witnesses) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${row.year != null ? '[${row.year}] ' : ''}${titleFor(row.packId)} · '
                '${row.ref} (${(row.agreementRate * 100).round()}%)',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (var c = 0; c < row.tokens.length && c < 40; c++)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: row.matchesConsensus[c]
                          ? colors.surfaceContainerHighest.withValues(alpha: 0.5)
                          : colors.errorContainer.withValues(alpha: 0.65),
                      borderRadius: const BorderRadius.all(Radius.circular(4)),
                    ),
                    child: Text(
                      row.tokens[c].isEmpty ? '—' : row.tokens[c],
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: row.matchesConsensus[c] ? colors.onSurface : colors.onErrorContainer,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _HeatmapCard extends StatelessWidget {
  const _HeatmapCard({required this.heatmap, required this.onCopySvg, required this.onCopyCsv});

  final ReuseHeatmap heatmap;
  final ValueChanged<String> onCopySvg;
  final ValueChanged<String> onCopyCsv;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (heatmap.rows.isEmpty || heatmap.columns.isEmpty) {
      return const Message('No section overlaps to plot.');
    }
    return Card(
      key: const ValueKey('reuse-heatmap-card'),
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
                  'Intertextual Borrowing Heatmap (${heatmap.rows.length} × ${heatmap.columns.length} sections)',
                  style: theme.textTheme.titleSmall,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.image_outlined, size: 16),
                  label: const Text('Copy Heatmap SVG'),
                  onPressed: () => onCopySvg(heatmap.toSvg()),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.table_chart_outlined, size: 16),
                  label: const Text('Copy Heatmap CSV'),
                  onPressed: () => onCopyCsv(heatmap.toCsv()),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 12,
                dataRowMinHeight: 32,
                dataRowMaxHeight: 36,
                columns: [
                  const DataColumn(label: Text('Source \\ Target')),
                  for (final col in heatmap.columns.take(12))
                    DataColumn(label: Text(col, overflow: TextOverflow.ellipsis)),
                ],
                rows: [
                  for (final row in heatmap.rows.take(15))
                    DataRow(
                      cells: [
                        DataCell(Text(row, style: theme.textTheme.labelSmall)),
                        for (final col in heatmap.columns.take(12))
                          () {
                            final cell = heatmap.cellAt(row, col);
                            final count = cell?.matchCount ?? 0;
                            final alpha = heatmap.maxCount > 0
                                ? (0.12 + 0.68 * (count / heatmap.maxCount)).clamp(0.0, 0.8)
                                : 0.0;
                            return DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: count > 0
                                      ? colors.primary.withValues(alpha: alpha)
                                      : colors.surfaceContainerHighest.withValues(alpha: 0.3),
                                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                                ),
                                child: Text(
                                  count > 0 ? '$count' : '·',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: count > 0 && alpha > 0.45
                                        ? colors.onPrimary
                                        : colors.onSurface,
                                    fontWeight: count > 0 ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ),
                            );
                          }(),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidecarIndexDialog extends StatefulWidget {
  const _SidecarIndexDialog({required this.shelf});

  final Shelf shelf;

  @override
  State<_SidecarIndexDialog> createState() => _SidecarIndexDialogState();
}

class _SidecarIndexDialogState extends State<_SidecarIndexDialog> {
  final TextEditingController _queryController = TextEditingController(
    text: 'pos=VERB & feat.Voice=Pass',
  );
  Map<String, Object?>? _status;
  List<String> _hits = const [];
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final mgr = LibraryIndexManager(widget.shelf);
    final st = await mgr.status();
    if (mounted) setState(() => _status = st);
  }

  Future<void> _buildIndexes() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final packs = <Pack>[];
      for (final item in widget.shelf.items) {
        if (!isText(item.info)) continue;
        packs.add(await widget.shelf.openTransient(item.info.id));
      }
      final mgr = LibraryIndexManager(widget.shelf);
      final cidx = await mgr.buildCorpusIndex(packs);
      final ridx = await mgr.buildReuseIndex(packs);
      await _refresh();
      if (mounted) {
        setState(() {
          _message =
              'Built .folio-cidx (${cidx.stats.indexedPacks} indexed, ${cidx.stats.reusedPacks} reused) '
              'and .folio-ridx (${ridx.stats.indexedPacks} indexed, ${ridx.stats.reusedPacks} reused).';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _message = explain(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runQuery() async {
    final expr = _queryController.text.trim();
    if (expr.isEmpty) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final mgr = LibraryIndexManager(widget.shelf);
      var cidx = await mgr.openCorpusIndex();
      final packs = <String, Pack>{};
      for (final item in widget.shelf.items) {
        if (!isText(item.info)) continue;
        packs[item.info.id] = await widget.shelf.openTransient(item.info.id);
      }
      if (cidx == null) {
        final built = await mgr.buildCorpusIndex(packs.values.toList());
        cidx = built.index;
        await _refresh();
      }
      final postings = cidx.parseAndQuery(expr, limit: 25);
      final lines = <String>[];
      for (final h in postings) {
        final p = packs[h.packId];
        final ref = p == null ? '' : p.refs[p.passageOf(h.token)];
        final word = p == null ? '' : (p.layer('text')?.value(h.token) ?? '');
        lines.add('${h.packId} $ref [tok ${h.token}]: $word');
      }
      if (mounted) {
        setState(() {
          _hits = lines;
          _message = '${postings.length} hit(s) for "$expr"';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _message = explain(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearIndexes() async {
    setState(() => _busy = true);
    try {
      final mgr = LibraryIndexManager(widget.shelf);
      final removed = await mgr.clear();
      await _refresh();
      if (mounted) {
        setState(() {
          _hits = const [];
          _message = 'Cleared $removed sidecar index file(s).';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final files = ((_status?['files'] as List?) ?? const []).cast<Map<Object?, Object?>>();
    final cidx = _status?['cidx'] as Map<Object?, Object?>?;
    return AlertDialog(
      key: const ValueKey('sidecar-index-dialog'),
      title: const Text('Corpus Sidecar Indexes'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Incremental SHA-256 sidecars (.folio-cidx with decomposed UD feat.* columns and .folio-ridx winnowing shingles).',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              if (files.isEmpty)
                const Text('No sidecar indexes built yet.')
              else ...[
                Text(
                  '${files.length} file(s) · ${_status?['total_bytes'] ?? 0} bytes',
                  style: theme.textTheme.labelMedium,
                ),
                for (final f in files)
                  Text('• ${f['name']} (${f['bytes']} B)', style: theme.textTheme.bodySmall),
                if (cidx != null)
                  Text(
                    'Columns: ${((cidx['columns'] as List?) ?? const []).take(12).join(', ')}',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('sidecar-build-btn'),
                    onPressed: _busy ? null : _buildIndexes,
                    icon: const Icon(Icons.build_outlined, size: 16),
                    label: const Text('Build / Update'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _clearIndexes,
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Clear'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('sidecar-query-field'),
                      controller: _queryController,
                      decoration: const InputDecoration(
                        labelText: 'Quick UD feat.* query',
                        isDense: true,
                      ),
                      onSubmitted: (_) => unawaited(_runQuery()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const ValueKey('sidecar-query-btn'),
                    onPressed: _busy ? null : _runQuery,
                    child: const Text('Query'),
                  ),
                ],
              ),
              if (_busy) ...[const SizedBox(height: 8), const LinearProgressIndicator()],
              if (_message case final msg?) ...[
                const SizedBox(height: 8),
                Text(msg, style: theme.textTheme.bodySmall),
              ],
              for (final line in _hits.take(12))
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(line, style: theme.textTheme.bodySmall),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      ],
    );
  }
}

class _AdjudicateDialog extends StatefulWidget {
  const _AdjudicateDialog({required this.shelf, required this.matches, required this.packsById});

  final Shelf shelf;
  final List<ReuseMatch> matches;
  final Map<String, Pack> packsById;

  @override
  State<_AdjudicateDialog> createState() => _AdjudicateDialogState();
}

class _AdjudicateDialogState extends State<_AdjudicateDialog> {
  final TextEditingController _reviewsController = TextEditingController();
  AdjudicationMergeResult? _merged;
  InterAnnotatorAgreement? _iaa;
  String? _statusMessage;

  @override
  void dispose() {
    _reviewsController.dispose();
    super.dispose();
  }

  void _copyBlindedJsonl() {
    final items = buildBlindedReviewSet(widget.matches, widget.packsById);
    final jsonl = exportBlindedReviewJsonl(items, blinded: true);
    unawaited(Clipboard.setData(ClipboardData(text: jsonl)));
    widget.shelf.notices.say('Copied ${items.length} blinded review item(s) as JSONL');
    setState(() {
      _statusMessage =
          'Exported ${items.length} blinded item(s) with SHA-256 edition stamps (detector scores stripped).';
    });
  }

  void _computeAgreement() {
    try {
      final decisions = parseReviewerDecisions(_reviewsController.text);
      if (decisions.isEmpty) {
        setState(
          () => _statusMessage = 'Paste JSONL, JSON array, or CSV reviewer decisions first.',
        );
        return;
      }
      final merged = mergeReviewerDecisions(
        decisions,
        currentPacks: widget.packsById.isEmpty ? null : widget.packsById,
      );
      final iaa = computeInterAnnotatorAgreement(merged);
      setState(() {
        _merged = merged;
        _iaa = iaa;
        _statusMessage = null;
      });
    } on FormatException catch (e) {
      setState(() => _statusMessage = 'Could not parse reviewer decisions: ${e.message}');
    }
  }

  void _adjudicateSpan(String spanId, String verdict) {
    final cur = _merged;
    if (cur == null) return;
    final nextRecords = [
      for (final r in cur.records)
        if (r.spanId == spanId) r.resolve(verdict: verdict, adjudicator: 'adjudicator') else r,
    ];
    final nextMerged = AdjudicationMergeResult(
      records: nextRecords,
      reviewers: cur.reviewers,
      driftWarnings: cur.driftWarnings,
    );
    setState(() {
      _merged = nextMerged;
      _iaa = computeInterAnnotatorAgreement(nextMerged);
      _statusMessage = 'Adjudicated $spanId -> $verdict (all original reviewer votes preserved).';
    });
  }

  void _copyGoldJson() {
    final cur = _merged;
    if (cur == null) return;
    final gold = buildAdjudicatedGoldSet(cur, packsById: widget.packsById);
    final text = const JsonEncoder.withIndent('  ').convert(gold.toJson());
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    widget.shelf.notices.say('Copied versioned gold JSON with judgments and splits');
  }

  void _copyGoldCsv() {
    final cur = _merged;
    if (cur == null) return;
    final gold = buildAdjudicatedGoldSet(
      cur,
      packsById: widget.packsById.isEmpty ? null : widget.packsById,
    );
    unawaited(Clipboard.setData(ClipboardData(text: gold.toEvalCsv())));
    widget.shelf.notices.say('Copied adjudicated gold CSV (${gold.entries.length} resolved spans)');
    setState(() {
      _statusMessage =
          'Copied held-out gold CSV (${gold.entries.length} resolved, ${gold.unresolvedCount} unresolved; private notes stripped).';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final merged = _merged;
    final iaa = _iaa;

    return AlertDialog(
      key: const ValueKey('adjudicate-dialog'),
      title: const Text('Blinded Review & Adjudication'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Export a shuffled blinded packet (detector scores hidden, SHA-256 digests stamped), '
                'merge offline reviewers without overwriting votes, check edition drift & IAA '
                '(Cohen’s κ, Fleiss’s κ, Krippendorff’s α, span IoU), and export held-out gold sets.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('adjudicate-copy-blind-btn'),
                    onPressed: widget.matches.isEmpty ? null : _copyBlindedJsonl,
                    icon: const Icon(Icons.visibility_off_outlined, size: 16),
                    label: Text('Copy Blinded JSONL (${widget.matches.length})'),
                  ),
                  if (iaa != null)
                    OutlinedButton.icon(
                      key: const ValueKey('adjudicate-copy-iaa-btn'),
                      onPressed: () {
                        unawaited(Clipboard.setData(ClipboardData(text: iaa.toMarkdown())));
                        widget.shelf.notices.say(
                          'Copied Inter-Annotator Agreement Markdown report',
                        );
                      },
                      icon: const Icon(Icons.assessment_outlined, size: 16),
                      label: const Text('Copy IAA Report'),
                    ),
                  if (merged != null)
                    OutlinedButton.icon(
                      key: const ValueKey('adjudicate-copy-gold-btn'),
                      onPressed: _copyGoldCsv,
                      icon: const Icon(Icons.verified_outlined, size: 16),
                      label: const Text('Copy Gold CSV'),
                    ),
                  if (_merged != null)
                    OutlinedButton(
                      key: const ValueKey('adjudicate-copy-gold-json-btn'),
                      onPressed: _copyGoldJson,
                      child: const Text('Copy Gold JSON'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('adjudicate-reviews-field'),
                controller: _reviewsController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Paste offline reviewer decisions (JSONL, JSON array, or CSV)',
                  hintText: 'span_id,reviewer,verdict,source_id,source_ref,target_id,target_ref',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  key: const ValueKey('adjudicate-compute-btn'),
                  onPressed: _computeAgreement,
                  icon: const Icon(Icons.calculate_outlined, size: 16),
                  label: const Text('Merge & Compute Agreement'),
                ),
              ),
              if (_statusMessage case final msg?) ...[
                const SizedBox(height: 8),
                Text(msg, style: theme.textTheme.bodySmall?.copyWith(color: colors.primary)),
              ],
              if (merged != null && iaa != null) ...[
                const Divider(height: 18),
                Text(
                  'Agreement (${iaa.reviewerCount} reviewers · ${iaa.multiRatedSpans}/${iaa.totalSpans} multi-rated): '
                  'Raw ${(iaa.rawAgreement * 100).toStringAsFixed(1)}%'
                  '${iaa.cohensKappa != null ? ' · Cohen κ=${iaa.cohensKappa!.toStringAsFixed(3)}' : ''}'
                  '${iaa.fleissKappa != null ? ' · Fleiss κ=${iaa.fleissKappa!.toStringAsFixed(3)}' : ''}'
                  '${iaa.krippendorffAlpha != null ? ' · Krippendorff α=${iaa.krippendorffAlpha!.toStringAsFixed(3)}' : ''}'
                  '${iaa.meanSpanIou != null ? ' · Span IoU=${(iaa.meanSpanIou! * 100).toStringAsFixed(1)}%' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (merged.driftWarnings.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.errorContainer.withValues(alpha: 0.65),
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edition drift detected (${merged.driftWarnings.length} warning(s)):',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onErrorContainer,
                          ),
                        ),
                        for (final w in merged.driftWarnings.take(4))
                          Text(
                            '• ${w.packId}: ${w.reason}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (merged.conflicts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Disagreements (${merged.conflicts.length}) — tap to adjudicate (preserves votes):',
                    style: theme.textTheme.labelMedium,
                  ),
                  for (final r in merged.conflicts.take(8)) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: const BorderRadius.all(Radius.circular(8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.spanId} (${r.votes.map((v) => '${v.reviewer}=${v.verdict}').join(', ')})'
                            '${r.adjudicatedVerdict != null ? ' → Adjudicated: ${r.adjudicatedVerdict}' : ''}',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final v in const [
                                'confirmed',
                                'allusion',
                                'paraphrase',
                                'sharedSource',
                                'falsePositive',
                              ])
                                ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(v),
                                  selected: r.adjudicatedVerdict == v,
                                  onSelected: (_) => _adjudicateSpan(r.spanId, v),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      ],
    );
  }
}

class _IntertextNetworkCard extends StatelessWidget {
  const _IntertextNetworkCard({
    required this.network,
    required this.activeKinds,
    required this.uncertainOnly,
    required this.installedIds,
    required this.onToggleKind,
    required this.onToggleUncertain,
    required this.onCopyCsv,
    required this.onCopyGraphMl,
    required this.onOpenAligned,
  });

  final IntertextualityNetwork network;
  final Set<IntertextEvidenceKind> activeKinds;
  final bool uncertainOnly;
  final Set<String> installedIds;
  final ValueChanged<IntertextEvidenceKind> onToggleKind;
  final ValueChanged<bool> onToggleUncertain;
  final ValueChanged<String> onCopyCsv;
  final ValueChanged<String> onCopyGraphMl;
  final ValueChanged<IntertextNetworkEdge> onOpenAligned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      key: const ValueKey('reuse-network-card'),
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
                  'Intertextuality Network (${network.nodes.length} nodes · '
                  '${network.edges.length} edges · ${network.unmatchedBridges.length} unmatched)',
                  style: theme.textTheme.titleSmall,
                ),
                OutlinedButton.icon(
                  key: const ValueKey('network-copy-csv-btn'),
                  icon: const Icon(Icons.table_chart_outlined, size: 16),
                  label: const Text('Copy Network CSV'),
                  onPressed: () => onCopyCsv(network.toCsv()),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('network-copy-graphml-btn'),
                  icon: const Icon(Icons.hub_outlined, size: 16),
                  label: const Text('Copy Network GraphML'),
                  onPressed: () => onCopyGraphMl(network.toGraphMl()),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final k in IntertextEvidenceKind.values)
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${k.name} (${network.evidenceCounts[k] ?? 0})'),
                    selected: activeKinds.contains(k),
                    onSelected: (_) => onToggleKind(k),
                  ),
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Uncertain direction'),
                  selected: uncertainOnly,
                  onSelected: onToggleUncertain,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (network.edges.isEmpty)
              Text(
                'No intertextual edges match the active evidence filter.',
                style: theme.textTheme.bodySmall,
              )
            else
              for (final e in network.edges.take(30))
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Badge(
                            label: '${e.evidenceKind.name}:${e.subtype}',
                            color: colors.primary,
                          ),
                          _Badge(
                            label: e.directionStatus.name,
                            color: e.isUncertainDirection ? colors.tertiary : colors.secondary,
                          ),
                          if (e.competingCommonSources.isNotEmpty)
                            _Badge(
                              label: 'common: ${e.competingCommonSources.join(', ')}',
                              color: colors.error,
                            ),
                          if (installedIds.contains(e.sourceId))
                            TextButton.icon(
                              onPressed: () => onOpenAligned(e),
                              icon: const Icon(Icons.compare_arrows, size: 15),
                              label: const Text('Open aligned'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${e.sourceId}${e.sourceRef.isNotEmpty ? ' ${e.sourceRef}' : ''}'
                        '${e.sourceYear != null ? ' [${e.sourceYear}]' : ''} → '
                        '${e.targetId}${e.targetRef.isNotEmpty ? ' ${e.targetRef}' : ''}'
                        '${e.targetYear != null ? ' [${e.targetYear}]' : ''}',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (e.sourceSnippet.isNotEmpty)
                        Text(
                          e.sourceSnippet,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
            if (network.unmatchedBridges.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                'Unmatched external bridges (${network.unmatchedBridges.length})',
                style: theme.textTheme.labelMedium?.copyWith(color: colors.tertiary),
              ),
              for (final u in network.unmatchedBridges.take(8))
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    '• ${u.sourceId} ${u.sourceRef} → ${u.citedTarget} (${u.reason})',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
