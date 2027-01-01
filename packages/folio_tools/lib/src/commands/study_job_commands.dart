part of '../commands.dart';

/// Shared background study job command exposed identically on CLI
/// (`folio study-job`), Workbench Console, MCP (`manage_study_jobs`), and
/// Flutter Reader (`ResearchPage`) (STUDY-02).
const studyJobCommand = Command(
  'study-job',
  'manage_study_jobs',
  'Run, monitor, pause, cancel, retry, resume, and retrieve results for large '
      'background research studies with atomic step/batch checkpointing, shared '
      'deterministic job IDs, memory budgets, and automatic stale-result invalidation.',
  [
    Param(
      'action',
      'list, run, start, status, resume, retry, cancel, result, or delete',
      fallback: 'list',
    ),
    Param(
      'job_id',
      'Job ID (auto-derived deterministically from recipe + pack digests if omitted)',
    ),
    Param(
      'recipe',
      'Version 1 research recipe JSON (required for run/start; optional for resume/retry)',
      table: true,
    ),
    Param('table', 'Return one named result table as UTF-8 CSV (for run/resume/retry/result)'),
    Param(
      'format',
      'Result format when returning study output: run, recipe, methods, or verify',
      fallback: 'run',
    ),
    Param(
      'memory_budget_mb',
      'Soft working-set memory budget in MB (16..4096) guiding pack batch sizes',
      type: 'integer',
      fallback: 128,
    ),
    Param(
      'batch_size',
      'Target packs per atomic batch for pack-separable steps (0 = auto from memory budget)',
      type: 'integer',
      fallback: 0,
    ),
    Param(
      'max_steps',
      'Optional maximum analysis steps to execute before pausing cleanly (0 = run to completion)',
      type: 'integer',
      fallback: 0,
    ),
    Param(
      'force_restart',
      'yes: discard prior or stale checkpoints and restart from step 1',
      fallback: 'no',
    ),
  ],
  _studyJob,
  _showStudyJob,
);

/// Pack-separable analysis operations whose rows concatenate losslessly and in
/// exact order across contiguous batches of target packs.
const _packSeparableStudyOps = {
  'coverage',
  'features',
  'richness',
  'sketch',
  'graph_search',
  'graph_aggregate',
};

/// Shared background study job execution engine used by CLI, MCP, Console, and
/// the Flutter Reader (STUDY-02).
class StudyJobRunner {
  StudyJobRunner(this.library, {StudyJobStore? store})
    : store = store ?? (library is StudyJobLibrary ? library.studyJobStore : MemoryStudyJobStore());

  final Library library;
  final StudyJobStore store;

  static final Map<String, CancellationToken> _activeTokens = {};
  static final Map<String, StreamController<StudyJobProgress>> _progressStreams = {};

  static StreamController<StudyJobProgress> _controllerFor(String jobId) {
    final existing = _progressStreams[jobId];
    if (existing != null && !existing.isClosed) return existing;
    // ignore: close_sinks
    final created = StreamController<StudyJobProgress>.broadcast();
    _progressStreams[jobId] = created;
    return created;
  }

  /// Returns a broadcast progress stream for [jobId] while it is running
  /// in-process (or creates one that will receive updates as soon as [jobId]
  /// starts).
  static Stream<StudyJobProgress> progressStream(String jobId) => _controllerFor(jobId).stream;

  /// Closes and removes any in-process progress stream registered for [jobId].
  static Future<void> closeProgressStream(String jobId) async {
    final controller = _progressStreams.remove(jobId);
    if (controller != null && !controller.isClosed) {
      await controller.close();
    }
  }

  /// Requests immediate cooperative cancellation for an in-process [jobId].
  /// Returns true if an active run token was found and cancelled.
  static bool cancelActive(String jobId) {
    final token = _activeTokens[jobId];
    if (token == null) return false;
    token.cancel();
    return true;
  }

  /// Whether [jobId] currently has an active in-process execution.
  static bool isRunning(String jobId) => _activeTokens.containsKey(jobId);

  void _emit(StudyJobProgress progress) {
    if (_progressStreams[progress.jobId] case final s? when !s.isClosed) {
      s.add(progress);
    }
    reportProgress(
      (progress.fraction * 100).round(),
      total: 100,
      message: '${progress.jobId}: ${progress.phaseLabel}',
    );
  }

