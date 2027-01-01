import 'dart:convert';
import 'dart:math' as math;

import 'methods_appendix.dart';
import 'pack.dart';
import 'text_reuse.dart';

typedef _Pair = (String, String, String, String);
typedef _Query = (String, String);
typedef _Span = (int, int, int, int);

Map<String, Object?> _object(Object? value, String name) {
  if (value is! Map<String, Object?>) throw FormatException('$name must be an object');
  return value;
}

List<Object?> _array(Object? value, String name) {
  if (value is! List<Object?>) throw FormatException('$name must be an array');
  return value;
}

String _string(Map<String, Object?> map, String field) {
  final v = map[field];
  if (v is! String || v.trim().isEmpty) throw FormatException('Missing $field');
  return v;
}

Map<String, String> _digests(Object? value) {
  final map = _object(value, 'pack_sha256');
  final result = <String, String>{};
  final pattern = RegExp(r'^[0-9a-f]{64}$');
  for (final entry in map.entries) {
    final digest = entry.value;
    if (digest is! String || !pattern.hasMatch(digest)) {
      throw FormatException('Invalid SHA-256 for ${entry.key}');
    }
    result[entry.key] = digest;
  }
  return result;
}

_Pair _pair(Map<String, Object?> map) => (
  _string(map, 'source_id'),
  _string(map, 'source_ref'),
  _string(map, 'target_id'),
  _string(map, 'target_ref'),
);
_Query _query(_Pair p) => (p.$3, p.$4);

_Span? _span(Map<String, Object?> map) {
  final a = map['source_start'], b = map['source_end'];
  final c = map['target_start'], d = map['target_end'];
  if (a == null || b == null || c == null || d == null) return null;
  if (a is! int || b is! int || c is! int || d is! int || a < 0 || c < 0 || b <= a || d <= c) {
    throw const FormatException('Invalid half-open span offsets');
  }
  return (a, b, c, d);
}

Map<String, Object?> _pairJson(_Pair p) => {
  'source_id': p.$1,
  'source_ref': p.$2,
  'target_id': p.$3,
  'target_ref': p.$4,
};
Map<String, Object?> _spanJson(_Span? s) => {
  if (s != null) ...{
    'source_start': s.$1,
    'source_end': s.$2,
    'target_start': s.$3,
    'target_end': s.$4,
  },
};

/// Snapshot of the actual ranked candidates shown to a reviewer. List order
/// is authoritative; never resort or canonicalize source/target identifiers.
class SavedReuseRanking {
  SavedReuseRanking._(
    this.mode,
    this.directed,
    this.packDigests,
    this.missingVectorIndexes,
    this.candidates,
  );

  final String mode;
  final bool directed;
  final Map<String, String> packDigests;
  final List<String> missingVectorIndexes;
  final List<Map<String, Object?>> candidates;

  factory SavedReuseRanking.capture(
    List<ReuseMatch> matches,
    Map<String, Pack> packs, {
    required String mode,
    required bool directed,
    List<String> missingVectorIndexes = const [],
  }) => SavedReuseRanking._(
    mode,
    directed,
    {for (final e in packs.entries) e.key: sha256Hex(e.value.bytes)},
    List.unmodifiable(missingVectorIndexes),
    [
      for (final m in matches)
        {
          ..._pairJson((m.sourceId, m.sourceRef, m.targetId, m.targetRef)),
          ..._spanJson((m.sourceStart, m.sourceEnd, m.targetStart, m.targetEnd)),
          'tier': m.tier,
          'score': m.score,
        },
    ],
  );

  factory SavedReuseRanking.parse(String raw) {
    final document = _object(jsonDecode(raw), 'ranking');
    final json = document['ranking'] == null ? document : _object(document['ranking'], 'ranking');
    if (json['kind'] != 'crispfolio-reuse-ranking' || json['schema_version'] != 1) {
      throw const FormatException('Unsupported reuse ranking schema');
    }
    final mode = _string(json, 'mode');
    if (json['directed'] is! bool) throw const FormatException('Ranking must declare direction');
    final digests = _digests(json['pack_sha256']);
    final missing = [
      for (final id in _array(json['missing_vector_indexes'], 'missing_vector_indexes'))
        if (id is String && digests.containsKey(id))
          id
        else
          throw const FormatException('Invalid missing vector pack ID'),
    ];
    final candidates = <Map<String, Object?>>[];
    for (final raw in _array(json['candidates'], 'candidates')) {
      final candidate = _object(raw, 'candidate');
      final pair = _pair(candidate);
      if (!digests.containsKey(pair.$1) || !digests.containsKey(pair.$3)) {
        throw const FormatException('Ranking candidate names an unpinned pack');
      }
      final span = _span(candidate);
      candidates.add({
        ..._pairJson(pair),
        ..._spanJson(span),
        if (candidate['tier'] is String) 'tier': candidate['tier'],
        if (candidate['score'] is num) 'score': candidate['score'],
      });
    }
    return SavedReuseRanking._(mode, json['directed'] as bool, digests, missing, candidates);
  }

