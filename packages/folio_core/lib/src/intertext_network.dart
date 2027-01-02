import 'dart:convert';

import 'adjudication.dart';
import 'diachronic.dart';
import 'intertext_graph.dart';
import 'pack.dart';
import 'structure.dart';
import 'text_reuse.dart';

// ---------------------------------------------------------------------------
// Intertextuality Network (STUDY-05) — Pure Dart, zero dart:io
// ---------------------------------------------------------------------------

/// Distinct scholarly evidence channel for an intertextual link.
enum IntertextEvidenceKind { explicitCitation, lexical, allusive, semantic, reviewed }

/// Chronological direction assessment between source and target works.
enum IntertextDirectionStatus {
  explicitDirected,
  chronological,
  contemporary,
  uncertainUndated,
  reversed,
}

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String _xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

/// Serializable filter state that round-trips identically across the Reader
/// GUI, CLI flags, JSON, CSV, and GraphML exports.
class IntertextFilter {
  const IntertextFilter({
    this.evidenceKinds = const {
      IntertextEvidenceKind.explicitCitation,
      IntertextEvidenceKind.lexical,
      IntertextEvidenceKind.allusive,
      IntertextEvidenceKind.semantic,
      IntertextEvidenceKind.reviewed,
    },
    this.minWeight = 0.0,
    this.commonSourceOnly = false,
    this.uncertainDirectionOnly = false,
    this.includeUnmatched = true,
    this.nodeIds = const {},
  });

  final Set<IntertextEvidenceKind> evidenceKinds;
  final double minWeight;
  final bool commonSourceOnly;
  final bool uncertainDirectionOnly;
  final bool includeUnmatched;
  final Set<String> nodeIds;

  Map<String, Object?> toJson() => {
    'evidence_kinds': [for (final k in evidenceKinds) k.name]..sort(),
    'min_weight': _round4(minWeight),
    'common_source_only': commonSourceOnly,
    'uncertain_direction_only': uncertainDirectionOnly,
    'include_unmatched': includeUnmatched,
    if (nodeIds.isNotEmpty) 'node_ids': nodeIds.toList()..sort(),
  };

  factory IntertextFilter.fromJson(Map<String, Object?> j) {
    final rawKinds = (j['evidence_kinds'] as List?)?.cast<String>() ?? const [];
    final kinds = {
      for (final name in rawKinds) ...IntertextEvidenceKind.values.where((k) => k.name == name),
    };
    return IntertextFilter(
      evidenceKinds: kinds.isEmpty ? IntertextEvidenceKind.values.toSet() : kinds,
      minWeight: (j['min_weight'] as num?)?.toDouble() ?? 0.0,
      commonSourceOnly: j['common_source_only'] == true,
      uncertainDirectionOnly: j['uncertain_direction_only'] == true,
      includeUnmatched: j['include_unmatched'] != false,
      nodeIds: {for (final x in (j['node_ids'] as List?) ?? const []) x.toString()},
    );
  }
}

/// One node in an [IntertextualityNetwork] (installed work/witness or external
/// cited authority).
class IntertextNetworkNode {
  const IntertextNetworkNode({
    required this.id,
    required this.label,
    required this.kind,
    this.language = '',
    this.year,
    this.isUncertainYear = false,
    required this.installed,
    required this.inDegree,
    required this.outDegree,
  });

  final String id;
  final String label;

  /// `'work'`, `'witness'`, or `'external'`.
  final String kind;
  final String language;
  final int? year;
  final bool isUncertainYear;
  final bool installed;
  final int inDegree;
  final int outDegree;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'kind': kind,
    if (language.isNotEmpty) 'language': language,
    if (year != null) 'year': year,
    'uncertain_year': isUncertainYear,
    'installed': installed,
    'in_degree': inDegree,
    'out_degree': outDegree,
  };
}

/// One directed intertextual link preserving exact span anchors for aligned
/// reading, distinct evidence kind, chronology/direction uncertainty, and
/// competing common sources.
class IntertextNetworkEdge {
  const IntertextNetworkEdge({
    required this.edgeId,
    required this.sourceId,
    required this.sourceRef,
    this.sourceStart,
    this.sourceEnd,
    this.sourceSnippet = '',
    required this.targetId,
    required this.targetRef,
    this.targetStart,
    this.targetEnd,
    this.targetSnippet = '',
    required this.evidenceKind,
    required this.subtype,
    required this.weight,
    required this.directionStatus,
    this.sourceYear,
    this.targetYear,
    this.competingCommonSources = const [],
    this.clusterId,
    this.reviewedVerdict,
    this.reviewers = const [],
  });

  final String edgeId;
  final String sourceId;
  final String sourceRef;
  final int? sourceStart;
  final int? sourceEnd;
  final String sourceSnippet;
  final String targetId;
  final String targetRef;
  final int? targetStart;
  final int? targetEnd;
  final String targetSnippet;
  final IntertextEvidenceKind evidenceKind;
  final String subtype;
  final double weight;
  final IntertextDirectionStatus directionStatus;
  final int? sourceYear;
  final int? targetYear;
  final List<String> competingCommonSources;
  final String? clusterId;
  final String? reviewedVerdict;
  final List<String> reviewers;

