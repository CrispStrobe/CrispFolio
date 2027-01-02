part of '../commands.dart';

const _philologyCommands = <Command>[
  _teiExtractCommand,
  _teiNetworkCommand,
  _stemmaDiagnosticsCommand,
];

const _teiExtractCommand = Command(
  'tei-extract',
  'extract_tei_elements',
  'BaseX/eXist-db-style structured TEI element extraction: extracts matching tags '
      '(e.g. cit, quote, persName, bibl) together with nested child elements '
      '(quote, bibl, ref), attributes, and enclosing <said @who> speakers into CSV, TSV, '
      'Markdown, or JSON tables (DH-49).',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'selector',
      'TEI structural selector (e.g. cit, cit[type=biblical], persName)',
      fallback: 'cit',
    ),
    Param(
      'children',
      'Comma-separated nested child TEI tags to extract',
      fallback: 'quote,bibl,ref',
    ),
    Param('where_attr', 'Optional attribute or child/@attr to filter (e.g. bibl/@corresp, @type)'),
    Param('where_pattern', 'Optional regex filter applied to where_attr (or element text)'),
    Param('limit', 'Maximum rows to return (up to 500)', type: 'integer', fallback: 100),
    Param('format', 'Output format: table, csv, tsv, markdown, or json', fallback: 'table'),
  ],
  _teiExtract,
  _showTeiExtract,
);

Future<Json> _teiExtract(Library library, Json a) async {
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final selector = (a['selector'] as String).trim();
  final childTags = [
    for (final c in (a['children'] as String).split(','))
      if (c.trim().isNotEmpty) c.trim(),
  ];
  final limit = (a['limit'] as int).clamp(1, 500);
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'table', 'csv', 'tsv', 'markdown', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use table, csv, tsv, markdown, or json');
  }
  final res = extractTeiElements(
    packs,
    selector,
    childTags: childTags,
    whereAttr: a['where_attr'] as String?,
    wherePattern: a['where_pattern'] as String?,
    limit: limit,
  );
  final output = switch (fmt) {
    'csv' => res.toCsv(),
    'tsv' => res.toTsv(),
    'markdown' => res.toMarkdown(),
    'json' => const JsonEncoder.withIndent('  ').convert(res.toJson()),
    _ => res.toMarkdown(),
  };
  return {...res.toJson(), 'format': fmt, 'output': output};
}

String _showTeiExtract(Json r) {
  final fmt = r['format'] as String? ?? 'table';
  if (fmt != 'table') return r['output'] as String? ?? '';
  final rows = _list(r, 'rows');
  final lines = <String>[
    'TEI <${r['selector']}>: ${r['total_matched']} matched (${rows.length} shown)',
  ];
  for (final row in rows) {
    final sp = row['speaker'] != null ? ' [who=${row['speaker']}]' : '';
    final kids = row['children'] as Map<String, Object?>?;
    final kidText = (kids == null || kids.isEmpty)
        ? ''
        : ' · ${kids.entries.map((e) => '${e.key}="${e.value}"').join(', ')}';
    lines.add('  ${row['pack']} ${row['ref']}$sp: ${row['text']}$kidText');
  }
  return lines.join('\n');
}

const _teiNetworkCommand = Command(
  'tei-network',
  'tei_cooccurrence_network',
  'Builds an undirected weighted co-occurrence network of TEI entities (<persName>, '
      '<placeName>, <bibl>, <term>) co-occurring within passages or enclosing TEI containers '
      'and exports Gephi GraphML, Graphviz DOT, or CSV (DH-49).',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'tag',
      'TEI tag or selector to index (e.g. persName, placeName, bibl)',
      fallback: 'persName',
    ),
    Param('group_by', 'Node identity: auto, text, @ref, @key, @corresp, or @who', fallback: 'auto'),
    Param(
      'unit',
      'Co-occurrence scope: passage or a TEI container tag (e.g. cit, said)',
      fallback: 'passage',
    ),
    Param('min_weight', 'Minimum co-occurrence count per edge', type: 'integer', fallback: 1),
    Param('format', 'Output format: table, graphml, dot, or csv', fallback: 'table'),
  ],
  _teiNetwork,
  _showTeiNetwork,
);

Future<Json> _teiNetwork(Library library, Json a) async {
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'table', 'graphml', 'dot', 'csv'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use table, graphml, dot, or csv');
  }
  final graph = buildTeiCooccurrenceGraph(
    packs,
    tag: (a['tag'] as String).trim(),
    groupBy: (a['group_by'] as String).trim(),
    unit: (a['unit'] as String).trim(),
    minWeight: math.max(1, a['min_weight'] as int),
  );
  final output = switch (fmt) {
    'graphml' => graph.toGraphMl(),
    'dot' => graph.toDot(),
    'csv' => graph.toCsv(),
    _ => '',
  };
  return {...graph.toJson(), 'format': fmt, if (output.isNotEmpty) 'output': output};
}

String _showTeiNetwork(Json r) {
  final fmt = r['format'] as String? ?? 'table';
  if (fmt != 'table') return r['output'] as String? ?? '';
  final nodes = _list(r, 'nodes');
  final edges = _list(r, 'edges');
  final lines = <String>[
    'TEI <${r['tag']}> co-occurrence network (${r['unit']}): ${nodes.length} nodes, ${edges.length} edges',
  ];
  for (final e in edges.take(25)) {
    lines.add('  ${e['source']} — ${e['target']}  (weight ${e['weight']})');
  }
  return lines.join('\n');
}

