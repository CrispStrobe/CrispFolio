import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';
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

/// Imports a book of the Byzantine New Testament in TEI, whose parts are
/// numbered as in transcriptions of manuscripts: `B01K5V3` is verse 3 of
/// chapter 5 in the first book. The passages are chapters and verses, `5.3`.
ImportResult importByzantine(String source, PackInfo info) => importTei(
  source,
  info,
  prepare: (text) {
    for (final e in text.descendantElements.toList()) {
      final place = _place.firstMatch(e.getAttribute('n') ?? '');
      if (place == null) continue;
      if (place[2] ?? place[1] case final number?) {
        e.setAttribute('n', number);
      } else {
        // The whole book, which is the text itself.
        final chapters = e.children.toList();
        e.children.clear();
        e.parent!.children.insertAll(e.parent!.children.indexOf(e), chapters);
        e.remove();
      }
    }
  },
);

final _place = RegExp(r'^B\d+(?:K(\d+)(?:V(\d+))?)?$');