  int? get yearDelta =>
      (sourceYear != null && targetYear != null) ? targetYear! - sourceYear! : null;

  bool get isUncertainDirection =>
      directionStatus == IntertextDirectionStatus.uncertainUndated ||
      directionStatus == IntertextDirectionStatus.contemporary ||
      directionStatus == IntertextDirectionStatus.reversed;

  Map<String, Object?> toJson() => {
    'edge_id': edgeId,
    'source_id': sourceId,
    'source_ref': sourceRef,
    if (sourceStart != null) 'source_start': sourceStart,
    if (sourceEnd != null) 'source_end': sourceEnd,
    if (sourceSnippet.isNotEmpty) 'source_snippet': sourceSnippet,
    'target_id': targetId,
    'target_ref': targetRef,
    if (targetStart != null) 'target_start': targetStart,
    if (targetEnd != null) 'target_end': targetEnd,
    if (targetSnippet.isNotEmpty) 'target_snippet': targetSnippet,
    'evidence_kind': evidenceKind.name,
    'subtype': subtype,
    'weight': _round4(weight),
    'direction_status': directionStatus.name,
    if (sourceYear != null) 'source_year': sourceYear,
    if (targetYear != null) 'target_year': targetYear,
    if (yearDelta != null) 'year_delta': yearDelta,
    if (competingCommonSources.isNotEmpty) 'competing_common_sources': competingCommonSources,
    if (clusterId != null) 'cluster_id': clusterId,
    if (reviewedVerdict != null) 'reviewed_verdict': reviewedVerdict,
    if (reviewers.isNotEmpty) 'reviewers': reviewers,
  };
}

/// An explicit citation or apparatus reference whose target work or passage is
/// not installed in the current library, surfaced honestly rather than dropped.
class IntertextUnmatchedBridge {
  const IntertextUnmatchedBridge({
    required this.sourceId,
    required this.sourceRef,
    required this.citedTarget,
    required this.reason,
    this.snippet = '',
  });

  final String sourceId;
  final String sourceRef;
  final String citedTarget;
  final String reason;
  final String snippet;

  Map<String, Object?> toJson() => {
    'source_id': sourceId,
    'source_ref': sourceRef,
    'cited_target': citedTarget,
    'reason': reason,
    if (snippet.isNotEmpty) 'snippet': snippet,
  };
}

/// Rich multi-evidence intertextuality network (STUDY-05).
class IntertextualityNetwork {
  const IntertextualityNetwork({
    required this.nodes,
    required this.edges,
    required this.unmatchedBridges,
    required this.filter,
    required this.evidenceCounts,
    required this.commonSourcesDetected,
  });

  final List<IntertextNetworkNode> nodes;
  final List<IntertextNetworkEdge> edges;
  final List<IntertextUnmatchedBridge> unmatchedBridges;
  final IntertextFilter filter;
  final Map<IntertextEvidenceKind, int> evidenceCounts;
  final List<String> commonSourcesDetected;

  /// Applies [nextFilter] cleanly, recomputing node degrees and evidence counts.
  IntertextualityNetwork filtered(IntertextFilter nextFilter) {
    final keptEdges = <IntertextNetworkEdge>[];
    for (final e in edges) {
      if (!nextFilter.evidenceKinds.contains(e.evidenceKind)) continue;
      if (e.weight < nextFilter.minWeight) continue;
      if (nextFilter.commonSourceOnly && e.competingCommonSources.isEmpty) continue;
      if (nextFilter.uncertainDirectionOnly && !e.isUncertainDirection) continue;
      if (nextFilter.nodeIds.isNotEmpty &&
          !nextFilter.nodeIds.contains(e.sourceId) &&
          !nextFilter.nodeIds.contains(e.targetId)) {
        continue;
      }
      keptEdges.add(e);
    }

    final inDeg = <String, int>{};
    final outDeg = <String, int>{};
    final activeNodeIds = <String>{};
    final counts = <IntertextEvidenceKind, int>{};
    final commons = <String>{};
    for (final e in keptEdges) {
      outDeg[e.sourceId] = (outDeg[e.sourceId] ?? 0) + 1;
      inDeg[e.targetId] = (inDeg[e.targetId] ?? 0) + 1;
      activeNodeIds
        ..add(e.sourceId)
        ..add(e.targetId);
      counts[e.evidenceKind] = (counts[e.evidenceKind] ?? 0) + 1;
      commons.addAll(e.competingCommonSources);
    }

    final keptNodes = <IntertextNetworkNode>[
      for (final n in nodes)
        if (n.installed || activeNodeIds.contains(n.id))
          IntertextNetworkNode(
            id: n.id,
            label: n.label,
            kind: n.kind,
            language: n.language,
            year: n.year,
            isUncertainYear: n.isUncertainYear,
            installed: n.installed,
            inDegree: inDeg[n.id] ?? 0,
            outDegree: outDeg[n.id] ?? 0,
          ),
    ];

    final keptBridges = nextFilter.includeUnmatched
        ? unmatchedBridges
        : const <IntertextUnmatchedBridge>[];
    return IntertextualityNetwork(
      nodes: keptNodes,
      edges: keptEdges,
      unmatchedBridges: keptBridges,
      filter: nextFilter,
      evidenceCounts: counts,
      commonSourcesDetected: commons.toList()..sort(),
    );
  }

