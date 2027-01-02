part of '../commands.dart';

final List<Command> _dhCommands = [
  _sketchCommand,
  _sketchDiffCommand,
  _textometryCommand,
  _keynessCommand,
  _thesaurusCommand,
  _trendsCommand,
  _ngramsCommand,
  _stylometryCommand,
  _concordanceCommand,
  _vocabGrowthCommand,
  _matrixCommand,
  _reuseCommand,
  _citationGraphCommand,
  _collateMultiCommand,
  _stemmaCommand,
  _publishCommand,
  _correctTokenCommand,
  _annotateApparatusCommand,
  _evalUdCommand,
  _appendixCommand,
  _prosodyOverlayCommand,
  _indexCommand,
  _clusterCommand,
  _rollingStyleCommand,
  _evalReuseCommand,
  _diachronicCommand,
  _adjudicateCommand,
  _notebookCommand,
  _intertextNetworkCommand,
  _hypothesesCommand,
  _topicModelCommand,
  _authorshipCommand,
  _grammarProfileCommand,
];

const _sketchCommand = Command(
  'sketch',
  'word_sketch',
  'Sketch Engine-style Word Sketch for a word or lemma across one or more installed texts. '
      'Uses a declarative UD Sketch Grammar (active/passive split, 2-hop obl/nmod+case '
      'prepositional constructions, symmetric conj), ranks collocates by LogDice, picks '
      'GDEX-scored illustrative examples, and supports POS/TEI/CorpusGraph scoping, '
      'diachronic sketches (over_time=yes), and 2-hop collocation networks (network=yes|dot|graphml).',
  [
    Param('text', 'Comma-separated installed text IDs or all', required: true),
    Param('word', 'Target word or lemma', required: true),
    Param(
      'limit',
      'Most partners per grammatical relation, up to 50',
      type: 'integer',
      fallback: 15,
    ),
    Param('pos', 'Optional UPOS filter on the target word (e.g. VERB, NOUN, ADJ)', fallback: ''),
    Param(
      'structure',
      'Optional TEI structural scope selector (e.g. quote, cit[type=biblical])',
      fallback: '',
    ),
    Param(
      'graph_node',
      'Optional CorpusGraph node selector (e.g. clause, clause[typ=WayX])',
      fallback: '',
    ),
    Param(
      'grammar',
      'Optional declarative sketch grammar rules (semicolon- or newline-separated)',
      fallback: '',
    ),
    Param('gdex', 'Pick illustrative examples by GDEX quality score: yes or no', fallback: 'yes'),
    Param(
      'over_time',
      'Compute a Diachronic Word Sketch tracking collocate shifts across texts/slices: yes or no',
      fallback: 'no',
    ),
    Param(
      'bins',
      'Sequential slices when over_time=yes on a single text (2..12)',
      type: 'integer',
      fallback: 3,
    ),
    Param(
      'network',
      'Optional 2-hop collocation network output: no, yes, dot, or graphml',
      fallback: 'no',
    ),
  ],
  _sketch,
  _showSketch,
);

