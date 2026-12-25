/// Eckhart & Cusanus source-network citation graph (`docs/MEDIEVAL_SOURCES.md`
/// §6, §7, §8 — `MED-07` & `MED-08`).
///
/// Stores explicit typed evidence edges, annotated-copy hand links, and
/// historical-edition OCR comparisons while keeping uncertainty, ownership, and
/// later reception strictly separate from verified direct source influence.
library;

/// Evidentiary classification of a link in the medieval source network.
enum SourceEvidenceType {
  explicitCitation('explicit_citation'),
  verifiedTextualParallel('verified_textual_parallel'),
  possibleEcho('possible_echo'),
  intermediarySource('intermediary_source'),
  ownedCopy('owned_copy'),
  annotatedCopy('annotated_copy'),
  reception('reception'),
  rejected('rejected');

  const SourceEvidenceType(this.wireName);

  final String wireName;

  static SourceEvidenceType fromWireName(String raw) => values.firstWhere(
    (v) => v.wireName == raw || v.name == raw,
    orElse: () => throw FormatException('Unknown source evidence type "$raw"'),
  );
}

/// Confidence rating for a source-network edge.
enum SourceConfidence { high, medium, low, uncertain }

/// Scholarly review state of a source-network edge.
enum SourceEdgeReviewStatus { verified, provisional, disputed, rejected }

/// A hand-specific marginal annotation inside a physical manuscript/codex
/// (e.g. Nicholas of Cusa's marginalia in Cod. Cus. 21).
///
/// Ownership alone never proves reading; this record links an identified hand
/// and folio to an evidence URL.
class AnnotatedHandNote {
  AnnotatedHandNote({
    required this.witnessId,
    required this.handId,
    required this.folio,
    required this.evidenceUrl,
    this.citedWorkId,
    this.note = '',
  }) {
    if (witnessId.trim().isEmpty || handId.trim().isEmpty || folio.trim().isEmpty) {
      throw const FormatException('AnnotatedHandNote requires witnessId, handId, and folio');
    }
    if (evidenceUrl.trim().isEmpty) {
      throw const FormatException('AnnotatedHandNote requires a non-empty evidenceUrl');
    }
  }

  final String witnessId;
  final String handId;
  final String folio;
  final String? citedWorkId;
  final String evidenceUrl;
  final String note;

  Map<String, Object?> toJson() => {
    'witnessId': witnessId,
    'handId': handId,
    'folio': folio,
    'citedWorkId': ?citedWorkId,
    'evidenceUrl': evidenceUrl,
    if (note.isNotEmpty) 'note': note,
  };

  static AnnotatedHandNote fromJson(Map<String, Object?> j) => AnnotatedHandNote(
    witnessId: j['witnessId'] as String? ?? '',
    handId: j['handId'] as String? ?? '',
    folio: j['folio'] as String? ?? '',
    citedWorkId: j['citedWorkId'] as String?,
    evidenceUrl: j['evidenceUrl'] as String? ?? '',
    note: j['note'] as String? ?? '',
  );
}

/// Comparison note between two historical printings of the same corpus
/// (e.g. Cusanus Paris 1514 *Opera* vs. Basel 1565 *Opera*), tracking OCR
/// quality and missing texts without replacing the source witness.
class EditionComparisonNote {
  EditionComparisonNote({
    required this.baseEditionId,
    required this.comparedEditionId,
    required this.workId,
    required this.ocrQuality,
    this.missingSections = const [],
    this.evidenceUrl = '',
    this.note = '',
  }) {
    if (baseEditionId.trim().isEmpty || comparedEditionId.trim().isEmpty || workId.trim().isEmpty) {
      throw const FormatException(
        'EditionComparisonNote requires baseEditionId, comparedEditionId, and workId',
      );
    }
  }

  final String baseEditionId;
  final String comparedEditionId;
  final String workId;

  /// Qualitative or numeric OCR quality note (e.g. `noisy-ia-ocr`, `cer:0.04`).
  final String ocrQuality;
  final List<String> missingSections;
  final String evidenceUrl;
  final String note;

