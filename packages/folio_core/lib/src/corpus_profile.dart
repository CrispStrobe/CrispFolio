import 'corpus_graph.dart';
import 'graph_query.dart';
import 'pack.dart';

/// Empirical summary of one node type (`otype`) in a [CorpusGraph].
class NodeTypeProfile {
  const NodeTypeProfile({
    required this.type,
    required this.count,
    required this.minSlots,
    required this.medianSlots,
    required this.maxSlots,
    required this.discontinuousCount,
    required this.samples,
  });

  final String type;
  final int count;
  final int minSlots;
  final int medianSlots;
  final int maxSlots;
  final int discontinuousCount;
  final List<Map<String, Object?>> samples;

  Map<String, Object?> toJson() => {
    'type': type,
    'count': count,
    'minSlots': minSlots,
    'medianSlots': medianSlots,
    'maxSlots': maxSlots,
    'discontinuousCount': discontinuousCount,
    'samples': samples,
  };
}

/// Empirical nesting/overlap relationship between two non-slot node types.
class HierarchyPairProfile {
  const HierarchyPairProfile({
    required this.typeA,
    required this.typeB,
    required this.relation,
    required this.nestedAB,
    required this.nestedBA,
    required this.crossingCount,
  });

  final String typeA;
  final String typeB;

  /// One of `'nests'`, `'nested_in'`, `'overlaps_crossing'`, `'identical'`, `'disjoint'`.
  final String relation;
  final int nestedAB;
  final int nestedBA;
  final int crossingCount;

  Map<String, Object?> toJson() => {
    'typeA': typeA,
    'typeB': typeB,
    'relation': relation,
    'nestedAB': nestedAB,
    'nestedBA': nestedBA,
    'crossingCount': crossingCount,
  };
}

/// Empirical distribution summary for one token, node, or edge feature.
class FeatureProfile {
  const FeatureProfile({
    required this.name,
    required this.kind,
    required this.valueType,
    required this.populatedCount,
    required this.coverage,
    required this.distinctCount,
    required this.topValues,
    required this.rareExamples,
    this.description = '',
    this.source = '',
  });

  final String name;

  /// `'token_layer'`, `'node_feature'`, or `'edge_feature'`.
  final String kind;
  final String valueType;
  final int populatedCount;
  final double coverage;
  final int distinctCount;
  final List<({String value, int count, String? gloss})> topValues;
  final List<String> rareExamples;
  final String description;
  final String source;

  Map<String, Object?> toJson() => {
    'name': name,
    'kind': kind,
    'valueType': valueType,
    'populatedCount': populatedCount,
    'coverage': double.parse(coverage.toStringAsFixed(4)),
    'distinctCount': distinctCount,
    if (description.isNotEmpty) 'description': description,
    if (source.isNotEmpty) 'source': source,
    'topValues': [
      for (final v in topValues)
        {'value': v.value, 'count': v.count, if (v.gloss != null) 'gloss': v.gloss},
    ],
    if (rareExamples.isNotEmpty) 'rareExamples': rareExamples,
  };
}

/// Verified executable structural query recipe with measured hit count.
class VerifiedQueryRecipe {
  const VerifiedQueryRecipe({
    required this.title,
    required this.query,
    required this.verified,
    required this.provenance,
    this.hitCount,
    this.sampleRef,
    this.error,
  });

  final String title;
  final String query;
  final bool verified;

  /// `'measured'` for deterministic profiler recipes, `'ai-generated / unreviewed'`
  /// for LLM-proposed recipes verified via [GraphQuery].
  final String provenance;
  final int? hitCount;
  final String? sampleRef;
  final String? error;

  Map<String, Object?> toJson() => {
    'title': title,
    'query': query,
    'verified': verified,
    'provenance': provenance,
    if (hitCount != null) 'hitCount': hitCount,
    if (sampleRef != null) 'sampleRef': sampleRef,
    if (error != null) 'error': error,
  };
}

/// Deterministic, zero-LLM corpus schema & feature profile (`GRAPH-06`, offline
/// Doc4CF foundation).
class CorpusProfile {
  const CorpusProfile({
    required this.info,
    required this.isNativeGraph,
    required this.slotType,
    required this.slotCount,
    required this.nodeCount,
    required this.passageCount,
    required this.nodeTypes,
    required this.hierarchy,
    required this.features,
    required this.edges,
    required this.recipes,
    required this.config,
    required this.overlays,
  });

