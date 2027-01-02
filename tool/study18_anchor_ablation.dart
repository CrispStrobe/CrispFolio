/// Fixed-policy lexical allusion ablation on the same frozen epic inputs as
/// the executed Passim comparison. Never consumes relevance judgments.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'study13_epic_retrieval.dart' show buildPack;

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected study13 output directory');
  final dir = args.single;
  final groups = <String, List<Map<String, Object?>>>{};
  final queries = <Map<String, Object?>>[];
  for (final line in File('$dir/input.jsonl').readAsLinesSync()) {
    final row = (jsonDecode(line) as Map).cast<String, Object?>();
    if (row['role'] == 'source') {
      (groups[row['group'] as String] ??= []).add(row);
    } else if (row['role'] == 'query') {
      queries.add(row);
    } else {
      throw StateError('Unknown input role');
    }
  }
  final sources = [for (final entry in groups.entries) buildPack(entry.key, entry.value)];
  final targets = [
    for (final row in queries) buildPack(row['id'] as String, [row]),
  ];
  final policies = <String, ({int legacy, List<String> explicit, double? maxDf})>{
    'no_exclusions': (legacy: 0, explicit: const <String>[], maxDf: null),
    'legacy_top10': (legacy: 10, explicit: const <String>[], maxDf: null),
    'latin_preset': (legacy: 0, explicit: commonFunctionWordsV1('la'), maxDf: null),
    'source_df_10pct': (legacy: 0, explicit: const <String>[], maxDf: 0.1),
  };
  final runs = <String, Object?>{};
  for (final entry in policies.entries) {
    final policy = entry.value;
    final rankings = <String, List<String>>{};
    final candidateCounts = <String, int>{};
    final sourceDfLists = <String, List<String>>{};
    final clock = Stopwatch()..start();
    for (final target in targets) {
      final best = <String, double>{};
      for (final source in sources) {
        final hits = scanTesseraeAllusions(
          source,
          target,
          config: TesseraeConfig(
            stopwordCount: policy.legacy,
            excludeTerms: policy.explicit,
            maxSourceDfRatio: policy.maxDf,
            useConceptBridge: false,
            soundWeight: 0,
            maxResults: source.passageCount,
          ),
          onAnchorSelection: (r) {
            if (policy.maxDf != null) {
              final list = (r['source_df_excluded'] as List).cast<String>();
              final previous = sourceDfLists[source.info.id];
              if (previous != null && jsonEncode(previous) != jsonEncode(list)) {
                throw StateError('Source DF selection changed with target');
              }
              sourceDfLists[source.info.id] = list;
            }
          },
        );
        for (final hit in hits) {
          final match = hit.match;
          if (!match.score.isFinite) throw StateError('Non-finite score');
          if (match.score > (best[match.sourceRef] ?? double.negativeInfinity)) {
            best[match.sourceRef] = match.score;
          }
        }
      }
      final sorted = best.entries.toList()
        ..sort((a, b) {
          final score = b.value.compareTo(a.value);
          return score != 0 ? score : a.key.compareTo(b.key);
        });
      rankings[target.info.id] = [for (final item in sorted.take(10)) item.key];
      candidateCounts[target.info.id] = best.length;
    }
    clock.stop();
    runs[entry.key] = {
      'config': {
        'legacy_top_n': policy.legacy,
        'exclude_terms': policy.explicit,
        'max_source_df_ratio': policy.maxDf,
        'min_shared_terms': 2,
        'sound_weight': 0,
        'concept_bridge': false,
      },
      'rankings': rankings,
      'candidate_counts': candidateCounts,
      'runtime_ms': clock.elapsedMilliseconds,
      if (policy.maxDf != null) 'resolved_source_df_exclusions': sourceDfLists,
    };
  }
  File('$dir/anchor-ablation.json').writeAsStringSync(jsonEncode(runs));
}
