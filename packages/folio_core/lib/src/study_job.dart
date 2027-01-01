import 'dart:convert';
import 'dart:math' as math;

import 'methods_appendix.dart' show sha256Hex;

/// Schema version for persisted `.folio-job.json` checkpoints.
const int studyJobSchemaVersion = 1;

/// Validates a background study job identifier so it is safe across CLI flags,
/// URLs, and atomic filesystem checkpoints.
final RegExp _validStudyJobIdPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$');

/// Returns true if [id] is a safe, portable job identifier.
bool isValidStudyJobId(String id) =>
    id.isNotEmpty && !id.contains('..') && _validStudyJobIdPattern.hasMatch(id);

/// Lifecycle state of a background study job.
enum StudyJobStatus { queued, running, paused, cancelled, failed, completed, stale }

/// Execution phase reported for progress bars and CLI status tables.
enum StudyJobPhase { validating, indexing, runningStep, checking, completed, cancelled, failed }

/// Deterministic canonical JSON encoder with recursively sorted object keys so
/// identical recipes produce identical fingerprints across CLI and Reader.
String canonicalStudyJson(Object? value) {
  final out = StringBuffer();
  void writeValue(Object? v) {
    if (v == null || v is bool || v is num || v is String) {
      out.write(jsonEncode(v));
    } else if (v is List<Object?>) {
      out.write('[');
      for (var i = 0; i < v.length; i++) {
        if (i > 0) out.write(',');
        writeValue(v[i]);
      }
      out.write(']');
    } else if (v is Map<Object?, Object?>) {
      final keys = v.keys.map((k) => k.toString()).toList()..sort();
      out.write('{');
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) out.write(',');
        out.write(jsonEncode(keys[i]));
        out.write(':');
        writeValue(v[keys[i]]);
      }
      out.write('}');
    } else {
      out.write(jsonEncode(v.toString()));
    }
  }

  writeValue(value);
  return out.toString();
}

/// Computes the full SHA-256 fingerprint for a study recipe, its pinned pack
/// digests, recorded model/annotation provenance, engine version, and options.
String computeStudyFingerprint({
  required Map<String, Object?> recipe,
  required Map<String, String> inputPins,
  required Map<String, List<String>> modelProvenance,
  required String engineVersion,
  Map<String, Object?> options = const {},
}) {
  final normalizedRecipe = <String, Object?>{...recipe}..remove('pins');
  final sortedPins = <String, String>{
    for (final k in (inputPins.keys.toList()..sort())) k: inputPins[k]!,
  };
  final sortedModels = <String, List<String>>{
    for (final k in (modelProvenance.keys.toList()..sort())) k: ([...modelProvenance[k]!]..sort()),
  };
  final payload = canonicalStudyJson({
    'schema': studyJobSchemaVersion,
    'engine': engineVersion,
    'recipe': normalizedRecipe,
    'pins': sortedPins,
    'models': sortedModels,
    'options': options,
  });
  return sha256Hex(utf8.encode(payload));
}

/// Computes a per-step SHA-256 fingerprint so unchanged earlier steps remain
/// reusable while modified steps or changed inputs invalidate cleanly.
String computeStepFingerprint({
  required Map<String, Object?> step,
  required Map<String, String> inputPins,
  required Map<String, List<String>> modelProvenance,
  required String engineVersion,
}) {
  final sortedPins = <String, String>{
    for (final k in (inputPins.keys.toList()..sort())) k: inputPins[k]!,
  };
  final sortedModels = <String, List<String>>{
    for (final k in (modelProvenance.keys.toList()..sort())) k: ([...modelProvenance[k]!]..sort()),
  };
  final payload = canonicalStudyJson({
    'engine': engineVersion,
    'step': step,
    'pins': sortedPins,
    'models': sortedModels,
  });
  return sha256Hex(utf8.encode(payload));
}

