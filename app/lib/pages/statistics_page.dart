import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show buildStatisticsReceipt, folioVersionLabel;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/deferred_page.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'benchmark_page.dart';
import 'console_page.dart';
import 'phrases_page.dart';
import 'reader_page.dart';
import 'research_page.dart';
import 'reuse_page.dart' deferred as reuse_page;
import 'search_page.dart';
import 'word_sketch_page.dart' deferred as word_sketch_page;

/// Counts the words of a text, or what stands near the matches of [hits].
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, required this.pack, this.query, this.hits});

  final Pack pack;

  /// What was searched for, with its [hits].
  final String? query;
  final List<Hit>? hits;

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  Pack get _pack => widget.pack;
  late final _statistics = WordStatistics(_pack);
  late final CorpusOcrWarning _ocrWarning = assessCorpusOcrShare([_pack]);
  String? _brushedTerm;
  KwicConcordanceResult? _brushedKwic;

  /// The main parts, if the text has a sensible number of them.
  late final List<String> _parts = () {
    final parts = _pack.parts;
    return parts.length > 1 && parts.length <= 200 ? parts : const <String>[];
  }();

  /// A part to look at, and the id of a text to compare with.
  String? _part, _other;
  Object? _error;
  late List<WordCount> _telling, _frequent;
  final _lexicalFilterController = TextEditingController();
  List<String> _lexicalTerms = const [];
  int _keynessGeneration = 0;
  int _topicGeneration = 0;

  bool _isLexical(FeatureUnit unit) =>
      const {FeatureUnit.auto, FeatureUnit.word, FeatureUnit.lemma}.contains(unit);
  List<String> _termsFor(FeatureUnit unit) => _isLexical(unit) ? _lexicalTerms : const [];
  DispersionResult? _dispersion;
  List<Hit> _effectiveHits = const [];
  CollocationContextResult? _metricContext;
  late final _teiTags = StructureIndex.of(_pack).tags;
  String? _structureTag;
  String _teiGroupBy = 'text';
  String? _teiColBy;
  StructureAggregateResult? _teiAggregate;
  StructureCrossTab? _teiCrossTab;
  late LexicalRichness _richness;
  AssociationMetric _collocMetric = AssociationMetric.logDice;
  List<CollocationScore> _metricCollocs = const [];
  bool _showMetricCollocs = false;
  bool _showCa = false;
  CorrespondenceAnalysisResult? _ca;
  (String?, String?)? _caScope;
  int _caSourceRows = 0;
  bool _showTrends = false;
  bool _trendsByPart = false;
  final TextEditingController _trendsController = TextEditingController();
  WordTrendsResult? _trends;
  bool _showKeyness = false;
  String? _keynessRefId;
  List<Pack> _keynessRefPacks = const [];
  bool _keynessLoading = false;
  FeatureUnit _keynessUnit = FeatureUnit.auto;
  KeynessSort _keynessSort = KeynessSort.logLikelihood;
  KeynessResult? _keyness;
  bool _showNgrams = false;
  int _ngramSize = 3;
  int _ngramSkip = 0;
  final TextEditingController _ngramFilterController = TextEditingController();
  NgramResult? _ngrams;
  bool _showStylometry = false;
  DeltaMetric _styloMetric = DeltaMetric.cosine;
  bool _styloByPart = false;
  bool _styloLoading = false;
  StylometryResult? _stylometry;
  RollingStylometryResult? _rollingStylo;
  bool _showCluster = false;
  DfmClusterMethod _clusterMethod = DfmClusterMethod.ward;
  int _clusterK = 2;
  bool _clusterLoading = false;
  DfmClusterResult? _clusterResult;
  bool _showDiachronic = false;
  int _diachronicBinYears = 100;
  bool _diachronicLoading = false;
  final TextEditingController _diachronicController = TextEditingController();
  DiachronicCorpusResult? _diachronicResult;
  String? _expandedDiachronicKey;
  bool _showTopics = false;
  TopicAlgorithm _topicAlgorithm = TopicAlgorithm.lda;
  TopicUnit _topicUnit = TopicUnit.auto;
  int _topicCount = 3;
  bool _topicsLoading = false;
  TopicModelResult? _topicResult;
  bool _topicDefaults = true;
  final _topicStopsController = TextEditingController();
  Set<String> _topicStops = const {};
  TopicVocabularyProfile? _topicVocabularyProfile;
  bool _showAuthorship = false;
  String _authorshipMode = 'zeta'; // 'zeta' | 'impostors' | 'consensus'
  AuthorshipMetric _authorshipMetric = AuthorshipMetric.cosineDelta;
  String? _authorshipCandidateId;
  bool _authorshipLoading = false;
  CraigsZetaResult? _zetaResult;
  ImpostorsResult? _impostorsResult;
  BootstrapConsensusResult? _consensusResult;
  bool _showGrammar = false;
  String? _grammarRefId;
  bool _grammarLoading = false;
  GrammarProfileResult? _grammarResult;
  bool _showKwic = false;
  KwicSortKey _kwicSort = KwicSortKey.right1;
  KwicConcordanceResult? _kwicBase;
  bool _showWordCloud = false;
  bool _showVocabGrowth = false;
  VocabGrowthResult? _vocabGrowth;
  bool _showMatrix = false;
  FeatureUnit _matrixUnit = FeatureUnit.auto;
  DfmWeighting _matrixWeighting = DfmWeighting.raw;
  bool _matrixByPart = false;
  final _matrixMinDocsController = TextEditingController(text: '1');
  final _matrixMaxDocsController = TextEditingController();
  int _matrixMinDocs = 1;
  int? _matrixMaxDocs;
  DocumentFeatureMatrix? _matrix;
  (List<ShelfItem>, String, List<PackInfo>)? _othersCache;

  @override
  void initState() {
    super.initState();
    _count();
  }

  @override
  void dispose() {
    _lexicalFilterController.dispose();
    _topicStopsController.dispose();
    _matrixMinDocsController.dispose();
    _matrixMaxDocsController.dispose();
    _trendsController.dispose();
    _ngramFilterController.dispose();
    _diachronicController.dispose();
    super.dispose();
  }

  List<int> _passagesOf(String part) {
    final exact = _pack.findExact(part);
    final children = _pack.childrenOf(part);
    if (exact == null) return children;
    if (children.isEmpty) return [exact];
    // Rare: a pack has both an exact ref `part` and sub-refs `part.*`.
    final out = <int>[];
    var inserted = false;
    for (final p in children) {
      if (!inserted && exact < p) {
        out.add(exact);
        inserted = true;
      }
      out.add(p);
    }
    if (!inserted) out.add(exact);
    return out;
  }

  Set<int>? _scopeTokens() => _part == null && _structureTag == null
      ? null
      : SubcorpusSlice(_pack, part: _part, structureSelector: _structureTag).tokens().toSet();

  Map<Pack, Set<int>>? _tokenScope([Set<int>? allowed]) {
    final tokens = allowed ?? _scopeTokens();
    return tokens == null ? null : {_pack: tokens};
  }

  void _count() {
    final allowed = _scopeTokens();
    _richness = lexicalRichness(
      Subcorpus('view', [SubcorpusSlice(_pack, part: _part, structureSelector: _structureTag)]),
    );
    if (_showCa) _computeCa();
    if (_showVocabGrowth) _computeVocabGrowth();
    if (_showMatrix) _computeMatrix();
    if (_structureTag != null) {
      _teiAggregate = aggregateStructure(
        _pack,
        tag: _structureTag!,
        groupBy: _teiGroupBy,
        limit: 25,
      );
      _teiCrossTab = (_teiColBy != null && _teiColBy!.isNotEmpty)
          ? crossTabulateStructure(
              [_pack],
              tag: _structureTag!,
              rowBy: _teiGroupBy,
              colBy: _teiColBy!,
              maxRows: 12,
              maxCols: 8,
            )
          : null;
    } else {
      _teiAggregate = null;
      _teiCrossTab = null;
    }
    if (widget.hits case final hits?) {
      _effectiveHits = hitsInTokenScope(hits, allowed);
      _dispersion = computeDispersion(_pack, _effectiveHits, allowedTokens: allowed);
      _kwicBase = kwicFromHits(
        _pack,
        _effectiveHits,
        allowedTokens: allowed,
        sortBy: KwicSortKey.document,
        limit: 120,
      );
      final result = collocationContextFromHits(
        {_pack: _effectiveHits},
        sortBy: _collocMetric,
        minFreq: 1,
        limit: 25,
        excludeTerms: _lexicalTerms,
        tokenScope: _tokenScope(allowed),
      );
      _metricContext = result;
      _metricCollocs = [for (final row in result.rows) row.score];
      _telling = [
        for (final c in _metricCollocs)
          (
            word: c.word,
            count: c.cooccurrence,
            expected: result.eligibleTokens == 0
                ? 0.0
                : result.contextTokens * c.corpusFreq / result.eligibleTokens,
            weight: c.logLikelihood,
          ),
      ];
      return;
    }
    final passages = _part == null ? null : _passagesOf(_part!);
    _telling = passages == null
        ? const []
        : _statistics.characteristicOf(passages, limit: 40, excludeTerms: _lexicalTerms);
    _frequent = _statistics.frequent(passages: passages, limit: 40, excludeTerms: _lexicalTerms);
    if (_brushedTerm case final term?) {
      _brushedKwic = _computeBrushedKwic(term, allowed);
    }
  }

  String get _metricOption => switch (_collocMetric) {
    AssociationMetric.logDice => 'logdice',
    AssociationMetric.mi => 'mi',
    AssociationMetric.mi3 => 'mi3',
    AssociationMetric.tScore => 'tscore',
    AssociationMetric.logLikelihood => 'll',
  };

  Map<String, Object?> _hitStatisticsReceipt() => {
    'schema': 'folio.reader-hit-textometry',
    'version': 1,
    'engine': folioVersionLabel,
    'input': {
      'id': _pack.info.id,
      'language': _pack.info.language,
      'sha256': sha256.convert(_pack.bytes).toString(),
    },
    'query': widget.query,
    'hit_source': 'supplied-search-hits',
    'source_match_count': widget.hits!.fold<int>(0, (n, h) => n + h.spans.length),
    'scope': {'part': _part, 'structure': _structureTag},
    'settings': {
      'opportunity': 'token-context',
      'window': 5,
      'min_freq': 1,
      'limit': 25,
      'metric': _metricOption,
      'exclude_terms': _lexicalTerms,
    },
    'selected_hits': [
      for (final hit in _effectiveHits)
        {
          'passage': hit.passage,
          'spans': [
            for (final span in hit.spans) {'start': span.start, 'end': span.end},
          ],
        },
    ],
    'collocation_context': collocationContextJson(_metricContext!),
    'dispersion': dispersionJson(_dispersion!),
  };

  void _computeCa() {
    final scope = (_part, _structureTag);
    if (_ca != null && _caScope == scope) return;
    final input = correspondenceInput([_pack], tokenScope: _tokenScope(), maxRows: 24);
    _ca = correspondenceAnalysis(input.table, dims: 2, maxColumns: 60);
    _caSourceRows = input.sourceRows;
    _caScope = scope;
  }

  Map<String, Object?> _buildTextometryReceipt() {
    final allowed = _scopeTokens();
    final hasScope = allowed != null;
    final settings = <String, Object?>{
      'text': _pack.info.id,
      if (_part != null) 'part': _part,
      if (_structureTag != null) 'structure': _structureTag,
      if (widget.query case final q? when q.trim().isNotEmpty) ...{
        'query': q,
        'metric': _metricOption,
        'window': 5,
        'min_freq': 1,
        'limit': 25,
        'opportunity': 'token-context',
      },
      if (_showCa && _ca != null) ...{'ca': 'yes', 'ca_max_rows': 24, 'ca_max_columns': 60},
    };
    final out = <String, Object?>{
      'subcorpus': [
        if (_part != null) 'part:$_part',
        if (_structureTag != null) 'structure:$_structureTag',
      ].join(' & '),
      'richness': {
        'tokens': _richness.tokens,
        'types': _richness.types,
        'hapax': _richness.hapax,
        'ttr': _richness.ttr,
        'mattr': _richness.mattr,
        'mattr_window': _richness.mattrWindow,
      },
      if (_ocrWarning.hasWarning) 'ocr_warning': _ocrWarning.toJson(),
      if (widget.query case final q? when q.trim().isNotEmpty) 'query': q,
      if (_metricContext case final ctx?)
        ...() {
          final exact = collocationContextJson(ctx);
          final rows = exact.remove('rows');
          return {
            'metric': _metricOption,
            'collocation_opportunity': 'token-context',
            'collocation_population': exact,
            'collocations': rows,
          };
        }(),
      if (_dispersion case final disp?) 'dispersion': dispersionJson(disp),
      if (_showCa && _ca != null)
        'correspondence_analysis': {
          'eigenvalues': _ca!.eigenvalues,
          'explained_inertia_pct': _ca!.explainedInertia,
          'total_inertia': _ca!.totalInertia,
          'rows': _ca!.rowCoords,
          'columns': _ca!.colCoords,
          'population': {
            'source_rows': _caSourceRows,
            'row_cap': 24,
            'column_cap': 60,
            'retained_rows': _ca!.retainedRows,
            'retained_columns': _ca!.retainedColumns,
            'excluded_zero_mass_rows': _ca!.excludedRows,
            'input_tokens': _ca!.inputTokens,
            'retained_tokens': _ca!.retainedTokens,
            'feature_unit': 'lemma-else-word-else-form',
            'grouping': 'part',
          },
        },
    };
    final payloadText = jsonEncode(out);
    out['methods_receipt'] = buildStatisticsReceipt(
      'textometry',
      settings,
      {
        'text': [_pack],
      },
      normalization: 'pack-search-fold-v1',
      selection: hasScope
          ? 'scope-original-tokens-contiguous-windows-v1; collocation-candidates-only exclusions'
          : 'collocation-candidates-only; richness/dispersion/CA unfiltered',
      excludeTerms: _lexicalTerms,
      effectiveSelection: hasScope ? {_pack.info.id: allowed.length} : null,
      output: payloadText,
      surface: 'reader',
    );
    return out;
  }

  void _copyTextometryReceipt(Shelf shelf) {
    final encoded = jsonEncode(_buildTextometryReceipt());
    unawaited(Clipboard.setData(ClipboardData(text: encoded)));
    shelf.notices.say('Copied statistics JSON receipt');
  }

  void _computeTrends() {
    if (_trendsController.text.trim().isEmpty && _frequent.isNotEmpty) {
      _trendsController.text = _frequent.take(3).map((w) => w.word).join(', ');
    }
    final queries = _trendsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(4)
        .toList();
    if (queries.isEmpty) {
      _trends = null;
      return;
    }
    _trends = wordTrends(
      [_pack],
      queries,
      segments: 8,
      byPart: _trendsByPart && _parts.length >= 2,
    );
  }

  void _computeVocabGrowth() {
    _vocabGrowth = vocabularyGrowth(
      Subcorpus('view', [SubcorpusSlice(_pack, part: _part, structureSelector: _structureTag)]),
      steps: 20,
    );
  }

  KwicConcordanceResult? _computeBrushedKwic(String term, Set<int>? allowed) {
    try {
      final hits = hitsInTokenScope(Query.parse(term).run(_pack), allowed);
      if (hits.isEmpty) return null;
      return kwicFromHits(_pack, hits, allowedTokens: allowed, sortBy: KwicSortKey.gdex, limit: 8);
    } catch (_) {
      return null;
    }
  }

  void _brushTerm(String rawTerm) {
    final term = rawTerm.trim();
    if (term.isEmpty) return;
    final kwic = _computeBrushedKwic(term, _scopeTokens());
    setState(() {
      _brushedTerm = term;
      _brushedKwic = kwic;
    });
  }

  void _clearBrush() => setState(() {
    _brushedTerm = null;
    _brushedKwic = null;
  });

  Future<void> _computeKeyness(Shelf shelf, String refSpec) async {
    final generation = ++_keynessGeneration;
    setState(() {
      _keyness = null;
      _keynessRefId = refSpec;
      _keynessLoading = true;
      _error = null;
    });
    try {
      final refPacks = <Pack>[];
      var refLabel = refSpec;
      if (refSpec.startsWith('scope:')) {
        final scopeId = refSpec.substring('scope:'.length);
        final scope = shelf.searchScopes.scopeById(scopeId);
        if (scope != null) {
          refLabel = 'Scope: ${scope.name}';
          final lemmasById = {for (final item in shelf.items) item.info.id: item.lemmas};
          final resolved = scope.resolve(shelf.packs, lemmasById: lemmasById);
          for (final info in resolved.matched) {
            if (info.id == _pack.info.id) continue;
            refPacks.add(await shelf.openTransient(info.id));
          }
        }
      } else {
        final pack = await shelf.openTransient(refSpec);
        refLabel = pack.info.shownTitle;
        refPacks.add(pack);
      }
      if (!mounted || generation != _keynessGeneration) return;
      final targetSc = Subcorpus(_pack.info.shownTitle, [
        SubcorpusSlice(_pack, part: _part, structureSelector: _structureTag),
      ]);
      final refSc = Subcorpus.ofPacks(refLabel, refPacks);
      final res = corpusKeyness(
        targetSc,
        refSc,
        unit: _keynessUnit,
        sortBy: _keynessSort,
        limit: 25,
        excludeTerms: _termsFor(_keynessUnit),
      );
      setState(() {
        _keyness = res;
        _keynessRefPacks = refPacks;
        _keynessLoading = false;
      });
    } catch (e) {
      if (mounted && generation == _keynessGeneration) {
        setState(() {
          _error = e;
          _keynessLoading = false;
        });
      }
    }
  }

  void _computeMatrix() {
    _matrix = buildDocumentFeatureMatrix(
      [_pack],
      unit: _matrixUnit,
      weighting: _matrixWeighting,
      byPart: _matrixByPart,
      structure: _structureTag,
      maxFeatures: 250,
      minDocs: _matrixMinDocs,
      maxDocs: _matrixMaxDocs,
      excludeTerms: _termsFor(_matrixUnit),
    );
  }

  void _computeNgrams() {
    _ngrams = corpusNgrams(
      [_pack],
      n: _ngramSize,
      maxSkip: _ngramSkip,
      contains: _ngramFilterController.text.trim(),
      minFreq: 1,
      limit: 25,
      excludeTerms: _lexicalTerms,
    );
  }

  Future<void> _computeStylometry(Shelf shelf, List<PackInfo> others) async {
    setState(() {
      _styloLoading = true;
      _error = null;
    });
    try {
      final useParts = _styloByPart || others.isEmpty;
      final packs = <Pack>[_pack];
      if (!useParts) {
        for (final info in others.take(8)) {
          packs.add(await shelf.openTransient(info.id));
        }
      }
      if (!mounted) return;
      final res = burrowsDeltaPacks(packs, mfw: 100, metric: _styloMetric, byPart: useParts);
      final refs = [for (final p in packs.skip(1)) p];
      RollingStylometryResult? roll;
      if (refs.isNotEmpty && _pack.tokenCount >= 20) {
        final win = math.min(250, math.max(15, _pack.tokenCount ~/ 4));
        final step = math.min(125, math.max(10, win ~/ 2));
        roll = rollingStylometry(
          _pack,
          refs,
          windowTokens: win,
          stepTokens: step,
          mfw: 100,
          metric: _styloMetric,
        );
      }
      setState(() {
        _stylometry = res;
        _rollingStylo = roll;
        _styloLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _styloLoading = false;
        });
      }
    }
  }

  Future<void> _computeCluster(Shelf shelf, List<PackInfo> others) async {
    setState(() {
      _clusterLoading = true;
      _error = null;
    });
    try {
      final useParts = others.isEmpty;
      final packs = <Pack>[_pack];
      if (!useParts) {
        for (final info in others.take(12)) {
          packs.add(await shelf.openTransient(info.id));
        }
      }
      if (!mounted) return;
      final dfm = buildDocumentFeatureMatrix(
        packs,
        unit: FeatureUnit.auto,
        weighting: DfmWeighting.tfidf,
        byPart: useParts,
        maxFeatures: 200,
      );
      final res = clusterDfm(dfm, method: _clusterMethod, k: _clusterK);
      setState(() {
        _clusterResult = res;
        _clusterLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _clusterLoading = false;
        });
      }
    }
  }

  Future<void> _computeDiachronic(Shelf shelf, List<PackInfo> others) async {
    if (_diachronicController.text.trim().isEmpty) {
      final seed = (widget.query != null && widget.query!.trim().isNotEmpty)
          ? widget.query!.trim()
          : _frequent.take(2).map((w) => w.word).join(', ');
      _diachronicController.text = seed;
    }
    final raw = _diachronicController.text.trim();
    final sep = raw.contains(';') ? ';' : ',';
    final queries = [
      for (final q in raw.split(sep))
        if (q.trim().isNotEmpty) q.trim(),
    ].take(4).toList();
    if (queries.isEmpty) {
      setState(() => _diachronicResult = null);
      return;
    }
    setState(() {
      _diachronicLoading = true;
      _error = null;
    });
    try {
      final packs = <Pack>[_pack];
      for (final info in others.take(24)) {
        packs.add(await shelf.openTransient(info.id));
      }
      if (!mounted) return;
      final res = analyzeDiachronicCorpus(packs, queries, binYears: _diachronicBinYears);
      setState(() {
        _diachronicResult = res;
        _diachronicLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _diachronicLoading = false;
        });
      }
    }
  }

  Future<void> _computeTopics(Shelf shelf, List<PackInfo> others) async {
    final generation = ++_topicGeneration;
    setState(() {
      _topicResult = null;
      _topicsLoading = true;
      _error = null;
    });
    try {
      final packs = <String, Pack>{_pack.info.id: _pack};
      for (final info in others.take(16)) {
        packs[info.id] = await shelf.openTransient(info.id);
      }
      if (!mounted || generation != _topicGeneration) return;
      final res = fitTopicModel(
        packs,
        algorithm: _topicAlgorithm,
        topicCount: _topicCount,
        unit: _topicUnit,
        removeStopwords: _topicDefaults,
        stopwords: _topicStops,
        vocabularyProfile: _topicVocabularyProfile,
        iterations: 60,
        seed: 42,
      );
      setState(() {
        _topicResult = res;
        _topicsLoading = false;
      });
    } catch (e) {
      if (mounted && generation == _topicGeneration) {
        setState(() {
          _error = e;
          _topicsLoading = false;
        });
      }
    }
  }

  Future<void> _computeAuthorship(Shelf shelf, List<PackInfo> others) async {
    if (others.isEmpty) {
      setState(() {
        _zetaResult = null;
        _impostorsResult = null;
        _consensusResult = null;
      });
      return;
    }
    setState(() {
      _authorshipLoading = true;
      _error = null;
    });
    try {
      final candidateId =
          _authorshipCandidateId != null && others.any((o) => o.id == _authorshipCandidateId)
          ? _authorshipCandidateId!
          : others.first.id;
      _authorshipCandidateId = candidateId;

      final opened = <String, Pack>{};
      for (final info in others.take(16)) {
        opened[info.id] = await shelf.openTransient(info.id);
      }
      if (!mounted) return;

      if (_authorshipMode == 'zeta') {
        final candPack = opened[candidateId]!;
        final res = computeCraigsZeta(
          primaryPacks: {_pack.info.id: _pack},
          secondaryPacks: {candidateId: candPack},
          primaryLabel: _pack.info.title,
          secondaryLabel: candPack.info.title,
          sliceTokens: 150,
          limit: 15,
        );
        setState(() {
          _zetaResult = res;
          _authorshipLoading = false;
        });
      } else if (_authorshipMode == 'impostors') {
        final candPack = opened[candidateId]!;
        final impPacks = <String, Pack>{
          for (final e in opened.entries)
            if (e.key != candidateId) e.key: e.value,
        };
        if (impPacks.isEmpty) {
          setState(() {
            _impostorsResult = null;
            _authorshipLoading = false;
          });
          return;
        }
        final res = verifyAuthorshipImpostors(
          disputedId: _pack.info.id,
          disputedPack: _pack,
          candidatePacks: {candidateId: candPack},
          impostorPacks: impPacks,
          metric: _authorshipMetric,
          iterations: 60,
          mfw: 150,
          seed: 42,
        );
        setState(() {
          _impostorsResult = res;
          _authorshipLoading = false;
        });
      } else {
        final grouped = <String, Map<String, Pack>>{};
        for (final e in opened.entries) {
          final a = e.value.info.author?.trim();
          final label = (a != null && a.isNotEmpty) ? a : e.key;
          grouped.putIfAbsent(label, () => {})[e.key] = e.value;
        }
        if (grouped.length < 2) {
          setState(() {
            _consensusResult = null;
            _authorshipLoading = false;
          });
          return;
        }
        final res = bootstrapConsensusStylometry(
          disputedId: _pack.info.id,
          disputedPack: _pack,
          candidateAuthors: grouped,
          metric: _authorshipMetric,
          mfwBands: const [50, 100, 150, 200],
          bootstrapSamples: 30,
          seed: 42,
        );
        setState(() {
          _consensusResult = res;
          _authorshipLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _authorshipLoading = false;
        });
      }
    }
  }

  Future<void> _computeGrammar(Shelf shelf, List<PackInfo> others) async {
    setState(() {
      _grammarLoading = true;
      _error = null;
    });
    try {
      final refPacks = <Pack>[];
      if (_grammarRefId != null && others.any((o) => o.id == _grammarRefId)) {
        refPacks.add(await shelf.openTransient(_grammarRefId!));
      }
      if (!mounted) return;
      final res = profileCorpusGrammar([_pack], referencePacks: refPacks);
      setState(() {
        _grammarResult = res;
        _grammarLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _grammarLoading = false;
        });
      }
    }
  }

  List<PackInfo> _othersFor(List<ShelfItem> items) {
    final info = _pack.info;
    if (_othersCache case (final cachedItems, final cachedId, final others)
        when identical(cachedItems, items) && cachedId == info.id) {
      return others;
    }
    final lang = info.language.split('-').first;
    final others = [
      for (final i in items)
        if (i.info.id != info.id && isText(i.info) && i.info.language.split('-').first == lang)
          i.info,
    ];
    _othersCache = (items, info.id, others);
    return others;
  }

  Future<void> _compare(String? id) async {
    setState(() {
      _error = null;
      _other = id;
      _part = null;
      _count();
    });
    if (id == null) return;
    try {
      final other = await ShelfScope.of(context).open(id);
      if (!mounted || _other != id) return;
      setState(
        () => _telling = WordStatistics.characteristic(
          _pack,
          [other],
          limit: 40,
          excludeTerms: _lexicalTerms,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _applyLexicalFilter() {
    try {
      final terms = parseLexicalExclusionTerms(_lexicalFilterController.text);
      final shelf = ShelfScope.of(context);
      setState(() {
        _lexicalTerms = terms;
        _error = null;
        _count();
        if (_showNgrams) _computeNgrams();
        if (_showMatrix) _computeMatrix();
      });
      if (_other != null) unawaited(_compare(_other));
      if (_showKeyness && _keynessRefId != null) {
        unawaited(_computeKeyness(shelf, _keynessRefId!));
      }
    } on FormatException catch (e) {
      ShelfScope.of(context).notices.say(e.message);
    }
  }

  String _name(String part) => shownRef(part, _pack.info.references);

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

  @override
  Widget build(BuildContext context) {
    final info = _pack.info, hits = widget.hits;
    final compact = MediaQuery.sizeOf(context).width < 600;
    void openResearch() {
      final page = ResearchPage(pack: _pack, query: widget.query, structure: _structureTag);
      unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)));
    }

    void openBenchmark() {
      unawaited(
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BenchmarkPage())),
      );
    }

    final others = _othersFor(ShelfScope.of(context).items);
    final suppliedMatches = hits?.fold<int>(0, (n, h) => n + h.spans.length);
    final dispersion = _dispersion;
    final spreadRows =
        dispersion?.parts ?? const <({String part, int matches, int words, double per10k})>[];
    final maxRate = spreadRows.fold<double>(0, (largest, p) => math.max(largest, p.per10k));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.query ?? info.shownTitle, overflow: TextOverflow.ellipsis),
        actions: [
          if (!compact)
            IconButton(
              tooltip: 'Research recipes',
              icon: const Icon(Icons.science_outlined),
              onPressed: openResearch,
            ),
          if (!compact)
            IconButton(
              key: const ValueKey('open-benchmark-suite'),
              tooltip: 'Benchmark suite',
              icon: const Icon(Icons.fact_check_outlined),
              onPressed: openBenchmark,
            ),
          if (!compact)
            IconButton(
              tooltip: 'Lexical exclusions',
              icon: const Icon(Icons.filter_list),
              onPressed: () => unawaited(_openLexicalFilter()),
            ),
          if (!compact)
            IconButton(
              tooltip: 'Copy statistics JSON receipt',
              icon: const Icon(Icons.receipt_long_outlined),
              onPressed: () => _copyTextometryReceipt(ShelfScope.of(context)),
            ),
          IconButton(
            tooltip: 'Workbench Console',
            icon: const Icon(Icons.terminal),
            onPressed: () {
              var cmd = _showMatrix
                  ? 'matrix ${_pack.info.id} unit=${_matrixUnit.name} weighting=${_matrixWeighting.name} format=csv'
                  : (_showKeyness && _keynessRefId != null)
                  ? 'keyness ${_pack.info.id} reference=$_keynessRefId unit=${_keynessUnit.name} sort=${_keynessSort == KeynessSort.welchT ? 'welcht' : 'll'}'
                  : 'textometry ${_pack.info.id}${widget.query != null ? ' query=${jsonEncode(widget.query)}' : ''}';
              final terms = _showMatrix
                  ? _termsFor(_matrixUnit)
                  : (_showKeyness && _keynessRefId != null)
                  ? _termsFor(_keynessUnit)
                  : widget.query != null
                  ? _lexicalTerms
                  : const <String>[];
              if (terms.isNotEmpty) cmd += ' exclude_terms=${jsonEncode(terms.join(','))}';
              if (_showMatrix) {
                if (_matrixByPart) cmd += ' by_part=yes';
                if (_matrixMinDocs != 1) cmd += ' min_docs=$_matrixMinDocs';
                if (_matrixMaxDocs != null) cmd += ' max_docs=$_matrixMaxDocs';
              } else if (!_showKeyness || _keynessRefId == null) {
                if (_part != null) cmd += ' part=${jsonEncode(_part)}';
                if (_structureTag != null) cmd += ' structure=${jsonEncode(_structureTag)}';
                if (widget.query != null) {
                  cmd += ' min_freq=1 limit=25 metric=$_metricOption window=5';
                }
                if (_showCa) cmd += ' ca=yes ca_max_rows=24 ca_max_columns=60';
              }
              unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConsolePage(pack: _pack, initialScript: cmd),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Word Sketch',
            icon: const Icon(Icons.hub_outlined),
            onPressed: () => unawaited(
              pushDeferredPage<void>(
                context,
                load: word_sketch_page.loadLibrary,
                builder: (_) => word_sketch_page.WordSketchPage(
                  pack: _pack,
                  initialWord: widget.query,
                  initialStructure: _structureTag,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Text reuse',
            icon: const Icon(Icons.compare_arrows),
            onPressed: () => unawaited(
              pushDeferredPage<void>(
                context,
                load: reuse_page.loadLibrary,
                builder: (_) => reuse_page.ReusePage(pack: _pack),
              ),
            ),
          ),
          IconButton(
            tooltip: tr('Phrases'),
            icon: const Icon(Icons.repeat),
            onPressed: () => unawaited(
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => PhrasesPage(pack: _pack))),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              if (compact)
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(onPressed: openResearch, child: const Text('Research recipes')),
                    TextButton(onPressed: openBenchmark, child: const Text('Benchmark suite')),
                    TextButton.icon(
                      icon: const Icon(Icons.filter_list),
                      label: const Text('Lexical exclusions'),
                      onPressed: () => unawaited(_openLexicalFilter()),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Copy statistics JSON receipt'),
                      onPressed: () => _copyTextometryReceipt(ShelfScope.of(context)),
                    ),
                  ],
                ),
              if (_lexicalTerms.isNotEmpty)
                Text(
                  'Excluded candidates: ${_lexicalTerms.join(', ')}. Nonlexical layers, stylometry and grammar remain unfiltered.',
                  key: const ValueKey('stats-applied-exclusions'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (hits != null) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_parts.isNotEmpty)
                      DropdownMenu<String?>(
                        key: ValueKey('hit-part $_part'),
                        label: const Text('Part'),
                        initialSelection: _part,
                        requestFocusOnTap: false,
                        dropdownMenuEntries: [
                          const DropdownMenuEntry(value: null, label: 'All parts'),
                          for (final p in _parts) DropdownMenuEntry(value: p, label: _name(p)),
                        ],
                        onSelected: (value) => setState(() {
                          _part = value;
                          _count();
                        }),
                      ),
                    if (_teiTags.isNotEmpty)
                      DropdownMenu<String?>(
                        key: ValueKey('hit-tei $_structureTag'),
                        label: const Text('TEI tag'),
                        initialSelection: _structureTag,
                        requestFocusOnTap: false,
                        dropdownMenuEntries: [
                          const DropdownMenuEntry(value: null, label: 'All text'),
                          for (final t in _teiTags) DropdownMenuEntry(value: t, label: '<$t>'),
                        ],
                        onSelected: (value) => setState(() {
                          _structureTag = value;
                          _count();
                        }),
                      ),
                  ],
                ),
                if (dispersion != null)
                  Text(
                    'Scope: ${dispersion.totalMatches} of $suppliedMatches supplied matches · ${dispersion.totalWords} eligible tokens',
                    key: const ValueKey('hit-scope-summary'),
                  ),
                if (dispersion != null)
                  Text(
                    'Juilland D ${dispersion.juillandD.toStringAsFixed(2)} · Gries DP ${dispersion.griesDP.toStringAsFixed(2)}',
                  ),
                TextButton(
                  onPressed: () {
                    unawaited(
                      Clipboard.setData(
                        ClipboardData(
                          text: const JsonEncoder.withIndent('  ').convert(_hitStatisticsReceipt()),
                        ),
                      ),
                    );
                    ShelfScope.of(context).notices.say('Copied hit statistics JSON');
                  },
                  child: const Text('Copy hit statistics JSON'),
                ),
                const Text(
                  'Uses supplied search hits. Console reruns the query; JSON preserves the exact selected offsets.',
                ),
                if (_metricContext != null || _kwicBase != null) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (_metricContext != null)
                        FilterChip(
                          label: const Text('Association metrics'),
                          selected: _showMetricCollocs,
                          onSelected: (v) => setState(() => _showMetricCollocs = v),
                        ),
                      if (_kwicBase != null)
                        FilterChip(
                          label: const Text('KWIC & dispersion'),
                          selected: _showKwic,
                          onSelected: (v) => setState(() => _showKwic = v),
                        ),
                    ],
                  ),
                  if (_showKwic && _kwicBase != null) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'KWIC displays surrounding document context, including text outside the selected scope.',
                    ),
                    _KwicDispersionCard(
                      pack: _pack,
                      baseResult: _kwicBase!,
                      sortKey: _kwicSort,
                      onSortChanged: (k) => setState(() => _kwicSort = k),
                      onCopyCsv: (csv) {
                        unawaited(Clipboard.setData(ClipboardData(text: csv)));
                        ShelfScope.of(context).notices.say('Copied KWIC concordance CSV');
                      },
                      onCopyCodesJsonl: (jsonl) {
                        unawaited(Clipboard.setData(ClipboardData(text: jsonl)));
                        ShelfScope.of(context).notices.say('Copied concordance codes JSONL');
                      },
                    ),
                  ],
                  if (_showMetricCollocs && _metricContext != null) ...[
                    const SizedBox(height: 12),
                    _Heading(
                      'Collocation association metrics',
                      'Unique eligible lexical tokens near the supplied hits versus the remaining selected text; signed G² is descriptive.',
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final m in AssociationMetric.values)
                          ChoiceChip(
                            label: Text(_metricLabel(m)),
                            selected: _collocMetric == m,
                            onSelected: (_) => setState(() {
                              _collocMetric = m;
                              _count();
                            }),
                          ),
                        TextButton(
                          onPressed: () => _copyTextometryReceipt(ShelfScope.of(context)),
                          child: const Text('Copy collocation JSON receipt'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_metricCollocs.isEmpty)
                      const Text('No candidates in the selected context.'),
                    for (final c in _metricCollocs)
                      InkWell(
                        onTap: () => _search(c.word),
                        child: _Row(
                          Text(
                            c.word,
                            style: readingStyle(context, info.language, 18).copyWith(height: 1.3),
                          ),
                          c.cooccurrence,
                          '${_metricLabel(_collocMetric)} ${_metricValue(c, _collocMetric).toStringAsFixed(2)}',
                        ),
                      ),
                  ],
                ],
                if (!_showMetricCollocs)
                  _Words(
                    tr('Words that often stand near'),
                    'Unique positions within five tokens; expected counts use the selected background.',
                    _telling,
                    info: info,
                    onTap: _search,
                  ),
                if (dispersion != null) ...[
                  const SizedBox(height: 28),
                  _Heading(
                    tr('Where it is found'),
                    '${dispersion.totalMatches} matches · ${dispersion.totalWords} eligible tokens',
                  ),
                  if (spreadRows.length > 200)
                    const Text('Showing the first 200 parts; JSON contains all parts.'),
                  for (final p in spreadRows.take(200))
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Row(
                          Text(_name(p.part)),
                          p.matches,
                          tr('{0} in 10,000 words', [decimal(p.per10k.toStringAsFixed(1))]),
                        ),
                        if (maxRate > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: LinearProgressIndicator(
                              value: (p.per10k / maxRate).clamp(0.0, 1.0),
                              minHeight: 4,
                            ),
                          ),
                      ],
                    ),
                ],
              ] else ...[
                if (_ocrWarning.hasWarning) ...[
                  Container(
                    key: const ValueKey('stats-ocr-warning'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.45),
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _ocrWarning.message,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Theme.of(context).colorScheme.onErrorContainer),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_brushedTerm case final term?) ...[
                  _buildBrushPanel(context, info, term),
                  const SizedBox(height: 12),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    '${grouped(_richness.tokens)} tokens · ${grouped(_richness.types)} types · '
                    '${grouped(_richness.hapax)} hapax · '
                    'TTR ${_richness.ttr.toStringAsFixed(3)} · '
                    'MATTR(${_richness.mattrWindow}) ${_richness.mattr.toStringAsFixed(3)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (_teiTags.isNotEmpty) ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DropdownMenu<String?>(
                        key: ValueKey('tei $_structureTag'),
                        label: const Text('TEI tag'),
                        initialSelection: _structureTag,
                        requestFocusOnTap: false,
                        dropdownMenuEntries: [
                          const DropdownMenuEntry(value: null, label: 'All text'),
                          for (final t in _teiTags) DropdownMenuEntry(value: t, label: '<$t>'),
                        ],
                        onSelected: (t) => setState(() {
                          _structureTag = t;
                          _teiGroupBy = t == 'cit'
                              ? 'bibl/@corresp'
                              : t == 'said'
                              ? '@who'
                              : 'text';
                          _count();
                        }),
                      ),
                      if (_structureTag != null) ...[
                        DropdownMenu<String>(
                          key: ValueKey('group $_teiGroupBy'),
                          label: const Text('Group by'),
                          initialSelection: _teiGroupBy,
                          requestFocusOnTap: false,
                          dropdownMenuEntries: const [
                            DropdownMenuEntry(value: 'text', label: 'text'),
                            DropdownMenuEntry(value: 'part', label: 'part'),
                            DropdownMenuEntry(value: '@type', label: '@type'),
                            DropdownMenuEntry(value: '@corresp', label: '@corresp'),
                            DropdownMenuEntry(value: '@who', label: '@who'),
                            DropdownMenuEntry(value: 'bibl/@corresp', label: 'bibl/@corresp'),
                          ],
                          onSelected: (g) {
                            if (g == null) return;
                            setState(() {
                              _teiGroupBy = g;
                              _count();
                            });
                          },
                        ),
                        DropdownMenu<String?>(
                          key: ValueKey('col $_teiColBy'),
                          label: const Text('Cross-tab'),
                          initialSelection: _teiColBy,
                          requestFocusOnTap: false,
                          dropdownMenuEntries: const [
                            DropdownMenuEntry(value: null, label: 'None'),
                            DropdownMenuEntry(value: 'part', label: 'part'),
                            DropdownMenuEntry(value: '@type', label: '@type'),
                            DropdownMenuEntry(value: '@corresp', label: '@corresp'),
                            DropdownMenuEntry(value: '@who', label: '@who'),
                            DropdownMenuEntry(value: 'bibl/@corresp', label: 'bibl/@corresp'),
                          ],
                          onSelected: (c) => setState(() {
                            _teiColBy = c;
                            _count();
                          }),
                        ),
                      ],
                    ],
                  ),
                  if (_teiCrossTab case final ct? when ct.grandTotal > 0) ...[
                    const SizedBox(height: 12),
                    _TeiCrossTabCard(
                      crossTab: ct,
                      onCopyCsv: (csv) {
                        unawaited(Clipboard.setData(ClipboardData(text: csv)));
                        ShelfScope.of(context).notices.say('Copied TEI cross-tabulation CSV');
                      },
                    ),
                  ],
                  if (_teiAggregate case final agg? when agg.buckets.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Heading(
                              'TEI <${agg.selector}> by ${agg.groupBy}',
                              '${agg.totalMatches} spans · ${agg.distinctGroups} distinct groups',
                            ),
                            for (final b in agg.buckets.take(12))
                              _Row(
                                Text(b.key, overflow: TextOverflow.ellipsis),
                                b.count,
                                '${b.tokens} words',
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
                if (_parts.isNotEmpty) ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DropdownMenu<String?>(
                        key: ValueKey('part $_part'),
                        label: Text(tr('Part')),
                        initialSelection: _part,
                        requestFocusOnTap: false,
                        dropdownMenuEntries: [
                          DropdownMenuEntry(value: null, label: tr('The whole text')),
                          for (final p in _parts) DropdownMenuEntry(value: p, label: _name(p)),
                        ],
                        onSelected: (p) => setState(() {
                          _part = p;
                          _other = null;
                          _error = null;
                          _count();
                        }),
                      ),
                      if (_parts.length >= 2)
                        FilterChip(
                          label: const Text('Correspondence Analysis'),
                          selected: _showCa,
                          onSelected: (v) => setState(() {
                            _showCa = v;
                            if (v) _computeCa();
                          }),
                        ),
                    ],
                  ),
                  if (_showCa && _ca != null) ...[
                    const SizedBox(height: 16),
                    _CaScatterCard(
                      ca: _ca!,
                      sourceRows: _caSourceRows,
                      selectedTerm: _brushedTerm,
                      onSelectTerm: _brushTerm,
                      onCopyReceipt: () => _copyTextometryReceipt(ShelfScope.of(context)),
                    ),
                  ],
                ],
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  DropdownMenu<String?>(
                    key: ValueKey('other $_other'),
                    label: Text(tr('Compare with')),
                    initialSelection: _other,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: null, label: tr('No other text')),
                      for (final o in others) DropdownMenuEntry(value: o.id, label: o.shownTitle),
                    ],
                    onSelected: _compare,
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Word trends'),
                      selected: _showTrends,
                      onSelected: (v) => setState(() {
                        _showTrends = v;
                        if (v) _computeTrends();
                      }),
                    ),
                    if (others.isNotEmpty || ShelfScope.of(context).searchScopes.scopes.isNotEmpty)
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: const Text('Keywords (G²)'),
                        selected: _showKeyness,
                        onSelected: (v) {
                          setState(() => _showKeyness = v);
                          if (v && _keyness == null && others.isNotEmpty) {
                            unawaited(_computeKeyness(ShelfScope.of(context), others.first.id));
                          }
                        },
                      ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('N-grams & bundles'),
                      selected: _showNgrams,
                      onSelected: (v) => setState(() {
                        _showNgrams = v;
                        if (v) _computeNgrams();
                      }),
                    ),
                    if (others.isNotEmpty || _parts.length >= 2)
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: const Text('Stylometry (Delta)'),
                        selected: _showStylometry,
                        onSelected: (v) {
                          setState(() => _showStylometry = v);
                          if (v && _stylometry == null) {
                            unawaited(_computeStylometry(ShelfScope.of(context), others));
                          }
                        },
                      ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Word cloud'),
                      selected: _showWordCloud,
                      onSelected: (v) => setState(() => _showWordCloud = v),
                    ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Vocabulary growth'),
                      selected: _showVocabGrowth,
                      onSelected: (v) => setState(() {
                        _showVocabGrowth = v;
                        if (v) _computeVocabGrowth();
                      }),
                    ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Matrix / R & Python'),
                      selected: _showMatrix,
                      onSelected: (v) => setState(() {
                        _showMatrix = v;
                        if (v) _computeMatrix();
                      }),
                    ),
                    if (others.isNotEmpty || _parts.length >= 2)
                      FilterChip(
                        key: const ValueKey('stats-cluster-chip'),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: const Text('PCA & Cluster'),
                        selected: _showCluster,
                        onSelected: (v) {
                          setState(() => _showCluster = v);
                          if (v && _clusterResult == null) {
                            unawaited(_computeCluster(ShelfScope.of(context), others));
                          }
                        },
                      ),
                    FilterChip(
                      key: const ValueKey('stats-diachronic-chip'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Diachronic'),
                      selected: _showDiachronic,
                      onSelected: (v) {
                        setState(() => _showDiachronic = v);
                        if (v && _diachronicResult == null) {
                          unawaited(_computeDiachronic(ShelfScope.of(context), others));
                        }
                      },
                    ),
                    FilterChip(
                      key: const ValueKey('stats-topics-chip'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Topics'),
                      selected: _showTopics,
                      onSelected: (v) {
                        setState(() => _showTopics = v);
                        if (v && _topicResult == null) {
                          unawaited(_computeTopics(ShelfScope.of(context), others));
                        }
                      },
                    ),
                    if (others.isNotEmpty)
                      FilterChip(
                        key: const ValueKey('stats-authorship-chip'),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: const Text('Authorship'),
                        selected: _showAuthorship,
                        onSelected: (v) {
                          setState(() => _showAuthorship = v);
                          if (v &&
                              _zetaResult == null &&
                              _impostorsResult == null &&
                              _consensusResult == null) {
                            unawaited(_computeAuthorship(ShelfScope.of(context), others));
                          }
                        },
                      ),
                    FilterChip(
                      key: const ValueKey('stats-grammar-chip'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: const Text('Grammar'),
                      selected: _showGrammar,
                      onSelected: (v) {
                        setState(() => _showGrammar = v);
                        if (v && _grammarResult == null) {
                          unawaited(_computeGrammar(ShelfScope.of(context), others));
                        }
                      },
                    ),
                  ],
                ),
                if (_showTrends) ...[
                  const SizedBox(height: 12),
                  _WordTrendsCard(
                    controller: _trendsController,
                    result: _trends,
                    canUseParts: _parts.length >= 2,
                    byPart: _trendsByPart,
                    onToggleByPart: (v) => setState(() {
                      _trendsByPart = v;
                      _computeTrends();
                    }),
                    onRun: () => setState(_computeTrends),
                  ),
                ],
                if (_showKeyness) ...[
                  const SizedBox(height: 12),
                  _buildKeynessCard(context, ShelfScope.of(context), others, info),
                ],
                if (_showNgrams) ...[
                  const SizedBox(height: 12),
                  _buildNgramsCard(context, ShelfScope.of(context), info),
                ],
                if (_showStylometry) ...[
                  const SizedBox(height: 12),
                  _buildStylometryCard(context, ShelfScope.of(context), others),
                ],
                if (_showWordCloud && _frequent.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _WordCloudCard(words: _frequent.take(36).toList(), info: info, onTap: _brushTerm),
                ],
                if (_showVocabGrowth && _vocabGrowth != null) ...[
                  const SizedBox(height: 12),
                  _VocabGrowthCard(
                    result: _vocabGrowth!,
                    onCopyCsv: (csv) {
                      unawaited(Clipboard.setData(ClipboardData(text: csv)));
                      ShelfScope.of(context).notices.say('Copied vocabulary growth CSV');
                    },
                  ),
                ],
                if (_showMatrix) ...[
                  const SizedBox(height: 12),
                  _buildMatrixCard(context, ShelfScope.of(context)),
                ],
                if (_showCluster) ...[
                  const SizedBox(height: 12),
                  _buildClusterCard(context, ShelfScope.of(context), others),
                ],
                if (_showDiachronic) ...[
                  const SizedBox(height: 12),
                  _buildDiachronicCard(context, ShelfScope.of(context), others),
                ],
                if (_showTopics) ...[
                  const SizedBox(height: 12),
                  _buildTopicsCard(context, ShelfScope.of(context), others),
                ],
                if (_showAuthorship) ...[
                  const SizedBox(height: 12),
                  _buildAuthorshipCard(context, ShelfScope.of(context), others),
                ],
                if (_showGrammar) ...[
                  const SizedBox(height: 12),
                  _buildGrammarCard(context, ShelfScope.of(context), others),
                ],
                if (_error != null)
                  Padding(padding: const EdgeInsets.only(top: 16), child: Text(explain(_error!))),
                const SizedBox(height: 28),
                if (_part != null || _other != null) ...[
                  _Words(
                    tr('Characteristic words'),
                    _part != null
                        ? tr('More frequent here than in the rest of the text.')
                        : tr('More frequent here than in the other text.'),
                    _telling,
                    info: info,
                    onTap: _search,
                  ),
                  const SizedBox(height: 28),
                ],
                _Words(tr('Most frequent words'), null, _frequent, info: info, onTap: _search),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openLexicalFilter() async {
    _lexicalFilterController.text = _lexicalTerms.join(', ');
    final preset = commonFunctionWordsV2(_pack.info.language);
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lexical exclusions'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const ValueKey('stats-lexical-exclusions'),
                controller: _lexicalFilterController,
                decoration: const InputDecoration(
                  labelText: 'Exclude words (optional)',
                  hintText: 'Comma-separated words or lemmas',
                ),
                onSubmitted: (_) => Navigator.pop(dialogContext, true),
              ),
              if (preset.isNotEmpty)
                TextButton(
                  onPressed: () => _lexicalFilterController.text = preset.join(', '),
                  child: const Text('Use common function words'),
                ),
              const Text(
                'Optional exclusions do not change counts or positions. Nonlexical layers, stylometry and grammar remain unfiltered.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              _lexicalFilterController.clear();
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Clear exclusions'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Apply exclusions'),
          ),
        ],
      ),
    );
    if (mounted && apply == true) _applyLexicalFilter();
  }

  Widget _buildBrushPanel(BuildContext context, PackInfo info, String term) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final kwic = _brushedKwic;
    return Card(
      key: const ValueKey('visual-brush-panel'),
      color: colors.primaryContainer.withValues(alpha: 0.25),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.brush_outlined, size: 18, color: colors.primary),
                Text(
                  'Brushed: $term',
                  style: theme.textTheme.titleSmall?.copyWith(color: colors.primary),
                ),
                ActionChip(
                  avatar: const Icon(Icons.hub_outlined, size: 16),
                  label: const Text('Word Sketch'),
                  onPressed: () => unawaited(
                    pushDeferredPage<void>(
                      context,
                      load: word_sketch_page.loadLibrary,
                      builder: (_) =>
                          word_sketch_page.WordSketchPage(pack: _pack, initialWord: term),
                    ),
                  ),
                ),
                ActionChip(
                  avatar: const Icon(Icons.show_chart, size: 16),
                  label: const Text('Trends'),
                  onPressed: () => setState(() {
                    _trendsController.text = term;
                    _showTrends = true;
                    _computeTrends();
                  }),
                ),
                ActionChip(
                  avatar: const Icon(Icons.search, size: 16),
                  label: const Text('Full search'),
                  onPressed: () => _search(term),
                ),
                IconButton(
                  tooltip: 'Clear brush',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: _clearBrush,
                ),
              ],
            ),
            if (kwic != null && kwic.lines.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'GDEX KWIC (${kwic.totalHits} total · tap any line to open in Reader):',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              for (final line in kwic.lines.take(5))
                InkWell(
                  onTap: () => unawaited(openReader(context, _pack.info.id, ref: line.ref)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text.rich(
                      TextSpan(
                        style: theme.textTheme.bodySmall,
                        children: [
                          TextSpan(
                            text: '${line.ref}  ',
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                          TextSpan(text: '${line.leftTokens.join(' ')} '),
                          TextSpan(
                            text: line.nodeTokens.join(' '),
                            style: TextStyle(fontWeight: FontWeight.w700, color: colors.primary),
                          ),
                          TextSpan(text: ' ${line.rightTokens.join(' ')}'),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKeynessCard(
    BuildContext context,
    Shelf shelf,
    List<PackInfo> others,
    PackInfo info,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scopes = shelf.searchScopes.scopes;
    final res = _keyness;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'Keywords & Specificities (G² / Log Ratio / Welch t)',
              'Compare this text against a reference edition or saved CAT-07 subcorpus with document dispersion and a Volcano plot.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final o in others.take(8))
                  ChoiceChip(
                    label: Text(o.shownTitle),
                    selected: _keynessRefId == o.id,
                    onSelected: (_) => unawaited(_computeKeyness(shelf, o.id)),
                  ),
                for (final sc in scopes)
                  ChoiceChip(
                    avatar: const Icon(Icons.filter_list, size: 16),
                    label: Text('Scope: ${sc.name}'),
                    selected: _keynessRefId == 'scope:${sc.id}',
                    onSelected: (_) => unawaited(_computeKeyness(shelf, 'scope:${sc.id}')),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final u in const [
                  FeatureUnit.auto,
                  FeatureUnit.pos,
                  FeatureUnit.morph,
                  FeatureUnit.bigram,
                ])
                  ChoiceChip(
                    label: Text('unit: ${u.name}'),
                    selected: _keynessUnit == u,
                    onSelected: (_) {
                      setState(() => _keynessUnit = u);
                      if (_keynessRefId != null) {
                        unawaited(_computeKeyness(shelf, _keynessRefId!));
                      }
                    },
                  ),
                for (final s in const [
                  (KeynessSort.logLikelihood, 'Sort: G²'),
                  (KeynessSort.logRatio, 'Sort: LogRatio'),
                  (KeynessSort.welchT, 'Sort: Welch t'),
                ])
                  ChoiceChip(
                    label: Text(s.$2),
                    selected: _keynessSort == s.$1,
                    onSelected: (_) {
                      setState(() => _keynessSort = s.$1);
                      if (_keynessRefId != null) {
                        unawaited(_computeKeyness(shelf, _keynessRefId!));
                      }
                    },
                  ),
              ],
            ),
            if (_keynessLoading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ] else if (res != null) ...[
              const SizedBox(height: 10),
              Text(
                '${res.targetName} (${res.targetTokens} tok, ${res.targetSegments} segs) '
                'vs ${res.referenceName} (${res.referenceTokens} tok)',
                style: theme.textTheme.bodySmall,
              ),
              TextButton(
                onPressed: () {
                  final terms = _termsFor(_keynessUnit);
                  final allowed = _scopeTokens();
                  final payload = <String, Object?>{
                    ...res.toJson(),
                    'exclude_terms': terms,
                    'methods_receipt': buildStatisticsReceipt(
                      'keyness',
                      {
                        'text': _pack.info.id,
                        if (_keynessRefId != null) 'reference': _keynessRefId,
                        'unit': _keynessUnit.name,
                        'sort': _keynessSort.name,
                        if (_part != null) 'part': _part,
                        if (_structureTag != null) 'structure': _structureTag,
                      },
                      {
                        'target': [_pack],
                        'reference': _keynessRefPacks,
                      },
                      normalization: 'pack-search-fold-v1',
                      selection: _isLexical(_keynessUnit)
                          ? 'lexical-exclusions-applied'
                          : 'unfiltered-nonlexical-unit',
                      excludeTerms: terms,
                      effectiveSelection: allowed == null ? null : {_pack.info.id: allowed.length},
                      surface: 'reader',
                    ),
                  };
                  unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(payload))));
                  shelf.notices.say('Copied keyness JSON receipt');
                },
                child: const Text('Copy keyness JSON receipt'),
              ),
              if (res.items.length >= 2) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 150,
                  child: CustomPaint(
                    painter: _VolcanoPlotPainter(
                      items: res.items,
                      posColor: colors.primary,
                      negColor: colors.tertiary,
                      axisColor: colors.outlineVariant,
                      textColor: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              if (res.items.isEmpty)
                const Text('No keywords above frequency threshold.')
              else
                for (final item in res.items.take(15))
                  InkWell(
                    onTap: () => _brushTerm(item.term),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.term,
                              style: readingStyle(context, info.language, 16).copyWith(height: 1.2),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${item.targetCount}:${item.referenceCount} · '
                            'G² ${item.logLikelihood >= 0 ? '+' : ''}${item.logLikelihood.toStringAsFixed(1)} · '
                            'LR ${item.logRatio >= 0 ? '+' : ''}${item.logRatio.toStringAsFixed(1)} · '
                            'Rng ${item.targetRangePct.round()}% · DP ${item.griesDp.toStringAsFixed(2)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: item.logLikelihood >= 0 ? colors.primary : colors.tertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  void _applyMatrixDocumentFrequency(Shelf shelf) {
    final minRaw = _matrixMinDocsController.text.trim();
    final maxRaw = _matrixMaxDocsController.text.trim();
    final min = int.tryParse(minRaw);
    final max = int.tryParse(maxRaw);
    if (min == null || min < 1 || (maxRaw.isNotEmpty && (max == null || max < min))) {
      shelf.notices.say(
        'Use a minimum of at least one document, and an optional maximum not below it.',
      );
      return;
    }
    setState(() {
      _matrixMinDocs = min;
      _matrixMaxDocs = max;
      _computeMatrix();
    });
  }

  Widget _buildMatrixCard(BuildContext context, Shelf shelf) {
    final theme = Theme.of(context);
    final dfm = _matrix;
    void copy(String label, String payload) {
      unawaited(Clipboard.setData(ClipboardData(text: payload)));
      shelf.notices.say('Copied $label');
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'Document-Feature Matrix & R / Python Export',
              'Export a sparse or dense matrix with docvars metadata and ready-to-run R (quanteda) or Python (pandas) analysis scripts.',
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final u in const [
                  FeatureUnit.auto,
                  FeatureUnit.lemma,
                  FeatureUnit.word,
                  FeatureUnit.pos,
                  FeatureUnit.morph,
                  FeatureUnit.deprel,
                  FeatureUnit.bigram,
                ])
                  ChoiceChip(
                    label: Text(u.name),
                    selected: _matrixUnit == u,
                    onSelected: (_) => setState(() {
                      _matrixUnit = u;
                      _computeMatrix();
                    }),
                  ),
                for (final w in DfmWeighting.values)
                  ChoiceChip(
                    label: Text(w.name),
                    selected: _matrixWeighting == w,
                    onSelected: (_) => setState(() {
                      _matrixWeighting = w;
                      _computeMatrix();
                    }),
                  ),
                if (_parts.length >= 2)
                  FilterChip(
                    label: const Text('Split by parts'),
                    selected: _matrixByPart,
                    onSelected: (v) => setState(() {
                      _matrixByPart = v;
                      _computeMatrix();
                    }),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: _matrixMinDocsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Min documents'),
                    onSubmitted: (_) => _applyMatrixDocumentFrequency(shelf),
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: _matrixMaxDocsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max documents'),
                    onSubmitted: (_) => _applyMatrixDocumentFrequency(shelf),
                  ),
                ),
                TextButton(
                  onPressed: () => _applyMatrixDocumentFrequency(shelf),
                  child: const Text('Apply document frequency'),
                ),
              ],
            ),
            if (dfm != null) ...[
              const SizedBox(height: 10),
              Text(
                '${dfm.documents.length} docs × ${dfm.features.length} features '
                '(${dfm.nonZeroCount} non-zero · ${dfm.unit.name} · ${dfm.weighting.name})',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.table_chart_outlined, size: 16),
                    label: const Text('Copy DFM CSV'),
                    onPressed: () => copy('DFM CSV', dfm.toCsv()),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      final terms = _termsFor(_matrixUnit);
                      final payload = <String, Object?>{
                        ...dfm.toJson(),
                        'methods_receipt': buildStatisticsReceipt(
                          'matrix',
                          {
                            'text': _pack.info.id,
                            'unit': _matrixUnit.name,
                            'weighting': _matrixWeighting.name,
                            'by_part': _matrixByPart ? 'yes' : 'no',
                            'min_docs': _matrixMinDocs,
                            if (_matrixMaxDocs != null) 'max_docs': _matrixMaxDocs,
                            if (_structureTag != null) 'structure': _structureTag,
                          },
                          {
                            'text': [_pack],
                          },
                          normalization: 'pack-search-fold-v1',
                          selection: _isLexical(_matrixUnit)
                              ? 'lexical-exclusions-applied'
                              : 'unfiltered-nonlexical-unit',
                          excludeTerms: terms,
                          output: dfm.toCsv(),
                          surface: 'reader',
                        ),
                      };
                      copy('DFM JSON receipt', jsonEncode(payload));
                    },
                    child: const Text('Copy DFM JSON receipt'),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.grid_on_outlined, size: 16),
                    label: const Text('Copy Matrix Market (.mtx)'),
                    onPressed: () => copy('Matrix Market (.mtx)', dfm.toMatrixMarket()),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.list_alt_outlined, size: 16),
                    label: const Text('Copy Tidy TSV'),
                    onPressed: () => copy('Tidy TSV', dfm.toTidyTsv()),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Copy Docvars CSV'),
                    onPressed: () => copy('Docvars CSV', dfm.toDocvarsCsv()),
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.code, size: 16),
                    label: const Text('Copy R (quanteda)'),
                    onPressed: () => copy('R quanteda script', dfm.toRScript()),
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.code, size: 16),
                    label: const Text('Copy Python (pandas)'),
                    onPressed: () => copy('Python pandas script', dfm.toPythonScript()),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNgramsCard(BuildContext context, Shelf shelf, PackInfo info) {
    final theme = Theme.of(context);
    final res = _ngrams;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'N-grams & Lexical Bundles',
              'Recurring contiguous phrases or skip-grams with dispersion range and PMI.',
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final size in const [2, 3, 4, 5])
                  ChoiceChip(
                    label: Text('$size-gram'),
                    selected: _ngramSize == size,
                    onSelected: (_) => setState(() {
                      _ngramSize = size;
                      _computeNgrams();
                    }),
                  ),
                FilterChip(
                  label: const Text('1-skip'),
                  selected: _ngramSkip == 1,
                  onSelected: (v) => setState(() {
                    _ngramSkip = v ? 1 : 0;
                    _computeNgrams();
                  }),
                ),
                SizedBox(
                  width: 170,
                  child: TextField(
                    key: const ValueKey('ngram-filter-input'),
                    controller: _ngramFilterController,
                    decoration: const InputDecoration(labelText: 'Contains word', isDense: true),
                    onSubmitted: (_) => setState(_computeNgrams),
                  ),
                ),
                if (res != null && res.entries.isNotEmpty)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy CSV'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toCsv())));
                      shelf.notices.say('Copied ${res.entries.length} n-grams as CSV');
                    },
                  ),
                if (res != null)
                  TextButton(
                    onPressed: () {
                      final payload = <String, Object?>{
                        ...res.toJson(),
                        'exclude_terms': _lexicalTerms,
                        'methods_receipt': buildStatisticsReceipt(
                          'ngrams',
                          {
                            'text': _pack.info.id,
                            'n': _ngramSize,
                            'max_skip': _ngramSkip,
                            if (_ngramFilterController.text.trim().isNotEmpty)
                              'contains': _ngramFilterController.text.trim(),
                          },
                          {
                            'text': [_pack],
                          },
                          normalization: 'pack-search-fold-v1',
                          selection: 'lexical-exclusions-applied',
                          excludeTerms: _lexicalTerms,
                          output: res.toCsv(),
                          surface: 'reader',
                        ),
                      };
                      unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(payload))));
                      shelf.notices.say('Copied n-gram JSON receipt');
                    },
                    child: const Text('Copy n-gram JSON receipt'),
                  ),
              ],
            ),
            if (res != null) ...[
              const SizedBox(height: 10),
              if (res.entries.isEmpty)
                const Text('No recurring n-grams found for these settings.')
              else
                for (final e in res.entries.take(15))
                  InkWell(
                    onTap: () => _search('"${e.ngram}"'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.ngram,
                              style: readingStyle(context, info.language, 16).copyWith(height: 1.2),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '×${e.count} · range ${e.range}/${res.rangeUnits} · PMI ${e.pmi.toStringAsFixed(1)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStylometryCard(BuildContext context, Shelf shelf, List<PackInfo> others) {
    final theme = Theme.of(context);
    final res = _stylometry;
    final titleById = {
      _pack.info.id: _pack.info.shownTitle,
      for (final o in others) o.id: o.shownTitle,
    };
    final focusSample = res == null || res.samples.isEmpty
        ? null
        : (res.samples.contains(_pack.info.id) ? _pack.info.id : res.samples.first);
    final nearest = (res != null && focusSample != null)
        ? res.nearestFor(focusSample)
        : const <StylometryNeighbor>[];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'Stylometry (Burrows\'s Delta)',
              'Authorship & stylistic proximity over z-scored Most Frequent Words.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final m in DeltaMetric.values)
                  ChoiceChip(
                    label: Text(switch (m) {
                      DeltaMetric.cosine => 'Cosine Delta',
                      DeltaMetric.classic => 'Classic Delta',
                      DeltaMetric.quadratic => 'Quadratic Delta',
                    }),
                    selected: _styloMetric == m,
                    onSelected: (_) {
                      setState(() => _styloMetric = m);
                      unawaited(_computeStylometry(shelf, others));
                    },
                  ),
                if (_parts.length >= 2 && others.isNotEmpty)
                  FilterChip(
                    label: const Text('Compare parts internally'),
                    selected: _styloByPart,
                    onSelected: (v) {
                      setState(() => _styloByPart = v);
                      unawaited(_computeStylometry(shelf, others));
                    },
                  ),
                if (res != null && res.newick.isNotEmpty)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.account_tree_outlined, size: 16),
                    label: const Text('Copy Newick'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.newick)));
                      shelf.notices.say('Copied stylometric Newick dendrogram');
                    },
                  ),
              ],
            ),
            if (_styloLoading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ] else if (res != null) ...[
              const SizedBox(height: 10),
              Text(
                '${res.samples.length} samples · ${res.features.length} MFW · '
                'closest to ${titleById[focusSample] ?? focusSample ?? ''}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              for (final n in nearest.take(10))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          titleById[n.sample] ?? n.sample,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text('Δ ${n.distance.toStringAsFixed(3)}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              if (_rollingStylo case final roll? when roll.windows.isNotEmpty) ...[
                const Divider(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Rolling Stylometry (${roll.windows.length} windows · ${roll.shifts.length} style shift(s))',
                      style: theme.textTheme.titleSmall,
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.table_chart_outlined, size: 15),
                      label: const Text('Copy Rolling CSV'),
                      onPressed: () {
                        unawaited(Clipboard.setData(ClipboardData(text: roll.toCsv())));
                        shelf.notices.say('Copied rolling stylometry CSV');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final w in roll.windows.take(24))
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          'W${w.windowIndex} [${w.startRef}]: ${titleById[w.winnerId] ?? w.winnerId}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
                if (roll.shifts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Shifts: ${roll.shifts.take(6).map((s) => '${s.ref} (${s.fromId}→${s.toId})').join(' · ')}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildClusterCard(BuildContext context, Shelf shelf, List<PackInfo> others) {
    final theme = Theme.of(context);
    final res = _clusterResult;
    final pca = res?.pca;
    return Card(
      key: const ValueKey('stats-cluster-card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'PCA & Document Clustering',
              'Principal Component Analysis with feature loadings, Silhouette score, and hierarchical / K-Means++ clustering.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final m in DfmClusterMethod.values)
                  ChoiceChip(
                    label: Text(m.name),
                    selected: _clusterMethod == m,
                    onSelected: (_) {
                      setState(() => _clusterMethod = m);
                      unawaited(_computeCluster(shelf, others));
                    },
                  ),
                for (final k in const [2, 3, 4])
                  ChoiceChip(
                    label: Text('k=$k'),
                    selected: _clusterK == k,
                    onSelected: (_) {
                      setState(() => _clusterK = k);
                      unawaited(_computeCluster(shelf, others));
                    },
                  ),
                if (res != null)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.table_chart_outlined, size: 16),
                    label: const Text('Copy CSV'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toCsv())));
                      shelf.notices.say('Copied clustering & PCA CSV');
                    },
                  ),
                if (res?.newick case final nwk? when nwk.isNotEmpty)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.account_tree_outlined, size: 16),
                    label: const Text('Copy Newick'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: nwk)));
                      shelf.notices.say('Copied clustering Newick dendrogram');
                    },
                  ),
              ],
            ),
            if (_clusterLoading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ] else if (res != null) ...[
              const SizedBox(height: 10),
              Text(
                'Silhouette ${res.silhouetteScore.toStringAsFixed(3)} · '
                '${res.clusters.length} cluster(s)'
                '${pca != null && pca.explainedVarianceRatio.isNotEmpty ? ' · PC1 ${(pca.explainedVarianceRatio[0] * 100).toStringAsFixed(1)}%' : ''}'
                '${pca != null && pca.explainedVarianceRatio.length > 1 ? ' / PC2 ${(pca.explainedVarianceRatio[1] * 100).toStringAsFixed(1)}%' : ''}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (final c in res.clusters)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cluster ${c.clusterId} (${c.memberIds.length}): ${c.memberIds.join(', ')}',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (c.topFeatures.isNotEmpty)
                        Text(
                          'Distinctive features: ${c.topFeatures.join(', ')}',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              if (pca != null && pca.topPositiveLoadings.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'PC1 top feature loadings (tap to brush KWIC):',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final l in pca.topPositiveLoadings.first.take(5))
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('+${l.feature} (${l.loading.toStringAsFixed(2)})'),
                        onPressed: () => _brushTerm(l.feature),
                      ),
                    if (pca.topNegativeLoadings.isNotEmpty)
                      for (final l in pca.topNegativeLoadings.first.take(5))
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text('${l.feature} (${l.loading.toStringAsFixed(2)})'),
                          onPressed: () => _brushTerm(l.feature),
                        ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDiachronicCard(BuildContext context, Shelf shelf, List<PackInfo> others) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final res = _diachronicResult;
    return Card(
      key: const ValueKey('stats-diachronic-card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'Diachronic Corpus Explorer',
              'Track vocabulary, lemmas, or CQP constructions across chronological bins with '
                  'explicit gaps, undated-text disclosure, 95% confidence intervals, and OLS/Pettitt shifts.',
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('stats-diachronic-query'),
                    controller: _diachronicController,
                    decoration: const InputDecoration(
                      labelText: 'Queries (comma or semicolon separated)',
                      isDense: true,
                    ),
                    onSubmitted: (_) => unawaited(_computeDiachronic(shelf, others)),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  key: const ValueKey('stats-diachronic-run'),
                  onPressed: _diachronicLoading
                      ? null
                      : () => unawaited(_computeDiachronic(shelf, others)),
                  child: const Text('Analyze'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final w in const [50, 100, 200])
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${w}y bins'),
                    selected: _diachronicBinYears == w,
                    onSelected: (_) {
                      setState(() => _diachronicBinYears = w);
                      unawaited(_computeDiachronic(shelf, others));
                    },
                  ),
                if (res != null) ...[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.table_chart_outlined, size: 16),
                    label: const Text('Copy CSV'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toCsv())));
                      shelf.notices.say('Copied diachronic frequency CSV');
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.image_outlined, size: 16),
                    label: const Text('Copy SVG'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toSvg())));
                      shelf.notices.say('Copied diachronic chart SVG');
                    },
                  ),
                ],
              ],
            ),
            if (_diachronicLoading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ] else if (res != null) ...[
              const SizedBox(height: 10),
              Text(
                '${res.includedPacks.length} dated text(s) · ${res.undatedPacks.length} undated · '
                '${res.gapBinCount} chronological gap bin(s)',
                style: theme.textTheme.bodySmall,
              ),
              if (res.undatedPacks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Undated texts excluded from timeline (never fabricated): '
                    '${res.undatedPacks.map((u) => u.packId).take(8).join(', ')}',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.tertiary),
                  ),
                ),
              const SizedBox(height: 8),
              for (final s in res.series) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: Text(
                    '“${s.query}” · ${s.totalHits} dated hits'
                    '${s.undatedHits > 0 ? ' (${s.undatedHits} undated)' : ''}'
                    ' · OLS slope ${s.trajectory.slope.toStringAsFixed(3)} '
                    '(R²=${s.trajectory.rSquared.toStringAsFixed(2)})'
                    '${s.trajectory.changePointLabel.isNotEmpty ? ' · shift@${s.trajectory.changePointLabel} (p=${s.trajectory.pettittPValue.toStringAsFixed(3)})' : ''}',
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                for (final b in s.points) ...[
                  if (b.isGap)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 6),
                      child: Text(
                        '${b.binLabel}: [gap — 0 dated texts]',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    )
                  else ...[
                    InkWell(
                      onTap: () => setState(() {
                        final k = '${s.query}::${b.binLabel}';
                        _expandedDiachronicKey = _expandedDiachronicKey == k ? null : k;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${b.binLabel}: ${b.ratePer10k.toStringAsFixed(2)}/10k '
                                '[95% CI ${b.ciLowPer10k.toStringAsFixed(2)}..${b.ciHighPer10k.toStringAsFixed(2)}] '
                                '(${b.hits}/${b.tokens} tok · ${b.documentCount} doc'
                                '${b.uncertainDateDocs > 0 ? ' · ${b.uncertainDateDocs} uncertain-date' : ''})',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            if (b.sampleHits.isNotEmpty)
                              Icon(
                                _expandedDiachronicKey == '${s.query}::${b.binLabel}'
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                size: 18,
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_expandedDiachronicKey == '${s.query}::${b.binLabel}' &&
                        b.sampleHits.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 16, bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final hit in b.sampleHits)
                              InkWell(
                                onTap: () => unawaited(
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ReaderPage(id: hit.packId, ref: hit.ref),
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Text(
                                    '${hit.packId} ${hit.ref}: ${hit.snippet}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.primary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openTopicStops(Shelf shelf, List<PackInfo> others) async {
    _topicStopsController.text = _topicStops.join(', ');
    var defaults = _topicDefaults;
    // The expanded preset is an explicit editable list only for one language.
    // Avoid applying words from the displayed pack to multilingual models.
    final language = _pack.info.language;
    final expanded =
        others.take(16).every((p) => p.language == language) &&
            commonFunctionWordsV1(language).isEmpty
        ? commonFunctionWordsV2(language)
        : const <String>[];
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Topic stopwords'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilterChip(
                  label: const Text('Language-specific default stopwords'),
                  selected: defaults,
                  onSelected: (value) => update(() => defaults = value),
                ),
                TextField(
                  key: const ValueKey('stats-topic-custom-stopwords'),
                  controller: _topicStopsController,
                  decoration: const InputDecoration(labelText: 'Additional topic stopwords'),
                  onSubmitted: (_) => Navigator.pop(dialogContext, true),
                ),
                if (expanded.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      _topicStopsController.text = expanded.join(', ');
                      update(() => defaults = false);
                    },
                    child: Text(tr('Use expanded language preset (editable)')),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Apply topic stopwords'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || apply != true) return;
    try {
      final terms = parseLexicalExclusionTerms(_topicStopsController.text).toSet();
      setState(() {
        _topicStops = terms;
        _topicDefaults = defaults;
        _topicVocabularyProfile = null;
      });
      unawaited(_computeTopics(shelf, others));
    } on FormatException catch (e) {
      shelf.notices.say(e.message);
    }
  }

  Future<void> _pasteTopicProfile(Shelf shelf, List<PackInfo> others) async {
    try {
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      final decoded = jsonDecode(text ?? '');
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Expected topic vocabulary profile JSON');
      }
      final profile = TopicVocabularyProfile.fromJson(decoded);
      profile.check([_pack.info.language, for (final p in others.take(16)) p.language]);
      if (!mounted) return;
      setState(() {
        _topicVocabularyProfile = profile;
        _topicUnit = TopicUnit.values.byName(profile.documentUnit);
        _topicStops = profile.excludeTerms.toSet();
        _topicDefaults = profile.presetTerms.isNotEmpty;
      });
      unawaited(_computeTopics(shelf, others));
    } on FormatException catch (error) {
      if (mounted) shelf.notices.say(error.message);
    }
  }

  Widget _buildTopicsCard(BuildContext context, Shelf shelf, List<PackInfo> others) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final res = _topicResult;
    return Card(
      key: const ValueKey('stats-topics-card'),
      elevation: 0,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Topic Modeling (LDA / NMF)',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Topic stopwords',
                  icon: const Icon(Icons.filter_list),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => unawaited(_openTopicStops(shelf, others)),
                ),
                if (res != null)
                  IconButton(
                    tooltip: 'Copy topic JSON receipt',
                    icon: const Icon(Icons.copy_rounded),
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(res.toJson())))),
                  ),
                if (res != null && res.topics.isNotEmpty) ...[
                  TextButton.icon(
                    key: const ValueKey('stats-topics-copy-csv'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.topicsToCsv())));
                      shelf.notices.say('Copied topics CSV');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('CSV'),
                  ),
                  TextButton.icon(
                    key: const ValueKey('stats-topics-copy-r'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toRScript())));
                      shelf.notices.say('Copied R topic-model script');
                    },
                    icon: const Icon(Icons.code_rounded, size: 15),
                    label: const Text('R'),
                  ),
                ],
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _topicsLoading
                      ? null
                      : () => unawaited(_pasteTopicProfile(shelf, others)),
                  child: Text(tr('Paste vocabulary profile')),
                ),
                if (res?.preprocessing['vocabulary_profile']
                    case final Map<String, Object?> profile)
                  TextButton(
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: jsonEncode(profile))));
                      shelf.notices.say(tr('Copied topic vocabulary profile'));
                    },
                    child: Text(tr('Copy vocabulary profile')),
                  ),
                if (_topicVocabularyProfile != null)
                  TextButton(
                    onPressed: () {
                      setState(() => _topicVocabularyProfile = null);
                      unawaited(_computeTopics(shelf, others));
                    },
                    child: Text(tr('Clear imported profile')),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final alg in TopicAlgorithm.values)
                  ChoiceChip(
                    key: ValueKey('stats-topics-alg-${alg.name}'),
                    visualDensity: VisualDensity.compact,
                    label: Text(alg.name.toUpperCase()),
                    selected: _topicAlgorithm == alg,
                    onSelected: (_) {
                      setState(() => _topicAlgorithm = alg);
                      unawaited(_computeTopics(shelf, others));
                    },
                  ),
                for (final k in const [2, 3, 5, 8])
                  ChoiceChip(
                    key: ValueKey('stats-topics-k-$k'),
                    visualDensity: VisualDensity.compact,
                    label: Text('K=$k'),
                    selected: _topicCount == k,
                    onSelected: (_) {
                      setState(() => _topicCount = k);
                      unawaited(_computeTopics(shelf, others));
                    },
                  ),
                for (final u in TopicUnit.values)
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(u.name),
                    selected: _topicUnit == u,
                    onSelected: (_) {
                      setState(() {
                        _topicUnit = u;
                        _topicVocabularyProfile = null;
                      });
                      unawaited(_computeTopics(shelf, others));
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (_topicsLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              )
            else if (res == null || res.topics.isEmpty)
              Text(
                'No eligible vocabulary for topic modeling in the current selection.',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              )
            else ...[
              Text(
                '${res.algorithm.name.toUpperCase()} · ${res.documentCount} docs · '
                '${res.vocabularySize} vocab · mean NPMI ${res.meanNpmiCoherence.toStringAsFixed(3)} · '
                '${res.fitMetricName} ${res.fitMetricValue.toStringAsFixed(2)}',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              if (res.warnings.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    res.warnings.join(' '),
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.tertiary),
                  ),
                ),
              const SizedBox(height: 8),
              for (final t in res.topics) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'T${t.topicId} · ${(t.corpusShare * 100).toStringAsFixed(1)}%',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'FREX: ${t.label}',
                              style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            'NPMI ${t.npmiCoherence.toStringAsFixed(2)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      LinearProgressIndicator(
                        value: t.corpusShare.clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor: colors.surfaceContainerHighest,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        t.topTerms.take(8).map((e) => e.term).join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                      if (t.topDocuments.isNotEmpty)
                        InkWell(
                          onTap: () => unawaited(
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReaderPage(
                                  id: t.topDocuments.first.packId,
                                  ref: t.topDocuments.first.ref,
                                ),
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Top passage: ${t.topDocuments.first.packId} ${t.topDocuments.first.ref} '
                              '(${(t.topDocuments.first.proportion * 100).toStringAsFixed(0)}%) — '
                              '${t.topDocuments.first.snippet}',
                              style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (res.diachronicBins.isNotEmpty) ...[
                const Divider(),
                Text(
                  'Diachronic topic bins (${res.diachronicBins.length}): '
                  '${res.diachronicBins.map((b) => '${b.binLabel} (n=${b.docCount})').join(' · ')}',
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAuthorshipCard(BuildContext context, Shelf shelf, List<PackInfo> others) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final candidateId =
        _authorshipCandidateId != null && others.any((o) => o.id == _authorshipCandidateId)
        ? _authorshipCandidateId!
        : (others.isNotEmpty ? others.first.id : null);

    return Card(
      key: const ValueKey('stats-authorship-card'),
      elevation: 0,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Authorship Verification & Craig’s Zeta',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('stats-authorship-copy-md'),
                  onPressed: () {
                    final md = _authorshipMode == 'zeta'
                        ? _zetaResult?.toMarkdown()
                        : _authorshipMode == 'impostors'
                        ? _impostorsResult?.toMarkdown()
                        : _consensusResult?.toMarkdown();
                    if (md != null) {
                      unawaited(Clipboard.setData(ClipboardData(text: md)));
                      shelf.notices.say('Copied authorship Markdown report');
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text('Markdown'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final entry in const [
                  ('zeta', 'Craig’s Zeta'),
                  ('impostors', 'General Impostors'),
                  ('consensus', 'Bootstrap Consensus'),
                ])
                  ChoiceChip(
                    key: ValueKey('stats-authorship-mode-${entry.$1}'),
                    visualDensity: VisualDensity.compact,
                    label: Text(entry.$2),
                    selected: _authorshipMode == entry.$1,
                    onSelected: (_) {
                      setState(() => _authorshipMode = entry.$1);
                      unawaited(_computeAuthorship(shelf, others));
                    },
                  ),
                if (_authorshipMode != 'zeta')
                  for (final m in AuthorshipMetric.values)
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(m.name),
                      selected: _authorshipMetric == m,
                      onSelected: (_) {
                        setState(() => _authorshipMetric = m);
                        unawaited(_computeAuthorship(shelf, others));
                      },
                    ),
              ],
            ),
            if (others.isNotEmpty && _authorshipMode != 'consensus') ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _authorshipMode == 'zeta' ? 'Contrast with:' : 'Candidate text:',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  for (final o in others.take(8))
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(o.title, overflow: TextOverflow.ellipsis),
                      selected: candidateId == o.id,
                      onSelected: (_) {
                        setState(() => _authorshipCandidateId = o.id);
                        unawaited(_computeAuthorship(shelf, others));
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (_authorshipLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              )
            else if (_authorshipMode == 'zeta' && _zetaResult != null) ...[
              Text(
                'Slice size ${_zetaResult!.sliceTokens} tokens · '
                '${_zetaResult!.primarySliceCount} vs. ${_zetaResult!.secondarySliceCount} slices',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Text(
                'Preferred (+Zeta): ${_zetaResult!.preferred.take(8).map((t) => '${t.term} (+${t.zeta.toStringAsFixed(2)})').join(', ')}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Avoided (-Zeta): ${_zetaResult!.avoided.take(8).map((t) => '${t.term} (${t.zeta.toStringAsFixed(2)})').join(', ')}',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ] else if (_authorshipMode == 'impostors') ...[
              if (_impostorsResult == null)
                Text(
                  'Install at least 2 other texts (1 candidate + 1+ impostors) to run General Impostors.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                )
              else ...[
                Text(
                  'Score ${_impostorsResult!.score.toStringAsFixed(3)} '
                  '(${_impostorsResult!.candidateWins}/${_impostorsResult!.iterations}) · '
                  '${_impostorsResult!.verdictLabel}',
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Impostor pool: ${_impostorsResult!.impostorIds.join(', ')}',
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                if (_impostorsResult!.discriminatingFeatures.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Key markers: ${_impostorsResult!.discriminatingFeatures.take(6).map((f) => '${f.feature} (${f.candidateAffinity >= 0 ? '+' : ''}${f.candidateAffinity.toStringAsFixed(2)})').join(', ')}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ] else if (_authorshipMode == 'consensus') ...[
              if (_consensusResult == null)
                Text(
                  'Install at least 2 distinct reference authors to run Bootstrap Consensus.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                )
              else ...[
                Text(
                  'Stability across MFW bands (${_consensusResult!.mfwBands.join(', ')}): '
                  '${_consensusResult!.stableAcrossBands ? 'STABLE' : 'MIXED'}',
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                for (final c in _consensusResult!.candidates.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${c.author}: ${c.supportPercent.toStringAsFixed(1)}% '
                      '(${c.wins}/${c.totalTrials}, mean dist ${c.meanDistance.toStringAsFixed(3)})',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGrammarCard(BuildContext context, Shelf shelf, List<PackInfo> others) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final res = _grammarResult;
    return Card(
      key: const ValueKey('stats-grammar-card'),
      elevation: 0,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Morphosyntactic & Dependency Grammar Profile',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (res != null) ...[
                  TextButton.icon(
                    key: const ValueKey('stats-grammar-copy-csv'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toCsv())));
                      shelf.notices.say('Copied grammar profile CSV');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('CSV'),
                  ),
                  TextButton.icon(
                    key: const ValueKey('stats-grammar-copy-md'),
                    onPressed: () {
                      unawaited(Clipboard.setData(ClipboardData(text: res.toMarkdown())));
                      shelf.notices.say('Copied grammar profile Markdown');
                    },
                    icon: const Icon(Icons.description_outlined, size: 15),
                    label: const Text('Markdown'),
                  ),
                ],
              ],
            ),
            if (others.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Contrast syntax with:',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('None'),
                    selected: _grammarRefId == null,
                    onSelected: (_) {
                      setState(() => _grammarRefId = null);
                      unawaited(_computeGrammar(shelf, others));
                    },
                  ),
                  for (final o in others.take(6))
                    ChoiceChip(
                      key: ValueKey('stats-grammar-ref-${o.id}'),
                      visualDensity: VisualDensity.compact,
                      label: Text(o.title, overflow: TextOverflow.ellipsis),
                      selected: _grammarRefId == o.id,
                      onSelected: (_) {
                        setState(() => _grammarRefId = o.id);
                        unawaited(_computeGrammar(shelf, others));
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (_grammarLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              )
            else if (res != null) ...[
              Text(
                'Coverage (${res.coverage.totalTokens} tokens): '
                'POS ${(res.coverage.posCoverage * 100).toStringAsFixed(0)}% · '
                'Morph ${(res.coverage.morphCoverage * 100).toStringAsFixed(0)}% · '
                'Syntax ${(res.coverage.syntaxCoverage * 100).toStringAsFixed(0)}% · '
                'Lemma ${(res.coverage.lemmaCoverage * 100).toStringAsFixed(0)}%',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              if (res.warnings.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    res.warnings.join(' '),
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.tertiary),
                  ),
                ),
              if (res.uposEntropyBits != null || res.morphBundleEntropyBits != null) ...[
                const SizedBox(height: 6),
                Text(
                  'H(UPOS) ${res.uposEntropyBits?.toStringAsFixed(2) ?? 'n/a'} bits · '
                  'H(Morph) ${res.morphBundleEntropyBits?.toStringAsFixed(2) ?? 'n/a'} bits · '
                  'Lexical density ${res.lexicalDensity != null ? '${(res.lexicalDensity! * 100).toStringAsFixed(1)}%' : 'n/a'} · '
                  'Passive ${res.passiveVoiceRatio != null ? '${(res.passiveVoiceRatio! * 100).toStringAsFixed(1)}%' : 'n/a'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
              if (res.syntax case final syn?) ...[
                const SizedBox(height: 6),
                Text(
                  'Dependency syntax (${syn.sentenceCount} sents, ${syn.arcCount} arcs): '
                  'MDD ${syn.meanDependencyDistance.toStringAsFixed(2)} · '
                  'NDD ${syn.normalizedDependencyDistance.toStringAsFixed(2)} · '
                  'Depth ${syn.meanTreeDepth.toStringAsFixed(1)}/${syn.maxTreeDepth} · '
                  'Head-initial ${(syn.headInitialRatio * 100).toStringAsFixed(0)}% · '
                  'Subordination ${(syn.subordinationRatio * 100).toStringAsFixed(0)}%',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                ),
              ],
              if (res.upos.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'UPOS: ${res.upos.take(8).map((u) => '${u.label} ${u.percent.toStringAsFixed(0)}%').join(' · ')}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
              if (res.valencyFrames.isNotEmpty) ...[
                const Divider(),
                Text(
                  'Top Verb Valency Frames',
                  style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                for (final f in res.valencyFrames.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '[${f.frame}] · ${f.count} (${f.percentOfVerbs.toStringAsFixed(0)}%) — '
                          '${f.topVerbs.take(4).map((v) => '${v.lemma}(${v.count})').join(', ')}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (f.examples.isNotEmpty)
                          InkWell(
                            onTap: () => unawaited(
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ReaderPage(
                                    id: f.examples.first.packId,
                                    ref: f.examples.first.ref,
                                  ),
                                ),
                              ),
                            ),
                            child: Text(
                              '${f.examples.first.packId} ${f.examples.first.ref}: ${f.examples.first.snippet}',
                              style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
              if (res.contrasts.isNotEmpty) ...[
                const Divider(),
                Text(
                  'Comparative Syntactic Keyness (vs. ${res.referencePackIds.join(', ')})',
                  style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                for (final c in res.contrasts.take(6))
                  Text(
                    '[${c.channel}] ${c.feature}: G² ${c.logLikelihood >= 0 ? '+' : ''}${c.logLikelihood.toStringAsFixed(2)} · '
                    'LogRatio ${c.logRatio.toStringAsFixed(2)} (${c.targetPer1000.toStringAsFixed(0)} vs. ${c.referencePer1000.toStringAsFixed(0)} /1k)',
                    style: theme.textTheme.labelSmall,
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _search(String word) {
    final query = WordStatistics.hasLemmas(_pack) ? 'lemma:$word' : word;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SearchPage(pack: _pack, query: query),
        ),
      ),
    );
  }
}

class _CaScatterCard extends StatelessWidget {
  const _CaScatterCard({
    required this.ca,
    required this.sourceRows,
    this.selectedTerm,
    this.onSelectTerm,
    this.onCopyReceipt,
  });

  final CorrespondenceAnalysisResult ca;
  final int sourceRows;
  final String? selectedTerm;
  final ValueChanged<String>? onSelectTerm;
  final VoidCallback? onCopyReceipt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final d1 = ca.explainedInertia.isNotEmpty ? ca.explainedInertia[0] : 0.0;
    final d2 = ca.explainedInertia.length > 1 ? ca.explainedInertia[1] : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'Correspondence Analysis (2D)',
              'Dim 1: ${d1.toStringAsFixed(1)}% · Dim 2: ${d2.toStringAsFixed(1)}% inertia · '
                  '${ca.retainedRows.length}/$sourceRows parts, ${ca.retainedColumns.length} words',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'First 24 nonempty parts · top 60 terms · ${ca.retainedTokens}/${ca.inputTokens} input tokens retained',
                  style: theme.textTheme.bodySmall,
                ),
                if (onCopyReceipt != null)
                  TextButton(onPressed: onCopyReceipt, child: const Text('Copy CA JSON receipt')),
              ],
            ),
            if (ca.eigenvalues.isEmpty)
              const Text('No nonzero correspondence axes for the selected table.')
            else
              SizedBox(
                height: 260,
                child: CustomPaint(
                  painter: _CaScatterPainter(
                    ca: ca,
                    rowColor: colors.primary,
                    colColor: colors.tertiary,
                    axisColor: colors.outlineVariant,
                    textColor: colors.onSurface,
                  ),
                ),
              ),
            if (onSelectTerm != null && ca.colCoords.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Brush CA terms (links to GDEX KWIC, Word Sketch, Trends & Reader):',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final term in ca.colCoords.keys.take(18))
                    ChoiceChip(
                      label: Text(term),
                      selected: selectedTerm == term,
                      onSelected: (_) => onSelectTerm!(term),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CaScatterPainter extends CustomPainter {
  _CaScatterPainter({
    required this.ca,
    required this.rowColor,
    required this.colColor,
    required this.axisColor,
    required this.textColor,
  });

  final CorrespondenceAnalysisResult ca;
  final Color rowColor, colColor, axisColor, textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 28.0;
    final plot = Rect.fromLTWH(pad, pad, size.width - pad * 2, size.height - pad * 2);
    if (plot.width <= 0 || plot.height <= 0) return;

    double xOf(List<double> v) => v.isEmpty ? 0.0 : v[0];
    double yOf(List<double> v) => v.length > 1 ? v[1] : 0.0;

    var maxAbsX = 0.01;
    var maxAbsY = 0.01;
    final colSubset = ca.colCoords.entries.take(12).toList();
    for (final v in [...ca.rowCoords.values, for (final e in colSubset) e.value]) {
      maxAbsX = math.max(maxAbsX, xOf(v).abs());
      maxAbsY = math.max(maxAbsY, yOf(v).abs());
    }

    Offset toCanvas(double x, double y) => Offset(
      plot.center.dx + (x / maxAbsX) * (plot.width * 0.44),
      plot.center.dy - (y / maxAbsY) * (plot.height * 0.44),
    );

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawRect(plot, axisPaint..style = PaintingStyle.stroke);
    canvas.drawLine(
      Offset(plot.left, plot.center.dy),
      Offset(plot.right, plot.center.dy),
      axisPaint,
    );
    canvas.drawLine(
      Offset(plot.center.dx, plot.top),
      Offset(plot.center.dx, plot.bottom),
      axisPaint,
    );

    void drawLabel(String text, Offset pos, Color color, {bool bold = false}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 110);
      final dx = (pos.dx + 5)
          .clamp(plot.left + 2, math.max(plot.left + 2, plot.right - tp.width))
          .toDouble();
      final dy = (pos.dy - tp.height / 2)
          .clamp(plot.top + 2, math.max(plot.top + 2, plot.bottom - tp.height))
          .toDouble();
      tp.paint(canvas, Offset(dx, dy));
    }

    final colPaint = Paint()
      ..color = colColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final e in colSubset) {
      final pt = toCanvas(xOf(e.value), yOf(e.value));
      canvas.drawCircle(pt, 3, colPaint);
      drawLabel(e.key, pt, colColor);
    }

    final rowPaint = Paint()
      ..color = rowColor
      ..style = PaintingStyle.fill;
    for (final e in ca.rowCoords.entries) {
      final pt = toCanvas(xOf(e.value), yOf(e.value));
      canvas.drawCircle(pt, 4.5, rowPaint);
      drawLabel(e.key, pt, textColor, bold: true);
    }
  }

  @override
  bool shouldRepaint(covariant _CaScatterPainter oldDelegate) => oldDelegate.ca != ca;
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.explanation);

  final String title;
  final String? explanation;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        if (explanation != null) Text(explanation!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words(this.title, this.explanation, this.words, {required this.info, required this.onTap});

  final String title;
  final String? explanation;
  final List<WordCount> words;
  final PackInfo info;
  final void Function(String word) onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(title, explanation),
      if (words.isEmpty) Text(tr('No word stands out.')),
      for (final w in words)
        InkWell(
          onTap: () => onTap(w.word),
          child: _Row(
            Text(w.word, style: readingStyle(context, info.language, 19).copyWith(height: 1.3)),
            w.count,
            w.weight == 0 ? null : tr('{0} expected', [decimal(w.expected.toStringAsFixed(1))]),
          ),
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row(this.name, this.count, this.note);

  final Widget name;
  final int count;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    const figures = [FontFeature.tabularFigures()];
    final number = Text(
      '$count',
      textAlign: TextAlign.end,
      style: theme.bodyLarge?.copyWith(fontFeatures: figures),
    );
    final remark = note == null
        ? null
        : Text(
            note!,
            textAlign: TextAlign.end,
            style: theme.bodySmall?.copyWith(fontFeatures: figures),
          );
    // Large letters on a phone leave no room for three columns.
    final below = MediaQuery.sizeOf(context).width < MediaQuery.textScalerOf(context).scale(340);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: name),
          if (below)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [number, ?remark],
              ),
            )
          else ...[
            SizedBox(width: 64, child: number),
            if (remark != null) SizedBox(width: 150, child: remark),
          ],
        ],
      ),
    );
  }
}

class _WordTrendsCard extends StatelessWidget {
  const _WordTrendsCard({
    required this.controller,
    required this.result,
    required this.canUseParts,
    required this.byPart,
    required this.onToggleByPart,
    required this.onRun,
  });

  final TextEditingController controller;
  final WordTrendsResult? result;
  final bool canUseParts;
  final bool byPart;
  final ValueChanged<bool> onToggleByPart;
  final VoidCallback onRun;

  static const _palette = [
    Color(0xFF1B5E20),
    Color(0xFF0D47A1),
    Color(0xFFB71C1C),
    Color(0xFFE65100),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final res = result;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              'Word Trends (relative frequency per 10,000 words)',
              'Enter comma-separated words or lemmas to compare their trajectories across segments.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  child: TextField(
                    key: const ValueKey('word-trends-input'),
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Terms (comma-separated)',
                      isDense: true,
                    ),
                    onSubmitted: (_) => onRun(),
                  ),
                ),
                FilledButton(onPressed: onRun, child: const Text('Plot')),
                if (canUseParts)
                  FilterChip(
                    label: const Text('By part'),
                    selected: byPart,
                    onSelected: onToggleByPart,
                  ),
              ],
            ),
            if (res != null && res.segmentLabels.isNotEmpty && res.series.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < res.series.length; i++)
                    () {
                      final s = res.series[i];
                      final cp = analyzeTrajectoryChangePoint(
                        s.relativePer10k,
                        labels: res.segmentLabels,
                      );
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _palette[i % _palette.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${s.query} (${s.totalCount} · slope ${cp.slope.toStringAsFixed(2)}, '
                            'R²=${cp.rSquared.toStringAsFixed(2)}, shift@${cp.changePointLabel})',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      );
                    }(),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: CustomPaint(
                  painter: _WordTrendsPainter(
                    result: res,
                    palette: _palette,
                    axisColor: colors.outlineVariant,
                    textColor: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WordTrendsPainter extends CustomPainter {
  _WordTrendsPainter({
    required this.result,
    required this.palette,
    required this.axisColor,
    required this.textColor,
  });

  final WordTrendsResult result;
  final List<Color> palette;
  final Color axisColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 36.0;
    const rightPad = 14.0;
    const topPad = 12.0;
    const bottomPad = 24.0;
    final plotW = math.max(1.0, size.width - leftPad - rightPad);
    final plotH = math.max(1.0, size.height - topPad - bottomPad);

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(leftPad, topPad + plotH),
      Offset(leftPad + plotW, topPad + plotH),
      axisPaint,
    );
    canvas.drawLine(Offset(leftPad, topPad), Offset(leftPad, topPad + plotH), axisPaint);

    var maxY = 1.0;
    for (final s in result.series) {
      for (final v in s.relativePer10k) {
        if (v > maxY) maxY = v;
      }
    }

    final n = result.segmentLabels.length;
    double xAt(int idx) => n <= 1 ? leftPad + plotW / 2 : leftPad + (idx / (n - 1)) * plotW;
    double yAt(double val) => topPad + plotH - (val / maxY) * plotH;

    // X-axis segment labels (spaced to avoid overlap).
    final step = math.max(1, (n / 6).ceil());
    for (var i = 0; i < n; i += step) {
      final tp = TextPainter(
        text: TextSpan(
          text: result.segmentLabels[i],
          style: TextStyle(color: textColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 64);
      tp.paint(canvas, Offset(xAt(i) - tp.width / 2, topPad + plotH + 4));
    }

    // Y-axis max label.
    final maxTp = TextPainter(
      text: TextSpan(
        text: maxY.toStringAsFixed(0),
        style: TextStyle(color: textColor, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    maxTp.paint(canvas, Offset(2, topPad - 4));

    for (var si = 0; si < result.series.length; si++) {
      final series = result.series[si];
      final color = palette[si % palette.length];
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      final dotPaint = Paint()..color = color;
      final path = Path();
      for (var i = 0; i < series.relativePer10k.length; i++) {
        final pt = Offset(xAt(i), yAt(series.relativePer10k[i]));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
        canvas.drawCircle(pt, 3.0, dotPaint);
      }
      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WordTrendsPainter old) => old.result != result;
}

class _KwicDispersionCard extends StatefulWidget {
  const _KwicDispersionCard({
    required this.pack,
    required this.baseResult,
    required this.sortKey,
    required this.onSortChanged,
    required this.onCopyCsv,
    required this.onCopyCodesJsonl,
  });

  final Pack pack;
  final KwicConcordanceResult baseResult;
  final KwicSortKey sortKey;
  final ValueChanged<KwicSortKey> onSortChanged;
  final ValueChanged<String> onCopyCsv;
  final ValueChanged<String> onCopyCodesJsonl;

  @override
  State<_KwicDispersionCard> createState() => _KwicDispersionCardState();
}

class _KwicDispersionCardState extends State<_KwicDispersionCard> {
  bool _thinned = false;
  String? _breakdownSpec; // e.g. 'L1.pos', 'R1.pos', 'R1.lemma'
  final Map<String, ConcordanceCode> _codes = {};

  static const _sortChoices = [
    (KwicSortKey.left2, 'L2'),
    (KwicSortKey.left1, 'L1'),
    (KwicSortKey.node, 'Node'),
    (KwicSortKey.right1, 'R1'),
    (KwicSortKey.right2, 'R2'),
    (KwicSortKey.gdex, 'GDEX'),
    (KwicSortKey.document, 'Ref'),
  ];

  static const _codeCategories = ['metaphor', 'quotation', 'idiom', 'technical'];

  String _lineKey(KwicLine line) => '${line.packId}:${line.start}-${line.end}';

  void _cycleCode(KwicLine line) {
    final key = _lineKey(line);
    final current = _codes[key];
    setState(() {
      if (current == null) {
        _codes[key] = ConcordanceCode(
          packId: line.packId,
          ref: line.ref,
          start: line.start,
          end: line.end,
          category: _codeCategories.first,
        );
      } else {
        final idx = _codeCategories.indexOf(current.category);
        if (idx < 0 || idx + 1 >= _codeCategories.length) {
          _codes.remove(key);
        } else {
          _codes[key] = ConcordanceCode(
            packId: line.packId,
            ref: line.ref,
            start: line.start,
            end: line.end,
            category: _codeCategories[idx + 1],
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sampleTarget = widget.baseResult.lines.length > 25
        ? 25
        : (widget.baseResult.lines.length > 5 ? 5 : widget.baseResult.lines.length);
    final sortedBase = widget.baseResult.sortedBy(widget.sortKey);
    final sorted = _thinned && widget.baseResult.lines.length > sampleTarget
        ? sortedBase.thinned(sampleTarget, seed: 42)
        : sortedBase;
    final disp = sorted.dispersion.firstOrNull;
    KwicBreakdownResult? breakdown;
    if (_breakdownSpec case final spec?) {
      final dot = spec.indexOf('.');
      breakdown = kwicBreakdown(
        [widget.pack],
        sorted,
        position: spec.substring(0, dot),
        attribute: spec.substring(dot + 1),
        limit: 8,
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  sorted.sampledFrom != null
                      ? 'KWIC concordance & dispersion (${sorted.lines.length}/${sorted.totalHits} thinned · seed ${sorted.sampleSeed})'
                      : 'KWIC concordance & dispersion (${sorted.totalHits} hits)',
                  style: theme.textTheme.titleSmall,
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    if (_codes.isNotEmpty)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.label_outline, size: 16),
                        label: Text('Copy Codes (${_codes.length})'),
                        onPressed: () => widget.onCopyCodesJsonl(
                          encodeConcordanceCodesJsonl(_codes.values.toList()),
                        ),
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy KWIC CSV'),
                      onPressed: () => widget.onCopyCsv(sorted.toCsv()),
                    ),
                  ],
                ),
              ],
            ),
            if (disp != null) ...[
              const SizedBox(height: 8),
              Text(
                'Dispersion plot · Juilland D ${disp.juillandD.toStringAsFixed(2)} · '
                'Gries DP ${disp.griesDp.toStringAsFixed(2)}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 36,
                child: CustomPaint(
                  painter: _DispersionBarcodePainter(
                    positions: disp.positions,
                    tickColor: colors.primary,
                    trackColor: colors.surfaceContainerHighest,
                    borderColor: colors.outlineVariant,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final (key, label) in _sortChoices)
                  ChoiceChip(
                    label: Text('Sort $label'),
                    selected: widget.sortKey == key,
                    onSelected: (_) => widget.onSortChanged(key),
                  ),
                if (widget.baseResult.lines.length > sampleTarget)
                  FilterChip(
                    label: Text('Sample $sampleTarget'),
                    selected: _thinned,
                    onSelected: (v) => setState(() => _thinned = v),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Breakdown:', style: theme.textTheme.labelSmall),
                for (final (spec, label) in [
                  (null, 'Off'),
                  if (widget.pack.hasLayer('pos')) ('L1.pos', 'L1 POS'),
                  if (widget.pack.hasLayer('pos')) ('R1.pos', 'R1 POS'),
                  ('R1.lemma', 'R1 Lemma'),
                ])
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(label),
                    selected: _breakdownSpec == spec,
                    onSelected: (_) => setState(() => _breakdownSpec = spec),
                  ),
              ],
            ),
            if (breakdown != null && breakdown.rows.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final r in breakdown.rows)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '${r.value}: ${r.count} (${r.percent.toStringAsFixed(0)}%)',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            for (final line in sorted.lines.take(30))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 68,
                      child: Text(
                        line.ref,
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        line.leftText,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        line.nodeText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        line.rightText,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => _cycleCode(line),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          _codes[_lineKey(line)]?.category ?? '+ code',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: _codes.containsKey(_lineKey(line))
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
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

class _DispersionBarcodePainter extends CustomPainter {
  const _DispersionBarcodePainter({
    required this.positions,
    required this.tickColor,
    required this.trackColor,
    required this.borderColor,
  });

  final List<double> positions;
  final Color tickColor;
  final Color trackColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.drawRRect(rect, Paint()..color = trackColor);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 2.0;
    const pad = 4.0;
    final w = math.max(1.0, size.width - pad * 2);
    for (final p in positions) {
      final x = pad + p.clamp(0.0, 1.0) * w;
      canvas.drawLine(Offset(x, 4), Offset(x, size.height - 4), tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DispersionBarcodePainter old) =>
      old.positions != positions || old.tickColor != tickColor;
}

class _WordCloudCard extends StatelessWidget {
  const _WordCloudCard({required this.words, required this.info, required this.onTap});

  final List<WordCount> words;
  final PackInfo info;
  final void Function(String word) onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final counts = [for (final w in words) w.count];
    final maxC = counts.isEmpty ? 1 : counts.reduce(math.max);
    final minC = counts.isEmpty ? 1 : counts.reduce(math.min);
    final logMin = math.log(math.max(1, minC));
    final logMax = math.log(math.max(1, maxC));
    final span = math.max(1e-6, logMax - logMin);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Word cloud (top ${words.length} terms)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text('Tap any term to search it in context.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < words.length; i++)
                  Builder(
                    builder: (context) {
                      final w = words[i];
                      final norm = maxC == minC
                          ? 0.5
                          : ((math.log(math.max(1, w.count)) - logMin) / span).clamp(0.0, 1.0);
                      final fontSize = 13.0 + norm * 15.0;
                      final color = norm > 0.66
                          ? colors.primary
                          : norm > 0.33
                          ? colors.secondary
                          : colors.onSurfaceVariant;
                      return Tooltip(
                        message: '${w.word}: ${w.count}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => onTap(w.word),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Text(
                              w.word,
                              style: readingStyle(context, info.language, fontSize).copyWith(
                                color: color,
                                fontWeight: norm > 0.5 ? FontWeight.w600 : FontWeight.w400,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VocabGrowthCard extends StatelessWidget {
  const _VocabGrowthCard({required this.result, required this.onCopyCsv});

  final VocabGrowthResult result;
  final ValueChanged<String> onCopyCsv;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Vocabulary growth curve (Heaps / Zipf)', style: theme.textTheme.titleSmall),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy CSV'),
                  onPressed: () => onCopyCsv(result.toCsv()),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'N=${grouped(result.totalTokens)} · V=${grouped(result.totalTypes)} · '
              'V₁=${grouped(result.totalHapax)} · '
              'Heaps K=${result.heapsK.toStringAsFixed(2)}, β=${result.heapsBeta.toStringAsFixed(3)} · '
              'Zipf α=${result.zipfAlpha.toStringAsFixed(3)}',
              style: theme.textTheme.bodySmall,
            ),
            if (result.points.length >= 2) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 180,
                child: CustomPaint(
                  painter: _VocabGrowthPainter(
                    result: result,
                    typesColor: colors.primary,
                    hapaxColor: colors.tertiary,
                    axisColor: colors.outlineVariant,
                    textColor: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 14,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, color: colors.primary),
                      const SizedBox(width: 4),
                      Text('Types V(N)', style: theme.textTheme.labelSmall),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, color: colors.tertiary),
                      const SizedBox(width: 4),
                      Text('Hapax V₁(N)', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VocabGrowthPainter extends CustomPainter {
  const _VocabGrowthPainter({
    required this.result,
    required this.typesColor,
    required this.hapaxColor,
    required this.axisColor,
    required this.textColor,
  });

  final VocabGrowthResult result;
  final Color typesColor;
  final Color hapaxColor;
  final Color axisColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = result.points;
    if (pts.length < 2) return;
    const leftPad = 36.0;
    const rightPad = 12.0;
    const topPad = 10.0;
    const bottomPad = 24.0;
    final plotW = math.max(1.0, size.width - leftPad - rightPad);
    final plotH = math.max(1.0, size.height - topPad - bottomPad);

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(leftPad, topPad + plotH),
      Offset(leftPad + plotW, topPad + plotH),
      axisPaint,
    );
    canvas.drawLine(Offset(leftPad, topPad), Offset(leftPad, topPad + plotH), axisPaint);

    final maxX = math.max(1, result.totalTokens).toDouble();
    final maxY = math.max(1, result.totalTypes).toDouble();
    double xAt(int n) => leftPad + (n / maxX) * plotW;
    double yAt(int v) => topPad + plotH - (v / maxY) * plotH;

    final maxTp = TextPainter(
      text: TextSpan(
        text: '${result.totalTypes}',
        style: TextStyle(color: textColor, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    maxTp.paint(canvas, Offset(2, topPad - 4));

    final endTp = TextPainter(
      text: TextSpan(
        text: 'N=${result.totalTokens}',
        style: TextStyle(color: textColor, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    endTp.paint(canvas, Offset(leftPad + plotW - endTp.width, topPad + plotH + 4));

    void drawSeries(List<Offset> offsets, Color color) {
      final line = Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      final dot = Paint()..color = color;
      final path = Path();
      for (var i = 0; i < offsets.length; i++) {
        if (i == 0) {
          path.moveTo(offsets[i].dx, offsets[i].dy);
        } else {
          path.lineTo(offsets[i].dx, offsets[i].dy);
        }
        canvas.drawCircle(offsets[i], 2.5, dot);
      }
      canvas.drawPath(path, line);
    }

    drawSeries([for (final p in pts) Offset(xAt(p.tokens), yAt(p.types))], typesColor);
    drawSeries([for (final p in pts) Offset(xAt(p.tokens), yAt(p.hapax))], hapaxColor);
  }

  @override
  bool shouldRepaint(covariant _VocabGrowthPainter old) => old.result != result;
}

class _VolcanoPlotPainter extends CustomPainter {
  _VolcanoPlotPainter({
    required this.items,
    required this.posColor,
    required this.negColor,
    required this.axisColor,
    required this.textColor,
  });

  final List<KeynessItem> items;
  final Color posColor;
  final Color negColor;
  final Color axisColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;
    const leftPad = 32.0, rightPad = 12.0, topPad = 14.0, bottomPad = 20.0;
    final w = math.max(1.0, size.width - leftPad - rightPad);
    final h = math.max(1.0, size.height - topPad - bottomPad);

    var maxAbsLr = 1.0;
    var maxG2 = 1.0;
    for (final i in items) {
      maxAbsLr = math.max(maxAbsLr, i.logRatio.abs());
      maxG2 = math.max(maxG2, i.logLikelihood.abs());
    }

    double xAt(double lr) => leftPad + ((lr + maxAbsLr) / (2 * maxAbsLr)) * w;
    double yAt(double g2) => topPad + h - (g2.abs() / maxG2) * h;

    final axis = Paint()
      ..color = axisColor
      ..strokeWidth = 1.0;
    // Zero LogRatio vertical line + baseline
    final midX = xAt(0);
    canvas.drawLine(Offset(midX, topPad), Offset(midX, topPad + h), axis);
    canvas.drawLine(Offset(leftPad, topPad + h), Offset(leftPad + w, topPad + h), axis);

    // Axis captions
    TextPainter(
        text: TextSpan(
          text: 'LogRatio (effect size)',
          style: TextStyle(color: textColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, Offset(midX - 48, topPad + h + 4));

    TextPainter(
        text: TextSpan(
          text: '|G²|',
          style: TextStyle(color: textColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, const Offset(4, topPad));

    for (final (idx, item) in items.indexed) {
      final pos = Offset(xAt(item.logRatio), yAt(item.logLikelihood));
      final color = item.logLikelihood >= 0 ? posColor : negColor;
      canvas.drawCircle(pos, idx < 6 ? 4.2 : 3.0, Paint()..color = color);
      if (idx < 5) {
        final tp = TextPainter(
          text: TextSpan(
            text: item.term,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w500),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (pos.dx + 5 + tp.width > size.width) ? pos.dx - tp.width - 5 : pos.dx + 5;
        tp.paint(
          canvas,
          Offset(
            dx.clamp(leftPad, size.width - tp.width),
            (pos.dy - 6).clamp(0.0, topPad + h - 12),
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VolcanoPlotPainter old) => old.items != items;
}

class _TeiCrossTabCard extends StatelessWidget {
  const _TeiCrossTabCard({required this.crossTab, required this.onCopyCsv});

  final StructureCrossTab crossTab;
  final ValueChanged<String> onCopyCsv;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Cross-tab <${crossTab.selector}>: ${crossTab.rowBy} × ${crossTab.colBy}',
                  style: theme.textTheme.titleSmall,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy Cross-tab CSV'),
                  onPressed: () => onCopyCsv(crossTab.toCsv()),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'N=${crossTab.grandTotal} · χ²=${crossTab.chiSquare.toStringAsFixed(2)} '
              '(df=${crossTab.degreesOfFreedom}) · Cramér\'s V=${crossTab.cramersV.toStringAsFixed(3)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 14,
                horizontalMargin: 8,
                columns: [
                  DataColumn(label: Text(crossTab.rowBy)),
                  for (final col in crossTab.cols) DataColumn(label: Text(col), numeric: true),
                  const DataColumn(label: Text('Total'), numeric: true),
                ],
                rows: [
                  for (var r = 0; r < crossTab.rows.length; r++)
                    DataRow(
                      cells: [
                        DataCell(Text(crossTab.rows[r])),
                        for (var c = 0; c < crossTab.cols.length; c++)
                          DataCell(
                            Text(
                              '${crossTab.counts[r][c]}',
                              style: crossTab.residuals[r][c].abs() >= 1.96
                                  ? TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: crossTab.residuals[r][c] > 0
                                          ? colors.primary
                                          : colors.error,
                                    )
                                  : null,
                            ),
                          ),
                        DataCell(Text('${crossTab.rowTotals[r]}')),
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