  final PackInfo info;
  final bool isNativeGraph;
  final String slotType;
  final int slotCount;
  final int nodeCount;
  final int passageCount;
  final List<NodeTypeProfile> nodeTypes;
  final List<HierarchyPairProfile> hierarchy;
  final List<FeatureProfile> features;
  final List<FeatureProfile> edges;
  final List<VerifiedQueryRecipe> recipes;
  final Map<String, String> config;
  final List<PackInfo> overlays;

  /// Computes a complete deterministic profile directly from [pack] (and any
  /// attached [overlays]) without network or LLM calls.
  factory CorpusProfile.of(
    Pack pack, {
    List<GraphOverlay> overlays = const [],
    int topValues = 15,
    int sampleNodes = 3,
  }) {
    final g = CorpusGraph.of(pack, overlays: overlays);

    // 1. Node-type inventory and slot span statistics.
    final typeProfiles = <NodeTypeProfile>[];
    for (final t in g.nodeTypes) {
      final count = g.nodeCountOfType(t);
      if (count == 0) continue;
      if (t == g.slotType) {
        final samples = <Map<String, Object?>>[];
        for (var s = 0; s < count && samples.length < sampleNodes; s++) {
          samples.add({
            'id': s,
            'ref': g.passageRefOf(s),
            'text': g.textOf(s),
            'features': g.nodeFeaturesOf(s),
          });
        }
        typeProfiles.add(
          NodeTypeProfile(
            type: t,
            count: count,
            minSlots: 1,
            medianSlots: 1,
            maxSlots: 1,
            discontinuousCount: 0,
            samples: samples,
          ),
        );
        continue;
      }
      int? minS;
      var maxS = 0;
      var discont = 0;
      final lens = <int>[];
      final samples = <Map<String, Object?>>[];
      for (final n in g.nodesOfType(t)) {
        final len = g.slotCountOf(n);
        if (minS == null || len < minS) minS = len;
        if (len > maxS) maxS = len;
        if (g.isDiscontinuous(n)) discont++;
        if (lens.length < 4096) lens.add(len);
        if (samples.length < sampleNodes) {
          final txt = g.textOf(n);
          samples.add({
            'id': n,
            'ref': g.passageRefOf(n),
            'slots': len,
            if (g.isDiscontinuous(n)) 'discontinuous': true,
            'text': txt.length > 120 ? '${txt.substring(0, 120)}…' : txt,
            'features': g.nodeFeaturesOf(n),
          });
        }
      }
      lens.sort();
      final median = lens.isEmpty ? 0 : lens[lens.length ~/ 2];
      typeProfiles.add(
        NodeTypeProfile(
          type: t,
          count: count,
          minSlots: minS ?? 0,
          medianSlots: median,
          maxSlots: maxS,
          discontinuousCount: discont,
          samples: samples,
        ),
      );
    }

    // 2. Empirical hierarchy overlap matrix across non-slot node types.
    final nonSlotTypes = [
      for (final t in g.nodeTypes)
        if (t != g.slotType && g.nodeCountOfType(t) > 0) t,
    ];
    final hierarchy = <HierarchyPairProfile>[];
    for (var i = 0; i < nonSlotTypes.length; i++) {
      for (var j = i + 1; j < nonSlotTypes.length; j++) {
        final ta = nonSlotTypes[i], tb = nonSlotTypes[j];
        var nestAB = 0, nestBA = 0, cross = 0, same = 0;
        // Sample up to 2,000 nodes of the smaller type for fast deterministic analysis.
        final listA = g.nodesOfType(ta).take(2000).toList();
        for (final a in listA) {
          for (final b in g.overlapping(a, type: tb)) {
            if (g.sameSlots(a, b)) {
              same++;
            } else if (g.containsNode(a, b)) {
              nestAB++;
            } else if (g.containsNode(b, a)) {
              nestBA++;
            } else {
              cross++;
            }
          }
        }
        final relation = cross > 0
            ? 'overlaps_crossing'
            : (nestAB > 0 && nestBA == 0)
            ? 'nests'
            : (nestBA > 0 && nestAB == 0)
            ? 'nested_in'
            : (same > 0 && nestAB == 0 && nestBA == 0)
            ? 'identical'
            : (nestAB > 0 && nestBA > 0)
            ? 'mutually_nested'
            : 'disjoint';
        hierarchy.add(
          HierarchyPairProfile(
            typeA: ta,
            typeB: tb,
            relation: relation,
            nestedAB: nestAB,
            nestedBA: nestBA,
            crossingCount: cross,
          ),
        );
      }
    }

    // 3. Token & node feature inventory.
    final featureProfiles = <FeatureProfile>[];
    for (final name in g.nodeFeatureNames) {
      final meta = g.nodeFeatureMeta(name);
      final counts = g.featureValueCounts(name);
      final populated = counts.values.fold<int>(0, (a, b) => a + b);
      final denom = (meta != null && meta.domainLength > 0)
          ? meta.domainLength
          : (g.nodeCount > 0 ? g.nodeCount : 1);
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
      final top = [
        for (final e in sorted.take(topValues))
          (value: e.key, count: e.value, gloss: decodeKnownTag(name, e.key)),
      ];
      final rare = sorted.length > topValues
          ? [for (final e in sorted.reversed.take(3)) e.key]
          : const <String>[];
      featureProfiles.add(
        FeatureProfile(
          name: name,
          kind: (meta?.isTokenLayer ?? false) ? 'token_layer' : 'node_feature',
          valueType: meta?.valueType ?? 'str',
          populatedCount: populated,
          coverage: (populated / denom).clamp(0.0, 1.0),
          distinctCount: counts.length,
          topValues: top,
          rareExamples: rare,
          description: meta?.description ?? _knownFeatureDescription(name),
          source: meta?.source ?? pack.info.id,
        ),
      );
    }

    // 4. Edge feature inventory.
    final edgeProfiles = <FeatureProfile>[];
    for (final name in g.edgeFeatureNames) {
      final meta = g.edgeFeatureMeta(name);
      final totalEdges = g.edgeCount(name);
      final valCounts = <String, int>{};
      var sourceNodesWithEdge = 0;
      for (var n = 0; n < g.nodeCount; n++) {
        final outs = g.edgesOut(name, n);
        if (outs.isEmpty) continue;
        sourceNodesWithEdge++;
        for (final e in outs) {
          final v = e.value ?? '(unlabeled)';
          valCounts[v] = (valCounts[v] ?? 0) + 1;
        }
      }
      final sorted = valCounts.entries.toList()
        ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
      edgeProfiles.add(
        FeatureProfile(
          name: name,
          kind: 'edge_feature',
          valueType: (meta?.hasEdgeValues ?? false) ? 'str' : 'none',
          populatedCount: totalEdges,
          coverage: g.nodeCount == 0 ? 0.0 : (sourceNodesWithEdge / g.nodeCount).clamp(0.0, 1.0),
          distinctCount: (meta?.hasEdgeValues ?? false) ? valCounts.length : 0,
          topValues: [
            for (final e in sorted.take(topValues))
              (value: e.key, count: e.value, gloss: decodeKnownTag(name, e.key)),
          ],
          rareExamples: const [],
          description: meta?.description ?? _knownFeatureDescription(name),
          source: meta?.source ?? pack.info.id,
        ),
      );
    }

    // 5. Verified deterministic example recipes built from real features present.
    final recipes = _buildDeterministicRecipes(g, hierarchy, featureProfiles, edgeProfiles);

    return CorpusProfile(
      info: pack.info,
      isNativeGraph: g.isNative,
      slotType: g.slotType,
      slotCount: g.slotCount,
      nodeCount: g.nodeCount,
      passageCount: pack.passageCount,
      nodeTypes: typeProfiles,
      hierarchy: hierarchy,
      features: featureProfiles,
      edges: edgeProfiles,
      recipes: recipes,
      config: g.config,
      overlays: g.overlays,
    );
  }