/// Derives the shared deterministic job identifier (`study-<12-hex>`) from a
/// full [fingerprint] so CLI and Reader address the exact same job.
String computeStudyJobId(String fingerprint) {
  final clean = fingerprint.trim().toLowerCase();
  final prefix = clean.length >= 12 ? clean.substring(0, 12) : clean;
  return 'study-$prefix';
}

/// Memory budget controller for background study batches.
class StudyMemoryBudget {
  const StudyMemoryBudget({this.budgetMb = 128});

  /// Soft working-set budget in megabytes (`16..4096`).
  final int budgetMb;

  int get clampedMb => budgetMb.clamp(16, 4096);
  int get budgetBytes => clampedMb * 1024 * 1024;

  /// Chooses a safe pack batch size given [packByteLengths] and an optional
  /// explicit [requestedBatchSize] (`0` means auto-size from [budgetBytes]).
  int chooseBatchSize(List<int> packByteLengths, {int requestedBatchSize = 0}) {
    if (packByteLengths.isEmpty) return 1;
    if (requestedBatchSize > 0) {
      return requestedBatchSize.clamp(1, packByteLengths.length);
    }
    // Reserve ~40% of the budget for decoded token/layer structures and rows.
    final workingAllowance = math.max(4 * 1024 * 1024, (budgetBytes * 0.4).round());
    var maxPackBytes = 1;
    for (final len in packByteLengths) {
      if (len > maxPackBytes) maxPackBytes = len;
    }
    // Assume ~3x expansion when a pack is opened and indexed in memory.
    final perPackEstimate = math.max(1, maxPackBytes * 3);
    final fit = workingAllowance ~/ perPackEstimate;
    return fit.clamp(1, packByteLengths.length);
  }

  /// Fast heuristic estimate of UTF-8 JSON memory footprint for [value].
  static int estimateJsonBytes(Object? value) {
    if (value == null) return 4;
    if (value is bool) return 8;
    if (value is num) return 16;
    if (value is String) return 24 + value.length * 2;
    if (value is List<Object?>) {
      var total = 32;
      for (final item in value) {
        total += estimateJsonBytes(item);
      }
      return total;
    }
    if (value is Map<Object?, Object?>) {
      var total = 48;
      for (final entry in value.entries) {
        total += estimateJsonBytes(entry.key) + estimateJsonBytes(entry.value);
      }
      return total;
    }
    return 32;
  }

  bool isWithinBudget(int estimatedBytes) => estimatedBytes <= budgetBytes;
}

/// Atomic checkpoint for one completed pack batch inside a multi-pack step.
class StudyBatchCheckpoint {
  const StudyBatchCheckpoint({
    required this.batchIndex,
    required this.batchCount,
    required this.packIds,
    required this.rows,
    required this.completedAtIso,
  });

  final int batchIndex;
  final int batchCount;
  final List<String> packIds;
  final List<Map<String, Object?>> rows;
  final String completedAtIso;

  Map<String, Object?> toJson() => {
    'batch_index': batchIndex,
    'batch_count': batchCount,
    'pack_ids': packIds,
    'rows': rows,
    'completed_at': completedAtIso,
  };

  factory StudyBatchCheckpoint.fromJson(Map<String, Object?> json) => StudyBatchCheckpoint(
    batchIndex: (json['batch_index'] as num?)?.toInt() ?? 0,
    batchCount: (json['batch_count'] as num?)?.toInt() ?? 1,
    packIds: [for (final p in (json['pack_ids'] as List<Object?>?) ?? const []) p.toString()],
    rows: [
      for (final r in (json['rows'] as List<Object?>?) ?? const [])
        Map<String, Object?>.from((r as Map<Object?, Object?>).cast<String, Object?>()),
    ],
    completedAtIso: (json['completed_at'] as String?) ?? '',
  );
}

/// Partial checkpoint for a step that was interrupted between pack batches.
class StudyInProgressStep {
  const StudyInProgressStep({
    required this.stepIndex,
    required this.stepId,
    required this.stepOp,
    required this.stepFingerprint,
    required this.totalBatches,
    required this.completedBatches,
  });

