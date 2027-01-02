/// Layer 1 (cross-lingual motif & translation-pivot retrieval) and Layer 4
/// (typed intertextual knowledge graph with methodological guardrails) for
/// cross-tradition reception across the Hebrew Bible, Late-Antique Apocrypha,
/// Rabbinic literature, Syriac/Patristic works, Christian-Arabic, the Quran,
/// and Classical Tafsīr / *Isrāʾīliyyāt*.
///
/// Built-in methodological guardrails enforce scholarly discipline:
/// 1. **Anti-parallelomania**: rarity-weighted scoring suppresses ubiquitous
///    monotheistic tropes (*God*, *Lord*, *creation*, *judgment*, *praise*).
/// 2. **Orality vs. written dependence**: cross-lingual non-verbatim parallels
///    flagged when typed as direct quotations rather than oral/liturgical circulation.
/// 3. **Anachronism / dating strata**: every node carries `terminusPostQuem` and
///    `terminusAnteQuem` bounds so post-7th-century Rabbinic/apocryphal texts
///    (e.g., *Pirqei de-Rabbi Eliezer*) are flagged if cited as pre-Quranic sources.
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:math' as math;

import 'pack.dart';
import 'semitic_cognates.dart';

/// Literary-historical tradition represented in the cross-tradition graph.
enum IntertextTradition {
  hebrewBible('hebrew-bible', 'Hebrew Bible'),
  newTestament('new-testament', 'New Testament'),
  apocrypha('apocrypha', 'Apocrypha & Pseudepigrapha'),
  rabbinic('rabbinic', 'Rabbinic (Mishnah / Talmud / Midrash)'),
  syriac('syriac', 'Syriac Literature'),
  patristicGreek('patristic-greek', 'Greek Patristics'),
  ethiopian('ethiopian', 'Geʿez / Ethiopic'),
  christianArabic('christian-arabic', 'Christian-Arabic & Biblia Arabica'),
  epigraphic('epigraphic', 'Pre-Islamic Epigraphy & Poetry'),
  quran('quran', 'Quran'),
  classicalTafsir('classical-tafsir', 'Classical Tafsīr & Qiṣaṣ al-Anbiyāʾ'),
  classicalGreek('classical-greek', 'Classical Greek Philosophy & Literature'),
  neoplatonic('neoplatonic', 'Neoplatonic & Late-Antique Philosophy'),
  latinClassical('latin-classical', 'Classical Latin Literature'),
  scholastic('scholastic', 'Medieval Latin Scholasticism'),
  islamicPhilosophy('islamic-philosophy', 'Classical Islamic Philosophy (Falsafa / Kalām)'),
  jewishPhilosophy('jewish-philosophy', 'Medieval Jewish Philosophy'),
  germanMysticism('german-mysticism', 'Late-Medieval German & Speculative Mysticism'),
  renaissance('renaissance', 'Renaissance & Early-Modern Philosophy'),
  indian('indian', 'Classical Indian & Sanskrit Philosophy'),
  general('general', 'General / Cross-Corpus');

  const IntertextTradition(this.id, this.label);

  final String id;
  final String label;

  /// Whether this tradition belongs to the Quranic / Late-Antique Arabian milieu
  /// where specific 7th-century Arabian / *Isrāʾīliyyāt* guardrail notes apply.
  bool get isQuranicMilieu => this == quran || this == classicalTafsir || this == epigraphic;

  static IntertextTradition parse(String raw) {
    final s = raw.trim().toLowerCase();
    for (final v in values) {
      if (v.id == s || v.name.toLowerCase() == s) return v;
    }
    if (s.contains('hebrew') || s.contains('tanakh') || s == 'ot' || s == 'old testament') {
      return hebrewBible;
    }
    if (s.contains('new-testament') || s.contains('gospel') || s == 'nt' || s == 'new testament') {
      return newTestament;
    }
    if (s.contains('apocryph') || s.contains('pseudep')) return apocrypha;
    if (s.contains('rabbin') ||
        s.contains('talmud') ||
        s.contains('midrash') ||
        s.contains('mishnah')) {
      return rabbinic;
    }
    if (s.contains('syriac') || s.contains('syr')) return syriac;
    if (s.contains('neoplaton') || s.contains('proclus') || s.contains('plotinus')) {
      return neoplatonic;
    }
    if (s.contains('scholast') || s.contains('aquinas') || s.contains('medieval latin')) {
      return scholastic;
    }
    if (s.contains('falsafa') ||
        s.contains('kalam') ||
        s.contains('avicenna') ||
        s.contains('averroes') ||
        s.contains('farabi')) {
      return islamicPhilosophy;
    }
    if (s.contains('jewish philos') || s.contains('maimonides') || s.contains('judaeo-arabic')) {
      return jewishPhilosophy;
    }
    if (s.contains('mystic') || s.contains('eckhart') || s.contains('cusa') || s.contains('gmh')) {
      return germanMysticism;
    }
    if (s.contains('renaissance') || s.contains('early modern') || s.contains('early-modern')) {
      return renaissance;
    }
    if (s.contains('sanskrit') || s.contains('indian') || s.contains('vedanta')) return indian;
    if (s.contains('patrist')) return patristicGreek;
    if (s.contains('classical greek') || s.contains('plato') || s.contains('aristotle')) {
      return classicalGreek;
    }
    if (s.contains('greek')) return patristicGreek;
    if (s.contains('latin')) return latinClassical;
    if (s.contains('ethiop') || s.contains('geez')) return ethiopian;
    if (s.contains('tafsir') || s.contains('islamic') || s.contains('openiti')) {
      return classicalTafsir;
    }
    if (s.contains('quran')) return quran;
    if (s.contains('epigraph') || s.contains('pre-islamic')) return epigraphic;
    return general;
  }
}

/// Chronological stratum relative to the 7th-century Quranic milieu (c. 610–632 CE).
enum DatingStratum {
  preQuranic('pre-quranic', 'Pre-Quranic (< 610 CE)'),
  contemporaneous('contemporaneous', 'Late-Antique / Contemporaneous (c. 500–650 CE)'),
  postQuranic('post-quranic', 'Post-Quranic (> 632 CE — beware reverse influence)'),
  uncertain('uncertain', 'Uncertain / Undated stratum');

  const DatingStratum(this.id, this.label);

  final String id;
  final String label;
}

/// Typed scholarly intertextual relation following Corpus Coranicum / BIBLINDEX
/// methodology.
enum IntertextEdgeKind {
  directQuotation('direct_quotation', 'Direct quotation'),
  allusion('allusion', 'Allusion'),
  polemicalReworking('polemical_reworking', 'Polemical reworking'),
  sharedOralMotif('shared_oral_motif', 'Shared oral / liturgical motif'),
  exegeticalReception('exegetical_reception', 'Exegetical reception (Tafsīr / Isrāʾīliyyāt)'),
  lexicalCognate('lexical_cognate', 'Semitic lexical cognate / loanword');

  const IntertextEdgeKind(this.id, this.label);

  final String id;
  final String label;

  static IntertextEdgeKind parse(String raw) {
    final s = raw.trim().toLowerCase().replaceAll('-', '_');
    for (final v in values) {
      if (v.id == s || v.name.toLowerCase() == s) return v;
    }
    if (s.contains('quot')) return directQuotation;
    if (s.contains('polem')) return polemicalReworking;
    if (s.contains('oral') || s.contains('motif')) return sharedOralMotif;
    if (s.contains('exeg') || s.contains('tafsir') || s.contains('comment')) {
      return exegeticalReception;
    }
    if (s.contains('cognate') || s.contains('lex')) return lexicalCognate;
    return allusion;
  }
}

/// Categories of automated scholarly guardrail warnings.
enum GuardrailKind { parallelomania, oralityVsWritten, anachronism, undatedStratum }

enum GuardrailSeverity { info, warning, critical }

/// One methodological guardrail finding produced by [IntertextGraph.auditGuardrails].
class GuardrailFinding {
  const GuardrailFinding({
    required this.kind,
    required this.severity,
    required this.edgeId,
    required this.message,
  });

  final GuardrailKind kind;
  final GuardrailSeverity severity;
  final String edgeId;
  final String message;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'severity': severity.name,
    'edgeId': edgeId,
    'message': message,
  };
}