  Map<String, Object?> toJson() => {
    'kind': 'crispfolio-reuse-ranking',
    'schema_version': 1,
    'mode': mode,
    'directed': directed,
    'pack_sha256': packDigests,
    'missing_vector_indexes': missingVectorIndexes,
    'candidates': candidates,
  };
}

double _iou(int a, int b, int c, int d) =>
    math.max(0, math.min(b, d) - math.max(a, c)) / (math.max(b, d) - math.min(a, c));

double _overlap(_Span a, _Span b) =>
    (_iou(a.$1, a.$2, b.$1, b.$2) + _iou(a.$3, a.$4, b.$3, b.$4)) / 2;

double? _rate(int n, int d) => d == 0 ? null : n / d;

/// Import the versioned STUDY-06 adjudication bundle and score the same
/// directed passage rows a reviewer saw. Exact refs prevent parent-ref
/// matches from silently satisfying a different passage judgment.
Map<String, Object?> evaluateSavedReuseRanking(
  SavedReuseRanking ranking,
  String goldJson, {
  String split = 'test',
  int globalBudget = 100,
  Map<String, Pack>? installedPacks,
}) {
  if (!ranking.directed) {
    throw const FormatException(
      'Use a directed ranking; canonical unordered pairs cannot establish direction',
    );
  }
  if (globalBudget < 1) throw const FormatException('Review budget must be positive');
  if (!const {'train', 'dev', 'test', 'held_out'}.contains(split)) {
    throw FormatException('Unknown gold split "$split"');
  }
  final gold = _object(jsonDecode(goldJson), 'adjudication bundle');
  if (gold['schema_version'] != '1.0.0') {
    throw const FormatException('Expected a STUDY-06 version 1.0.0 gold bundle');
  }
  final digests = _digests(gold['pack_sha256']);
  final licences = _object(gold['pack_licences'], 'pack_licences');
  final positives = <_Pair>{}, negatives = <_Pair>{};
  final goldSpans = <_Pair, Set<_Span>>{};
  var ambiguous = 0;
  var selected = 0;
  final seenSpans = <String>{};
  final selectedPackIds = <String>{}, developmentPackIds = <String>{};
  var unstampedVotes = 0;
  for (final raw in _array(gold['entries'], 'entries')) {
    final entry = _object(raw, 'gold entry');
    final pair = _pair(entry);
    if (entry['split'] != split) {
      if (const {'train', 'dev'}.contains(entry['split'])) {
        developmentPackIds.addAll([pair.$1, pair.$3]);
      }
      continue;
    }
    selected++;
    selectedPackIds.addAll([pair.$1, pair.$3]);
    final id = _string(entry, 'span_id');
    if (!seenSpans.add(id)) throw FormatException('Duplicate judgment "$id"');
    for (final id in [pair.$1, pair.$3]) {
      final digest = digests[id];
      if (digest == null || ranking.packDigests[id] != digest || licences[id] is! String) {
        throw FormatException('Missing or changed gold/ranking input "$id"');
      }
      if (installedPacks != null) {
        final pack = installedPacks[id];
        if (pack == null ||
            sha256Hex(pack.bytes) != digest ||
            pack.info.licence.id != licences[id]) {
          throw FormatException('Installed pack differs from adjudication evidence "$id"');
        }
      }
    }
    final votes = _array(entry['votes'], 'votes');
    for (final raw in votes) {
      final vote = _object(raw, 'vote');
      final sd = vote['source_sha256'], td = vote['target_sha256'];
      if (sd == null || td == null) unstampedVotes++;
      if ((sd != null && sd != digests[pair.$1]) || (td != null && td != digests[pair.$3])) {
        throw FormatException('Reviewer edition drift for judgment "$id"');
      }
    }
    final verdict = _string(entry, 'verdict');
    if (const {'confirmed', 'allusion', 'paraphrase'}.contains(verdict)) {
      positives.add(pair);
      // An adjudicated label does not adjudicate conflicting token offsets.
      // Score only a unanimous complete span, or an explicit top-level span.
      final spans = <_Span?>{for (final vote in votes) _span(_object(vote, 'vote'))};
      final span = _span(entry) ?? (spans.length == 1 ? spans.single : null);
      if (span != null) goldSpans.putIfAbsent(pair, () => {}).add(span);
    } else if (const {'falsePositive', 'rejected'}.contains(verdict)) {
      negatives.add(pair);
    } else {
      ambiguous++;
    }
  }
  if (selected == 0) throw FormatException('No adjudicated judgments in split "$split"');
  if (const {'test', 'held_out'}.contains(split) &&
      selectedPackIds.intersection(developmentPackIds).isNotEmpty) {
    throw const FormatException('Held-out judgments share installed works with train/dev');
  }
  if (positives.intersection(negatives).isNotEmpty) {
    throw const FormatException('Conflicting passage-level positive and negative judgments');
  }

  final byQuery = <_Query, Set<_Pair>>{};
  for (final pair in positives) {
    byQuery.putIfAbsent(_query(pair), () => {}).add(pair);
  }
  final ranks = <_Query, int>{}, bestRank = <_Pair, int>{};
  final bestIou = <(_Pair, _Span), double>{};
  final budgetPairs = <_Pair>{};
  final retrievedNegatives = <_Pair>{};
  var positiveRows = 0, negativeRows = 0, unjudgedRows = 0;
  var budgetPositive = 0, budgetNegative = 0, budgetUnjudged = 0;
  for (final (i, candidate) in ranking.candidates.indexed) {
    final pair = _pair(candidate);
    final query = _query(pair);
    final rank = ranks.update(query, (n) => n + 1, ifAbsent: () => 1);
    final withinBudget = i < globalBudget;
    if (positives.contains(pair)) {
      positiveRows++;
      bestRank.putIfAbsent(pair, () => rank);
      if (withinBudget) {
        budgetPositive++;
        budgetPairs.add(pair);
      }
      final span = _span(candidate);
      if (span != null) {
        for (final goldSpan in goldSpans[pair] ?? const <_Span>{}) {
          final key = (pair, goldSpan);
          final score = _overlap(span, goldSpan);
          bestIou.update(key, (old) => math.max(old, score), ifAbsent: () => score);
        }
      }
    } else if (negatives.contains(pair)) {
      negativeRows++;
      retrievedNegatives.add(pair);
      if (withinBudget) budgetNegative++;
    } else {
      unjudgedRows++;
      if (withinBudget) budgetUnjudged++;
    }
  }

  const depths = [1, 5, 10];
  final queryReports = <Map<String, Object?>>[];
  final recallSums = {for (final k in depths) k: 0.0};
  var reciprocalSum = 0.0;
  for (final entry in byQuery.entries) {
    final correct = entry.value;
    final found = [
      for (final pair in correct)
        if (bestRank[pair] case final int rank) rank,
    ];
    final rr = found.isEmpty ? 0.0 : 1 / found.reduce(math.min);
    reciprocalSum += rr;
    final recall = <String, double>{};
    for (final k in depths) {
      final value = found.where((r) => r <= k).length / correct.length;
      recall['at_$k'] = value;
      recallSums[k] = recallSums[k]! + value;
    }
    queryReports.add({
      'target_id': entry.key.$1,
      'target_ref': entry.key.$2,
      'gold_sources': correct.length,
      'candidate_rows': ranks[entry.key] ?? 0,
      'recall_at_k': recall,
      'reciprocal_rank': rr,
    });
  }
  final precision = _rate(positiveRows, positiveRows + negativeRows);
  final recall = _rate(bestRank.length, positives.length);
  return {
    'schema_version': 1,
    'split': split,
    'mode': ranking.mode,
    'direction': 'source_to_target',
    'complete': ranking.missingVectorIndexes.isEmpty,
    'missing_vector_indexes': ranking.missingVectorIndexes,
    'gold_positive_pairs': positives.length,
    'gold_negative_pairs': negatives.length,
    'ambiguous_judgments_excluded': ambiguous,
    'unstamped_reviewer_votes': unstampedVotes,
    'candidate_rows': ranking.candidates.length,
    'true_positives': bestRank.length,
    'false_negatives': positives.length - bestRank.length,
    'false_positives': negativeRows,
    'judged_positive_rows': positiveRows,
    'unjudged_rows': unjudgedRows,
    'precision': precision,
    'recall': recall,
    'f1': precision != null && recall != null && precision + recall > 0
        ? 2 * precision * recall / (precision + recall)
        : null,
    'hard_negative_false_positive_rate': _rate(retrievedNegatives.length, negatives.length),
    'query_count': byQuery.length,
    'recall_at_k': {
      for (final k in depths) 'at_$k': byQuery.isEmpty ? null : recallSums[k]! / byQuery.length,
    },
    'mrr': byQuery.isEmpty ? null : reciprocalSum / byQuery.length,
    'queries': queryReports,
    'mean_span_iou': bestIou.isEmpty
        ? null
        : bestIou.values.fold<double>(0.0, (a, b) => a + b) / bestIou.length,
    'span_overlap_scored': bestIou.length,
    'annotated_gold_spans': goldSpans.values.fold<int>(0, (n, spans) => n + spans.length),
    'global_review_budget': {
      'limit': globalBudget,
      'reviewed_rows': math.min(globalBudget, ranking.candidates.length),
      'positive_rows': budgetPositive,
      'negative_rows': budgetNegative,
      'unjudged_rows': budgetUnjudged,
      'recall': _rate(budgetPairs.length, positives.length),
      'judged_precision': _rate(budgetPositive, budgetPositive + budgetNegative),
    },
    'missed_gold': [
      for (final pair in positives)
        if (!bestRank.containsKey(pair)) _pairJson(pair),
    ],
  };
}