  /// Parses, validates, pins, and fingerprints a version-1 research recipe
  /// identically to [researchCommand].
  Future<_PreparedStudy> _prepareRecipe(
    Json raw, {
    required int memoryBudgetMb,
    required int batchSize,
    String? explicitJobId,
  }) async {
    if (raw['version'] != 1) {
      throw const FormatException('Expected a version 1 research recipe');
    }
    final rawSteps = raw['steps'];
    if (rawSteps is! List<Object?> || rawSteps.isEmpty || rawSteps.length > 32) {
      throw const FormatException('Expected 1 to 32 analysis steps');
    }
    final options = _ResearchOptions(
      {...raw}
        ..remove('steps')
        ..remove('checks')
        ..remove('version'),
    );
    final text = options.string('text');
    final reference = options.optional('reference');
    final pinned = options.map('pins');
    final reviews = options.map('reviews');
    options.check();
    for (final review in reviews.entries) {
      final value = review.value;
      if (value is! Json ||
          !researchStatuses.contains(value['status']) ||
          (value.containsKey('note') && value['note'] is! String) ||
          value.keys.any((k) => k != 'status' && k != 'note')) {
        throw FormatException('Invalid review for ${review.key}');
      }
    }

    final targets = await _resolveTextPacks(library, text);
    final sources = reference == null ? <Pack>[] : await _resolveTextPacks(library, reference);
    final targetIds = [for (final p in targets) p.info.id];
    final referenceIds = [for (final p in sources) p.info.id];
    final targetSet = targetIds.toSet();
    if (sources.any((p) => targetSet.contains(p.info.id))) {
      throw const FormatException('Choose disjoint target and reference texts');
    }

    final inputs = <Json>[];
    final pins = <String, String>{};
    final modelProvenance = <String, List<String>>{};
    for (final pack in [...targets, ...sources]) {
      final info = pack.info;
      if (isMcpStoreMode() && !info.licence.availableInCorpus(forStore: true)) {
        throw UserError('Edition "${info.id}" is unavailable in this build');
      }
      final digest = sha256.convert(pack.bytes).toString();
      pins[info.id] = digest;
      final backends = [
        for (final a in pack.annotations)
          if (a.type == 'nlp-provenance' && a.data['backend'] != null) '${a.data['backend']}',
      ];
      modelProvenance[info.id] = backends.toSet().toList()..sort();
      inputs.add({
        ..._source(info),
        'role': targetSet.contains(info.id) ? 'target' : 'reference',
        'revision': info.revision,
        'author': info.author,
        'annotation_backends': backends,
        'language': info.language,
        'tokens': pack.tokenCount,
        'passages': pack.passageCount,
        'sha256': digest,
      });
    }
    if (raw.containsKey('pins') &&
        (pins.length != pinned.length || pins.keys.any((id) => pinned[id] != pins[id]))) {
      throw const FormatException('The installed texts differ from the pinned recipe');
    }

    final parsedSteps = <_PlannedStep>[];
    final seenIds = <String>{};
    for (final (i, step) in rawSteps.indexed) {
      if (step is! Json) throw FormatException('Expected an object at step ${i + 1}');
      final probe = _ResearchOptions(step);
      final op = probe.string('op');
      final id = probe.string('id', op);
      if (!RegExp(r'^[A-Za-z][A-Za-z0-9_-]*$').hasMatch(id) || !seenIds.add(id)) {
        throw FormatException('Give each table a unique simple id. Check "$id"');
      }
      final stepFp = computeStepFingerprint(
        step: step,
        inputPins: pins,
        modelProvenance: modelProvenance,
        engineVersion: folioVersionLabel,
      );
      parsedSteps.add(_PlannedStep(index: i, id: id, op: op, rawStep: step, fingerprint: stepFp));
    }

    final budget = StudyMemoryBudget(budgetMb: memoryBudgetMb);
    final normBatch = batchSize < 0 ? 0 : batchSize;
    final fingerprint = computeStudyFingerprint(
      recipe: raw,
      inputPins: pins,
      modelProvenance: modelProvenance,
      engineVersion: folioVersionLabel,
      options: {'memory_budget_mb': budget.clampedMb, 'batch_size': normBatch},
    );
    final jobId = explicitJobId == null || explicitJobId.trim().isEmpty
        ? computeStudyJobId(fingerprint)
        : explicitJobId.trim();
    if (!isValidStudyJobId(jobId)) {
      throw FormatException('Invalid job_id "$jobId"');
    }

    return _PreparedStudy(
      jobId: jobId,
      fingerprint: fingerprint,
      rawRecipe: raw,
      targets: targets,
      sources: sources,
      targetIds: targetIds,
      referenceIds: referenceIds,
      pins: pins,
      inputs: inputs,
      modelProvenance: modelProvenance,
      reviews: reviews,
      steps: parsedSteps,
      budget: budget,
      batchSize: normBatch,
    );
  }

  /// Evaluates live staleness of a stored [record] against currently installed
  /// packs, their SHA-256 digests, and their recorded NLP/model provenance.
  Future<StudyJobStaleness> checkLiveStaleness(
    StudyJobRecord record, {
    Json? currentRecipe,
    int? memoryBudgetMb,
    int? batchSize,
  }) async {
    final livePins = <String, String>{};
    final liveModels = <String, List<String>>{};
    final installed = {for (final p in library.packs) p.id};
    for (final id in record.inputPins.keys) {
      if (!installed.contains(id)) continue;
      try {
        final pack = await library.open(id);
        livePins[id] = sha256.convert(pack.bytes).toString();
        final backends = [
          for (final a in pack.annotations)
            if (a.type == 'nlp-provenance' && a.data['backend'] != null) '${a.data['backend']}',
        ];
        liveModels[id] = backends.toSet().toList()..sort();
      } catch (_) {
        // Treat unreadable pack as missing so the job is flagged stale.
      }
    }
    return checkStudyJobStaleness(
      record,
      liveInputPins: livePins,
      liveModelProvenance: liveModels,
      currentEngineVersion: folioVersionLabel,
      currentRecipe: currentRecipe,
      memoryBudgetMb: memoryBudgetMb,
      batchSize: batchSize,
    );
  }