  final int stepIndex;
  final String stepId;
  final String stepOp;
  final String stepFingerprint;
  final int totalBatches;
  final List<StudyBatchCheckpoint> completedBatches;

  Map<String, Object?> toJson() => {
    'step_index': stepIndex,
    'step_id': stepId,
    'step_op': stepOp,
    'step_fingerprint': stepFingerprint,
    'total_batches': totalBatches,
    'completed_batches': [for (final b in completedBatches) b.toJson()],
  };

  factory StudyInProgressStep.fromJson(Map<String, Object?> json) => StudyInProgressStep(
    stepIndex: (json['step_index'] as num?)?.toInt() ?? 0,
    stepId: (json['step_id'] as String?) ?? '',
    stepOp: (json['step_op'] as String?) ?? '',
    stepFingerprint: (json['step_fingerprint'] as String?) ?? '',
    totalBatches: (json['total_batches'] as num?)?.toInt() ?? 1,
    completedBatches: [
      for (final b in (json['completed_batches'] as List<Object?>?) ?? const [])
        StudyBatchCheckpoint.fromJson((b as Map<Object?, Object?>).cast<String, Object?>()),
    ],
  );
}

/// Atomic checkpoint for one completed analysis step.
class StudyStepCheckpoint {
  const StudyStepCheckpoint({
    required this.stepIndex,
    required this.stepId,
    required this.stepOp,
    required this.stepFingerprint,
    required this.resolvedStep,
    required this.rows,
    required this.durationMs,
    required this.completedAtIso,
    this.batchCount = 1,
  });

  final int stepIndex;
  final String stepId;
  final String stepOp;
  final String stepFingerprint;
  final Map<String, Object?> resolvedStep;
  final List<Map<String, Object?>> rows;
  final int durationMs;
  final String completedAtIso;
  final int batchCount;

  int get rowCount => rows.length;

  Map<String, Object?> toJson() => {
    'step_index': stepIndex,
    'step_id': stepId,
    'step_op': stepOp,
    'step_fingerprint': stepFingerprint,
    'resolved_step': resolvedStep,
    'rows': rows,
    'row_count': rows.length,
    'duration_ms': durationMs,
    'completed_at': completedAtIso,
    'batch_count': batchCount,
  };

  factory StudyStepCheckpoint.fromJson(Map<String, Object?> json) => StudyStepCheckpoint(
    stepIndex: (json['step_index'] as num?)?.toInt() ?? 0,
    stepId: (json['step_id'] as String?) ?? '',
    stepOp: (json['step_op'] as String?) ?? '',
    stepFingerprint: (json['step_fingerprint'] as String?) ?? '',
    resolvedStep: Map<String, Object?>.from(
      ((json['resolved_step'] as Map<Object?, Object?>?) ?? const {}).cast<String, Object?>(),
    ),
    rows: [
      for (final r in (json['rows'] as List<Object?>?) ?? const [])
        Map<String, Object?>.from((r as Map<Object?, Object?>).cast<String, Object?>()),
    ],
    durationMs: (json['duration_ms'] as num?)?.toInt() ?? 0,
    completedAtIso: (json['completed_at'] as String?) ?? '',
    batchCount: (json['batch_count'] as num?)?.toInt() ?? 1,
  );
}

/// Live progress snapshot emitted by a background study job.
class StudyJobProgress {
  const StudyJobProgress({
    required this.jobId,
    required this.status,
    required this.phase,
    required this.phaseLabel,
    required this.fraction,
    required this.completedSteps,
    required this.totalSteps,
    this.currentStepId,
    this.currentStepOp,
    this.batchIndex = 0,
    this.batchCount = 0,
    this.elapsedMs = 0,
    this.peakEstimatedBytes = 0,
    this.memoryBudgetBytes = 128 * 1024 * 1024,
    this.staleReasons = const [],
    this.errorMessage,
  });