  static List<VerifiedQueryRecipe> _buildDeterministicRecipes(
    CorpusGraph g,
    List<HierarchyPairProfile> hierarchy,
    List<FeatureProfile> features,
    List<FeatureProfile> edges,
  ) {
    final candidates = <(String title, String query)>[];

    // Recipe 1: representative container + top slot feature.
    const preferredContainers = ['clause', 'verse', 'sentence', 'passage', 'phrase', 'line'];
    final nonSlot =
        preferredContainers.where((t) => g.nodeCountOfType(t) > 0).firstOrNull ??
        g.nodeTypes.where((t) => t != g.slotType).firstOrNull;
    final posFeat = features.where((f) => f.name == 'pos' || f.name == 'sp').firstOrNull;
    if (nonSlot != null && posFeat != null && posFeat.topValues.isNotEmpty) {
      final topPos = posFeat.topValues.first.value;
      candidates.add((
        '$nonSlot containing ${posFeat.name}=$topPos',
        '$nonSlot\n  ${g.slotType} ${posFeat.name}=$topPos',
      ));
    }

    // Recipe 2: crossing-boundary query if true boundary-crossing pairs exist.
    final crossings = [
      for (final h in hierarchy)
        if (h.crossingCount > 0) h,
    ]..sort((a, b) => b.crossingCount.compareTo(a.crossingCount));
    if (crossings.isNotEmpty) {
      final crossing = crossings.first;
      candidates.add((
        '${crossing.typeA} crossing ${crossing.typeB} boundaries',
        'a:${crossing.typeA}\nb:${crossing.typeB}\na <> b',
      ));
    }

    // Recipe 3: edge traversal if any edge feature exists.
    if (edges.isNotEmpty) {
      final e = edges.first;
      candidates.add(('Traverse "${e.name}" edge', 'a:*\n  -${e.name}> b:*'));
    }

    final verified = <VerifiedQueryRecipe>[];
    for (final (title, rawQuery) in candidates) {
      verified.add(verifyQueryRecipe(g, title: title, query: rawQuery, provenance: 'measured'));
    }
    return verified;
  }

