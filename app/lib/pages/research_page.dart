import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart'
    show
        CancellationToken,
        Json,
        StudyJobRunner,
        researchCommand,
        researchCsv,
        researchExamples,
        researchMethods,
        researchScript,
        researchStatuses;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/save_file.dart';
import '../words/words.dart';
import 'console_page.dart';
import 'reader_page.dart';

/// The editable JSON is the same document accepted by folio research.
class ResearchPage extends StatefulWidget {
  const ResearchPage({super.key, required this.pack, this.query, this.structure});

  final Pack pack;
  final String? query;
  final String? structure;

  @override
  State<ResearchPage> createState() => _ResearchPageState();
}

class _ResearchPageState extends State<ResearchPage> {
  static const _pretty = JsonEncoder.withIndent('  ');
  static const _operations = {
    'coverage': 'Annotation coverage',
    'richness': 'Lexical diversity',
    'features': 'Feature counts',
    'keyness': 'Keyness',
    'kwic': 'Concordance',
    'collocations': 'Collocations',
    'sketch': 'Word Sketch',
    'ngrams': 'N-grams',
    'reuse': 'Text reuse',
    'semantic': 'Semantic parallels',
    'graph_search': 'Graph search',
    'graph_aggregate': 'Graph counts',
  };

  late final _editor = TextEditingController(
    text: _pretty.convert({
      'version': 1,
      'text': widget.pack.info.id,
      'steps': [
        {'op': 'coverage', 'structure': ?widget.structure},
        {'op': 'richness', 'structure': ?widget.structure},
        if (widget.query case final q? when q.trim().isNotEmpty)
          {'op': 'kwic', 'query': q, 'structure': ?widget.structure},
      ],
    }),
  );
  late final _query = TextEditingController(
    text: widget.query ?? '[pos="VERB" & morph="Voice=Pass"] [pos="ADP"]',
  );
  final _excludeTerms = TextEditingController();
  LexicalCandidateProfile? _activeLexicalProfile;
  String _windowLayer = 'form';
  final _graphQuery = TextEditingController();
  final _graphFeatures = TextEditingController();
  CorpusGraph? _cachedGraph;
  bool _graphDefaultsReady = false;
  String _graphGroupBy = 'otype', _graphCrossBy = '';
  String _op = 'features', _layer = 'pos', _unit = 'passage', _marking = 'all';
  String? _source, _table, _error;
  bool _busy = false;
  Json? _result;
  StudyJobProgress? _bgProgress;
  CancellationToken? _bgCancel;
  int _memoryBudgetMb = 128;
  int _start = 0;
  static const _pageSize = 10;

  Map<String, List<Json>> get _tables => _result!['tables'] as Map<String, List<Json>>;

  CorpusGraph _graphForTemplates() => _cachedGraph ??= CorpusGraph.of(widget.pack);

  List<String> _graphGroupChoices() {
    final g = _graphForTemplates();
    return [
      'otype',
      for (final f in g.nodeFeatureNames)
        if (f != 'otype') f,
    ];
  }

  void _ensureGraphDefaults() {
    if (_graphDefaultsReady) return;
    _graphDefaultsReady = true;
    final g = _graphForTemplates();
    final profile = CorpusProfile.of(widget.pack);
    final defaultQuery = profile.recipes.isNotEmpty
        ? profile.recipes.first.query
        : (g.nodeTypes.length > 1 ? g.nodeTypes[1] : g.slotType);
    if (_graphQuery.text.isEmpty) _graphQuery.text = defaultQuery;
    final features = g.nodeFeatureNames;
    const preferred = ['pos', 'lemma', 'sp', 'typ', 'function'];
    final chosen = preferred.firstWhere(features.contains, orElse: () => '');
    if (chosen.isNotEmpty) {
      _graphGroupBy = chosen;
    } else if (features.isNotEmpty) {
      _graphGroupBy = features.first;
    } else {
      _graphGroupBy = 'otype';
    }
  }

  @override
  void dispose() {
    _bgCancel?.cancel();
    _editor.dispose();
    _query.dispose();
    _excludeTerms.dispose();
    _graphQuery.dispose();
    _graphFeatures.dispose();
    super.dispose();
  }

