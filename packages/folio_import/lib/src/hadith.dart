import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Parses one CSV record of Open-Hadith-Data: a hadith number and its text.
List<String> _csvRow(String line) {
  final fields = <String>[];
  final cur = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        cur.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (ch == ',' && !quoted) {
      fields.add(cur.toString());
      cur.clear();
    } else {
      cur.write(ch);
    }
  }
  fields.add(cur.toString());
  return fields;
}

/// Imports an Open-Hadith-Data unvocalized CSV: rows of hadith number and text.
ImportResult importHadith(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  var n = 0;
  for (final rawLine in source.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final row = _csvRow(line);
    if (row.length < 2) {
      result.warn('row without a text column left out');
      continue;
    }
    final ref = row[0].replaceAll(RegExp(r'\s+'), ' ').trim();
    final text = row[1].replaceAll(RegExp(r'\s+'), ' ').trim();
    if (ref.isEmpty || text.isEmpty || !wordPattern.hasMatch(text)) {
      result.warn('empty hadith row left out');
      continue;
    }
    addPassage(result.pack, ref.isNotEmpty ? ref : '${++n}', text);
  }
  return result;
}
