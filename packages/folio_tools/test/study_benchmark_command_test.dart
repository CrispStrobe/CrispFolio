import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Command _cmd(String name) => commands.firstWhere((c) => c.name == name);

void main() {
  test(
    'STUDY-01: study-benchmark runs builtin suite in text, markdown, csv, json & failures',
    () async {
      final cmd = _cmd('study-benchmark');
      final lib = MemoryLibrary(const []);

      final textRes = await cmd.run(lib, {
        'suite': 'builtin',
        'seed': 42,
        'timings': 'yes',
        'format': 'text',
      });
      final summary = textRes['summary'] as Map<String, Object?>;
      expect(summary['all_passed'], isTrue);
      expect(summary['failed'], 0);
      final shown = cmd.show(textRes);
      expect(shown, contains('Study Benchmark: crispfolio-study-01-builtin'));
      expect(shown, contains('syntheticRegression'));
      expect(shown, contains('[PASS] cqp_case_agreement'));
      expect(shown, contains('Performance & scaling:'));

      final mdRes = await cmd.run(lib, {
        'suite': 'builtin',
        'seed': 42,
        'timings': 'no',
        'format': 'markdown',
      });
      expect(cmd.show(mdRes), contains('# Study Benchmark Report'));

      final csvRes = await cmd.run(lib, {
        'suite': 'builtin',
        'seed': 42,
        'timings': 'no',
        'format': 'csv',
      });
      expect(cmd.show(csvRes), contains('case_id,category,reference_tool'));

      final failRes = await cmd.run(lib, {
        'suite': 'builtin',
        'seed': 42,
        'timings': 'no',
        'format': 'failures',
      });
      final decoded = jsonDecode(cmd.show(failRes)) as Map<String, Object?>;
      expect(decoded['failed'], 0);
      expect(decoded['failures'], isEmpty);
    },
  );

  test('STUDY-08: the published starter passes and failures verify nonzero', () async {
    final root = Directory.current.path.endsWith('folio_tools')
        ? Directory.current.parent.parent
        : Directory.current;
    final manifestFile = File('${root.path}/docs/benchmarks/study_benchmark_v1.json');
    final raw = manifestFile.readAsStringSync();
    Pack fixture(String name) => Pack.open(
      parseConllu(
        File('${root.path}/docs/research/$name.conllu').readAsStringSync(),
        PackInfo(
          id: 'lab-$name',
          title: 'Demo $name',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'CrispFolio example',
          source: 'docs/research/$name.conllu',
        ),
      ).build(),
    );
    final target = fixture('target');
    final reference = fixture('reference');
    final lib = MemoryLibrary([target, reference]);
    final cmd = _cmd('study-benchmark');
    final args = {'manifest': raw, 'manifest_path': manifestFile.path, 'format': 'verify'};
    final res = await cmd(lib, args);
    expect(res['summary'], containsPair('all_passed', true), reason: cmd.show(res));
    final assertions = (res['assertions'] as List).cast<Map<String, Object?>>();
    final observed = {for (final a in assertions) a['case_id']: a['observed']};
    expect(observed, {
      'latin_starter_verbs': 3,
      'latin_starter_zero_count': 0,
      'latin_starter_reuse_A1_R1': 1,
      'latin_starter_no_reuse_B1_R1': 0,
      'latin_starter_no_reuse_B1_R2': 0,
      'manifest_split_hygiene': 0,
    });
    expect(assertions.every((a) => a['passed'] == true), isTrue);
    expect(
      assertions.singleWhere((a) => a['case_id'] == 'latin_starter_zero_count')['status'],
      'legitimate_zero',
    );
    expect(assertions.first['note'], contains('lab-target:A.1'));
    expect(assertions.first['note'], contains('lab-target:B.1'));
    expect((res['split_hygiene'] as Map<String, Object?>)['clean'], isTrue);
    expect(res['reproducible_command'], contains(manifestFile.path));
    expect((jsonDecode(cmd.show(res)) as Map<String, Object?>)['assertions'], assertions);

    final changed = raw.replaceFirst('"expected_hits": 3', '"expected_hits": 4');
    final fail = await cmd(lib, {...args, 'manifest': changed});
    expect(fail['summary'], containsPair('all_passed', false));
    final failure = (fail['failures'] as List).single as Map<String, Object?>;
    expect(failure['case_id'], 'latin_starter_verbs');
    expect(failure['expected'], 4);
    expect(failure['observed'], 3);
    expect(failure['status'], 'failed_comparison');
    expect((jsonDecode(cmd.show(fail)) as Map<String, Object?>)['failures'], fail['failures']);

    final missing = await cmd(MemoryLibrary([target]), args);
    expect(missing['summary'], containsPair('all_passed', false));
    expect((missing['failures'] as List).length, 3);
    expect(
      (missing['failures'] as List).cast<Map<String, Object?>>().any(
        (a) => a['status'] == 'invalid_input',
      ),
      isTrue,
    );

    final temporary = Directory.systemTemp.createTempSync('folio-benchmark-');
    final folder = FolderLibrary(temporary, useMmap: false);
    try {
      await folder.store(target.bytes);
      await folder.store(reference.bytes);
      final broken = File('${temporary.path}/changed manifest.json')..writeAsStringSync(changed);
      expect(
        await runCli(
          ['study-benchmark', '--manifest=@${manifestFile.path}', '--format=verify'],
          library: folder,
          cancel: CancellationToken(),
        ),
        0,
      );
      expect(
        await runCli(
          ['study-benchmark', '--manifest=@${broken.path}', '--format=verify'],
          library: folder,
          cancel: CancellationToken(),
        ),
        2,
      );
    } finally {
      await folder.close();
      temporary.deleteSync(recursive: true);
    }
  });

  test(
    'STUDY-12: published Latin & Greek baseline passes study-benchmark and eval-ud --manifest, and mutated spans/signs exit nonzero',
    () async {
      final root = Directory.current.path.endsWith('folio_tools')
          ? Directory.current.parent.parent
          : Directory.current;
      final manifestFile = File(
        '${root.path}/docs/benchmarks/study12_latin_greek_baseline_v2.json',
      );
      final raw = manifestFile.readAsStringSync();

      final specs =
          <({String id, String file, String title, String lang, String author, String ed})>[
            (
              id: 'study12.la.dev',
              file: 'docs/benchmarks/study12/latin_dev.conllu',
              title: 'STUDY-12 Latin Dev Chronicle',
              lang: 'la',
              author: 'Chronicler of Verona Test',
              ed: 'ed:study12-la-dev-v1',
            ),
            (
              id: 'study12.la.gold',
              file: 'docs/benchmarks/study12/latin_heldout_gold.conllu',
              title: 'STUDY-12 Latin Held-Out Treatise',
              lang: 'la',
              author: 'Magister Bonaventura Test',
              ed: 'ed:study12-la-gold-v1',
            ),
            (
              id: 'study12.la.pred',
              file: 'docs/benchmarks/study12/latin_heldout_pred.conllu',
              title: 'STUDY-12 Latin Held-Out Treatise',
              lang: 'la',
              author: 'Magister Bonaventura Test',
              ed: 'ed:study12-la-pred-v1',
            ),
            (
              id: 'study12.la.ref',
              file: 'docs/benchmarks/study12/latin_reference.conllu',
              title: 'STUDY-12 Latin Civic Reference',
              lang: 'la',
              author: 'Historicus Romanus Test',
              ed: 'ed:study12-la-ref-v1',
            ),
            (
              id: 'study12.grc.dev',
              file: 'docs/benchmarks/study12/greek_dev.conllu',
              title: 'STUDY-12 Greek Dev History',
              lang: 'grc',
              author: 'Anonymus Atticus Test',
              ed: 'ed:study12-grc-dev-v1',
            ),
            (
              id: 'study12.grc.gold',
              file: 'docs/benchmarks/study12/greek_heldout_gold.conllu',
              title: 'STUDY-12 Greek Held-Out Ethics',
              lang: 'grc',
              author: 'Philosophus Graecus Test',
              ed: 'ed:study12-grc-gold-v1',
            ),
            (
              id: 'study12.grc.pred',
              file: 'docs/benchmarks/study12/greek_heldout_pred.conllu',
              title: 'STUDY-12 Greek Held-Out Ethics',
              lang: 'grc',
              author: 'Philosophus Graecus Test',
              ed: 'ed:study12-grc-pred-v1',
            ),
          ];

      final packs = <Pack>[
        for (final s in specs)
          Pack.open(
            parseConllu(
              File('${root.path}/${s.file}').readAsStringSync(),
              PackInfo(
                id: s.id,
                title: s.title,
                language: s.lang,
                licence: Licence.parse('CC0-1.0'),
                attribution: 'CrispFolio STUDY-12 Frozen CC0 Baseline',
                source: s.file,
                author: s.author,
                edition: s.ed,
              ),
            ).build(),
          ),
      ];
      final lib = MemoryLibrary(packs);

      // 1. study-benchmark passes all 43 assertions across queries+spans, stats, and Latin+Greek UD.
      final benchCmd = _cmd('study-benchmark');
      final benchRes = await benchCmd(lib, {
        'manifest': raw,
        'manifest_path': manifestFile.path,
        'format': 'verify',
      });
      final benchSum = benchRes['summary'] as Map<String, Object?>;
      expect(benchSum['all_passed'], isTrue, reason: benchCmd.show(benchRes));
      expect(benchSum['total'], 43);
      expect(benchSum['failed'], 0);
      final provenance = benchRes['provenance'] as Map<String, Object?>;
      expect(provenance['evidence_kind'], 'syntheticRegression');
      expect(provenance['disclosure'], contains('NOT an empirical accuracy'));
      expect((benchRes['ud_treebanks'] as List<Object?>), hasLength(2));

      // 2. eval-ud --manifest evaluates both Latin and Ancient Greek treebanks directly.
      final udCmd = _cmd('eval-ud');
      final udRes = await udCmd(lib, {'manifest': raw, 'format': 'verify'});
      final udSum = udRes['summary'] as Map<String, Object?>;
      expect(udSum['all_passed'], isTrue, reason: udCmd.show(udRes));
      expect(udSum['total'], 14);
      expect(udSum['treebanks'], 2);
      expect(udRes['evidence_kind'], 'syntheticRegression');
      final legacyEmpirical = (jsonDecode(raw) as Map).cast<String, Object?>()
        ..['schema_version'] = 1
        ..['evidence_kind'] = 'realEvaluation';
      await expectLater(
        udCmd(lib, {'manifest': jsonEncode(legacyEmpirical), 'format': 'verify'}),
        throwsA(
          predicate<Object>(
            (error) => error.toString().contains('provenance and split verification'),
          ),
        ),
      );
      final udMd = await udCmd(lib, {'manifest': raw, 'format': 'markdown'});
      expect(udCmd.show(udMd), contains('UD_Latin-Study12'));
      expect(udCmd.show(udMd), contains('UD_Ancient_Greek-Study12'));

      // 3. CLI exit code checks (pass = 0, shifted span = 2, reversed keyness sign = 2, mutated UD = 2).
      final temporary = Directory.systemTemp.createTempSync('folio-study12-');
      final folder = FolderLibrary(temporary, useMmap: false);
      try {
        for (final p in packs) {
          await folder.store(p.bytes);
        }

        // Valid baseline passes both commands with exit code 0.
        expect(
          await runCli(
            ['study-benchmark', '--manifest=@${manifestFile.path}', '--format=verify'],
            library: folder,
            cancel: CancellationToken(),
          ),
          0,
        );
        expect(
          await runCli(
            ['eval-ud', '--manifest=@${manifestFile.path}', '--format=verify'],
            library: folder,
            cancel: CancellationToken(),
          ),
          0,
        );

        // Mutate span offset [2,3) -> [3,4) on la_q_lemma_lux while expected_hits remains 3.
        final shiftedDoc = (jsonDecode(raw) as Map).cast<String, Object?>();
        final qList = (shiftedDoc['query_checks'] as List<Object?>)
            .map((e) => Map<String, Object?>.from(e as Map))
            .toList();
        final luxIdx = qList.indexWhere((q) => q['case_id'] == 'la_q_lemma_lux');
        final spans = (qList[luxIdx]['expected_spans'] as List<Object?>)
            .map((e) => Map<String, Object?>.from(e as Map))
            .toList();
        spans[0] = {'ref': 'la-gold-1', 'start': 3, 'end': 4};
        qList[luxIdx]['expected_spans'] = spans;
        shiftedDoc['query_checks'] = qList;
        final shiftedFile = File('${temporary.path}/shifted.json')
          ..writeAsStringSync(jsonEncode(shiftedDoc));
        expect(
          await runCli(
            ['study-benchmark', '--manifest=@${shiftedFile.path}', '--format=verify'],
            library: folder,
            cancel: CancellationToken(),
          ),
          2,
        );

        // Flip sign on la_keyness_senatus_g2 (negative -> positive) keeping row_count unchanged.
        final flippedDoc = (jsonDecode(raw) as Map).cast<String, Object?>();
        final sList = (flippedDoc['stat_checks'] as List<Object?>)
            .map((e) => Map<String, Object?>.from(e as Map))
            .toList();
        final senIdx = sList.indexWhere((s) => s['case_id'] == 'la_keyness_senatus_g2');
        final flippedVal = -(sList[senIdx]['expected'] as num).toDouble();
        sList[senIdx]['expected'] = flippedVal;
        flippedDoc['stat_checks'] = sList;
        final refOut = Map<String, Object?>.from(flippedDoc['reference_outputs'] as Map);
        refOut['la_keyness_senatus_g2'] = {
          ...Map<String, Object?>.from(refOut['la_keyness_senatus_g2'] as Map),
          'expected': flippedVal,
        };
        flippedDoc['reference_outputs'] = refOut;
        final flippedFile = File('${temporary.path}/flipped.json')
          ..writeAsStringSync(jsonEncode(flippedDoc));
        expect(
          await runCli(
            ['study-benchmark', '--manifest=@${flippedFile.path}', '--format=verify'],
            library: folder,
            cancel: CancellationToken(),
          ),
          2,
        );

        // Mutate one UD check expected value -> eval-ud --manifest --format=verify exits 2.
        final badUdDoc = (jsonDecode(raw) as Map).cast<String, Object?>();
        final uList = (badUdDoc['ud_checks'] as List<Object?>)
            .map((e) => Map<String, Object?>.from(e as Map))
            .toList();
        final uIdx = uList.indexWhere((u) => u['case_id'] == 'grc_ud_las');
        uList[uIdx]['expected'] = 1.0;
        badUdDoc['ud_checks'] = uList;
        final badRefOut = Map<String, Object?>.from(badUdDoc['reference_outputs'] as Map);
        badRefOut['grc_ud_las'] = {
          ...Map<String, Object?>.from(badRefOut['grc_ud_las'] as Map),
          'expected': 1.0,
        };
        badUdDoc['reference_outputs'] = badRefOut;
        final badUdFile = File('${temporary.path}/bad_ud.json')
          ..writeAsStringSync(jsonEncode(badUdDoc));
        expect(
          await runCli(
            ['eval-ud', '--manifest=@${badUdFile.path}', '--format=verify'],
            library: folder,
            cancel: CancellationToken(),
          ),
          2,
        );
      } finally {
        await folder.close();
        temporary.deleteSync(recursive: true);
      }
    },
  );
}