  /// Lists all persisted study jobs with live staleness status.
  Future<List<Json>> listJobs() async {
    final jobs = await store.listJobs();
    final out = <Json>[];
    for (final job in jobs) {
      final staleness = await checkLiveStaleness(job);
      out.add(job.toSummaryJson(staleness: staleness));
    }
    return out;
  }

  /// Returns the live status summary of [jobId] (or throws [UserError]).
  Future<Json> inspectJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) throw UserError('Invalid study job id "$jobId"');
    final record = await store.readJob(jobId);
    if (record == null) throw UserError('No study job found with id "$jobId"');
    final staleness = await checkLiveStaleness(record);
    return record.toSummaryJson(staleness: staleness);
  }

  /// Cancels [jobId] (both in-process if active and persisted checkpoint state),
  /// preserving all already-checkpointed steps and batches for later resume.
  Future<Json> cancelJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) throw UserError('Invalid study job id "$jobId"');
    final signalled = cancelActive(jobId);
    final record = await store.readJob(jobId);
    if (record == null) {
      if (signalled) {
        return {'job_id': jobId, 'status': StudyJobStatus.cancelled.name, 'signalled': true};
      }
      throw UserError('No study job found with id "$jobId"');
    }
    if (record.status == StudyJobStatus.completed) {
      return {...record.toSummaryJson(), 'signalled': false};
    }
    final updated = record.copyWith(
      status: StudyJobStatus.cancelled,
      phase: StudyJobPhase.cancelled,
      phaseLabel: 'Cancelled',
      updatedAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await store.writeJob(updated);
    _emit(updated.toProgress());
    return {...updated.toSummaryJson(), 'signalled': signalled};
  }

  /// Deletes [jobId] from the store (cancelling first if running).
  Future<Json> deleteJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) throw UserError('Invalid study job id "$jobId"');
    cancelActive(jobId);
    final deleted = await store.deleteJob(jobId);
    if (!deleted) throw UserError('No study job found with id "$jobId"');
    return {'job_id': jobId, 'deleted': true};
  }

  /// Retrieves the completed result of [jobId] after verifying it is not stale.
  Future<Json> readResult(String jobId, {String format = 'run', String? selectedTable}) async {
    if (!const {'run', 'recipe', 'methods', 'verify'}.contains(format)) {
      throw UserError('Choose run, recipe, methods or verify');
    }
    if (format != 'run' && selectedTable != null) {
      throw UserError('Choose either a table or a report format');
    }
    if (!isValidStudyJobId(jobId)) throw UserError('Invalid study job id "$jobId"');
    final record = await store.readJob(jobId);
    if (record == null) throw UserError('No study job found with id "$jobId"');

    final staleness = await checkLiveStaleness(record);
    if (staleness.isStale) {
      final marked = record.copyWith(
        status: StudyJobStatus.stale,
        staleReasons: staleness.reasons,
        updatedAtIso: DateTime.now().toUtc().toIso8601String(),
      );
      await store.writeJob(marked);
      throw UserError(
        'Study job "$jobId" is stale (${staleness.reasons.join(', ')}). '
        'Re-run with --action=retry or --force_restart=yes.',
      );
    }
    if (record.status != StudyJobStatus.completed) {
      throw UserError(
        'Study job "$jobId" is ${record.status.name} '
        '(${record.completedSteps}/${record.totalSteps} steps). '
        'Use --action=resume to finish it.',
      );
    }

    final result = record.toResearchResult(format: format, selectedTable: selectedTable);
    final tables = result['tables'] as Map<String, List<Json>>;
    if (selectedTable != null && !tables.containsKey(selectedTable)) {
      throw UserError('Choose a table from ${tables.keys.join(', ')}');
    }
    if (format == 'verify') {
      if (record.checksRows == null) {
        throw UserError('Add checks to the recipe before verification');
      }
      final failures = [
        for (final row in record.checksRows!)
          if (row['passed'] == false) row['id'],
      ];
      if (failures.isNotEmpty) {
        throw UserError('Failed research checks: ${failures.join(', ')}');
      }
    }
    return result;
  }

  /// Starts, resumes, or retries a background study job with atomic per-batch
  /// and per-step checkpoints.
  ///
  /// When [maxSteps] > 0 or [maxBatches] > 0, the runner pauses cleanly after
  /// completing that budget and checkpoints all progress so a subsequent
  /// [runJob] / `resume` call finishes with identical tables and review keys.
  Future<StudyJobRunOutcome> runJob({
    String? recipeJson,
    String? jobId,
    int memoryBudgetMb = 128,
    int batchSize = 0,
    int maxSteps = 0,
    int maxBatches = 0,
    bool forceRestart = false,
    bool resumeOnly = false,
    bool retry = false,
    CancellationToken? cancelToken,
    void Function(StudyJobProgress progress)? onProgress,
    Future<void> Function(int stepIndex, String stepId)? beforeStepHook,
  }) async {
    try {
      StudyJobRecord? existing;
      if (jobId != null && jobId.trim().isNotEmpty) {
        if (!isValidStudyJobId(jobId.trim())) {
          throw FormatException('Invalid job_id "${jobId.trim()}"');
        }
        existing = await store.readJob(jobId.trim());
      }

      Json rawRecipe;
      var effBudgetMb = memoryBudgetMb;
      var effBatchSize = batchSize;
      if (recipeJson != null && recipeJson.trim().isNotEmpty) {
        final Object? decoded = jsonDecode(recipeJson);
        if (decoded is! Json) {
          throw const FormatException('Expected a version 1 research recipe');
        }
        rawRecipe = decoded;
      } else if (existing != null) {
        rawRecipe = Map<String, Object?>.from(existing.recipe)..remove('pins');
        if (memoryBudgetMb == 128 && existing.memoryBudgetMb != 128) {
          effBudgetMb = existing.memoryBudgetMb;
        }
        if (batchSize == 0 && existing.batchSize != 0) {
          effBatchSize = existing.batchSize;
        }
      } else {
        throw const FormatException('Provide --recipe or an existing --job_id');
      }

      final prepared = await _prepareRecipe(
        rawRecipe,
        memoryBudgetMb: effBudgetMb,
        batchSize: effBatchSize,
        explicitJobId: jobId,
      );

      existing ??= await store.readJob(prepared.jobId);
      if (resumeOnly && existing == null) {
        throw UserError('No study job found with id "${prepared.jobId}"');
      }

      final nowIso = DateTime.now().toUtc().toIso8601String();
      var resumed = false;
      var reusedSteps = 0;
      var record = StudyJobRecord(
        jobId: prepared.jobId,
        fingerprint: prepared.fingerprint,
        engineVersion: folioVersionLabel,
        status: StudyJobStatus.running,
        phase: StudyJobPhase.validating,
        phaseLabel: 'Validating ${prepared.targets.length} target text(s)…',
        createdAtIso: existing?.createdAtIso ?? nowIso,
        updatedAtIso: nowIso,
        startedAtIso: existing?.startedAtIso ?? nowIso,
        recipe: prepared.rawRecipe,
        targetIds: prepared.targetIds,
        referenceIds: prepared.referenceIds,
        inputPins: prepared.pins,
        inputs: prepared.inputs,
        modelProvenance: prepared.modelProvenance,
        memoryBudgetMb: prepared.budget.clampedMb,
        batchSize: prepared.batchSize,
        totalSteps: prepared.steps.length,
        stepOrder: [for (final s in prepared.steps) s.id],
        attempts: (existing?.attempts ?? 0) + 1,
      );

      if (existing != null) {
        final staleness = checkStudyJobStaleness(
          existing,
          liveInputPins: prepared.pins,
          liveModelProvenance: prepared.modelProvenance,
          currentEngineVersion: folioVersionLabel,
          currentRecipe: prepared.rawRecipe,
          memoryBudgetMb: prepared.budget.clampedMb,
          batchSize: prepared.batchSize,
        );
        if (staleness.isStale && !forceRestart && !retry) {
          final marked = existing.copyWith(
            status: StudyJobStatus.stale,
            staleReasons: staleness.reasons,
            updatedAtIso: nowIso,
          );
          await store.writeJob(marked);
          throw UserError(
            'Study job "${prepared.jobId}" is stale (${staleness.reasons.join(', ')}). '
            'Re-run with --action=retry or --force_restart=yes.',
          );
        }
        if (!staleness.isStale && !forceRestart) {
          if (existing.status == StudyJobStatus.completed && !retry) {
            return StudyJobRunOutcome(
              record: existing,
              resumed: true,
              reusedSteps: existing.completedSteps,
            );
          }
          // Preserve all completed step checkpoints whose step fingerprint matches.
          final kept = <String, StudyStepCheckpoint>{};
          for (final planned in prepared.steps) {
            final prev = existing.stepCheckpoints[planned.id];
            if (prev != null && prev.stepFingerprint == planned.fingerprint) {
              kept[planned.id] = prev;
            }
          }
          final prevPartial = existing.inProgressStep;
          StudyInProgressStep? keptPartial;
          if (prevPartial != null) {
            final match = prepared.steps
                .where(
                  (s) => s.id == prevPartial.stepId && s.fingerprint == prevPartial.stepFingerprint,
                )
                .firstOrNull;
            if (match != null && !kept.containsKey(match.id)) {
              keptPartial = prevPartial;
            }
          }
          reusedSteps = kept.length;
          resumed = reusedSteps > 0 || keptPartial != null;
          record = record.copyWith(
            stepCheckpoints: kept,
            inProgressStep: keptPartial,
            peakEstimatedBytes: existing.peakEstimatedBytes,
            elapsedMs: existing.elapsedMs,
            clearError: true,
            staleReasons: const [],
          );
        }
      }

      final token = cancelToken ?? CancellationToken();
      _activeTokens[record.jobId] = token;
      final watch = Stopwatch()..start();

      void publishProgress(StudyJobRecord rec) {
        final prog = rec.toProgress();
        _emit(prog);
        onProgress?.call(prog);
      }

      bool cancelled() => token.isCancelled || isRequestCancelled();

      try {
        await store.writeJob(record);
        publishProgress(record);
        await Future<void>.delayed(Duration.zero);

        if (cancelled()) {
          record = await _markCancelled(record, watch.elapsedMilliseconds);
          publishProgress(record);
          return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
        }

        // Indexing phase: warm persistent DH-40 sidecar reuse index when needed.
        final hasPendingReuse = prepared.steps.any(
          (s) => s.op == 'reuse' && !record.stepCheckpoints.containsKey(s.id),
        );
        if (hasPendingReuse && library is SidecarIndexLibrary) {
          record = record.copyWith(
            phase: StudyJobPhase.indexing,
            phaseLabel: 'Updating sidecar reuse index…',
            updatedAtIso: DateTime.now().toUtc().toIso8601String(),
          );
          await store.writeJob(record);
          publishProgress(record);
          await Future<void>.delayed(Duration.zero);
          if (cancelled()) {
            record = await _markCancelled(record, watch.elapsedMilliseconds);
            publishProgress(record);
            return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
          }
          await LibraryIndexManager(
            library,
          ).buildReuseIndex([...prepared.targets, ...prepared.sources], cancel: token);
        }

        final packBytesSum = [
          ...prepared.targets,
          ...prepared.sources,
        ].fold<int>(0, (sum, p) => sum + p.bytes.length);
        var peakBytes = math.max(record.peakEstimatedBytes, packBytesSum);
        final effectiveBatchSize = prepared.budget.chooseBatchSize([
          for (final p in prepared.targets) p.bytes.length,
        ], requestedBatchSize: prepared.batchSize);

        var executedStepsThisCall = 0;
        var executedBatchesThisCall = 0;

        for (final planned in prepared.steps) {
          if (record.stepCheckpoints.containsKey(planned.id)) continue;

          if (maxSteps > 0 && executedStepsThisCall >= maxSteps) {
            record = record.copyWith(
              status: StudyJobStatus.paused,
              phase: StudyJobPhase.runningStep,
              phaseLabel: 'Paused after ${record.completedSteps}/${prepared.steps.length} step(s)',
              elapsedMs: record.elapsedMs + watch.elapsedMilliseconds,
              peakEstimatedBytes: peakBytes,
              updatedAtIso: DateTime.now().toUtc().toIso8601String(),
            );
            await store.writeJob(record);
            publishProgress(record);
            return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
          }

          if (cancelled()) {
            record = await _markCancelled(record, watch.elapsedMilliseconds, peakBytes: peakBytes);
            publishProgress(record);
            return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
          }

          if (beforeStepHook != null) {
            await beforeStepHook(planned.index, planned.id);
          }

          final stepWatch = Stopwatch()..start();
          final canBatch =
              _packSeparableStudyOps.contains(planned.op) &&
              prepared.targets.length > effectiveBatchSize;

          if (canBatch) {
            final batches = <List<Pack>>[];
            for (var start = 0; start < prepared.targets.length; start += effectiveBatchSize) {
              final end = math.min(start + effectiveBatchSize, prepared.targets.length);
              batches.add(prepared.targets.sublist(start, end));
            }
            var completedBatches = <StudyBatchCheckpoint>[];
            final prevPartial = record.inProgressStep;
            if (prevPartial != null &&
                prevPartial.stepId == planned.id &&
                prevPartial.stepFingerprint == planned.fingerprint &&
                prevPartial.totalBatches == batches.length) {
              completedBatches = List<StudyBatchCheckpoint>.of(prevPartial.completedBatches);
            }

            Json? lastResolved;
            for (var b = completedBatches.length; b < batches.length; b++) {
              if (maxBatches > 0 && executedBatchesThisCall >= maxBatches) {
                record = record.copyWith(
                  status: StudyJobStatus.paused,
                  phase: StudyJobPhase.runningStep,
                  phaseLabel:
                      'Paused in ${planned.id} (${completedBatches.length}/${batches.length} batches)',
                  inProgressStep: StudyInProgressStep(
                    stepIndex: planned.index,
                    stepId: planned.id,
                    stepOp: planned.op,
                    stepFingerprint: planned.fingerprint,
                    totalBatches: batches.length,
                    completedBatches: completedBatches,
                  ),
                  elapsedMs: record.elapsedMs + watch.elapsedMilliseconds,
                  peakEstimatedBytes: peakBytes,
                  updatedAtIso: DateTime.now().toUtc().toIso8601String(),
                );
                await store.writeJob(record);
                publishProgress(record);
                return StudyJobRunOutcome(
                  record: record,
                  resumed: resumed,
                  reusedSteps: reusedSteps,
                );
              }
              if (cancelled()) {
                record = await _markCancelled(
                  record.copyWith(
                    inProgressStep: StudyInProgressStep(
                      stepIndex: planned.index,
                      stepId: planned.id,
                      stepOp: planned.op,
                      stepFingerprint: planned.fingerprint,
                      totalBatches: batches.length,
                      completedBatches: completedBatches,
                    ),
                  ),
                  watch.elapsedMilliseconds,
                  peakBytes: peakBytes,
                );
                publishProgress(record);
                return StudyJobRunOutcome(
                  record: record,
                  resumed: resumed,
                  reusedSteps: reusedSteps,
                );
              }

              final batchPacks = batches[b];
              record = record.copyWith(
                status: StudyJobStatus.running,
                phase: StudyJobPhase.runningStep,
                phaseLabel:
                    'Step ${planned.index + 1}/${prepared.steps.length}: ${planned.id} '
                    '(batch ${b + 1}/${batches.length})',
                inProgressStep: StudyInProgressStep(
                  stepIndex: planned.index,
                  stepId: planned.id,
                  stepOp: planned.op,
                  stepFingerprint: planned.fingerprint,
                  totalBatches: batches.length,
                  completedBatches: completedBatches,
                ),
                updatedAtIso: DateTime.now().toUtc().toIso8601String(),
              );
              publishProgress(record);
              await Future<void>.delayed(Duration.zero);

              final args = _ResearchOptions(planned.rawStep);
              final op = args.string('op');
              args.string('id', op);
              final batchRows = await _runAnalysis(library, batchPacks, prepared.sources, op, args);
              args.check();
              lastResolved = args.resolved;

              final batchEst =
                  batchPacks.fold<int>(0, (s, p) => s + p.bytes.length) +
                  StudyMemoryBudget.estimateJsonBytes(batchRows);
              peakBytes = math.max(peakBytes, batchEst);

              completedBatches = [
                ...completedBatches,
                StudyBatchCheckpoint(
                  batchIndex: b,
                  batchCount: batches.length,
                  packIds: [for (final p in batchPacks) p.info.id],
                  rows: batchRows,
                  completedAtIso: DateTime.now().toUtc().toIso8601String(),
                ),
              ];
              executedBatchesThisCall++;

              // Checkpoint completed batch atomically.
              record = record.copyWith(
                inProgressStep: StudyInProgressStep(
                  stepIndex: planned.index,
                  stepId: planned.id,
                  stepOp: planned.op,
                  stepFingerprint: planned.fingerprint,
                  totalBatches: batches.length,
                  completedBatches: completedBatches,
                ),
                peakEstimatedBytes: peakBytes,
                updatedAtIso: DateTime.now().toUtc().toIso8601String(),
              );
              await store.writeJob(record);
              publishProgress(record);
            }

            // All batches complete: merge rows in deterministic batch order.
            final mergedRows = <Json>[for (final batch in completedBatches) ...batch.rows];
            if (lastResolved == null) {
              // Edge case: all batches were already checkpointed before resume.
              final args = _ResearchOptions(planned.rawStep);
              final op = args.string('op');
              args.string('id', op);
              await _runAnalysis(library, const [], prepared.sources, op, args);
              args.check();
              lastResolved = args.resolved;
            }
            peakBytes = math.max(
              peakBytes,
              packBytesSum + StudyMemoryBudget.estimateJsonBytes(mergedRows),
            );
            final updatedCheckpoints = Map<String, StudyStepCheckpoint>.from(record.stepCheckpoints)
              ..[planned.id] = StudyStepCheckpoint(
                stepIndex: planned.index,
                stepId: planned.id,
                stepOp: planned.op,
                stepFingerprint: planned.fingerprint,
                resolvedStep: lastResolved,
                rows: mergedRows,
                durationMs: stepWatch.elapsedMilliseconds,
                completedAtIso: DateTime.now().toUtc().toIso8601String(),
                batchCount: batches.length,
              );
            record = record.copyWith(
              stepCheckpoints: updatedCheckpoints,
              clearInProgressStep: true,
              peakEstimatedBytes: peakBytes,
              updatedAtIso: DateTime.now().toUtc().toIso8601String(),
            );
            await store.writeJob(record);
            publishProgress(record);
            executedStepsThisCall++;
          } else {
            record = record.copyWith(
              status: StudyJobStatus.running,
              phase: StudyJobPhase.runningStep,
              phaseLabel: 'Step ${planned.index + 1}/${prepared.steps.length}: ${planned.id}',
              inProgressStep: StudyInProgressStep(
                stepIndex: planned.index,
                stepId: planned.id,
                stepOp: planned.op,
                stepFingerprint: planned.fingerprint,
                totalBatches: 1,
                completedBatches: const [],
              ),
              updatedAtIso: DateTime.now().toUtc().toIso8601String(),
            );
            publishProgress(record);
            await Future<void>.delayed(Duration.zero);
            if (cancelled()) {
              record = await _markCancelled(
                record.copyWith(clearInProgressStep: true),
                watch.elapsedMilliseconds,
                peakBytes: peakBytes,
              );
              publishProgress(record);
              return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
            }

            final args = _ResearchOptions(planned.rawStep);
            final op = args.string('op');
            args.string('id', op);
            final rows = await _runAnalysis(library, prepared.targets, prepared.sources, op, args);
            args.check();
            if (op == 'reuse' || op == 'semantic') {
              for (final row in rows) {
                final key = row['review_key'] as String;
                final review = prepared.reviews[key] as Json?;
                row['status'] = review?['status'] ?? 'candidate';
                row['note'] = review?['note'] ?? '';
              }
            }
            peakBytes = math.max(
              peakBytes,
              packBytesSum + StudyMemoryBudget.estimateJsonBytes(rows),
            );
            final updatedCheckpoints = Map<String, StudyStepCheckpoint>.from(record.stepCheckpoints)
              ..[planned.id] = StudyStepCheckpoint(
                stepIndex: planned.index,
                stepId: planned.id,
                stepOp: planned.op,
                stepFingerprint: planned.fingerprint,
                resolvedStep: args.resolved,
                rows: rows,
                durationMs: stepWatch.elapsedMilliseconds,
                completedAtIso: DateTime.now().toUtc().toIso8601String(),
              );
            record = record.copyWith(
              stepCheckpoints: updatedCheckpoints,
              clearInProgressStep: true,
              peakEstimatedBytes: peakBytes,
              updatedAtIso: DateTime.now().toUtc().toIso8601String(),
            );
            await store.writeJob(record);
            publishProgress(record);
            executedStepsThisCall++;
          }
        }

        // Recompute unmatched_reviews identically to _research across all reuse/semantic rows.
        final pendingReviews = prepared.reviews.keys.toSet();
        final allTables = <String, List<Json>>{};
        for (final planned in prepared.steps) {
          final cp = record.stepCheckpoints[planned.id]!;
          allTables[planned.id] = cp.rows;
          if (planned.op == 'reuse' || planned.op == 'semantic') {
            for (final row in cp.rows) {
              final key = row['review_key'];
              if (key is String) pendingReviews.remove(key);
            }
          }
        }

        // Checks phase.
        Json? summary;
        List<Json>? checksRows;
        if (prepared.rawRecipe.containsKey('checks')) {
          record = record.copyWith(
            phase: StudyJobPhase.checking,
            phaseLabel: 'Verifying recipe checks…',
            updatedAtIso: DateTime.now().toUtc().toIso8601String(),
          );
          publishProgress(record);
          checksRows = _researchChecks(prepared.rawRecipe['checks'], allTables);
          final failures = [
            for (final row in checksRows)
              if (row['passed'] == false) row['id'],
          ];
          summary = {'total': checksRows.length, 'passed': checksRows.length - failures.length};
        }

        final finishedAt = DateTime.now().toUtc().toIso8601String();
        record = record.copyWith(
          status: StudyJobStatus.completed,
          phase: StudyJobPhase.completed,
          phaseLabel: 'Completed (${prepared.steps.length}/${prepared.steps.length} steps)',
          completedAtIso: finishedAt,
          updatedAtIso: finishedAt,
          clearInProgressStep: true,
          checkSummary: summary,
          checksRows: checksRows,
          unmatchedReviews: pendingReviews.toList(),
          peakEstimatedBytes: peakBytes,
          elapsedMs: record.elapsedMs + watch.elapsedMilliseconds,
          clearError: true,
          staleReasons: const [],
        );
        await store.writeJob(record);
        publishProgress(record);
        return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
      } on CancelledException {
        record = await _markCancelled(record, watch.elapsedMilliseconds);
        publishProgress(record);
        return StudyJobRunOutcome(record: record, resumed: resumed, reusedSteps: reusedSteps);
      } catch (e) {
        final message = e is FormatException
            ? e.message
            : e is UserError
            ? e.message
            : '$e';
        record = record.copyWith(
          status: StudyJobStatus.failed,
          phase: StudyJobPhase.failed,
          phaseLabel: 'Failed: $message',
          errorMessage: message,
          elapsedMs: record.elapsedMs + watch.elapsedMilliseconds,
          updatedAtIso: DateTime.now().toUtc().toIso8601String(),
        );
        await store.writeJob(record);
        publishProgress(record);
        if (e is UserError) rethrow;
        throw UserError(message);
      } finally {
        _activeTokens.remove(record.jobId);
      }
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
  }

  Future<StudyJobRecord> _markCancelled(
    StudyJobRecord record,
    int elapsedDeltaMs, {
    int? peakBytes,
  }) async {
    final updated = record.copyWith(
      status: StudyJobStatus.cancelled,
      phase: StudyJobPhase.cancelled,
      phaseLabel: 'Cancelled (${record.completedSteps}/${record.totalSteps} steps checkpointed)',
      elapsedMs: record.elapsedMs + elapsedDeltaMs,
      peakEstimatedBytes: peakBytes ?? record.peakEstimatedBytes,
      updatedAtIso: DateTime.now().toUtc().toIso8601String(),
    );
    await store.writeJob(updated);
    return updated;
  }
}