Future<Json> _sketch(Library library, Json a) async {
  final word = (a['word'] as String).trim();
  final limit = a['limit'] as int;
  final pos = (a['pos'] as String).trim();
  final structure = (a['structure'] as String).trim();
  final graphNode = (a['graph_node'] as String).trim();
  final grammarSrc = (a['grammar'] as String).trim();
  final gdexRaw = (a['gdex'] as String).trim().toLowerCase();
  final overTimeRaw = (a['over_time'] as String).trim().toLowerCase();
  final bins = a['bins'] as int;
  final netMode = (a['network'] as String).trim().toLowerCase();

  if (word.isEmpty) throw UserError('Expected a target word or lemma');
  if (limit > 50) throw UserError('At most 50 partners per relation');
  if (bins < 2 || bins > 12) throw UserError('bins must be between 2 and 12');
  if (!const {'no', 'yes', 'dot', 'graphml'}.contains(netMode)) {
    throw UserError('Unknown network "$netMode": use no, yes, dot, or graphml');
  }
  final useGdex = gdexRaw != 'no' && gdexRaw != 'false';
  final overTime = overTimeRaw == 'yes' || overTimeRaw == 'true';

  SketchGrammar? customGrammar;
  if (grammarSrc.isNotEmpty) {
    try {
      customGrammar = parseSketchGrammar(grammarSrc);
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
  }

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final scoped = structure.isNotEmpty || graphNode.isNotEmpty;
  final scope = scoped
      ? Subcorpus.ofPacks('sketch', packs, structure: structure, graphNode: graphNode)
      : null;
  final tokenScope = scope == null
      ? null
      : {for (final slice in scope.slices) slice.pack: slice.tokens().toSet()};
  final res = wordSketch(
    packs,
    word,
    limitPerRelation: limit,
    pos: pos.isEmpty ? null : pos,
    structure: structure.isEmpty ? null : structure,
    graphNode: graphNode.isEmpty ? null : graphNode,
    grammar: customGrammar,
    useGdex: useGdex,
  );

  Json? diachronicJson;
  if (overTime) {
    final dia = diachronicWordSketch(
      packs,
      word,
      bins: bins,
      limitPerRelation: limit,
      pos: pos.isEmpty ? null : pos,
      structure: structure.isEmpty ? null : structure,
      graphNode: graphNode.isEmpty ? null : graphNode,
      grammar: customGrammar,
      useGdex: useGdex,
    );
    diachronicJson = {
      'eras': dia.eras,
      'shifts': [
        for (final s in dia.shifts)
          {
            'relation': s.relation,
            'word': s.word,
            'total_count': s.totalCount,
            'early_log_dice': double.parse(s.earlyLogDice.toStringAsFixed(2)),
            'late_log_dice': double.parse(s.lateLogDice.toStringAsFixed(2)),
            'delta_log_dice': double.parse(s.deltaLogDice.toStringAsFixed(2)),
            'timeline': [
              for (final pt in s.timeline)
                {
                  'era': pt.era,
                  'count': pt.count,
                  'log_dice': double.parse(pt.logDice.toStringAsFixed(2)),
                },
            ],
          },
      ],
    };
  }

  Json? netJson;
  String? netExport;
  if (netMode != 'no') {
    final net = collocationNetwork(packs, word, depth: 2, maxNeighbors: 6, tokenScope: tokenScope);
    netJson = {
      'seed': net.seed,
      'opportunity': 'legacy-window',
      'nodes': net.nodes,
      'edges': [
        for (final e in net.edges)
          {
            'source': e.source,
            'target': e.target,
            'cooccurrence': e.cooccurrence,
            'score': double.parse(e.score.toStringAsFixed(2)),
            'hop': e.hop,
          },
      ],
    };
    if (netMode == 'dot') netExport = net.toDot();
    if (netMode == 'graphml') netExport = net.toGraphMl();
  }
  return {
    'target': res.target,
    'occurrences': res.totalOccurrences,
    'has_syntax': res.hasSyntax,
    'grammar': res.grammarName,
    'gdex': res.usedGdex,
    if (pos.isNotEmpty) 'pos': pos.toUpperCase(),
    if (structure.isNotEmpty) 'structure': structure,
    if (graphNode.isNotEmpty) 'graph_node': graphNode,
    'relations': {
      for (final e in res.relations.entries)
        e.key: [
          for (final p in e.value)
            {
              'word': p.word,
              'count': p.count,
              'log_dice': double.parse(p.logDice.toStringAsFixed(2)),
              'sample_ref': ?p.sampleRef,
              if (p.sampleText != null) 'sample_text': p.sampleText,
            },
        ],
    },
    'diachronic': ?diachronicJson,
    'network': ?netJson,
    'network_export': ?netExport,
    'methods_receipt': _statisticsReceipt(
      'sketch',
      a,
      {'text': packs},
      normalization: 'sketch-layer-specific-v1',
      selection: scoped
          ? 'scope-endpoints-and-bridges; contiguous-network-windows-v1'
          : 'unfiltered',
      effectiveSelection: tokenScope == null
          ? null
          : {for (final e in tokenScope.entries) e.key.info.id: e.value.length},
    ),
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showSketch(Json r) {
  if (r['network_export'] case final exported?) return exported as String;
  final rels = (r['relations'] as Map).cast<String, Object?>();
  final meta = <String>[
    '${r['occurrences']} occurrences',
    r['has_syntax'] == true ? 'grammar ${r['grammar'] ?? 'ud-default'}' : 'positional fallback',
    if (r['pos'] != null) 'POS ${r['pos']}',
    if (r['gdex'] == true) 'GDEX',
  ];
  final lines = <String>['Word Sketch for "${r['target']}" (${meta.join(' · ')})'];
  for (final e in rels.entries) {
    final partners = (e.value as List).cast<Json>();
    lines.add('  ${e.key}:');
    for (final p in partners) {
      lines.add(
        '    ${'${p['count']}'.padLeft(5)}  ${p['word']}  (LogDice ${p['log_dice']})'
        '${p['sample_ref'] == null ? '' : '  e.g. ${p['sample_ref']}'}',
      );
    }
  }
  if (r['diachronic'] case final Json dia) {
    final eras = (dia['eras'] as List).cast<String>();
    final shifts = (dia['shifts'] as List).cast<Json>();
    lines.add('  Diachronic shifts across ${eras.join(' -> ')}:');
    for (final s in shifts.take(15)) {
      final delta = (s['delta_log_dice'] as num).toDouble();
      final sign = delta >= 0 ? '+' : '';
      lines.add(
        '    ${s['relation']} · ${s['word']}  '
        '(early ${s['early_log_dice']} -> late ${s['late_log_dice']}, Δ$sign${delta.toStringAsFixed(2)})',
      );
    }
  }
  if (r['network'] case final Json net) {
    final edges = (net['edges'] as List).cast<Json>();
    lines.add(
      '  Legacy window collocation network (${(net['nodes'] as List).length} nodes, ${edges.length} edges):',
    );
    for (final e in edges.take(20)) {
      lines.add(
        '    ${e['source']} -- ${e['target']} (score ${e['score']}, f=${e['cooccurrence']})',
      );
    }
  }
  return lines.join('\n');
}

const _sketchDiffCommand = Command(
  'sketch-diff',
  'word_sketch_diff',
  'Sketch Engine-style Sketch Diff comparing two words/lemmas (or the same word across two '
      'subcorpora via --against) by Universal Dependencies grammatical relation and delta LogDice.',
  [
    Param('text', 'Comma-separated installed text IDs or all for the first word', required: true),
    Param('word', 'First word or lemma', required: true),
    Param('other', 'Second word or lemma to compare against', required: true),
    Param('against', 'Optional text ID(s) for the second word (defaults to text)'),
    Param(
      'limit',
      'Most partners per grammatical relation, up to 50',
      type: 'integer',
      fallback: 15,
    ),
  ],
  _sketchDiff,
  _showSketchDiff,
);

Future<Json> _sketchDiff(Library library, Json a) async {
  final wordA = (a['word'] as String).trim();
  final wordB = (a['other'] as String).trim();
  final limit = a['limit'] as int;
  if (wordA.isEmpty || wordB.isEmpty) throw UserError('Expected two target words or lemmas');
  if (limit > 50) throw UserError('At most 50 partners per relation');
  final packsA = await _resolveTextPacks(library, a['text'] as String);
  final against = (a['against'] as String?)?.trim();
  final packsB = against != null && against.isNotEmpty
      ? await _resolveTextPacks(library, against)
      : null;
  final res = sketchDiff(packsA, wordA, wordB, packsB: packsB, limitPerRelation: limit);
  return {
    'word_a': res.wordA,
    'word_b': res.wordB,
    'occurrences_a': res.occurrencesA,
    'occurrences_b': res.occurrencesB,
    'has_syntax': res.hasSyntax,
    'relations': {
      for (final e in res.relations.entries)
        e.key: [
          for (final p in e.value)
            {
              'word': p.word,
              'count_a': p.countA,
              'count_b': p.countB,
              'log_dice_a': double.parse(p.logDiceA.toStringAsFixed(2)),
              'log_dice_b': double.parse(p.logDiceB.toStringAsFixed(2)),
              'delta_log_dice': double.parse(p.deltaLogDice.toStringAsFixed(2)),
            },
        ],
    },
    'methods_receipt': _statisticsReceipt(
      'sketch-diff',
      a,
      {'a': packsA, 'b': packsB ?? packsA},
      normalization: 'sketch-layer-specific-v1',
      selection: 'unfiltered',
    ),
    'sources': [
      for (final p in {...packsA, ...?packsB}) _source(p.info),
    ],
  };
}

String _showSketchDiff(Json r) {
  final rels = (r['relations'] as Map).cast<String, Object?>();
  final lines = <String>[
    'Sketch Diff: "${r['word_a']}" (${r['occurrences_a']}) vs "${r['word_b']}" (${r['occurrences_b']})',
  ];
  for (final e in rels.entries) {
    final partners = (e.value as List).cast<Json>();
    lines.add('  ${e.key}:');
    for (final p in partners) {
      final delta = (p['delta_log_dice'] as num).toDouble();
      final sign = delta >= 0 ? '+' : '';
      lines.add(
        '    ${p['word']}  A:${p['count_a']} (${p['log_dice_a']}) · '
        'B:${p['count_b']} (${p['log_dice_b']}) · Δ $sign${delta.toStringAsFixed(2)}',
      );
    }
  }
  return lines.join('\n');
}

/// Machine-readable companion for direct statistical commands. Keep raw CSV,
/// TSV and script formats unchanged; the JSON envelope retains the receipt.
Json _statisticsReceipt(
  String operation,
  Json args,
  Map<String, List<Pack>> roles, {
  required String normalization,
  required String selection,
  List<String> excludeTerms = const [],
  Object? effectiveSelection,
  String? output,
}) => {
  'schema': 'folio.statistics-receipt',
  'version': 1,
  'engine': folioVersionLabel,
  'operation': operation,
  'normalization': normalization,
  'selection': selection,
  'exclude_terms': excludeTerms,
  'effective_selection': ?effectiveSelection,
  if (output != null) 'output_sha256': sha256.convert(utf8.encode(output)).toString(),
  'settings': {
    for (final entry in args.entries)
      if (entry.key != 'format' && entry.key != 'exclude_terms') entry.key: entry.value,
  },
  'inputs': {
    for (final role in roles.entries)
      role.key: [
        for (final pack in role.value)
          {
            ..._source(pack.info),
            'sha256': sha256.convert(pack.bytes).toString(),
            'tokens': pack.tokenCount,
            'passages': pack.passageCount,
            'layers': pack.layerNames.toList()..sort(),
          },
      ],
  },
};

List<String> _lexicalExcludeTerms(Json a) {
  try {
    return parseLexicalExclusionTerms((a['exclude_terms'] as String?) ?? '');
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
}

const _textometryCommand = Command(
  'textometry',
  'corpus_textometry',
  'Corpus textometry across one or more texts or a TEI structural subcorpus: lexical richness '
      '(TTR, MATTR, hapax), multi-metric collocations (LogDice, MI, MI3, t-score, log-likelihood), '
      'dispersion (Juilland D, Gries DP), and Correspondence Analysis (CA) coordinates.',
  [
    Param('text', 'Comma-separated installed text IDs or all', required: true),
    Param('query', 'Optional query for collocation and dispersion analysis'),
    Param('part', 'Optional exact passage reference or part identifier'),
    Param('exclude_terms', 'Comma-separated words or lemmas to hide from collocation candidates'),
    Param('structure', 'Optional TEI structural subcorpus selector (e.g. quote or -quote)'),
    Param(
      'graph_node',
      'Optional CorpusGraph node/feature filter (e.g. clause[typ=WayX] or -phrase[function=Objc])',
    ),
    Param(
      'metric',
      'Collocation sort metric: logdice, mi, mi3, tscore, or ll',
      fallback: 'logdice',
    ),
    Param('window', 'Collocation window radius in tokens (1-20)', type: 'integer', fallback: 5),
    Param(
      'opportunity',
      'Collocation population: token-context or legacy-window',
      fallback: 'token-context',
    ),
    Param('ca', 'yes: compute 2D Correspondence Analysis across texts/parts', fallback: 'no'),
    Param('ca_max_rows', 'First nonempty CA rows (0 = all)', type: 'integer', fallback: 0),
    Param('ca_max_columns', 'Most frequent CA features (1..200)', type: 'integer', fallback: 100),
    Param('limit', 'Most collocates to return, up to 100', type: 'integer', fallback: 25),
  ],
  _textometry,
  _showTextometry,
);

Future<Json> _textometry(Library library, Json a) async {
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final structure = a['structure'] as String?;
  final graphNode = a['graph_node'] as String?;
  final part = (a['part'] as String?)?.trim();
  final metricName = (a['metric'] as String).trim().toLowerCase();
  final metric = switch (metricName) {
    'logdice' => AssociationMetric.logDice,
    'mi' => AssociationMetric.mi,
    'mi3' => AssociationMetric.mi3,
    'tscore' => AssociationMetric.tScore,
    'll' => AssociationMetric.logLikelihood,
    _ => throw UserError('Unknown metric "$metricName": use logdice, mi, mi3, tscore, or ll'),
  };
  final opportunity = (a['opportunity'] as String).trim().toLowerCase();
  if (!const {'token-context', 'legacy-window'}.contains(opportunity)) {
    throw UserError('Unknown opportunity "$opportunity": use token-context or legacy-window');
  }
  final window = a['window'] as int;
  if (window < 1 || window > 20) throw UserError('Window must be between 1 and 20');
  final limit = a['limit'] as int;
  if (limit < 0 || limit > 100) throw UserError('Expected 0 to 100 collocates');
  final runCa = (a['ca'] as String).trim().toLowerCase() == 'yes';
  final caMaxRows = a['ca_max_rows'] as int;
  final caMaxColumns = a['ca_max_columns'] as int;
  if (caMaxRows < 0 || caMaxColumns < 1 || caMaxColumns > 200) {
    throw UserError('CA row cap must be nonnegative and column cap between 1 and 200');
  }

  final subName = [
    if (part != null && part.isNotEmpty) part,
    if (structure != null && structure.trim().isNotEmpty) structure.trim(),
    if (graphNode != null && graphNode.trim().isNotEmpty) graphNode.trim(),
  ].join(' & ');
  final rawQuery = (a['query'] as String?)?.trim();
  final excludeTerms = _lexicalExcludeTerms(a);
  final sub = Subcorpus.ofPacks(
    subName.isEmpty ? 'corpus' : subName,
    packs,
    part: part,
    structure: structure,
    graphNode: graphNode,
  );
  final tokenScope = subName.isEmpty
      ? null
      : {for (final slice in sub.slices) slice.pack: slice.tokens().toSet()};
  final rich = lexicalRichness(sub);

  final ocrWarn = assessCorpusOcrShare(packs);
  final out = <String, Object?>{
    'subcorpus': sub.name,
    'richness': {
      'tokens': rich.tokens,
      'types': rich.types,
      'hapax': rich.hapax,
      'ttr': double.parse(rich.ttr.toStringAsFixed(4)),
      'mattr': double.parse(rich.mattr.toStringAsFixed(4)),
      'mattr_window': rich.mattrWindow,
    },
    if (ocrWarn.hasWarning) 'ocr_warning': ocrWarn.toJson(),
    'sources': [for (final p in packs) _source(p.info)],
  };

  out['methods_receipt'] = _statisticsReceipt(
    'textometry',
    a,
    {'text': packs},
    normalization: 'pack-search-fold-v1',
    selection: subName.isEmpty
        ? 'collocation-candidates-only; richness/dispersion/CA unfiltered'
        : 'scope-original-tokens-contiguous-windows-v1; collocation-candidates-only exclusions',
    excludeTerms: excludeTerms,
    effectiveSelection: tokenScope == null
        ? null
        : {for (final e in tokenScope.entries) e.key.info.id: e.value.length},
  );
  if (excludeTerms.isNotEmpty && (rawQuery == null || rawQuery.isEmpty)) {
    throw UserError('exclude_terms in textometry requires a collocation query');
  }
  if (rawQuery != null && rawQuery.isNotEmpty) {
    final Query q;
    try {
      q = Query.parse(rawQuery);
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
    final context = opportunity == 'token-context'
        ? collocationContextAnalysis(
            packs,
            q,
            window: window,
            sortBy: metric,
            limit: limit,
            excludeTerms: excludeTerms,
            tokenScope: tokenScope,
          )
        : null;
    final colls =
        context?.rows.map((row) => row.score).toList() ??
        collocationsFor(
          packs,
          q,
          window: window,
          sortBy: metric,
          limit: limit,
          excludeTerms: excludeTerms,
          tokenScope: tokenScope,
        );
    if (excludeTerms.isNotEmpty) out['exclude_terms'] = excludeTerms;
    out['query'] = rawQuery;
    out['metric'] = metricName;
    out['collocation_opportunity'] = opportunity;
    if (context != null) {
      out['collocation_population'] = {
        'query_matches': context.queryMatches,
        'excluded_node_tokens': context.excludedNodeTokens,
        'eligible_tokens': context.eligibleTokens,
        'context_tokens': context.contextTokens,
        'background_tokens': context.eligibleTokens - context.contextTokens,
      };
    }
    out['collocations'] = [
      for (var i = 0; i < colls.length; i++)
        {
          'word': colls[i].word,
          'cooccurrence': colls[i].cooccurrence,
          'corpus_freq': colls[i].corpusFreq,
          'log_dice': double.parse(colls[i].logDice.toStringAsFixed(2)),
          'mi': double.parse(colls[i].mi.toStringAsFixed(2)),
          'mi3': double.parse(colls[i].mi3.toStringAsFixed(2)),
          't_score': double.parse(colls[i].tScore.toStringAsFixed(2)),
          'll': double.parse(colls[i].logLikelihood.toStringAsFixed(2)),
          if (context != null) 'contingency': context.rows[i].table.toJson(),
        },
    ];
    if (packs.length == 1) {
      final disp = computeDispersion(
        packs.single,
        q.run(packs.single),
        allowedTokens: tokenScope?[packs.single],
      );
      out['dispersion'] = {
        'matches': disp.totalMatches,
        'eligible_tokens': disp.totalWords,
        'parts': disp.partsCount,
        'parts_with_hits': disp.partsWithHits,
        'juilland_d': double.parse(disp.juillandD.toStringAsFixed(4)),
        'gries_dp': double.parse(disp.griesDP.toStringAsFixed(4)),
      };
    }
  }

  if (runCa) {
    final input = correspondenceInput(packs, tokenScope: tokenScope, maxRows: caMaxRows);
    final ca = correspondenceAnalysis(input.table, maxColumns: caMaxColumns);
    out['correspondence_analysis'] = {
      'eigenvalues': ca.eigenvalues,
      'explained_inertia_pct': ca.explainedInertia,
      'total_inertia': ca.totalInertia,
      'rows': ca.rowCoords,
      'columns': ca.colCoords,
      'population': {
        'source_rows': input.sourceRows,
        'row_cap': caMaxRows,
        'column_cap': caMaxColumns,
        'retained_rows': ca.retainedRows,
        'retained_columns': ca.retainedColumns,
        'excluded_zero_mass_rows': ca.excludedRows,
        'input_tokens': ca.inputTokens,
        'retained_tokens': ca.retainedTokens,
        'feature_unit': 'lemma-else-word-else-form',
        'grouping': packs.length > 1 ? 'pack' : 'part',
      },
    };
  }

  return out;
}

String _showTextometry(Json r) {
  final rich = r['richness'] as Json;
  final lines = <String>[
    'Subcorpus "${r['subcorpus']}": ${rich['tokens']} tokens · ${rich['types']} types · '
        '${rich['hapax']} hapax · TTR ${rich['ttr']} · MATTR(${rich['mattr_window']}) ${rich['mattr']}',
    if (r['ocr_warning'] case final Json ow) 'Warning: ${ow['message']}',
  ];
  if (r['dispersion'] case final Json disp) {
    lines.add(
      'Dispersion: ${disp['matches']} matches in ${disp['parts_with_hits']}/${disp['parts']} parts · '
      'Juilland D ${disp['juilland_d']} · Gries DP ${disp['gries_dp']}',
    );
  }
  final colls = _list(r, 'collocations');
  if (r['collocation_opportunity'] case final String opportunity) {
    lines.add(
      opportunity == 'token-context'
          ? 'Unique-token contexts; signed G² and context LogDice are descriptive.'
          : 'Legacy window presence; corpus-token margins may be incompatible (heuristic only).',
    );
  }
  if (colls.isNotEmpty) {
    lines.add('Collocations (sorted by ${r['metric']}):');
    for (final c in colls) {
      lines.add(
        '  ${'${c['cooccurrence']}'.padLeft(5)}  ${c['word']}  '
        '(LogDice ${c['log_dice']}, MI ${c['mi']}, t ${c['t_score']}, G² ${c['ll']})',
      );
    }
  }
  if (r['correspondence_analysis'] case final Json ca) {
    final inertia = (ca['explained_inertia_pct'] as List)
        .map((v) => (v as num).toStringAsFixed(2))
        .join('%, ');
    final rows = (ca['rows'] as Map).cast<String, Object?>();
    lines.add(
      inertia.isEmpty
          ? 'Correspondence Analysis: no nonzero axes.'
          : 'Correspondence Analysis (inertia: $inertia%):',
    );
    if (ca['population'] case final Json population) {
      lines.add(
        '  Retained ${(population['retained_rows'] as List).length}/${population['source_rows']} rows; ${population['retained_tokens']}/${population['input_tokens']} input tokens.',
      );
    }
    for (final e in rows.entries) {
      lines.add(
        '  ${e.key}: ${(e.value as List).map((v) => (v as num).toStringAsFixed(4)).join(', ')}',
      );
    }
  }
  return lines.join('\n');
}

/// Resolves a comma-separated list of pack IDs (or `all`) to open [Pack]s.
Future<List<Pack>> _resolveTextPacks(Library library, String spec) async {
  final trimmed = spec.trim();
  final Iterable<String> ids;
  if (trimmed.startsWith('scope:')) {
    ids = _resolveScopeSpec(library, trimmed).matchedIds;
  } else {
    final requested = trimmed.split(',').map((s) => s.trim()).toSet();
    if (requested.contains('') || (requested.contains('all') && requested.length > 1)) {
      throw UserError('Choose text ids, all, or scope:<name>');
    }
    ids = requested.contains('all') ? _readable(library) : requested;
  }
  final packs = <Pack>[];
  for (final id in ids) {
    packs.add(await openOnce(library, id));
  }
  if (packs.isEmpty) throw UserError('No installed texts found');
  return packs;
}

const _reuseCommand = Command(
  'reuse',
  'corpus_text_reuse',
  'Corpus-wide text reuse, unnamed-citation, and cross-lingual paraphrase detection '
      '(Passim / Text-PAIR / TRACER / Tesserae). Combines character or word winnowing shingles '
      '+ diagonal-banded affine-gap Smith-Waterman alignment with rare-word allusions, optional '
      'MeaningIndex semantic paraphrase retrieval, explicit-citation masking, common-source tagging, '
      'and transmission clustering.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('against', 'Optional target text IDs to scan against (default: all-pairs across text)'),
    Param('directed', 'yes: retain both pair directions for ranking evaluation', fallback: 'no'),
    Param('ranking', 'yes: include a digest-pinned saved ranking in JSON', fallback: 'no'),
    Param('mode', 'verbatim, allusion, tesserae, paraphrase, hybrid, or all', fallback: 'hybrid'),
    Param(
      'tesserae_stopword_count',
      'Tesserae legacy top-frequency exclusions; zero disables',
      type: 'integer',
      fallback: 10,
    ),
    Param('tesserae_exclude_terms', 'Optional comma-separated Tesserae lexical anchors to exclude'),
    Param(
      'anchor_profile',
      'Versioned Tesserae anchor profile JSON; overrides anchor settings',
      table: true,
    ),
    Param(
      'tesserae_max_source_df_ratio',
      'Optional maximum source-passage incidence fraction in (0,1]',
    ),
    Param('feature', 'auto, char, surface, spelling, lemma, or domain', fallback: 'auto'),
    Param('min_tokens', 'Minimum aligned tokens per match', type: 'integer', fallback: 4),
    Param(
      'unattributed',
      'yes: exclude matches already marked in TEI <quote>/<cit> or apparatus fontium',
      fallback: 'no',
    ),
    Param(
      'common_source',
      'Optional comma-separated canonical anchor text IDs (e.g. vulgata,sblgnt) to flag shared common sources',
    ),
    Param(
      'min_cosine',
      'Minimum cosine similarity (0..1) for paraphrase/all semantic matching',
      fallback: '0.72',
    ),
    Param(
      'cluster',
      'yes: group overlapping reused passages into overlap-density transmission clusters',
      fallback: 'yes',
    ),
    Param(
      'min_overlap',
      'Minimum overlap-density community threshold (0..1) for clustering (default 0.35)',
      fallback: '0.35',
    ),
    Param(
      'cluster_align',
      'yes: compute Passim-style multi-sequence consensus alignment for each cluster',
      fallback: 'no',
    ),
    Param(
      'verify_ai',
      'yes: build licence-screened AI triage prompts for candidate matches (opt-in; respects no-AI/ND guards)',
      fallback: 'no',
    ),
    Param(
      'align',
      'yes: include word-by-word alignment diff (exact/normalized/substitution/ins/del)',
      fallback: 'no',
    ),
    Param(
      'promote',
      'yes: batch-promote matched parallels into target packs\' apparatus fontium',
      fallback: 'no',
    ),
    Param(
      'heatmap',
      'Optional section-by-section borrowing heatmap output: no, csv, or svg',
      fallback: 'no',
    ),
    Param(
      'use_index',
      'yes: incrementally build/reuse persistent .folio-ridx sidecar index and report reuse stats',
      fallback: 'no',
    ),
    Param('limit', 'Most reuse matches to return, up to 200', type: 'integer', fallback: 30),
  ],
  _reuse,
  _showReuse,
  stores: true,
);

Future<Json> _reuse(Library library, Json a) async {
  final mode = ReuseMode.values.where((m) => m.name == (a['mode'] as String).trim()).firstOrNull;
  if (mode == null) {
    throw UserError(
      'Unknown mode "${a['mode']}": use verbatim, allusion, tesserae, paraphrase, hybrid, or all',
    );
  }
  final feature = ReuseFeature.values
      .where((f) => f.name == (a['feature'] as String).trim())
      .firstOrNull;
  if (feature == null) {
    throw UserError(
      'Unknown feature "${a['feature']}": use auto, char, surface, spelling, lemma, or domain',
    );
  }
  TesseraeAnchorProfile? anchorProfile;
  if (a['anchor_profile'] case final String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Json) throw const FormatException('Expected profile JSON object');
      anchorProfile = TesseraeAnchorProfile.fromJson(decoded);
    } on FormatException catch (error) {
      throw UserError(error.message);
    }
    if (mode != ReuseMode.tesserae) throw UserError('anchor_profile requires mode=tesserae');
  }
  final tesseraeStops = a['tesserae_stopword_count'] as int;
  final tesseraeExclusions = _lexicalExcludeTerms({'exclude_terms': a['tesserae_exclude_terms']});
  final rawTesseraeDf = a['tesserae_max_source_df_ratio'] as String?;
  final tesseraeDf = rawTesseraeDf == null ? null : double.tryParse(rawTesseraeDf);
  if (rawTesseraeDf != null &&
      (tesseraeDf == null || !tesseraeDf.isFinite || tesseraeDf <= 0 || tesseraeDf > 1)) {
    throw UserError('tesserae_max_source_df_ratio must be in (0, 1]');
  }
  if (mode != ReuseMode.tesserae &&
      (tesseraeStops != 10 || tesseraeExclusions.isNotEmpty || tesseraeDf != null)) {
    throw UserError('Tesserae anchor settings require mode=tesserae');
  }
  final minTokens = a['min_tokens'] as int;
  final limit = a['limit'] as int;
  if (limit > 200) throw UserError('At most 200 matches');
  final doCluster = (a['cluster'] as String).trim().toLowerCase() == 'yes';
  final minOverlap = double.tryParse((a['min_overlap'] as String).trim()) ?? 0.35;
  if (minOverlap < 0 || minOverlap > 1.0) {
    throw UserError('min_overlap must be between 0 and 1');
  }
  final doClusterAlign = (a['cluster_align'] as String).trim().toLowerCase() == 'yes';
  final doVerifyAi = (a['verify_ai'] as String).trim().toLowerCase() == 'yes';
  final heatmapFmt = (a['heatmap'] as String).trim().toLowerCase();
  if (!const {'no', 'csv', 'svg'}.contains(heatmapFmt)) {
    throw UserError('Unknown heatmap "$heatmapFmt": use no, csv, or svg');
  }
  final useIndex = (a['use_index'] as String).trim().toLowerCase() == 'yes';
  final unattributedOnly = (a['unattributed'] as String).trim().toLowerCase() == 'yes';
  final minCosine = double.tryParse((a['min_cosine'] as String).trim()) ?? 0.72;
  if (minCosine <= 0 || minCosine > 1.0) {
    throw UserError('min_cosine must be between 0 and 1');
  }
  final commonSourceIds = [
    for (final id in ((a['common_source'] as String?) ?? '').split(','))
      if (id.trim().isNotEmpty) id.trim(),
  ];
  final doAlign = (a['align'] as String).trim().toLowerCase() == 'yes';
  final doPromote = (a['promote'] as String).trim().toLowerCase() == 'yes';

  final primaryPacks = await _resolveTextPacks(library, a['text'] as String);
  final againstSpec = (a['against'] as String?)?.trim();
  final againstPacks = (againstSpec == null || againstSpec.isEmpty)
      ? null
      : await _resolveTextPacks(library, againstSpec);
  final packById = <String, Pack>{
    for (final p in primaryPacks) p.info.id: p,
    if (againstPacks != null)
      for (final p in againstPacks) p.info.id: p,
  };
  if (anchorProfile != null) {
    try {
      anchorProfile.check(packById.values.map((p) => p.info.language));
    } on FormatException catch (error) {
      throw UserError(error.message);
    }
  }
  final recipe = ReuseRecipe(
    mode: mode,
    feature: feature,
    minAlignedTokens: minTokens < 2 ? 2 : minTokens,
    maxResults: limit,
    unattributedOnly: unattributedOnly,
    minCosine: minCosine,
    commonSourceIds: commonSourceIds,
    directed: a['directed'] == 'yes',
    tesseraeAnchorProfile: anchorProfile,
    tesseraeStopwordCount: tesseraeStops,
    tesseraeExcludeTerms: tesseraeExclusions,
    tesseraeMaxSourceDfRatio: tesseraeDf,
  );

  final combined = <ReuseMatch>[];
  final runLexical = mode != ReuseMode.paraphrase;
  if (runLexical) {
    if (againstPacks == null) {
      final index = ReuseIndex.build(primaryPacks, recipe: recipe);
      combined.addAll(index.scanAll());
    } else {
      final index = ReuseIndex.build(againstPacks, recipe: recipe);
      for (final p in primaryPacks) {
        combined.addAll(index.scan(p));
      }
    }
  }

  final runSemantic = mode == ReuseMode.paraphrase || mode == ReuseMode.all;
  var semanticPacksIndexed = 0;
  final missingVectors = runSemantic ? packById.keys.toSet() : <String>{};
  if (runSemantic && library is MeaningLibrary) {
    final vectors = <String, List<EmbeddedPiece>>{};
    for (final entry in packById.entries) {
      final idx = await openMeaning(library, entry.value);
      if (idx != null && idx.done > 0) {
        final pieces = idx.pieceVectors();
        if (pieces.isEmpty) continue;
        vectors[entry.key] = pieces;
        if (idx.complete) missingVectors.remove(entry.key);
        semanticPacksIndexed++;
      }
    }
    if (againstPacks == null) {
      final list = primaryPacks;
      for (var i = 0; i < list.length; i++) {
        final va = vectors[list[i].info.id];
        if (va == null || va.isEmpty) continue;
        for (var j = recipe.directed ? 0 : i + 1; j < list.length; j++) {
          if (i == j) continue;
          final vb = vectors[list[j].info.id];
          if (vb == null || vb.isEmpty) continue;
          combined.addAll(
            semanticParaphrasePieceMatches(
              list[i],
              list[j],
              va,
              vb,
              minCosine: minCosine,
              limit: limit,
              unattributedOnly: unattributedOnly,
            ),
          );
        }
      }
    } else {
      for (final p in primaryPacks) {
        final vp = vectors[p.info.id];
        if (vp == null || vp.isEmpty) continue;
        for (final aPack in againstPacks) {
          if (aPack.info.id == p.info.id) continue;
          final va = vectors[aPack.info.id];
          if (va == null || va.isEmpty) continue;
          combined.addAll(
            semanticParaphrasePieceMatches(
              aPack,
              p,
              va,
              vp,
              minCosine: minCosine,
              limit: limit,
              unattributedOnly: unattributedOnly,
            ),
          );
        }
      }
    }
  }

  var matches = combined;
  if (commonSourceIds.isNotEmpty) {
    matches = annotateCommonSources(matches, commonSourceIds.toSet());
  }
  matches.sort(ReuseMatch.byScore);
  matches = matches.take(limit).toList();

  var promotedCount = 0;
  if (doPromote && library is WritableLibrary) {
    final targetIds = {for (final m in matches) m.targetId};
    for (final tid in targetIds) {
      final tPack = packById[tid];
      if (tPack == null) continue;
      final res = promoteReuseMatchesToFontium(tPack, matches);
      if (res.added > 0) {
        await library.store(res.builder.build());
        promotedCount += res.added;
      }
    }
  }

  final packYears = <String, int>{
    for (final e in packById.entries) e.key: ?inferPackYear(e.value.info),
  };
  final clusters = doCluster
      ? clusterReuses(matches, minCommunityDensity: minOverlap, packYears: packYears)
      : const <ReuseCluster>[];
  final ocrWarn = assessCorpusOcrShare(packById.values.toList());

  Json? sidecarReport;
  if (useIndex) {
    final manager = LibraryIndexManager(library);
    final ridxRes = await manager.buildReuseIndex(packById.values.toList(), recipe: recipe);
    sidecarReport = {
      'used': true,
      'feature': feature.name,
      'packs': ridxRes.index.packs.length,
      'indexed_packs': ridxRes.stats.indexedPacks,
      'reused_packs': ridxRes.stats.reusedPacks,
      'bytes': ridxRes.bytes,
    };
  }

  final heatmap = heatmapFmt != 'no' ? buildReuseHeatmap(matches) : null;
  final heatmapOutput = switch (heatmapFmt) {
    'csv' => heatmap!.toCsv(),
    'svg' => heatmap!.toSvg(),
    _ => null,
  };

  return {
    'recipe': recipe.toJson(),
    'input_roles': {
      'text': [for (final p in primaryPacks) p.info.id],
      'against': againstPacks == null ? null : [for (final p in againstPacks) p.info.id],
    },
    'input_sha256': {
      for (final id in (packById.keys.toList()..sort()))
        id: sha256.convert(packById[id]!.bytes).toString(),
    },
    if (mode == ReuseMode.tesserae) 'anchor_algorithm_version': 'tesserae-rare-anchors-v1',
    if (runSemantic) 'missing_vector_indexes': missingVectors.toList()..sort(),
    if (a['ranking'] == 'yes')
      'ranking': SavedReuseRanking.capture(
        matches,
        packById,
        mode: mode.name,
        directed: recipe.directed || againstPacks != null,
        missingVectorIndexes: missingVectors.toList()..sort(),
      ).toJson(),
    if (ocrWarn.hasWarning) 'ocr_warning': ocrWarn.toJson(),
    'sidecar': ?sidecarReport,
    if (heatmap != null) 'heatmap': heatmap.toJson(),
    'heatmap_output': ?heatmapOutput,
    if (runSemantic) 'semantic_packs_indexed': semanticPacksIndexed,
    if (doPromote) 'promoted_fontium': promotedCount,
    'matches': [
      for (final m in matches)
        {
          'tier': m.tier,
          'score': double.parse(m.score.toStringAsFixed(2)),
          'identity': double.parse(m.identity.toStringAsFixed(3)),
          'significance': double.parse(m.significance.toStringAsFixed(2)),
          'aligned_tokens': m.alignedTokens,
          'is_attributed': m.isAttributed,
          'common_source': ?m.commonSource,
          'source': {'text': m.sourceId, 'ref': m.sourceRef, 'snippet': m.sourceText},
          'target': {'text': m.targetId, 'ref': m.targetRef, 'snippet': m.targetText},
          if (m.alignment.isNotEmpty)
            'diff': [
              for (final op in m.alignment.take(40))
                {'op': op.kind.name, 'a': op.source, 'b': op.target},
            ],
          if (doAlign && packById[m.sourceId] != null && packById[m.targetId] != null)
            'alignment': [
              for (final tok in alignReuseMatch(m, packById[m.sourceId]!, packById[m.targetId]!))
                {'source': tok.sourceToken, 'target': tok.targetToken, 'kind': tok.kind.name},
            ],
          if (doVerifyAi && packById[m.sourceId] != null && packById[m.targetId] != null)
            'ai_triage': buildReuseVerificationPrompt(
              m,
              sourceInfo: packById[m.sourceId]!.info,
              targetInfo: packById[m.targetId]!.info,
            ).toJson(),
        },
    ],
    if (doCluster)
      'clusters': [
        for (final c in clusters)
          () {
            final msa = doClusterAlign
                ? alignReuseCluster(c, packById, packYears: packYears)
                : null;
            return {
              'id': c.id,
              'size': c.members.length,
              'density': double.parse(c.density.toStringAsFixed(3)),
              'common_source': ?c.commonSource,
              'members': [
                for (final mem in c.members)
                  {
                    'text': mem.packId,
                    'ref': mem.ref,
                    'year': ?packYears[mem.packId],
                    'snippet': mem.text,
                  },
              ],
              if (msa != null) ...{
                'consensus_alignment': msa.toJson(),
                'consensus_ascii': msa.toAscii(),
                'consensus_markdown': msa.toMarkdown(),
              },
            };
          }(),
      ],
  };
}

String _showReuse(Json r) {
  if (r['heatmap_output'] case final String out) return out;
  final matches = _list(r, 'matches');
  final clusters = _list(r, 'clusters');
  final lines = <String>[
    '${matches.length} reuse matches'
        '${clusters.isEmpty ? '' : ' across ${clusters.length} clusters'}',
  ];
  for (final m in matches) {
    final s = m['source'] as Json, t = m['target'] as Json;
    final attr = m['is_attributed'] == true ? ' · attributed' : ' · unattributed';
    final shared = m['common_source'] != null ? ' · shared:${m['common_source']}' : '';
    lines.add(
      '  [${m['tier']} · score ${m['score']} · sig ${m['significance']} · '
      '${(100 * (m['identity'] as num)).toStringAsFixed(0)}%$attr$shared] '
      '${s['text']} ${s['ref']} ↔ ${t['text']} ${t['ref']}',
    );
    lines.add('    A: ${s['snippet']}');
    lines.add('    B: ${t['snippet']}');
    if (m['ai_triage'] case final Json triage) {
      if (triage['allowed'] == true) {
        lines.add(
          '    AI triage prompt ready (opt-in; outputs must be marked ai-generated / unreviewed)',
        );
      } else {
        lines.add('    AI triage blocked: ${triage['blocked_reason']}');
      }
    }
  }
  for (final c in clusters) {
    if (c['consensus_ascii'] case final String ascii when ascii.isNotEmpty) {
      lines.add('');
      lines.add('Cluster #${c['id']} consensus alignment (density ${c['density']}):');
      lines.add(ascii);
    }
  }
  return lines.join('\n');
}

const _collateMultiCommand = Command(
  'collate-multi',
  'collate_multiple_witnesses',
  'Collate 2 or more installed witness texts simultaneously into a variant graph (CollateX style) '
      'with historical spelling normalization and transposition detection. Supports alignment table, '
      'TEI parallel-segmentation XML, Stemmaweb GraphML, Graphviz DOT, and CSV output.',
  [
    Param('text', 'Comma-separated installed witness text IDs (at least 2)', required: true),
    Param('ref', 'Optional passage reference to collate (default: whole texts)'),
    Param('refs', 'Comma-separated corresponding ranges, one per witness in input order'),
    Param('spelling', 'yes: normalize historical spelling before alignment', fallback: 'yes'),
    Param('format', 'Output format: table, tei, graphml, dot, or csv', fallback: 'table'),
  ],
  _collateMulti,
  _showCollateMulti,
);

Future<Json> _collateMulti(Library library, Json a) async {
  final rawIds = (a['text'] as String)
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (rawIds.length < 2) throw UserError('Provide at least two comma-separated witness text IDs');
  final packs = <Pack>[];
  for (final id in rawIds) {
    packs.add(await openOnce(library, id));
  }
  final ref = (a['ref'] as String?)?.trim();
  final refs = (a['refs'] as String?)?.split(',').map((r) => r.trim()).toList();
  if (refs != null && (ref != null || refs.length != packs.length || refs.any((r) => r.isEmpty))) {
    throw UserError('Set one nonempty range per witness with --refs, or one shared --ref');
  }
  final normSpelling = (a['spelling'] as String).trim().toLowerCase() != 'no';
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'table', 'tei', 'graphml', 'dot', 'csv'}.contains(format)) {
    throw UserError('Unknown format "$format": use table, tei, graphml, dot, or csv');
  }

  final seenCount = <String, int>{};
  final inputs = <WitnessInput>[];
  for (final (i, p) in packs.indexed) {
    final witnessRef = refs?[i] ?? ref;
    final n = seenCount.update(p.info.id, (v) => v + 1, ifAbsent: () => 1);
    final label = n == 1 ? p.info.id : '${p.info.id}#$n';
    inputs.add(
      witnessRef == null || witnessRef.isEmpty
          ? WitnessInput.fromPack(label, p)
          : WitnessInput.fromPassages(label, p, _find(p, witnessRef)),
    );
  }

  final collation = collateMultipleWitnesses(
    inputs,
    language: packs.first.info.language,
    normalizeSpelling: normSpelling,
  );

  final payload = switch (format) {
    'tei' => collation.toTeiParallelSegmentation(ref: ref ?? refs?.first),
    'graphml' => collation.toGraphMl(),
    'dot' => collation.toDot(),
    'csv' => collation.toCsv(),
    _ => null,
  };

  return {'format': format, ...collation.toJson(), 'witness_refs': ?refs, 'output': ?payload};
}

String _showCollateMulti(Json r) {
  if (r['output'] case final String out) return out;
  final segs = _list(r, 'segments');
  final trans = _list(r, 'transpositions');
  final lines = <String>[
    'Collated ${(r['witnesses'] as List).join(', ')} — ${segs.length} segments '
        '(${r['variant_count']} variant${trans.isEmpty ? '' : ', ${trans.length} transpositions'})',
  ];
  for (final s in segs) {
    if (s['variant'] != true) continue;
    final readings = (s['readings'] as Map).cast<String, Object?>();
    final summary = [for (final e in readings.entries) '${e.key}:"${e.value}"'].join(' | ');
    lines.add('  #${s['index']} [${s['category']}]  $summary');
  }
  return lines.join('\n');
}

const _stemmaCommand = Command(
  'stemma',
  'witness_stemma',
  'Phylogenetic stemmatology and contamination analysis (Neighbor-Joining, UPGMA, Fitch '
      'parsimony, and Bandelt-Dress Split Decomposition / SplitsTree) over an apparatus pack, '
      'multiple collated witness packs, or external CollateX/Stemmaweb GraphML. Exports summary, '
      'Newick, NEXUS, or NEXUS SPLITS.',
  [
    Param(
      'text',
      'One apparatus text ID, or 2+ comma-separated witness text IDs / scope:<name> to collate first',
    ),
    Param('graphml', 'Optional CollateX/Stemmaweb GraphML variant graph to analyze directly'),
    Param('method', 'nj, upgma, or splits', fallback: 'splits'),
    Param('ignore_orthographic', 'yes: exclude orthographic-only sites', fallback: 'yes'),
    Param(
      'bootstrap',
      'Optional Felsenstein bootstrap replicates (0..500; e.g. 100 for clade support %)',
      type: 'integer',
      fallback: 0,
    ),
    Param(
      'export',
      'Output view: summary, newick, nexus, splits-nexus, or agreement-csv',
      fallback: 'summary',
    ),
  ],
  _stemma,
  _showStemma,
);

