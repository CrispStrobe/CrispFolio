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
}
