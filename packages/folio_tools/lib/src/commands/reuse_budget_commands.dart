part of '../commands.dart';

const _reuseBudgetCommands = <Command>[_reuseBudgetCommand];

const _reuseBudgetCommand = Command(
  'reuse-budget',
  'reuse_budget_eval',
  'Evaluates lexical, exact-cosine semantic, indexed-HNSW semantic, hybrid (RRF), and optional '
      'pinned external (e.g. Passim) text-reuse rankings at a fixed review budget across strata '
      '(Latin quotations, translated pairs, OCR noise, paraphrase, boilerplate, topical overlap, '
      'and shared sources), publishing Recall@1/5/10, judged precision, hard-negative FP rates, '
      'span IoU, Wilson 95% CIs, HNSW vs. exact cosine parity, and side-by-side misses & competing '
      'sources (STUDY-13). Attribution remains strictly a human decision.',
  [
    Param(
      'dataset',
      'Built-in CC0 panel ("builtin") or adjudicated evaluation JSON (inline JSON or @path/to/dataset.json)',
      fallback: 'builtin',
      table: true,
    ),
    Param(
      'external',
      'Optional pinned external baseline JSON (e.g. Passim export: "builtin", "none", inline JSON, or @path/to/passim.json)',
      fallback: 'builtin',
      table: true,
    ),
    Param(
      'budget',
      'Fixed global review budget (top-B candidates reviewed per channel, 1..500)',
      type: 'integer',
      fallback: 10,
    ),
    Param(
      'seed',
      'Deterministic RNG seed for HNSW AnnSidecarIndex construction',
      type: 'integer',
      fallback: 42,
    ),
    Param('format', 'Output format: text, markdown, misses, csv, or json', fallback: 'text'),
  ],
  _runReuseBudget,
  _showReuseBudget,
);

Future<Json> _runReuseBudget(Library library, Json a) async {
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'misses', 'csv', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use text, markdown, misses, csv, or json');
  }
  final budget = (a['budget'] as int).clamp(1, 500);
  final seed = a['seed'] as int;

  final rawDs = (a['dataset'] as String).trim();
  final ReuseBudgetDataset dataset;
  if (rawDs.isEmpty || rawDs.toLowerCase() == 'builtin') {
    dataset = builtinStudy13Dataset();
  } else {
    try {
      final decoded = jsonDecode(rawDs);
      if (decoded is! Map<String, Object?>) {
        throw UserError('Dataset JSON must be an object.');
      }
      dataset = ReuseBudgetDataset.fromJson(decoded);
    } on FormatException catch (e) {
      throw UserError('Invalid reuse-budget dataset JSON: ${e.message}');
    }
  }

  final rawExt = (a['external'] as String).trim();
  ExternalReuseBaseline? external;
  if (rawExt.toLowerCase() == 'none' || rawExt.isEmpty) {
    external = null;
  } else if (rawExt.toLowerCase() == 'builtin') {
    external = dataset.datasetId == builtinStudy13Dataset().datasetId
        ? builtinStudy13PassimBaseline()
        : null;
  } else {
    try {
      final decoded = jsonDecode(rawExt);
      if (decoded is! Map<String, Object?>) {
        throw UserError('External baseline JSON must be an object.');
      }
      external = ExternalReuseBaseline.fromJson(decoded, rawSha256: sha256Hex(utf8.encode(rawExt)));
    } on FormatException catch (e) {
      throw UserError('Invalid external baseline JSON: ${e.message}');
    }
  }

  final report = evaluateReuseAtBudget(
    dataset,
    externalBaseline: external,
    reviewBudget: budget,
    seed: seed,
  );

  final output = switch (fmt) {
    'markdown' => report.toMarkdown(),
    'misses' => report.toMissesMarkdown(),
    'csv' => report.toCsv(),
    'json' => const JsonEncoder.withIndent('  ').convert(report.toJson()),
    _ => '',
  };
  return {...report.toJson(), 'format': fmt, if (output.isNotEmpty) 'output': output};
}

String _showReuseBudget(Json r) {
  final fmt = r['format'] as String? ?? 'text';
  if (fmt != 'text') return r['output'] as String? ?? '';
  final channels = _list(r, 'channels');
  final ann = r['ann_vs_exact_cosine'] as Json;
  final misses = _list(r, 'misses_and_competitors');
  final lines = <String>[
    'Reuse Budget Evaluation (STUDY-13): ${r['dataset_id']} (${r['dataset_version']}) '
        '[${r['evidence_kind']}, split=${r['split']}, budget=${r['review_budget']}]',
    '  Policy: ${r['attribution_policy']}',
  ];
  for (final c in channels) {
    final r1 = ((c['recall_at_1'] as Json)['point'] as num) * 100;
    final r5 = ((c['recall_at_5'] as Json)['point'] as num) * 100;
    final r10 = ((c['recall_at_10'] as Json)['point'] as num) * 100;
    final bb = c['budget_breakdown'] as Json;
    final jp = ((bb['judged_precision_at_budget'] as Json)['point'] as num) * 100;
    final hn = ((bb['hard_negative_fp_rate'] as Json)['point'] as num) * 100;
    final iou = c['mean_span_iou'];
    lines.add(
      '  [${c['channel_id']}] ${c['label']}: '
      'R@1=${r1.toStringAsFixed(1)}% · R@5=${r5.toStringAsFixed(1)}% · R@10=${r10.toStringAsFixed(1)}% · '
      'Judged P@B=${jp.toStringAsFixed(1)}% (${bb['positives_at_budget']}/${bb['judged_at_budget']}, '
      'unjudged=${bb['unjudged_at_budget']}) · Hard-Neg FP=${hn.toStringAsFixed(1)}% · '
      'Span IoU=${iou == null ? 'n/a' : (iou as num).toStringAsFixed(3)}',
    );
  }
  if (ann['available'] == true) {
    final top1 = ann['top1_agreement'] as Json;
    lines.add(
      '  HNSW vs. Exact Cosine (${ann['query_count']} queries, ${ann['vector_dims']}d): '
      'top-1=${((top1['point'] as num) * 100).toStringAsFixed(1)}% '
      '(${top1['successes']}/${top1['total']}) · '
      'top-5 overlap=${((ann['top5_overlap'] as num) * 100).toStringAsFixed(1)}% · '
      'max delta=${ann['max_cosine_delta']}',
    );
  }
  lines
    ..add('  Side-by-side misses & competing sources: ${misses.length} cases (use --format=misses)')
    ..add('  Reproduce: ${r['reproducible_command']}');
  return lines.join('\n');
}