Future<Json> _stemma(Library library, Json a) async {
  final rawText = (a['text'] as String?)?.trim() ?? '';
  final rawGraphMl = (a['graphml'] as String?)?.trim() ?? '';
  if (rawText.isEmpty && rawGraphMl.isEmpty) {
    throw UserError('Expected either text or graphml input');
  }
  final method = (a['method'] as String).trim().toLowerCase();
  final ignoreOrtho = (a['ignore_orthographic'] as String).trim().toLowerCase() != 'no';
  final bootReps = a['bootstrap'] as int;
  final export = (a['export'] as String).trim().toLowerCase();
  if (!const {'nj', 'upgma', 'splits'}.contains(method)) {
    throw UserError('Unknown method "$method": use nj, upgma, or splits');
  }
  if (bootReps < 0 || bootReps > 500) {
    throw UserError('bootstrap must be between 0 and 500');
  }
  if (!const {'summary', 'newick', 'nexus', 'splits-nexus', 'agreement-csv'}.contains(export)) {
    throw UserError(
      'Unknown export "$export": use summary, newick, nexus, splits-nexus, or agreement-csv',
    );
  }

  final CharacterMatrix matrix;
  if (rawGraphMl.isNotEmpty) {
    final collation = parseCollateGraphMl(rawGraphMl);
    matrix = CharacterMatrix.fromCollation(collation, ignoreOrthographic: ignoreOrtho);
  } else {
    final packs = await _resolveTextPacks(library, rawText);
    if (packs.length == 1) {
      final states = TextStates.of(packs.single);
      matrix = CharacterMatrix.fromTextStates(states, ignoreOrthographic: ignoreOrtho);
    } else {
      final collation = collateMultipleWitnesses(
        [for (final p in packs) WitnessInput.fromPack(p.info.id, p)],
        language: packs.first.info.language,
        normalizeSpelling: ignoreOrtho,
      );
      matrix = CharacterMatrix.fromCollation(collation, ignoreOrthographic: ignoreOrtho);
    }
  }

  final njTree = neighborJoining(matrix);
  final upgmaTree = upgma(matrix);
  final chosenTree = method == 'upgma' ? upgmaTree : njTree;
  final parsimony = matrix.sites.isEmpty ? 0 : fitchParsimonyScore(chosenTree, matrix);
  final net = splitDecomposition(matrix);
  final boot = bootReps > 0
      ? bootstrapSupport(matrix, replicates: bootReps, useUpgma: method == 'upgma')
      : null;

  final exported = switch (export) {
    'newick' => boot?.annotatedNewick ?? chosenTree.toNewick(),
    'nexus' => matrix.toNexus(),
    'splits-nexus' => net.toNexusSplits(),
    'agreement-csv' => witnessAgreementCsv(matrix),
    _ => null,
  };

  return {
    'method': method,
    'export': export,
    'witnesses': matrix.witnesses,
    'informative_sites': matrix.sites.length,
    'newick': boot?.annotatedNewick ?? chosenTree.toNewick(),
    'fitch_parsimony': parsimony,
    'incompatible_splits': net.incompatiblePairs,
    'reticulation_ratio': double.parse(net.reticulationRatio.toStringAsFixed(3)),
    'splits': [
      for (final s in net.splits)
        {
          'side_a': s.sideA,
          'side_b': s.sideB,
          'weight': double.parse(s.weight.toStringAsFixed(4)),
          'trivial': s.isTrivial,
        },
    ],
    'bootstrap': ?boot?.toJson(),
    'output': ?exported,
  };
}

String _showStemma(Json r) {
  if (r['output'] case final String out) return out;
  final wits = (r['witnesses'] as List).cast<String>();
  final splits = _list(r, 'splits');
  final lines = <String>[
    'Stemma (${r['method']}): ${wits.length} witnesses · ${r['informative_sites']} informative sites · '
        'Fitch parsimony ${r['fitch_parsimony']}',
    'Newick: ${r['newick']}',
    'Contamination check: ${r['incompatible_splits']} incompatible split pairs · '
        'reticulation ratio ${r['reticulation_ratio']}',
  ];
  for (final s in splits.where((x) => x['trivial'] != true)) {
    final a = (s['side_a'] as List).join(' ');
    final b = (s['side_b'] as List).join(' ');
    lines.add('  split ${s['weight']}: {$a} | {$b}');
  }
  return lines.join('\n');
}

const _publishCommand = Command(
  'publish',
  'publish_critical_edition',
  'Generate a multi-layer critical edition (apparatus criticus, fontium, testimoniorum, and '
      'commentary) as a standalone interactive HTML5 web edition (TEI Publisher style), Typst '
      'critical source, or LaTeX reledmac source.',
  [
    _text,
    Param('translation', 'Optional installed translation text ID for side-by-side web edition'),
    Param('format', 'web-edition, typst, or reledmac', fallback: 'web-edition'),
  ],
  _publish,
  _showPublish,
);

Future<Json> _publish(Library library, Json a) async {
  final id = (a['text'] as String).trim();
  final pack = await openOnce(library, id);
  final transId = (a['translation'] as String?)?.trim();
  final translation = (transId == null || transId.isEmpty)
      ? null
      : await openOnce(library, transId);
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'web-edition', 'typst', 'reledmac'}.contains(format)) {
    throw UserError('Unknown format "$format": use web-edition, typst, or reledmac');
  }
  final edition = CriticalEdition.fromPack(pack);
  final output = switch (format) {
    'typst' => exportTypstCritical(edition),
    'reledmac' => exportReledmacCritical(edition),
    _ => exportWebEdition(edition, translation: translation),
  };
  return {
    'format': format,
    'source': _source(pack.info),
    'streams': {
      'criticus': edition.stream(ApparatusStream.criticus).length,
      'fontium': edition.stream(ApparatusStream.fontium).length,
      'testimoniorum': edition.stream(ApparatusStream.testimoniorum).length,
      'commentary': edition.stream(ApparatusStream.commentary).length,
    },
    'bytes': utf8.encode(output).length,
    'output': output,
  };
}

String _showPublish(Json r) => r['output'] as String;

// ---------------------------------------------------------------------------
// Keyness / Specificities, Distributional Thesaurus, Word Trends & UD Edit
// (DH-21, DH-23)
// ---------------------------------------------------------------------------

const _keynessCommand = Command(
  'keyness',
  'corpus_keyness',
  'Compute AntConc / #LancsBox dispersion-aware keywords and specificities (signed Dunning G², '
      'Hardie Log Ratio, %DIFF, BIC, Range %, Gries DP, and Welch\'s t-test) across lemmas, words, '
      'POS, morph features, dependency relations, or n-grams.',
  [
    Param('text', 'Target text ID(s), all, or scope:<name>', required: true),
    Param('reference', 'Reference corpus ID(s), all, or scope:<name>', fallback: 'all'),
    Param(
      'unit',
      'Feature unit: auto, lemma, word, pos, morph, deprel, bigram, or trigram',
      fallback: 'auto',
    ),
    Param(
      'structure',
      'Optional TEI structural filter on target (e.g. quote, -quote, cit[type=biblical])',
    ),
    Param(
      'graph_node',
      'Optional CorpusGraph node/feature filter on target (e.g. clause[typ=WayX])',
    ),
    Param('sort', 'Ranking metric: ll, logratio, pctdiff, or welcht', fallback: 'll'),
    Param('exclude_terms', 'Comma-separated words or lemmas to hide from keyness candidates'),
    Param('limit', 'Maximum keyword rows to return (up to 100)', type: 'integer', fallback: 30),
  ],
  _keyness,
  _showKeyness,
);

Future<Json> _keyness(Library library, Json a) async {
  final targetSpec = (a['text'] as String).trim();
  final refSpec = (a['reference'] as String).trim();
  final structure = (a['structure'] as String?)?.trim();
  final graphNode = (a['graph_node'] as String?)?.trim();
  final unitStr = (a['unit'] as String).trim().toLowerCase();
  final unit = FeatureUnit.values.where((u) => u.name == unitStr).firstOrNull;
  if (unit == null) {
    throw UserError(
      'Unknown unit "$unitStr": use auto, lemma, word, pos, morph, deprel, bigram, or trigram',
    );
  }
  final sortStr = (a['sort'] as String).trim().toLowerCase();
  final limit = a['limit'] as int;
  if (limit < 1 || limit > 100) throw UserError('limit must be between 1 and 100');
  final sortBy = switch (sortStr) {
    'll' || 'g2' || 'loglikelihood' => KeynessSort.logLikelihood,
    'logratio' || 'lr' => KeynessSort.logRatio,
    'pctdiff' || 'percentdiff' => KeynessSort.percentDiff,
    'welcht' || 'welch' || 't' => KeynessSort.welchT,
    _ => throw UserError('Unknown sort "$sortStr": use ll, logratio, pctdiff, or welcht'),
  };

  final targetPacks = await _resolveTextPacks(library, targetSpec);
  final refPacksAll = await _resolveTextPacks(library, refSpec);
  final hasSlice =
      (structure != null && structure.isNotEmpty) || (graphNode != null && graphNode.isNotEmpty);
  final targetIds = {for (final p in targetPacks) p.info.id};
  final refPacks = (refSpec == 'all' && !hasSlice)
      ? [
          for (final p in refPacksAll)
            if (!targetIds.contains(p.info.id)) p,
        ]
      : refPacksAll;
  if (refPacks.isEmpty) {
    throw UserError('No independent reference texts remain after excluding the target corpus');
  }
  final effectiveRef = refPacks;

  final targetSc = Subcorpus.ofPacks(
    targetSpec,
    targetPacks,
    structure: structure,
    graphNode: graphNode,
  );
  final refSc = Subcorpus.ofPacks(refSpec, effectiveRef);
  final excludeTerms = _lexicalExcludeTerms(a);
  final res = corpusKeyness(
    targetSc,
    refSc,
    unit: unit,
    sortBy: sortBy,
    limit: limit,
    excludeTerms: excludeTerms,
  );
  return {
    ...res.toJson(),
    'methods_receipt': _statisticsReceipt(
      'keyness',
      a,
      {'target': targetPacks, 'reference': effectiveRef},
      normalization: 'feature-layer-values-v1',
      selection: 'candidate-only-v1',
      excludeTerms: excludeTerms,
      effectiveSelection: {
        'target_tokens': res.toJson()['target_tokens'],
        'reference_tokens': res.toJson()['reference_tokens'],
        'overlapping_pack_ids': effectiveRef
            .where((p) => targetIds.contains(p.info.id))
            .map((p) => p.info.id)
            .toList(),
      },
    ),
    if (excludeTerms.isNotEmpty) 'exclude_terms': excludeTerms,
    'structure': ?(structure != null && structure.isNotEmpty ? structure : null),
    'graph_node': ?(graphNode != null && graphNode.isNotEmpty ? graphNode : null),
    'sources': [for (final p in targetPacks) _source(p.info)],
    if (assessCorpusOcrShare([...targetPacks, ...refPacks]) case final ow when ow.hasWarning)
      'ocr_warning': ow.toJson(),
  };
}

String _showKeyness(Json r) {
  final items = _list(r, 'items');
  final lines = <String>[
    'Keyness (${r['unit']}): "${r['target']}" (${r['target_tokens']} tokens, ${r['target_segments']} segs) '
        'vs "${r['reference']}" (${r['reference_tokens']} tokens) · sorted by ${r['sort']}',
    if (r['ocr_warning'] case final Json ow) 'Warning: ${ow['message']}',
  ];
  if (items.isEmpty) {
    lines.add('  (no keywords above threshold)');
    return lines.join('\n');
  }
  for (final item in items) {
    final ll = item['log_likelihood'] as num;
    final sign = ll >= 0 ? '+' : '';
    final wt = item['welch_t'] as num?;
    final rng = item['target_range_pct'] as num?;
    final dp = item['gries_dp'] as num?;
    lines.add(
      '  ${item['term']}: target=${item['target_count']} (${item['target_per_10k']}/10k) · '
      'ref=${item['reference_count']} (${item['reference_per_10k']}/10k) · '
      'G²=$sign$ll · LogRatio=${item['log_ratio']}'
      '${rng == null ? '' : ' · Range=${rng.toStringAsFixed(0)}%'}'
      '${dp == null ? '' : ' · DP=${dp.toStringAsFixed(2)}'}'
      '${wt == null ? '' : ' · t=${wt.toStringAsFixed(2)}'}',
    );
  }
  return lines.join('\n');
}

const _matrixCommand = Command(
  'matrix',
  'corpus_dfm',
  'Build and export a Document-Feature Matrix (docs × features) with docvars metadata for R '
      '(quanteda / stylo) and Python (pandas / scikit-learn) statistical modeling. Supports '
      'lemma, word, POS, morph FEATS, deprel, n-grams, or custom CQL query columns, and outputs '
      'summary, CSV, tidy TSV, sparse Matrix Market (.mtx), docvars CSV, or starter R/Python scripts.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'unit',
      'Feature unit: auto, lemma, word, pos, morph, deprel, bigram, or trigram',
      fallback: 'auto',
    ),
    Param('weighting', 'Cell weighting: raw, per10k, or tfidf', fallback: 'raw'),
    Param(
      'by_part',
      'Split each text into structural parts as separate rows (no|yes)',
      fallback: 'no',
    ),
    Param('min_freq', 'Minimum total frequency across corpus', type: 'integer', fallback: 1),
    Param(
      'max_features',
      'Maximum number of feature columns (up to 5000)',
      type: 'integer',
      fallback: 250,
    ),
    Param('structure', 'Optional TEI structural filter (e.g. quote, -quote)'),
    Param('graph_node', 'Optional CorpusGraph node filter (e.g. clause[typ=WayX])'),
    Param('queries', 'Optional semicolon-separated CQL queries to count as matrix columns'),
    Param('exclude_terms', 'Comma-separated words or lemmas to hide from matrix columns'),
    Param(
      'min_docs',
      'Minimum number of documents containing a feature',
      type: 'integer',
      fallback: 1,
    ),
    Param('max_docs', 'Optional maximum number of documents containing a feature', type: 'integer'),
    Param(
      'format',
      'Output format: summary, csv, tsv, mtx, docvars, r, or python',
      fallback: 'summary',
    ),
  ],
  _matrix,
  _showMatrix,
);

Future<Json> _matrix(Library library, Json a) async {
  final unitStr = (a['unit'] as String).trim().toLowerCase();
  final unit = FeatureUnit.values.where((u) => u.name == unitStr).firstOrNull;
  if (unit == null) {
    throw UserError(
      'Unknown unit "$unitStr": use auto, lemma, word, pos, morph, deprel, bigram, or trigram',
    );
  }
  final weightStr = (a['weighting'] as String).trim().toLowerCase();
  final weighting = DfmWeighting.values.where((w) => w.name == weightStr).firstOrNull;
  if (weighting == null) {
    throw UserError('Unknown weighting "$weightStr": use raw, per10k, or tfidf');
  }
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'summary', 'csv', 'tsv', 'mtx', 'docvars', 'r', 'python'}.contains(format)) {
    throw UserError('Unknown format "$format": use summary, csv, tsv, mtx, docvars, r, or python');
  }
  final byPart = (a['by_part'] as String).trim().toLowerCase() == 'yes';
  final minFreq = a['min_freq'] as int;
  final maxFeatures = a['max_features'] as int;
  if (maxFeatures < 1 || maxFeatures > 5000) {
    throw UserError('max_features must be between 1 and 5000');
  }
  final rawQueries = (a['queries'] as String?)?.trim() ?? '';
  final customQueries = rawQueries.isEmpty
      ? const <String>[]
      : [
          for (final q in rawQueries.split(';'))
            if (q.trim().isNotEmpty) q.trim(),
        ];

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final excludeTerms = _lexicalExcludeTerms(a);
  final dfm = buildDocumentFeatureMatrix(
    packs,
    unit: unit,
    weighting: weighting,
    byPart: byPart,
    minFreq: minFreq < 1 ? 1 : minFreq,
    maxFeatures: maxFeatures,
    structure: (a['structure'] as String?)?.trim(),
    graphNode: (a['graph_node'] as String?)?.trim(),
    customQueries: customQueries,
    excludeTerms: excludeTerms,
    minDocs: a['min_docs'] as int,
    maxDocs: a['max_docs'] as int?,
  );

  final output = switch (format) {
    'csv' => dfm.toCsv(),
    'tsv' => dfm.toTidyTsv(),
    'mtx' => dfm.toMatrixMarket(),
    'docvars' => dfm.toDocvarsCsv(),
    'r' => dfm.toRScript(),
    'python' => dfm.toPythonScript(),
    _ => null,
  };

  final ocrWarn = assessCorpusOcrShare(packs);
  final matrixJson = dfm.toJson();
  return {
    'format': format,
    ...matrixJson,
    'methods_receipt': _statisticsReceipt(
      'matrix',
      a,
      {'text': packs},
      normalization: 'feature-layer-values-v1',
      selection: 'candidate-only-v1/document-frequency-v1',
      excludeTerms: excludeTerms,
      effectiveSelection: matrixJson['feature_selection'],
      output: output,
    ),
    if (ocrWarn.hasWarning) 'ocr_warning': ocrWarn.toJson(),
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showMatrix(Json r) {
  if (r['output'] case final String out) return out;
  final docs = _list(r, 'documents');
  final feats = (r['features'] as List).cast<String>();
  final lines = <String>[
    'Document-Feature Matrix (${r['document_count']} docs × ${r['feature_count']} features, '
        '${r['non_zero']} non-zero · unit=${r['unit']} · weighting=${r['weighting']})',
    '  Top features: ${feats.take(15).join(', ')}',
    for (final d in docs.take(12))
      '  ${d['doc_id']} (${d['language']}, ${d['tokens']} tokens, ${d['passages']} passages)',
  ];
  return lines.join('\n');
}

const _thesaurusCommand = Command(
  'thesaurus',
  'word_thesaurus',
  'Build a Sketch Engine-style distributional thesaurus for a target word or lemma by ranking '
      'vocabulary items with the highest cosine similarity over shared dependency or collocate '
      'profiles.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('word', 'Target word or lemma', required: true),
    Param(
      'window',
      'Positional fallback window when syntax is absent',
      type: 'integer',
      fallback: 3,
    ),
    Param('limit', 'Maximum similar words to return (up to 50)', type: 'integer', fallback: 20),
  ],
  _thesaurus,
  _showThesaurus,
);