class StudyJobRunOutcome {
  const StudyJobRunOutcome({
    required this.record,
    required this.resumed,
    required this.reusedSteps,
  });

  final StudyJobRecord record;
  final bool resumed;
  final int reusedSteps;
}

class _PlannedStep {
  const _PlannedStep({
    required this.index,
    required this.id,
    required this.op,
    required this.rawStep,
    required this.fingerprint,
  });

  final int index;
  final String id;
  final String op;
  final Json rawStep;
  final String fingerprint;
}

class _PreparedStudy {
  const _PreparedStudy({
    required this.jobId,
    required this.fingerprint,
    required this.rawRecipe,
    required this.targets,
    required this.sources,
    required this.targetIds,
    required this.referenceIds,
    required this.pins,
    required this.inputs,
    required this.modelProvenance,
    required this.reviews,
    required this.steps,
    required this.budget,
    required this.batchSize,
  });

  final String jobId;
  final String fingerprint;
  final Json rawRecipe;
  final List<Pack> targets;
  final List<Pack> sources;
  final List<String> targetIds;
  final List<String> referenceIds;
  final Map<String, String> pins;
  final List<Json> inputs;
  final Map<String, List<String>> modelProvenance;
  final Json reviews;
  final List<_PlannedStep> steps;
  final StudyMemoryBudget budget;
  final int batchSize;
}