  /// Exports filtered edge evidence to CSV (including filter metadata comment).
  String toCsv() {
    final b = StringBuffer()
      ..writeln('# filter=${jsonEncode(filter.toJson())}')
      ..writeln(
        'edge_id,source_id,source_ref,source_start,source_end,target_id,target_ref,'
        'target_start,target_end,evidence_kind,subtype,weight,direction_status,'
        'source_year,target_year,competing_common_sources,cluster_id,reviewed_verdict,'
        'source_snippet,target_snippet',
      );
    for (final e in edges) {
      b.writeln(
        [
          _csvCell(e.edgeId),
          _csvCell(e.sourceId),
          _csvCell(e.sourceRef),
          e.sourceStart?.toString() ?? '',
          e.sourceEnd?.toString() ?? '',
          _csvCell(e.targetId),
          _csvCell(e.targetRef),
          e.targetStart?.toString() ?? '',
          e.targetEnd?.toString() ?? '',
          _csvCell(e.evidenceKind.name),
          _csvCell(e.subtype),
          _round4(e.weight).toString(),
          _csvCell(e.directionStatus.name),
          e.sourceYear?.toString() ?? '',
          e.targetYear?.toString() ?? '',
          _csvCell(e.competingCommonSources.join(';')),
          _csvCell(e.clusterId ?? ''),
          _csvCell(e.reviewedVerdict ?? ''),
          _csvCell(e.sourceSnippet),
          _csvCell(e.targetSnippet),
        ].join(','),
      );
    }
    return b.toString();
  }

  /// Exports the filtered network and full edge evidence as Gephi/Cytoscape
  /// GraphML, embedding the serialized filter state on `<graph>`.
  String toGraphMl() {
    final b = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
      ..writeln('  <key id="g_filter" for="graph" attr.name="filter_json" attr.type="string"/>')
      ..writeln('  <key id="n_label" for="node" attr.name="label" attr.type="string"/>')
      ..writeln('  <key id="n_kind" for="node" attr.name="kind" attr.type="string"/>')
      ..writeln('  <key id="n_year" for="node" attr.name="year" attr.type="string"/>')
      ..writeln('  <key id="n_installed" for="node" attr.name="installed" attr.type="boolean"/>')
      ..writeln('  <key id="e_evidence" for="edge" attr.name="evidence_kind" attr.type="string"/>')
      ..writeln('  <key id="e_subtype" for="edge" attr.name="subtype" attr.type="string"/>')
      ..writeln(
        '  <key id="e_direction" for="edge" attr.name="direction_status" attr.type="string"/>',
      )
      ..writeln('  <key id="e_sref" for="edge" attr.name="source_ref" attr.type="string"/>')
      ..writeln('  <key id="e_tref" for="edge" attr.name="target_ref" attr.type="string"/>')
      ..writeln('  <key id="e_weight" for="edge" attr.name="weight" attr.type="double"/>')
      ..writeln(
        '  <key id="e_common" for="edge" attr.name="competing_common_sources" attr.type="string"/>',
      )
      ..writeln(
        '  <key id="e_verdict" for="edge" attr.name="reviewed_verdict" attr.type="string"/>',
      )
      ..writeln('  <graph id="IntertextualityNetwork" edgedefault="directed">')
      ..writeln('    <data key="g_filter">${_xmlEscape(jsonEncode(filter.toJson()))}</data>');
    for (final n in nodes) {
      b.writeln('    <node id="${_xmlEscape(n.id)}">');
      b.writeln('      <data key="n_label">${_xmlEscape(n.label)}</data>');
      b.writeln('      <data key="n_kind">${_xmlEscape(n.kind)}</data>');
      if (n.year != null) b.writeln('      <data key="n_year">${n.year}</data>');
      b.writeln('      <data key="n_installed">${n.installed}</data>');
      b.writeln('    </node>');
    }
    for (final e in edges) {
      b.writeln(
        '    <edge id="${_xmlEscape(e.edgeId)}" source="${_xmlEscape(e.sourceId)}" target="${_xmlEscape(e.targetId)}">',
      );
      b.writeln('      <data key="e_evidence">${_xmlEscape(e.evidenceKind.name)}</data>');
      b.writeln('      <data key="e_subtype">${_xmlEscape(e.subtype)}</data>');
      b.writeln('      <data key="e_direction">${_xmlEscape(e.directionStatus.name)}</data>');
      b.writeln('      <data key="e_sref">${_xmlEscape(e.sourceRef)}</data>');
      b.writeln('      <data key="e_tref">${_xmlEscape(e.targetRef)}</data>');
      b.writeln('      <data key="e_weight">${_round4(e.weight)}</data>');
      if (e.competingCommonSources.isNotEmpty) {
        b.writeln(
          '      <data key="e_common">${_xmlEscape(e.competingCommonSources.join(';'))}</data>',
        );
      }
      if (e.reviewedVerdict != null) {
        b.writeln('      <data key="e_verdict">${_xmlEscape(e.reviewedVerdict!)}</data>');
      }
      b.writeln('    </edge>');
    }
    b.writeln('  </graph>');
    b.writeln('</graphml>');
    return b.toString();
  }