  final String jobId;
  final StudyJobStatus status;
  final StudyJobPhase phase;
  final String phaseLabel;
  final double fraction;
  final int completedSteps;
  final int totalSteps;
  final String? currentStepId;
  final String? currentStepOp;
  final int batchIndex;
  final int batchCount;
  final int elapsedMs;
  final int peakEstimatedBytes;
  final int memoryBudgetBytes;
  final List<String> staleReasons;
  final String? errorMessage;

  Map<String, Object?> toJson() => {
    'job_id': jobId,
    'status': status.name,
    'phase': phase.name,
    'phase_label': phaseLabel,
    'fraction': double.parse(fraction.clamp(0.0, 1.0).toStringAsFixed(4)),
    'completed_steps': completedSteps,
    'total_steps': totalSteps,
    'current_step_id': ?currentStepId,
    'current_step_op': ?currentStepOp,
    'batch_index': batchIndex,
    'batch_count': batchCount,
    'elapsed_ms': elapsedMs,
    'peak_estimated_bytes': peakEstimatedBytes,
    'memory_budget_bytes': memoryBudgetBytes,
    if (staleReasons.isNotEmpty) 'stale_reasons': staleReasons,
    'error': ?errorMessage,
  };
}

/// Result of checking a persisted [StudyJobRecord] against live library packs,
/// annotation/model provenance, recipe steps, and execution options.
class StudyJobStaleness {
  const StudyJobStaleness({
    required this.isStale,
    required this.reasons,
    this.invalidatedStepIds = const {},
  });

  const StudyJobStaleness.fresh()
    : isStale = false,
      reasons = const [],
      invalidatedStepIds = const {};

  final bool isStale;
  final List<String> reasons;
  final Set<String> invalidatedStepIds;

  Map<String, Object?> toJson() => {
    'stale': isStale,
    'reasons': reasons,
    if (invalidatedStepIds.isNotEmpty) 'invalidated_steps': invalidatedStepIds.toList()..sort(),
  };
}

/// Checks whether a persisted [record] is stale relative to live library packs,
/// model/annotation provenance, engine version, or changed recipe/options.
StudyJobStaleness checkStudyJobStaleness(
  StudyJobRecord record, {
  required Map<String, String> liveInputPins,
  required Map<String, List<String>> liveModelProvenance,
  String? currentEngineVersion,
  Map<String, Object?>? currentRecipe,
  int? memoryBudgetMb,
  int? batchSize,
}) {
  final reasons = <String>[];
  final invalidated = <String>{};

  if (currentEngineVersion != null &&
      currentEngineVersion.isNotEmpty &&
      record.engineVersion != currentEngineVersion) {
    reasons.add('engine_changed:${record.engineVersion}->$currentEngineVersion');
  }

  for (final entry in record.inputPins.entries) {
    final liveDigest = liveInputPins[entry.key];
    if (liveDigest == null) {
      reasons.add('input_missing:${entry.key}');
    } else if (liveDigest != entry.value) {
      reasons.add('input_changed:${entry.key}');
    }
  }
  for (final liveId in liveInputPins.keys) {
    if (!record.inputPins.containsKey(liveId)) {
      reasons.add('input_added:$liveId');
    }
  }

  for (final entry in record.modelProvenance.entries) {
    final prev = [...entry.value]..sort();
    final cur = [...(liveModelProvenance[entry.key] ?? const <String>[])]..sort();
    if (canonicalStudyJson(prev) != canonicalStudyJson(cur)) {
      reasons.add('model_changed:${entry.key}');
    }
  }
  for (final entry in liveModelProvenance.entries) {
    if (!record.modelProvenance.containsKey(entry.key) && entry.value.isNotEmpty) {
      reasons.add('model_changed:${entry.key}');
    }
  }

  if (currentRecipe != null) {
    final prevNorm = <String, Object?>{...record.recipe}..remove('pins');
    final curNorm = <String, Object?>{...currentRecipe}..remove('pins');
    if (canonicalStudyJson(prevNorm) != canonicalStudyJson(curNorm)) {
      reasons.add('recipe_changed');
    }
  }

  if (memoryBudgetMb != null && memoryBudgetMb != record.memoryBudgetMb) {
    reasons.add('options_changed:memory_budget_mb');
  }
  if (batchSize != null && batchSize != record.batchSize) {
    reasons.add('options_changed:batch_size');
  }

  if (reasons.isNotEmpty) {
    invalidated.addAll(record.stepCheckpoints.keys);
  }
  return StudyJobStaleness(
    isStale: reasons.isNotEmpty,
    reasons: List.unmodifiable(reasons),
    invalidatedStepIds: Set.unmodifiable(invalidated),
  );
}

