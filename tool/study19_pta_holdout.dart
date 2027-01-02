import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

Pack _pack(String id, List<Map<String, Object?>> rows) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'grc',
      licence: Licence.parse(rows.first['licence'] as String),
      attribution: 'Patristic Text Archive; pinned edition credits in manifest',
      source: 'https://github.com/PatristicTextArchive/pta_data',
    ),
  );
  for (final row in rows) {
    b.passage(row['id'] as String);
    for (final token in (row['tokens'] as List).cast<String>()) {
      b.token(token, after: ' ');
    }
  }
  return Pack.open(b.build());
}

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected output directory');
  final dir = args.single;
  final raw = jsonDecode(File('$dir/private-input.json').readAsStringSync()) as List;
  final groups = <String, List<Map<String, Object?>>>{};
  final queries = <Map<String, Object?>>[];
  for (final item in raw) {
    final row = (item as Map).cast<String, Object?>();
    if (row['role'] == 'source') {
      (groups[row['work'] as String] ??= []).add(row);
    } else if (row['role'] == 'query') {
      queries.add(row);
    } else {
      throw StateError('Unknown input role');
    }
  }
  final sources = [for (final e in groups.entries) _pack(e.key, e.value)];
  // Pack IDs have a restricted alphabet; preserve the frozen window ID as the passage reference.
  final targets = [for (var i = 0; i < queries.length; i++) _pack('query-$i', [queries[i]])];
  final policies = <String, ({int legacy, List<String> explicit, double? maxDf})>{
    'no_exclusions': (legacy: 0, explicit: const <String>[], maxDf: null),
    'legacy_top10': (legacy: 10, explicit: const <String>[], maxDf: null),
    'greek_preset': (legacy: 0, explicit: commonFunctionWordsV1('grc'), maxDf: null),
    'source_df_10pct': (legacy: 0, explicit: const <String>[], maxDf: 0.1),
  };
  final runs = <String, Object?>{};
  for (final entry in policies.entries) {
    final policy = entry.value;
    final rankings = <String, List<String>>{};
    final counts = <String, int>{};
    final dfLists = <String, List<String>>{};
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
              if (dfLists[source.info.id] case final previous?) {
                if (jsonEncode(previous) != jsonEncode(list)) {
                  throw StateError('Source DF selection changed with target');
                }
              }
              dfLists[source.info.id] = list;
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
      rankings[target.refs[0]] = [for (final item in sorted.take(10)) item.key];
      counts[target.refs[0]] = best.length;
    }
    runs[entry.key] = {
      'rankings': rankings,
      'candidate_counts': counts,
      'config': {
        'legacy_top_n': policy.legacy,
        'exclude_terms': policy.explicit,
        'max_source_df_ratio': policy.maxDf,
        'min_shared_terms': 2,
        'sound_weight': 0,
        'concept_bridge': false,
      },
      // Avoid publishing a corpus-derived vocabulary; record only counts.
      if (policy.maxDf != null) 'source_df_exclusion_counts': {
        for (final e in dfLists.entries) e.key: e.value.length,
      },
    };
  }
  File('$dir/anchors.json').writeAsStringSync(jsonEncode(runs));
}