  Map<String, Object?> toJson() => {
    'baseEditionId': baseEditionId,
    'comparedEditionId': comparedEditionId,
    'workId': workId,
    'ocrQuality': ocrQuality,
    if (missingSections.isNotEmpty) 'missingSections': missingSections,
    if (evidenceUrl.isNotEmpty) 'evidenceUrl': evidenceUrl,
    if (note.isNotEmpty) 'note': note,
  };

  static EditionComparisonNote fromJson(Map<String, Object?> j) => EditionComparisonNote(
    baseEditionId: j['baseEditionId'] as String? ?? '',
    comparedEditionId: j['comparedEditionId'] as String? ?? '',
    workId: j['workId'] as String? ?? '',
    ocrQuality: j['ocrQuality'] as String? ?? '',
    missingSections: [...?(j['missingSections'] as List<Object?>?)?.cast<String>()],
    evidenceUrl: j['evidenceUrl'] as String? ?? '',
    note: j['note'] as String? ?? '',
  );
}

/// A directed, evidence-backed citation or transmission edge in the
/// Eckhart/Cusanus source network (`MED-07` / `MED-08`).
///
/// Fails closed if [matchingText] is supplied without [matchingTextCleared]
/// set to `true` (so proprietary critical apparatus text is never embedded),
/// or if a `verified` edge lacks an [evidenceUrl].
class SourceCitationEdge {
  SourceCitationEdge({
    required this.edgeId,
    required this.citingWorkId,
    required this.citingLocus,
    required this.citedWorkId,
    required this.citedLocus,
    required this.evidenceType,
    this.witnessId = '',
    this.folio = '',
    this.handId = '',
    this.intermediaryWorkId,
    this.matchingText = '',
    this.matchingTextCleared = false,
    this.evidenceUrl = '',
    this.confidence = SourceConfidence.uncertain,
    this.reviewStatus = SourceEdgeReviewStatus.provisional,
    this.note = '',
  }) {
    if (edgeId.trim().isEmpty || citingWorkId.trim().isEmpty || citedWorkId.trim().isEmpty) {
      throw const FormatException(
        'SourceCitationEdge requires non-empty edgeId, citingWorkId, and citedWorkId',
      );
    }
    if (matchingText.trim().isNotEmpty && !matchingTextCleared) {
      throw FormatException(
        'Refusing uncleared matchingText on edge "$edgeId": '
        'only explicitly rights-cleared matching text may be stored',
      );
    }
    if (reviewStatus == SourceEdgeReviewStatus.verified && evidenceUrl.trim().isEmpty) {
      throw FormatException('Verified edge "$edgeId" requires a non-empty evidenceUrl');
    }
    if (evidenceType == SourceEvidenceType.intermediarySource &&
        (intermediaryWorkId == null || intermediaryWorkId!.trim().isEmpty)) {
      throw FormatException('Intermediary edge "$edgeId" requires intermediaryWorkId');
    }
  }

  final String edgeId;
  final String citingWorkId;
  final String citingLocus;
  final String citedWorkId;
  final String citedLocus;
  final SourceEvidenceType evidenceType;
  final String witnessId;
  final String folio;
  final String handId;
  final String? intermediaryWorkId;
  final String matchingText;
  final bool matchingTextCleared;
  final String evidenceUrl;
  final SourceConfidence confidence;
  final SourceEdgeReviewStatus reviewStatus;
  final String note;

  /// True only for direct positive source evidence (never ownership alone,
  /// later reception, or rejected hypotheses).
  bool get isDirectSourceEvidence =>
      (evidenceType == SourceEvidenceType.explicitCitation ||
          evidenceType == SourceEvidenceType.verifiedTextualParallel) &&
      reviewStatus != SourceEdgeReviewStatus.rejected;