/// One canonical passage or work node in the cross-tradition knowledge graph.
///
/// Identifiers follow upstream scholarly URI/URN schemes:
/// - Quran: `quran:112:1-4` or `quran:18:9-26`
/// - CTS URN (Greek/Latin/Syriac): `urn:cts:greekLit:tlg0527.tlg001:1.1`
/// - Sefaria ref (Hebrew Bible / Rabbinic): `sefaria:Mishnah_Sanhedrin.4.5`
/// - Syriaca URI: `http://syriaca.org/work/8503`
/// - OpenITI URI: `openiti:0310Tabari.JamiBayan@18:9`
/// - BIBLINDEX / TUK: `tuk:5`, `biblindex:...`
class IntertextNode {
  const IntertextNode({
    required this.id,
    required this.label,
    required this.tradition,
    required this.language,
    this.terminusPostQuem,
    this.terminusAnteQuem,
    this.canonicalScheme = '',
    this.sourceCorpus = '',
    this.licence = '',
    this.excerpt = '',
  });

  final String id;
  final String label;
  final IntertextTradition tradition;

  /// ISO 639-1/3 language code (`ar`, `hbo`, `arc`, `syr`, `grc`, `gez`, `la`, `en`, `de`).
  final String language;

  /// Earliest plausible composition/redaction year (negative = BCE, positive = CE).
  final int? terminusPostQuem;

  /// Latest plausible composition/redaction year (negative = BCE, positive = CE).
  final int? terminusAnteQuem;

  /// Canonical scheme (`quran`, `cts`, `sefaria`, `syriaca`, `openiti`, `tuk`, `biblindex`).
  final String canonicalScheme;
  final String sourceCorpus;
  final String licence;
  final String excerpt;

  /// Infers the canonical identifier scheme from [id] if [canonicalScheme] is omitted.
  String get resolvedScheme {
    if (canonicalScheme.isNotEmpty) return canonicalScheme;
    if (id.startsWith('quran:')) return 'quran';
    if (id.startsWith('urn:cts:')) return 'cts';
    if (id.startsWith('sefaria:')) return 'sefaria';
    if (id.startsWith('http://syriaca.org/') || id.startsWith('https://syriaca.org/')) {
      return 'syriaca';
    }
    if (id.startsWith('openiti:')) return 'openiti';
    if (id.startsWith('tuk:')) return 'tuk';
    if (id.startsWith('biblindex:')) return 'biblindex';
    return 'custom';
  }

  /// Derives the historical stratum relative to the 7th-century Quranic milieu.
  DatingStratum get datingStratum {
    if (terminusPostQuem == null && terminusAnteQuem == null) {
      return DatingStratum.uncertain;
    }
    if (terminusAnteQuem != null && terminusAnteQuem! < 610) {
      return DatingStratum.preQuranic;
    }
    if (terminusPostQuem != null && terminusPostQuem! > 632) {
      return DatingStratum.postQuranic;
    }
    return DatingStratum.contemporaneous;
  }

  String get dateRangeLabel {
    if (terminusPostQuem == null && terminusAnteQuem == null) return 'undated';
    String fmt(int y) => y < 0 ? '${-y} BCE' : '$y CE';
    if (terminusPostQuem != null && terminusAnteQuem != null) {
      if (terminusPostQuem == terminusAnteQuem) return fmt(terminusPostQuem!);
      return '${fmt(terminusPostQuem!)}–${fmt(terminusAnteQuem!)}';
    }
    if (terminusPostQuem != null) return 'after ${fmt(terminusPostQuem!)}';
    return 'before ${fmt(terminusAnteQuem!)}';
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'tradition': tradition.id,
    'language': language,
    'scheme': resolvedScheme,
    if (terminusPostQuem != null) 'terminusPostQuem': terminusPostQuem,
    if (terminusAnteQuem != null) 'terminusAnteQuem': terminusAnteQuem,
    'dateRange': dateRangeLabel,
    'datingStratum': datingStratum.id,
    if (sourceCorpus.isNotEmpty) 'sourceCorpus': sourceCorpus,
    if (licence.isNotEmpty) 'licence': licence,
    if (excerpt.isNotEmpty) 'excerpt': excerpt,
  };
}

/// One typed directed edge in the cross-tradition intertextual knowledge graph.
class IntertextEdge {
  const IntertextEdge({
    required this.id,
    required this.sourceId,
    required this.targetId,
    required this.kind,
    required this.motif,
    required this.evidence,
    required this.rarityScore,
    this.sourceDataset = '',
    this.licence = '',
    this.oralCirculationNote = '',
  });

  final String id;
  final String sourceId;
  final String targetId;
  final IntertextEdgeKind kind;
  final String motif;
  final String evidence;

  /// Distinctiveness / inverse-frequency rarity score in `[0.0, 1.0]`.
  final double rarityScore;

  final String sourceDataset;
  final String licence;
  final String oralCirculationNote;

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceId': sourceId,
    'targetId': targetId,
    'kind': kind.id,
    'motif': motif,
    'evidence': evidence,
    'rarityScore': (rarityScore * 1000).round() / 1000,
    if (sourceDataset.isNotEmpty) 'sourceDataset': sourceDataset,
    if (licence.isNotEmpty) 'licence': licence,
    if (oralCirculationNote.isNotEmpty) 'oralCirculationNote': oralCirculationNote,
  };
}

/// One multi-hop reception chain through the intertextual graph (e.g.,
/// Hebrew Bible → Rabbinic / Syriac → Quran → Classical Tafsīr).
class ReceptionChain {
  const ReceptionChain({required this.nodeIds, required this.edges});

  final List<String> nodeIds;
  final List<IntertextEdge> edges;

  Map<String, Object?> toJson() => {
    'hops': edges.length,
    'nodeIds': nodeIds,
    'edgeKinds': [for (final e in edges) e.kind.id],
    'motifs': [for (final e in edges) e.motif],
  };
}

/// Layer 4 typed intertextual knowledge graph with automated methodological
/// guardrails, multi-hop chain queries, and RDF/TEI/GraphML/DOT exporters.
class IntertextGraph {
  IntertextGraph({required Iterable<IntertextNode> nodes, required Iterable<IntertextEdge> edges})
    : nodes = Map.unmodifiable({for (final n in nodes) n.id: n}),
      edges = List.unmodifiable(edges);

  final Map<String, IntertextNode> nodes;
  final List<IntertextEdge> edges;

  /// Merges [other] into this graph (later nodes/edges with distinct IDs are added).
  IntertextGraph merge(IntertextGraph other) {
    final mergedNodes = <String, IntertextNode>{...nodes, ...other.nodes};
    final seenEdges = <String>{for (final e in edges) e.id};
    final mergedEdges = <IntertextEdge>[
      ...edges,
      for (final e in other.edges)
        if (seenEdges.add(e.id)) e,
    ];
    return IntertextGraph(nodes: mergedNodes.values, edges: mergedEdges);
  }

  /// Finds all nodes whose Quran ID covers [quranRef] (e.g. `18:10`, `112:1`, `5.32`).
  List<IntertextNode> nodesForQuran(String quranRef) {
    final norm = _normalizeQuranRef(quranRef);
    if (norm == null) return const [];
    final (sura, ayah) = norm;
    return [
      for (final n in nodes.values)
        if (n.id.startsWith('quran:') && _quranNodeCovers(n.id, sura, ayah)) n,
    ];
  }

  /// Returns all edges connected to a Quran verse (inbound or outbound).
  List<IntertextEdge> edgesForQuran(String quranRef) {
    final qIds = {for (final n in nodesForQuran(quranRef)) n.id};
    if (qIds.isEmpty) return const [];
    return [
      for (final e in edges)
        if (qIds.contains(e.sourceId) || qIds.contains(e.targetId)) e,
    ];
  }

  /// Extracts the local ego-subgraph (up to [hops] steps) around [seedNodeIds].
  IntertextGraph subgraphForNodes(Iterable<String> seedNodeIds, {int hops = 2}) {
    final frontier = {
      for (final id in seedNodeIds)
        if (nodes.containsKey(id)) id,
    };
    final visited = <String>{...frontier};
    var current = frontier;
    for (var step = 0; step < hops; step++) {
      final next = <String>{};
      for (final e in edges) {
        if (current.contains(e.sourceId) && visited.add(e.targetId)) {
          next.add(e.targetId);
        }
        if (current.contains(e.targetId) && visited.add(e.sourceId)) {
          next.add(e.sourceId);
        }
      }
      current = next;
      if (current.isEmpty) break;
    }
    return IntertextGraph(
      nodes: [
        for (final id in visited)
          if (nodes[id] != null) nodes[id]!,
      ],
      edges: [
        for (final e in edges)
          if (visited.contains(e.sourceId) && visited.contains(e.targetId)) e,
      ],
    );
  }