const _stemmaDiagnosticsCommand = Command(
  'stemma-diagnostics',
  'stemma_diagnostics',
  'PAUP* / Stemmaweb stemmatological diagnostics: outgroup or midpoint rooting, '
      'NJ-vs-UPGMA Robinson-Foulds tree comparison, per-variation-site Consistency Index (CI) '
      'and Retention Index (RI) homoplasy/contamination detection, and publication-grade '
      'vector SVG stemma rendering (DH-50).',
  [
    Param(
      'text',
      'Installed apparatus text ID or comma-separated witness text IDs',
      required: true,
    ),
    Param(
      'root',
      'Rooting mode: midpoint, none, or an outgroup witness label',
      fallback: 'midpoint',
    ),
    Param(
      'bootstrap',
      'Bootstrap replicates for SVG clade badges (0..200)',
      type: 'integer',
      fallback: 0,
    ),
    Param('format', 'Output format: text, svg, csv, newick, or json', fallback: 'text'),
  ],
  _stemmaDiagnostics,
  _showStemmaDiagnostics,
);

Future<Json> _stemmaDiagnostics(Library library, Json a) async {
  final raw = (a['text'] as String).trim();
  final rootMode = (a['root'] as String).trim();
  final bootReps = (a['bootstrap'] as int).clamp(0, 200);
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'svg', 'csv', 'newick', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use text, svg, csv, newick, or json');
  }

  final CharacterMatrix matrix;
  final String title;
  if (raw.contains(',')) {
    final ids = [
      for (final s in raw.split(','))
        if (s.trim().isNotEmpty) s.trim(),
    ];
    if (ids.length < 2) throw UserError('Provide at least two comma-separated witness text IDs');
    final packs = [for (final id in ids) await openOnce(library, id)];
    final collation = collateMultipleWitnesses([
      for (final p in packs) WitnessInput.fromPack(p.info.id, p),
    ], language: packs.first.info.language);
    matrix = CharacterMatrix.fromCollation(collation);
    title = 'Stemma: ${ids.join(', ')}';
  } else {
    final pack = await openOnce(library, raw);
    matrix = CharacterMatrix.fromTextStates(TextStates.of(pack));
    title = 'Stemma: ${pack.info.title}';
  }

  final njRaw = neighborJoining(matrix);
  final upgmaTree = upgma(matrix);
  final rooted = switch (rootMode.toLowerCase()) {
    'none' || '' => njRaw,
    'midpoint' => midpointRoot(njRaw),
    _ => rootTreeAtOutgroup(njRaw, rootMode),
  };

  final rf = robinsonFouldsDistance(rooted, upgmaTree);
  final diag = evaluateSiteDiagnostics(rooted, matrix);
  final boot = bootReps > 0 && matrix.witnesses.length >= 3 && matrix.sites.isNotEmpty
      ? bootstrapSupport(matrix, replicates: bootReps)
      : null;
  final svg = renderTreeSvg(rooted, bootstrap: boot, diagnostics: diag, title: title);

  final output = switch (fmt) {
    'svg' => svg,
    'csv' => diag.toCsv(),
    'newick' => rooted.toNewick(),
    'json' => const JsonEncoder.withIndent('  ').convert({
      'root': rootMode,
      'newick': rooted.toNewick(),
      'robinson_foulds_nj_vs_upgma': {
        'distance': rf.distance,
        'max_distance': rf.maxDistance,
        'normalized': double.parse(rf.normalized.toStringAsFixed(4)),
        'shared_splits': rf.sharedSplits,
      },
      'diagnostics': diag.toJson(),
    }),
    _ => '',
  };

  return {
    'title': title,
    'root': rootMode,
    'witness_count': matrix.witnesses.length,
    'site_count': matrix.sites.length,
    'newick': rooted.toNewick(),
    'robinson_foulds_nj_vs_upgma': {
      'distance': rf.distance,
      'max_distance': rf.maxDistance,
      'normalized': double.parse(rf.normalized.toStringAsFixed(4)),
      'shared_splits': rf.sharedSplits,
      'taxa_count': rf.taxaCount,
    },
    'diagnostics': diag.toJson(),
    if (boot != null) 'bootstrap_mean_support': double.parse(boot.meanSupport.toStringAsFixed(3)),
    'svg': svg,
    'format': fmt,
    if (output.isNotEmpty) 'output': output,
  };
}

String _showStemmaDiagnostics(Json r) {
  final fmt = r['format'] as String? ?? 'text';
  if (fmt != 'text') return r['output'] as String? ?? '';
  final diag = r['diagnostics'] as Json;
  final rf = r['robinson_foulds_nj_vs_upgma'] as Json;
  return [
    '${r['title']} (${r['witness_count']} witnesses, ${r['site_count']} sites, root=${r['root']})',
    '  Newick: ${r['newick']}',
    '  Fitch parsimony: ${diag['total_steps']} steps (min ${diag['total_min_steps']}, max ${diag['total_max_steps']})',
    '  Ensemble CI=${diag['ensemble_ci']} · RI=${diag['ensemble_ri']} · '
        'informative=${diag['informative_sites']} · homoplastic=${diag['homoplastic_sites']}',
    '  NJ vs UPGMA Robinson-Foulds: ${rf['distance']}/${rf['max_distance']} (normalized ${rf['normalized']})',
  ].join('\n');
}
