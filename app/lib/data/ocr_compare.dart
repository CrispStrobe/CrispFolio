import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';

typedef LocalReading = ({HtrPageResult primary, HtrPageResult? second});

/// Keep page output separate from physical coordinates. Splitting a VLM
/// transcript must never manufacture line locations.
List<HtrLine> printedLines(HtrPageResult page) {
  final lines = <HtrLine>[];
  for (final line in page.lines) {
    final texts = const LineSplitter().convert(line.text);
    if (texts.length <= 1) {
      lines.add(line);
      continue;
    }
    for (final (i, text) in texts.indexed) {
      lines.add(
        HtrLine(
          id: '${line.id}-$i',
          type: line.type,
          regionId: line.regionId,
          column: line.column,
          baseline: const [],
          boundary: const [],
          bbox: const [],
          score: line.score,
          text: text,
          confidence: line.confidence,
        ),
      );
    }
  }
  if (lines.isEmpty) {
    lines.add(
      const HtrLine(
        id: 'empty',
        type: '',
        regionId: '',
        column: 0,
        baseline: [],
        boundary: [],
        bbox: [],
        score: 0,
        text: '',
        confidence: -1,
      ),
    );
  }
  return lines;
}

/// Order-preserving alignment. Equal lines anchor runs of substitutions.
/// Secondary-only lines stay in the review record next to their neighbour.
List<List<HtrLine>> alignReadings(List<HtrLine> a, List<HtrLine> b) {
  final rows = List.generate(a.length, (_) => <HtrLine>[]);
  final n = a.length, m = b.length;
  if (n == 0) return rows;
  if (n * m > 1000000) {
    for (final (i, line) in b.indexed) {
      rows[i < n ? i : n - 1].add(line);
    }
    return rows;
  }
  final d = List.generate(n + 1, (i) => List.generate(m + 1, (j) => i + j));
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      final sub = d[i - 1][j - 1] + (a[i - 1].text.trim() == b[j - 1].text.trim() ? 0 : 1);
      final gap = 1 + (d[i - 1][j] < d[i][j - 1] ? d[i - 1][j] : d[i][j - 1]);
      d[i][j] = sub < gap ? sub : gap;
    }
  }
  int i = n, j = m;
  while (j > 0) {
    if (i > 0 &&
        d[i][j] == d[i - 1][j - 1] + (a[i - 1].text.trim() == b[j - 1].text.trim() ? 0 : 1)) {
      rows[--i].add(b[--j]);
    } else if (i > 0 && d[i][j] == 1 + d[i - 1][j]) {
      i--;
    } else {
      rows[i < n ? i : n - 1].add(b[--j]);
    }
  }
  return [for (final row in rows) row.reversed.toList()];
}

Map<String, String> lineEvidence(HtrLine line, LocalReading reading, List<HtrLine>? comparison) {
  String points(List<HtrPoint> list) => list.map((p) => '${p.x},${p.y}').join(' ');
  final box = line.bbox;
  final other = comparison?.map((l) => l.text).join('\n');
  return {
    'model': reading.primary.recognizer,
    'original': line.text,
    'region': line.type,
    'regionId': line.regionId,
    'sourceId': line.id,
    'column': '${line.column}',
    if (box.length == 4 &&
        box[2] > box[0] &&
        box[3] > box[1] &&
        !(box[0] == 0 &&
            box[1] == 0 &&
            box[2] == reading.primary.width &&
            box[3] == reading.primary.height))
      'bbox': '${box[0]},${box[1]},${box[2] - box[0]},${box[3] - box[1]}',
    if (line.baseline.isNotEmpty) 'baseline': points(line.baseline),
    if (line.boundary.isNotEmpty) 'polygon': points(line.boundary),
    if (line.confidence >= 0) 'conf': '${line.confidence}',
    if (other != null) ...{'comparison': reading.second!.recognizer, 'alternative': other},
    if (other != null && other != line.text)
      'reason': 'disagreement'
    else if (line.text.trim().isEmpty)
      'reason': 'empty'
    else if (line.confidence >= 0 && line.confidence < 0.8)
      'reason': 'confidence',
  };
}

/// Keep a page recognizer's reflowed text out of the physical line editor.
/// The unmodified secondary page stays in the page annotation.
List<Map<String, String>> reviewEvidence(List<HtrLine> lines, LocalReading pair) {
  final result = _readings(lines, pair);
  for (final entry in result) {
    if (entry['original']!.contains('�') || (entry['alternative']?.contains('�') ?? false)) {
      entry['reason'] = 'encoding';
    }
  }
  for (var i = 1; i < lines.length; i++) {
    final before = lines[i - 1], current = lines[i];
    if (before.column == current.column && ocrOrderWarning(before.bbox, current.bbox)) {
      result[i]['orderWarning'] = 'true';
      result[i]['reason'] ??= 'order';
    }
  }
  return result;
}

List<Map<String, String>> _readings(List<HtrLine> lines, LocalReading pair) {
  final second = pair.second;
  if (second != null && second.lines.length == 1 && second.lines.single.type == 'page') {
    final slices = projectOcrPage(
      lines.map((line) => line.text).toList(),
      second.lines.single.text,
    );
    return [
      for (final (i, line) in lines.indexed)
        {
          ...lineEvidence(line, pair, null),
          'comparison': second.recognizer,
          'projection': slices == null ? 'unavailable' : 'page',
          if (slices == null)
            'reason': 'unaligned'
          else ...{
            'alternative': slices[i],
            if (ocrPunctuationDraft(line.text, slices[i]) != null)
              'reason': 'punctuation'
            else if (line.text.replaceAll('ſ', 's') != slices[i].replaceAll('ſ', 's'))
              'reason': 'disagreement',
          },
        },
    ];
  }
  final alternatives = second == null ? null : alignReadings(lines, printedLines(second));
  return [for (final (i, line) in lines.indexed) lineEvidence(line, pair, alternatives?[i])];
}
