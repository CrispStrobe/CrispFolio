import 'authorities.dart';
import 'rights.dart';
import 'source_graph.dart';

/// Outreach status with a holding library for digitisation or reuse clearance
/// (`docs/MEDIEVAL_SOURCES.md` §8 — `MED-10`).
enum HolderContactState {
  notContacted,
  requested,
  inProgress,
  permissionGranted,
  declined,
  notNeeded,
}

/// Witness-level digitisation, clearance, and transcription coverage record.
///
/// Keeps [canvasCount] strictly separate from witness and work counts so scans
/// are never inflated into work counts.
class WitnessCoverageRecord {
  WitnessCoverageRecord({
    required this.witnessId,
    required this.workId,
    required this.shelfmark,
    required this.digitised,
    required this.rightsStatus,
    this.fullyTranscribed = false,
    this.canvasCount = 0,
    this.missingLeafRanges = const [],
    this.contactState = HolderContactState.notContacted,
    this.holderNote = '',
  }) {
    if (witnessId.trim().isEmpty || workId.trim().isEmpty) {
      throw const FormatException('WitnessCoverageRecord requires witnessId and workId');
    }
    if (canvasCount < 0) {
      throw const FormatException('WitnessCoverageRecord.canvasCount must not be negative');
    }
  }

  final String witnessId;
  final String workId;
  final String shelfmark;
  final bool digitised;
  final RightsStatus rightsStatus;
  final bool fullyTranscribed;
  final int canvasCount;
  final List<String> missingLeafRanges;
  final HolderContactState contactState;
  final String holderNote;

  Map<String, Object?> toJson() => {
    'witnessId': witnessId,
    'workId': workId,
    'shelfmark': shelfmark,
    'digitised': digitised,
    'rightsStatus': rightsStatus.name,
    'fullyTranscribed': fullyTranscribed,
    'canvasCount': canvasCount,
    if (missingLeafRanges.isNotEmpty) 'missingLeafRanges': missingLeafRanges,
    'contactState': contactState.name,
    if (holderNote.isNotEmpty) 'holderNote': holderNote,
  };

  static WitnessCoverageRecord fromJson(Map<String, Object?> j) {
    final statusName = j['rightsStatus'] as String? ?? 'amber';
    final contactName = j['contactState'] as String? ?? 'notContacted';
    return WitnessCoverageRecord(
      witnessId: j['witnessId'] as String? ?? '',
      workId: j['workId'] as String? ?? '',
      shelfmark: j['shelfmark'] as String? ?? '',
      digitised: j['digitised'] as bool? ?? false,
      rightsStatus: RightsStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => throw FormatException('Unknown rights status "$statusName"'),
      ),
      fullyTranscribed: j['fullyTranscribed'] as bool? ?? false,
      canvasCount: j['canvasCount'] as int? ?? 0,
      missingLeafRanges: [...?(j['missingLeafRanges'] as List<Object?>?)?.cast<String>()],
      contactState: HolderContactState.values.firstWhere(
        (c) => c.name == contactName,
        orElse: () => throw FormatException('Unknown contact state "$contactName"'),
      ),
      holderNote: j['holderNote'] as String? ?? '',
    );
  }
}

/// Per-work edition-gap and digitisation coverage summary (`MED-10`).
class WorkGapSummary {
  const WorkGapSummary({
    required this.workId,
    required this.title,
    required this.editorialStatus,
    required this.knownWitnesses,
    required this.digitisedWitnesses,
    required this.clearedWitnesses,
    required this.pendingWitnesses,
    required this.restrictedWitnesses,
    required this.transcribedWitnesses,
    required this.totalCanvases,
    required this.missingLeafRanges,
    required this.contactStates,
    required this.citationEvidenceCompleteness,
  });

  final String workId;
  final String title;
  final EditorialStatus editorialStatus;
  final int knownWitnesses;
  final int digitisedWitnesses;
  final int clearedWitnesses;
  final int pendingWitnesses;
  final int restrictedWitnesses;
  final int transcribedWitnesses;
  final int totalCanvases;
  final List<String> missingLeafRanges;
  final Map<HolderContactState, int> contactStates;
  final double citationEvidenceCompleteness;

