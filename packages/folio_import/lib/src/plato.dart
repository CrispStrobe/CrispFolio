import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports rows of the Plato Reader corpus: a JSON list of `{"ref","text"}`,
/// one row per Stephanus section, with speaker sigla already in the text.
ImportResult importPlato(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final rows = jsonDecode(source);
  if (rows is! List) throw const FormatException('Plato text is not a list');
  for (final row in rows) {
    if (row is! Map) throw const FormatException('Plato row is not an object');
    final ref = row['ref'];
    final text = row['text'];
    if (ref is! String || text is! String) {
      throw const FormatException('Plato row needs ref and text');
    }
    if (ref.isEmpty || text.trim().isEmpty) continue;
    addPassage(result.pack, ref, text.replaceAll(RegExp(r'\s+'), ' ').trim());
  }
  return result;
}