  Map<String, Object?> toJson() => {
    'edgeId': edgeId,
    'citingWorkId': citingWorkId,
    'citingLocus': citingLocus,
    'citedWorkId': citedWorkId,
    'citedLocus': citedLocus,
    'evidenceType': evidenceType.wireName,
    if (witnessId.isNotEmpty) 'witnessId': witnessId,
    if (folio.isNotEmpty) 'folio': folio,
    if (handId.isNotEmpty) 'handId': handId,
    'intermediaryWorkId': ?intermediaryWorkId,
    if (matchingText.isNotEmpty) 'matchingText': matchingText,
    if (matchingTextCleared) 'matchingTextCleared': true,
    if (evidenceUrl.isNotEmpty) 'evidenceUrl': evidenceUrl,
    'confidence': confidence.name,
    'reviewStatus': reviewStatus.name,
    if (note.isNotEmpty) 'note': note,
  };

  static SourceCitationEdge fromJson(Map<String, Object?> j) {
    final typeName = j['evidenceType'] as String? ?? '';
    final confName = j['confidence'] as String? ?? 'uncertain';
    final reviewName = j['reviewStatus'] as String? ?? 'provisional';
    return SourceCitationEdge(
      edgeId: j['edgeId'] as String? ?? '',
      citingWorkId: j['citingWorkId'] as String? ?? '',
      citingLocus: j['citingLocus'] as String? ?? '',
      citedWorkId: j['citedWorkId'] as String? ?? '',
      citedLocus: j['citedLocus'] as String? ?? '',
      evidenceType: SourceEvidenceType.fromWireName(typeName),
      witnessId: j['witnessId'] as String? ?? '',
      folio: j['folio'] as String? ?? '',
      handId: j['handId'] as String? ?? '',
      intermediaryWorkId: j['intermediaryWorkId'] as String?,
      matchingText: j['matchingText'] as String? ?? '',
      matchingTextCleared: j['matchingTextCleared'] as bool? ?? false,
      evidenceUrl: j['evidenceUrl'] as String? ?? '',
      confidence: SourceConfidence.values.firstWhere(
        (c) => c.name == confName,
        orElse: () => throw FormatException('Unknown confidence "$confName"'),
      ),
      reviewStatus: SourceEdgeReviewStatus.values.firstWhere(
        (r) => r.name == reviewName,
        orElse: () => throw FormatException('Unknown review status "$reviewName"'),
      ),
      note: j['note'] as String? ?? '',
    );
  }
}

/// Source-network graph for Eckhart, Cusanus, Aldobrandinus, and their
/// patristic, Neoplatonic, Dominican, and mystical sources (`MED-07` / `MED-08`).
class SourceNetworkGraph {
  SourceNetworkGraph();

  final Map<String, SourceCitationEdge> _edges = {};
  final List<AnnotatedHandNote> _annotations = [];
  final List<EditionComparisonNote> _comparisons = [];

  Iterable<SourceCitationEdge> get edges => _edges.values;
  List<AnnotatedHandNote> get annotations => List.unmodifiable(_annotations);
  List<EditionComparisonNote> get comparisons => List.unmodifiable(_comparisons);

  void addEdge(SourceCitationEdge edge) {
    if (_edges.containsKey(edge.edgeId)) {
      throw FormatException('Duplicate source edgeId "${edge.edgeId}"');
    }
    _edges[edge.edgeId] = edge;
  }

  void addAnnotation(AnnotatedHandNote note) {
    _annotations.add(note);
  }

  void addComparison(EditionComparisonNote comparison) {
    _comparisons.add(comparison);
  }

  /// Outgoing citation/relationship edges from [citingWorkId].
  List<SourceCitationEdge> outgoingFrom(
    String citingWorkId, {
    Set<SourceEvidenceType>? types,
    bool verifiedOnly = false,
  }) => [
    for (final e in _edges.values)
      if (e.citingWorkId == citingWorkId &&
          (types == null || types.contains(e.evidenceType)) &&
          (!verifiedOnly || e.reviewStatus == SourceEdgeReviewStatus.verified))
        e,
  ];

  /// Incoming edges pointing to [citedWorkId].
  List<SourceCitationEdge> incomingTo(
    String citedWorkId, {
    Set<SourceEvidenceType>? types,
    bool verifiedOnly = false,
  }) => [
    for (final e in _edges.values)
      if (e.citedWorkId == citedWorkId &&
          (types == null || types.contains(e.evidenceType)) &&
          (!verifiedOnly || e.reviewStatus == SourceEdgeReviewStatus.verified))
        e,
  ];

