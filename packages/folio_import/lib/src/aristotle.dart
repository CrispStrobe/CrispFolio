import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports the Aristotle Reader aligned rows: a JSON list of objects with
/// `ref`, `text` and optional `lines` (`{"n": "1094a7", "offset": 123}`),
/// one row per Bekker column (or synthetic chapter column). Line offsets are
/// character offsets into `text` and become `milestone` annotations, so that
/// citations such as `1094a7` resolve to the column and show where the line
/// begins.
ImportResult importAristotle(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final rows = jsonDecode(source);
  if (rows is! List) throw const FormatException('Aristotle text is not a list');
  for (final row in rows) {
    if (row is! Map) throw const FormatException('Aristotle row is not an object');
    final ref = row['ref'];
    final text = row['text'];
    if (ref is! String || text is! String) {
      throw const FormatException('Aristotle row needs ref and text');
    }
    if (ref.isEmpty || text.trim().isEmpty) continue;
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final lines = <(String, int)>[];
    final rawLines = row['lines'];
    if (rawLines is List) {
      for (final line in rawLines) {
        if (line is! Map) continue;
        final n = line['n'];
        final offset = line['offset'];
        if (n is! String || n.isEmpty || offset is! int) continue;
        lines.add((n, offset.clamp(0, text.length)));
      }
    }
    lines.sort((a, b) => a.$2.compareTo(b.$2));
    final first = result.pack.tokenCount;
    final marks = addPassage(
      result.pack,
      ref,
      cleaned,
      marks: [for (final (_, offset) in lines) offset],
    );
    for (var i = 0; i < lines.length; i++) {
      final token = marks[i];
      // A line marker at the very end of a column would point into the next
      // passage; keep it at the column's last token instead.
      final at = token < result.pack.tokenCount ? token : result.pack.tokenCount - 1;
      if (at < first) continue;
      result.pack.annotations.add(
        Annotation('milestone', at, at, {'unit': 'line', 'n': lines[i].$1}),
      );
    }
  }
  return result;
}