  /// Exports a color-coded Graphviz DOT diagram distinguishing evidence kinds
  /// and using dashed lines for uncertain/reversed chronological directions.
  String toDot() {
    String colorFor(IntertextEvidenceKind k) => switch (k) {
      IntertextEvidenceKind.explicitCitation => '#1f4e79',
      IntertextEvidenceKind.lexical => '#2e7d32',
      IntertextEvidenceKind.allusive => '#b45309',
      IntertextEvidenceKind.semantic => '#6b21a8',
      IntertextEvidenceKind.reviewed => '#0f766e',
    };
    final b = StringBuffer()..writeln('digraph IntertextualityNetwork {');
    for (final n in nodes) {
      final yr = n.year != null ? ' (${n.isUncertainYear ? 'c. ' : ''}${n.year})' : '';
      final shape = n.installed ? 'box' : 'ellipse';
      final lbl = '${n.label}$yr'.replaceAll('"', r'\"');
      b.writeln('  "${n.id}" [label="$lbl", shape=$shape];');
    }
    for (final e in edges) {
      final style = e.isUncertainDirection ? 'dashed' : 'solid';
      final lbl = '${e.evidenceKind.name}:${e.subtype} (${e.sourceRef}→${e.targetRef})'.replaceAll(
        '"',
        r'\"',
      );
      b.writeln(
        '  "${e.sourceId}" -> "${e.targetId}" '
        '[label="$lbl", color="${colorFor(e.evidenceKind)}", style=$style];',
      );
    }
    b.writeln('}');
    return b.toString();
  }

  /// Projects this multi-evidence [IntertextualityNetwork] into a Layer-4
  /// [IntertextGraph] so methodological guardrails (`parallelomania`,
  /// `oralityVsWritten`, `anachronism`, `undatedStratum`), multi-hop reception
  /// chain tracing, and RDF/Turtle or TEI `<linkGrp>` exports operate over the
  /// exact same nodes and edges without duplicating graph logic.
  IntertextGraph toIntertextGraph() {
    IntertextTradition inferTradition(IntertextNetworkNode n) {
      final probe = '${n.id} ${n.label} ${n.language}'.toLowerCase();
      if (probe.contains('quran') || probe.contains('qur\'an')) return IntertextTradition.quran;
      if (probe.contains('tafsir') || probe.contains('tabari')) {
        return IntertextTradition.classicalTafsir;
      }
      if (probe.contains('syriac') || n.language == 'syr' || n.language == 'syc') {
        return IntertextTradition.syriac;
      }
      if (probe.contains('mishnah') || probe.contains('talmud') || probe.contains('midrash')) {
        return IntertextTradition.rabbinic;
      }
      if (probe.contains('plato') || probe.contains('aristotle')) {
        return IntertextTradition.classicalGreek;
      }
      if (probe.contains('proclus') || probe.contains('plotinus') || probe.contains('neoplaton')) {
        return IntertextTradition.neoplatonic;
      }
      if (probe.contains('avicenna') ||
          probe.contains('averroes') ||
          probe.contains('farabi') ||
          probe.contains('ibn sina') ||
          probe.contains('ibn rushd')) {
        return IntertextTradition.islamicPhilosophy;
      }
      if (probe.contains('maimonides') || n.language == 'jrb') {
        return IntertextTradition.jewishPhilosophy;
      }
      if (probe.contains('aquinas') || probe.contains('scholast')) {
        return IntertextTradition.scholastic;
      }
      if (probe.contains('eckhart') || probe.contains('cusa') || n.language == 'gmh') {
        return IntertextTradition.germanMysticism;
      }
      if (n.language == 'sa') return IntertextTradition.indian;
      if (n.language == 'grc') return IntertextTradition.classicalGreek;
      if (n.language == 'la') return IntertextTradition.latinClassical;
      if (n.language == 'hbo' || n.language == 'he') return IntertextTradition.hebrewBible;
      return IntertextTradition.general;
    }

    IntertextEdgeKind edgeKindFor(IntertextNetworkEdge e) => switch (e.evidenceKind) {
      IntertextEvidenceKind.explicitCitation => IntertextEdgeKind.directQuotation,
      IntertextEvidenceKind.lexical => IntertextEdgeKind.directQuotation,
      IntertextEvidenceKind.allusive => IntertextEdgeKind.allusion,
      IntertextEvidenceKind.semantic => IntertextEdgeKind.sharedOralMotif,
      IntertextEvidenceKind.reviewed =>
        e.subtype.toLowerCase().contains('allusion')
            ? IntertextEdgeKind.allusion
            : IntertextEdgeKind.directQuotation,
    };

    double normalizedRarity(double weight) {
      if (!weight.isFinite || weight <= 0) return 0.0;
      if (weight <= 1.0) return weight;
      // Normalize unbounded BM25 / Tesserae / G2 weights smoothly into (0, 1].
      return weight / (weight + 1.0);
    }

    final gNodes = <IntertextNode>[
      for (final n in nodes)
        IntertextNode(
          id: n.id,
          label: n.label,
          tradition: inferTradition(n),
          language: n.language,
          terminusPostQuem: n.year != null ? (n.isUncertainYear ? n.year! - 25 : n.year) : null,
          terminusAnteQuem: n.year != null ? (n.isUncertainYear ? n.year! + 25 : n.year) : null,
          sourceCorpus: n.installed ? 'installed' : 'external',
        ),
    ];

    final gEdges = <IntertextEdge>[
      for (final e in edges)
        IntertextEdge(
          id: e.edgeId,
          sourceId: e.sourceId,
          targetId: e.targetId,
          kind: edgeKindFor(e),
          motif: e.subtype.isNotEmpty ? '${e.evidenceKind.name}:${e.subtype}' : e.evidenceKind.name,
          evidence:
              '${e.sourceRef} -> ${e.targetRef}'
              '${e.competingCommonSources.isNotEmpty ? ' (common sources: ${e.competingCommonSources.join(', ')})' : ''}'
              '${e.sourceSnippet.isNotEmpty ? ' | ${e.sourceSnippet}' : ''}',
          rarityScore: normalizedRarity(e.weight),
          sourceDataset: 'intertextuality_network',
        ),
    ];

    return IntertextGraph(nodes: gNodes, edges: gEdges);
  }