Future<Json> _studyJob(Library library, Json a) async {
  final action = (a['action'] as String).trim().toLowerCase();
  final jobId = a['job_id'] as String?;
  final recipe = a['recipe'] as String?;
  final table = a['table'] as String?;
  final format = (a['format'] as String).trim().toLowerCase();
  final budgetMb = (a['memory_budget_mb'] as int).clamp(16, 4096);
  final batchSize = (a['batch_size'] as int).clamp(0, 100);
  final maxSteps = (a['max_steps'] as int).clamp(0, 32);
  final forceRestart = (a['force_restart'] as String).trim().toLowerCase() == 'yes';

  final runner = StudyJobRunner(library);
  switch (action) {
    case 'list':
      final jobs = await runner.listJobs();
      return {'action': 'list', 'count': jobs.length, 'jobs': jobs};
    case 'status':
      if (jobId == null || jobId.trim().isEmpty) {
        final jobs = await runner.listJobs();
        return {'action': 'list', 'count': jobs.length, 'jobs': jobs};
      }
      final summary = await runner.inspectJob(jobId.trim());
      return {'action': 'status', ...summary};
    case 'cancel':
      if (jobId == null || jobId.trim().isEmpty) {
        throw UserError('Specify --job_id to cancel a study job');
      }
      final res = await runner.cancelJob(jobId.trim());
      return {'action': 'cancel', ...res};
    case 'delete':
      if (jobId == null || jobId.trim().isEmpty) {
        throw UserError('Specify --job_id to delete a study job');
      }
      final res = await runner.deleteJob(jobId.trim());
      return {'action': 'delete', ...res};
    case 'result':
      if (jobId == null || jobId.trim().isEmpty) {
        throw UserError('Specify --job_id to retrieve a study result');
      }
      final result = await runner.readResult(jobId.trim(), format: format, selectedTable: table);
      return {'action': 'result', ...result};
    case 'run':
    case 'start':
    case 'resume':
    case 'retry':
      final outcome = await runner.runJob(
        recipeJson: recipe,
        jobId: jobId,
        memoryBudgetMb: budgetMb,
        batchSize: batchSize,
        maxSteps: maxSteps,
        forceRestart: forceRestart,
        resumeOnly: action == 'resume',
        retry: action == 'retry',
        cancelToken: currentCancellationToken(),
      );
      final rec = outcome.record;
      final summary = rec.toSummaryJson();
      if (rec.status == StudyJobStatus.completed && (table != null || format != 'run')) {
        final result = await runner.readResult(rec.jobId, format: format, selectedTable: table);
        return {
          'action': action,
          'resumed': outcome.resumed,
          'reused_steps': outcome.reusedSteps,
          ...summary,
          ...result,
        };
      }
      if (rec.status == StudyJobStatus.completed) {
        final result = rec.toResearchResult(format: format);
        return {
          'action': action,
          'resumed': outcome.resumed,
          'reused_steps': outcome.reusedSteps,
          ...summary,
          ...result,
        };
      }
      return {
        'action': action,
        'resumed': outcome.resumed,
        'reused_steps': outcome.reusedSteps,
        ...summary,
      };
    default:
      throw UserError(
        'Unknown action "$action": use list, run, start, status, resume, retry, cancel, result, or delete',
      );
  }
}

