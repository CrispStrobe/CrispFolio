import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('STUDY-01 builtin benchmark suite passes all parity checks with synthetic disclosure', () {
    final report = runBuiltinStudyBenchmark(
      environment: const BenchmarkEnvironment(surface: 'test', platform: 'dart-vm', cpuCount: 2),
      includeTimings: true,
      seed: 42,
    );

    expect(report.provenance.evidenceKind, BenchmarkEvidenceKind.syntheticRegression);
    expect(report.provenance.disclosure, contains('NOT an empirical accuracy'));
    expect(report.allPassed, isTrue, reason: report.failuresJson());
    expect(report.failedAssertions, 0);
    expect(report.totalAssertions, greaterThanOrEqualTo(15));
    final keyness = report.assertions.singleWhere((a) => a.caseId == 'keyness_dunning_g2');
    expect(keyness.observed, closeTo(-0.0027680409272292372, 1e-8));
    final reversedSign = BenchmarkAssertion.equal(
      keyness.caseId,
      keyness.category,
      keyness.referenceTool,
      keyness.metric,
      keyness.expected,
      -keyness.observed,
      absTolerance: keyness.absTolerance,
    );
    expect(reversedSign.passed, isFalse);
    expect(reversedSign.statusCode, 'failed_comparison');
    expect(report.udReport, isNotNull);
    expect(report.udReport!.uposAccuracy, closeTo(0.80, 1e-4));
    expect(report.udReport!.uas, closeTo(1.00, 1e-4));
    expect(report.reuseReport, isNotNull);
    expect(report.reuseReport!.recallAtK[5], closeTo(1.0, 1e-4));
    expect(report.reuseReport!.hardNegatives.falsePositiveRate, 0.0);
    expect(report.splitAudit, isNotNull);
    expect(report.splitAudit!.clean, isTrue);
    expect(report.splitAudit!.excludedRecords, 1);
    expect(report.timings, hasLength(2));
    expect(report.timings.first.indexBytes, greaterThan(0));

    // Exports: CSV, Markdown, JSON, and machine-readable failures JSON.
    expect(report.toCsv(), contains('case_id,category,reference_tool,metric,expected,observed'));
    expect(report.toMarkdown(), contains('# Study Benchmark Report'));
    expect(report.toMarkdown(), contains('Expected vs. Observed Parity'));
    expect(report.toMarkdown(), contains('Stratified Text Reuse & Hard Negatives'));
    final failJson = jsonDecode(report.failuresJson()) as Map<String, Object?>;
    expect(failJson['failed'], 0);
    expect(failJson['failures'], isEmpty);
  });

  test('auditBenchmarkSplits detects work, author, edition, and near-duplicate leakage', () {
    final audit = auditBenchmarkSplits(const [
      BenchmarkSplitRecord(
        id: 'dev_a',
        split: 'dev',
        workId: 'work:shared',
        author: 'Thomas Aquinas',
        editionId: 'ed:1',
        language: 'la',
        period: '13c',
        genre: 'theology',
        ocrQuality: 'proofread',
        sampleText: 'Utrum sacra doctrina sit scientia et quomodo se habeat ad alias.',
      ),
      BenchmarkSplitRecord(
        id: 'test_a',
        split: 'held_out',
        workId: 'work:shared',
        author: 'Thomas Aquinas',
        editionId: 'ed:1',
        language: 'la',
        period: '13c',
        genre: 'theology',
        ocrQuality: 'proofread',
        sampleText: 'Utrum sacra doctrina sit scientia et quomodo se habeat ad alias!',
      ),
    ]);

    expect(audit.clean, isFalse);
    final kinds = audit.leakages.map((l) => l.kind).toSet();
    expect(kinds, containsAll(['work', 'author', 'edition', 'near_duplicate']));
  });

  test('evaluateStratifiedReuse computes Recall@K, span IoU, Wilson CI & hard-negative FP', () {
    final preds = const [
      ReuseMatch(
        sourceId: 's',
        targetId: 't',
        sourceStart: 0,
        sourceEnd: 10,
        targetStart: 0,
        targetEnd: 10,
        sourceRef: '1.1',
        targetRef: '2.1',
        sourceText: 'a b c d',
        targetText: 'a b c d',
        score: 10.0,
        identity: 1.0,
        tier: 'verbatim',
        alignedTokens: 10,
      ),
      ReuseMatch(
        sourceId: 's',
        targetId: 't',
        sourceStart: 20,
        sourceEnd: 24,
        targetStart: 20,
        targetEnd: 24,
        sourceRef: '1.3',
        targetRef: '2.3',
        sourceText: 'x y z w',
        targetText: 'x y z w',
        score: 5.0,
        identity: 0.9,
        tier: 'verbatim',
        alignedTokens: 4,
      ),
    ];
    final gold = const [
      StratifiedReuseGoldPair(
        sourceId: 's',
        sourceRef: '1.1',
        targetId: 't',
        targetRef: '2.1',
        stratum: 'verbatim',
        sourceStart: 0,
        sourceEnd: 10,
        targetStart: 0,
        targetEnd: 10,
      ),
      StratifiedReuseGoldPair(
        sourceId: 's',
        sourceRef: '1.2',
        targetId: 't',
        targetRef: '2.2',
        stratum: 'allusion',
      ),
      StratifiedReuseGoldPair(
        sourceId: 's',
        sourceRef: '1.3',
        targetId: 't',
        targetRef: '2.3',
        stratum: 'hard_negative',
        isHardNegative: true,
        negativeKind: 'shared_source',
      ),
    ];
    final rep = evaluateStratifiedReuse(preds, gold, reviewDepths: const [1, 5]);
    expect(rep.recallAtK[1], closeTo(0.5, 1e-4));
    expect(rep.meanSpanIou, closeTo(1.0, 1e-4));
    expect(rep.hardNegatives.triggeredCount, 1);
    expect(rep.hardNegatives.falsePositiveRate, closeTo(1.0, 1e-4));
    expect(rep.recallCi.low, lessThan(rep.recallCi.high));
  });

  test('parseStudyBenchmarkManifest & runManifestStudyBenchmark export failing assertions', () {
    final b =
        PackBuilder(
            PackInfo(
              id: 'p1',
              title: 'P1',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Test',
              source: 'none',
            ),
          )
          ..passage('1')
          ..token('Deus', after: ' ', layers: {'pos': 'NOUN'})
          ..token('creavit', after: '.', layers: {'pos': 'VERB'});
    final pack = Pack.open(b.build());

    final manifest = parseStudyBenchmarkManifest(
      jsonEncode({
        'suite_id': 'custom-check',
        'version': '1.0.0',
        'evidence_kind': 'syntheticRegression',
        'seed': 7,
        'query_checks': [
          {'case_id': 'pass_verb', 'pack_id': 'p1', 'query': '[pos="VERB"]', 'expected_hits': 1},
          {'case_id': 'fail_noun', 'pack_id': 'p1', 'query': '[pos="NOUN"]', 'expected_hits': 3},
        ],
      }),
    );

    final rep = runManifestStudyBenchmark(manifest, {'p1': pack});
    expect(rep.passedAssertions, 1);
    expect(rep.failedAssertions, 1);
    expect(rep.allPassed, isFalse);
    final failPayload = jsonDecode(rep.failuresJson()) as Map<String, Object?>;
    expect(failPayload['failed'], 1);
    final fails = (failPayload['failures'] as List).cast<Map<String, Object?>>();
    expect(fails.single['case_id'], 'fail_noun');
    expect(fails.single['expected'], 3.0);
    expect(fails.single['observed'], 1.0);
  });
  test('STUDY-09: invalid suites and absent annotations cannot pass as zero results', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'plain',
              title: 'Plain',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Test',
              source: 'none',
            ),
          )
          ..passage('1')
          ..token('Deus');
    final pack = Pack.open(builder.build());
    final check = {
      'case_id': 'zero',
      'pack_id': 'plain',
      'query': '[pos="VERB"]',
      'expected_hits': 0,
    };
    StudyBenchmarkReport run(Map<String, Object?> manifest) => runManifestStudyBenchmark(
      parseStudyBenchmarkManifest(jsonEncode(manifest)),
      {'plain': pack},
    );
    expect(() => run({}), throwsFormatException);
    expect(
      () => run({
        'query_checks': [check, check],
      }),
      throwsFormatException,
    );
    expect(
      () => run({
        'evidence_kind': 'realEvaluation',
        'query_checks': [check],
      }),
      throwsFormatException,
    );
    final invalid = run({
      'query_checks': [check],
    });
    expect(invalid.allPassed, isFalse);
    expect(invalid.failures.single.note, contains('no "pos"'));
    expect(invalid.failures.single.observed, -1);
    expect(invalid.failures.single.statusCode, 'invalid_input');
    expect(invalid.failuresJson(), contains('invalid_input'));

    final zero = run({
      'query_checks': [
        {...check, 'query': 'nonexistent'},
      ],
    });
    expect(zero.allPassed, isTrue);
    expect(zero.assertions.single.statusCode, 'legitimate_zero');
    expect(zero.toCsv(), contains('legitimate_zero'));
    expect(zero.toMarkdown(), contains('legitimate_zero'));
    expect(zero.toJson()['assertions'], [zero.assertions.single.toJson()]);
    final mismatch = run({
      'query_checks': [
        {...check, 'query': 'nonexistent', 'expected_hits': 1},
      ],
    });
    expect(mismatch.failures.single.statusCode, 'failed_comparison');
    final unsupported = BenchmarkAssertion.equal(
      'unsupported',
      'corpus_query',
      'reference',
      'hit_count',
      0,
      0,
      inputStatus: BenchmarkCaseStatus.unsupportedOperation,
    );
    expect(unsupported.passed, isFalse);
    expect(unsupported.toJson()['status'], 'unsupported_operation');
  });
  test('STUDY-09 v2 pins complete evidence before real evaluation', () {
    Pack fixture(String id, String author, String word) => Pack.open(
      (PackBuilder(
              PackInfo(
                id: id,
                title: id,
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                author: author,
                edition: '$id edition',
              ),
            )
            ..passage('1')
            ..token(word, layers: {'pos': 'VERB'}))
          .build(),
    );
    final dev = fixture('dev', 'Author D', 'amat');
    final test = fixture('test', 'Author T', 'legit');
    final packs = {'dev': dev, 'test': test};
    final doc = <String, Object?>{
      'schema_version': 2,
      'suite_id': 'pinned-fixture',
      'version': '2.0.0',
      'evidence_kind': 'realEvaluation',
      'pack_sha256': {for (final p in packs.values) p.info.id: sha256Hex(p.bytes)},
      'licences': {for (final p in packs.values) p.info.id: p.info.licence.id},
      'preprocessing': ['Fixture uses basic token rows only'],
      'thresholds': {'reuse_min_tokens': 3, 'near_duplicate_jaccard': 0.70},
      'query_checks': [
        {'case_id': 'verbs', 'pack_id': 'test', 'query': '[pos="VERB"]', 'expected_hits': 1},
      ],
      'case_splits': {
        'verbs': ['test:1'],
      },
      'reference_outputs': {
        'verbs': {
          'tool': 'Hand annotation',
          'version': 'fixture-1',
          'receipt': 'fixture',
          'expected': 1,
        },
      },
      'split_records': [
        for (final p in packs.values)
          {
            'id': '${p.info.id}:1',
            'split': p.info.id,
            'pack_id': p.info.id,
            'passage_ref': '1',
            'work_id': p.info.id,
            'author': p.info.author,
            'edition_id': p.info.edition,
            'language': 'la',
            'sample_text': p.passageText(0),
          },
      ],
    };
    StudyBenchmarkReport run(Map<String, Object?> m, {Map<String, Pack>? installed}) =>
        runManifestStudyBenchmark(parseStudyBenchmarkManifest(jsonEncode(m)), installed ?? packs);
    final valid = run(doc);
    expect(valid.allPassed, isTrue);
    expect(valid.provenance.evidenceKind, BenchmarkEvidenceKind.realEvaluation);
    expect(valid.toJson()['manifest_schema_version'], 2);
    expect(valid.toJson()['case_splits'], doc['case_splits']);
    expect(valid.provenance.corpusRevisions['test'], sha256Hex(test.bytes));
    expect(
      () => run(doc, installed: {'dev': dev, 'test': fixture('test', 'Author T', 'scribit')}),
      throwsFormatException,
    );
    expect(
      () => run({
        ...doc,
        'case_splits': {
          'verbs': ['dev:1'],
        },
      }),
      throwsFormatException,
    );
    expect(
      () => run({
        ...doc,
        'licences': {'dev': 'CC0-1.0', 'test': 'CC-BY-4.0'},
      }),
      throwsFormatException,
    );
    final records = (doc['split_records'] as List<Object?>).cast<Map<String, Object?>>();
    expect(
      () => run({
        ...doc,
        'split_records': [
          records.first,
          {...records.last, 'sample_text': 'invented'},
        ],
      }),
      throwsFormatException,
    );
    expect(() => run({...doc, 'reference_outputs': {}}), throwsFormatException);
  });

  test('STUDY-11 stratified overlap includes disjoint spans and excludes missing offsets', () {
    ReuseMatch match(String ref, int start) => ReuseMatch(
      sourceId: 's',
      targetId: 't',
      sourceStart: start,
      sourceEnd: start + 2,
      targetStart: start,
      targetEnd: start + 2,
      sourceRef: ref,
      targetRef: ref,
      sourceText: '',
      targetText: '',
      score: 1,
      identity: 1,
      tier: 'verbatim',
      alignedTokens: 2,
    );
    final report = evaluateStratifiedReuse(
      [match('1', 0), match('2', 4), match('3', 0)],
      [
        for (final ref in ['1', '2'])
          StratifiedReuseGoldPair(
            sourceId: 's',
            sourceRef: ref,
            targetId: 't',
            targetRef: ref,
            stratum: 'verbatim',
            sourceStart: 0,
            sourceEnd: 2,
            targetStart: 0,
            targetEnd: 2,
          ),
        const StratifiedReuseGoldPair(
          sourceId: 's',
          sourceRef: '3',
          targetId: 't',
          targetRef: '3',
          stratum: 'verbatim',
        ),
      ],
      directed: true,
    );
    expect(report.meanSpanIou, 0.5);
    expect(report.spanOverlapScored, 2);
  });

  test(
    'STUDY-12: shifted hit with unchanged total and reversed keyness sign with unchanged row count both fail with disputed values',
    () {
      const goldLa = '''
# sent_id = s1
1\tVera\tverus\tADJ\t_\tCase=Nom|Number=Sing\t2\tamod\t_\t_
2\tsapientia\tsapientia\tNOUN\t_\tCase=Nom|Number=Sing\t4\tnsubj\t_\t_
3\tlucem\tlux\tNOUN\t_\tCase=Acc|Number=Sing\t4\tobj\t_\t_
4\tpraebet\tpraebeo\tVERB\t_\tTense=Pres\t0\troot\t_\tSpaceAfter=No
5\t.\t.\tPUNCT\t_\t_\t4\tpunct\t_\t_
''';
      const predLa = '''
# sent_id = s1
1\tVera\tverus\tADJ\t_\tCase=Nom|Number=Sing\t2\tamod\t_\t_
2\tsapientia\tsapientia\tNOUN\t_\tCase=Nom|Number=Sing\t4\tnsubj\t_\t_
3\tlucem\tlucem\tPROPN\t_\tCase=Acc|Number=Sing\t4\tobl\t_\t_
4\tpraebet\tpraebeo\tVERB\t_\tTense=Pres\t0\troot\t_\tSpaceAfter=No
5\t.\t.\tPUNCT\t_\t_\t4\tpunct\t_\t_
''';
      const refLa = '''
# sent_id = r1
1\tSenatus\tsenatus\tNOUN\t_\tCase=Nom|Number=Sing\t3\tnsubj\t_\t_
2\tlegem\tlex\tNOUN\t_\tCase=Acc|Number=Sing\t3\tobj\t_\t_
3\tsanxit\tsancio\tVERB\t_\tTense=Past\t0\troot\t_\tSpaceAfter=No
4\t.\t.\tPUNCT\t_\t_\t3\tpunct\t_\t_
''';
      Pack build(String id, String raw) => Pack.open(
        parseConllu(
          raw,
          PackInfo(
            id: id,
            title: id,
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'memory',
          ),
        ).build(),
      );
      final packs = {
        'la.gold': build('la.gold', goldLa),
        'la.pred': build('la.pred', predLa),
        'la.ref': build('la.ref', refLa),
      };

      // Positive run with exact spans, keyness, collocation, DFM, and UD check.
      final key = corpusKeyness(
        Subcorpus.ofPacks('target', [packs['la.gold']!]),
        Subcorpus.ofPacks('reference', [packs['la.ref']!]),
        unit: FeatureUnit.lemma,
        minTargetCount: 1,
        minTotalCount: 1,
        includeNegative: true,
        limit: 1000,
      );
      final senatus = key.items.singleWhere((r) => r.term == 'senatus');
      expect(senatus.logLikelihood, lessThan(0));

      final baseManifest = <String, Object?>{
        'schema_version': 1,
        'suite_id': 'study12-unit',
        'version': '1.0.0',
        'evidence_kind': 'syntheticRegression',
        'query_checks': [
          {
            'case_id': 'q_lux',
            'pack_id': 'la.gold',
            'query': '[lemma="lux"]',
            'expected_hits': 1,
            'expected_spans': [
              {'ref': 's1', 'start': 2, 'end': 3},
            ],
          },
        ],
        'stat_checks': [
          {
            'case_id': 'k_rows',
            'kind': 'keyness',
            'metric': 'row_count',
            'target_pack_ids': ['la.gold'],
            'reference_pack_ids': ['la.ref'],
            'unit': 'lemma',
            'expected': key.items.length,
            'abs_tolerance': 0,
          },
          {
            'case_id': 'k_senatus_g2',
            'kind': 'keyness',
            'metric': 'signed_g2',
            'target_pack_ids': ['la.gold'],
            'reference_pack_ids': ['la.ref'],
            'unit': 'lemma',
            'term': 'senatus',
            'expected': senatus.logLikelihood,
            'abs_tolerance': 1e-6,
          },
          {
            'case_id': 'k_senatus_lr',
            'kind': 'keyness',
            'metric': 'log_ratio',
            'target_pack_ids': ['la.gold'],
            'reference_pack_ids': ['la.ref'],
            'unit': 'lemma',
            'term': 'senatus',
            'expected': senatus.logRatio,
            'abs_tolerance': 1e-6,
          },
        ],
        'ud_checks': [
          {
            'case_id': 'ud_upos',
            'treebank': 'UD_Latin-Unit',
            'language': 'la',
            'predicted_pack_id': 'la.pred',
            'gold_pack_id': 'la.gold',
            'alignment': 'pretokenized',
            'metric': 'upos',
            'expected': 0.80,
            'abs_tolerance': 1e-4,
          },
        ],
      };

      final passReport = runManifestStudyBenchmark(
        parseStudyBenchmarkManifest(jsonEncode(baseManifest)),
        packs,
      );
      expect(passReport.allPassed, isTrue, reason: passReport.failuresJson());
      expect(passReport.udTreebanks, hasLength(1));
      expect(passReport.toMarkdown(), contains('## Grammar Evaluation by Treebank'));
      expect(passReport.toJson()['ud_treebanks'], isNotEmpty);

      // The standalone UD evaluator must enforce the same evidence boundary.
      // Legacy synthetic replay remains supported, but cannot be relabelled
      // empirical without a complete v2 provenance manifest.
      for (final schema in [1, 2]) {
        final empirical = parseStudyBenchmarkManifest(
          jsonEncode({
            ...baseManifest,
            'schema_version': schema,
            'evidence_kind': 'realEvaluation',
          }),
        );
        expect(
          () => evaluateUdManifest(empirical, packs, validateV2: false),
          throwsFormatException,
        );
      }

      // Negative test 1: shifted span [1,2) with unchanged hit total (1 == 1) MUST FAIL.
      final shifted = Map<String, Object?>.from(baseManifest)
        ..['query_checks'] = [
          {
            'case_id': 'q_lux',
            'pack_id': 'la.gold',
            'query': '[lemma="lux"]',
            'expected_hits': 1,
            'expected_spans': [
              {'ref': 's1', 'start': 1, 'end': 2},
            ],
          },
        ];
      final shiftReport = runManifestStudyBenchmark(
        parseStudyBenchmarkManifest(jsonEncode(shifted)),
        packs,
      );
      expect(shiftReport.allPassed, isFalse);
      final countAssert = shiftReport.assertions.singleWhere((a) => a.caseId == 'q_lux');
      expect(countAssert.passed, isTrue);
      final spanFail = shiftReport.failures.single;
      expect(spanFail.caseId, 'q_lux:spans');
      expect(spanFail.metric, 'span_matches');
      expect(spanFail.statusCode, 'failed_comparison');
      expect(spanFail.note, contains('s1 [1,2)'));
      expect(spanFail.note, contains('s1 [2,3)'));

      // Negative test 2: reversed keyness sign with unchanged row count MUST FAIL.
      final reversed = Map<String, Object?>.from(baseManifest)
        ..['stat_checks'] = [
          {
            'case_id': 'k_rows',
            'kind': 'keyness',
            'metric': 'row_count',
            'target_pack_ids': ['la.gold'],
            'reference_pack_ids': ['la.ref'],
            'unit': 'lemma',
            'expected': key.items.length,
            'abs_tolerance': 0,
          },
          {
            'case_id': 'k_senatus_g2',
            'kind': 'keyness',
            'metric': 'signed_g2',
            'target_pack_ids': ['la.gold'],
            'reference_pack_ids': ['la.ref'],
            'unit': 'lemma',
            'term': 'senatus',
            'expected': -senatus.logLikelihood,
            'abs_tolerance': 1e-6,
          },
          {
            'case_id': 'k_senatus_lr',
            'kind': 'keyness',
            'metric': 'log_ratio',
            'target_pack_ids': ['la.gold'],
            'reference_pack_ids': ['la.ref'],
            'unit': 'lemma',
            'term': 'senatus',
            'expected': -senatus.logRatio,
            'abs_tolerance': 1e-6,
          },
          {
            'case_id': 'unsupported_stat',
            'kind': 'mystery_stat',
            'metric': 'x',
            'pack_ids': ['la.gold'],
            'expected': 0,
          },
        ];
      final revReport = runManifestStudyBenchmark(
        parseStudyBenchmarkManifest(jsonEncode(reversed)),
        packs,
      );
      expect(revReport.allPassed, isFalse);
      expect(revReport.assertions.singleWhere((a) => a.caseId == 'k_rows').passed, isTrue);
      final g2Fail = revReport.failures.singleWhere((f) => f.caseId == 'k_senatus_g2');
      expect(g2Fail.statusCode, 'failed_comparison');
      expect(g2Fail.expected, greaterThan(0));
      expect(g2Fail.observed, lessThan(0));
      expect(g2Fail.note, contains('signed_g2='));
      final lrFail = revReport.failures.singleWhere((f) => f.caseId == 'k_senatus_lr');
      expect(lrFail.statusCode, 'failed_comparison');
      expect(lrFail.expected, greaterThan(0));
      expect(lrFail.observed, lessThan(0));
      final unsupFail = revReport.failures.singleWhere((f) => f.caseId == 'unsupported_stat');
      expect(unsupFail.statusCode, 'unsupported_operation');
    },
  );
}
