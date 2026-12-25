import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports a Project Ben-Yehuda plain-text work.
///
/// The dump's `txt_stripped` files start with the title, then whitespace or
/// tabs and sometimes a section number; blank lines separate paragraphs or
/// poems inside the work. The title line is dropped, each non-empty block is
/// collapsed to one passage, and blocks without letters are left out.
ImportResult importBenYehuda(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final lines = source.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n'));
  var start = 0;
  while (start < lines.length && lines[start].trim().isEmpty) {
    start++;
  }
  if (start < lines.length) start++; // title line; title is in PackInfo
  var n = 0;
  for (final block in lines.skip(start).join('\n').split(RegExp(r'(?:\r?\n[ \t]*){2,}'))) {
    final text = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isNotEmpty &&
        RegExp(r'\p{L}', unicode: true).hasMatch(text) &&
        wordPattern.hasMatch(text)) {
      addPassage(result.pack, '${++n}', text);
    }
  }
  return result;
}