Future<Json> _thesaurus(Library library, Json a) async {
  final word = (a['word'] as String).trim();
  final window = a['window'] as int;
  final limit = a['limit'] as int;
  if (word.isEmpty) throw UserError('Expected a target word or lemma');
  if (window < 1 || window > 15) throw UserError('window must be between 1 and 15');
  if (limit < 1 || limit > 50) throw UserError('limit must be between 1 and 50');

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final res = distributionalThesaurus(packs, word, window: window, limit: limit);
  return {
    ...res.toJson(),
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showThesaurus(Json r) {
  final entries = _list(r, 'entries');
  final mode = r['used_syntax'] == true ? 'dependency profiles' : 'positional collocate profiles';
  final lines = <String>[
    'Distributional Thesaurus for "${r['word']}" (${r['frequency']} occurrences · $mode)',
  ];
  if (entries.isEmpty) {
    lines.add('  (no distributionally similar words found)');
    return lines.join('\n');
  }
  for (final e in entries) {
    final shared = ((e['shared_features'] as List?) ?? const []).take(3).join(', ');
    lines.add(
      '  ${e['word']} · sim=${e['similarity']} · freq=${e['frequency']}'
      '${shared.isEmpty ? '' : ' · shared: $shared'}',
    );
  }
  return lines.join('\n');
}

const _trendsCommand = Command(
  'trends',
  'word_trends',
  'Compute Voyant-style relative-frequency trajectories across equal sequential segments or '
      'structural parts with Mann-Kendall tau and Spearman rho monotonic trend tests.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('words', 'Comma-separated target words, lemmas, or queries', required: true),
    Param('segments', 'Number of sequential bins (2..50)', type: 'integer', fallback: 10),
    Param('by_part', 'Use structural work parts instead of equal bins (no|yes)', fallback: 'no'),
  ],
  _trends,
  _showTrends,
);

Future<Json> _trends(Library library, Json a) async {
  final rawWords = (a['words'] as String)
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (rawWords.isEmpty) throw UserError('Expected at least one word or query');
  final segments = a['segments'] as int;
  if (segments < 1 || segments > 50) throw UserError('segments must be between 1 and 50');
  final byPart = (a['by_part'] as String).trim().toLowerCase() == 'yes';

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final res = wordTrends(packs, rawWords, segments: segments, byPart: byPart);
  final rawJson = res.toJson();
  final enrichedSeries = <Json>[];
  for (final s in res.series) {
    final mk = mannKendallTrend(s.relativePer10k);
    final cp = analyzeTrajectoryChangePoint(s.relativePer10k, labels: res.segmentLabels);
    enrichedSeries.add({
      ...s.toJson(),
      'mann_kendall_tau': double.parse(mk.tau.toStringAsFixed(4)),
      'spearman_rho': double.parse(mk.spearmanRho.toStringAsFixed(4)),
      'trend_p_value': double.parse(mk.pValue.toStringAsFixed(4)),
      ...cp.toJson(),
    });
  }
  return {
    ...rawJson,
    'methods_receipt': _statisticsReceipt(
      'trends',
      a,
      {'text': packs},
      normalization: 'query-layer-specific-v1',
      selection: 'unfiltered',
    ),
    'series': enrichedSeries,
    'by_part': byPart,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showTrends(Json r) {
  final segs = _list(r, 'segments');
  final series = _list(r, 'series');
  final labels = [for (final s in segs) s['label']].join(' | ');
  final lines = <String>['Word Trends (${segs.length} segments: $labels)'];
  for (final s in series) {
    final counts = (s['counts'] as List).join(', ');
    final rel = (s['relative_per_10k'] as List).join(', ');
    final tau = s['mann_kendall_tau'];
    final p = s['trend_p_value'];
    final slope = s['ols_slope'];
    final r2 = s['r_squared'];
    final cpLabel = s['change_point_label'];
    final cpP = s['pettitt_p_value'];
    lines.add(
      '  ${s['query']} (total ${s['total']}): counts=[$counts] · per10k=[$rel]'
      '${tau == null ? '' : ' · τ=$tau (p=$p)'}'
      '${slope == null ? '' : ' · OLS slope=$slope (R²=$r2) · shift@$cpLabel (p=$cpP)'}',
    );
  }
  return lines.join('\n');
}

const _correctTokenCommand = Command(
  'correct-token',
  'correct_ud_token',
  'Inspect or manually correct Universal Dependencies fields (lemma, UPOS, XPOS, morph/FEATS, '
      'head, relation/DEPREL, NER) on a single token in an installed text and persist the updated '
      'pack with manual-correction provenance.',
  [
    _text,
    Param('token', '0-based absolute token index inside the pack', type: 'integer', required: true),
    Param('lemma', 'Optional corrected lemma'),
    Param('pos', 'Optional corrected UPOS tag (e.g. NOUN, VERB, ADJ)'),
    Param('xpos', 'Optional corrected language-specific POS tag'),
    Param('morph', 'Optional corrected UD morphological features (e.g. Case=Nom|Number=Sing)'),
    Param(
      'head',
      'Optional corrected 0-based head token index (-1 for sentence root)',
      type: 'integer',
    ),
    Param('relation', 'Optional corrected UD dependency relation (e.g. nsubj, obj, root)'),
    Param('ner', 'Optional corrected named-entity label'),
  ],
  _correctToken,
  _showCorrectToken,
);

Future<Json> _correctToken(Library library, Json a) async {
  final id = (a['text'] as String).trim();
  final tokenIndex = a['token'] as int;
  final pack = await library.open(id);
  if (tokenIndex < 0 || tokenIndex >= pack.tokenCount) {
    throw UserError('token $tokenIndex out of range 0..${pack.tokenCount - 1}');
  }

  final lemma = a['lemma'] as String?;
  final pos = a['pos'] as String?;
  final xpos = a['xpos'] as String?;
  final morph = a['morph'] as String?;
  final head = a['head'] as int?;
  final relation = a['relation'] as String?;
  final ner = a['ner'] as String?;

  final hasEdit =
      lemma != null ||
      pos != null ||
      xpos != null ||
      morph != null ||
      head != null ||
      relation != null ||
      ner != null;

  var resultPack = pack;
  var persisted = false;
  if (hasEdit) {
    final builder = correctTokenAnnotation(
      pack,
      tokenIndex,
      lemma: lemma,
      pos: pos,
      xpos: xpos,
      morph: morph,
      head: head,
      relation: relation,
      ner: ner,
    );
    final bytes = builder.build();
    resultPack = Pack.open(bytes);
    if (library is WritableLibrary) {
      await library.store(bytes);
      persisted = true;
    }
  }

  final snap = udTokenAt(resultPack, tokenIndex);
  return {
    'text': id,
    'persisted': persisted,
    'token': snap.token,
    'surface': snap.text,
    'lemma': snap.lemma,
    'pos': snap.pos,
    'xpos': snap.xpos,
    'morph': snap.morph,
    'head': snap.head,
    'relation': snap.relation,
    'ner': snap.ner,
    'source': _source(resultPack.info),
  };
}

String _showCorrectToken(Json r) =>
    '${r['text']}#${r['token']} "${r['surface']}" · '
    'lemma=${r['lemma']} · pos=${r['pos']} · morph=${r['morph']} · '
    'head=${r['head'] ?? 'root'} · rel=${r['relation']}'
    '${r['persisted'] == true ? ' (saved)' : ''}';

// ---------------------------------------------------------------------------
// N-Grams/Skip-Grams, Burrows's Delta Stylometry & Citation Graph (DH-25..27)
// ---------------------------------------------------------------------------

const _ngramsCommand = Command(
  'ngrams',
  'corpus_ngrams',
  'Extract AntConc/#LancsBox-style contiguous n-grams (lexical bundles) or k-skip n-grams '
      'with corpus frequency, dispersion range, normalized rate per 10,000 tokens, and joint PMI.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('n', 'N-gram length (2..6)', type: 'integer', fallback: 3),
    Param('skip', 'Maximum skipped tokens per n-gram (0..3)', type: 'integer', fallback: 0),
    Param('contains', 'Optional word/lemma that must appear inside the n-gram'),
    Param('starts_with', 'Optional word/lemma that must start the n-gram'),
    Param('exclude_terms', 'Hide n-grams made entirely of these comma-separated terms'),
    Param('structure', 'Optional TEI structural filter (e.g. quote or -quote)'),
    Param('graph_node', 'Optional CorpusGraph node/feature filter (e.g. clause[typ=WayX])'),
    Param('min_freq', 'Minimum frequency threshold', type: 'integer', fallback: 2),
    Param('min_range', 'Minimum number of distinct texts/parts', type: 'integer', fallback: 1),
    Param('limit', 'Maximum n-grams to return (up to 100)', type: 'integer', fallback: 40),
    Param('format', 'Output format: text, json, or csv', fallback: 'text'),
  ],
  _ngrams,
  _showNgrams,
);

Future<Json> _ngrams(Library library, Json a) async {
  final n = a['n'] as int;
  final skip = a['skip'] as int;
  final minFreq = a['min_freq'] as int;
  final minRange = a['min_range'] as int;
  final limit = a['limit'] as int;
  final format = (a['format'] as String).trim().toLowerCase();
  if (n < 2 || n > 6) throw UserError('n must be between 2 and 6');
  if (skip < 0 || skip > 3) throw UserError('skip must be between 0 and 3');
  if (limit < 1 || limit > 100) throw UserError('limit must be between 1 and 100');
  if (!const {'text', 'json', 'csv'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, or csv');
  }
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final excludeTerms = _lexicalExcludeTerms(a);
  final res = corpusNgrams(
    packs,
    n: n,
    maxSkip: skip,
    contains: a['contains'] as String?,
    startsWith: a['starts_with'] as String?,
    structure: a['structure'] as String?,
    graphNode: a['graph_node'] as String?,
    minFreq: minFreq,
    minRange: minRange,
    limit: limit,
    excludeTerms: excludeTerms,
  );
  return {
    ...res.toJson(),
    'methods_receipt': _statisticsReceipt(
      'ngrams',
      a,
      {'text': packs},
      normalization: 'pack-search-fold-v1',
      selection: 'hide-all-excluded-bundles-v1',
      excludeTerms: excludeTerms,
      output: format == 'csv' ? res.toCsv() : null,
    ),
    if (excludeTerms.isNotEmpty) 'exclude_terms': excludeTerms,
    'format': format,
    'output': ?(format == 'csv' ? res.toCsv() : null),
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showNgrams(Json r) {
  if (r['output'] case final String out) return out;
  final entries = _list(r, 'entries');
  final skip = r['max_skip'] as int;
  final lines = <String>[
    '${r['n']}-grams${skip > 0 ? ' ($skip-skip)' : ''} · ${r['total_tokens']} tokens across '
        '${r['range_units']} units (${entries.length} shown)',
  ];
  for (final e in entries) {
    lines.add(
      '  "${e['ngram']}" · count=${e['count']} · range=${e['range']} · '
      '${e['per_10k']}/10k · PMI=${e['pmi']}',
    );
  }
  return lines.join('\n');
}

const _stylometryCommand = Command(
  'stylometry',
  'corpus_stylometry',
  'Compute Burrows\'s Delta stylometric attribution (Würzburg Cosine Delta, Classic Manhattan '
      'Delta, or Quadratic Delta) over z-scored top-M Most Frequent Words across installed texts, '
      'a CAT-07 scope:<name>, or parts of one work, returning distances and a Neighbor-Joining '
      'Newick dendrogram.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('target', 'Optional sample ID to rank closest stylistic neighbors for'),
    Param('mfw', 'Number of top Most Frequent Words (5..500)', type: 'integer', fallback: 100),
    Param('metric', 'Delta metric: cosine, classic, or quadratic', fallback: 'cosine'),
    Param('by_part', 'Compare structural parts internally (no|yes)', fallback: 'no'),
    Param('format', 'Output format: text, json, csv, or newick', fallback: 'text'),
  ],
  _stylometry,
  _showStylometry,
);

Future<Json> _stylometry(Library library, Json a) async {
  final mfw = a['mfw'] as int;
  final metricStr = (a['metric'] as String).trim().toLowerCase();
  final byPart = (a['by_part'] as String).trim().toLowerCase() == 'yes';
  final format = (a['format'] as String).trim().toLowerCase();
  final target = (a['target'] as String?)?.trim();
  if (mfw < 5 || mfw > 500) throw UserError('mfw must be between 5 and 500');
  final metric = switch (metricStr) {
    'cosine' => DeltaMetric.cosine,
    'classic' || 'manhattan' => DeltaMetric.classic,
    'quadratic' || 'euclidean' => DeltaMetric.quadratic,
    _ => throw UserError('Unknown metric "$metricStr": use cosine, classic, or quadratic'),
  };
  if (!const {'text', 'json', 'csv', 'newick'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, csv, or newick');
  }

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final res = burrowsDeltaPacks(packs, mfw: mfw, metric: metric, byPart: byPart);
  final focus = (target != null && target.isNotEmpty)
      ? target
      : (res.samples.isNotEmpty ? res.samples.first : null);
  final nearest = focus == null ? const <StylometryNeighbor>[] : res.nearestFor(focus);
  final output = switch (format) {
    'csv' => res.toCsv(),
    'newick' => res.newick,
    _ => null,
  };
  return {
    ...res.toJson(),
    'methods_receipt': _statisticsReceipt(
      'stylometry',
      a,
      {'text': packs},
      normalization: 'burrows-delta-feature-layers-v1',
      selection: 'unfiltered',
      output: output,
    ),
    'format': format,
    'target': ?focus,
    'nearest': [
      for (final n in nearest)
        {'sample': n.sample, 'distance': double.parse(n.distance.toStringAsFixed(4))},
    ],
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showStylometry(Json r) {
  if (r['output'] case final String out) return out;
  final nearest = _list(r, 'nearest');
  final lines = <String>[
    'Stylometry (${r['metric']} Delta · ${r['feature_count']} MFW · '
        '${(r['samples'] as List).length} samples)',
  ];
  if (r['target'] != null && nearest.isNotEmpty) {
    lines.add('Closest stylistic neighbors to "${r['target']}":');
    for (final n in nearest) {
      lines.add('  ${n['sample']} · delta=${n['distance']}');
    }
  }
  if ((r['newick'] as String).isNotEmpty) {
    lines.add('Newick: ${r['newick']}');
  }
  return lines.join('\n');
}

const _citationGraphCommand = Command(
  'citation-graph',
  'corpus_citation_graph',
  'Build a directed intertextual citation network across installed texts or scope:<name> from '
      'explicit TEI <cit>/<bibl>/<ref> tags, persisted fontes/testimonium annotations, and '
      'optional text-reuse detection. Exports summary, JSON, Gephi GraphML, Graphviz DOT, or CSV.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'include_reuse',
      'Also scan verbatim text reuse and merge edges into the graph (no|yes)',
      fallback: 'no',
    ),
    Param('format', 'Output format: text, json, graphml, dot, or csv', fallback: 'text'),
  ],
  _citationGraph,
  _showCitationGraph,
);

Future<Json> _citationGraph(Library library, Json a) async {
  final includeReuse = (a['include_reuse'] as String).trim().toLowerCase() == 'yes';
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'graphml', 'dot', 'csv'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, graphml, dot, or csv');
  }
  final packs = await _resolveTextPacks(library, a['text'] as String);
  var reuseMatches = const <ReuseMatch>[];
  if (includeReuse && packs.length >= 2) {
    final idx = ReuseIndex.build(packs, recipe: const ReuseRecipe(mode: ReuseMode.verbatim));
    reuseMatches = idx.scanAll();
  }
  final graph = buildCitationGraph(packs, reuseMatches: reuseMatches);
  final output = switch (format) {
    'graphml' => graph.toGraphMl(),
    'dot' => graph.toDot(),
    'csv' => graph.toCsv(),
    _ => null,
  };
  return {
    ...graph.toJson(),
    'format': format,
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showCitationGraph(Json r) {
  if (r['output'] case final String out) return out;
  final topCited = _list(r, 'top_cited');
  final edges = _list(r, 'edges');
  final lines = <String>[
    'Intertextual Citation Graph: ${r['node_count']} nodes · ${r['edge_count']} directed edges',
  ];
  if (topCited.isNotEmpty) {
    lines.add('Most-cited authorities:');
    for (final n in topCited.take(10)) {
      lines.add('  ${n['label']} (${n['id']}) · ${n['citations']} citations');
    }
  }
  for (final e in edges.take(15)) {
    lines.add('  ${e['source']} -> ${e['target']} [${e['kind']}] ×${e['weight']}');
  }
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Sortable KWIC Concordance, Vocabulary Growth & Apparatus Editing (DH-29..32)
// ---------------------------------------------------------------------------

const _concordanceCommand = Command(
  'concordance',
  'corpus_kwic_concordance',
  'Sortable Key-Word-in-Context (KWIC) concordance and AntConc-style dispersion barcode plot '
      'supporting full CrispFolio CQP queries (regex, alternation, :: agreement, dep(), within s), '
      'CAT-07 scope:<name>, CorpusGraph graph_node filters, L1-L3/R1-R3/node/gdex sorting, '
      'deterministic random thinning (sample/seed), contextual L3..R3 breakdown, and CSV/TSV export.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'query',
      'Search query (supports CQL/CQP, in:<tag>, lemma:, morph:, phrases)',
      required: true,
    ),
    Param(
      'sort',
      'Sort axis: document, node, left1..left3, right1..right3, or gdex',
      fallback: 'right1',
    ),
    Param('window', 'Context tokens on each side (1..20)', type: 'integer', fallback: 5),
    Param('structure', 'Optional TEI structural filter (e.g. quote or -quote)'),
    Param('graph_node', 'Optional CorpusGraph node/feature filter (e.g. clause[typ=WayX])'),
    Param(
      'sample',
      'Deterministic random thinning size (0 = keep all hits)',
      type: 'integer',
      fallback: 0,
    ),
    Param('seed', 'Deterministic PRNG seed for random thinning', type: 'integer', fallback: 42),
    Param(
      'breakdown',
      'Optional contextual breakdown spec: <L3|L2|L1|node|R1|R2|R3>.<word|lemma|pos|morph|relation> (e.g. R1.pos)',
      fallback: '',
    ),
    Param('limit', 'Maximum KWIC lines to return (up to 500)', type: 'integer', fallback: 50),
    Param('format', 'Output format: text, json, csv, or tsv', fallback: 'text'),
  ],
  _concordance,
  _showConcordance,
);

Future<Json> _concordance(Library library, Json a) async {
  final rawQuery = (a['query'] as String).trim();
  if (rawQuery.isEmpty) throw UserError('Expected a query');
  final sortStr = (a['sort'] as String).trim().toLowerCase();
  final sortKey = switch (sortStr) {
    'document' || 'doc' || 'ref' => KwicSortKey.document,
    'node' => KwicSortKey.node,
    'left1' || 'l1' => KwicSortKey.left1,
    'left2' || 'l2' => KwicSortKey.left2,
    'left3' || 'l3' => KwicSortKey.left3,
    'right1' || 'r1' => KwicSortKey.right1,
    'right2' || 'r2' => KwicSortKey.right2,
    'right3' || 'r3' => KwicSortKey.right3,
    'gdex' => KwicSortKey.gdex,
    _ => throw UserError(
      'Unknown sort "$sortStr": use document, node, left1..left3, right1..right3, or gdex',
    ),
  };
  final window = a['window'] as int;
  final sample = a['sample'] as int;
  final seed = a['seed'] as int;
  final breakdownSpec = (a['breakdown'] as String).trim();
  final limit = a['limit'] as int;
  final format = (a['format'] as String).trim().toLowerCase();
  if (window < 1 || window > 20) throw UserError('window must be between 1 and 20');
  if (sample < 0 || sample > 5000) throw UserError('sample must be between 0 and 5000');
  if (limit < 1 || limit > 500) throw UserError('limit must be between 1 and 500');
  if (!const {'text', 'json', 'csv', 'tsv'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, csv, or tsv');
  }
  final Query q;
  try {
    q = Query.parse(rawQuery);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final res = kwicConcordance(
    packs,
    q,
    window: window,
    sortBy: sortKey,
    limit: limit,
    structure: a['structure'] as String?,
    graphNode: a['graph_node'] as String?,
    sampleSize: sample > 0 ? sample : null,
    seed: seed,
  );
  KwicBreakdownResult? breakdown;
  if (breakdownSpec.isNotEmpty) {
    final dot = breakdownSpec.indexOf('.');
    final pos = dot < 0 ? breakdownSpec : breakdownSpec.substring(0, dot);
    final attr = dot < 0 ? 'pos' : breakdownSpec.substring(dot + 1);
    try {
      breakdown = kwicBreakdown(packs, res, position: pos, attribute: attr);
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
  }
  final output = switch (format) {
    'csv' => res.toCsv(),
    'tsv' => res.toTsv(),
    _ => null,
  };
  return {
    ...res.toJson(),
    'methods_receipt': _statisticsReceipt(
      'concordance',
      a,
      {'text': packs},
      normalization: 'query-layer-specific-v1',
      selection:
          ((a['structure'] as String?)?.trim().isNotEmpty ?? false) ||
              ((a['graph_node'] as String?)?.trim().isNotEmpty ?? false)
          ? 'whole-node-and-dispersion-scoped; original-document-context-and-offsets-v1'
          : 'unfiltered',
      output: output,
    ),
    if (breakdown != null) 'breakdown': breakdown.toJson(),
    'query': rawQuery,
    'format': format,
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showConcordance(Json r) {
  if (r['output'] case final String out) return out;
  final linesList = _list(r, 'lines');
  final disp = _list(r, 'dispersion');
  final sampleNote = r['sampled_from'] != null
      ? ' · thinned ${linesList.length}/${r['sampled_from']} (seed ${r['sample_seed']})'
      : '';
  final out = <String>[
    'KWIC Concordance for "${r['query']}" (${r['total_hits']} hits · sorted by ${r['sort']}$sampleNote)',
  ];
  if (disp.isNotEmpty) {
    out.add('Dispersion plot:');
    for (final d in disp) {
      out.add(
        '  ${d['pack_id']} (${d['hits']} hits · D=${d['juilland_d']} · DP=${d['gries_dp']}) '
        '${d['barcode']}',
      );
    }
  }
  if (r['breakdown'] case final Json bd) {
    final rows = (bd['rows'] as List).cast<Json>();
    out.add(
      'Contextual breakdown ${bd['position']}.${bd['attribute']} '
      '(${bd['matched_lines']}/${bd['total_lines']} lines):',
    );
    for (final row in rows.take(15)) {
      out.add('  ${'${row['count']}'.padLeft(5)}  ${row['value']}  (${row['percent']}%)');
    }
  }
  for (final l in linesList) {
    final left = (l['left'] as String).padLeft(26);
    out.add('  ${l['pack_id']} ${l['ref']}  $left  [${l['node']}]  ${l['right']}');
  }
  return out.join('\n');
}

const _vocabGrowthCommand = Command(
  'vocab-growth',
  'corpus_vocab_growth',
  'Compute cumulative Vocabulary Growth Curve V(N) and hapax V1(N) with fitted Heaps\'s Law '
      '(K, β) and Zipf rank-frequency slope (α) across installed texts, scope:<name>, TEI '
      'structures, or CorpusGraph node slices.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('structure', 'Optional TEI structural filter (e.g. quote or -quote)'),
    Param('graph_node', 'Optional CorpusGraph node/feature filter (e.g. clause[typ=WayX])'),
    Param('steps', 'Number of cumulative milestones (2..100)', type: 'integer', fallback: 20),
    Param('format', 'Output format: text, json, or csv', fallback: 'text'),
  ],
  _vocabGrowth,
  _showVocabGrowth,
);

Future<Json> _vocabGrowth(Library library, Json a) async {
  final steps = a['steps'] as int;
  final format = (a['format'] as String).trim().toLowerCase();
  if (steps < 2 || steps > 100) throw UserError('steps must be between 2 and 100');
  if (!const {'text', 'json', 'csv'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, or csv');
  }
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final structure = a['structure'] as String?;
  final graphNode = a['graph_node'] as String?;
  final sub = Subcorpus.ofPacks(
    a['text'] as String,
    packs,
    structure: structure,
    graphNode: graphNode,
  );
  final res = vocabularyGrowth(sub, steps: steps);
  return {
    ...res.toJson(),
    'methods_receipt': _statisticsReceipt(
      'vocab-growth',
      a,
      {'text': packs},
      normalization: 'pack-search-fold-v1',
      selection: 'unfiltered',
      output: format == 'csv' ? res.toCsv() : null,
    ),
    'format': format,
    'output': ?(format == 'csv' ? res.toCsv() : null),
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showVocabGrowth(Json r) {
  if (r['output'] case final String out) return out;
  final pts = _list(r, 'points');
  final lines = <String>[
    'Vocabulary Growth: ${r['total_tokens']} tokens · ${r['total_types']} types · '
        '${r['total_hapax']} hapax · Heaps K=${r['heaps_k']}, β=${r['heaps_beta']} · '
        'Zipf α=${r['zipf_alpha']}',
  ];
  for (final p in pts) {
    lines.add('  N=${p['tokens']}  V=${p['types']}  V1=${p['hapax']}');
  }
  return lines.join('\n');
}

const _annotateApparatusCommand = Command(
  'annotate-apparatus',
  'edit_critical_apparatus',
  'Add a persistent multi-layer critical-edition apparatus entry (criticus, fontium, '
      'testimoniorum, or commentary) to an installed pack and save back to the library.',
  [
    Param('text', 'Installed text ID', required: true),
    Param(
      'stream',
      'Apparatus stream: criticus, fontium, testimoniorum, or commentary',
      required: true,
    ),
    Param(
      'body',
      'Variant reading, source citation, testimonium, or commentary note',
      required: true,
    ),
    Param('passage', 'Optional passage reference (defaults to token offset or first passage)'),
    Param(
      'token',
      'Start token index (0-based, or relative within passage if passage is set)',
      type: 'integer',
    ),
    Param('end_token', 'Optional exclusive end token index', type: 'integer'),
    Param('witnesses', 'Optional witness sigla (e.g. "B C") or source authority'),
    Param('source_ref', 'Optional canonical source reference (e.g. GEN.1.1)'),
    Param('category', 'Optional variant category (e.g. lexical, orthographic, omission)'),
    Param('note', 'Optional editorial note attached to a criticus reading'),
  ],
  _annotateApparatus,
  _showAnnotateApparatus,
);

Future<Json> _annotateApparatus(Library library, Json a) async {
  final id = (a['text'] as String).trim();
  final streamStr = (a['stream'] as String).trim().toLowerCase();
  final body = (a['body'] as String).trim();
  final stream = switch (streamStr) {
    'criticus' || 'crit' || 'reading' => ApparatusStream.criticus,
    'fontium' || 'fontes' => ApparatusStream.fontium,
    'testimoniorum' || 'testimonium' => ApparatusStream.testimoniorum,
    'commentary' || 'note' => ApparatusStream.commentary,
    _ => throw UserError(
      'Unknown stream "$streamStr": use criticus, fontium, testimoniorum, or commentary',
    ),
  };
  if (stream != ApparatusStream.criticus && body.isEmpty) {
    throw UserError('Expected non-empty body for $streamStr apparatus entry');
  }
  final pack = await openOnce(library, id);
  if (pack.tokenCount == 0) throw UserError('Pack "$id" has no tokens');

  var start = 0;
  var end = 1;
  final passageRef = (a['passage'] as String?)?.trim();
  final rawTok = a['token'] as int?;
  final rawEnd = a['end_token'] as int?;
  if (passageRef != null && passageRef.isNotEmpty) {
    final pIdx = pack.findExact(passageRef);
    if (pIdx == null) throw UserError('Passage "$passageRef" not found in "$id"');
    final pStart = pack.start(pIdx);
    final pEnd = pack.end(pIdx);
    start = rawTok == null ? pStart : (pStart + rawTok).clamp(pStart, pEnd - 1);
    end = rawEnd == null
        ? (rawTok == null ? pEnd : start + 1)
        : (pStart + rawEnd).clamp(start + 1, pEnd);
  } else {
    start = (rawTok ?? 0).clamp(0, pack.tokenCount - 1);
    end = rawEnd == null ? start + 1 : rawEnd.clamp(start + 1, pack.tokenCount);
  }

  final builder = updatePackWithApparatus(
    pack,
    stream: stream,
    start: start,
    end: end,
    text: body,
    witnesses: (a['witnesses'] as String?) ?? '',
    sourceRef: (a['source_ref'] as String?) ?? '',
    category: (a['category'] as String?) ?? '',
    note: (a['note'] as String?) ?? '',
  );
  final bytes = builder.build();
  final updated = Pack.open(bytes);
  var persisted = false;
  if (library is WritableLibrary) {
    await library.store(bytes);
    persisted = true;
  }
  final passageIdx = updated.passageOf(start);
  final ed = CriticalEdition.fromPack(updated);
  return {
    'text': id,
    'stream': stream.name,
    'ref': updated.refs[passageIdx],
    'start': start,
    'end': end,
    'lemma': updated.text(start, end).trim(),
    'body': body,
    'persisted': persisted,
    'stream_entries': ed.stream(stream).length,
    'source': _source(updated.info),
  };
}

String _showAnnotateApparatus(Json r) =>
    '${r['text']} ${r['ref']} [${r['stream']}] "${r['lemma']}" -> ${r['body']} '
    '(${r['stream_entries']} entries in stream${r['persisted'] == true ? ', saved' : ''})';

// ---------------------------------------------------------------------------
// Universal Dependencies Treebank Evaluation Command (DH-33 / DH-07 harness)
// ---------------------------------------------------------------------------

const _evalUdCommand = Command(
  'eval-ud',
  'evaluate_ud_annotations',
  'Evaluate Universal Dependencies predictions (UPOS, XPOS, UFeats, Lemma, AllTags, UAS, LAS, '
      'per-deprel F1, and UPOS confusion pairs) against a held-out gold treebank pack, raw '
      'CoNLL-U text, or a versioned benchmark manifest (@file) with ud_checks across treebanks.',
  [
    Param(
      'predicted',
      'Predicted installed text ID (or omit when passing predicted_conllu/manifest)',
    ),
    Param('gold', 'Gold held-out treebank text ID (or omit when passing gold_conllu/manifest)'),
    Param('predicted_conllu', 'Optional raw predicted CoNLL-U text', table: true),
    Param('gold_conllu', 'Optional raw gold CoNLL-U text', table: true),
    Param(
      'manifest',
      'Optional JSON benchmark manifest (inline JSON or @path/to/manifest.json) with ud_checks',
      table: true,
    ),
    Param(
      'alignment',
      'pretokenized (strict) or raw_text (character-range coverage)',
      fallback: 'pretokenized',
    ),
    Param(
      'max_mismatches',
      'Maximum token mismatches to include (0..200)',
      type: 'integer',
      fallback: 30,
    ),
    Param(
      'format',
      'Output format: text, json, markdown, or verify (manifest JSON with nonzero CLI exit on failure)',
      fallback: 'text',
    ),
  ],
  _evalUd,
  _showEvalUd,
);

Future<Json> _evalUd(Library library, Json a) async {
  final predId = (a['predicted'] as String?)?.trim() ?? '';
  final goldId = (a['gold'] as String?)?.trim() ?? '';
  final predRaw = (a['predicted_conllu'] as String?)?.trim() ?? '';
  final goldRaw = (a['gold_conllu'] as String?)?.trim() ?? '';
  final rawManifest = (a['manifest'] as String?)?.trim() ?? '';
  final maxMis = a['max_mismatches'] as int;
  final alignment = a['alignment'] as String;
  if (!const {'pretokenized', 'raw_text'}.contains(alignment)) {
    throw UserError('Unknown alignment mode "$alignment"');
  }
  final format = (a['format'] as String).trim().toLowerCase();
  if (maxMis < 0 || maxMis > 200) throw UserError('max_mismatches must be between 0 and 200');
  if (!const {'text', 'json', 'markdown', 'verify'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, markdown, or verify');
  }

  if (a.containsKey('manifest')) {
    if (rawManifest.isEmpty) {
      throw UserError('Benchmark manifest JSON cannot be empty');
    }
    final StudyBenchmarkManifest manifest;
    try {
      manifest = parseStudyBenchmarkManifest(rawManifest);
    } on FormatException catch (e) {
      throw UserError('Invalid benchmark manifest: ${e.message}');
    }
    if (manifest.udChecks.isEmpty) {
      throw UserError('Benchmark manifest contains no ud_checks');
    }
    final installed = {for (final info in library.packs) info.id};
    final packsById = <String, Pack>{};
    final sources = <Json>[];
    for (final id in manifest.requiredPackIds) {
      if (installed.contains(id)) {
        final pack = await openOnce(library, id);
        packsById[id] = pack;
        sources.add(_source(pack.info));
      }
    }
    final ({List<UdTreebankSummary> treebanks, List<BenchmarkAssertion> assertions}) res;
    try {
      res = evaluateUdManifest(
        manifest,
        packsById,
        maxMismatches: maxMis,
        validateV2: manifest.schemaVersion == 2,
      );
    } on FormatException catch (e) {
      throw UserError('Invalid benchmark manifest: ${e.message}');
    }
    final passed = res.assertions.where((x) => x.passed).length;
    final failed = res.assertions.length - passed;
    final payload = <String, Object?>{
      'suite_id': manifest.suiteId,
      'version': manifest.version,
      'evidence_kind': manifest.evidenceKind.name,
      'manifest_schema_version': manifest.schemaVersion,
      'summary': {
        'all_passed': failed == 0,
        'passed': passed,
        'failed': failed,
        'total': res.assertions.length,
        'treebanks': res.treebanks.length,
      },
      'treebanks': [for (final t in res.treebanks) t.toJson()],
      'assertions': [for (final x in res.assertions) x.toJson()],
      'failures': [
        for (final x in res.assertions)
          if (!x.passed) x.toJson(),
      ],
      if (sources.isNotEmpty) 'sources': sources,
      'format': format,
    };
    String? rendered;
    if (format == 'markdown') {
      String pctOrNa(double v, int scored) =>
          scored == 0 ? 'unavailable' : '${(v * 100.0).toStringAsFixed(2)}%';
      String optPct(double? v) => v == null ? 'unavailable' : '${(v * 100.0).toStringAsFixed(2)}%';
      final md = StringBuffer()
        ..writeln('# UD Grammar Evaluation — ${manifest.suiteId} (${manifest.version})')
        ..writeln()
        ..writeln(
          '- **Evidence class:** `${manifest.evidenceKind.name}` · '
          '**Checks:** $passed/${res.assertions.length} passed ($failed failed)',
        )
        ..writeln()
        ..writeln(
          '| Treebank | Lang | Alignment | Aligned / Gold Tok | Sent F1 | UPOS | Lemma | Morph F1 | UAS | LAS |',
        )
        ..writeln('|---|---|---|---:|---:|---:|---:|---:|---:|---:|');
      for (final u in res.treebanks) {
        final r = u.report;
        final sentDen = r.goldSentences + r.predictedSentences;
        final sentF1 = sentDen == 0 ? null : (2.0 * r.alignedSentences / sentDen);
        md.writeln(
          '| `${u.treebank}` | `${u.language}` | `${u.alignment}` | '
          '${r.evaluatedTokens}/${r.goldTokens} | ${optPct(sentF1)} | '
          '${pctOrNa(r.uposAccuracy, r.uposScored)} | '
          '${pctOrNa(r.lemmaAccuracy, r.lemmaScored)} | '
          '${optPct(r.morphF1)} | '
          '${pctOrNa(r.uas, r.syntaxScored)} | '
          '${pctOrNa(r.las, r.lasScored)} |',
        );
      }
      rendered = md.toString();
    } else if (format == 'verify' || format == 'json') {
      rendered = const JsonEncoder.withIndent('  ').convert(payload);
    }
    return {...payload, 'output': ?rendered};
  }

  final Pack predPack;
  final Pack goldPack;
  final sources = <Json>[];
  final tmpInfo = PackInfo(
    id: 'eval.conllu',
    title: 'CoNLL-U Eval',
    language: 'und',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Evaluation',
    source: 'memory',
  );

  if (predRaw.isNotEmpty) {
    predPack = Pack.open(parseConllu(predRaw, tmpInfo).build());
  } else if (predId.isNotEmpty) {
    predPack = await openOnce(library, predId);
    sources.add(_source(predPack.info));
  } else {
    throw UserError('Provide either predicted text ID, predicted_conllu, or manifest');
  }

  if (goldRaw.isNotEmpty) {
    goldPack = Pack.open(parseConllu(goldRaw, tmpInfo).build());
  } else if (goldId.isNotEmpty) {
    goldPack = await openOnce(library, goldId);
    sources.add(_source(goldPack.info));
  } else {
    throw UserError('Provide either gold text ID, gold_conllu, or manifest');
  }

  final report = evaluateUdPacks(
    predPack,
    goldPack,
    maxMismatches: maxMis,
    rawText: alignment == 'raw_text',
  );
  return {
    ...report.toJson(),
    'format': format,
    'output': ?(format == 'markdown' ? report.toMarkdown() : null),
    if (sources.isNotEmpty) 'sources': sources,
  };
}

String _showEvalUd(Json r) {
  if (r['output'] case final String out) return out;
  if (r['treebanks'] case final List<Object?> rawTreebanks) {
    final sum = (r['summary'] as Map).cast<String, Object?>();
    final lines = <String>[
      'UD Manifest Evaluation: ${r['suite_id']} (${r['version']}) [${r['evidence_kind']}] — '
          '${sum['passed']}/${sum['total']} passed (${sum['failed']} failed)',
    ];
    for (final raw in rawTreebanks) {
      final tb = (raw as Map).cast<String, Object?>();
      final m = (tb['metrics_pct'] as Map).cast<String, Object?>();
      final align = (tb['alignment'] as Map).cast<String, Object?>();
      String metric(String key) => m[key] == null ? 'unavailable' : '${m[key]}%';
      lines.add(
        '  ${tb['treebank']} (${tb['language']}, ${align['mode']}): '
        '${tb['evaluated_tokens']}/${tb['gold_tokens']} tok · '
        'UPOS ${metric('upos')} · Lemma ${metric('lemma')} · '
        'Morph F1 ${metric('morph_f1')} · UAS ${metric('uas')} · LAS ${metric('las')}',
      );
    }
    for (final a in _list(r, 'assertions')) {
      final tag = a['status'] == 'passed' ? 'PASS' : (a['status'] ?? 'FAIL');
      lines.add(
        '    [$tag] ${a['case_id']}: ${a['metric']} '
        'expected=${a['expected']} observed=${a['observed']}',
      );
    }
    return lines.join('\n');
  }
  final m = (r['metrics_pct'] as Map).cast<String, Object?>();
  String metric(String key) => m[key] == null ? 'unavailable' : '${m[key]}%';
  final lines = <String>[
    'UD Evaluation (${r['evaluated_tokens']} tokens): '
        'UPOS ${metric('upos')} · UFeats ${metric('feats')} · Lemma ${metric('lemma')} · '
        'UAS ${metric('uas')} · LAS ${metric('las')} · Morph F1 ${metric('morph_f1')}',
    '  Alignment: ${r['alignment']}',
  ];
  final confs = _list(r, 'upos_confusions');
  if (confs.isNotEmpty) {
    lines.add('Top UPOS confusions:');
    for (final c in confs.take(5)) {
      lines.add('  ${c['gold']} -> ${c['predicted']} (×${c['count']})');
    }
  }
  return lines.join('\n');
}

const _appendixCommand = Command(
  'appendix',
  'methods_appendix',
  'Builds a Zenodo-ready reproducible Methods Appendix bundling SHA-256 pack receipts, '
      'licences/tiers, attributions, .folio pipeline scripts, and optional R/Python local '
      'data-bridge client helpers (DH-43).',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'title',
      'Optional title for the Methods Appendix',
      fallback: 'CrispFolio Reproducible Methods Appendix',
    ),
    Param('script', 'Optional .folio pipeline script to embed verbatim'),
    Param(
      'format',
      'Output format: markdown, zenodo, json, r-client, or python-client',
      fallback: 'markdown',
    ),
    Param(
      'base_url',
      'Base loopback URL for r-client / python-client generation (default http://127.0.0.1:7420)',
      fallback: 'http://127.0.0.1:7420',
    ),
  ],
  _appendix,
  _showAppendix,
);

Future<Json> _appendix(Library library, Json a) async {
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'markdown', 'zenodo', 'json', 'r-client', 'python-client'}.contains(format)) {
    throw UserError(
      'Unknown format "$format": use markdown, zenodo, json, r-client, or python-client',
    );
  }
  final baseUrl = (a['base_url'] as String).trim();
  if (format == 'r-client') {
    return {'format': format, 'output': generateRBridgeClient(baseUrl: baseUrl)};
  }
  if (format == 'python-client') {
    return {'format': format, 'output': generatePythonBridgeClient(baseUrl: baseUrl)};
  }

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final title = (a['title'] as String).trim();
  final script = (a['script'] as String?)?.trim();
  final appendix = buildMethodsAppendix(
    packs,
    title: title.isEmpty ? 'CrispFolio Reproducible Methods Appendix' : title,
    script: script != null && script.isNotEmpty ? script : null,
    toolVersion: 'CrispFolio $folioVersionLabel',
  );
  final output = switch (format) {
    'markdown' => appendix.toMarkdown(),
    'zenodo' => const JsonEncoder.withIndent('  ').convert(appendix.toZenodoJson()),
    _ => null,
  };
  return {
    'format': format,
    'appendix': appendix.toJson(),
    if (format == 'zenodo') 'zenodo': appendix.toZenodoJson(),
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showAppendix(Json r) {
  if (r['output'] case final String out) return out;
  return const JsonEncoder.withIndent('  ').convert(r['appendix'] ?? r);
}

const _prosodyOverlayCommand = Command(
  'prosody-overlay',
  'prosody_overlay',
  'Compiles Greek/Latin hexameter scansion or Arabic arud metre reports into a non-destructive '
      'stand-off .folio-layer CorpusGraph overlay (verse_line nodes + per-token metre_foot, '
      'metre_kind, metre_caesura, arud_meter, arud_hemistich features) and optionally '
      'materializes queryable CQP prosody token layers on the pack (DH-44).',
  [
    Param('text', 'Installed text ID to scan for prosody', required: true),
    Param('overlay_id', 'Optional custom overlay ID (default <text>.prosody or <text>.arud)'),
    Param('mixed', 'yes: use stricter prose filter for hexameter scanning', fallback: 'no'),
    Param(
      'arud_json',
      'Optional JSON array (or JSONL lines) of crisp-arud verse reports for Arabic texts',
    ),
    Param(
      'attach',
      'yes: attach the built .folio-layer overlay to the library without altering base pack bytes',
      fallback: 'yes',
    ),
    Param(
      'materialize',
      'yes: also write queryable CQP token layers (metre_foot/metre_kind/arud_meter) onto the pack',
      fallback: 'no',
    ),
  ],
  _prosodyOverlay,
  _showProsodyOverlay,
  stores: true,
);

Future<Json> _prosodyOverlay(Library library, Json a) async {
  final pack = await openOnce(library, (a['text'] as String).trim());
  final overlayId = (a['overlay_id'] as String?)?.trim();
  final mixed = (a['mixed'] as String).trim().toLowerCase() == 'yes';
  final doAttach = (a['attach'] as String).trim().toLowerCase() != 'no';
  final doMaterialize = (a['materialize'] as String).trim().toLowerCase() == 'yes';
  final rawArud = (a['arud_json'] as String?)?.trim() ?? '';

  List<Map<String, Object?>>? arudReports;
  if (rawArud.isNotEmpty) {
    try {
      if (rawArud.startsWith('[')) {
        final decoded = jsonDecode(rawArud);
        if (decoded is! List) throw const FormatException('Expected JSON array');
        arudReports = [
          for (final item in decoded)
            if (item is Map) item.cast<String, Object?>(),
        ];
      } else {
        arudReports = [
          for (final line in const LineSplitter().convert(rawArud))
            if (line.trim().isNotEmpty) (jsonDecode(line) as Map).cast<String, Object?>(),
        ];
      }
    } on FormatException catch (e) {
      throw UserError('Invalid arud_json: ${e.message}');
    }
  } else {
    final lang = pack.info.language.toLowerCase().split('-').first;
    if (lang != 'grc' && lang != 'la' && lang != 'lat') {
      throw UserError(
        'Hexameter overlay requires an Ancient Greek (grc) or Latin (la) text, '
        'or supply arud_json reports for Arabic texts.',
      );
    }
  }

  final baseSha = sha256Hex(pack.bytes);
  final summary = arudReports != null
      ? buildArudProsodyOverlay(pack, arudReports, overlayId: overlayId, baseSha256: baseSha)
      : buildHexameterProsodyOverlay(
          pack,
          overlayId: overlayId,
          mixedText: mixed,
          baseSha256: baseSha,
        );

  var attached = false;
  if (doAttach && library is GraphOverlayLibrary) {
    await attachGraphOverlay(library, summary.overlayBytes, replace: true);
    attached = true;
  }

  var materialized = false;
  if (doMaterialize && library is WritableLibrary) {
    final enriched = addProsodyLayersToPack(pack, mixedText: mixed, arudReports: arudReports);
    await library.store(enriched.build());
    materialized = true;
  }

  final overlay = GraphOverlay.open(summary.overlayBytes);
  return {
    'text': pack.info.id,
    'overlay_id': overlay.info.id,
    'attached': attached,
    'materialized_cqp_layers': materialized,
    ...summary.toJson(),
    'example_graph_queries': summary.metreSystem == 'arud'
        ? ['verse_line metre=arud', 'word arud_hemistich=first']
        : ['verse_line metre=hexameter', 'word metre_kind=dactyl', 'word metre_caesura=yes'],
    'example_cqp_queries': summary.metreSystem == 'arud'
        ? ['[arud_hemistich="first"]', '[arud_meter!=""]']
        : [
            '[metre_kind="dactyl"]',
            '[metre_foot="5" & metre_kind="dactyl"]',
            '[metre_caesura="yes"]',
          ],
    'sources': [_source(pack.info)],
  };
}

String _showProsodyOverlay(Json r) {
  final lines = <String>[
    'Prosody overlay "${r['overlay_id']}" (${r['metre_system']}) on ${r['text']}: '
        '${r['passages_resolved']}/${r['passages_scanned']} lines resolved · '
        '${r['annotated_tokens']} annotated tokens · ${r['overlay_bytes']} bytes'
        '${r['attached'] == true ? ' · attached' : ''}'
        '${r['materialized_cqp_layers'] == true ? ' · CQP layers materialized' : ''}',
  ];
  if (r['foot_kinds'] case final Map<Object?, Object?> fk when fk.isNotEmpty) {
    lines.add('  Foot kinds: ${fk.entries.map((e) => '${e.key}=${e.value}').join(', ')}');
  }
  if (r['meters'] case final Map<Object?, Object?> m when m.isNotEmpty) {
    lines.add('  Meters: ${m.entries.map((e) => '${e.key}=${e.value}').join(', ')}');
  }
  final gq = (r['example_graph_queries'] as List?)?.cast<String>() ?? const [];
  if (gq.isNotEmpty) lines.add('  Graph queries: ${gq.join(' · ')}');
  return lines.join('\n');
}

const _indexCommand = Command(
  'index',
  'manage_corpus_indexes',
  'Builds, inspects, queries, or clears persistent multi-pack sidecar indexes (.folio-cidx '
      'inverted postings with decomposed UD feat.* columns, .folio-ridx winnowing shingles, '
      'and .folio-ann HNSW semantic vectors) with SHA-256 incremental updates.',
  [
    Param('action', 'Operation: status, build, rebuild, query, or clear', fallback: 'status'),
    Param('kind', 'Sidecar kind: all, cidx, ridx, or ann', fallback: 'all'),
    Param(
      'text',
      'Comma-separated installed text IDs, all, or scope:<name> (for build/rebuild/query)',
      fallback: 'all',
    ),
    Param(
      'query',
      'Conjunction query against .folio-cidx (e.g. "pos=VERB & feat.Voice=Pass" or "lemma=creo")',
    ),
    Param(
      'feature',
      'Shingle feature for .folio-ridx: auto, char, spelling, lemma, or surface',
      fallback: 'auto',
    ),
    Param(
      'limit',
      'Maximum hits to return for action=query (1..500)',
      type: 'integer',
      fallback: 50,
    ),
  ],
  _indexManage,
  _showIndexManage,
  stores: true,
);

Future<Json> _indexManage(Library library, Json a) async {
  final action = (a['action'] as String).trim().toLowerCase();
  if (!const {'status', 'build', 'rebuild', 'query', 'clear'}.contains(action)) {
    throw UserError('Unknown action "$action": use status, build, rebuild, query, or clear');
  }
  final kind = (a['kind'] as String).trim().toLowerCase();
  if (!const {'all', 'cidx', 'ridx', 'ann'}.contains(kind)) {
    throw UserError('Unknown kind "$kind": use all, cidx, ridx, or ann');
  }
  final featName = (a['feature'] as String).trim().toLowerCase();
  final feature = ReuseFeature.values.where((f) => f.name == featName).firstOrNull;
  if (feature == null) {
    throw UserError('Unknown feature "$featName": use auto, char, spelling, lemma, or surface');
  }
  final limit = a['limit'] as int;
  if (limit < 1 || limit > 500) throw UserError('limit must be between 1 and 500');

  final manager = LibraryIndexManager(library);

  if (action == 'status') {
    return {'action': 'status', ...await manager.status()};
  }

  if (action == 'clear') {
    final removed = await manager.clear(kind: kind);
    return {'action': 'clear', 'kind': kind, 'removed_files': removed};
  }

  if (action == 'query') {
    final expr = (a['query'] as String?)?.trim() ?? '';
    if (expr.isEmpty) {
      throw UserError('Provide --query (e.g. "pos=VERB & feat.Voice=Pass") for action=query');
    }
    var cidx = await manager.openCorpusIndex();
    final packs = await _resolveTextPacks(library, a['text'] as String);
    if (cidx == null) {
      final built = await manager.buildCorpusIndex(packs);
      cidx = built.index;
    }
    final packMap = {for (final p in packs) p.info.id: p};
    final packIds = packMap.keys.toSet();
    final List<CorpusPosting> hits;
    try {
      hits = cidx.parseAndQuery(expr, packIds: packIds, limit: limit);
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
    return {
      'action': 'query',
      'query': expr,
      'hit_count': hits.length,
      'hits': [
        for (final h in hits)
          () {
            final p = packMap[h.packId];
            final ref = p == null ? '' : p.refs[p.passageOf(h.token)];
            final word = p == null ? '' : (p.layer('text')?.value(h.token) ?? '');
            final lemma = p == null ? '' : (p.layer('lemma')?.value(h.token) ?? '');
            final pos = p == null ? '' : (p.layer('pos')?.value(h.token) ?? '');
            return {
              'text': h.packId,
              'ref': ref,
              'token': h.token,
              'word': word,
              if (lemma.isNotEmpty) 'lemma': lemma,
              if (pos.isNotEmpty) 'pos': pos,
            };
          }(),
      ],
    };
  }

  // build or rebuild
  final rebuild = action == 'rebuild';
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final built = <String, Object?>{};
  if (kind == 'all' || kind == 'cidx') {
    final res = await manager.buildCorpusIndex(packs, rebuild: rebuild);
    built['cidx'] = {...res.index.summaryJson(), 'bytes': res.bytes, 'update': res.stats.toJson()};
  }
  if (kind == 'all' || kind == 'ridx') {
    final res = await manager.buildReuseIndex(
      packs,
      recipe: ReuseRecipe(feature: feature),
      rebuild: rebuild,
    );
    built['ridx'] = {...res.index.summaryJson(), 'bytes': res.bytes, 'update': res.stats.toJson()};
  }
  if (kind == 'all' || kind == 'ann') {
    final res = await manager.buildAnnIndex(packs, rebuild: rebuild);
    built['ann'] = {...res.index.summaryJson(), 'bytes': res.bytes, 'update': res.stats.toJson()};
  }
  return {
    'action': action,
    'kind': kind,
    'built': built,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showIndexManage(Json r) {
  final action = r['action'] as String? ?? 'status';
  if (action == 'clear') {
    return 'Cleared ${r['removed_files']} sidecar index file(s) (kind=${r['kind']}).';
  }
  if (action == 'query') {
    final hits = _list(r, 'hits');
    final lines = <String>['Sidecar query "${r['query']}": ${hits.length} hit(s)'];
    for (final h in hits.take(30)) {
      lines.add(
        '  ${h['text']} ${h['ref']} [tok ${h['token']}]: ${h['word']}'
        '${h['lemma'] != null ? ' (${h['lemma']})' : ''}'
        '${h['pos'] != null ? ' [${h['pos']}]' : ''}',
      );
    }
    return lines.join('\n');
  }
  if (action == 'status') {
    final files = _list(r, 'files');
    if (files.isEmpty) {
      return 'No persistent sidecar indexes built yet. Run: folio index --action=build';
    }
    final lines = <String>[
      'Sidecar indexes (${files.length} file(s), ${r['total_bytes']} bytes total):',
      for (final f in files) '  ${f['name']} (${f['bytes']} bytes)',
    ];
    if (r['cidx'] case final Json cidx) {
      final cols = (cidx['columns'] as List).cast<String>();
      lines.add(
        '  .folio-cidx: ${cidx['packs']} packs, ${cidx['total_tokens']} tokens, '
        '${cols.length} columns (${cols.take(10).join(', ')})',
      );
    }
    return lines.join('\n');
  }
  final built = (r['built'] as Map<Object?, Object?>?) ?? const {};
  final lines = <String>['Sidecar index $action complete (kind=${r['kind']}):'];
  for (final e in built.entries) {
    final m = (e.value as Map<Object?, Object?>).cast<String, Object?>();
    final upd = (m['update'] as Map<Object?, Object?>?)?.cast<String, Object?>();
    lines.add(
      '  ${e.key}: ${m['packs']} packs · ${m['bytes']} bytes'
      '${upd != null ? ' (indexed ${upd['indexed_packs']}, reused ${upd['reused_packs']}, removed ${upd['removed_packs']})' : ''}',
    );
  }
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Multivariate Clustering & PCA, Rolling Stylometry, and Reuse Evaluation
// ---------------------------------------------------------------------------

const _clusterCommand = Command(
  'cluster',
  'corpus_cluster',
  'Run Principal Component Analysis (PCA with explained variance and feature loadings) and '
      'document clustering (K-Means++ with Silhouette score, or Hierarchical Ward/Average/Complete '
      'linkage with Newick dendrogram) over any corpus Document-Feature Matrix.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('method', 'Analysis method: ward, average, complete, kmeans, or pca', fallback: 'ward'),
    Param('k', 'Number of clusters for clustering methods (1..20)', type: 'integer', fallback: 3),
    Param(
      'unit',
      'Feature unit: auto, lemma, word, pos, morph, deprel, bigram, or trigram',
      fallback: 'auto',
    ),
    Param('weighting', 'Feature weighting: raw, per10k, or tfidf', fallback: 'tfidf'),
    Param('by_part', 'yes: treat each structural work part as a separate row', fallback: 'no'),
    Param('max_features', 'Maximum features to retain (10..2000)', type: 'integer', fallback: 250),
    Param('seed', 'Deterministic seed for K-Means++', type: 'integer', fallback: 42),
    Param('format', 'Output format: text, json, csv, or newick', fallback: 'text'),
  ],
  _clusterCorpus,
  _showClusterCorpus,
);

Future<Json> _clusterCorpus(Library library, Json a) async {
  final methodStr = (a['method'] as String).trim().toLowerCase();
  if (!const {'ward', 'average', 'complete', 'kmeans', 'pca'}.contains(methodStr)) {
    throw UserError('Unknown method "$methodStr": use ward, average, complete, kmeans, or pca');
  }
  final k = a['k'] as int;
  if (k < 1 || k > 20) throw UserError('k must be between 1 and 20');
  final unit = FeatureUnit.values
      .where((u) => u.name == (a['unit'] as String).trim().toLowerCase())
      .firstOrNull;
  if (unit == null) {
    throw UserError(
      'Unknown unit "${a['unit']}": use auto, lemma, word, pos, morph, deprel, bigram, or trigram',
    );
  }
  final weighting = DfmWeighting.values
      .where((w) => w.name == (a['weighting'] as String).trim().toLowerCase())
      .firstOrNull;
  if (weighting == null) {
    throw UserError('Unknown weighting "${a['weighting']}": use raw, per10k, or tfidf');
  }
  final byPart = (a['by_part'] as String).trim().toLowerCase() == 'yes';
  final maxFeatures = (a['max_features'] as int).clamp(10, 2000);
  final seed = a['seed'] as int;
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'csv', 'newick'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, csv, or newick');
  }

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final dfm = buildDocumentFeatureMatrix(
    packs,
    unit: unit,
    weighting: weighting,
    byPart: byPart,
    maxFeatures: maxFeatures,
  );

  if (methodStr == 'pca') {
    final pca = computeDfmPca(dfm, components: 3);
    return {
      'method': 'pca',
      'format': format,
      ...pca.toJson(),
      'output': ?(format == 'csv' ? pca.toCsv() : null),
      'sources': [for (final p in packs) _source(p.info)],
    };
  }

  final clusterMethod = DfmClusterMethod.values.byName(methodStr);
  final res = clusterDfm(dfm, method: clusterMethod, k: k, seed: seed);
  final output = switch (format) {
    'csv' => res.toCsv(),
    'newick' => res.newick ?? '',
    _ => null,
  };
  return {
    'format': format,
    ...res.toJson(),
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showClusterCorpus(Json r) {
  if (r['output'] case final String out) return out;
  final method = r['method'] as String? ?? 'ward';
  if (method == 'pca') {
    final ratios = ((r['explained_variance_ratio'] as List?) ?? const []).cast<num>();
    final pct = [
      for (var i = 0; i < ratios.length; i++) 'PC${i + 1}=${(ratios[i] * 100).toStringAsFixed(1)}%',
    ];
    final docs = _list(r, 'documents');
    final lines = <String>['PCA (${docs.length} documents · ${pct.join(', ')})'];
    for (final d in docs.take(25)) {
      final coords = (d['coordinates'] as List).cast<num>();
      final pc1 = coords.isNotEmpty ? coords[0].toStringAsFixed(3) : '0';
      final pc2 = coords.length > 1 ? coords[1].toStringAsFixed(3) : '0';
      lines.add('  ${d['id']}: PC1=$pc1, PC2=$pc2');
    }
    return lines.join('\n');
  }
  final clusters = _list(r, 'clusters');
  final lines = <String>[
    'Document Clustering (method=$method · k=${r['k']} · silhouette=${r['silhouette_score']}):',
  ];
  for (final c in clusters) {
    final members = (c['members'] as List).cast<String>().join(', ');
    final feats = (c['top_features'] as List).cast<String>().join(', ');
    lines.add('  Cluster ${c['cluster']} (${c['size']}): $members');
    if (feats.isNotEmpty) lines.add('    Distinctive features: $feats');
  }
  if (r['newick'] case final String nwk when nwk.isNotEmpty) {
    lines.add('  Newick: $nwk');
  }
  return lines.join('\n');
}

const _rollingStyleCommand = Command(
  'rolling-style',
  'corpus_rolling_stylometry',
  'Run R stylo-style sliding-window authorship attribution across a target text against reference '
      'editions using Cosine, Classic, or Quadratic Burrows Delta, reporting per-window winners '
      'and detected stylistic shift points.',
  [
    Param('target', 'Installed target text ID to slice into overlapping windows', required: true),
    Param('references', 'Comma-separated reference text IDs, all, or scope:<name>', required: true),
    Param('window', 'Window size in tokens (10..5000)', type: 'integer', fallback: 500),
    Param('step', 'Step size in tokens (5..2500)', type: 'integer', fallback: 250),
    Param('mfw', 'Most-frequent words to use (5..1000)', type: 'integer', fallback: 100),
    Param('metric', 'Delta metric: cosine, classic, or quadratic', fallback: 'cosine'),
    Param('format', 'Output format: text, json, or csv', fallback: 'text'),
  ],
  _rollingStyle,
  _showRollingStyle,
);

Future<Json> _rollingStyle(Library library, Json a) async {
  final target = await openOnce(library, (a['target'] as String).trim());
  final refPacks = (await _resolveTextPacks(
    library,
    a['references'] as String,
  )).where((p) => p.info.id != target.info.id).toList();
  if (refPacks.isEmpty) {
    throw UserError('Provide at least one reference text distinct from "${target.info.id}"');
  }
  final window = a['window'] as int;
  final step = a['step'] as int;
  final mfw = a['mfw'] as int;
  if (window < 10 || window > 5000) throw UserError('window must be between 10 and 5000');
  if (step < 5 || step > 2500) throw UserError('step must be between 5 and 2500');
  final metric = DeltaMetric.values
      .where((m) => m.name == (a['metric'] as String).trim().toLowerCase())
      .firstOrNull;
  if (metric == null) {
    throw UserError('Unknown metric "${a['metric']}": use cosine, classic, or quadratic');
  }
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'csv'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, or csv');
  }

  final res = rollingStylometry(
    target,
    refPacks,
    windowTokens: window,
    stepTokens: step,
    mfw: mfw,
    metric: metric,
  );
  return {
    'format': format,
    ...res.toJson(),
    'output': ?(format == 'csv' ? res.toCsv() : null),
    'sources': [_source(target.info), for (final p in refPacks) _source(p.info)],
  };
}

String _showRollingStyle(Json r) {
  if (r['output'] case final String out) return out;
  final windows = _list(r, 'windows');
  final shifts = _list(r, 'shifts');
  final lines = <String>[
    'Rolling Stylometry on ${r['target_id']} (${windows.length} windows · '
        'metric=${r['metric']} · MFW=${r['mfw_used']} · ${shifts.length} style shift(s)):',
  ];
  if (r['attribution_share'] case final Map<Object?, Object?> share) {
    final parts = [
      for (final e in share.entries) '${e.key}=${((e.value as num) * 100).toStringAsFixed(1)}%',
    ];
    lines.add('  Share: ${parts.join(', ')}');
  }
  for (final s in shifts.take(15)) {
    lines.add('  Shift at window ${s['window']} (${s['ref']}): ${s['from']} -> ${s['to']}');
  }
  for (final w in windows.take(25)) {
    lines.add(
      '  W${w['window']} [${w['start_ref']}..${w['end_ref']}]: '
      '${w['winner_id']} (d=${w['winner_distance']}, margin=${w['margin']})',
    );
  }
  return lines.join('\n');
}

const _evalReuseCommand = Command(
  'eval-reuse',
  'evaluate_text_reuse',
  'Evaluate a CrispFolio text-reuse configuration (precision, recall, F1, MRR, missed gold pairs) '
      'against a gold-standard list of attested passage pairs (CSV, TSV, or JSON).',
  [
    Param('text', 'Installed text IDs (required when no saved ranking is supplied)'),
    Param('rankings', 'Saved directed ranking JSON (@file)', table: true),
    Param('split', 'Versioned gold subset: test, held_out, dev or train', fallback: 'test'),
    Param(
      'gold',
      'Versioned STUDY-06 gold JSON for saved rankings, or legacy CSV/TSV/JSON array (@file)',
      required: true,
      table: true,
    ),
    Param(
      'mode',
      'Detector mode: verbatim, allusion, tesserae, hybrid, or all',
      fallback: 'hybrid',
    ),
    Param(
      'feature',
      'Feature level: auto, char, surface, spelling, lemma, or domain',
      fallback: 'auto',
    ),
    Param('min_tokens', 'Minimum aligned tokens per match', type: 'integer', fallback: 4),
    Param(
      'directed',
      'yes: require exact source->target direction when matching gold',
      fallback: 'no',
    ),
    Param('limit', 'Maximum predictions to evaluate (up to 500)', type: 'integer', fallback: 100),
    Param('format', 'Output format: text, json, or markdown', fallback: 'text'),
  ],
  _evalReuse,
  _showEvalReuse,
);

Future<Json> _evalReuse(Library library, Json a) async {
  if (a['rankings'] case final String raw) {
    final format = a['format'] as String;
    if (!const {'text', 'json', 'markdown'}.contains(format)) {
      throw UserError('Unknown format "$format"');
    }
    try {
      final ranking = SavedReuseRanking.parse(raw);
      final text = a['text'] as String?;
      final packs = text == null ? null : await _resolveTextPacks(library, text);
      final report = evaluateSavedReuseRanking(
        ranking,
        a['gold'] as String,
        split: a['split'] as String,
        globalBudget: a['limit'] as int,
        installedPacks: packs == null ? null : {for (final p in packs) p.info.id: p},
      );
      return {...report, 'format': format};
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
  }
  if (a['text'] == null) throw UserError('Provide text IDs or --rankings=@file.json');
  if (const {'paraphrase', 'all'}.contains(a['mode'])) {
    throw UserError(
      'Save a ranking from reuse or Reader for semantic evaluation; no lexical-only substitute',
    );
  }
  final mode = ReuseMode.values
      .where((m) => m.name == (a['mode'] as String).trim().toLowerCase())
      .firstOrNull;
  if (mode == null) {
    throw UserError(
      'Unknown mode "${a['mode']}": use verbatim, allusion, tesserae, paraphrase, hybrid, or all',
    );
  }
  final feature = ReuseFeature.values
      .where((f) => f.name == (a['feature'] as String).trim().toLowerCase())
      .firstOrNull;
  if (feature == null) {
    throw UserError(
      'Unknown feature "${a['feature']}": use auto, char, surface, spelling, lemma, or domain',
    );
  }
  final minTokens = a['min_tokens'] as int;
  final directed = (a['directed'] as String).trim().toLowerCase() == 'yes';
  final limit = (a['limit'] as int).clamp(1, 500);
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'markdown'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, or markdown');
  }

  final List<ReuseGoldPair> gold;
  try {
    gold = parseReuseGoldPairs(a['gold'] as String);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  if (gold.isEmpty) throw UserError('No valid gold pairs parsed from --gold');

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final recipe = ReuseRecipe(
    mode: mode,
    feature: feature,
    minAlignedTokens: minTokens < 2 ? 2 : minTokens,
    maxResults: limit,
    directed: directed,
  );
  final idx = ReuseIndex.build(packs, recipe: recipe);
  final predicted = idx.scanAll();
  final report = evaluateReusePredictions(predicted, gold, directed: directed);
  return {
    'mode': mode.name,
    'feature': feature.name,
    'directed': directed,
    'format': format,
    ...report.toJson(),
    'output': ?(format == 'markdown' ? report.toMarkdown() : null),
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showEvalReuse(Json r) {
  if (r['output'] case final String out) return out;
  if (r['query_count'] != null) {
    return const JsonEncoder.withIndent('  ').convert(r);
  }
  final p = ((r['precision'] as num) * 100).toStringAsFixed(1);
  final rec = ((r['recall'] as num) * 100).toStringAsFixed(1);
  final f1 = ((r['f1'] as num) * 100).toStringAsFixed(1);
  return 'Reuse Evaluation (mode=${r['mode']} · feature=${r['feature']}): '
      'P=$p% · R=$rec% · F1=$f1% · MRR=${r['mrr']} '
      '(TP=${r['true_positives']}/${r['gold_count']}, FP=${r['false_positives']}, '
      'FN=${r['false_negatives']})';
}

// ---------------------------------------------------------------------------
// Diachronic Corpus Explorer (STUDY-04) & Independent Adjudication (STUDY-06)
// ---------------------------------------------------------------------------

const _diachronicCommand = Command(
  'diachronic',
  'corpus_diachronic',
  'Track vocabulary, lemmas, or CQP grammatical constructions across chronological time bins '
      'with explicit gap bins, undated-pack disclosure, document-level 95% confidence intervals, '
      'OLS/Pettitt change-points, optional early-vs-late period contrasts, and CSV/SVG exports.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'queries',
      'Semicolon- or comma-separated words, lemmas, or CQP queries to track over time',
      required: true,
    ),
    Param(
      'bin_years',
      'Width of each chronological bin in years (1..1000)',
      type: 'integer',
      fallback: 100,
    ),
    Param('from_year', 'Optional inclusive start year filter (e.g. 1000)'),
    Param('to_year', 'Optional inclusive end year filter (e.g. 1500)'),
    Param('language', 'Optional ISO language filter (e.g. la, grc, ar)'),
    Param('author', 'Optional author/title substring filter'),
    Param(
      'contrast_split',
      'Optional split year for early (<year) vs late (>=year) G²/LogRatio contrast',
    ),
    Param('format', 'Output format: text, json, csv, or svg', fallback: 'text'),
  ],
  _diachronic,
  _showDiachronic,
);

Future<Json> _diachronic(Library library, Json a) async {
  final rawQ = (a['queries'] as String).trim();
  final sep = rawQ.contains(';') ? ';' : ',';
  final queries = [
    for (final q in rawQ.split(sep))
      if (q.trim().isNotEmpty) q.trim(),
  ];
  if (queries.isEmpty) throw UserError('Expected at least one query in --queries');
  final binYears = a['bin_years'] as int;
  if (binYears < 1 || binYears > 1000) throw UserError('bin_years must be between 1 and 1000');

  int? parseOptInt(String key) {
    final s = (a[key] as String?)?.trim() ?? '';
    if (s.isEmpty) return null;
    final v = int.tryParse(s);
    if (v == null) throw UserError('$key must be an integer');
    return v;
  }

  final fromYear = parseOptInt('from_year');
  final toYear = parseOptInt('to_year');
  final splitYear = parseOptInt('contrast_split');
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'csv', 'svg'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, csv, or svg');
  }

  final packs = await _resolveTextPacks(library, a['text'] as String);
  final DiachronicCorpusResult res;
  try {
    res = analyzeDiachronicCorpus(
      packs,
      queries,
      binYears: binYears,
      fromYear: fromYear,
      toYear: toYear,
      language: (a['language'] as String?)?.trim(),
      authorContains: (a['author'] as String?)?.trim(),
      contrastSplitYear: splitYear,
    );
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  final output = switch (format) {
    'csv' => res.toCsv(),
    'svg' => res.toSvg(),
    _ => null,
  };
  return {
    'format': format,
    ...res.toJson(),
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showDiachronic(Json r) {
  if (r['output'] case final String out) return out;
  final lines = <String>[
    'Diachronic Corpus Explorer (bin=${r['bin_years']}y · ${r['included_dated_count']} dated · '
        '${r['undated_count']} undated · ${r['gap_bin_count']} gap bin(s))',
  ];
  for (final s in _list(r, 'series')) {
    lines.add(
      '  Query "${s['query']}" (${s['total_hits']} dated hits, ${s['undated_hits']} undated) · '
      'OLS slope=${s['ols_slope']} (R²=${s['r_squared']}) · shift@${s['change_point_label']} '
      '(Pettitt p=${s['pettitt_p_value']})',
    );
    if (s['contrast'] case final Map<Object?, Object?> c) {
      lines.add(
        '    Contrast @${c['split_year']}: early=${c['early_rate_per_10k']}/10k '
        'vs late=${c['late_rate_per_10k']}/10k · G²=${c['log_likelihood']} · LogRatio=${c['log_ratio']}',
      );
    }
    for (final b in _list(s, 'bins')) {
      if (b['is_gap'] == true) {
        lines.add('    ${b['bin']}: [gap — 0 docs]');
      } else {
        lines.add(
          '    ${b['bin']}: ${b['rate_per_10k']}/10k '
          '[95% CI ${b['ci_low_per_10k']}..${b['ci_high_per_10k']}] '
          '(${b['hits']}/${b['tokens']} tokens, ${b['documents']} docs'
          '${(b['uncertain_date_docs'] as int? ?? 0) > 0 ? ', ${b['uncertain_date_docs']} uncertain-date' : ''})',
        );
      }
    }
  }
  return lines.join('\n');
}

const _adjudicateCommand = Command(
  'adjudicate',
  'adjudicate_annotations',
  'Support blinded scholarly review sets, conflict-preserving multi-reviewer merging with SHA-256 '
      'edition-drift checks, inter-annotator agreement (Raw, Cohen\'s κ, Fleiss\'s κ, Krippendorff\'s α, '
      'span IoU), and versioned held-out gold-set export.',
  [
    Param('action', 'Operation: blind, merge, agreement, or export-gold', fallback: 'agreement'),
    Param(
      'text',
      'Optional text IDs, all, or scope:<name> (required for blind; used for SHA-256 drift & licence receipts)',
    ),
    Param(
      'reviews',
      'Reviewer decisions as JSONL, JSON array, or CSV/TSV (@file supported)',
      table: true,
    ),
    Param(
      'other_reviews',
      'Optional second independent reviewer decisions file to merge (@file supported)',
      table: true,
    ),
    Param(
      'mode',
      'Detector mode when action=blind: verbatim, allusion, tesserae, hybrid, or all',
      fallback: 'hybrid',
    ),
    Param(
      'seed',
      'Deterministic seed for blinded shuffling or held-out splits',
      type: 'integer',
      fallback: 42,
    ),
    Param(
      'include_notes',
      'yes: retain private reviewer notes in exported gold set (default no strips private notes)',
      fallback: 'no',
    ),
    Param('format', 'Output format: text, json, markdown, csv, or jsonl', fallback: 'text'),
  ],
  _adjudicate,
  _showAdjudicate,
);

Future<Json> _adjudicate(Library library, Json a) async {
  final action = (a['action'] as String).trim().toLowerCase();
  if (!const {'blind', 'merge', 'agreement', 'export-gold'}.contains(action)) {
    throw UserError('Unknown action "$action": use blind, merge, agreement, or export-gold');
  }
  final seed = a['seed'] as int;
  final includeNotes = (a['include_notes'] as String).trim().toLowerCase() == 'yes';
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'markdown', 'csv', 'jsonl'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, markdown, csv, or jsonl');
  }

  final textSpec = (a['text'] as String?)?.trim() ?? '';
  final packs = textSpec.isEmpty ? const <Pack>[] : await _resolveTextPacks(library, textSpec);
  final packMap = {for (final p in packs) p.info.id: p};

  if (action == 'blind') {
    if (packs.length < 2) {
      throw UserError('Provide at least two texts via --text for action=blind');
    }
    final mode = ReuseMode.values
        .where((m) => m.name == (a['mode'] as String).trim().toLowerCase())
        .firstOrNull;
    if (mode == null) {
      throw UserError(
        'Unknown mode "${a['mode']}": use verbatim, allusion, tesserae, paraphrase, hybrid, or all',
      );
    }
    final idx = ReuseIndex.build(packs, recipe: ReuseRecipe(mode: mode));
    final matches = idx.scanAll();
    final items = buildBlindedReviewSet(matches, packMap, seed: seed);
    final jsonl = exportBlindedReviewJsonl(items, blinded: true);
    return {
      'action': 'blind',
      'seed': seed,
      'item_count': items.length,
      'items': [for (final i in items) i.toJson(blinded: true)],
      'format': format,
      'output': ?(format == 'jsonl' ? jsonl : null),
      'sources': [for (final p in packs) _source(p.info)],
    };
  }

  final raw1 = (a['reviews'] as String?)?.trim() ?? '';
  final raw2 = (a['other_reviews'] as String?)?.trim() ?? '';
  if (raw1.isEmpty && raw2.isEmpty) {
    throw UserError('Provide reviewer decisions via --reviews (and optional --other_reviews)');
  }
  final decisions = <ReviewerDecision>[];
  try {
    if (raw1.isNotEmpty) decisions.addAll(parseReviewerDecisions(raw1));
    if (raw2.isNotEmpty) decisions.addAll(parseReviewerDecisions(raw2));
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  if (decisions.isEmpty) throw UserError('No valid reviewer decisions found');

  final merged = mergeReviewerDecisions(decisions, currentPacks: packMap.isEmpty ? null : packMap);
  final iaa = computeInterAnnotatorAgreement(merged);

  if (action == 'merge') {
    return {
      'action': 'merge',
      'format': format,
      ...merged.toJson(includePrivateNotes: includeNotes),
      'agreement': iaa.toJson(),
      if (packs.isNotEmpty) 'sources': [for (final p in packs) _source(p.info)],
    };
  }

  if (action == 'export-gold') {
    final gold = buildAdjudicatedGoldSet(
      merged,
      packsById: packMap.isEmpty ? null : packMap,
      seed: seed,
    );
    final output = switch (format) {
      'csv' => gold.toEvalCsv(),
      'json' => const JsonEncoder.withIndent(
        '  ',
      ).convert(gold.toJson(includePrivateNotes: includeNotes)),
      _ => null,
    };
    return {
      'action': 'export-gold',
      'format': format,
      ...gold.toJson(includePrivateNotes: includeNotes),
      'output': ?output,
      if (packs.isNotEmpty) 'sources': [for (final p in packs) _source(p.info)],
    };
  }

  return {
    'action': 'agreement',
    'format': format,
    ...iaa.toJson(),
    'drift_warning_count': merged.driftWarnings.length,
    'drift_warnings': [for (final w in merged.driftWarnings) w.toJson()],
    'disagreement_count': merged.conflicts.length,
    'output': ?(format == 'markdown' ? iaa.toMarkdown() : null),
    if (packs.isNotEmpty) 'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showAdjudicate(Json r) {
  if (r['output'] case final String out) return out;
  final action = r['action'] as String? ?? 'agreement';
  if (action == 'blind') {
    return 'Generated blinded review packet: ${r['item_count']} items (seed=${r['seed']}). '
        'Pass --format=jsonl to export.';
  }
  if (action == 'export-gold') {
    final sp = (r['splits'] as Map<Object?, Object?>?) ?? const {};
    return 'Exported adjudicated gold set v${r['schema_version']}: ${r['entry_count']} resolved '
        '(${r['unresolved_disagreements']} unresolved) · '
        'splits train=${sp['train']} dev=${sp['dev']} test=${sp['test']}';
  }
  if (action == 'merge') {
    return 'Merged ${r['total_spans']} spans across ${(r['reviewers'] as List).join(', ')}: '
        '${r['disagreement_count']} disagreement(s), ${r['drift_warning_count']} edition-drift warning(s).';
  }
  final raw = ((r['raw_agreement'] as num) * 100).toStringAsFixed(1);
  return 'Inter-Annotator Agreement (${r['reviewer_count']} reviewers, '
      '${r['multi_rated_spans']}/${r['total_spans']} multi-rated spans): '
      'Raw=$raw%'
      '${r['cohens_kappa'] != null ? ' · Cohen κ=${r['cohens_kappa']}' : ''}'
      '${r['fleiss_kappa'] != null ? ' · Fleiss κ=${r['fleiss_kappa']}' : ''}'
      '${r['krippendorff_alpha'] != null ? ' · Krippendorff α=${r['krippendorff_alpha']}' : ''}'
      '${r['mean_span_iou'] != null ? ' · Span IoU=${((r['mean_span_iou'] as num) * 100).toStringAsFixed(1)}%' : ''}'
      ' · ${r['disagreement_count']} disagreement(s), ${r['drift_warning_count']} drift warning(s)';
}

// ---------------------------------------------------------------------------
// Interactive Research Notebooks (STUDY-03) & Intertextuality Network (STUDY-05)
// ---------------------------------------------------------------------------

const _notebookCommand = Command(
  'notebook',
  'research_notebook',
  'Create, headlessly replay, round-trip (.folio <-> JSON), save named subcorpora with '
      'inclusion/exclusion counts, and export public Markdown/Methods/R/Python research notebook '
      'bundles while keeping private notes and restricted texts out of public exports by default.',
  [
    Param(
      'action',
      'Operation: init, replay, to-script, from-script, subcorpus, or export',
      fallback: 'export',
    ),
    Param(
      'notebook',
      'Notebook JSON or .folio script input (@file supported; optional for init)',
      table: true,
    ),
    Param('text', 'Optional text IDs, all, or scope:<name> for SHA-256 receipts and appendix'),
    Param(
      'title',
      'Notebook title when creating or importing from script',
      fallback: 'Research Notebook',
    ),
    Param('name', 'Subcorpus name when action=subcorpus', fallback: 'selected_subcorpus'),
    Param('query', 'Query string when action=subcorpus'),
    Param(
      'include_private',
      'yes: retain private notes and restricted passage text (default no strips/redacts them)',
      fallback: 'no',
    ),
    Param('format', 'Output format: text, json, markdown, folio, or bundle', fallback: 'text'),
  ],
  _notebook,
  _showNotebook,
);

ResearchNotebook _parseNotebookInput(String raw, String fallbackTitle) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return ResearchNotebook(id: 'nb-${fallbackTitle.hashCode.abs()}', title: fallbackTitle);
  }
  if (trimmed.startsWith('{')) {
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) throw UserError('Expected JSON object for --notebook');
      return ResearchNotebook.fromJson(decoded.cast<String, Object?>());
    } on FormatException catch (e) {
      throw UserError('Invalid notebook JSON: ${e.message}');
    }
  }
  return ResearchNotebook.fromFolioScript(trimmed, fallbackTitle: fallbackTitle);
}

Future<Json> _notebook(Library library, Json a) async {
  final action = (a['action'] as String).trim().toLowerCase();
  if (!const {
    'init',
    'replay',
    'to-script',
    'from-script',
    'subcorpus',
    'export',
  }.contains(action)) {
    throw UserError(
      'Unknown action "$action": use init, replay, to-script, from-script, subcorpus, or export',
    );
  }
  final includePrivate = (a['include_private'] as String).trim().toLowerCase() == 'yes';
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'markdown', 'folio', 'bundle'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, markdown, folio, or bundle');
  }

  final title = (a['title'] as String).trim();
  final rawNb = (a['notebook'] as String?)?.trim() ?? '';
  final textSpec = (a['text'] as String?)?.trim() ?? '';
  final packs = textSpec.isEmpty ? const <Pack>[] : await _resolveTextPacks(library, textSpec);

  var nb = action == 'init'
      ? ResearchNotebook(
          id: 'nb-${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
          title: title.isEmpty ? 'Research Notebook' : title,
          cells: [
            NotebookCell(
              id: 'c-1',
              kind: NotebookCellKind.narrative,
              title: 'Research Question',
              content: 'State the corpus scope, research question, and inclusion rules here.',
            ),
            NotebookCell(
              id: 'c-2',
              kind: NotebookCellKind.command,
              title: 'Inspect installed corpus',
              command: textSpec.isEmpty ? 'texts' : 'textometry $textSpec',
            ),
          ],
        )
      : _parseNotebookInput(rawNb, title.isEmpty ? 'Research Notebook' : title);

  if (packs.isNotEmpty) {
    nb = nb.withPackReceipts(packs);
  }

  if (action == 'subcorpus') {
    final qStr = (a['query'] as String?)?.trim() ?? '';
    if (qStr.isEmpty) throw UserError('Provide --query for action=subcorpus');
    if (packs.isEmpty) throw UserError('Provide --text for action=subcorpus');
    final q = Query.parse(qStr);
    final includedIds = <String>[];
    final excludedIds = <String>[];
    final reasons = <String, String>{};
    var incHits = 0;
    var excHits = 0;
    for (final p in packs) {
      final hits = q.run(p);
      final count = hits.fold<int>(0, (n, h) => n + math.max(1, h.spans.length));
      if (count > 0) {
        includedIds.add(p.info.id);
        incHits += count;
      } else {
        excludedIds.add(p.info.id);
        reasons[p.info.id] = '0 matches for query';
        excHits += 0;
      }
    }
    nb = nb
        .recordCommand('search $textSpec "$qStr"', origin: 'cli', ok: true)
        .saveSubcorpus(
          NotebookSubcorpusSelection(
            name: (a['name'] as String).trim(),
            query: qStr,
            includedIds: includedIds,
            excludedIds: excludedIds,
            includedHits: incHits,
            excludedHits: excHits,
            exclusionReasons: reasons,
          ),
        );
  }

  var executedCommands = 0;
  var failedCommands = 0;
  if (action == 'replay') {
    final session = FolioScriptSession(library);
    final replayedCells = <NotebookCell>[];
    final history = [...nb.commandHistory];
    for (final cell in nb.cells) {
      if (cell.kind == NotebookCellKind.command && cell.command.trim().isNotEmpty) {
        final steps = await session.run(cell.command);
        executedCommands++;
        final allOk = steps.every((s) => s.ok);
        if (!allOk) failedCommands++;
        final outText = [for (final s in steps) s.text].where((t) => t.isNotEmpty).join('\n');
        final totalMs = steps.fold<int>(0, (n, s) => n + s.elapsedMs);
        replayedCells.add(cell.copyWith(outputText: outText));
        history.add(
          NotebookCommandEntry(
            command: cell.command,
            origin: 'replay',
            ok: allOk,
            elapsedMs: totalMs,
          ),
        );
      } else {
        replayedCells.add(cell);
      }
    }
    nb = nb.copyWith(cells: replayedCells, commandHistory: history);
  }

  final String? output;
  if (action == 'to-script' || format == 'folio') {
    output = nb.toFolioScript(includePrivate: includePrivate);
  } else if (format == 'markdown') {
    output = nb.toMarkdown(
      includePrivate: includePrivate,
      packs: packs,
      toolVersion: 'CrispFolio $folioVersionLabel',
    );
  } else if (format == 'bundle') {
    output = const JsonEncoder.withIndent('  ').convert(
      nb.toPublicBundle(
        includePrivate: includePrivate,
        packs: packs,
        toolVersion: 'CrispFolio $folioVersionLabel',
      ),
    );
  } else if (format == 'json') {
    output = const JsonEncoder.withIndent('  ').convert(nb.toJson(includePrivate: includePrivate));
  } else {
    output = null;
  }

  final privacy = nb.privacyRedactionSummary(includePrivate: includePrivate);
  return {
    'action': action,
    'format': format,
    'include_private': includePrivate,
    'executed_commands': executedCommands,
    'failed_commands': failedCommands,
    'privacy_summary': privacy,
    'notebook': nb.toJson(includePrivate: includePrivate),
    'output': ?output,
    if (packs.isNotEmpty) 'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showNotebook(Json r) {
  if (r['output'] case final String out) return out;
  final nb = (r['notebook'] as Map<Object?, Object?>?) ?? const {};
  final cells = (nb['cells'] as List?) ?? const [];
  final subs = (nb['subcorpora'] as List?) ?? const [];
  final priv = (r['privacy_summary'] as Map<Object?, Object?>?) ?? const {};
  return 'Research Notebook "${nb['title']}" (${r['action']}): ${cells.length} cell(s), '
      '${subs.length} subcorpora'
      '${(r['executed_commands'] as int? ?? 0) > 0 ? ' · replayed ${r['executed_commands']} command(s) (${r['failed_commands']} failed)' : ''}'
      ' · public redaction: stripped ${priv['stripped_private_cells'] ?? 0} private cell(s), '
      '${priv['stripped_private_notes'] ?? 0} note(s), ${priv['redacted_restricted_passages'] ?? 0} restricted passage(s)';
}

const _intertextNetworkCommand = Command(
  'intertext-network',
  'corpus_intertext_network',
  'Build a multi-evidence intertextuality network linking works, witnesses, and passages while '
      'keeping explicit citations, lexical reuse, allusive reuse, semantic paraphrases, and '
      'human-reviewed links distinct, surfacing chronology, uncertain direction, competing common '
      'sources, unmatched bridges, and filter-preserving CSV/GraphML/DOT exports.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'evidence',
      'Comma-separated evidence kinds: all, explicitCitation, lexical, allusive, semantic, reviewed',
      fallback: 'all',
    ),
    Param(
      'mode',
      'Reuse detection mode: hybrid, verbatim, allusion, tesserae, or all',
      fallback: 'hybrid',
    ),
    Param('common_source', 'Optional comma-separated canonical anchor IDs (e.g. vulgata,sblgnt)'),
    Param('reviews', 'Optional reviewer/adjudication decisions (@file supported)', table: true),
    Param('min_weight', 'Minimum edge score/weight filter', fallback: '0.0'),
    Param(
      'uncertain_only',
      'yes: keep only edges with uncertain, contemporary, or reversed chronological direction',
      fallback: 'no',
    ),
    Param('include_unmatched', 'yes: include unmatched external citation bridges', fallback: 'yes'),
    Param(
      'guardrails',
      'yes: run shared Layer-4 methodological guardrails (parallelomania, cross-lingual mediation, anachronism)',
      fallback: 'no',
    ),
    Param(
      'chains',
      'yes: trace directed multi-hop reception chains across the network',
      fallback: 'no',
    ),
    Param(
      'format',
      'Output format: text, json, csv, graphml, dot, turtle, or tei',
      fallback: 'text',
    ),
  ],
  _intertextNetwork,
  _showIntertextNetwork,
);

Future<Json> _intertextNetwork(Library library, Json a) async {
  final packs = await _resolveTextPacks(library, a['text'] as String);
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'csv', 'graphml', 'dot', 'turtle', 'tei'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, csv, graphml, dot, turtle, or tei');
  }
  final mode = ReuseMode.values
      .where((m) => m.name == (a['mode'] as String).trim().toLowerCase())
      .firstOrNull;
  if (mode == null) {
    throw UserError(
      'Unknown mode "${a['mode']}": use hybrid, verbatim, allusion, tesserae, or all',
    );
  }

  final minWeight = double.tryParse((a['min_weight'] as String).trim());
  if (minWeight == null || minWeight < 0) {
    throw UserError('min_weight must be a non-negative number');
  }

  final rawEv = (a['evidence'] as String).trim();
  final Set<IntertextEvidenceKind> evKinds;
  if (rawEv.isEmpty || rawEv.toLowerCase() == 'all') {
    evKinds = IntertextEvidenceKind.values.toSet();
  } else {
    evKinds = <IntertextEvidenceKind>{};
    for (final part in rawEv.split(',')) {
      final key = part.trim().toLowerCase();
      if (key.isEmpty) continue;
      final matched = switch (key) {
        'explicit' || 'explicitcitation' => IntertextEvidenceKind.explicitCitation,
        'lexical' => IntertextEvidenceKind.lexical,
        'allusive' || 'allusion' => IntertextEvidenceKind.allusive,
        'semantic' || 'paraphrase' => IntertextEvidenceKind.semantic,
        'reviewed' => IntertextEvidenceKind.reviewed,
        _ => null,
      };
      if (matched == null) {
        throw UserError(
          'Unknown evidence kind "$part": use explicitCitation, lexical, allusive, semantic, or reviewed',
        );
      }
      evKinds.add(matched);
    }
  }

  final commonSources = {
    for (final s in ((a['common_source'] as String?) ?? '').split(','))
      if (s.trim().isNotEmpty) s.trim(),
  };

  List<ReuseMatch> matches = const [];
  List<ReuseCluster> clusters = const [];
  if (packs.length >= 2) {
    final recipe = ReuseRecipe(mode: mode, commonSourceIds: commonSources.toList());
    final idx = ReuseIndex.build(packs, recipe: recipe);
    matches = idx.scanAll();
    if (commonSources.isNotEmpty) {
      matches = annotateCommonSources(matches, commonSources);
    }
    final packYears = <String, int>{for (final p in packs) p.info.id: ?inferPackYear(p.info)};
    clusters = clusterReuses(matches, packYears: packYears);
  }

  AdjudicationMergeResult? adj;
  final rawRev = (a['reviews'] as String?)?.trim() ?? '';
  if (rawRev.isNotEmpty) {
    try {
      final decs = parseReviewerDecisions(rawRev);
      adj = mergeReviewerDecisions(decs, currentPacks: {for (final p in packs) p.info.id: p});
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
  }

  final filter = IntertextFilter(
    evidenceKinds: evKinds,
    minWeight: minWeight,
    uncertainDirectionOnly: (a['uncertain_only'] as String).trim().toLowerCase() == 'yes',
    includeUnmatched: (a['include_unmatched'] as String).trim().toLowerCase() != 'no',
  );

  final net = buildIntertextualityNetwork(
    packs,
    reuseMatches: matches,
    clusters: clusters,
    adjudicated: adj,
    commonSourceIds: commonSources,
    filter: filter,
  );

  final wantGuardrails = (a['guardrails'] as String).trim().toLowerCase() == 'yes';
  final wantChains = (a['chains'] as String).trim().toLowerCase() == 'yes';
  final guardrails = wantGuardrails ? net.auditGuardrails() : const <GuardrailFinding>[];
  final chains = wantChains ? net.traceReceptionChains() : const <ReceptionChain>[];

  final output = switch (format) {
    'csv' => net.toCsv(),
    'graphml' => net.toGraphMl(),
    'dot' => net.toDot(),
    'turtle' => net.toTurtleRdf(),
    'tei' => net.toTeiLinkGrp(),
    _ => null,
  };
  return {
    'format': format,
    ...net.toJson(),
    if (wantGuardrails) 'guardrail_findings': [for (final g in guardrails) g.toJson()],
    if (wantChains) 'reception_chains': [for (final c in chains) c.toJson()],
    'output': ?output,
    'sources': [for (final p in packs) _source(p.info)],
  };
}

String _showIntertextNetwork(Json r) {
  if (r['output'] case final String out) return out;
  final ev = (r['evidence_counts'] as Map<Object?, Object?>?) ?? const {};
  final evSummary = ev.entries.map((e) => '${e.key}=${e.value}').join(', ');
  final lines = <String>[
    'Intertextuality Network: ${r['node_count']} nodes · ${r['edge_count']} edges · '
        '${r['unmatched_bridge_count']} unmatched bridge(s)'
        '${evSummary.isNotEmpty ? ' ($evSummary)' : ''}',
  ];
  for (final e in _list(r, 'edges').take(12)) {
    final cs = (e['competing_common_sources'] as List?) ?? const [];
    lines.add(
      '  [${e['evidence_kind']}/${e['subtype']}] ${e['source_id']} ${e['source_ref']} -> '
      '${e['target_id']} ${e['target_ref']} (${e['direction_status']}'
      '${cs.isNotEmpty ? ', common: ${cs.join(', ')}' : ''})',
    );
  }
  for (final u in _list(r, 'unmatched_bridges').take(5)) {
    lines.add(
      '  [unmatched] ${u['source_id']} ${u['source_ref']} -> ${u['cited_target']} (${u['reason']})',
    );
  }
  final findings = _list(r, 'guardrail_findings');
  if (findings.isNotEmpty) {
    lines.add('  Guardrail findings (${findings.length}):');
    for (final g in findings.take(8)) {
      lines.add('    [${g['severity']}/${g['kind']}] ${g['message']}');
    }
  }
  final chains = _list(r, 'reception_chains');
  if (chains.isNotEmpty) {
    lines.add('  Reception chains (${chains.length}):');
    for (final c in chains.take(5)) {
      final path = ((c['nodeIds'] as List?) ?? const []).join(' -> ');
      lines.add('    [$path] (${c['hops']} hop(s))');
    }
  }
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Assisted Discovery & Research Hypotheses (STUDY-07)
// ---------------------------------------------------------------------------

const _hypothesesCommand = Command(
  'hypotheses',
  'suggest_research_hypotheses',
  'Rank unusual constructions, diachronic shifts, and possible literary allusions against an '
      'explicit reference corpus with effect sizes, 95% confidence intervals, Benjamini-Hochberg '
      'FDR & Bonferroni multiple-testing controls, alternative explanations, corpus-permission-checked '
      'optional model assistance, strict human-review gating, and Precision@K budget evaluation.',
  [
    Param('text', 'Target text ID(s), all, or scope:<name>', required: true),
    Param(
      'reference',
      'Explicit reference corpus text ID(s), all, or scope:<name>',
      required: true,
    ),
    Param('kinds', 'Comma-separated kinds: all, construction, shift, or allusion', fallback: 'all'),
    Param('fdr_alpha', 'Benjamini-Hochberg FDR threshold (0..1)', fallback: '0.05'),
    Param('budget', 'Maximum ranked suggestions to return (1..100)', type: 'integer', fallback: 20),
    Param('bin_years', 'Diachronic bin width in years (1..1000)', type: 'integer', fallback: 100),
    Param('common_source', 'Optional comma-separated canonical anchor IDs'),
    Param(
      'assistant_model',
      'Optional AI assistant model version string (subject to fail-closed corpus permission checks)',
    ),
    Param(
      'gold_keys',
      'Optional comma- or newline-separated unseen gold hypothesis keys for Precision@K evaluation (@file supported)',
      table: true,
    ),
    Param('format', 'Output format: text, json, markdown, or csv', fallback: 'text'),
  ],
  _hypotheses,
  _showHypotheses,
);

Future<Json> _hypotheses(Library library, Json a) async {
  final targets = await _resolveTextPacks(library, a['text'] as String);
  final references = await _resolveTextPacks(library, a['reference'] as String);
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'json', 'markdown', 'csv'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, json, markdown, or csv');
  }
  final fdrAlpha = double.tryParse((a['fdr_alpha'] as String).trim());
  if (fdrAlpha == null || fdrAlpha <= 0 || fdrAlpha > 1) {
    throw UserError('fdr_alpha must be between 0 and 1');
  }
  final budget = (a['budget'] as int).clamp(1, 100);
  final binYears = (a['bin_years'] as int).clamp(1, 1000);

  final rawKinds = (a['kinds'] as String).trim().toLowerCase();
  var incConstructions = true;
  var incShifts = true;
  var incAllusions = true;
  if (rawKinds.isNotEmpty && rawKinds != 'all') {
    incConstructions = false;
    incShifts = false;
    incAllusions = false;
    for (final part in rawKinds.split(',')) {
      final k = part.trim();
      if (k.isEmpty) continue;
      if (k == 'construction' || k == 'unusualconstruction') {
        incConstructions = true;
      } else if (k == 'shift' || k == 'diachronicshift') {
        incShifts = true;
      } else if (k == 'allusion' || k == 'possibleallusion') {
        incAllusions = true;
      } else {
        throw UserError('Unknown kind "$part": use all, construction, shift, or allusion');
      }
    }
  }

  final commonSources = {
    for (final s in ((a['common_source'] as String?) ?? '').split(','))
      if (s.trim().isNotEmpty) s.trim(),
  };
  final modelVer = (a['assistant_model'] as String?)?.trim();

  final report = suggestResearchHypotheses(
    targets,
    references,
    maxSuggestions: budget,
    fdrAlpha: fdrAlpha,
    binYears: binYears,
    includeConstructions: incConstructions,
    includeShifts: incShifts,
    includeAllusions: incAllusions,
    commonSourceIds: commonSources,
    assistantModelVersion: modelVer != null && modelVer.isNotEmpty ? modelVer : null,
  );

  HypothesisBudgetEval? budgetEval;
  final rawGold = (a['gold_keys'] as String?)?.trim() ?? '';
  if (rawGold.isNotEmpty) {
    final keys = {
      for (final token in rawGold.split(RegExp(r'[\n,]')))
        if (token.trim().isNotEmpty) token.trim(),
    };
    if (keys.isNotEmpty) {
      budgetEval = evaluateHypothesesAtBudget(
        report.hypotheses,
        keys,
        budgets: {5, 10, budget}.toList()..sort(),
      );
    }
  }

  final output = switch (format) {
    'markdown' =>
      budgetEval == null
          ? report.toMarkdown()
          : '${report.toMarkdown()}\n${budgetEval.toMarkdown()}',
    'csv' => report.toCsv(),
    _ => null,
  };
  return {
    'format': format,
    ...report.toJson(),
    if (budgetEval != null) 'budget_evaluation': budgetEval.toJson(),
    'output': ?output,
    'sources': [
      for (final p in {...targets, ...references}) _source(p.info),
    ],
  };
}

String _showHypotheses(Json r) {
  if (r['output'] case final String out) return out;
  final lines = <String>[
    'Research Hypotheses [unreviewed — human review required]: '
        '${_list(r, 'hypotheses').length} shown / ${r['total_tests_run']} tested '
        '(${r['fdr_significant_count']} pass BH-FDR α=${r['fdr_alpha']})',
  ];
  if (r['model_assistance'] case final Map<Object?, Object?> ai) {
    lines.add(
      ai['permitted'] == true
          ? '  Model assistance (${ai['model_version']}): permitted — ${ai['disclaimer']}'
          : '  Model assistance (${ai['model_version']}): BLOCKED — ${ai['blocked_reason']}',
    );
  }
  for (final h in _list(r, 'hypotheses').take(10)) {
    final alts = (h['alternative_explanations'] as List?) ?? const [];
    lines.add(
      '  [${h['kind']}] ${h['title']} · ${h['effect_metric']}=${h['effect_size']} · '
      'p=${h['p_value']} · q=${h['fdr_q_value']}${h['passes_fdr'] == true ? '*' : ''} '
      '(alt: ${alts.isNotEmpty ? alts.first : 'none'})',
    );
  }
  if (r['budget_evaluation'] case final Map<Object?, Object?> ev) {
    lines.add(
      '  Unseen-work MAP=${ev['map']} (${(ev['matched_keys'] as List?)?.length ?? 0}/${ev['gold_count']} matched)',
    );
  }
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Unsupervised Topic Modeling — Collapsed Gibbs LDA & NMF (DH-55)
// ---------------------------------------------------------------------------

const _topicModelCommand = Command(
  'topic-model',
  'corpus_topic_model',
  'Fit a deterministic unsupervised topic model (Collapsed Gibbs LDA or Multiplicative-Update '
      'NMF) across installed texts, passages, or fixed-size token chunks with FREX exclusivity '
      'rankings, UMass/NPMI coherence, diachronic topic proportions, top representative passages, '
      'and CSV/JSON/R/Python exports.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param('algorithm', 'Algorithm: lda (default) or nmf', fallback: 'lda'),
    Param('topics', 'Number of topics K (2..50)', type: 'integer', fallback: 5),
    Param('unit', 'Document segmentation unit: auto, pack, passage, or chunk', fallback: 'auto'),
    Param(
      'feature',
      'Feature unit: auto, lemma, word, pos, morph, deprel, bigram, or trigram',
      fallback: 'auto',
    ),
    Param(
      'chunk_tokens',
      'Tokens per chunk when unit=chunk (15..5000)',
      type: 'integer',
      fallback: 120,
    ),
    Param(
      'min_df',
      'Minimum document frequency for vocabulary inclusion',
      type: 'integer',
      fallback: 2,
    ),
    Param('max_df_ratio', 'Maximum document frequency fraction (0.1..1.0)', fallback: '0.85'),
    Param('min_length', 'Minimum character length for lexical terms', type: 'integer', fallback: 3),
    Param('stopwords', 'Remove language-specific default stopwords: yes or no', fallback: 'yes'),
    Param('extra_stopwords', 'Optional comma-separated custom stopwords to exclude'),
    Param(
      'vocabulary_profile',
      'Versioned topic vocabulary profile JSON; overrides preprocessing settings',
      table: true,
    ),
    Param('pos', 'Optional comma-separated UPOS filter (e.g. NOUN,VERB,ADJ)'),
    Param(
      'iterations',
      'Sampling/factorization iterations (10..1000)',
      type: 'integer',
      fallback: 80,
    ),
    Param('seed', 'Deterministic RNG seed', type: 'integer', fallback: 42),
    Param('top_words', 'Top terms per topic (3..50)', type: 'integer', fallback: 10),
    Param('top_docs', 'Representative passages per topic (1..30)', type: 'integer', fallback: 5),
    Param(
      'date_bin',
      'Diachronic bin width in years when texts have dates',
      type: 'integer',
      fallback: 100,
    ),
    Param(
      'format',
      'Output format: text, markdown, topics_csv, docs_csv, r, python, or json',
      fallback: 'text',
    ),
  ],
  _topicModel,
  _showTopicModel,
);

Future<Json> _topicModel(Library library, Json a) async {
  final packList = await _resolveTextPacks(library, a['text'] as String);
  final packMap = {for (final p in packList) p.info.id: p};

  final algStr = (a['algorithm'] as String).trim().toLowerCase();
  final alg = TopicAlgorithm.values.where((v) => v.name == algStr).firstOrNull;
  if (alg == null) {
    throw UserError('Unknown algorithm "$algStr": use lda or nmf');
  }

  final unitStr = (a['unit'] as String).trim().toLowerCase();
  final unit = TopicUnit.values.where((v) => v.name == unitStr).firstOrNull;
  if (unit == null) {
    throw UserError('Unknown unit "$unitStr": use auto, pack, passage, or chunk');
  }

  final featStr = (a['feature'] as String).trim().toLowerCase();
  final feat = FeatureUnit.values.where((v) => v.name == featStr).firstOrNull;
  if (feat == null) {
    throw UserError(
      'Unknown feature "$featStr": use auto, lemma, word, pos, morph, deprel, bigram, or trigram',
    );
  }

  final maxDfRatio = double.tryParse((a['max_df_ratio'] as String).trim());
  if (maxDfRatio == null || maxDfRatio <= 0 || maxDfRatio > 1.0) {
    throw UserError('max_df_ratio must be a number in (0, 1]');
  }

  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {
    'text',
    'markdown',
    'topics_csv',
    'docs_csv',
    'r',
    'python',
    'json',
  }.contains(format)) {
    throw UserError(
      'Unknown format "$format": use text, markdown, topics_csv, docs_csv, r, python, or json',
    );
  }

  final topicCount = (a['topics'] as int).clamp(2, 50);
  final stopwordMode = (a['stopwords'] as String).trim().toLowerCase();
  if (!const {'yes', 'no'}.contains(stopwordMode)) throw UserError('stopwords must be yes or no');
  final removeStopwords = stopwordMode == 'yes';
  final extraStops = _lexicalExcludeTerms({'exclude_terms': a['extra_stopwords']}).toSet();
  final posFilter = [
    for (final p in ((a['pos'] as String?) ?? '').split(','))
      if (p.trim().isNotEmpty) p.trim().toUpperCase(),
  ];

  TopicVocabularyProfile? vocabularyProfile;
  if (a['vocabulary_profile'] case final String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Json) throw const FormatException('Expected profile JSON object');
      vocabularyProfile = TopicVocabularyProfile.fromJson(decoded);
      vocabularyProfile.check(packList.map((p) => p.info.language));
      for (final pack in packList) {
        if (vocabularyProfile.feature == 'lemma' && !pack.hasLayer('lemma~')) {
          throw FormatException('${pack.info.id} lacks the requested lemma layer');
        }
        if (vocabularyProfile.allowedPos.isNotEmpty &&
            pack.layer('pos') == null &&
            pack.layer('upos') == null) {
          throw FormatException('${pack.info.id} lacks the requested POS layer');
        }
      }
    } on FormatException catch (error) {
      throw UserError(error.message);
    }
  }
  final res = fitTopicModel(
    packMap,
    vocabularyProfile: vocabularyProfile,
    algorithm: alg,
    topicCount: topicCount,
    unit: unit,
    feature: feat,
    chunkTokens: (a['chunk_tokens'] as int).clamp(15, 5000),
    minDocFreq: (a['min_df'] as int).clamp(1, 1000),
    maxDocFreqRatio: maxDfRatio,
    minTermLength: (a['min_length'] as int).clamp(1, 20),
    removeStopwords: removeStopwords,
    stopwords: extraStops,
    allowedPos: posFilter,
    iterations: (a['iterations'] as int).clamp(10, 1000),
    seed: a['seed'] as int,
    topWords: (a['top_words'] as int).clamp(3, 50),
    topDocs: (a['top_docs'] as int).clamp(1, 30),
    dateBinWidth: (a['date_bin'] as int).clamp(10, 500),
  );

  final output = switch (format) {
    'markdown' => res.toMarkdown(),
    'topics_csv' => res.topicsToCsv(),
    'docs_csv' => res.documentsToCsv(),
    'r' => res.toRScript(),
    'python' => res.toPythonScript(),
    _ => null,
  };
  return {
    'format': format,
    ...res.toJson(),
    'output': ?output,
    'sources': [for (final p in packList) _source(p.info)],
  };
}

String _showTopicModel(Json r) {
  if (r['output'] case final String out) return out;
  final alg = (r['algorithm'] as String? ?? 'lda').toUpperCase();
  final lines = <String>[
    'Topic Model ($alg, K=${r['topic_count']}, unit=${r['unit']}): '
        '${r['document_count']} docs · ${r['vocabulary_size']} vocab · '
        'NPMI=${r['mean_npmi_coherence']} · UMass=${r['mean_umass_coherence']}',
  ];
  for (final t in _list(r, 'topics')) {
    final share = (((t['corpus_share'] as num?) ?? 0) * 100).toStringAsFixed(1);
    final top = ((t['top_terms'] as List?) ?? const [])
        .take(6)
        .map((e) => (e as Map)['term'])
        .join(', ');
    lines.add('  T${t['topic_id']} ($share%, NPMI=${t['npmi_coherence']}): $top');
  }
  final bins = _list(r, 'diachronic_bins');
  if (bins.isNotEmpty) {
    lines.add(
      '  Diachronic bins: ${bins.length} periods (${bins.first['bin']} .. ${bins.last['bin']})',
    );
  }
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Authorship Verification & Craig's Zeta (DH-56)
// ---------------------------------------------------------------------------

const _authorshipCommand = Command(
  'authorship',
  'corpus_authorship',
  'Stylometric authorship verification and distinctive-vocabulary analysis: Craig’s Zeta '
      '(equal-slice preferred/avoided vocabulary), General Impostors (Koppel & Winter '
      'random-subspace verification with calibrated abstention zone), and multi-MFW Bootstrap '
      'Consensus stylometry.',
  [
    Param('mode', 'Analysis mode: zeta, impostors, or consensus', required: true),
    Param(
      'target',
      'Disputed text ID (for impostors/consensus) or primary corpus text IDs/scope (for zeta)',
      required: true,
    ),
    Param(
      'candidates',
      'Secondary corpus IDs (for zeta), candidate author IDs (for impostors), or '
          'author=id1+id2,author2=id3 / comma-separated IDs (for consensus)',
      required: true,
    ),
    Param(
      'impostors',
      'Optional comma-separated impostor distractor text IDs (for impostors; defaults to all other installed texts)',
    ),
    Param('metric', 'Distance metric: cosine (default), burrows, or minmax', fallback: 'cosine'),
    Param(
      'feature',
      'Feature unit: auto, lemma, word, pos, morph, deprel, bigram, or trigram',
      fallback: 'auto',
    ),
    Param('mfw', 'Most-frequent words for impostors (5..5000)', type: 'integer', fallback: 200),
    Param(
      'mfw_bands',
      'Comma-separated MFW thresholds for consensus mode',
      fallback: '50,100,150,200,300',
    ),
    Param('slice_tokens', 'Tokens per equal slice for zeta mode', type: 'integer', fallback: 200),
    Param(
      'iterations',
      'Random-subspace iterations (impostors) or bootstrap draws per MFW band (consensus)',
      type: 'integer',
      fallback: 80,
    ),
    Param(
      'feature_fraction',
      'Subspace feature fraction for impostors (0.15..1.0)',
      fallback: '0.5',
    ),
    Param('low_threshold', 'Lower abstention threshold for impostors (0..1)', fallback: '0.35'),
    Param('high_threshold', 'Upper abstention threshold for impostors (0..1)', fallback: '0.65'),
    Param('limit', 'Top terms per polarity in zeta mode (1..200)', type: 'integer', fallback: 25),
    Param('seed', 'Deterministic RNG seed', type: 'integer', fallback: 42),
    Param('format', 'Output format: text, markdown, csv, or json', fallback: 'text'),
  ],
  _authorship,
  _showAuthorship,
);

AuthorshipMetric _parseAuthorshipMetric(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'cosine':
    case 'cosinedelta':
    case 'wurzburg':
      return AuthorshipMetric.cosineDelta;
    case 'burrows':
    case 'burrowsdelta':
    case 'classic':
      return AuthorshipMetric.burrowsDelta;
    case 'minmax':
    case 'ruzicka':
      return AuthorshipMetric.minmax;
    default:
      throw UserError('Unknown metric "$raw": use cosine, burrows, or minmax');
  }
}

Future<Json> _authorship(Library library, Json a) async {
  final mode = (a['mode'] as String).trim().toLowerCase();
  if (!const {'zeta', 'impostors', 'consensus'}.contains(mode)) {
    throw UserError('Unknown mode "$mode": use zeta, impostors, or consensus');
  }
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'csv', 'json'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, markdown, csv, or json');
  }
  final featStr = (a['feature'] as String).trim().toLowerCase();
  final feat = FeatureUnit.values.where((v) => v.name == featStr).firstOrNull;
  if (feat == null) {
    throw UserError(
      'Unknown feature "$featStr": use auto, lemma, word, pos, morph, deprel, bigram, or trigram',
    );
  }
  final metric = _parseAuthorshipMetric(a['metric'] as String);
  final seed = a['seed'] as int;

  if (mode == 'zeta') {
    final primaryList = await _resolveTextPacks(library, a['target'] as String);
    final secondaryList = await _resolveTextPacks(library, a['candidates'] as String);
    final res = computeCraigsZeta(
      primaryPacks: {for (final p in primaryList) p.info.id: p},
      secondaryPacks: {for (final p in secondaryList) p.info.id: p},
      primaryLabel: a['target'] as String,
      secondaryLabel: a['candidates'] as String,
      feature: feat,
      sliceTokens: (a['slice_tokens'] as int).clamp(10, 50000),
      limit: (a['limit'] as int).clamp(1, 200),
    );
    final output = switch (format) {
      'markdown' => res.toMarkdown(),
      'csv' => res.toCsv(),
      _ => null,
    };
    return {
      'mode': 'zeta',
      'format': format,
      ...res.toJson(),
      'output': ?output,
      'sources': [
        for (final p in {...primaryList, ...secondaryList}) _source(p.info),
      ],
    };
  }

  // Disputed text (single pack).
  final targetList = await _resolveTextPacks(library, a['target'] as String);
  if (targetList.length != 1) {
    throw UserError('For "$mode" mode, target must resolve to exactly one disputed text.');
  }
  final disputed = targetList.first;

  if (mode == 'impostors') {
    final candList = await _resolveTextPacks(library, a['candidates'] as String);
    final candMap = {
      for (final p in candList)
        if (p.info.id != disputed.info.id) p.info.id: p,
    };
    if (candMap.isEmpty) {
      throw UserError('At least one candidate text distinct from target is required.');
    }

    final rawImpostors = (a['impostors'] as String?)?.trim() ?? '';
    final List<Pack> impList = rawImpostors.isNotEmpty
        ? await _resolveTextPacks(library, rawImpostors)
        : await _resolveTextPacks(library, 'all');
    final impMap = {
      for (final p in impList)
        if (p.info.id != disputed.info.id && !candMap.containsKey(p.info.id)) p.info.id: p,
    };
    if (impMap.isEmpty) {
      throw UserError(
        'No impostor distractor texts available; install additional texts or pass --impostors=<ids>.',
      );
    }

    final featFrac = double.tryParse((a['feature_fraction'] as String).trim());
    final lowTh = double.tryParse((a['low_threshold'] as String).trim());
    final highTh = double.tryParse((a['high_threshold'] as String).trim());
    if (featFrac == null || featFrac < 0.15 || featFrac > 1.0) {
      throw UserError('feature_fraction must be between 0.15 and 1.0');
    }
    if (lowTh == null || highTh == null || lowTh < 0 || highTh > 1 || lowTh > highTh) {
      throw UserError('low_threshold and high_threshold must satisfy 0 <= low <= high <= 1');
    }

    final res = verifyAuthorshipImpostors(
      disputedId: disputed.info.id,
      disputedPack: disputed,
      candidatePacks: candMap,
      impostorPacks: impMap,
      metric: metric,
      feature: feat,
      mfw: (a['mfw'] as int).clamp(5, 5000),
      iterations: (a['iterations'] as int).clamp(10, 1000),
      featureFraction: featFrac,
      lowThreshold: lowTh,
      highThreshold: highTh,
      seed: seed,
    );
    final output = switch (format) {
      'markdown' => res.toMarkdown(),
      'csv' => res.toCsv(),
      _ => null,
    };
    return {
      'mode': 'impostors',
      'format': format,
      ...res.toJson(),
      'output': ?output,
      'sources': [
        _source(disputed.info),
        for (final p in candMap.values) _source(p.info),
        for (final p in impMap.values) _source(p.info),
      ],
    };
  }

  // Consensus mode: parse "author=id1+id2,author2=id3" OR plain comma-separated IDs.
  final rawCands = (a['candidates'] as String).trim();
  final grouped = <String, Map<String, Pack>>{};
  final allPacks = <Pack>[disputed];
  if (rawCands.contains('=')) {
    for (final segment in rawCands.split(',')) {
      final s = segment.trim();
      if (s.isEmpty) continue;
      final eq = s.indexOf('=');
      if (eq <= 0 || eq == s.length - 1) {
        throw UserError('Invalid candidate group "$s": use Author=id1+id2');
      }
      final authorName = s.substring(0, eq).trim();
      final idList = s.substring(eq + 1).split('+').map((e) => e.trim()).where((e) => e.isNotEmpty);
      final map = grouped.putIfAbsent(authorName, () => {});
      for (final id in idList) {
        if (id == disputed.info.id) continue;
        final pack = await library.open(id);
        map[pack.info.id] = pack;
        allPacks.add(pack);
      }
    }
  } else {
    final candList = await _resolveTextPacks(library, rawCands);
    for (final p in candList) {
      if (p.info.id == disputed.info.id) continue;
      final key = (p.info.author != null && p.info.author!.trim().isNotEmpty)
          ? p.info.author!.trim()
          : p.info.id;
      grouped.putIfAbsent(key, () => {})[p.info.id] = p;
      allPacks.add(p);
    }
  }
  grouped.removeWhere((_, v) => v.isEmpty);
  if (grouped.length < 2) {
    throw UserError(
      'Consensus mode requires at least 2 distinct candidate authors (use AuthorA=id1+id2,AuthorB=id3).',
    );
  }

  final bands = <int>[];
  for (final part in (a['mfw_bands'] as String).split(',')) {
    final n = int.tryParse(part.trim());
    if (n != null && n >= 5) bands.add(n);
  }
  final res = bootstrapConsensusStylometry(
    disputedId: disputed.info.id,
    disputedPack: disputed,
    candidateAuthors: grouped,
    metric: metric,
    feature: feat,
    mfwBands: bands.isEmpty ? const [50, 100, 150, 200, 300] : bands,
    bootstrapSamples: (a['iterations'] as int).clamp(5, 500),
    seed: seed,
  );
  final output = switch (format) {
    'markdown' => res.toMarkdown(),
    'csv' => res.toCsv(),
    _ => null,
  };
  return {
    'mode': 'consensus',
    'format': format,
    ...res.toJson(),
    'output': ?output,
    'sources': [for (final p in allPacks) _source(p.info)],
  };
}

String _showAuthorship(Json r) {
  if (r['output'] case final String out) return out;
  final mode = r['mode'] as String? ?? 'impostors';
  if (mode == 'zeta') {
    final pref = _list(
      r,
      'preferred',
    ).take(8).map((e) => '${e['term']} (+${e['zeta']})').join(', ');
    final avoid = _list(r, 'avoided').take(8).map((e) => '${e['term']} (${e['zeta']})').join(', ');
    return [
      'Craig’s Zeta (${r['primary_label']} vs. ${r['secondary_label']}, slice=${r['slice_tokens']} tokens): '
          '${r['primary_slices']} vs. ${r['secondary_slices']} slices',
      '  Preferred: $pref',
      '  Avoided:   $avoid',
    ].join('\n');
  }
  if (mode == 'impostors') {
    final lines = <String>[
      'General Impostors (${r['disputed_id']} vs. ${(r['candidate_ids'] as List?)?.join(', ')}): '
          'score=${r['score']} (${r['candidate_wins']}/${r['iterations']}) · verdict=${r['verdict']}',
    ];
    for (final imp in _list(r, 'top_matching_impostors').take(4)) {
      lines.add('  Competing impostor: ${imp['id']} (${imp['wins']} wins)');
    }
    return lines.join('\n');
  }
  final lines = <String>[
    'Bootstrap Consensus (${r['disputed_id']}, stable=${r['stable_across_bands']}):',
  ];
  for (final c in _list(r, 'candidates')) {
    lines.add(
      '  ${c['author']}: ${c['support_percent']}% (${c['wins']}/${c['total_trials']}, mean dist=${c['mean_distance']})',
    );
  }
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// Morphosyntactic & Dependency Grammar Profiler (DH-57)
// ---------------------------------------------------------------------------

const _grammarProfileCommand = Command(
  'grammar-profile',
  'corpus_grammar_profile',
  'Profile corpus-wide UPOS & morphological feature distributions, morphological entropy, '
      'Mean/Normalized Dependency Distance (MDD/NDD), tree depth, head-initial/final branching, '
      'subordination & non-projectivity ratios, verb valency frames, and optional comparative '
      'syntactic keyness (G² / Log Ratio) with explicit annotation-coverage disclosure.',
  [
    Param('text', 'Comma-separated installed text IDs, all, or scope:<name>', required: true),
    Param(
      'reference',
      'Optional reference corpus text ID(s), all, or scope:<name> for comparative syntactic keyness',
    ),
    Param('verb', 'Optional verb lemma filter for extracted valency frames'),
    Param(
      'include_punct',
      'Include punctuation arcs in dependency distance metrics: no (default) or yes',
      fallback: 'no',
    ),
    Param(
      'max_frames',
      'Maximum verb valency frames to return (1..100)',
      type: 'integer',
      fallback: 20,
    ),
    Param(
      'max_contrasts',
      'Maximum comparative keyness contrasts (1..200)',
      type: 'integer',
      fallback: 25,
    ),
    Param('format', 'Output format: text, markdown, csv, r, python, or json', fallback: 'text'),
  ],
  _grammarProfile,
  _showGrammarProfile,
);

Future<Json> _grammarProfile(Library library, Json a) async {
  final targets = await _resolveTextPacks(library, a['text'] as String);
  final refSpec = (a['reference'] as String?)?.trim() ?? '';
  final refs = refSpec.isNotEmpty ? await _resolveTextPacks(library, refSpec) : const <Pack>[];

  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'csv', 'r', 'python', 'json'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, markdown, csv, r, python, or json');
  }
  final includePunct = (a['include_punct'] as String).trim().toLowerCase() == 'yes';
  final verb = (a['verb'] as String?)?.trim();

  final res = profileCorpusGrammar(
    targets,
    referencePacks: refs,
    verbFilter: verb != null && verb.isNotEmpty ? verb : null,
    includePunctInSyntax: includePunct,
    maxValencyFrames: (a['max_frames'] as int).clamp(1, 100),
    maxContrasts: (a['max_contrasts'] as int).clamp(1, 200),
  );

  final output = switch (format) {
    'markdown' => res.toMarkdown(),
    'csv' => res.toCsv(),
    'r' => res.toRScript(),
    'python' => res.toPythonScript(),
    _ => null,
  };
  return {
    'format': format,
    ...res.toJson(),
    'output': ?output,
    'sources': [
      for (final p in {...targets, ...refs}) _source(p.info),
    ],
  };
}

String _showGrammarProfile(Json r) {
  if (r['output'] case final String out) return out;
  final cov = (r['coverage'] as Map<Object?, Object?>?) ?? const {};
  final posPct = (((cov['pos_coverage'] as num?) ?? 0) * 100).toStringAsFixed(1);
  final morphPct = (((cov['morph_coverage'] as num?) ?? 0) * 100).toStringAsFixed(1);
  final synPct = (((cov['syntax_coverage'] as num?) ?? 0) * 100).toStringAsFixed(1);
  final lines = <String>[
    'Grammar Profile (${(r['pack_ids'] as List?)?.join(', ')}): '
        '${cov['total_tokens']} tokens · POS $posPct% · Morph $morphPct% · Syntax $synPct%',
  ];
  if (r['upos_entropy_bits'] != null || r['morph_bundle_entropy_bits'] != null) {
    lines.add(
      '  Complexity: H(UPOS)=${r['upos_entropy_bits'] ?? 'n/a'} bits · '
      'H(Morph)=${r['morph_bundle_entropy_bits'] ?? 'n/a'} bits · '
      'Passive=${r['passive_voice_ratio'] ?? 'n/a'} · Noun/Verb=${r['noun_to_verb_ratio'] ?? 'n/a'}',
    );
  }
  if (r['syntax'] case final Map<Object?, Object?> syn) {
    lines.add(
      '  Syntax (${syn['sentence_count']} sents): MDD=${syn['mdd']} · NDD=${syn['ndd']} · '
      'Depth=${syn['mean_tree_depth']}/${syn['max_tree_depth']} · '
      'Head-Init=${syn['head_initial_ratio']} · Subord=${syn['subordination_ratio']}',
    );
  }
  for (final f in _list(r, 'valency_frames').take(6)) {
    lines.add('  Valency [${f['frame']}]: ${f['count']} (${f['percent_of_verbs']}%)');
  }
  for (final c in _list(r, 'contrasts').take(6)) {
    lines.add(
      '  Contrast [${c['channel']}:${c['feature']}]: G²=${c['log_likelihood']}, LogRatio=${c['log_ratio']}',
    );
  }
  for (final w in (r['warnings'] as List?) ?? const []) {
    lines.add('  Note: $w');
  }
  return lines.join('\n');
}
