part of '../commands.dart';

const _intertextCommands = <Command>[
  _semiticCognatesCommand,
  _intertextDiscoverCommand,
  _intertextGraphCommand,
];

const _semiticCognatesCommand = Command(
  'semitic-cognates',
  'semitic_cognates',
  'Layer 2 comparative Semitic root & cognate aligner across Arabic (ar), Hebrew (hbo), '
      'Aramaic (arc), Syriac (syr), and Geʿez (gez). Applies regular Semitic sound-shift '
      'skeletons and a curated theological/liturgical cognate lexicon with anti-parallelomania '
      'rarity scoring.',
  [
    Param('text_a', 'First passage or word list (e.g. Arabic Quran verse)', required: true),
    Param('lang_a', 'Language of text_a: ar, hbo, arc, syr, or gez', fallback: 'ar'),
    Param(
      'text_b',
      'Second passage or word list (e.g. Hebrew, Syriac, or Geʿez text)',
      required: true,
    ),
    Param('lang_b', 'Language of text_b: ar, hbo, arc, syr, or gez', fallback: 'hbo'),
    Param('lexicon', 'yes: also list the full curated Semitic cognate lexicon', fallback: 'no'),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runSemiticCognates,
  _showSemiticCognates,
);

const _intertextDiscoverCommand = Command(
  'intertext-discover',
  'intertext_discover',
  'Layer 1+2 cross-lingual non-verbatim candidate discovery across installed packs using '
      'distinctive translation-pivot IDF weighting (suppressing ubiquitous monotheistic tropes), '
      'structured narrative motif extraction, and Semitic cognate clustering. Combine with '
      '`folio meaning` / CrispEmbed for dense multilingual embeddings (BGE-M3 / E5).',
  [
    Param(
      'query',
      'Passage text or motif query (any language; or omit when using text + ref)',
      fallback: '',
    ),
    Param('text', 'Optional source pack ID to read the query passage from', fallback: ''),
    Param('ref', 'Optional source passage ref when `text` is given', fallback: ''),
    Param('language', 'Language of query text (e.g. ar, en, de, fr, hbo, syr)', fallback: 'en'),
    Param(
      'targets',
      'Optional comma-separated target pack IDs (defaults to all available packs)',
      fallback: '',
    ),
    Param(
      'semantic',
      'yes: fuse dense MeaningIndex / CrispEmbed cosine hits (multilingual-e5 / BGE-M3) when available',
      fallback: 'no',
    ),
    Param(
      'model',
      'Optional MeaningSearchModel ID (e.g. "meaning", "meaning-large", "meaning-hebrew")',
      fallback: '',
    ),
    Param('limit', 'Maximum candidate parallels to return', type: 'integer', fallback: 10),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runIntertextDiscover,
  _showIntertextDiscover,
);

const _intertextGraphCommand = Command(
  'intertext-graph',
  'intertext_graph',
  'Layer 4 typed cross-tradition intertextual knowledge graph (Hebrew Bible, Apocrypha, '
      'Rabbinic, Syriac, Patristics, Quran, Tafsīr). Queries canonical or imported graphs '
      '(Corpus Coranicum TUK TEI, Sefaria links CSV/JSON, BIBLINDEX CSV), traces multi-hop '
      'reception chains, runs all 3 methodological guardrails (parallelomania, orality, '
      'anachronism), and exports Markdown, RDF/Turtle, TEI <linkGrp>, GraphML, DOT, or JSON.',
  [
    Param(
      'ref',
      'Optional Quran verse filter (e.g. "112:1", "18:10", "5:32", "37:102")',
      fallback: '',
    ),
    Param('tuk', 'Optional Corpus Coranicum TUK TEI-XML content or @path to merge', table: true),
    Param('sefaria', 'Optional Sefaria links CSV/JSON content or @path to merge', table: true),
    Param('biblindex', 'Optional BIBLINDEX CSV/TSV content or @path to merge', table: true),
    Param(
      'chains',
      'yes: trace multi-hop reception chains (e.g. Bible → Rabbinic/Syriac → Quran → Tafsīr)',
      fallback: 'yes',
    ),
    Param(
      'corpora',
      'yes: include the open cross-tradition corpus registry with two-tier licence status',
      fallback: 'no',
    ),
    Param(
      'format',
      'Output format: text, markdown, turtle, tei, graphml, dot, or json',
      fallback: 'text',
    ),
  ],
  _runIntertextGraph,
  _showIntertextGraph,
);

Future<Json> _runSemiticCognates(Library library, Json a) async {
  final textA = (a['text_a'] as String).trim();
  final textB = (a['text_b'] as String).trim();
  final langA = SemiticLanguage.parse(a['lang_a'] as String? ?? 'ar');
  final langB = SemiticLanguage.parse(a['lang_b'] as String? ?? 'hbo');
  if (langA == null) {
    throw UserError(
      'Unsupported Semitic language "${a['lang_a']}". Use ar, hbo, arc, syr, or gez.',
    );
  }
  if (langB == null) {
    throw UserError(
      'Unsupported Semitic language "${a['lang_b']}". Use ar, hbo, arc, syr, or gez.',
    );
  }

  final analysis = alignSemiticCognates(textA, langA, textB, langB);
  final showLex = _qYes(a['lexicon']);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  return {
    'format': format,
    ...analysis.toJson(),
    if (showLex) 'lexicon': [for (final e in semiticCognateLexicon) e.toJson()],
  };
}

String _showSemiticCognates(Json j) {
  final format = j['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(j);
  final matches = _list(j, 'matches');
  final lines = <String>[
    format == 'markdown'
        ? '# Semitic Cognate Alignment (${j['languageA']} ↔ ${j['languageB']})'
        : 'Semitic Cognate Alignment (${j['languageA']} ↔ ${j['languageB']})',
    'Distinctive matches: ${j['distinctiveCount']} · Common tropes: ${j['commonTropeCount']} · '
        'Score: ${j['distinctiveScore']} · Parallelomania risk: ${j['parallelomaniaRisk']}',
    'Guardrail: ${j['caution']}',
  ];
  if (matches.isNotEmpty) {
    lines.add('');
    if (format == 'markdown') {
      lines.add(
        '| ${j['languageA']} | ${j['languageB']} | Skeleton | Kind | Rarity | Gloss / Note |',
      );
      lines.add('| --- | --- | --- | --- | ---: | --- |');
      for (final m in matches) {
        final note =
            m['gloss'] ?? (m['isCommonTrope'] == true ? 'common trope' : 'phonological match');
        lines.add(
          '| ${m['wordA']} | ${m['wordB']} | `${m['skeleton']}` | ${m['matchKind']} | ${m['rarityWeight']} | $note |',
        );
      }
    } else {
      for (final m in matches) {
        final gloss = m['gloss'] == null ? '' : ' — ${m['gloss']}';
        final trope = m['isCommonTrope'] == true ? ' [common trope]' : '';
        lines.add(
          '  ${m['wordA']} ↔ ${m['wordB']} [${m['skeleton']}, ${m['matchKind']}, rarity=${m['rarityWeight']}]$gloss$trope',
        );
      }
    }
  }
  return lines.join('\n');
}

Future<Json> _runIntertextDiscover(Library library, Json a) async {
  var query = (a['query'] as String? ?? '').trim();
  final srcPackId = (a['text'] as String? ?? '').trim();
  final srcRef = (a['ref'] as String? ?? '').trim();
  var lang = (a['language'] as String? ?? 'en').trim();
  final targetsRaw = (a['targets'] as String? ?? '').trim();
  final useSemantic = _qYes(a['semantic']);
  final modelId = (a['model'] as String? ?? '').trim();
  final limit = (a['limit'] as int? ?? 10).clamp(1, 50);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  final forStore = storeBuild || isMcpStoreMode();
  final allowed = library.packs
      .where((p) => p.licence.availableInCorpus(forStore: forStore))
      .toList();

  if (query.isEmpty && srcPackId.isNotEmpty && srcRef.isNotEmpty) {
    final src = await library.open(srcPackId);
    if (forStore && !src.info.licence.availableInCorpus(forStore: true)) {
      throw UserError('Edition "$srcPackId" is not permitted in store/MCP scope.');
    }
    final hits = src.resolve(srcRef);
    query = [for (final i in hits) src.passageText(i)].join(' ').trim();
    if (lang == 'en' && src.info.language.isNotEmpty) lang = src.info.language;
  }
  if (query.isEmpty) {
    throw UserError('Provide either "query" text or "text" + "ref" of an installed passage.');
  }

  final wantedIds = targetsRaw.isEmpty
      ? null
      : targetsRaw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();

  final targetPacks = <Pack>[];
  for (final info in allowed) {
    if (info.id == srcPackId) continue;
    if (wantedIds != null && !wantedIds.contains(info.id)) continue;
    targetPacks.add(await library.open(info.id));
  }

  final motifs = extractNarrativeMotifs(query);
  final candidates = discoverCrossTraditionCandidates(
    queryText: query,
    queryLanguage: lang,
    targetPacks: targetPacks,
    limit: limit,
  );

  // Optional Layer 1 dense semantic retrieval fusion via MeaningLibrary / CrispEmbed.
  final denseHits = <Json>[];
  String semanticStatus = 'disabled (pass semantic=yes to fuse MeaningIndex / CrispEmbed vectors)';
  if (useSemantic) {
    if (library is! MeaningLibrary) {
      semanticStatus = 'unavailable (library does not expose MeaningLibrary / CrispEmbed models)';
    } else {
      final what = Meaning.words(query);
      var indexedPacks = 0;
      // Use one query vector and a common encoder so cosine ranks are comparable.
      final models = modelId.isEmpty
          ? meaningModels.where((m) => m.languages.isEmpty)
          : [meaningModel(modelId)];
      for (final model in models) {
        if (!library.installedModels.contains(model.id) || !model.fits(lang)) continue;
        for (final pack in targetPacks) {
          if (!model.fits(pack.info.language)) continue;
          final idx = await openMeaning(library, pack, model: model.id);
          if (idx == null || !idx.complete) continue;
          final dir = await what.direction(library, idx.model);
          if (dir.any((x) => !x.isFinite) || !dir.any((x) => x != 0)) continue;
          indexedPacks++;
          final hits = idx.nearest(dir, limit: limit);
          for (final h in hits) {
            if (!h.score.isFinite) continue;
            denseHits.add({
              'targetPackId': pack.info.id,
              'targetRef': pack.refs[h.passage],
              'denseCosine': h.score,
              'text': pack.text(h.start, h.end).trim(),
              'model': idx.model,
            });
          }
        }
        if (indexedPacks > 0) break;
      }
      denseHits.sort((x, y) => (y['denseCosine']! as num).compareTo(x['denseCosine']! as num));
      semanticStatus = indexedPacks > 0
          ? 'fused $indexedPacks MeaningIndex pack(s) (${denseHits.length} dense candidates)'
          : 'no complete compatible indexes with an installed encoder';
    }
  }

  final fused = fuseIntertextRanks(
    candidates.map((c) => (c.targetPackId, c.targetRef)),
    denseHits.take(limit).map((h) => (h['targetPackId'] as String, h['targetRef'] as String)),
  );
  return {
    'format': format,
    'queryLanguage': lang,
    'searchedPacks': [for (final p in targetPacks) p.info.id],
    'extractedMotifs': [
      for (final h in motifs) {...h.motif.toJson(), 'matchedKeywords': h.matchedKeywords},
    ],
    'candidateCount': candidates.length,
    'candidates': [for (final c in candidates) c.toJson()],
    'semanticStatus': semanticStatus,
    if (denseHits.isNotEmpty)
      'fusedCandidates': [
        for (final h in fused.take(limit))
          {'targetPackId': h.key.$1, 'targetRef': h.key.$2, 'reciprocalRankScore': h.score},
      ],
    if (denseHits.isNotEmpty) 'denseCandidates': denseHits.take(limit).toList(),
    'denseEmbeddingNote':
        'Layer 1 symbolic motif + distinctive translation-pivot IDF + Layer 2 Semitic cognates. '
        'Pass semantic=yes to fuse MeaningIndex / CrispEmbed dense vectors (multilingual-e5 / BGE-M3).',
    'methodologicalDisclaimer':
        'Computational similarity measures textual proximity only, never historical dependence. '
        'Always verify dating strata, orality, and motif rarity.',
  };
}

String _showIntertextDiscover(Json j) {
  final format = j['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(j);
  final motifs = _list(j, 'extractedMotifs');
  final cands = _list(j, 'candidates');
  final lines = <String>[
    format == 'markdown'
        ? '# Cross-Tradition Intertext Discovery'
        : 'Cross-Tradition Intertext Discovery',
    'Searched packs: ${(j['searchedPacks'] as List).length} · Extracted motifs: ${motifs.length} · Candidates: ${cands.length}',
    'Guardrail: ${j['methodologicalDisclaimer']}',
  ];
  if (j['fusedCandidates'] != null) {
    lines.add('Combined ranking (reciprocal rank fusion, k=20)');
    for (final h in _list(j, 'fusedCandidates')) {
      lines.add("  ${h['targetPackId']} ${h['targetRef']} (${h['reciprocalRankScore']})");
    }
  } else if (!(j['semanticStatus'] as String).startsWith('disabled')) {
    lines.add('${j['semanticStatus']}');
  }
  if (motifs.isNotEmpty) {
    lines.add('');
    lines.add(
      format == 'markdown' ? '## Extracted Distinctive Motifs' : 'Extracted Distinctive Motifs:',
    );
    for (final m in motifs) {
      lines.add(
        '  - ${m['title']} (rarity=${m['rarityWeight']}, cues=${(m['matchedKeywords'] as List).join(', ')})',
      );
    }
  }
  if (cands.isNotEmpty) {
    lines.add('');
    lines.add(format == 'markdown' ? '## Candidate Parallels' : 'Candidate Parallels:');
    for (final c in cands) {
      lines.add(
        '  [${c['score']}] ${c['targetPackId']} ${c['targetRef']} '
        '(parallelomania=${c['parallelomaniaRisk']})',
      );
      if ((c['sharedMotifs'] as List).isNotEmpty) {
        lines.add('    Motifs: ${(c['sharedMotifs'] as List).join('; ')}');
      }
      if ((c['sharedDistinctiveTerms'] as List).isNotEmpty) {
        lines.add('    Distinctive terms: ${(c['sharedDistinctiveTerms'] as List).join(', ')}');
      }
      final snippet = '${c['targetText']}';
      lines.add('    ${snippet.length > 160 ? '${snippet.substring(0, 160)}…' : snippet}');
    }
  }
  return lines.join('\n');
}

Future<Json> _runIntertextGraph(Library library, Json a) async {
  final ref = (a['ref'] as String? ?? '').trim();
  final tukXml = (a['tuk'] as String?)?.trim();
  final sefariaRaw = (a['sefaria'] as String?)?.trim();
  final biblindexRaw = (a['biblindex'] as String?)?.trim();
  final showChains = _qYes(a['chains']);
  final showCorpora = _qYes(a['corpora']);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  var graph = canonicalCrossTraditionGraph;
  final importedSources = <String>[];

  if (tukXml != null && tukXml.isNotEmpty) {
    final entry = parseCorpusCoranicumTukTei(tukXml);
    graph = graph.merge(entry.toIntertextGraph());
    importedSources.add('tuk:${entry.tukId}');
  }
  if (sefariaRaw != null && sefariaRaw.isNotEmpty) {
    graph = graph.merge(parseSefariaLinks(sefariaRaw));
    importedSources.add('sefaria-links');
  }
  if (biblindexRaw != null && biblindexRaw.isNotEmpty) {
    graph = graph.merge(parseBiblindexCsv(biblindexRaw));
    importedSources.add('biblindex');
  }

  final active = ref.isEmpty ? graph : graph.subgraphForQuran(ref, hops: 2);
  final chains = showChains ? active.traceReceptionChains(maxDepth: 4) : const <ReceptionChain>[];

  final out = <String, Object?>{
    'format': format,
    if (ref.isNotEmpty) 'ref': ref,
    if (importedSources.isNotEmpty) 'importedSources': importedSources,
    ...active.toJson(),
    if (showChains) 'chains': [for (final c in chains) c.toJson()],
    if (showCorpora) 'corpusStack': [for (final c in crossTraditionCorpusRegistry) c.toJson()],
  };
  if (format == 'turtle') out['turtle'] = active.toTurtleRdf();
  if (format == 'tei') out['tei'] = active.toTeiLinkGrp();
  if (format == 'graphml') out['graphml'] = active.toGraphMl();
  if (format == 'dot') out['dot'] = active.toDot();
  if (format == 'markdown') out['markdown'] = active.toMarkdown();
  return out;
}

String _showIntertextGraph(Json j) {
  final format = j['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(j);
  if (format == 'turtle') return '${j['turtle'] ?? ''}';
  if (format == 'tei') return '${j['tei'] ?? ''}';
  if (format == 'graphml') return '${j['graphml'] ?? ''}';
  if (format == 'dot') return '${j['dot'] ?? ''}';
  if (format == 'markdown') return '${j['markdown'] ?? ''}';

  final nodes = _list(j, 'nodes');
  final edges = _list(j, 'edges');
  final chains = _list(j, 'chains');
  final guardrails = _list(j, 'guardrails');
  final lines = <String>[
    'Cross-Tradition Intertextual Graph'
        '${j['ref'] == null ? '' : ' · Q ${j['ref']}'}',
    'Nodes: ${nodes.length} · Typed edges: ${edges.length} · Guardrail findings: ${guardrails.length}',
    '',
    'Typed Edges:',
    for (final e in edges)
      '  ${e['sourceId']} --[${e['kind']}, rarity=${e['rarityScore']}]--> ${e['targetId']}: ${e['motif']}',
  ];
  if (chains.isNotEmpty) {
    lines.add('');
    lines.add('Multi-Hop Reception Chains (${chains.length}):');
    for (final c in chains) {
      lines.add('  ${(c['nodeIds'] as List).join(' → ')}');
    }
  }
  if (guardrails.isNotEmpty) {
    lines.add('');
    lines.add('Methodological Guardrails:');
    for (final g in guardrails) {
      lines.add('  [${g['severity']} · ${g['kind']}] (${g['edgeId']}): ${g['message']}');
    }
  }
  return lines.join('\n');
}