  /// Extracts the local ego-subgraph (up to [hops] steps) around [nodeId].
  IntertextGraph subgraphForNode(String nodeId, {int hops = 2}) =>
      subgraphForNodes([nodeId], hops: hops);

  /// Extracts the local ego-subgraph (up to [hops] steps) around [quranRef].
  IntertextGraph subgraphForQuran(String quranRef, {int hops = 2}) =>
      subgraphForNodes([for (final n in nodesForQuran(quranRef)) n.id], hops: hops);

  /// Traces directed multi-hop reception chains starting from [startId] (or
  /// passing through any node matching [containsNodeId]).
  List<ReceptionChain> traceReceptionChains({
    String? startId,
    String? targetId,
    String? containsNodeId,
    int maxDepth = 4,
  }) {
    final outgoing = <String, List<IntertextEdge>>{};
    for (final e in edges) {
      (outgoing[e.sourceId] ??= []).add(e);
    }
    final roots = startId != null
        ? [if (nodes.containsKey(startId)) startId]
        : [
            for (final id in nodes.keys)
              if (edges.every((e) => e.targetId != id)) id,
          ];

    final chains = <ReceptionChain>[];

    void dfs(String curr, List<String> pathNodes, List<IntertextEdge> pathEdges) {
      if (pathEdges.isNotEmpty) {
        final matchesTarget = targetId == null || curr == targetId;
        final matchesMid = containsNodeId == null || pathNodes.contains(containsNodeId);
        final nextEdges = outgoing[curr] ?? const [];
        final isMaximal = nextEdges.isEmpty || pathEdges.length >= maxDepth || curr == targetId;
        if (matchesTarget && matchesMid && isMaximal) {
          chains.add(
            ReceptionChain(
              nodeIds: List.unmodifiable(pathNodes),
              edges: List.unmodifiable(pathEdges),
            ),
          );
        }
      }
      if (pathEdges.length >= maxDepth) return;
      for (final edge in outgoing[curr] ?? const <IntertextEdge>[]) {
        if (pathNodes.contains(edge.targetId)) continue;
        dfs(edge.targetId, [...pathNodes, edge.targetId], [...pathEdges, edge]);
      }
    }

    for (final r in roots) {
      dfs(r, [r], const []);
    }
    return chains;
  }

  /// Executes CrispFolio's 3 critical scholarly methodological guardrails over
  /// every edge in the graph (tradition-agnostic across any historical corpus):
  /// 1. **Parallelomania**: flags low-rarity matches (`rarityScore < 0.45`).
  /// 2. **Orality / mediation vs. written dependence**: flags cross-lingual
  ///    `directQuotation` edges where translation mediation, intermediary
  ///    witnesses, or oral circulation should be checked before claiming
  ///    verbatim written copying.
  /// 3. **Anachronism / chronological inversion**: flags directed edges whose
  ///    source `terminusPostQuem` postdates the target `terminusAnteQuem`, plus
  ///    notes undated nodes.
  List<GuardrailFinding> auditGuardrails() {
    final findings = <GuardrailFinding>[];
    for (final e in edges) {
      final src = nodes[e.sourceId];
      final dst = nodes[e.targetId];
      final quranicMilieu =
          (src?.tradition.isQuranicMilieu ?? false) || (dst?.tradition.isQuranicMilieu ?? false);

      // 1. Parallelomania check
      if (e.rarityScore < 0.45) {
        findings.add(
          GuardrailFinding(
            kind: GuardrailKind.parallelomania,
            severity: GuardrailSeverity.warning,
            edgeId: e.id,
            message: quranicMilieu
                ? 'Low motif rarity (${e.rarityScore.toStringAsFixed(2)}) on "${e.motif}". '
                      'Risk of parallelomania: verify distinctive vocabulary or narrative detail beyond common monotheistic tropes.'
                : 'Low distinctiveness (${e.rarityScore.toStringAsFixed(2)}) on "${e.motif}". '
                      'Risk of parallelomania: verify distinctive phrasing or structural detail beyond common shared terminology.',
          ),
        );
      }

      if (src == null || dst == null) continue;

      // 2. Orality / translation mediation vs. written dependence check
      final crossLingual =
          src.language.isNotEmpty && dst.language.isNotEmpty && src.language != dst.language;
      if (crossLingual && e.kind == IntertextEdgeKind.directQuotation) {
        findings.add(
          GuardrailFinding(
            kind: GuardrailKind.oralityVsWritten,
            severity: GuardrailSeverity.warning,
            edgeId: e.id,
            message: quranicMilieu
                ? 'Cross-lingual edge (${src.language} → ${dst.language}) typed as direct_quotation. '
                      'Late-antique Arabia was heavily oral and multilingual; prefer shared_oral_motif, '
                      'allusion, or polemical_reworking unless verbatim written transmission is established.'
                : 'Cross-lingual edge (${src.language} → ${dst.language}) typed as direct_quotation. '
                      'Verify whether an intermediary translation, florilegium, commentary, or oral circulation '
                      'mediates the parallel rather than verbatim source copying.',
          ),
        );
      }

      // 3. Anachronism / chronological inversion check
      if (src.terminusPostQuem != null &&
          dst.terminusAnteQuem != null &&
          src.terminusPostQuem! > dst.terminusAnteQuem!) {
        findings.add(
          GuardrailFinding(
            kind: GuardrailKind.anachronism,
            severity: GuardrailSeverity.critical,
            edgeId: e.id,
            message: quranicMilieu
                ? 'ANACHRONISM RISK: "${src.label}" (${src.dateRangeLabel}) postdates '
                      '"${dst.label}" (${dst.dateRangeLabel}). Post-7th-century Rabbinic or apocryphal '
                      'redactions may reflect Islamic influence rather than serving as a pre-Quranic source.'
                : 'ANACHRONISM RISK: "${src.label}" (${src.dateRangeLabel}) postdates '
                      '"${dst.label}" (${dst.dateRangeLabel}). Check reverse influence, a shared earlier '
                      'source, or later redaction/interpolation before directing this link.',
          ),
        );
      } else if ((src.terminusPostQuem == null && src.terminusAnteQuem == null) ||
          (dst.terminusPostQuem == null && dst.terminusAnteQuem == null)) {
        findings.add(
          GuardrailFinding(
            kind: GuardrailKind.undatedStratum,
            severity: GuardrailSeverity.info,
            edgeId: e.id,
            message:
                'Dating bounds missing on ${src.id} → ${dst.id}; attach terminus post/ante quem '
                'before inferring direction of transmission.',
          ),
        );
      }
    }
    return List.unmodifiable(findings);
  }

  /// Exports the graph as RDF/Turtle (`text/turtle`).
  String toTurtleRdf() {
    final buf = StringBuffer()
      ..writeln('@prefix cf: <https://crispfolio.org/vocab/intertext#> .')
      ..writeln('@prefix dct: <http://purl.org/dc/terms/> .')
      ..writeln('@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .')
      ..writeln('@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .')
      ..writeln();

    String esc(String s) => s.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', ' ');
    String iri(String id) => '<urn:crispfolio:node:${Uri.encodeComponent(id)}>';

    for (final n in nodes.values) {
      buf.writeln('${iri(n.id)} a cf:PassageNode ;');
      buf.writeln('  dct:identifier "${esc(n.id)}" ;');
      buf.writeln('  rdfs:label "${esc(n.label)}" ;');
      buf.writeln('  cf:tradition "${esc(n.tradition.id)}" ;');
      buf.writeln('  dct:language "${esc(n.language)}" ;');
      buf.writeln('  cf:datingStratum "${esc(n.datingStratum.id)}" ;');
      if (n.terminusPostQuem != null) {
        buf.writeln('  cf:terminusPostQuem "${n.terminusPostQuem}"^^xsd:integer ;');
      }
      if (n.terminusAnteQuem != null) {
        buf.writeln('  cf:terminusAnteQuem "${n.terminusAnteQuem}"^^xsd:integer ;');
      }
      buf.writeln('  cf:canonicalScheme "${esc(n.resolvedScheme)}" .');
      buf.writeln();
    }

    for (final e in edges) {
      buf.writeln('<urn:crispfolio:edge:${Uri.encodeComponent(e.id)}> a cf:IntertextLink ;');
      buf.writeln('  cf:source ${iri(e.sourceId)} ;');
      buf.writeln('  cf:target ${iri(e.targetId)} ;');
      buf.writeln('  cf:relationType cf:${e.kind.id} ;');
      buf.writeln('  cf:motif "${esc(e.motif)}" ;');
      buf.writeln('  cf:rarityScore "${e.rarityScore.toStringAsFixed(3)}"^^xsd:decimal ;');
      buf.writeln('  rdfs:comment "${esc(e.evidence)}" .');
      buf.writeln();
    }
    return buf.toString();
  }