  void _invalidate() {
    _error = null;
    _result = null;
    _table = null;
    _start = 0;
  }

  Future<void> _try(Future<void> Function() work) async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = e is FormatException ? e.message : '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    final file = await openFile();
    if (file == null) return;
    final Object? doc = jsonDecode(await file.readAsString());
    if (!mounted) return;
    if (doc is! Json) throw const FormatException('Choose a JSON recipe or a saved run');
    final recipe = doc['recipe'] ?? doc;
    if (recipe is! Json || recipe['version'] != 1) {
      throw const FormatException('Choose a version 1 recipe');
    }
    setState(() {
      _invalidate();
      _source = null;
      _editor.text = _pretty.convert(recipe);
    });
  }

  Future<void> _save(String name, String data) async {
    final box = context.findRenderObject() as RenderBox?;
    final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    await saveFile(name, utf8.encode(data), from: from);
  }

  Future<void> _savePinned() => _save('pinned.json', _pretty.convert(_result!['recipe']));

  Future<void> _run() async {
    final shelf = ShelfScope.of(context);
    setState(_invalidate);
    final result = await researchCommand(shelf, {'recipe': _editor.text});
    if (!mounted) return;
    setState(() {
      _result = result;
      _table = _tables.keys.last;
    });
  }

  Future<void> _runBackground({
    String? jobId,
    bool resumeOnly = false,
    bool retry = false,
    bool forceRestart = false,
  }) async {
    final shelf = ShelfScope.of(context);
    final token = CancellationToken();
    setState(() {
      _invalidate();
      _bgCancel = token;
    });
    final runner = StudyJobRunner(shelf);
    try {
      final outcome = await runner.runJob(
        recipeJson: resumeOnly ? null : _editor.text,
        jobId: jobId,
        memoryBudgetMb: _memoryBudgetMb,
        resumeOnly: resumeOnly,
        retry: retry,
        forceRestart: forceRestart,
        cancelToken: token,
        onProgress: (p) {
          if (mounted) setState(() => _bgProgress = p);
        },
      );
      if (!mounted) return;
      final rec = outcome.record;
      setState(() {
        _bgProgress = rec.toProgress();
        if (rec.status == StudyJobStatus.completed) {
          _result = rec.toResearchResult();
          _table = _tables.keys.last;
        }
      });
    } finally {
      if (mounted && identical(_bgCancel, token)) {
        setState(() => _bgCancel = null);
      }
    }
  }

  void _cancelBackground() {
    _bgCancel?.cancel();
  }

  Future<void> _openJobsDialog() async {
    final shelf = ShelfScope.of(context);
    final runner = StudyJobRunner(shelf);
    var jobs = await runner.listJobs();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Background study jobs'),
          content: SizedBox(
            width: 520,
            child: jobs.isEmpty
                ? const Text('No background study jobs saved yet.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: jobs.length,
                    separatorBuilder: (_, _) => const Divider(height: 12),
                    itemBuilder: (_, idx) {
                      final j = jobs[idx];
                      final id = j['job_id'] as String;
                      final status = j['status'] as String;
                      final pct = (((j['fraction'] as num?) ?? 0) * 100).round();
                      final stale = j['stale'] == true;
                      final reasons = (j['reasons'] as List<Object?>?)?.join(', ') ?? '';
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: SelectableText(
                                  '$id · $status ($pct%)',
                                  style: Theme.of(ctx).textTheme.titleSmall,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy job ID',
                                icon: const Icon(Icons.copy, size: 18),
                                onPressed: () async {
                                  await Clipboard.setData(ClipboardData(text: id));
                                  shelf.notices.say('Job ID copied');
                                },
                              ),
                            ],
                          ),
                          Text('${j['completed_steps']}/${j['total_steps']} · ${j['phase_label']}'),
                          if (stale && reasons.isNotEmpty)
                            Text(
                              '${trMessage('Stale')}: $reasons',
                              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                            ),
                          Wrap(
                            spacing: 6,
                            children: [
                              if (status == 'completed' && !stale)
                                TextButton(
                                  onPressed: () async {
                                    final res = await runner.readResult(id);
                                    if (!ctx.mounted || !mounted) return;
                                    Navigator.of(ctx).pop();
                                    setState(() {
                                      _invalidate();
                                      _result = res;
                                      _table = _tables.keys.last;
                                      _editor.text = _pretty.convert(res['recipe']);
                                    });
                                  },
                                  child: const Text('Open result'),
                                ),
                              if (status == 'paused' || status == 'cancelled')
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    unawaited(
                                      _try(() => _runBackground(jobId: id, resumeOnly: true)),
                                    );
                                  },
                                  child: const Text('Resume'),
                                ),
                              if (status == 'failed' || stale)
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    unawaited(
                                      _try(
                                        () => _runBackground(
                                          jobId: id,
                                          retry: true,
                                          forceRestart: stale,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Retry'),
                                ),
                              TextButton(
                                onPressed: () async {
                                  await runner.deleteJob(id);
                                  jobs = await runner.listJobs();
                                  setModal(() {});
                                },
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          ],
        ),
      ),
    );
  }

  bool get _supportsExclusions =>
      const {'collocations', 'ngrams'}.contains(_op) ||
      (const {'features', 'keyness'}.contains(_op) && const {'surface', 'lemma'}.contains(_layer));

  String get _profileLayer =>
      const {'collocations', 'ngrams'}.contains(_op) ? _windowLayer : _layer;
  String get _profileUnit => switch (_op) {
    'features' => _unit,
    'keyness' => 'pack',
    'collocations' => 'window',
    'ngrams' => 'bundle',
    _ => '',
  };

  List<String> get _enteredExclusions => [
    for (final term in _excludeTerms.text.split(RegExp(r'[,\s]+')))
      if (term.trim().isNotEmpty) term.trim(),
  ];

  LexicalCandidateProfile _candidateProfile() => LexicalCandidateProfile(
    language: widget.pack.info.language,
    operation: _op,
    layer: _profileLayer,
    documentUnit: _profileUnit,
    excludeTerms: _enteredExclusions,
  );

  Future<void> _pasteLexicalProfile() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null) throw const FormatException('Clipboard has no lexical profile JSON');
    final value = jsonDecode(text);
    if (value is! Json) throw const FormatException('Expected an object for lexical profile');
    final profile = LexicalCandidateProfile.fromJson(value);
    profile.check(
      languages: [widget.pack.info.language],
      operation: _op,
      layer: _profileLayer,
      documentUnit: _profileUnit,
    );
    if (!mounted) return;
    setState(() {
      _activeLexicalProfile = profile;
      _excludeTerms.text = profile.excludeTerms.join(', ');
    });
  }

  bool get _needsReference => const {'reuse', 'semantic', 'keyness'}.contains(_op);

  Future<void> _addRowCheck(String table) async {
    final doc = jsonDecode(_editor.text) as Json;
    final checks = doc['checks'] as List<Object?>? ?? <Object?>[];
    final ids = {for (final item in checks.whereType<Json>()) item['id']};
    var id = '${table}_rows';
    for (var i = 2; ids.contains(id); i++) {
      id = '${table}_rows_$i';
    }
    int? count;
    final expected = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('${trMessage('Expected rows')} · $table'),
          content: TextField(
            key: const ValueKey('expected-rows'),
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: trMessage('Count after filters and limits')),
            onChanged: (v) => update(() => count = int.tryParse(v)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: count == null ? null : () => Navigator.pop(context, count),
              child: Text(trMessage('Add check')),
            ),
          ],
        ),
      ),
    );
    if (!mounted || expected == null) return;
    checks.add({'id': id, 'table': table, 'rows': expected});
    doc['checks'] = checks;
    setState(() {
      _invalidate();
      _editor.text = _pretty.convert(doc);
    });
  }

  void _append() {
    try {
      final Object? doc = jsonDecode(_editor.text);
      if (doc is! Json) throw const FormatException('Expected a JSON recipe');
      final steps = doc['steps'];
      if (steps is! List<Object?>) throw const FormatException('Expected a list of steps');
      if (_needsReference && _source != null && doc['reference'] != _source) {
        if (doc.containsKey('pins') || doc.containsKey('reference')) {
          throw const FormatException(
            'Edit the reference in the recipe to change an existing comparison',
          );
        }
        doc['reference'] = _source;
      }
      if (_needsReference && doc['reference'] == null) {
        throw const FormatException('Choose a reference text first');
      }
      if (_op == 'graph_search' || _op == 'graph_aggregate') {
        _ensureGraphDefaults();
        if (_graphQuery.text.trim().isEmpty) {
          throw const FormatException('Enter a graph query');
        }
      }
      final excluded = _enteredExclusions;
      final graphFeatures = [
        for (final part in _graphFeatures.text.split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];
      final names = {for (final step in steps.whereType<Json>()) step['id'] ?? step['op']};
      var id = _op;
      for (var i = 2; names.contains(id); i++) {
        id = '${_op}_$i';
      }
      steps.add({
        'op': _op,
        if (id != _op) 'id': id,
        if (_op == 'features' || _op == 'keyness') 'layer': _layer,
        if (_op == 'features') 'unit': _unit,
        if (_supportsExclusions && excluded.isNotEmpty) 'exclude_terms': excluded,
        if (_supportsExclusions && _activeLexicalProfile != null)
          'lexical_profile': _candidateProfile().toJson(),
        if (const {'collocations', 'ngrams'}.contains(_op) && _windowLayer == 'lemma')
          'layer': _windowLayer,
        if (const {'coverage', 'features', 'keyness', 'richness', 'kwic'}.contains(_op))
          'structure': ?widget.structure,
        if (_op == 'kwic' || _op == 'collocations') 'query': _query.text,
        if (_op == 'sketch') 'word': _query.text,
        if (_op == 'reuse' || _op == 'semantic') 'marking': _marking,
        if (_op == 'reuse') ...{'mode': 'hybrid', 'min_tokens': 4},
        if (_op == 'semantic') ...{
          'model': 'meaning',
          'offset': 0,
          'count': 20,
          'min_cosine': 0.72,
        },
        if (_op == 'ngrams') ...{'n': 3, 'min_freq': 2},
        if (_op == 'collocations') ...{'window': 5, 'metric': 'logDice'},
        if (_op == 'graph_search') ...{
          'query': _graphQuery.text.trim(),
          if (graphFeatures.isNotEmpty) 'features': graphFeatures.join(','),
          'limit': 50,
        },
        if (_op == 'graph_aggregate') ...{
          'query': _graphQuery.text.trim(),
          'group_by': _graphGroupBy,
          if (_graphCrossBy.isNotEmpty) 'cross_by': _graphCrossBy,
        },
      });
      setState(() {
        _invalidate();
        _editor.text = _pretty.convert(doc);
      });
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  /// Update both the editable recipe and the pinned copy in this run. A
  /// decision follows the pair of spans even if two methods retrieved it.
  void _review(Json row, String status, String note) {
    final key = row['review_key'] as String;
    final decision = {'status': status, 'note': note};
    final doc = jsonDecode(_editor.text) as Json;
    setState(() {
      for (final recipe in [doc, _result!['recipe'] as Json]) {
        final reviews = recipe['reviews'] as Json? ?? <String, Object?>{};
        reviews[key] = decision;
        recipe['reviews'] = reviews;
      }
      _editor.text = _pretty.convert(doc);
      for (final rows in _tables.values) {
        for (final item in rows) {
          if (item['review_key'] == key) item.addAll(decision);
        }
      }
    });
  }

  Future<void> _note(Json row) async {
    var value = row['note'] as String;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review note'),
        content: TextFormField(
          initialValue: value,
          minLines: 2,
          maxLines: 6,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (mounted && saved == true) _review(row, row['status'] as String, value);
  }

  Widget _choices(
    String label,
    String? value,
    Map<String, String> options,
    void Function(String) update,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$value'),
    initialValue: options.containsKey(value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in options.entries)
        DropdownMenuItem(
          value: item.key,
          child: Text(item.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: _busy ? null : (v) => setState(() => update(v!)),
  );

  Map<String, String> _labels(List<String> labels) => {for (final label in labels) label: label};

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: 'Research recipes',
      children: [
        Text(widget.pack.info.shownTitle, style: Theme.of(context).textTheme.titleLarge),
        const Text(
          'Add steps or edit the JSON. Recipes read installed texts and leave them unchanged.',
        ),
        const SizedBox(height: 12),
        _choices('Analysis', _op, _operations, (v) {
          _op = v;
          _activeLexicalProfile = null;
          if (v == 'graph_search' || v == 'graph_aggregate') _ensureGraphDefaults();
        }),
        if (_op == 'features' || _op == 'keyness')
          _choices(
            'Layer',
            _layer,
            _labels([
              'surface',
              'lemma',
              'pos',
              'xpos',
              'relation',
              'morph',
              'morph:Voice',
              'morph:Case',
              'morph:Gender',
              'morph:Number',
              'morph:Tense',
            ]),
            (v) {
              _layer = v;
              _activeLexicalProfile = null;
            },
          ),
        if (_op == 'features')
          _choices('Unit', _unit, _labels(['pack', 'part', 'passage']), (v) {
            _unit = v;
            _activeLexicalProfile = null;
          }),
        if (const {'collocations', 'ngrams'}.contains(_op))
          _choices('Window/bundle layer', _windowLayer, _labels(['form', 'lemma']), (v) {
            _windowLayer = v;
            _activeLexicalProfile = null;
          }),
        if (_supportsExclusions) ...[
          TextField(
            key: const ValueKey('research-exclude-terms'),
            enabled: !_busy,
            controller: _excludeTerms,
            onChanged: (_) {
              if (_activeLexicalProfile != null) setState(() => _activeLexicalProfile = null);
            },
            decoration: const InputDecoration(
              labelText: 'Exclude words (optional)',
              hintText: 'Comma-separated words or lemmas',
            ),
          ),
          if (commonFunctionWordsV2(widget.pack.info.language).isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _activeLexicalProfile = null;
                        _excludeTerms.text = commonFunctionWordsV2(widget.pack.info.language)
                            .join(', ');
                      }),
                child: const Text('Use common function words (editable)'),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => unawaited(
                        _try(() async {
                          await Clipboard.setData(
                            ClipboardData(text: _pretty.convert(_candidateProfile().toJson())),
                          );
                          if (mounted) shelf.notices.say('Copied lexical candidate profile');
                        }),
                      ),
                child: const Text('Copy lexical profile JSON'),
              ),
              TextButton(
                onPressed: _busy ? null : () => unawaited(_try(_pasteLexicalProfile)),
                child: const Text('Paste lexical profile JSON'),
              ),
            ],
          ),
          if (_activeLexicalProfile != null)
            const Text(
              'Version 1 lexical candidate profile loaded; it will be saved with the step.',
            ),
          Text(
            _op == 'ngrams'
                ? 'Hide bundles consisting entirely of excluded words.'
                : 'Hide matching candidates; original counts and rates remain unchanged.',
          ),
        ],
        if (_needsReference)
          _choices('Reference for this recipe', _source, {
            for (final p in shelf.packs)
              if (p.id != widget.pack.info.id && isText(p)) p.id: '${p.shownTitle} · ${p.id}',
            for (final sc in shelf.searchScopes.scopes) 'scope:${sc.id}': 'Scope · ${sc.name}',
          }, (v) => _source = v),
        if (_op == 'reuse' || _op == 'semantic')
          _choices('Target markup', _marking, const {
            'all': 'All candidates',
            'unmarked_or_unknown': 'Unmarked or markup unavailable',
            'unmarked': 'Unmarked only',
            'unknown': 'Markup unavailable',
            'marked': 'Marked only',
          }, (v) => _marking = v),
        if (_op == 'semantic')
          const Text('Prepare both texts in Search by meaning. Edit the passage range below.'),
        if (const {'kwic', 'collocations', 'sketch'}.contains(_op))
          TextField(
            enabled: !_busy,
            controller: _query,
            decoration: InputDecoration(
              labelText: _op == 'sketch' ? 'Word or lemma' : 'Corpus query',
            ),
          ),
        if (_op == 'graph_search' || _op == 'graph_aggregate')
          TextField(
            key: const ValueKey('research-graph-query'),
            enabled: !_busy,
            controller: _graphQuery,
            minLines: 1,
            maxLines: 4,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(
              labelText: 'Graph query',
              hintText: 'clause typ=WayX\n  word pos=verb',
            ),
          ),
        if (_op == 'graph_search')
          TextField(
            key: const ValueKey('research-graph-features'),
            enabled: !_busy,
            controller: _graphFeatures,
            decoration: InputDecoration(
              labelText: 'Node features (optional, comma-separated)',
              hintText: _graphForTemplates().nodeFeatureNames.take(3).join(', '),
            ),
          ),
        if (_op == 'graph_aggregate') ...[
          _choices(
            'Group by feature',
            _graphGroupBy,
            _labels(_graphGroupChoices()),
            (v) => _graphGroupBy = v,
          ),
          _choices('Cross-tab by feature', _graphCrossBy, {
            '': 'None (1D counts)',
            ..._labels(_graphGroupChoices()),
          }, (v) => _graphCrossBy = v),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy ? null : _append,
            icon: const Icon(Icons.add),
            label: const Text('Add step'),
          ),
        ),
        TextField(
          key: const ValueKey('research-editor'),
          controller: _editor,
          readOnly: _busy,
          minLines: 4,
          maxLines: 10,
          autocorrect: false,
          enableSuggestions: false,
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          decoration: const InputDecoration(labelText: 'Recipe JSON', border: OutlineInputBorder()),
          onChanged: (_) => setState(_invalidate),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : () => unawaited(_try(_run)),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run recipe'),
            ),
            OutlinedButton.icon(
              key: const ValueKey('research-run-bg'),
              onPressed: _busy ? null : () => unawaited(_try(_runBackground)),
              icon: const Icon(Icons.schedule_send),
              label: const Text('Run in background'),
            ),
            TextButton.icon(
              key: const ValueKey('research-jobs-btn'),
              onPressed: _busy ? null : () => unawaited(_openJobsDialog()),
              icon: const Icon(Icons.work_history_outlined),
              label: const Text('Background jobs'),
            ),
            DropdownButton<int>(
              key: const ValueKey('research-memory-budget'),
              value: _memoryBudgetMb,
              onChanged: _busy
                  ? null
                  : (v) {
                      if (v != null) setState(() => _memoryBudgetMb = v);
                    },
              items: const [
                DropdownMenuItem(value: 64, child: Text('64 MB')),
                DropdownMenuItem(value: 128, child: Text('128 MB')),
                DropdownMenuItem(value: 256, child: Text('256 MB')),
                DropdownMenuItem(value: 512, child: Text('512 MB')),
              ],
            ),
            TextButton(
              onPressed: _busy ? null : () => unawaited(_try(_open)),
              child: const Text('Open JSON'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => unawaited(_try(() => _save('study.json', _editor.text))),
              child: const Text('Save recipe'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _try(() async {
                        await Clipboard.setData(ClipboardData(text: _editor.text));
                        shelf.notices.say('Recipe copied');
                      }),
                    ),
              child: const Text('Copy recipe'),
            ),
          ],
        ),
        const SelectableText('folio research --recipe=@study.json'),
        if (_bgProgress case final bg?) _backgroundJobCard(bg, shelf),
        if (_busy && _bgProgress == null) const LinearProgressIndicator(),
        if (_error case final error?) Message(trMessage(error), icon: Icons.error_outline),
        if (_result != null && _table != null) ..._results(),
      ],
    );
  }

  Widget _backgroundJobCard(StudyJobProgress bg, Shelf shelf) {
    final pct = (bg.fraction * 100).round();
    final running = _bgCancel != null && bg.status == StudyJobStatus.running;
    final peakMb = (bg.peakEstimatedBytes / (1024 * 1024)).toStringAsFixed(1);
    final budgetMb = (bg.memoryBudgetBytes / (1024 * 1024)).round();
    return Card(
      key: const ValueKey('research-bg-card'),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    '${bg.jobId} · ${bg.status.name} ($pct%)',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy job ID',
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: bg.jobId));
                    shelf.notices.say('Job ID copied');
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: running
                  ? bg.fraction
                  : (bg.status == StudyJobStatus.completed ? 1.0 : bg.fraction),
            ),
            const SizedBox(height: 6),
            Text(
              '${bg.phaseLabel} · ${bg.completedSteps}/${bg.totalSteps} · $peakMb / $budgetMb MB',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SelectableText(
              'folio study-job --action=status --job_id=${bg.jobId}',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
            if (bg.staleReasons.isNotEmpty)
              Text(
                '${trMessage('Stale')}: ${bg.staleReasons.join(', ')}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                if (running)
                  OutlinedButton.icon(
                    key: const ValueKey('research-cancel-bg'),
                    onPressed: _cancelBackground,
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Cancel'),
                  ),
                if (!running &&
                    (bg.status == StudyJobStatus.paused || bg.status == StudyJobStatus.cancelled))
                  FilledButton.icon(
                    key: const ValueKey('research-resume-bg'),
                    onPressed: _busy
                        ? null
                        : () => unawaited(
                            _try(() => _runBackground(jobId: bg.jobId, resumeOnly: true)),
                          ),
                    icon: const Icon(Icons.play_circle_outline, size: 18),
                    label: const Text('Resume'),
                  ),
                if (!running &&
                    (bg.status == StudyJobStatus.failed || bg.status == StudyJobStatus.stale))
                  FilledButton.icon(
                    key: const ValueKey('research-retry-bg'),
                    onPressed: _busy
                        ? null
                        : () => unawaited(
                            _try(
                              () => _runBackground(
                                jobId: bg.jobId,
                                retry: true,
                                forceRestart: bg.status == StudyJobStatus.stale,
                              ),
                            ),
                          ),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _value(Object? v) => v is double ? v.toStringAsFixed(4) : v?.toString() ?? '—';

  void _console(String script, {bool run = false}) {
    final page = ConsolePage(pack: widget.pack, initialScript: script, autoRun: run);
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)));
  }

  DataCell _cell(String name, Json row, String field) {
    final value = _value(row[field]);
    final script = researchExamples(_result!, name, row, field);
    if (script != null) {
      return DataCell(
        Tooltip(
          message: 'Inspect up to 100 matches in the Console',
          child: TextButton(onPressed: () => _console(script, run: true), child: Text(value)),
        ),
      );
    }
    if (field == 'ref' && value.isNotEmpty && value != '—') {
      final id =
          row['pack_id'] ??
          (row['unit'] == 'passage' || row.containsKey('node_ids') ? row['pack'] : null);
      if (id is String) {
        return DataCell(
          TextButton(
            onPressed: () => unawaited(openReader(context, id, ref: value)),
            child: Text(value),
          ),
        );
      }
    }
    return DataCell(SelectableText(value));
  }

  void _selectTable(String table) {
    _table = table;
    _start = 0;
  }

  Widget _checkRow(Json row) {
    final passed = row['passed'] == true;
    final table = row['table'] as String;
    final field = row['column'] ?? 'rows';
    final limit = row['tolerance'];
    final actual = switch (row['reason']) {
      'expected_one_row' => trMessage('Matched ${row['matches']} rows, expected one'),
      'empty_table' => trMessage('Cannot filter an empty table'),
      _ => jsonEncode(row['actual']),
    };
    final details = [
      '$table · $field',
      '${trMessage('Expected')} ${jsonEncode(row['expected'])}${limit == null ? '' : ' ± $limit'}',
      '${trMessage('Observed')} $actual',
    ];
    return ListTile(
      leading: Icon(passed ? Icons.check_circle_outline : Icons.error_outline),
      title: Text('${trMessage(passed ? 'Passed' : 'Failed')} · ${row['id']}'),
      subtitle: Text(details.join('\n')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => setState(() => _selectTable(table)),
    );
  }

  List<Widget> _results() {
    final name = _table!;
    final rows = _tables[name]!;
    final page = rows.skip(_start).take(_pageSize).toList();
    final pending = _result!['unmatched_reviews'] as List<String>;
    final summary = _result!['check_summary'] as Json?;
    return [
      const SectionTitle('Results'),
      if (summary != null)
        Text(trMessage('Research checks passed · ${summary['passed']}/${summary['total']}')),
      _choices('Table', name, {
        for (final entry in _tables.entries) entry.key: '${entry.key} · ${entry.value.length} rows',
      }, _selectTable),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            onPressed: _busy || rows.isEmpty
                ? null
                : () => unawaited(_try(() => _save('$name.csv', researchCsv(rows)))),
            child: const Text('Save full CSV'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => unawaited(_try(() => _save('run.json', _pretty.convert(_result)))),
            child: const Text('Save run with input checksums'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => unawaited(_try(() => _save('methods.txt', researchMethods(_result!)))),
            child: const Text('Save methods'),
          ),
          TextButton(
            onPressed: _busy ? null : () => unawaited(_try(_savePinned)),
            child: const Text('Save pinned recipe'),
          ),
          TextButton(
            onPressed: () => _console(researchScript(_result!, name)),
            child: const Text('Open in Console'),
          ),
          if (summary != null && name != 'checks')
            TextButton(
              onPressed: () => setState(() => _selectTable('checks')),
              child: Text(trMessage('View checks')),
            ),
          if (!_tables.containsKey('checks') || (summary != null && name != 'checks'))
            TextButton(
              onPressed: _busy || summary?['total'] == 256
                  ? null
                  : () => unawaited(_addRowCheck(name)),
              child: Text(trMessage('Add row check')),
            ),
        ],
      ),
      if (pending.isNotEmpty)
        Message('${pending.length} saved reviews did not match a returned passage pair.'),
      if (name == 'checks' && summary != null)
        ...page.map(_checkRow)
      else if (rows.isEmpty)
        const Message('No rows returned. Check coverage, filters and thresholds.')
      else if (rows.first.containsKey('review_key')) ...[
        const Message(
          'Inspect both contexts. A match can reflect a common source. Missing markup is '
          'inconclusive. Save the recipe or run to keep your decisions.',
        ),
        for (final row in page) _pair(row),
      ] else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [for (final k in rows.first.keys) DataColumn(label: Text(k))],
            rows: [
              for (final row in page)
                DataRow(cells: [for (final k in rows.first.keys) _cell(name, row, k)]),
            ],
          ),
        ),
      if (rows.length > _pageSize)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous rows',
              onPressed: _start == 0 ? null : () => setState(() => _start -= _pageSize),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_start + 1}–${_start + page.length} of ${rows.length}'),
            IconButton(
              tooltip: 'Next rows',
              onPressed: _start + _pageSize >= rows.length
                  ? null
                  : () => setState(() => _start += _pageSize),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      const SectionTitle('Input editions'),
      for (final p in _result!['inputs'] as List<Json>)
        Credit('${p['role']} · ${p['id']} · ${p['title']} · ${p['licence']} · ${p['attribution']}'),
    ];
  }

  Widget _pair(Json row) {
    Widget passage(String role, String label) {
      final id = row['${role}_id'] as String;
      final ref = row['${role}_ref'] as String;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            onPressed: () => unawaited(openReader(context, id, ref: ref)),
            child: Text('$label · $id $ref'),
          ),
          SelectableText(row['${role}_text'] as String),
        ],
      );
    }

    final left = passage('target', 'Target'), right = passage('source', 'Possible source');
    final score = row['tier'] == 'paraphrase' ? 'Cosine' : 'Score';
    final cluster = row['cluster'] == null ? 'Unclustered' : 'Cluster ${row['cluster']}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$cluster · ${row['tier']} · $score ${_value(row['score'])} · ${row['marking']}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(row['evidence'] as String),
            if (row['common_source'] case final String hint) Text('Check shared source · $hint'),
            LayoutBuilder(
              builder: (_, box) => box.maxWidth < 480
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [left, right])
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: 14),
                        Expanded(child: right),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              children: [
                for (final status in researchStatuses)
                  ChoiceChip(
                    label: Text(status.replaceAll('_', ' ')),
                    selected: row['status'] == status,
                    onSelected: _busy ? null : (_) => _review(row, status, row['note'] as String),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => unawaited(_note(row)),
                  child: const Text('Review note'),
                ),
              ],
            ),
            if (row['note'] != '') Text(row['note'] as String),
          ],
        ),
      ),
    );
  }
}
