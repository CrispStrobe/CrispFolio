import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Command _cmd(String name) => commands.firstWhere((c) => c.name == name);

void main() {
  test(
    'study-scale CLI/MCP command runs distinct works, measures first-hit latency, and verifies cancellation parity',
    () async {
      final library = MemoryLibrary(const []);
      final res = await _cmd('study-scale')(library, {
        'scales': '1500,3000',
        'samples': 4,
        'seed': 11,
        'check_cancel': 'yes',
        'format': 'markdown',
      });

      expect(res['report_kind'], 'study_scale');
      expect(res['all_checks_passed'], isTrue);
      final tiers = (res['tiers'] as List).cast<Map<String, Object?>>();
      expect(tiers.length, 2);
      expect(tiers[1]['distinct_works_verified'], isTrue);
      expect((tiers[1]['actual_tokens'] as int), greaterThanOrEqualTo(3000));
      expect(tiers[1]['first_hit_p50_ms'], isA<num>());
      expect(tiers[1]['full_query_p95_ms'], isA<num>());
      final cancel = tiers[1]['cancellation_check'] as Map<String, Object?>;
      expect(cancel['passed'], isTrue);
      expect(cancel['tables_identical'], isTrue);
      expect(cancel['review_keys_identical'], isTrue);
      expect(_cmd('study-scale').show(res), contains('First hit p50/p95'));
    },
  );

  test(
    'study-diff CLI --format=verify returns exit code 2 on regressions and strips private notes & text',
    () async {
      final dir = await Directory.systemTemp.createTemp('folio-study14-');
      addTearDown(() => dir.delete(recursive: true));
      final lib = FolderLibrary(dir);

      final baseReport = runBuiltinStudyBenchmark(includeTimings: false, seed: 42).toJson();
      final candReport = jsonDecode(jsonEncode(baseReport)) as Map<String, Object?>;
      final assertions = (candReport['assertions'] as List).cast<Map<String, Object?>>();
      assertions.first['passed'] = false;
      assertions.first['status'] = 'fail';
      assertions.first['observed'] = -1;
      assertions.first['note'] = 'PRIVATE_SCHOLAR_NOTE_SECRET';
      assertions.first['target_text'] = 'RESTRICTED_CORPUS_SNIPPET';

      final baseFile = File('${dir.path}/base.json')..writeAsStringSync(jsonEncode(baseReport));
      final candFile = File('${dir.path}/cand.json')..writeAsStringSync(jsonEncode(candReport));

      // Verify exit code 0 when identical
      final okCode = await runCli([
        'study-diff',
        '--baseline=@${baseFile.path}',
        '--candidate=@${baseFile.path}',
        '--format=verify',
      ], library: lib);
      expect(okCode, 0);

      // Verify exit code 2 on regression
      final failCode = await runCli([
        'study-diff',
        '--baseline=@${baseFile.path}',
        '--candidate=@${candFile.path}',
        '--format=verify',
      ], library: lib);
      expect(failCode, 2);

      // Verify command output strips private notes and restricted text
      final diffJson = await _cmd('study-diff')(lib, {
        'baseline': baseFile.readAsStringSync(),
        'candidate': candFile.readAsStringSync(),
        'changed_only': 'yes',
        'format': 'markdown',
      });
      final md = diffJson['output'] as String;
      expect(md, contains('regressed'));
      expect(md, isNot(contains('PRIVATE_SCHOLAR_NOTE_SECRET')));
      expect(md, isNot(contains('RESTRICTED_CORPUS_SNIPPET')));
    },
  );
}