String _showStudyJob(Json r) {
  final action = r['action'] as String? ?? 'list';
  if (r.containsKey('tables') && (r['selected'] != null || r['format'] != 'run')) {
    return _showResearch(r);
  }
  switch (action) {
    case 'list':
      final jobs = _list(r, 'jobs');
      if (jobs.isEmpty) return 'No background study jobs saved.';
      final lines = <String>['Background study jobs (${jobs.length}):'];
      for (final j in jobs) {
        final pct = (((j['fraction'] as num?) ?? 0) * 100).round();
        final stale = j['stale'] == true ? ' [STALE: ${(j['reasons'] as List).join(', ')}]' : '';
        lines.add(
          '  ${j['job_id']} · ${j['status']} · ${j['completed_steps']}/${j['total_steps']} '
          'steps ($pct%)$stale · ${j['phase_label']}',
        );
      }
      return lines.join('\n');
    case 'result':
      return _showResearch(r);
    case 'delete':
      return 'Deleted study job ${r['job_id']}.';
    default:
      final pct = (((r['fraction'] as num?) ?? 0) * 100).round();
      final lines = <String>[
        'Study job ${r['job_id']}: ${r['status']} ($pct% · '
            '${r['completed_steps'] ?? 0}/${r['total_steps'] ?? 0} steps)',
        if (r['phase_label'] != null && '${r['phase_label']}'.isNotEmpty)
          '  Phase: ${r['phase_label']}',
        if (r['resumed'] == true) '  Resumed (${r['reused_steps'] ?? 0} cached step(s) reused)',
        if (r['stale'] == true && r['reasons'] is List)
          '  Stale: ${(r['reasons'] as List).join(', ')}',
        if (r['error'] != null) '  Error: ${r['error']}',
      ];
      if (r['tables'] is Map<String, List<Json>>) {
        final tables = r['tables'] as Map<String, List<Json>>;
        lines.add(
          '  Tables: ${tables.entries.map((e) => '${e.key} (${e.value.length})').join(', ')}',
        );
      }
      return lines.join('\n');
  }
}