  /// Runs CrispFolio's shared Layer-4 methodological guardrails (`parallelomania`,
  /// `oralityVsWritten`, `anachronism`, `undatedStratum`) over this network.
  List<GuardrailFinding> auditGuardrails() => toIntertextGraph().auditGuardrails();

  /// Traces multi-hop directed reception chains across this network.
  List<ReceptionChain> traceReceptionChains({
    String? startId,
    String? targetId,
    String? containsNodeId,
    int maxDepth = 4,
  }) => toIntertextGraph().traceReceptionChains(
    startId: startId,
    targetId: targetId,
    containsNodeId: containsNodeId,
    maxDepth: maxDepth,
  );

  /// Exports this network as RDF/Turtle via the shared [IntertextGraph] serializer.
  String toTurtleRdf() => toIntertextGraph().toTurtleRdf();

  /// Exports this network as a TEI `<linkGrp>` block via [IntertextGraph].
  String toTeiLinkGrp() => toIntertextGraph().toTeiLinkGrp();

  Map<String, Object?> toJson() => {
    'filter': filter.toJson(),
    'node_count': nodes.length,
    'edge_count': edges.length,
    'unmatched_bridge_count': unmatchedBridges.length,
    'evidence_counts': {for (final e in evidenceCounts.entries) e.key.name: e.value},
    'common_sources_detected': commonSourcesDetected,
    'nodes': [for (final n in nodes) n.toJson()],
    'edges': [for (final e in edges) e.toJson()],
    'unmatched_bridges': [for (final u in unmatchedBridges) u.toJson()],
  };
}

