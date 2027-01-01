import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('STUDY-02 pure-Dart study job engine', () {
    test('deterministic job IDs and fingerprints ignore JSON key ordering', () {
      final recipeA = <String, Object?>{
        'version': 1,
        'text': 'a,b',
        'steps': [
          {'op': 'coverage', 'id': 'cov'},
          {'id': 'feat', 'layer': 'pos', 'op': 'features', 'unit': 'pack'},
        ],
      };
      final recipeB = <String, Object?>{
        'steps': [
          {'id': 'cov', 'op': 'coverage'},
          {'unit': 'pack', 'op': 'features', 'id': 'feat', 'layer': 'pos'},
        ],
        'text': 'a,b',
        'version': 1,
      };
      final pinsA = {'b': '2222', 'a': '1111'};
      final pinsB = {'a': '1111', 'b': '2222'};
      final modelsA = {
        'a': ['stanza-v2', 'crisp-v1'],
        'b': <String>[],
      };
      final modelsB = {
        'b': <String>[],
        'a': ['crisp-v1', 'stanza-v2'],
      };

      final fpA = computeStudyFingerprint(
        recipe: recipeA,
        inputPins: pinsA,
        modelProvenance: modelsA,
        engineVersion: 'CrispFolio 1.0',
        options: {'memory_budget_mb': 128, 'batch_size': 0},
      );
      final fpB = computeStudyFingerprint(
        recipe: recipeB,
        inputPins: pinsB,
        modelProvenance: modelsB,
        engineVersion: 'CrispFolio 1.0',
        options: {'batch_size': 0, 'memory_budget_mb': 128},
      );

      expect(fpA, fpB);
      expect(fpA.length, 64);
      final jobId = computeStudyJobId(fpA);
      expect(jobId, startsWith('study-'));
      expect(jobId.length, 18);
      expect(isValidStudyJobId(jobId), isTrue);
    });

    test('isValidStudyJobId rejects traversal and unsafe characters', () {
      expect(isValidStudyJobId('study-0123456789ab'), isTrue);
      expect(isValidStudyJobId('my_job.v1'), isTrue);
      expect(isValidStudyJobId(''), isFalse);
      expect(isValidStudyJobId('../escape'), isFalse);
      expect(isValidStudyJobId('a..b'), isFalse);
      expect(isValidStudyJobId('dir/job'), isFalse);
      expect(isValidStudyJobId('has space'), isFalse);
      expect(isValidStudyJobId('-leading-dash'), isFalse);
    });

    test('StudyMemoryBudget chooses batch size from pack sizes and clamps overrides', () {
      const budget = StudyMemoryBudget(budgetMb: 16);
      // 40% of 16 MB = ~6.7 MB; with 3x expansion, 2 MB packs fit 1 per batch.
      expect(budget.chooseBatchSize([2 * 1024 * 1024, 2 * 1024 * 1024, 2 * 1024 * 1024]), 1);
      // Small packs fit in a single batch.
      expect(budget.chooseBatchSize([10000, 12000, 8000]), 3);
      // Explicit batch size overrides auto.
      expect(budget.chooseBatchSize([10000, 12000, 8000], requestedBatchSize: 2), 2);
      expect(
        budget.isWithinBudget(
          StudyMemoryBudget.estimateJsonBytes({
            'rows': [1, 2, 3],
          }),
        ),
        isTrue,
      );
    });

    test('StudyJobRecord round-trips JSON with batch & step checkpoints', () {
      final record = StudyJobRecord(
        jobId: 'study-abcdef012345',
        fingerprint: 'abcdef012345' * 5 + 'abcd',
        engineVersion: 'CrispFolio 1.0',
        status: StudyJobStatus.paused,
        phase: StudyJobPhase.runningStep,
        phaseLabel: 'Paused in feat (1/2 batches)',
        createdAtIso: '2027-01-01T10:00:00.000Z',
        updatedAtIso: '2027-01-01T10:01:00.000Z',
        startedAtIso: '2027-01-01T10:00:01.000Z',
        recipe: {
          'version': 1,
          'text': 'p1,p2',
          'steps': [
            {'op': 'coverage'},
            {'op': 'features', 'layer': 'pos'},
          ],
        },
        targetIds: const ['p1', 'p2'],
        referenceIds: const [],
        inputPins: const {'p1': 'sha-p1', 'p2': 'sha-p2'},
        inputs: const [
          {'id': 'p1', 'role': 'target', 'sha256': 'sha-p1'},
          {'id': 'p2', 'role': 'target', 'sha256': 'sha-p2'},
        ],
        modelProvenance: const {
          'p1': ['crisp-v1'],
          'p2': [],
        },
        memoryBudgetMb: 64,
        batchSize: 1,
        totalSteps: 2,
        stepOrder: const ['coverage', 'features'],
        stepCheckpoints: const {
          'coverage': StudyStepCheckpoint(
            stepIndex: 0,
            stepId: 'coverage',
            stepOp: 'coverage',
            stepFingerprint: 'fp-cov',
            resolvedStep: {'op': 'coverage', 'id': 'coverage'},
            rows: [
              {'pack': 'p1', 'layer': 'surface', 'tokens': 10},
            ],
            durationMs: 12,
            completedAtIso: '2027-01-01T10:00:10.000Z',
            batchCount: 2,
          ),
        },
        inProgressStep: const StudyInProgressStep(
          stepIndex: 1,
          stepId: 'features',
          stepOp: 'features',
          stepFingerprint: 'fp-feat',
          totalBatches: 2,
          completedBatches: [
            StudyBatchCheckpoint(
              batchIndex: 0,
              batchCount: 2,
              packIds: ['p1'],
              rows: [
                {'pack': 'p1', 'value': 'NOUN', 'count': 3},
              ],
              completedAtIso: '2027-01-01T10:00:30.000Z',
            ),
          ],
        ),
        peakEstimatedBytes: 4096,
        elapsedMs: 42,
        attempts: 1,
      );

      expect(record.completedSteps, 1);
      expect(record.fraction, closeTo(0.75, 1e-6));

      final restored = StudyJobRecord.fromJson(record.toJson());
      expect(restored.jobId, record.jobId);
      expect(restored.status, StudyJobStatus.paused);
      expect(restored.stepCheckpoints['coverage']?.rowCount, 1);
      expect(restored.stepCheckpoints['coverage']?.batchCount, 2);
      expect(restored.inProgressStep?.completedBatches.length, 1);
      expect(restored.inProgressStep?.completedBatches.single.packIds, ['p1']);
      expect(restored.memoryBudgetMb, 64);
      expect(restored.batchSize, 1);
    });

    test('checkStudyJobStaleness flags changed inputs, models, recipe, engine, and options', () {
      final base = StudyJobRecord(
        jobId: 'study-1234567890ab',
        fingerprint: 'f' * 64,
        engineVersion: 'CrispFolio 1.0',
        status: StudyJobStatus.completed,
        phase: StudyJobPhase.completed,
        phaseLabel: 'Completed',
        createdAtIso: '2027-01-01T10:00:00.000Z',
        updatedAtIso: '2027-01-01T10:01:00.000Z',
        recipe: {
          'version': 1,
          'text': 'p1',
          'steps': [
            {'op': 'coverage'},
          ],
        },
        targetIds: ['p1'],
        referenceIds: [],
        inputPins: {'p1': 'digest-v1'},
        inputs: [],
        modelProvenance: {
          'p1': ['stanza-1.0'],
        },
        memoryBudgetMb: 128,
        batchSize: 0,
        totalSteps: 1,
        stepOrder: ['coverage'],
        stepCheckpoints: {
          'coverage': StudyStepCheckpoint(
            stepIndex: 0,
            stepId: 'coverage',
            stepOp: 'coverage',
            stepFingerprint: 'step-fp',
            resolvedStep: {'op': 'coverage', 'id': 'coverage'},
            rows: [],
            durationMs: 5,
            completedAtIso: '2027-01-01T10:01:00.000Z',
          ),
        },
      );

      final fresh = checkStudyJobStaleness(
        base,
        liveInputPins: const {'p1': 'digest-v1'},
        liveModelProvenance: const {
          'p1': ['stanza-1.0'],
        },
        currentEngineVersion: 'CrispFolio 1.0',
        memoryBudgetMb: 128,
        batchSize: 0,
      );
      expect(fresh.isStale, isFalse);
      expect(fresh.reasons, isEmpty);

      final stale = checkStudyJobStaleness(
        base,
        liveInputPins: const {'p1': 'digest-v2'},
        liveModelProvenance: const {
          'p1': ['stanza-2.0'],
        },
        currentEngineVersion: 'CrispFolio 2.0',
        currentRecipe: const {
          'version': 1,
          'text': 'p1',
          'steps': [
            {'op': 'richness'},
          ],
        },
        memoryBudgetMb: 64,
        batchSize: 2,
      );
      expect(stale.isStale, isTrue);
      expect(
        stale.reasons,
        containsAll([
          'engine_changed:CrispFolio 1.0->CrispFolio 2.0',
          'input_changed:p1',
          'model_changed:p1',
          'recipe_changed',
          'options_changed:memory_budget_mb',
          'options_changed:batch_size',
        ]),
      );
      expect(stale.invalidatedStepIds, contains('coverage'));
    });
  });
}
