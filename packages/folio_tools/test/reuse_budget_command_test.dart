import 'dart:io';

import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Command _cmd(String name) => commands.firstWhere((c) => c.name == name);

File _repoFile(String rel) {
  final direct = File(rel);
  if (direct.existsSync()) return direct;
  return File('../../$rel');
}

void main() {
  test(
    'reuse-budget CLI/MCP command evaluates checked-in STUDY-13 dataset + Passim baseline JSON',
    () async {
      final dsRaw = _repoFile('docs/benchmarks/study13_reuse_budget_v1.json').readAsStringSync();
      final extRaw = _repoFile(
        'docs/benchmarks/study13_passim_baseline_v1.json',
      ).readAsStringSync();
      final lib = MemoryLibrary(const []);

      final res = await _cmd('reuse-budget')(lib, {
        'dataset': dsRaw,
        'external': extRaw,
        'budget': 10,
        'seed': 42,
        'format': 'markdown',
      });

      expect(res['report_kind'], 'study_13_reuse_budget');
      expect(res['human_review_required'], isTrue);
      expect(res['automated_attribution_allowed'], isFalse);

      final channels = (res['channels'] as List).cast<Map<String, Object?>>();
      expect(channels.length, 5);
      final byId = {for (final c in channels) c['channel_id']: c};
      final hybrid = byId['hybrid']!;
      final external = byId['external']!;
      expect(((hybrid['recall_at_5'] as Map)['point'] as num), 1.0);
      expect(((external['recall_at_5'] as Map)['successes'] as int), 2);
      expect((hybrid['mean_span_iou'] as num), greaterThanOrEqualTo(0.8));

      final ann = res['ann_vs_exact_cosine'] as Map<String, Object?>;
      expect(ann['available'], isTrue);
      expect(((ann['top1_agreement'] as Map)['point'] as num), 1.0);

      final missesRes = await _cmd('reuse-budget')(lib, {
        'dataset': dsRaw,
        'external': extRaw,
        'budget': 10,
        'format': 'misses',
      });
      final missesMd = _cmd('reuse-budget').show(missesRes);
      expect(missesMd, contains('Side-by-Side Misses & Competing Sources'));
      expect(missesMd, contains('cross_lingual_lexical_gap'));
      expect(missesMd, contains('competing_shared_source'));
    },
  );
}
