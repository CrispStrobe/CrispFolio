import 'package:folio_core/folio_core.dart';

import 'csv_row.dart';
import 'report.dart';
import 'tokenise.dart';

/// Imports two-column Arabic CSV files with a passage reference and text per line.
ImportResult importHadith(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  var n = 0;
  for (final rawLine in source.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final row = csvRow(line);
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
