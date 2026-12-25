import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports a byztxt unaccented Greek New Testament edition text file.
///
/// The text has verse references such as `1:1` at the start of a verse and
/// continuation lines; bracketed headings such as `[ΤΟ ΚΑΤΑ ΜΑΤΘΑΙΟΝ ...]`
/// are skipped, while bracketed lowercase words inside a verse are kept (they
/// are part of the edition's text-critical notation). Passages are cited
/// `chapter.verse`.
ImportResult importGreekEdition(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final heading = RegExp(r'\[[^\[\]]*\]');
  String? ref;
  final buffer = StringBuffer();
  void flush() {
    final text = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    buffer.clear();
    if (ref != null && text.isNotEmpty && wordPattern.hasMatch(text)) {
      addPassage(result.pack, ref, text);
    }
  }

  for (final rawLine in source.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    var rest = line;
    final match = RegExp(r'^(\d+):(\d+)\s*(.*)$').firstMatch(line);
    if (match != null) {
      flush();
      ref = '${match[1]}.${match[2]}';
      rest = match[3] ?? '';
    } else if (ref == null) {
      continue;
    }
    rest = rest.replaceAllMapped(heading, (m) {
      final inner = m[0] ?? '';
      // Headings are all uppercase; lowercase bracketed Greek is edition text.
      return RegExp(r'[a-zα-ωά-ώ]').hasMatch(inner) ? inner : ' ';
    }).trim();
    if (rest.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(rest);
    }
  }
  flush();
  return result;
}
