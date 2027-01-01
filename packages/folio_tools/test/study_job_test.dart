import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Pack _makeConlluPack(
  String id,
  List<String> sentences, {
  List<(String, int, int, Map<String, String>)> annotations = const [],
}) {
  final info = PackInfo(
    id: id,
    title: 'Text $id',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'https://example.org/$id',
  );
  final result = importConllu(info, sentences);
  for (final (type, start, end, data) in annotations) {
    result.pack.annotations.add(Annotation(type, start, end, data));
  }
  return Pack.open(result.pack.build());
}

void main() {
  late Directory tempDir;
  late Pack targetA;
  late Pack targetB;
  late Pack targetC;
  late Pack sourcePack;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('folio_study02_');
    targetA = _makeConlluPack('t1', [
      '1\tArma\tarma\tNOUN\t_\tCase=Acc|Number=Plur\t2\tobj\t_\t_\n'
          '2\tcano\tcano\tVERB\t_\tTense=Pres|Voice=Act\t0\troot\t_\t_\n'
          '3\tvirum\tvir\tNOUN\t_\tCase=Acc|Number=Sing\t2\tobj\t_\t_\n'
          '4\tTroiae\tTroia\tPROPN\t_\tCase=Gen|Number=Sing\t3\tnmod\t_\t_\n'
          '5\tprimus\tprimus\tADJ\t_\tCase=Nom|Number=Sing\t2\txcomp\t_\t_\n',
    ]);
    targetB = _makeConlluPack('t2', [
      '1\tGallia\tGallia\tPROPN\t_\tCase=Nom|Number=Sing\t4\tnsubj:pass\t_\t_\n'
          '2\test\tsum\tAUX\t_\tTense=Pres|Voice=Act\t4\taux:pass\t_\t_\n'
          '3\tomnis\tomnis\tDET\t_\tCase=Nom|Number=Sing\t1\tdet\t_\t_\n'
          '4\tdivisa\tdivido\tVERB\t_\tTense=Past|Voice=Pass\t0\troot\t_\t_\n'
          '5\tpartes\tpars\tNOUN\t_\tCase=Acc|Number=Plur\t4\tobl\t_\t_\n',
    ]);
    targetC = _makeConlluPack('t3', [
      '1\tArma\tarma\tNOUN\t_\tCase=Acc|Number=Plur\t2\tobj\t_\t_\n'
          '2\tcano\tcano\tVERB\t_\tTense=Pres|Voice=Act\t0\troot\t_\t_\n'
          '3\tvirum\tvir\tNOUN\t_\tCase=Acc|Number=Sing\t2\tobj\t_\t_\n'
          '4\tTroiae\tTroia\tPROPN\t_\tCase=Gen|Number=Sing\t3\tnmod\t_\t_\n'
          '5\tprimus\tprimus\tADJ\t_\tCase=Nom|Number=Sing\t2\txcomp\t_\t_\n',
    ]);
    sourcePack = _makeConlluPack('src', [
      '1\tArma\tarma\tNOUN\t_\tCase=Acc|Number=Plur\t2\tobj\t_\t_\n'
          '2\tcano\tcano\tVERB\t_\tTense=Pres|Voice=Act\t0\troot\t_\t_\n'
          '3\tvirum\tvir\tNOUN\t_\tCase=Acc|Number=Sing\t2\tobj\t_\t_\n'
          '4\tTroiae\tTroia\tPROPN\t_\tCase=Gen|Number=Sing\t3\tnmod\t_\t_\n'
          '5\tprimus\tprimus\tADJ\t_\tCase=Nom|Number=Sing\t2\txcomp\t_\t_\n',
    ]);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<FolderLibrary> openPopulatedFolder() async {
    final lib = FolderLibrary(tempDir);
    for (final p in [targetA, targetB, targetC, sourcePack]) {
      await lib.store(p.bytes);
    }
    return lib;
  }

  group('STUDY-02 background study jobs (CLI, MCP, disk checkpoints)', () {
    test('interrupted & resumed batched job across FolderLibrary restarts reproduces '
        'uninterrupted folio research tables, checks, and review keys identically', () async {
      final lib1 = await openPopulatedFolder();

      // First run uninterrupted folio research to get the ground-truth baseline.
      final initialRecipe = <String, Object?>{
        'version': 1,
        'text': 't1,t2,t3',
        'reference': 'src',
        'steps': [
          {'op': 'coverage', 'id': 'cov'},
          {'op': 'features', 'id': 'pos', 'layer': 'pos', 'unit': 'pack'},
          {'op': 'richness', 'id': 'rich'},
          {'op': 'reuse', 'id': 'reuse', 'mode': 'verbatim', 'min_tokens': 4},
          {'op': 'examples', 'layer': 'morph:Case', 'value': 'Acc', 'limit': 1},
        ],
        'checks': [
          {'id': 'cov_rows', 'table': 'cov', 'rows': 21},
          {'id': 'rich_rows', 'table': 'rich', 'rows': 3},
          // Two accusatives in t1 and t3, one in t2. Limit the preview across all packs.
          {'id': 'acc', 'table': 'examples', 'column': 'total_hits', 'equals': 5},
        ],
      };
      final baselineRaw = await researchCommand(lib1, {'recipe': jsonEncode(initialRecipe)});
      final baselineReuse = (baselineRaw['tables'] as Map<String, List<Json>>)['reuse']!;
      expect(baselineReuse, isNotEmpty);
      final firstKey = baselineReuse.first['review_key'] as String;

      // Add a real review + an unmatched review so review propagation is tested too.
      final reviewedRecipe = {
        ...initialRecipe,
        'reviews': {
          firstKey: {'status': 'supported', 'note': 'Verified parallel'},
          'orphan-key': {'status': 'rejected', 'note': 'Does not match'},
        },
      };
      final baseline = await researchCommand(lib1, {'recipe': jsonEncode(reviewedRecipe)});

      // Phase 1: Run only step 1 via CLI study-job command with batch_size=1.
      final step1Res = await studyJobCommand(lib1, {
        'action': 'run',
        'recipe': jsonEncode(reviewedRecipe),
        'batch_size': 1,
        'max_steps': 1,
      });
      expect(step1Res['status'], 'paused');
      expect(step1Res['completed_steps'], 1);
      expect(step1Res['total_steps'], 5);
      final jobId = step1Res['job_id'] as String;
      expect(jobId, startsWith('study-'));

      // Verify atomic disk checkpoint with zero leftover .tmp files.
      final jobsDir = Directory('${tempDir.path}/jobs');
      expect(await jobsDir.exists(), isTrue);
      final files = await jobsDir.list().toList();
      expect(files.map((e) => e.uri.pathSegments.last), ['$jobId.folio-job.json']);

      // Phase 2: Simulate full process restart (brand-new FolderLibrary) and
      // pause mid-step inside step 2 ('pos') after completing only 1 of 3 pack batches!
      final lib2 = FolderLibrary(tempDir);
      final runner2 = StudyJobRunner(lib2);
      final midStep = await runner2.runJob(jobId: jobId, resumeOnly: true, maxBatches: 1);
      expect(midStep.resumed, isTrue);
      expect(midStep.reusedSteps, 1);
      expect(midStep.record.status, StudyJobStatus.paused);
      expect(midStep.record.inProgressStep?.stepId, 'pos');
      expect(midStep.record.inProgressStep?.completedBatches.length, 1);
      expect(midStep.record.inProgressStep?.totalBatches, 3);

      // Phase 3: Simulate a second restart (brand-new FolderLibrary) and resume
      // via CLI study-job command to completion!
      final lib3 = FolderLibrary(tempDir);
      final finalRes = await studyJobCommand(lib3, {'action': 'resume', 'job_id': jobId});
      expect(finalRes['status'], 'completed');
      expect(finalRes['resumed'], isTrue);
      expect(finalRes['completed_steps'], 5);
      expect(finalRes['total_steps'], 5);

      // Verify DH-40 sidecar reuse index was built during the indexing phase!
      final sidecars = await lib3.sidecarStore.listSidecars();
      expect(sidecars.any((s) => s.name.endsWith('.folio-ridx')), isTrue);

      // Retrieve via action=result and verify 100% parity with uninterrupted baseline!
      final result = await studyJobCommand(lib3, {'action': 'result', 'job_id': jobId});
      expect(result['tables'], equals(baseline['tables']));
      expect(result['unmatched_reviews'], equals(baseline['unmatched_reviews']));
      expect(result['check_summary'], equals(baseline['check_summary']));
      expect(result['check_summary'], {'total': 3, 'passed': 3});
      final preview = (result['tables'] as Map<String, List<Json>>)['examples']!.single;
      expect(preview['node'], 'Arma');
      expect(preview['total_hits'], 5);
      expect(result['recipe'], equals(baseline['recipe']));

      // Verify CSV & methods formats also match researchCommand.
      final csvOut = studyJobCommand.show(
        await studyJobCommand(lib3, {'action': 'result', 'job_id': jobId, 'table': 'pos'}),
      );
      final baseCsvOut = researchCommand.show(
        await researchCommand(lib3, {'recipe': jsonEncode(reviewedRecipe), 'table': 'pos'}),
      );
      expect(csvOut, baseCsvOut);
    });

    test('cancellation preserves completed checkpoints and resumes cleanly', () async {
      final lib = MemoryLibrary([targetA, targetB]);
      final recipe = jsonEncode({
        'version': 1,
        'text': 't1,t2',
        'steps': [
          {'op': 'coverage', 'id': 'cov'},
          {'op': 'richness', 'id': 'rich'},
          {'op': 'features', 'id': 'pos', 'layer': 'pos'},
        ],
      });

      final runner = StudyJobRunner(lib);
      final token = CancellationToken();
      final phases = <StudyJobPhase>[];
      final cancelledOutcome = await runner.runJob(
        recipeJson: recipe,
        cancelToken: token,
        onProgress: (p) => phases.add(p.phase),
        beforeStepHook: (idx, id) async {
          if (idx == 1) token.cancel();
        },
      );

      expect(cancelledOutcome.record.status, StudyJobStatus.cancelled);
      expect(cancelledOutcome.record.completedSteps, 1);
      expect(
        phases,
        containsAll([StudyJobPhase.validating, StudyJobPhase.runningStep, StudyJobPhase.cancelled]),
      );

      // Resume from cancelled state reuses step 1 without redoing it!
      final executedSteps = <String>[];
      final resumedOutcome = await runner.runJob(
        jobId: cancelledOutcome.record.jobId,
        resumeOnly: true,
        beforeStepHook: (idx, id) async => executedSteps.add(id),
      );
      expect(resumedOutcome.resumed, isTrue);
      expect(resumedOutcome.reusedSteps, 1);
      expect(executedSteps, ['rich', 'pos']);
      expect(resumedOutcome.record.status, StudyJobStatus.completed);
    });

    test('retry recovers after transient step failure without redoing prior steps', () async {
      final lib = MemoryLibrary([targetA]);
      final recipe = jsonEncode({
        'version': 1,
        'text': 't1',
        'steps': [
          {'op': 'coverage', 'id': 'cov'},
          {'op': 'richness', 'id': 'rich'},
        ],
      });

      final runner = StudyJobRunner(lib);
      await expectLater(
        runner.runJob(
          recipeJson: recipe,
          beforeStepHook: (idx, id) async {
            if (idx == 1) throw UserError('Simulated transient failure');
          },
        ),
        throwsA(isA<UserError>()),
      );

      final listed = await runner.listJobs();
      expect(listed.length, 1);
      final jobId = listed.single['job_id'] as String;
      expect(listed.single['status'], 'failed');
      expect(listed.single['completed_steps'], 1);

      // Retry via CLI command completes cleanly reusing step 1.
      final retried = await studyJobCommand(lib, {'action': 'retry', 'job_id': jobId});
      expect(retried['status'], 'completed');
      expect(retried['resumed'], isTrue);
      expect(retried['reused_steps'], 1);
      expect(retried['attempts'], 2);
    });

    test(
      'stale results are invalidated when input pack bytes or model provenance change',
      () async {
        final lib = await openPopulatedFolder();
        final recipe = jsonEncode({
          'version': 1,
          'text': 't1',
          'steps': [
            {'op': 'coverage', 'id': 'cov'},
          ],
        });

        final runRes = await studyJobCommand(lib, {'action': 'run', 'recipe': recipe});
        final jobId = runRes['job_id'] as String;
        expect(runRes['status'], 'completed');

        // Mutate installed pack t1 with new model provenance annotation (changes bytes + model).
        final updatedT1 = _makeConlluPack(
          't1',
          [
            '1\tArma\tarma\tNOUN\t_\tCase=Acc|Number=Plur\t2\tobj\t_\t_\n'
                '2\tcano\tcano\tVERB\t_\tTense=Pres|Voice=Act\t0\troot\t_\t_\n',
          ],
          annotations: const [
            ('nlp-provenance', 0, 2, {'backend': 'stanza-latin-v2'}),
          ],
        );
        await lib.store(updatedT1.bytes);

        // Status reports stale with both input_changed and model_changed!
        final status = await studyJobCommand(lib, {'action': 'status', 'job_id': jobId});
        expect(status['status'], 'stale');
        expect(status['stale'], isTrue);
        expect(status['reasons'], containsAll(['input_changed:t1', 'model_changed:t1']));

        // Retrieving result refuses stale cache cleanly.
        await expectLater(
          studyJobCommand(lib, {'action': 'result', 'job_id': jobId}),
          throwsA(isA<UserError>().having((e) => e.message, 'message', contains('stale'))),
        );

        // Retry with updated pack recomputes cleanly.
        final refreshed = await studyJobCommand(lib, {'action': 'retry', 'job_id': jobId});
        expect(refreshed['status'], 'completed');
        expect(refreshed['reused_steps'], 0);
      },
    );

    test('FolderStudyJobStore rejects unsafe path-traversal job IDs', () async {
      final store = FolderStudyJobStore(tempDir);
      await expectLater(store.readJob('../escape'), throwsA(isA<FormatException>()));
      await expectLater(store.deleteJob('foo/bar'), throwsA(isA<FormatException>()));
    });
  });
}