/// Projects any Layer-4 [IntertextGraph] into an [IntertextualityNetwork] so
/// filter-preserving CSV/GraphML/DOT views and GUI network renderers work
/// seamlessly on TUK, Sefaria, BIBLINDEX, and curated cross-tradition graphs.
extension IntertextGraphNetworkBridge on IntertextGraph {
  IntertextualityNetwork toIntertextualityNetwork({
    IntertextFilter filter = const IntertextFilter(),
  }) {
    IntertextEvidenceKind evidenceFor(IntertextEdgeKind k) => switch (k) {
      IntertextEdgeKind.directQuotation => IntertextEvidenceKind.explicitCitation,
      IntertextEdgeKind.allusion ||
      IntertextEdgeKind.polemicalReworking => IntertextEvidenceKind.allusive,
      IntertextEdgeKind.sharedOralMotif ||
      IntertextEdgeKind.exegeticalReception => IntertextEvidenceKind.semantic,
      IntertextEdgeKind.lexicalCognate => IntertextEvidenceKind.lexical,
    };

    int? midpointYear(IntertextNode n) {
      if (n.terminusPostQuem != null && n.terminusAnteQuem != null) {
        return ((n.terminusPostQuem! + n.terminusAnteQuem!) / 2).round();
      }
      return n.terminusPostQuem ?? n.terminusAnteQuem;
    }

    IntertextDirectionStatus directionFor(IntertextNode? src, IntertextNode? dst) {
      if (src == null || dst == null) return IntertextDirectionStatus.uncertainUndated;
      if (src.terminusPostQuem != null &&
          dst.terminusAnteQuem != null &&
          src.terminusPostQuem! > dst.terminusAnteQuem!) {
        return IntertextDirectionStatus.reversed;
      }
      if (src.terminusAnteQuem != null &&
          dst.terminusPostQuem != null &&
          src.terminusAnteQuem! < dst.terminusPostQuem!) {
        return IntertextDirectionStatus.chronological;
      }
      final sy = midpointYear(src);
      final ty = midpointYear(dst);
      if (sy == null || ty == null) return IntertextDirectionStatus.uncertainUndated;
      if ((ty - sy).abs() <= 25) return IntertextDirectionStatus.contemporary;
      return ty > sy ? IntertextDirectionStatus.chronological : IntertextDirectionStatus.reversed;
    }

    final inDeg = <String, int>{};
    final outDeg = <String, int>{};
    final counts = <IntertextEvidenceKind, int>{};
    final netEdges = <IntertextNetworkEdge>[];

    for (final e in edges) {
      final src = nodes[e.sourceId];
      final dst = nodes[e.targetId];
      final ev = evidenceFor(e.kind);
      counts[ev] = (counts[ev] ?? 0) + 1;
      outDeg[e.sourceId] = (outDeg[e.sourceId] ?? 0) + 1;
      inDeg[e.targetId] = (inDeg[e.targetId] ?? 0) + 1;
      netEdges.add(
        IntertextNetworkEdge(
          edgeId: e.id,
          sourceId: e.sourceId,
          sourceRef: e.sourceId,
          sourceSnippet: e.motif,
          targetId: e.targetId,
          targetRef: e.targetId,
          targetSnippet: e.evidence,
          evidenceKind: ev,
          subtype: e.kind.id,
          weight: e.rarityScore,
          directionStatus: directionFor(src, dst),
          sourceYear: src != null ? midpointYear(src) : null,
          targetYear: dst != null ? midpointYear(dst) : null,
        ),
      );
    }

    final netNodes = <IntertextNetworkNode>[
      for (final n in nodes.values)
        IntertextNetworkNode(
          id: n.id,
          label: n.label,
          kind: n.sourceCorpus == 'installed' ? 'work' : 'external',
          language: n.language,
          year: midpointYear(n),
          isUncertainYear:
              n.terminusPostQuem != null &&
              n.terminusAnteQuem != null &&
              (n.terminusAnteQuem! - n.terminusPostQuem!).abs() > 25,
          installed: n.sourceCorpus == 'installed',
          inDegree: inDeg[n.id] ?? 0,
          outDegree: outDeg[n.id] ?? 0,
        ),
    ];

    final base = IntertextualityNetwork(
      nodes: netNodes,
      edges: netEdges,
      unmatchedBridges: const [],
      filter: const IntertextFilter(),
      evidenceCounts: counts,
      commonSourcesDetected: const [],
    );
    return base.filtered(filter);
  }
}

IntertextEvidenceKind _evidenceKindForReuse(ReuseMatch m) {
  final t = m.tier.toLowerCase();
  if (t.contains('paraphrase') || t.contains('semantic')) return IntertextEvidenceKind.semantic;
  if (t.contains('allusion') || t.contains('tesserae')) return IntertextEvidenceKind.allusive;
  return IntertextEvidenceKind.lexical;
}

IntertextDirectionStatus _directionStatusFor(
  DiachronicDateInfo? srcDate,
  DiachronicDateInfo? tgtDate,
) {
  final sy = srcDate?.year;
  final ty = tgtDate?.year;
  if (sy == null || ty == null) return IntertextDirectionStatus.uncertainUndated;
  if ((srcDate?.isUncertain ?? false) || (tgtDate?.isUncertain ?? false)) {
    // Still flag reversed if gap > 50y, otherwise mark uncertain.
    if (sy > ty + 50) return IntertextDirectionStatus.reversed;
    if ((ty - sy).abs() <= 50) return IntertextDirectionStatus.uncertainUndated;
  }
  final delta = ty - sy;
  if (delta > 5) return IntertextDirectionStatus.chronological;
  if (delta < -5) return IntertextDirectionStatus.reversed;
  return IntertextDirectionStatus.contemporary;
}