  /// Compiles and executes [query] against [g], returning a verified recipe
  /// with exact hit count and sample reference, or the diagnostic error.
  static VerifiedQueryRecipe verifyQueryRecipe(
    CorpusGraph g, {
    required String title,
    required String query,
    required String provenance,
    int maxCountScan = 50000,
  }) {
    try {
      final parsed = GraphQuery.parse(query);
      parsed.validate(g);
      var hits = 0;
      String? sampleRef;
      for (final m in parsed.run(g, limit: maxCountScan)) {
        sampleRef ??= g.passageRefOf(m.nodes.first);
        hits++;
      }
      return VerifiedQueryRecipe(
        title: title,
        query: query,
        verified: true,
        provenance: provenance,
        hitCount: hits,
        sampleRef: sampleRef,
      );
    } on Object catch (e) {
      return VerifiedQueryRecipe(
        title: title,
        query: query,
        verified: false,
        provenance: provenance,
        error: '$e',
      );
    }
  }

  Map<String, Object?> toJson() => {
    'provenance': {
      ...info.toJson(),
      'isNativeGraph': isNativeGraph,
      'overlays': [for (final o in overlays) o.toJson()],
    },
    'summary': {
      'slotType': slotType,
      'slotCount': slotCount,
      'nodeCount': nodeCount,
      'passageCount': passageCount,
      'nodeTypeCount': nodeTypes.length,
      'featureCount': features.length,
      'edgeCount': edges.length,
    },
    if (config.isNotEmpty) 'config': config,
    'textFormats': textFormats,
    'nodeTypes': [for (final t in nodeTypes) t.toJson()],
    'hierarchy': [for (final h in hierarchy) h.toJson()],
    'features': [for (final f in features) f.toJson()],
    'edges': [for (final e in edges) e.toJson()],
    'recipes': [for (final r in recipes) r.toJson()],
  };

  /// Declared Text-Fabric `otext` display formats (`@fmt:<name>=<template>`).
  Map<String, String> get textFormats {
    final out = <String, String>{};
    for (final e in config.entries) {
      if (e.key.startsWith('fmt:') && e.key.length > 4) {
        out[e.key.substring(4)] = e.value;
      }
    }
    if (out.isEmpty) out['text-orig-full'] = '{text}{after}';
    return Map.unmodifiable(out);
  }