  /// Direct source edges for [citingWorkId], excluding ownership-only copies,
  /// later reception authors, possible echoes, and rejected hypotheses.
  List<SourceCitationEdge> directSourcesOf(String citingWorkId, {bool verifiedOnly = true}) => [
    for (final e in _edges.values)
      if (e.citingWorkId == citingWorkId &&
          e.isDirectSourceEvidence &&
          (!verifiedOnly || e.reviewStatus == SourceEdgeReviewStatus.verified))
        e,
  ];

  /// Intermediary transmission edges (e.g. Cusa citing a source via
  /// Aldobrandinus de Tuscanella).
  List<SourceCitationEdge> intermediarySourcesOf(String citingWorkId) =>
      outgoingFrom(citingWorkId, types: const {SourceEvidenceType.intermediarySource});

  /// Marginal annotations recorded in [witnessId], optionally filtered by [handId].
  List<AnnotatedHandNote> annotationsInWitness(String witnessId, {String? handId}) => [
    for (final a in _annotations)
      if (a.witnessId == witnessId && (handId == null || a.handId == handId)) a,
  ];

  /// Fraction of edges touching [workId] (or all edges when [workId] is null)
  /// that carry a non-empty evidence URL.
  double evidenceCompleteness({String? workId}) {
    final relevant = workId == null
        ? _edges.values.toList()
        : [
            for (final e in _edges.values)
              if (e.citingWorkId == workId || e.citedWorkId == workId) e,
          ];
    if (relevant.isEmpty) return 0.0;
    final withUrl = relevant.where((e) => e.evidenceUrl.trim().isNotEmpty).length;
    return withUrl / relevant.length;
  }

  /// Aggregate graph counts by evidence category.
  ({
    int totalEdges,
    int verifiedEdges,
    int directSourceEdges,
    int intermediaryEdges,
    int annotatedCopyEdges,
    int receptionEdges,
    int rejectedEdges,
    double evidenceCompleteness,
  })
  get summary => (
    totalEdges: _edges.length,
    verifiedEdges: _edges.values
        .where((e) => e.reviewStatus == SourceEdgeReviewStatus.verified)
        .length,
    directSourceEdges: _edges.values.where((e) => e.isDirectSourceEvidence).length,
    intermediaryEdges: _edges.values
        .where((e) => e.evidenceType == SourceEvidenceType.intermediarySource)
        .length,
    annotatedCopyEdges: _edges.values
        .where((e) => e.evidenceType == SourceEvidenceType.annotatedCopy)
        .length,
    receptionEdges: _edges.values
        .where((e) => e.evidenceType == SourceEvidenceType.reception)
        .length,
    rejectedEdges: _edges.values
        .where(
          (e) =>
              e.evidenceType == SourceEvidenceType.rejected ||
              e.reviewStatus == SourceEdgeReviewStatus.rejected,
        )
        .length,
    evidenceCompleteness: evidenceCompleteness(),
  );

  Map<String, Object?> toJson() => {
    'version': 1,
    'edges': [for (final e in _edges.values) e.toJson()],
    if (_annotations.isNotEmpty) 'annotations': [for (final a in _annotations) a.toJson()],
    if (_comparisons.isNotEmpty) 'comparisons': [for (final c in _comparisons) c.toJson()],
  };

  static SourceNetworkGraph fromJson(Map<String, Object?> j) {
    final g = SourceNetworkGraph();
    for (final item in j['edges'] as List<Object?>? ?? const []) {
      if (item is Map<String, Object?>) g.addEdge(SourceCitationEdge.fromJson(item));
    }
    for (final item in j['annotations'] as List<Object?>? ?? const []) {
      if (item is Map<String, Object?>) g.addAnnotation(AnnotatedHandNote.fromJson(item));
    }
    for (final item in j['comparisons'] as List<Object?>? ?? const []) {
      if (item is Map<String, Object?>) g.addComparison(EditionComparisonNote.fromJson(item));
    }
    return g;
  }
}