/// Complete persisted state of a background study job (`.folio-job.json`).
class StudyJobRecord {
  const StudyJobRecord({
    required this.jobId,
    required this.fingerprint,
    required this.engineVersion,
    required this.status,
    required this.phase,
    required this.phaseLabel,
    required this.createdAtIso,
    required this.updatedAtIso,
    required this.recipe,
    required this.targetIds,
    required this.referenceIds,
    required this.inputPins,
    required this.inputs,
    required this.modelProvenance,
    required this.totalSteps,
    this.schemaVersion = studyJobSchemaVersion,
    this.startedAtIso,
    this.completedAtIso,
    this.memoryBudgetMb = 128,
    this.batchSize = 0,
    this.stepOrder = const [],
    this.stepCheckpoints = const {},
    this.inProgressStep,
    this.checkSummary,
    this.checksRows,
    this.unmatchedReviews = const [],
    this.peakEstimatedBytes = 0,
    this.elapsedMs = 0,
    this.attempts = 0,
    this.errorMessage,
    this.staleReasons = const [],
  });

  final int schemaVersion;
  final String jobId;
  final String fingerprint;
  final String engineVersion;
  final StudyJobStatus status;
  final StudyJobPhase phase;
  final String phaseLabel;
  final String createdAtIso;
  final String updatedAtIso;
  final String? startedAtIso;
  final String? completedAtIso;
  final Map<String, Object?> recipe;
  final List<String> targetIds;
  final List<String> referenceIds;
  final Map<String, String> inputPins;
  final List<Map<String, Object?>> inputs;
  final Map<String, List<String>> modelProvenance;
  final int memoryBudgetMb;
  final int batchSize;
  final int totalSteps;
  final List<String> stepOrder;
  final Map<String, StudyStepCheckpoint> stepCheckpoints;
  final StudyInProgressStep? inProgressStep;
  final Map<String, Object?>? checkSummary;
  final List<Map<String, Object?>>? checksRows;
  final List<String> unmatchedReviews;
  final int peakEstimatedBytes;
  final int elapsedMs;
  final int attempts;
  final String? errorMessage;
  final List<String> staleReasons;

  int get completedSteps => stepCheckpoints.length;

  double get fraction {
    if (status == StudyJobStatus.completed) return 1.0;
    if (totalSteps <= 0) return 0.0;
    var units = completedSteps.toDouble();
    final partial = inProgressStep;
    if (partial != null && partial.totalBatches > 0) {
      units += partial.completedBatches.length / partial.totalBatches;
    }
    return (units / totalSteps).clamp(0.0, 0.99);
  }

  StudyJobProgress toProgress() => StudyJobProgress(
    jobId: jobId,
    status: status,
    phase: phase,
    phaseLabel: phaseLabel,
    fraction: fraction,
    completedSteps: completedSteps,
    totalSteps: totalSteps,
    currentStepId: inProgressStep?.stepId,
    currentStepOp: inProgressStep?.stepOp,
    batchIndex: inProgressStep?.completedBatches.length ?? 0,
    batchCount: inProgressStep?.totalBatches ?? 0,
    elapsedMs: elapsedMs,
    peakEstimatedBytes: peakEstimatedBytes,
    memoryBudgetBytes: StudyMemoryBudget(budgetMb: memoryBudgetMb).budgetBytes,
    staleReasons: staleReasons,
    errorMessage: errorMessage,
  );