  /// Renders structured human- and AI-readable Markdown corpus documentation.
  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# ${info.title} (`${info.id}`)')
      ..writeln()
      ..writeln('- **Language:** `${info.language}`')
      ..writeln('- **Licence:** `${info.licence.id}` — ${info.attribution}')
      ..writeln(
        '- **Source:** ${info.source}${info.revision == null ? '' : ' (`${info.revision}`)'}',
      )
      ..writeln(
        '- **Graph:** ${isNativeGraph ? 'native `FOLIO1` corpus graph' : 'projected `FOLIO1` pack'} — '
        '$slotCount `$slotType` slots, $nodeCount total nodes, $passageCount passages',
      );
    if (overlays.isNotEmpty) {
      b.writeln('- **Overlays:** ${overlays.map((o) => '`${o.id}` (${o.licence.id})').join(', ')}');
    }
    if (textFormats.isNotEmpty) {
      b.writeln(
        '- **Text formats:** ${textFormats.entries.map((e) => '`${e.key}` (`${e.value}`)').join(', ')}',
      );
    }
    b
      ..writeln()
      ..writeln('## Node Types (`otype`)')
      ..writeln()
      ..writeln('| Type | Count | Min slots | Median | Max | Discontinuous |')
      ..writeln('|---|---:|---:|---:|---:|---:|');
    for (final t in nodeTypes) {
      b.writeln(
        '| `${t.type}` | ${t.count} | ${t.minSlots} | ${t.medianSlots} | ${t.maxSlots} | ${t.discontinuousCount} |',
      );
    }

    if (hierarchy.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## Hierarchy & Overlap Matrix')
        ..writeln()
        ..writeln('| Type A | Type B | Relationship | A nests B | B nests A | Crossing |')
        ..writeln('|---|---|---|---:|---:|---:|');
      for (final h in hierarchy) {
        b.writeln(
          '| `${h.typeA}` | `${h.typeB}` | `${h.relation}` | ${h.nestedAB} | ${h.nestedBA} | ${h.crossingCount} |',
        );
      }
    }

    b
      ..writeln()
      ..writeln('## Features')
      ..writeln()
      ..writeln('| Feature | Kind | Type | Populated | Distinct | Top values | Description |')
      ..writeln('|---|---|---|---:|---:|---|---|');
    for (final f in features) {
      final topStr = f.topValues
          .take(5)
          .map(
            (v) => v.gloss == null
                ? '`${v.value}` (${v.count})'
                : '`${v.value}` [${v.gloss}] (${v.count})',
          )
          .join(', ');
      b.writeln(
        '| `${f.name}` | ${f.kind} | `${f.valueType}` | ${f.populatedCount} | ${f.distinctCount} | $topStr | ${f.description} |',
      );
    }

    if (edges.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## Edge Features')
        ..writeln()
        ..writeln('| Edge | Values | Count | Top labels | Description |')
        ..writeln('|---|---|---:|---|---|');
      for (final e in edges) {
        final topStr = e.topValues.take(5).map((v) => '`${v.value}` (${v.count})').join(', ');
        b.writeln(
          '| `${e.name}` | `${e.valueType}` | ${e.populatedCount} | $topStr | ${e.description} |',
        );
      }
    }

    if (recipes.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## Verified Example Queries (`measured`)')
        ..writeln();
      for (final r in recipes) {
        b
          ..writeln('### ${r.title} (${r.verified ? '${r.hitCount} hits' : 'error: ${r.error}'})')
          ..writeln('```text')
          ..writeln(r.query)
          ..writeln('```')
          ..writeln();
      }
    }
    return b.toString();
  }
}

String _knownFeatureDescription(String name) => switch (name) {
  'text' => 'Diplomatic surface token form (immutable source text)',
  'after' => 'Trailing whitespace/punctuation immediately after token',
  'form' => 'Diacritic- and case-folded search form',
  'lemma' || 'lex' || 'lex_utf8' => 'Dictionary headword / lexeme',
  'pos' || 'sp' => 'Part of speech tag',
  'morph' => 'Morphological analysis tag',
  'gloss' => 'Short lexical gloss',
  'strong' => 'Strong concordance reference number',
  'speaker' => 'Attributed speaker or quoted author',
  'relation' => 'Syntactic dependency relation label',
  'head' => 'Syntactic dependency head pointer',
  'mother' => 'Syntactic or discourse mother node',
  'typ' => 'Structural phrase or clause type',
  'ref' => 'Canonical passage or section citation reference',
  _ => '',
};