  bool get needsDigitisation => digitisedWitnesses == 0;
  bool get needsClearance => digitisedWitnesses > 0 && clearedWitnesses == 0;
  bool get readyForTranscription => clearedWitnesses > 0 && transcribedWitnesses == 0;
}

/// Edition-gap and digitisation dashboard aggregating works, witnesses,
/// clearance states, transcription progress, missing leaves, holder contact
/// states, and citation evidence completeness (`MED-10`).
///
/// Explicitly separates [workCount], [witnessCount], and [totalCanvases] so
/// scans or multiple witnesses are never miscounted as distinct works.
class EditionGapDashboard {
  const EditionGapDashboard({
    required this.byWork,
    required this.workCount,
    required this.witnessCount,
    required this.digitisedWitnessCount,
    required this.clearedWitnessCount,
    required this.pendingWitnessCount,
    required this.restrictedWitnessCount,
    required this.transcribedWitnessCount,
    required this.totalCanvases,
    required this.citationEvidenceCompleteness,
  });

  /// Builds a dashboard from canonical [works], [witnesses], and an optional
  /// [sourceGraph]. Witnesses whose `workId` is not in [works] still get their
  /// own summary row with [EditorialStatus.unknown].
  factory EditionGapDashboard.build({
    required Iterable<WorkAuthority> works,
    required Iterable<WitnessCoverageRecord> witnesses,
    SourceNetworkGraph? sourceGraph,
  }) {
    final workMap = <String, WorkAuthority>{for (final w in works) w.workId: w};
    final byWorkId = <String, List<WitnessCoverageRecord>>{
      for (final id in workMap.keys) id: <WitnessCoverageRecord>[],
    };
    final seenWitnessIds = <String>{};
    for (final wit in witnesses) {
      if (!seenWitnessIds.add(wit.witnessId)) {
        throw FormatException('Duplicate witnessId "${wit.witnessId}" in edition-gap dashboard');
      }
      byWorkId.putIfAbsent(wit.workId, () => <WitnessCoverageRecord>[]).add(wit);
    }

    final rows = <WorkGapSummary>[];
    var totalWitnesses = 0;
    var totalDigitised = 0;
    var totalCleared = 0;
    var totalPending = 0;
    var totalRestricted = 0;
    var totalTranscribed = 0;
    var totalCanvases = 0;

    final sortedIds = byWorkId.keys.toList()..sort();
    for (final id in sortedIds) {
      final list = byWorkId[id]!;
      final work = workMap[id];
      final digitised = list.where((w) => w.digitised).length;
      final cleared = list.where((w) => w.rightsStatus == RightsStatus.green).length;
      final pending = list.where((w) => w.rightsStatus == RightsStatus.amber).length;
      final restricted = list.where((w) => w.rightsStatus == RightsStatus.red).length;
      final transcribed = list.where((w) => w.fullyTranscribed).length;
      final canvases = list.fold<int>(0, (sum, w) => sum + w.canvasCount);
      final missing = [
        for (final w in list)
          for (final range in w.missingLeafRanges) '${w.shelfmark}: $range',
      ];
      final contacts = <HolderContactState, int>{};
      for (final w in list) {
        contacts[w.contactState] = (contacts[w.contactState] ?? 0) + 1;
      }

      rows.add(
        WorkGapSummary(
          workId: id,
          title: work?.preferredTitle ?? id,
          editorialStatus: work?.editorialStatus ?? EditorialStatus.unknown,
          knownWitnesses: list.length,
          digitisedWitnesses: digitised,
          clearedWitnesses: cleared,
          pendingWitnesses: pending,
          restrictedWitnesses: restricted,
          transcribedWitnesses: transcribed,
          totalCanvases: canvases,
          missingLeafRanges: missing,
          contactStates: Map.unmodifiable(contacts),
          citationEvidenceCompleteness: sourceGraph?.evidenceCompleteness(workId: id) ?? 0.0,
        ),
      );

      totalWitnesses += list.length;
      totalDigitised += digitised;
      totalCleared += cleared;
      totalPending += pending;
      totalRestricted += restricted;
      totalTranscribed += transcribed;
      totalCanvases += canvases;
    }

    return EditionGapDashboard(
      byWork: List.unmodifiable(rows),
      workCount: rows.length,
      witnessCount: totalWitnesses,
      digitisedWitnessCount: totalDigitised,
      clearedWitnessCount: totalCleared,
      pendingWitnessCount: totalPending,
      restrictedWitnessCount: totalRestricted,
      transcribedWitnessCount: totalTranscribed,
      totalCanvases: totalCanvases,
      citationEvidenceCompleteness: sourceGraph?.evidenceCompleteness() ?? 0.0,
    );
  }