  /// Produces a compact metadata summary suitable for `list` and `status` views
  /// (omitting bulky row payloads).
  Map<String, Object?> toSummaryJson({StudyJobStaleness? staleness}) => {
    'job_id': jobId,
    'fingerprint': fingerprint,
    'engine': engineVersion,
    'status': (staleness?.isStale ?? false) ? StudyJobStatus.stale.name : status.name,
    'stored_status': status.name,
    'phase': phase.name,
    'phase_label': phaseLabel,
    'fraction': double.parse(fraction.toStringAsFixed(4)),
    'completed_steps': completedSteps,
    'total_steps': totalSteps,
    'completed_step_ids': [
      for (final id in stepOrder)
        if (stepCheckpoints.containsKey(id)) id,
    ],
    if (inProgressStep != null)
      'in_progress_step': {
        'step_id': inProgressStep!.stepId,
        'step_op': inProgressStep!.stepOp,
        'completed_batches': inProgressStep!.completedBatches.length,
        'total_batches': inProgressStep!.totalBatches,
      },
    'target_ids': targetIds,
    if (referenceIds.isNotEmpty) 'reference_ids': referenceIds,
    'memory_budget_mb': memoryBudgetMb,
    'batch_size': batchSize,
    'peak_estimated_bytes': peakEstimatedBytes,
    'elapsed_ms': elapsedMs,
    'attempts': attempts,
    'created_at': createdAtIso,
    'updated_at': updatedAtIso,
    'started_at': ?startedAtIso,
    'completed_at': ?completedAtIso,
    'check_summary': ?checkSummary,
    'error': ?errorMessage,
    if (staleness != null) ...staleness.toJson(),
    if (staleness == null && staleReasons.isNotEmpty) ...{'stale': true, 'reasons': staleReasons},
  };

  /// Reconstructs the exact `folio research` result object from checkpointed
  /// step tables so interrupted/resumed runs match uninterrupted runs identically.
  Map<String, Object?> toResearchResult({String format = 'run', String? selectedTable}) {
    final orderedSteps = <Map<String, Object?>>[];
    final tables = <String, List<Map<String, Object?>>>{};
    for (final stepId in stepOrder) {
      final cp = stepCheckpoints[stepId];
      if (cp == null) continue;
      orderedSteps.add(Map<String, Object?>.from(cp.resolvedStep));
      tables[stepId] = [for (final row in cp.rows) Map<String, Object?>.from(row)];
    }
    if (checksRows != null) {
      tables['checks'] = [for (final row in checksRows!) Map<String, Object?>.from(row)];
    }
    final resolvedRecipe = <String, Object?>{
      ...recipe,
      'text': targetIds.join(','),
      if (referenceIds.isNotEmpty) 'reference': referenceIds.join(','),
      'pins': Map<String, String>.from(inputPins),
      'steps': orderedSteps,
    };
    return {
      'engine': engineVersion,
      'format': format,
      'job_id': jobId,
      'recipe': resolvedRecipe,
      'inputs': [for (final inp in inputs) Map<String, Object?>.from(inp)],
      'unmatched_reviews': List<String>.from(unmatchedReviews),
      'tables': tables,
      'check_summary': ?checkSummary,
      'selected': ?selectedTable,
    };
  }