/// Builds a multi-evidence [IntertextualityNetwork] across [packs], keeping
/// explicit citations, lexical reuse, allusive reuse, semantic paraphrases, and
/// human-reviewed adjudications strictly distinct while surfacing chronology,
/// uncertain direction, competing common sources, and unmatched bridges.
IntertextualityNetwork buildIntertextualityNetwork(
  List<Pack> packs, {
  List<ReuseMatch> reuseMatches = const [],
  List<ReuseCluster> clusters = const [],
  AdjudicationMergeResult? adjudicated,
  Set<String> commonSourceIds = const {},
  Map<String, int>? packYears,
  IntertextFilter? filter,
}) {
  final packsById = {for (final p in packs) p.info.id: p};
  final datesById = {
    for (final p in packs) p.info.id: resolveDiachronicDate(p, packYears: packYears),
  };

  final nodeMeta =
      <String, ({String label, String kind, String lang, int? year, bool unc, bool inst})>{};
  for (final p in packs) {
    final d = datesById[p.info.id];
    nodeMeta[p.info.id] = (
      label: p.info.title,
      kind: 'work',
      lang: p.info.language,
      year: d?.year,
      unc: d?.isUncertain ?? false,
      inst: true,
    );
  }

  void ensureExternal(String id) {
    nodeMeta.putIfAbsent(
      id,
      () => (label: id, kind: 'external', lang: '', year: null, unc: true, inst: false),
    );
  }

  // Map match pairs to cluster IDs and cluster-level competing common sources.
  final clusterByPair = <(String, String), String>{};
  final clusterMembers = <String, Set<String>>{};
  for (final cl in clusters) {
    final clKey = cl.id.toString();
    final members = <String>{for (final m in cl.members) m.packId};
    clusterMembers[clKey] = members;
    for (final a in members) {
      for (final b in members) {
        if (a != b) clusterByPair[(a, b)] = clKey;
      }
    }
  }

  final edges = <IntertextNetworkEdge>[];
  final unmatched = <IntertextUnmatchedBridge>[];
  var edgeSeq = 0;

  // 1. Explicit TEI citations (<bibl>, <ref>, <cit>) and apparatus fontes/testimonium.
  for (final pack in packs) {
    final pid = pack.info.id;
    final struct = StructureIndex.of(pack);
    final seenSpans = <(int, int, String)>{};
    for (final tag in const ['bibl', 'ref', 'cit']) {
      for (final span in struct.byTag(tag)) {
        var target =
            (span['corresp'] ?? span['target'] ?? span['source'] ?? span['ref'] ?? span['key'])
                ?.trim() ??
            '';
        if (target.isEmpty && tag == 'bibl') target = span.textIn(pack).trim();
        if (target.isEmpty) continue;
        if (target.startsWith('#')) target = target.substring(1);
        if (!seenSpans.add((span.start, span.end, target))) continue;
        final pIdx = pack.tokenCount == 0
            ? 0
            : pack.passageOf(span.start < pack.tokenCount ? span.start : pack.tokenCount - 1);
        final ref = pIdx < pack.passageCount ? pack.refs[pIdx] : '';
        final snippet = span.textIn(pack).trim();
        // Resolve target pack ID (supports "packId" or "packId:ref").
        final colon = target.indexOf(':');
        final targetPackId = colon > 0 && packsById.containsKey(target.substring(0, colon))
            ? target.substring(0, colon)
            : target;
        final targetRef = colon > 0 && targetPackId != target ? target.substring(colon + 1) : '';
        if (!packsById.containsKey(targetPackId)) {
          ensureExternal(targetPackId);
          unmatched.add(
            IntertextUnmatchedBridge(
              sourceId: pid,
              sourceRef: ref,
              citedTarget: target,
              reason: 'uninstalled_target',
              snippet: snippet,
            ),
          );
        }
        edges.add(
          IntertextNetworkEdge(
            edgeId: 'e-${++edgeSeq}',
            sourceId: pid,
            sourceRef: ref,
            sourceStart: span.start,
            sourceEnd: span.end,
            sourceSnippet: snippet,
            targetId: targetPackId,
            targetRef: targetRef,
            evidenceKind: IntertextEvidenceKind.explicitCitation,
            subtype: 'tei-$tag',
            weight: 1.0,
            directionStatus: IntertextDirectionStatus.explicitDirected,
            sourceYear: datesById[pid]?.year,
            targetYear: datesById[targetPackId]?.year,
          ),
        );
      }
    }

    for (final a in pack.annotations) {
      if (a.type == 'fontes') {
        final src = a.data['source']?.trim() ?? '';
        final sRef = a.data['source_ref']?.trim() ?? '';
        if (src.isEmpty) continue;
        final pIdx = pack.tokenCount == 0
            ? 0
            : pack.passageOf(a.start < pack.tokenCount ? a.start : pack.tokenCount - 1);
        final pRef = pIdx < pack.passageCount ? pack.refs[pIdx] : '';
        if (!packsById.containsKey(src)) {
          ensureExternal(src);
          unmatched.add(
            IntertextUnmatchedBridge(
              sourceId: pid,
              sourceRef: pRef,
              citedTarget: src,
              reason: 'uninstalled_target',
              snippet: pack.text(a.start, a.end).trim(),
            ),
          );
        }
        edges.add(
          IntertextNetworkEdge(
            edgeId: 'e-${++edgeSeq}',
            sourceId: src,
            sourceRef: sRef,
            targetId: pid,
            targetRef: pRef,
            targetStart: a.start,
            targetEnd: a.end,
            targetSnippet: pack.text(a.start, a.end).trim(),
            evidenceKind: IntertextEvidenceKind.explicitCitation,
            subtype: 'fontes',
            weight: 1.0,
            directionStatus: IntertextDirectionStatus.explicitDirected,
            sourceYear: datesById[src]?.year,
            targetYear: datesById[pid]?.year,
          ),
        );
      }
    }
  }

  // 2. Candidate reuse matches (lexical vs allusive vs semantic kept strictly distinct).
  for (final m in reuseMatches) {
    final sDate = datesById[m.sourceId];
    final tDate = datesById[m.targetId];
    final kind = _evidenceKindForReuse(m);
    final clId = clusterByPair[(m.sourceId, m.targetId)] ?? clusterByPair[(m.targetId, m.sourceId)];
    final commons = <String>{
      if (m.commonSource != null && m.commonSource!.trim().isNotEmpty) m.commonSource!.trim(),
    };
    if (clId != null) {
      for (final other in clusterMembers[clId] ?? const <String>{}) {
        if (other == m.sourceId || other == m.targetId) continue;
        if (commonSourceIds.contains(other)) {
          commons.add(other);
        } else {
          final oy = datesById[other]?.year;
          final sy = sDate?.year;
          final ty = tDate?.year;
          if (oy != null && sy != null && ty != null && oy < sy && oy < ty) {
            commons.add(other);
          }
        }
      }
    }
    if (!packsById.containsKey(m.sourceId)) ensureExternal(m.sourceId);
    if (!packsById.containsKey(m.targetId)) ensureExternal(m.targetId);

    edges.add(
      IntertextNetworkEdge(
        edgeId: 'e-${++edgeSeq}',
        sourceId: m.sourceId,
        sourceRef: m.sourceRef,
        sourceStart: m.sourceStart,
        sourceEnd: m.sourceEnd,
        sourceSnippet: m.sourceText,
        targetId: m.targetId,
        targetRef: m.targetRef,
        targetStart: m.targetStart,
        targetEnd: m.targetEnd,
        targetSnippet: m.targetText,
        evidenceKind: kind,
        subtype: m.tier,
        weight: m.score,
        directionStatus: _directionStatusFor(sDate, tDate),
        sourceYear: sDate?.year,
        targetYear: tDate?.year,
        competingCommonSources: commons.toList()..sort(),
        clusterId: clId,
      ),
    );
  }

  // 3. Human-reviewed / adjudicated connections (STUDY-06 integration).
  if (adjudicated != null) {
    for (final rec in adjudicated.records) {
      final v = rec.finalVerdict?.toLowerCase() ?? '';
      if (v.isEmpty || v == 'rejected' || v == 'falsepositive' || v == 'false_positive') continue;
      if (rec.sourceId.isEmpty || rec.targetId.isEmpty) continue;
      if (!packsById.containsKey(rec.sourceId)) ensureExternal(rec.sourceId);
      if (!packsById.containsKey(rec.targetId)) ensureExternal(rec.targetId);
      final sDate = datesById[rec.sourceId];
      final tDate = datesById[rec.targetId];
      final firstVote = rec.votes.isNotEmpty ? rec.votes.first : null;
      edges.add(
        IntertextNetworkEdge(
          edgeId: 'e-${++edgeSeq}',
          sourceId: rec.sourceId,
          sourceRef: rec.sourceRef,
          sourceStart: firstVote?.sourceStart,
          sourceEnd: firstVote?.sourceEnd,
          targetId: rec.targetId,
          targetRef: rec.targetRef,
          targetStart: firstVote?.targetStart,
          targetEnd: firstVote?.targetEnd,
          evidenceKind: IntertextEvidenceKind.reviewed,
          subtype: v,
          weight: 1.0,
          directionStatus: _directionStatusFor(sDate, tDate),
          sourceYear: sDate?.year,
          targetYear: tDate?.year,
          reviewedVerdict: rec.finalVerdict,
          reviewers: [for (final vote in rec.votes) vote.reviewer],
        ),
      );
    }
  }

  final inDeg = <String, int>{};
  final outDeg = <String, int>{};
  final counts = <IntertextEvidenceKind, int>{};
  final commonsAll = <String>{};
  for (final e in edges) {
    outDeg[e.sourceId] = (outDeg[e.sourceId] ?? 0) + 1;
    inDeg[e.targetId] = (inDeg[e.targetId] ?? 0) + 1;
    counts[e.evidenceKind] = (counts[e.evidenceKind] ?? 0) + 1;
    commonsAll.addAll(e.competingCommonSources);
  }

  final nodes = [
    for (final entry in nodeMeta.entries)
      IntertextNetworkNode(
        id: entry.key,
        label: entry.value.label,
        kind: entry.value.kind,
        language: entry.value.lang,
        year: entry.value.year,
        isUncertainYear: entry.value.unc,
        installed: entry.value.inst,
        inDegree: inDeg[entry.key] ?? 0,
        outDegree: outDeg[entry.key] ?? 0,
      ),
  ]..sort((a, b) => a.id.compareTo(b.id));

  final base = IntertextualityNetwork(
    nodes: nodes,
    edges: edges,
    unmatchedBridges: unmatched,
    filter: const IntertextFilter(),
    evidenceCounts: counts,
    commonSourcesDetected: commonsAll.toList()..sort(),
  );
  return filter == null ? base : base.filtered(filter);
}