  /// Exports the graph as a TEI-XML `<linkGrp type="intertext-reception">` block.
  String toTeiLinkGrp() {
    String xml(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    final buf = StringBuffer()
      ..writeln('<linkGrp xmlns="http://www.tei-c.org/ns/1.0" type="intertext-reception">');
    for (final e in edges) {
      buf.writeln(
        '  <link xml:id="${xml(e.id)}" target="${xml(e.sourceId)} ${xml(e.targetId)}" '
        'ana="#${xml(e.kind.id)}" cert="${e.rarityScore >= 0.75 ? 'high' : (e.rarityScore >= 0.45 ? 'medium' : 'low')}">',
      );
      buf.writeln('    <desc>${xml(e.motif)}: ${xml(e.evidence)}</desc>');
      buf.writeln('  </link>');
    }
    buf.writeln('</linkGrp>');
    return buf.toString();
  }

  /// Exports the graph as GraphML (compatible with Gephi, Cytoscape, Neo4j).
  String toGraphMl() {
    String xml(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
      ..writeln('  <key id="label" for="node" attr.name="label" attr.type="string"/>')
      ..writeln('  <key id="tradition" for="node" attr.name="tradition" attr.type="string"/>')
      ..writeln('  <key id="stratum" for="node" attr.name="datingStratum" attr.type="string"/>')
      ..writeln('  <key id="kind" for="edge" attr.name="kind" attr.type="string"/>')
      ..writeln('  <key id="rarity" for="edge" attr.name="rarityScore" attr.type="double"/>')
      ..writeln('  <graph id="intertext_reception" edgedefault="directed">');
    for (final n in nodes.values) {
      buf.writeln('    <node id="${xml(n.id)}">');
      buf.writeln('      <data key="label">${xml(n.label)}</data>');
      buf.writeln('      <data key="tradition">${xml(n.tradition.id)}</data>');
      buf.writeln('      <data key="stratum">${xml(n.datingStratum.id)}</data>');
      buf.writeln('    </node>');
    }
    for (final e in edges) {
      buf.writeln(
        '    <edge id="${xml(e.id)}" source="${xml(e.sourceId)}" target="${xml(e.targetId)}">',
      );
      buf.writeln('      <data key="kind">${xml(e.kind.id)}</data>');
      buf.writeln('      <data key="rarity">${e.rarityScore.toStringAsFixed(3)}</data>');
      buf.writeln('    </edge>');
    }
    buf.writeln('  </graph>');
    buf.writeln('</graphml>');
    return buf.toString();
  }

  /// Exports the graph as Graphviz DOT.
  String toDot() {
    String q(String s) => '"${s.replaceAll('"', '\\"')}"';
    final buf = StringBuffer()
      ..writeln('digraph IntertextReception {')
      ..writeln('  rankdir=LR;');
    for (final n in nodes.values) {
      buf.writeln('  ${q(n.id)} [label=${q('${n.label}\\n(${n.dateRangeLabel})')}];');
    }
    for (final e in edges) {
      buf.writeln(
        '  ${q(e.sourceId)} -> ${q(e.targetId)} [label=${q('${e.kind.id} (${e.rarityScore.toStringAsFixed(2)})')}];',
      );
    }
    buf.writeln('}');
    return buf.toString();
  }

  /// Renders a concise Markdown scholarly report including guardrail audit.
  String toMarkdown() {
    final findings = auditGuardrails();
    final buf = StringBuffer()
      ..writeln('# Cross-Tradition Intertextual Reception Graph')
      ..writeln()
      ..writeln('- Nodes: ${nodes.length}')
      ..writeln('- Typed edges: ${edges.length}')
      ..writeln('- Methodological guardrail findings: ${findings.length}')
      ..writeln()
      ..writeln('## Typed Links')
      ..writeln('| Source | Target | Relation | Rarity | Motif |')
      ..writeln('| --- | --- | --- | ---: | --- |');
    for (final e in edges) {
      final sLabel = nodes[e.sourceId]?.label ?? e.sourceId;
      final tLabel = nodes[e.targetId]?.label ?? e.targetId;
      buf.writeln(
        '| $sLabel (`${e.sourceId}`) | $tLabel (`${e.targetId}`) | `${e.kind.id}` | '
        '${e.rarityScore.toStringAsFixed(2)} | ${e.motif} |',
      );
    }
    if (findings.isNotEmpty) {
      buf.writeln();
      buf.writeln('## Methodological Guardrails');
      for (final f in findings) {
        buf.writeln(
          '- **[${f.severity.name.toUpperCase()} · ${f.kind.name}]** (`${f.edgeId}`): ${f.message}',
        );
      }
    }
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'nodeCount': nodes.length,
    'edgeCount': edges.length,
    'nodes': [for (final n in nodes.values) n.toJson()],
    'edges': [for (final e in edges) e.toJson()],
    'guardrails': [for (final f in auditGuardrails()) f.toJson()],
  };
}

final _quranRefPattern = RegExp(r'(?:quran:)?(\d{1,3})[:.](\d{1,3})');
final _quranNodeRangePattern = RegExp(r'^quran:(\d{1,3}):(\d{1,3})(?:-(\d{1,3}))?$');

(int, int)? _normalizeQuranRef(String raw) {
  final m = _quranRefPattern.firstMatch(raw.trim());
  if (m == null) return null;
  final s = int.tryParse(m[1]!);
  final a = int.tryParse(m[2]!);
  if (s == null || a == null) return null;
  return (s, a);
}

bool _quranNodeCovers(String nodeId, int sura, int ayah) {
  final m = _quranNodeRangePattern.firstMatch(nodeId);
  if (m == null) return false;
  final ns = int.parse(m[1]!);
  final start = int.parse(m[2]!);
  final end = m[3] == null ? start : int.parse(m[3]!);
  return ns == sura && ayah >= start && ayah <= end;
}

/// Curated scholarly seed graph demonstrating canonical cross-tradition IDs,
/// typed edges (`polemical_reworking`, `shared_oral_motif`, `allusion`,
/// `exegetical_reception`), multi-hop chains (Hebrew Bible → Rabbinic/Syriac →
/// Quran → Classical Tafsīr), AND an explicitly flagged post-7th-c. dating
/// stratum (*Pirqei de-Rabbi Eliezer*) for anachronism guardrail verification.
final IntertextGraph canonicalCrossTraditionGraph = IntertextGraph(
  nodes: const [
    // --- Shema / Nicene Creed ↔ Q 112 (polemical reworking) ---
    IntertextNode(
      id: 'sefaria:Deuteronomy.6.4',
      label: 'Deuteronomy 6:4 (Shema Israel)',
      tradition: IntertextTradition.hebrewBible,
      language: 'hbo',
      terminusPostQuem: -650,
      terminusAnteQuem: -450,
      sourceCorpus: 'Sefaria / BHSA',
      licence: 'Public Domain',
      excerpt: 'שְׁמַע יִשְׂרָאֵל יְהוָה אֱלֹהֵינוּ יְהוָה אֶחָד',
    ),
    IntertextNode(
      id: 'urn:cts:greekLit:tlg2042.nicene:1',
      label: 'Niceno-Constantinopolitan Creed (325/381 CE)',
      tradition: IntertextTradition.patristicGreek,
      language: 'grc',
      terminusPostQuem: 325,
      terminusAnteQuem: 381,
      sourceCorpus: 'First1KGreek / Patristics',
      licence: 'Public Domain',
      excerpt: 'γεννηθέντα οὐ ποιηθέντα, ὁμοούσιον τῷ Πατρί',
    ),
    IntertextNode(
      id: 'quran:112:1-4',
      label: 'Q 112:1–4 (Sūrat al-Iḫlāṣ)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
      excerpt: 'قُلْ هُوَ اللَّهُ أَحَدٌ ... لَمْ يَلِدْ وَلَمْ يُولَدْ',
    ),

    // --- Seven Sleepers / Youths of Ephesus ↔ Q 18:9–26 → al-Ṭabarī ---
    IntertextNode(
      id: 'http://syriaca.org/work/1148',
      label: 'Jacob of Serugh, Memra on the Youths of Ephesus',
      tradition: IntertextTradition.syriac,
      language: 'syr',
      terminusPostQuem: 480,
      terminusAnteQuem: 521,
      sourceCorpus: 'Syriaca.org / Digital Syriac Corpus',
      licence: 'CC-BY-4.0',
    ),
    IntertextNode(
      id: 'quran:18:9-26',
      label: 'Q 18:9–26 (Aṣḥāb al-Kahf)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),
    IntertextNode(
      id: 'openiti:0310Tabari.JamiBayan@18:9',
      label: 'al-Ṭabarī, Ǧāmiʿ al-Bayān on Q 18:9–26',
      tradition: IntertextTradition.classicalTafsir,
      language: 'ar',
      terminusPostQuem: 883,
      terminusAnteQuem: 923,
      sourceCorpus: 'OpenITI / KITAB',
      licence: 'CC-BY-NC-SA-4.0',
    ),

    // --- Alexander Legend ↔ Q 18:83–98 ---
    IntertextNode(
      id: 'http://syriaca.org/work/8599',
      label: 'Syriac Alexander Legend (Neṣḥānā d-Aleksandros)',
      tradition: IntertextTradition.syriac,
      language: 'syr',
      terminusPostQuem: 628,
      terminusAnteQuem: 630,
      sourceCorpus: 'Syriaca.org / Corpus Coranicum TUK',
    ),
    IntertextNode(
      id: 'quran:18:83-98',
      label: 'Q 18:83–98 (Ḏū l-Qarnayn & Gog/Magog Barrier)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),

    // --- m. Sanhedrin 4:5 ↔ Q 5:32 → al-Ṭabarī ---
    IntertextNode(
      id: 'sefaria:Genesis.4.10',
      label: 'Genesis 4:10 (Bloods of Abel)',
      tradition: IntertextTradition.hebrewBible,
      language: 'hbo',
      terminusPostQuem: -600,
      terminusAnteQuem: -400,
      sourceCorpus: 'Sefaria / BHSA',
      licence: 'Public Domain',
    ),
    IntertextNode(
      id: 'sefaria:Mishnah_Sanhedrin.4.5',
      label: 'Mishnah Sanhedrin 4:5 (Saving a Single Soul)',
      tradition: IntertextTradition.rabbinic,
      language: 'hbo',
      terminusPostQuem: 180,
      terminusAnteQuem: 220,
      sourceCorpus: 'Sefaria Open Data',
      licence: 'Public Domain',
    ),
    IntertextNode(
      id: 'quran:5:32',
      label: 'Q 5:32 (Saving One Life = Saving All Humankind)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),
    IntertextNode(
      id: 'openiti:0310Tabari.JamiBayan@5:32',
      label: 'al-Ṭabarī, Ǧāmiʿ al-Bayān on Q 5:32',
      tradition: IntertextTradition.classicalTafsir,
      language: 'ar',
      terminusPostQuem: 883,
      terminusAnteQuem: 923,
      sourceCorpus: 'OpenITI / KITAB',
      licence: 'CC-BY-NC-SA-4.0',
    ),

    // --- Abraham smashing idols: Genesis Rabbah 38:13 ↔ Q 21:51–70 ---
    IntertextNode(
      id: 'sefaria:Bereishit_Rabbah.38.13',
      label: 'Genesis Rabbah 38:13 (Abraham Smashing the Idols)',
      tradition: IntertextTradition.rabbinic,
      language: 'arc',
      terminusPostQuem: 400,
      terminusAnteQuem: 500,
      sourceCorpus: 'Sefaria Open Data',
    ),
    IntertextNode(
      id: 'quran:21:51-70',
      label: 'Q 21:51–70 (Abraham, the Idols, and the Fire)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),

    // --- Infancy Gospel of Thomas (clay birds) ↔ Q 3:49 / 5:110 ---
    IntertextNode(
      id: 'urn:cts:greekLit:tlg1443.infancyThomas:2.2',
      label: 'Infancy Gospel of Thomas 2:2–4 (Clay Birds Made Alive)',
      tradition: IntertextTradition.apocrypha,
      language: 'grc',
      terminusPostQuem: 140,
      terminusAnteQuem: 200,
      sourceCorpus: 'First1KGreek / Apocrypha',
    ),
    IntertextNode(
      id: 'quran:3:49',
      label: 'Q 3:49 (Jesus Fashioning Clay Birds by God’s Leave)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),

    // --- Ps 37:29 ↔ Q 21:105 (explicit Zabūr citation) ---
    IntertextNode(
      id: 'sefaria:Psalms.37.29',
      label: 'Psalm 37:29 (The Righteous Shall Inherit the Land)',
      tradition: IntertextTradition.hebrewBible,
      language: 'hbo',
      terminusPostQuem: -600,
      terminusAnteQuem: -200,
      sourceCorpus: 'Sefaria / BHSA',
      licence: 'Public Domain',
    ),
    IntertextNode(
      id: 'quran:21:105',
      label: 'Q 21:105 (Explicit Quotation of the Zabūr)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),

    // --- Genesis 22 ↔ Q 37:100–111 → al-Ṭabarī (multi-hop) ---
    IntertextNode(
      id: 'sefaria:Genesis.22.1-19',
      label: 'Genesis 22:1–19 (Aqedah / Binding of Isaac)',
      tradition: IntertextTradition.hebrewBible,
      language: 'hbo',
      terminusPostQuem: -600,
      terminusAnteQuem: -400,
      sourceCorpus: 'Sefaria / BHSA',
      licence: 'Public Domain',
    ),
    IntertextNode(
      id: 'quran:37:100-111',
      label: 'Q 37:100–111 (Abraham’s Vision & Redemption of the Son)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),
    IntertextNode(
      id: 'openiti:0310Tabari.JamiBayan@37:102',
      label: 'al-Ṭabarī, Ǧāmiʿ al-Bayān on Q 37:102 (Isḥāq vs. Ismāʿīl debate)',
      tradition: IntertextTradition.classicalTafsir,
      language: 'ar',
      terminusPostQuem: 883,
      terminusAnteQuem: 923,
      sourceCorpus: 'OpenITI / KITAB',
      licence: 'CC-BY-NC-SA-4.0',
    ),

    // --- Post-7th-century Rabbinic stratum (Pirqei de-Rabbi Eliezer):
    // Deliberately modeled with post-Quranic dating (750–850 CE) to illustrate
    // reverse/mutual reception rather than pre-Quranic dependence! ---
    IntertextNode(
      id: 'quran:5:31',
      label: 'Q 5:31 (Raven Demonstrating Burial of Abel)',
      tradition: IntertextTradition.quran,
      language: 'ar',
      terminusPostQuem: 610,
      terminusAnteQuem: 632,
      sourceCorpus: 'Quran',
    ),
    IntertextNode(
      id: 'sefaria:Pirkei_DeRabbi_Eliezer.21',
      label: 'Pirqei de-Rabbi Eliezer 21 (Raven Showing Adam Burial — 8th–9th c. CE)',
      tradition: IntertextTradition.rabbinic,
      language: 'hbo',
      terminusPostQuem: 750,
      terminusAnteQuem: 850,
      sourceCorpus: 'Sefaria Open Data',
    ),
  ],
  edges: const [
    IntertextEdge(
      id: 'edge-shema-q112',
      sourceId: 'sefaria:Deuteronomy.6.4',
      targetId: 'quran:112:1-4',
      kind: IntertextEdgeKind.allusion,
      motif: 'Strict divine unity (ʾeḥād / ʾaḥad)',
      evidence: 'Lexical & liturgical echo of Shema ʾeḥād in Q 112:1 qul huwa llāhu ʾaḥad.',
      rarityScore: 0.88,
      sourceDataset: 'Corpus Coranicum TUK',
      oralCirculationNote:
          'Liturgical formula circulating orally across Arabian Jewish communities.',
    ),
    IntertextEdge(
      id: 'edge-nicene-q112',
      sourceId: 'urn:cts:greekLit:tlg2042.nicene:1',
      targetId: 'quran:112:1-4',
      kind: IntertextEdgeKind.polemicalReworking,
      motif: 'Anti-Nicene negation of divine begetting (lam yalid wa-lam yūlad)',
      evidence:
          'Direct conceptual inversion of Nicene γεννηθέντα οὐ ποιηθέντα (begotten, not made).',
      rarityScore: 0.94,
      sourceDataset: 'Corpus Coranicum TUK',
      oralCirculationNote: 'Oral engagement with Syriac/Greek Christological credal formulas.',
    ),
    IntertextEdge(
      id: 'edge-ephesus-q18',
      sourceId: 'http://syriaca.org/work/1148',
      targetId: 'quran:18:9-26',
      kind: IntertextEdgeKind.sharedOralMotif,
      motif: 'Seven Sleepers / Youths of Ephesus awakening in the cave',
      evidence: 'Distinctive cave-sleep, miraculous preservation, and coin-purchase narrative arc.',
      rarityScore: 0.96,
      sourceDataset: 'Corpus Coranicum TUK / Syriaca.org',
      oralCirculationNote:
          'Widely circulated Syriac homiletic legend across late-antique Near East.',
    ),
    IntertextEdge(
      id: 'edge-q18-tabari',
      sourceId: 'quran:18:9-26',
      targetId: 'openiti:0310Tabari.JamiBayan@18:9',
      kind: IntertextEdgeKind.exegeticalReception,
      motif: 'Identification of Ephesus, Decius, and names of the Sleepers in classical tafsīr',
      evidence:
          'al-Ṭabarī transmits late-antique Syriac/Christian details via Ibn ʿAbbās and Wahb b. Munabbih.',
      rarityScore: 0.92,
      sourceDataset: 'OpenITI / KITAB',
    ),
    IntertextEdge(
      id: 'edge-alexander-q18',
      sourceId: 'http://syriaca.org/work/8599',
      targetId: 'quran:18:83-98',
      kind: IntertextEdgeKind.sharedOralMotif,
      motif: 'Two-Horned king building an iron/copper gate against Gog and Magog',
      evidence:
          'Close structural parallel with contemporaneous c. 629–630 CE Syriac Alexander Legend.',
      rarityScore: 0.97,
      sourceDataset: 'Corpus Coranicum TUK',
      oralCirculationNote:
          'Contemporaneous 7th-century circulation; exact chronological priority debated.',
    ),
    IntertextEdge(
      id: 'edge-gen4-sanhedrin',
      sourceId: 'sefaria:Genesis.4.10',
      targetId: 'sefaria:Mishnah_Sanhedrin.4.5',
      kind: IntertextEdgeKind.exegeticalReception,
      motif: 'Plural "bloods" (dəmê) of Abel interpreted as all potential descendants',
      evidence: 'Explicit midrashic derivation in Mishnah Sanhedrin 4:5 from Gen 4:10.',
      rarityScore: 0.95,
      sourceDataset: 'Sefaria Open Data',
    ),
    IntertextEdge(
      id: 'edge-sanhedrin-q5',
      sourceId: 'sefaria:Mishnah_Sanhedrin.4.5',
      targetId: 'quran:5:32',
      kind: IntertextEdgeKind.allusion,
      motif: 'Destroying or saving one human life equals destroying or saving an entire world',
      evidence:
          'Q 5:32 explicitly frames the maxim as "prescribed for the Children of Israel" right after Cain/Abel.',
      rarityScore: 0.96,
      sourceDataset: 'Corpus Coranicum TUK / Sefaria',
      oralCirculationNote: 'Rabbinic homiletic maxim transmitted in oral/synagogal discourse.',
    ),
    IntertextEdge(
      id: 'edge-q5-tabari',
      sourceId: 'quran:5:32',
      targetId: 'openiti:0310Tabari.JamiBayan@5:32',
      kind: IntertextEdgeKind.exegeticalReception,
      motif: 'Classical tafsīr commentary on Q 5:32 and Cain/Abel traditions',
      evidence: 'al-Ṭabarī collects exegetical reports contextualizing the Israelite decree.',
      rarityScore: 0.85,
      sourceDataset: 'OpenITI / KITAB',
    ),
    IntertextEdge(
      id: 'edge-genrab-q21',
      sourceId: 'sefaria:Bereishit_Rabbah.38.13',
      targetId: 'quran:21:51-70',
      kind: IntertextEdgeKind.sharedOralMotif,
      motif:
          'Abraham smashing his father’s idols, leaving the largest intact, and surviving the fire',
      evidence:
          'Distinctive anti-idolatry polemic and fiery furnace deliverance shared with Genesis Rabbah 38:13.',
      rarityScore: 0.95,
      sourceDataset: 'Corpus Coranicum TUK / Sefaria',
      oralCirculationNote:
          'Midrashic narrative circulating orally across late-antique Arabian communities.',
    ),
    IntertextEdge(
      id: 'edge-thomas-q3',
      sourceId: 'urn:cts:greekLit:tlg1443.infancyThomas:2.2',
      targetId: 'quran:3:49',
      kind: IntertextEdgeKind.sharedOralMotif,
      motif: 'Child Jesus fashioning birds from clay and breathing life into them',
      evidence:
          'Distinctive apocryphal miracle attested in Infancy Gospel of Thomas 2 and re-theologized "by God’s permission" in Q 3:49.',
      rarityScore: 0.97,
      sourceDataset: 'Corpus Coranicum TUK / First1KGreek',
      oralCirculationNote: 'Syriac/Arabic oral apocryphal circulation.',
    ),
    IntertextEdge(
      id: 'edge-ps37-q21',
      sourceId: 'sefaria:Psalms.37.29',
      targetId: 'quran:21:105',
      kind: IntertextEdgeKind.allusion,
      motif: 'The righteous servants shall inherit the earth (explicitly attributed to al-Zabūr)',
      evidence:
          'One of the closest explicit scriptural citations in the Quran: "We wrote in the Zabūr after the reminder...".',
      rarityScore: 0.95,
      sourceDataset: 'Corpus Coranicum TUK / Sefaria',
    ),
    IntertextEdge(
      id: 'edge-gen22-q37',
      sourceId: 'sefaria:Genesis.22.1-19',
      targetId: 'quran:37:100-111',
      kind: IntertextEdgeKind.allusion,
      motif: 'Abraham’s trial, willing son, and miraculous ransom',
      evidence:
          'Shared narrative structure of sacrifice trial and substitution, with Quranic emphasis on the son’s active consent.',
      rarityScore: 0.93,
      sourceDataset: 'Corpus Coranicum TUK',
    ),
    IntertextEdge(
      id: 'edge-q37-tabari',
      sourceId: 'quran:37:100-111',
      targetId: 'openiti:0310Tabari.JamiBayan@37:102',
      kind: IntertextEdgeKind.exegeticalReception,
      motif: 'Early Islamic exegetical debate identifying the unnamed son (Isḥāq vs. Ismāʿīl)',
      evidence: 'al-Ṭabarī preserves both Isrāʾīliyyāt/Isḥāq and Ismāʿīl transmission chains.',
      rarityScore: 0.90,
      sourceDataset: 'OpenITI / KITAB',
    ),
    IntertextEdge(
      id: 'edge-q5-pre21',
      sourceId: 'quran:5:31',
      targetId: 'sefaria:Pirkei_DeRabbi_Eliezer.21',
      kind: IntertextEdgeKind.sharedOralMotif,
      motif:
          'Raven demonstrating burial of Abel (post-7th-c. Rabbinic parallel / potential Islamic-era exchange)',
      evidence:
          'Pirqei de-Rabbi Eliezer (8th–9th c. CE) postdates the Quran; direction is Quranic-era → PRE or shared late-antique folklore, NOT PRE → Quran.',
      rarityScore: 0.94,
      sourceDataset: 'Sefaria / Dating-Strata Audit',
      oralCirculationNote:
          'Explicitly oriented chronologically (610–632 CE → 750–850 CE) to avoid anachronism.',
    ),
  ],
);

// ===========================================================================
// Layer 1: Structured Narrative Motif Index & Translation-Pivot Discovery
// ===========================================================================

/// A distinctive late-antique narrative or liturgical motif used in Layer 1
/// discovery to cut through generic monotheistic similarity (anti-parallelomania).
class NarrativeMotif {
  const NarrativeMotif({
    required this.id,
    required this.title,
    required this.rarityWeight,
    required this.keywords,
    required this.traditions,
    this.quranLoci = const [],
  });

  final String id;
  final String title;
  final double rarityWeight;

  /// Multilingual (English / German / French / Arabic / transliterated) trigger cues.
  final List<String> keywords;
  final List<IntertextTradition> traditions;
  final List<String> quranLoci;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'rarityWeight': rarityWeight,
    'traditions': [for (final t in traditions) t.id],
    'quranLoci': quranLoci,
  };
}

/// Curated index of 16 high-distinctiveness cross-tradition narrative motifs.
const List<NarrativeMotif> narrativeMotifIndex = [
  NarrativeMotif(
    id: 'seven-sleepers',
    title: 'Seven Sleepers / Youths of Ephesus in the Cave',
    rarityWeight: 0.97,
    keywords: [
      'cave',
      'sleepers',
      'ephesus',
      'slumber',
      'höhle',
      'siebenschläfer',
      'caverne',
      'الكهف',
      'الرقيم',
    ],
    traditions: [
      IntertextTradition.syriac,
      IntertextTradition.quran,
      IntertextTradition.classicalTafsir,
    ],
    quranLoci: ['18:9-26'],
  ),
  NarrativeMotif(
    id: 'alexander-barrier',
    title: 'Alexander / Ḏū l-Qarnayn and the Iron Barrier (Gog & Magog)',
    rarityWeight: 0.97,
    keywords: [
      'gog',
      'magog',
      'iron',
      'barrier',
      'molten copper',
      'two-horned',
      'qarnayn',
      'أجوج',
      'مأجوج',
      'القرنين',
      'ردما',
    ],
    traditions: [
      IntertextTradition.syriac,
      IntertextTradition.quran,
      IntertextTradition.classicalTafsir,
    ],
    quranLoci: ['18:83-98'],
  ),
  NarrativeMotif(
    id: 'abraham-idols-fire',
    title: 'Abraham Smashing the Idols & Deliverance from the Furnace',
    rarityWeight: 0.95,
    keywords: [
      'idols',
      'smashed',
      'fragments',
      'furnace',
      'cool and safe',
      'götzen',
      'أصنام',
      'جذاذا',
      'بردا وسلاما',
    ],
    traditions: [
      IntertextTradition.rabbinic,
      IntertextTradition.quran,
      IntertextTradition.classicalTafsir,
    ],
    quranLoci: ['21:51-70'],
  ),
  NarrativeMotif(
    id: 'clay-birds',
    title: 'Infancy Miracle: Fashioning Birds from Clay',
    rarityWeight: 0.98,
    keywords: [
      'clay',
      'bird',
      'birds',
      'breathe',
      'sparrows',
      'ton',
      'vögel',
      'الطين',
      'كهية الطير',
      'طير',
    ],
    traditions: [IntertextTradition.apocrypha, IntertextTradition.quran],
    quranLoci: ['3:49', '5:110'],
  ),
  NarrativeMotif(
    id: 'saving-one-life',
    title: 'Saving a Single Life Equals Saving All Humankind',
    rarityWeight: 0.96,
    keywords: [
      'single soul',
      'one life',
      'all mankind',
      'all humankind',
      'entire world',
      'children of israel',
      'نفسا',
      'الناس جميعا',
    ],
    traditions: [IntertextTradition.rabbinic, IntertextTradition.quran],
    quranLoci: ['5:32'],
  ),
  NarrativeMotif(
    id: 'sinai-canopy',
    title: 'Mount Sinai Suspended Above Israel Like a Canopy',
    rarityWeight: 0.96,
    keywords: [
      'mountain',
      'canopy',
      'over them',
      'shadow',
      'sinai',
      'berg',
      'الطور',
      'ظلة',
      'فوقهم',
    ],
    traditions: [IntertextTradition.rabbinic, IntertextTradition.quran],
    quranLoci: ['2:63', '7:171'],
  ),
  NarrativeMotif(
    id: 'raven-burial',
    title: 'Raven Demonstrating the Burial of Abel',
    rarityWeight: 0.96,
    keywords: ['raven', 'crow', 'scratching', 'bury', 'corpse', 'rabe', 'غراب', 'غرابا', 'سوأة'],
    traditions: [
      IntertextTradition.rabbinic,
      IntertextTradition.quran,
      IntertextTradition.classicalTafsir,
    ],
    quranLoci: ['5:31'],
  ),
  NarrativeMotif(
    id: 'camel-needle',
    title: 'Camel Passing Through the Eye of a Needle',
    rarityWeight: 0.96,
    keywords: ['camel', 'needle', 'eye of a needle', 'nadelöhr', 'kamel', 'الجمل', 'سم الخياط'],
    traditions: [IntertextTradition.newTestament, IntertextTradition.quran],
    quranLoci: ['7:40'],
  ),
  NarrativeMotif(
    id: 'palm-tree-mary',
    title: 'Palm Tree and Stream Providing for Mary at Birth',
    rarityWeight: 0.95,
    keywords: [
      'palm tree',
      'palm-tree',
      'dates',
      'rivulet',
      'stream',
      'palme',
      'النخلة',
      'رطبا',
      'سريا',
    ],
    traditions: [IntertextTradition.apocrypha, IntertextTradition.quran],
    quranLoci: ['19:22-26'],
  ),
  NarrativeMotif(
    id: 'sheba-hoopoe-glass',
    title: 'Solomon, the Hoopoe, and Queen of Sheba’s Crystal Pavement',
    rarityWeight: 0.96,
    keywords: [
      'sheba',
      'saba',
      'hoopoe',
      'pavement',
      'glass',
      'crystal',
      'wiedehopf',
      'سبأ',
      'الهدهد',
      'قوارير',
    ],
    traditions: [
      IntertextTradition.hebrewBible,
      IntertextTradition.rabbinic,
      IntertextTradition.quran,
    ],
    quranLoci: ['27:20-44'],
  ),
  NarrativeMotif(
    id: 'golden-calf-lowing',
    title: 'Golden Calf Emitting a Lowing Sound',
    rarityWeight: 0.94,
    keywords: ['golden calf', 'calf', 'lowing', 'samiri', 'kalb', 'العجل', 'خوار', 'السامري'],
    traditions: [
      IntertextTradition.hebrewBible,
      IntertextTradition.rabbinic,
      IntertextTradition.quran,
    ],
    quranLoci: ['20:85-97'],
  ),
  NarrativeMotif(
    id: 'anti-nicene-unity',
    title: 'Shema / Anti-Nicene Divine Unity (Unbegotten & Unbegetting)',
    rarityWeight: 0.94,
    keywords: [
      'begets',
      'begotten',
      'neither begets',
      'unbegotten',
      'equal unto him',
      'gezeugt',
      'يلد',
      'يولد',
      'أحد',
      'الصمد',
    ],
    traditions: [
      IntertextTradition.hebrewBible,
      IntertextTradition.patristicGreek,
      IntertextTradition.quran,
    ],
    quranLoci: ['112:1-4'],
  ),
  NarrativeMotif(
    id: 'righteous-inherit-earth',
    title: 'The Righteous Shall Inherit the Earth (Psalms / Zabūr)',
    rarityWeight: 0.93,
    keywords: [
      'psalms',
      'zabur',
      'inherit the earth',
      'righteous servants',
      'land erben',
      'الزبور',
      'يرثها',
      'الصالحون',
    ],
    traditions: [IntertextTradition.hebrewBible, IntertextTradition.quran],
    quranLoci: ['21:105'],
  ),
  NarrativeMotif(
    id: 'jonah-fish-gourd',
    title: 'Jonah, the Great Fish, and the Gourd Plant',
    rarityWeight: 0.94,
    keywords: [
      'jonah',
      'yunus',
      'whale',
      'great fish',
      'gourd',
      'kürbis',
      'يونس',
      'الحوت',
      'يقطين',
    ],
    traditions: [IntertextTradition.hebrewBible, IntertextTradition.quran],
    quranLoci: ['37:139-148'],
  ),
  NarrativeMotif(
    id: 'aqedah-ransom',
    title: 'Abraham’s Trial and Ransom of the Son',
    rarityWeight: 0.92,
    keywords: [
      'sacrifice',
      'ransomed',
      'slaughter',
      'abraham',
      'isaac',
      'ishmael',
      'opfer',
      'ذبح',
      'فديناه',
    ],
    traditions: [
      IntertextTradition.hebrewBible,
      IntertextTradition.rabbinic,
      IntertextTradition.quran,
      IntertextTradition.classicalTafsir,
    ],
    quranLoci: ['37:100-111'],
  ),
  NarrativeMotif(
    id: 'burning-bush-tuwa',
    title: 'Moses at the Burning Bush & Sacred Valley',
    rarityWeight: 0.93,
    keywords: [
      'sandals',
      'shoes',
      'sacred valley',
      'burning bush',
      'fire',
      'tuwa',
      'dornbusch',
      'نعليك',
      'طوى',
      'نارا',
    ],
    traditions: [IntertextTradition.hebrewBible, IntertextTradition.quran],
    quranLoci: ['20:9-14'],
  ),
];

/// Extracts structured distinctive narrative motifs matched in [text] (English,
/// German, French, or Arabic).
List<({NarrativeMotif motif, List<String> matchedKeywords})> extractNarrativeMotifs(String text) {
  final lower = stripSemiticMarks(text).toLowerCase();
  final hits = <({NarrativeMotif motif, List<String> matchedKeywords})>[];
  for (final motif in narrativeMotifIndex) {
    final matched = <String>[
      for (final kw in motif.keywords)
        if (lower.contains(stripSemiticMarks(kw).toLowerCase())) kw,
    ];
    if (matched.length >= 2 || (matched.length == 1 && matched.first.length >= 6)) {
      hits.add((motif: motif, matchedKeywords: matched));
    }
  }
  hits.sort((a, b) => b.matchedKeywords.length.compareTo(a.matchedKeywords.length));
  return hits;
}

/// Ubiquitous English/German/French monotheistic & function stop-words
/// suppressed in Layer 1 translation-pivot scoring to prevent parallelomania.
const Set<String> _pivotStopWords = {
  // Function words
  'the', 'and', 'that', 'have', 'for', 'not', 'with', 'you', 'this', 'but', 'his', 'from', 'they',
  'say', 'said', 'she', 'will', 'one', 'all', 'would', 'there', 'their', 'what', 'out', 'about',
  'who', 'when', 'make', 'can', 'him', 'into', 'your', 'them', 'then', 'unto', 'thee', 'thou',
  'thy', 'shall', 'hath', 'upon', 'were', 'was', 'are', 'which', 'verily', 'indeed', 'behold',
  'der', 'die', 'das', 'und', 'ein', 'eine', 'nicht', 'mit', 'von', 'auf', 'dem', 'den', 'des',
  'les', 'une', 'que', 'qui', 'dans', 'pour', 'pas', 'sur', 'avec', 'est', 'sont',
  // Ubiquitous monotheistic tropes (anti-parallelomania!)
  'god', 'lord', 'allah', 'mercy', 'merciful', 'compassionate', 'praise', 'glory', 'heaven',
  'heavens', 'earth', 'day', 'days', 'judgment', 'believe', 'believers', 'righteous', 'wicked',
  'people', 'man', 'men', 'hand', 'hands', 'heart', 'hearts', 'truth', 'evil', 'good', 'great',
  'king', 'servant', 'servants', 'word', 'words', 'way', 'light', 'darkness', 'fire', 'water',
  'gott', 'herr', 'himmel', 'erde', 'tag', 'tage', 'volk', 'mensch', 'menschen', 'licht',
  'dieu', 'seigneur', 'ciel', 'terre', 'jour', 'peuple', 'homme', 'hommes',
};

final _latinWordRe = RegExp(r'[a-zA-ZäöüÄÖÜßéèêàâîôûç]{3,}');

Set<String> _distinctivePivotTerms(String text) {
  final out = <String>{};
  for (final m in _latinWordRe.allMatches(text.toLowerCase())) {
    final w = m[0]!;
    if (!_pivotStopWords.contains(w)) out.add(w);
  }
  return out;
}

/// One cross-tradition candidate parallel discovered by Layer 1 (translation-pivot
/// distinctive TF-IDF + motif tagging) + Layer 2 (Semitic cognate boost).
class CrossTraditionCandidate {
  const CrossTraditionCandidate({
    required this.targetPackId,
    required this.targetRef,
    required this.targetText,
    required this.score,
    required this.sharedDistinctiveTerms,
    required this.sharedMotifs,
    required this.cognateMatches,
    required this.parallelomaniaRisk,
  });

  final String targetPackId;
  final String targetRef;
  final String targetText;
  final double score;
  final List<String> sharedDistinctiveTerms;
  final List<String> sharedMotifs;
  final List<CognateAlignmentMatch> cognateMatches;
  final String parallelomaniaRisk;

  Map<String, Object?> toJson() => {
    'targetPackId': targetPackId,
    'targetRef': targetRef,
    'targetText': targetText,
    'score': (score * 1000).round() / 1000,
    'sharedDistinctiveTerms': sharedDistinctiveTerms,
    'sharedMotifs': sharedMotifs,
    if (cognateMatches.isNotEmpty) 'cognates': [for (final c in cognateMatches) c.toJson()],
    'parallelomaniaRisk': parallelomaniaRisk,
  };
}

/// Reciprocal rank fusion for two retrieval methods on the same passages.
/// Repeated rows in one method get a single vote. Keys must include the edition.
List<({T key, double score})> fuseIntertextRanks<T extends Object>(
  Iterable<T> symbolic,
  Iterable<T> semantic,
) {
  final scores = <T, double>{};
  for (final ranking in [symbolic, semantic]) {
    for (final (i, key) in ranking.toSet().indexed) {
      scores[key] = (scores[key] ?? 0) + 1 / (20 + i + 1);
    }
  }
  final order = {for (final (i, key) in scores.keys.indexed) key: i};
  return [for (final entry in scores.entries) (key: entry.key, score: entry.value)]..sort((a, b) {
    final score = b.score.compareTo(a.score);
    return score != 0 ? score : order[a.key]!.compareTo(order[b.key]!);
  });
}

/// Discovers candidate non-verbatim cross-tradition parallels between [queryText]
/// (in [queryLanguage]) and every passage in [targetPacks] using:
/// - **Layer 1**: distinctive translation-pivot IDF weighting (suppressing
///   common monotheistic tropes) + structured narrative motif matching.
/// - **Layer 2**: comparative Semitic cognate clustering when both query and
///   target are in Semitic languages (`ar`, `hbo`, `arc`, `syr`, `gez`).
///
/// For dense multilingual embeddings (BGE-M3 / multilingual-e5-large), combine
/// with `folio meaning` / `CrispEmbed` semantic retrieval.
List<CrossTraditionCandidate> discoverCrossTraditionCandidates({
  required String queryText,
  required String queryLanguage,
  required Iterable<Pack> targetPacks,
  int limit = 15,
  double minScore = 0.25,
}) {
  final qTerms = _distinctivePivotTerms(queryText);
  final qMotifs = {for (final h in extractNarrativeMotifs(queryText)) h.motif.id};
  final qSemitic = SemiticLanguage.parse(queryLanguage);

  // Compute document frequency of distinctive pivot terms across all target passages for IDF.
  var totalDocs = 0;
  final df = <String, int>{};
  final packPassages = <(Pack, int, String, Set<String>)>[];

  for (final pack in targetPacks) {
    final isLatinPivot = const {'en', 'de', 'fr', 'la', 'es', 'it'}.contains(pack.info.language);
    for (var i = 0; i < pack.passageCount; i++) {
      final body = pack.passageText(i);
      if (body.trim().isEmpty) continue;
      totalDocs++;
      final terms = isLatinPivot ? _distinctivePivotTerms(body) : const <String>{};
      for (final t in terms) {
        df[t] = (df[t] ?? 0) + 1;
      }
      packPassages.add((pack, i, body, terms));
    }
  }
  if (totalDocs == 0) return const [];

  final results = <CrossTraditionCandidate>[];
  for (final (pack, idx, body, tTerms) in packPassages) {
    // 1. Translation-pivot distinctive TF-IDF overlap
    final shared = qTerms.intersection(tTerms).toList()..sort();
    var idfSum = 0.0;
    for (final term in shared) {
      idfSum += math.log((totalDocs + 1) / ((df[term] ?? 0) + 1)) + 1.0;
    }
    final pivotScore = shared.isEmpty ? 0.0 : (idfSum / (idfSum + 4.0));

    // 2. Structured motif overlap
    final tMotifs = extractNarrativeMotifs(body);
    final sharedMotifTitles = <String>[
      for (final h in tMotifs)
        if (qMotifs.contains(h.motif.id)) h.motif.title,
    ];
    final motifScore = sharedMotifTitles.isEmpty ? 0.0 : 0.75;

    // 3. Layer 2 Semitic cognate cluster boost
    final tSemitic = SemiticLanguage.parse(pack.info.language);
    var cognates = const <CognateAlignmentMatch>[];
    var cognateScore = 0.0;
    if (qSemitic != null && tSemitic != null) {
      final cog = alignSemiticCognates(queryText, qSemitic, body, tSemitic);
      cognates = cog.matches.where((m) => !m.isCommonTrope).toList();
      cognateScore = cog.distinctiveScore;
    }

    final combined = math.min(1.0, pivotScore * 0.55 + motifScore * 0.55 + cognateScore * 0.65);
    if (combined < minScore) continue;

    final risk = (sharedMotifTitles.isNotEmpty || cognates.length >= 2 || shared.length >= 3)
        ? 'low'
        : (shared.length >= 2 || cognates.length == 1 ? 'moderate' : 'high');

    results.add(
      CrossTraditionCandidate(
        targetPackId: pack.info.id,
        targetRef: pack.refs[idx],
        targetText: body,
        score: combined,
        sharedDistinctiveTerms: shared,
        sharedMotifs: sharedMotifTitles,
        cognateMatches: cognates,
        parallelomaniaRisk: risk,
      ),
    );
  }

  results.sort((a, b) => b.score.compareTo(a.score));
  return results.take(limit).toList(growable: false);
}
