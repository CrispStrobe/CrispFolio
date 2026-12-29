/// Strict parser for the Ugarit gold-standard JSON coordinate format.
/// The external data remains local and is not included in the application.
library;

import 'dart:convert';

import 'align_benchmark.dart';

List<GoldSentence> parseUgaritGold(String json, {required String targetLanguage}) {
  if (!const {'eng', 'lat', 'por'}.contains(targetLanguage)) {
    throw ArgumentError.value(targetLanguage, 'targetLanguage');
  }
  final decoded = jsonDecode(json);
  if (decoded is! List || decoded.isEmpty) throw const FormatException('Expected non-empty array');
  final rows = <GoldSentence>[];
  final keys = {'grc', targetLanguage, 'alignment'};
  final linkPattern = RegExp(r'^(0|[1-9][0-9]*)-(0|[1-9][0-9]*)([SP])$');
  for (final (index, row) in decoded.indexed) {
    Never invalid(String why) => throw FormatException('Row ${index + 1}: $why');
    if (row is! Map || row.length != keys.length || !keys.every((k) => row[k] is String)) {
      invalid('Unexpected keys or values');
    }
    final source = row['grc'] as String, target = row[targetLanguage] as String;
    final sCount = alignmentTokens(source).length, tCount = alignmentTokens(target).length;
    if (sCount == 0 || tCount == 0) invalid('Empty text');
    final sure = <(int, int)>{}, possible = <(int, int)>{};
    for (final link in alignmentTokens(row['alignment'] as String)) {
      final m = linkPattern.firstMatch(link);
      if (m == null) invalid('Malformed link');
      final s = int.tryParse(m.group(1)!), t = int.tryParse(m.group(2)!);
      if (s == null || t == null || s >= sCount || t >= tCount) invalid('Link outside text');
      final pair = (s, t);
      if (sure.contains(pair) || possible.contains(pair)) invalid('Duplicate or conflicting link');
      (m.group(3) == 'S' ? sure : possible).add(pair);
    }
    rows.add(
      GoldSentence(
        ref: '${index + 1}',
        source: source,
        target: target,
        sure: Set.unmodifiable(sure),
        possible: Set.unmodifiable(possible),
      ),
    );
  }
  return List.unmodifiable(rows);
}