/// Deterministic decoder for common scholarly linguistic tagsets (UD, BHSA/ETCBC,
/// Macula/Robinson, CAMeL/Quranic, Strong's, TEI). Returns null for unknown tags.
String? decodeKnownTag(String feature, String value) {
  if (value.isEmpty) return null;
  final f = feature.toLowerCase();
  if (f == 'strong' || f == 'strongs') {
    if (RegExp(r'^H\d+$').hasMatch(value)) return 'Hebrew Strong\'s #$value';
    if (RegExp(r'^G\d+$').hasMatch(value)) return 'Greek Strong\'s #$value';
  }
  if (f == 'pos' || f == 'sp' || f == 'upos') {
    return const {
      // Universal Dependencies
      'NOUN': 'noun',
      'VERB': 'verb',
      'ADJ': 'adjective',
      'ADP': 'adposition (preposition/postposition)',
      'ADV': 'adverb',
      'AUX': 'auxiliary verb',
      'CCONJ': 'coordinating conjunction',
      'SCONJ': 'subordinating conjunction',
      'DET': 'determiner',
      'INTJ': 'interjection',
      'NUM': 'numeral',
      'PART': 'particle',
      'PRON': 'pronoun',
      'PROPN': 'proper noun',
      'PUNCT': 'punctuation',
      // BHSA / ETCBC Hebrew
      'subs': 'noun (substantive)',
      'verb': 'verb',
      'prep': 'preposition',
      'conj': 'conjunction',
      'art': 'definite article',
      'nmpr': 'proper noun',
      'adjv': 'adjective',
      'advb': 'adverb',
      'prps': 'personal pronoun',
      'prde': 'demonstrative pronoun',
      'prin': 'interrogative pronoun',
      'intj': 'interjection',
      'nega': 'negative particle',
      'inrg': 'interrogative particle',
      'noun': 'noun',
      'pron': 'pronoun',
      'part': 'particle',
    }[value];
  }
  if (f == 'typ' || f == 'clause_type') {
    return const {
      'WayX': 'wayyiqtol clause with explicit subject',
      'Way0': 'wayyiqtol clause without explicit subject',
      'WQtX': 'weqatal clause with explicit subject',
      'WQt0': 'weqatal clause without explicit subject',
      'NmCl': 'nominal (verbless) clause',
      'AjCl': 'adjectival clause',
      'Ptcp': 'participial clause',
      'InfC': 'infinitive construct clause',
      'InfA': 'infinitive absolute clause',
      'Ellp': 'elliptical clause',
      'Voct': 'vocative clause',
      'NP': 'noun phrase',
      'VP': 'verb phrase',
      'PP': 'prepositional phrase',
      'CP': 'conjunctive phrase',
    }[value];
  }
  if (f == 'vs' || f == 'stem') {
    return const {
      'qal': 'Qal (G-stem, simple active)',
      'nif': 'Niphal (N-stem, passive/reflexive)',
      'piel': 'Piel (D-stem, intensive/factitive)',
      'pual': 'Pual (Dp-stem, passive of Piel)',
      'hif': 'Hiphil (H-stem, causative active)',
      'hof': 'Hophal (Hp-stem, causative passive)',
      'hit': 'Hithpael (HtD-stem, reflexive/reciprocal)',
    }[value];
  }
  if (f == 'dep' || f == 'relation') {
    return const {
      'subj': 'subject',
      'nsubj': 'nominal subject',
      'obj': 'direct object',
      'iobj': 'indirect object',
      'obl': 'oblique nominal',
      'advmod': 'adverbial modifier',
      'amod': 'adjectival modifier',
      'case': 'case marking / adposition',
      'det': 'determiner',
      'cc': 'coordinating conjunction',
      'conj': 'conjunct',
      'root': 'sentence root',
    }[value];
  }
  return null;
}