  /// Summarizes records from the curated medieval sources JSON asset
  /// (`app/assets/medieval_sources.json`), grouping witnesses by `(author, title)`
  /// or explicit `work_id` without inflating canvases into works.
  factory EditionGapDashboard.fromCuratedRecords(Iterable<Map<String, Object?>> records) {
    final works = <String, WorkAuthority>{};
    final witnesses = <WitnessCoverageRecord>[];
    for (final raw in records) {
      final id = (raw['id'] as String? ?? '').trim();
      if (id.isEmpty) continue;
      final author = (raw['author'] as String? ?? '').trim();
      final title = (raw['title'] as String? ?? id).trim();
      final workId = (raw['work_id'] as String?)?.trim().isNotEmpty == true
          ? (raw['work_id']! as String).trim()
          : '${author.toLowerCase()}::${title.toLowerCase()}';
      works.putIfAbsent(
        workId,
        () => WorkAuthority(
          workId: workId,
          preferredTitle: author.isEmpty ? title : '$author — $title',
          language: (raw['language'] as String? ?? 'la').trim(),
          editorialStatus: _parseEditorialStatus(
            (raw['editorial_status'] ?? raw['edition_status']) as String? ?? '',
          ),
        ),
      );
      final statusStr = (raw['status'] as String? ?? 'pending').trim().toLowerCase();
      final rightsStatus = switch (statusStr) {
        'cleared' => RightsStatus.green,
        'restricted' => RightsStatus.red,
        _ => RightsStatus.amber,
      };
      final manifest = (raw['manifest'] as String? ?? '').trim();
      final canvases = raw['canvases'] is num ? (raw['canvases']! as num).round() : 0;
      witnesses.add(
        WitnessCoverageRecord(
          witnessId: id,
          workId: workId,
          shelfmark: (raw['shelfmark'] as String? ?? id).trim(),
          digitised: manifest.isNotEmpty || canvases > 0,
          rightsStatus: rightsStatus,
          fullyTranscribed: raw['transcribed'] as bool? ?? false,
          canvasCount: canvases < 0 ? 0 : canvases,
          contactState: rightsStatus == RightsStatus.green
              ? HolderContactState.notNeeded
              : HolderContactState.notContacted,
        ),
      );
    }
    return EditionGapDashboard.build(works: works.values, witnesses: witnesses);
  }

  final List<WorkGapSummary> byWork;
  final int workCount;
  final int witnessCount;
  final int digitisedWitnessCount;
  final int clearedWitnessCount;
  final int pendingWitnessCount;
  final int restrictedWitnessCount;
  final int transcribedWitnessCount;
  final int totalCanvases;
  final double citationEvidenceCompleteness;

  /// Works with zero digitised witnesses yet.
  List<WorkGapSummary> get undigitisedWorks => [
    for (final w in byWork)
      if (w.needsDigitisation) w,
  ];

  /// Works that already have at least one cleared witness ready for HTR/TEI.
  List<WorkGapSummary> get readyWorks => [
    for (final w in byWork)
      if (w.readyForTranscription) w,
  ];
}

EditorialStatus _parseEditorialStatus(String raw) {
  final lower = raw.trim().toLowerCase();
  if (lower.contains('verified_unedited') || lower.contains('verified unedited')) {
    return EditorialStatus.verifiedUnedited;
  }
  if (lower.contains('no_modern_edition') || lower.contains('no modern edition')) {
    return EditorialStatus.noModernEditionFound;
  }
  if (lower.contains('historical_print_only') || lower.contains('historical print')) {
    return EditorialStatus.historicalPrintOnly;
  }
  if (lower.contains('partial')) return EditorialStatus.partialEdition;
  if (lower.contains('modern_edition') || lower.contains('modern edition')) {
    return EditorialStatus.modernEditionExists;
  }
  if (lower.contains('lost')) return EditorialStatus.lost;
  return EditorialStatus.unknown;
}