  StudyJobRecord copyWith({
    StudyJobStatus? status,
    StudyJobPhase? phase,
    String? phaseLabel,
    String? updatedAtIso,
    String? startedAtIso,
    String? completedAtIso,
    bool clearCompletedAt = false,
    Map<String, Object?>? recipe,
    List<String>? targetIds,
    List<String>? referenceIds,
    Map<String, String>? inputPins,
    List<Map<String, Object?>>? inputs,
    Map<String, List<String>>? modelProvenance,
    int? memoryBudgetMb,
    int? batchSize,
    int? totalSteps,
    List<String>? stepOrder,
    Map<String, StudyStepCheckpoint>? stepCheckpoints,
    StudyInProgressStep? inProgressStep,
    bool clearInProgressStep = false,
    Map<String, Object?>? checkSummary,
    bool clearCheckSummary = false,
    List<Map<String, Object?>>? checksRows,
    bool clearChecksRows = false,
    List<String>? unmatchedReviews,
    int? peakEstimatedBytes,
    int? elapsedMs,
    int? attempts,
    String? errorMessage,
    bool clearError = false,
    List<String>? staleReasons,
    String? fingerprint,
    String? engineVersion,
  }) => StudyJobRecord(
    schemaVersion: schemaVersion,
    jobId: jobId,
    fingerprint: fingerprint ?? this.fingerprint,
    engineVersion: engineVersion ?? this.engineVersion,
    status: status ?? this.status,
    phase: phase ?? this.phase,
    phaseLabel: phaseLabel ?? this.phaseLabel,
    createdAtIso: createdAtIso,
    updatedAtIso: updatedAtIso ?? this.updatedAtIso,
    startedAtIso: startedAtIso ?? this.startedAtIso,
    completedAtIso: clearCompletedAt ? null : (completedAtIso ?? this.completedAtIso),
    recipe: recipe ?? this.recipe,
    targetIds: targetIds ?? this.targetIds,
    referenceIds: referenceIds ?? this.referenceIds,
    inputPins: inputPins ?? this.inputPins,
    inputs: inputs ?? this.inputs,
    modelProvenance: modelProvenance ?? this.modelProvenance,
    memoryBudgetMb: memoryBudgetMb ?? this.memoryBudgetMb,
    batchSize: batchSize ?? this.batchSize,
    totalSteps: totalSteps ?? this.totalSteps,
    stepOrder: stepOrder ?? this.stepOrder,
    stepCheckpoints: stepCheckpoints ?? this.stepCheckpoints,
    inProgressStep: clearInProgressStep ? null : (inProgressStep ?? this.inProgressStep),
    checkSummary: clearCheckSummary ? null : (checkSummary ?? this.checkSummary),
    checksRows: clearChecksRows ? null : (checksRows ?? this.checksRows),
    unmatchedReviews: unmatchedReviews ?? this.unmatchedReviews,
    peakEstimatedBytes: peakEstimatedBytes ?? this.peakEstimatedBytes,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    attempts: attempts ?? this.attempts,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    staleReasons: staleReasons ?? this.staleReasons,
  );

  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'job_id': jobId,
    'fingerprint': fingerprint,
    'engine': engineVersion,
    'status': status.name,
    'phase': phase.name,
    'phase_label': phaseLabel,
    'created_at': createdAtIso,
    'updated_at': updatedAtIso,
    'started_at': ?startedAtIso,
    'completed_at': ?completedAtIso,
    'recipe': recipe,
    'target_ids': targetIds,
    'reference_ids': referenceIds,
    'input_pins': inputPins,
    'inputs': inputs,
    'model_provenance': modelProvenance,
    'memory_budget_mb': memoryBudgetMb,
    'batch_size': batchSize,
    'total_steps': totalSteps,
    'step_order': stepOrder,
    'step_checkpoints': {for (final e in stepCheckpoints.entries) e.key: e.value.toJson()},
    if (inProgressStep != null) 'in_progress_step': inProgressStep!.toJson(),
    'check_summary': ?checkSummary,
    'checks_rows': ?checksRows,
    'unmatched_reviews': unmatchedReviews,
    'peak_estimated_bytes': peakEstimatedBytes,
    'elapsed_ms': elapsedMs,
    'attempts': attempts,
    'error': ?errorMessage,
    'stale_reasons': staleReasons,
  };

  factory StudyJobRecord.fromJson(Map<String, Object?> json) {
    final schema = (json['schema_version'] as num?)?.toInt() ?? 0;
    if (schema != studyJobSchemaVersion) {
      throw FormatException('Unsupported study job schema version: $schema');
    }
    final statusName = (json['status'] as String?) ?? 'queued';
    final phaseName = (json['phase'] as String?) ?? 'validating';
    final rawCheckpoints =
        (json['step_checkpoints'] as Map<Object?, Object?>?) ?? const <Object?, Object?>{};
    final rawPins = (json['input_pins'] as Map<Object?, Object?>?) ?? const <Object?, Object?>{};
    final rawModels =
        (json['model_provenance'] as Map<Object?, Object?>?) ?? const <Object?, Object?>{};
    return StudyJobRecord(
      schemaVersion: schema,
      jobId: (json['job_id'] as String?) ?? '',
      fingerprint: (json['fingerprint'] as String?) ?? '',
      engineVersion: (json['engine'] as String?) ?? '',
      status: StudyJobStatus.values.byName(statusName),
      phase: StudyJobPhase.values.byName(phaseName),
      phaseLabel: (json['phase_label'] as String?) ?? '',
      createdAtIso: (json['created_at'] as String?) ?? '',
      updatedAtIso: (json['updated_at'] as String?) ?? '',
      startedAtIso: json['started_at'] as String?,
      completedAtIso: json['completed_at'] as String?,
      recipe: Map<String, Object?>.from(
        ((json['recipe'] as Map<Object?, Object?>?) ?? const {}).cast<String, Object?>(),
      ),
      targetIds: [for (final t in (json['target_ids'] as List<Object?>?) ?? const []) t.toString()],
      referenceIds: [
        for (final r in (json['reference_ids'] as List<Object?>?) ?? const []) r.toString(),
      ],
      inputPins: {for (final e in rawPins.entries) e.key.toString(): e.value.toString()},
      inputs: [
        for (final i in (json['inputs'] as List<Object?>?) ?? const [])
          Map<String, Object?>.from((i as Map<Object?, Object?>).cast<String, Object?>()),
      ],
      modelProvenance: {
        for (final e in rawModels.entries)
          e.key.toString(): [for (final m in (e.value as List<Object?>?) ?? const []) m.toString()],
      },
      memoryBudgetMb: (json['memory_budget_mb'] as num?)?.toInt() ?? 128,
      batchSize: (json['batch_size'] as num?)?.toInt() ?? 0,
      totalSteps: (json['total_steps'] as num?)?.toInt() ?? 0,
      stepOrder: [for (final s in (json['step_order'] as List<Object?>?) ?? const []) s.toString()],
      stepCheckpoints: {
        for (final e in rawCheckpoints.entries)
          e.key.toString(): StudyStepCheckpoint.fromJson(
            (e.value as Map<Object?, Object?>).cast<String, Object?>(),
          ),
      },
      inProgressStep: json['in_progress_step'] is Map<Object?, Object?>
          ? StudyInProgressStep.fromJson(
              (json['in_progress_step'] as Map<Object?, Object?>).cast<String, Object?>(),
            )
          : null,
      checkSummary: json['check_summary'] is Map<Object?, Object?>
          ? Map<String, Object?>.from(
              (json['check_summary'] as Map<Object?, Object?>).cast<String, Object?>(),
            )
          : null,
      checksRows: json['checks_rows'] is List<Object?>
          ? [
              for (final r in json['checks_rows'] as List<Object?>)
                Map<String, Object?>.from((r as Map<Object?, Object?>).cast<String, Object?>()),
            ]
          : null,
      unmatchedReviews: [
        for (final u in (json['unmatched_reviews'] as List<Object?>?) ?? const []) u.toString(),
      ],
      peakEstimatedBytes: (json['peak_estimated_bytes'] as num?)?.toInt() ?? 0,
      elapsedMs: (json['elapsed_ms'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      errorMessage: json['error'] as String?,
      staleReasons: [
        for (final s in (json['stale_reasons'] as List<Object?>?) ?? const []) s.toString(),
      ],
    );
  }
}
