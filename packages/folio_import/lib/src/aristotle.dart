import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tei.dart';
import 'tokenise.dart';

/// Imports the Aristotle Reader aligned rows: a JSON list of objects with
/// `ref`, `text` and optional `lines` (`{"n": "1094a7", "offset": 123}`),
/// one row per Bekker column (or synthetic chapter column). Line offsets are
/// Unicode scalar offsets into `text` (the Python mirror's convention) and
/// become `milestone` annotations, so that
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
    final (cleaned, offsets) = _normalise(text);
    final lines = <(String, int, String)>[];
    final rawLines = row['lines'];
    if (rawLines is List) {
      for (final line in rawLines) {
        if (line is! Map) continue;
        final n = line['n'];
        final offset = line['offset'];
        if (n is! String ||
            n.isEmpty ||
            offset is! int ||
            offset < 0 ||
            offset >= offsets.length ||
            offsets[offset] >= cleaned.length) {
          result.warn('Invalid line milestone');
          continue;
        }
        // An older translation row does not distinguish a printed margin from
        // a projected number. Never present it as a verified word boundary.
        final supplied = line['placement'];
        final placement =
            const {'source', 'printed', 'reviewed', 'aligned', 'approximate'}.contains(supplied)
            ? supplied as String
            : info.language == 'grc'
            ? 'source'
            : 'approximate';
        lines.add((n, offsets[offset], placement));
      }
    }
    lines.sort((a, b) => a.$2.compareTo(b.$2));
    final first = result.pack.tokenCount;
    final marks = addPassage(
      result.pack,
      ref,
      cleaned,
      marks: [for (final (_, offset, _) in lines) offset],
    );
    for (var i = 0; i < lines.length; i++) {
      final token = marks[i];
      // A boundary after the last word is not evidence that the final word
      // begins the cited line. Keep the report, not a fabricated position.
      if (token < first || token >= result.pack.tokenCount) {
        result.warn('Line milestone outside text tokens');
        continue;
      }
      result.pack.annotations.add(
        Annotation('milestone', token, token, {
          'unit': 'line',
          'n': lines[i].$1,
          'placement': lines[i].$3,
        }),
      );
    }
  }
  return result;
}

/// Fold whitespace while preserving the original scalar-to-UTF-16 map. Dart's
/// token positions use UTF-16, unlike Python's string offsets.
(String, List<int>) _normalise(String text) {
  final out = StringBuffer(), offsets = <int>[];
  var gap = false;
  final space = RegExp(r'\s');
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    if (space.hasMatch(ch)) {
      offsets.add(out.length);
      gap = out.isNotEmpty;
      continue;
    }
    if (gap) out.write(' ');
    gap = false;
    offsets.add(out.length);
    out.write(ch);
  }
  offsets.add(out.length);
  return (out.toString(), offsets);
}

/// The historical Peters fifth edition has its own book/chapter/paragraph
/// coordinates. Do not map these to Greek columns or reinterpret as Bekker.
ImportResult importPetersEthics(String source, PackInfo info) =>
    importTei(source, info, starts: const {'peters'}, headingsAbove: true);
