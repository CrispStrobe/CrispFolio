import 'dart:convert';
import 'dart:io';

import 'package:folio_import/folio_import.dart';

/// Writes where the Greek lines of a volume of the Patrologia Graeca stand on the pictures of its pages, for
/// `tool/read_greek.py`: one JSON array for each page, with its width, its height and the edges of each line.
///
///     dart run tool/greek_lines.dart volume_djvu.xml > lines.jsonl
void main(List<String> arguments) {
  for (final p in illegibleLines(File(arguments.single).readAsStringSync())) {
    stdout.writeln(
      jsonEncode([
        p.width,
        p.height,
        for (final l in p.lines) [l.left, l.top, l.right, l.bottom],
      ]),
    );
  }
}
