import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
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

  test(
    'STUDY-01: checked-in docs/benchmarks/study_benchmark_v1.json runs cleanly via manifest',
    () async {
      final root = Directory.current.path.endsWith('folio_tools')
          ? Directory.current.parent.parent
          : Directory.current;
      final manifestFile = File('${root.path}/docs/benchmarks/study_benchmark_v1.json');
      expect(manifestFile.existsSync(), isTrue);
      final targetConllu = File('${root.path}/docs/research/target.conllu').readAsStringSync();
      final pack = Pack.open(
        parseConllu(
          targetConllu,
          PackInfo(
            id: 'research-target',
            title: 'Research Target',
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'docs/research/target.conllu',
          ),
        ).build(),
      );

      final lib = MemoryLibrary([pack]);
      final cmd = _cmd('study-benchmark');
      final res = await cmd.run(lib, {
        'suite': 'builtin',
        'manifest': manifestFile.readAsStringSync(),
        'seed': 42,
        'timings': 'no',
        'format': 'json',
      });
      final summary = res['summary'] as Map<String, Object?>;
      expect(summary['total'], 3);
      expect((res['assertions'] as List), hasLength(3));
      expect((res['split_hygiene'] as Map)['clean'], isTrue);
    },
  );
}
