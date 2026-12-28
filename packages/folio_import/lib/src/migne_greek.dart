import 'package:folio_core/folio_core.dart';

import 'migne_columns.dart';
import 'ocr.dart' show joinLines;
import 'report.dart';
import 'tokenise.dart';

/// Imports one work of the Patrologia Graeca from the Markdown files of
/// clement315, where `[col. 585]` stands at the start of a column of Migne.
///
/// Migne is cited by columns, so a passage is a paragraph as far as it is in
/// one column: `585.2` is the second in column 585, and `585` finds all of it.
/// Greek and Latin have alternate columns, but not on every page, and the
/// numbers in the files sometimes go back by one. The order of the text stays.
ImportResult importMigneGreek(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  // What comes before the first column or heading is about the file.
  final first = _begin.firstMatch(source);
  if (first == null) return result;
  final body = joinLines(
    source
        .substring(first.start)
        .replaceAll('\r', '')
        // A word goes on in the next column: all of it belongs to the first.
        .replaceAllMapped(_brokenByColumn, (m) => '${m[2]} ${m[1]}\n')
        .replaceAllMapped(_elision, (_) => '᾽'),
    language: info.language,
  );

  // The files of volume 87, part 2, count its columns from 22, and Migne from 1545.
  final before = info.id.startsWith('pg87-2.') ? 1523 : 0;
  final paragraphs = <String, int>{};
  // Until the first number.
  var column = '0', heading = '', from = 0;
  void piece(int to) {
    final (text, unsure) = _withoutMarks(body.substring(from, to));
    if (text.isEmpty) return;
    final n = paragraphs.update(column, (n) => n + 1, ifAbsent: () => 1);
    final start = pack.tokenCount;
    final lines = addPassage(pack, '$column.$n', text, marks: unsure);
    if (heading.isNotEmpty) {
      pack.annotations.add(Annotation('head', start, start, {'text': heading}));
      heading = '';
    }
    for (final (i, line) in lines.indexed) {
      final next = lines.elementAtOrNull(i + 1) ?? pack.tokenCount;
      final end = line + _wordsOfLine < next ? line + _wordsOfLine : next;
      if (end > line) {
        pack.annotations.add(Annotation('doubt', line, end, {'reason': _unsure}));
      }
    }
  }

  for (final m in _break.allMatches(body)) {
    piece(m.start);
    from = m.end;
    final number = m[1] ?? m[3];
    if (number != null) column = '${printedColumn(info.id, int.parse(number) + before)}';
    final title = m[2]?.trim() ?? '';
    if (title.isNotEmpty && !const {'[beginning]', '[continued]'}.contains(title)) {
      heading = heading.isEmpty ? title : '$heading. $title';
    }
  }
  piece(body.length);
  return result;
}

/// The files mark where an uncertain line begins, but not where it ends. The
/// lines of Migne's columns have some seven words.
const _wordsOfLine = 7;
const _unsure = 'low recognition confidence';

/// [s] without the marks of uncertain lines, and where they stood.
(String, List<int>) _withoutMarks(String s) {
  final out = StringBuffer(), at = <int>[];
  for (final word in s.split(RegExp(r'\s+'))) {
    if (word == '⟦?⟧') {
      at.add(out.length);
    } else if (word.isNotEmpty) {
      if (out.isNotEmpty) out.write(' ');
      out.write(word);
    }
  }
  return ('$out', at);
}

final _begin = RegExp(r'^(?:\[col\. \d+\]|##+ )', multiLine: true);

/// Where a passage ends: at a column, at a heading or at the end of a paragraph.
/// A heading is `### Περὶ φιλαργυρίας.  (PG 1, 809)`, or names a page of the scan.
final _break = RegExp(
  r'\[col\. (\d+)\]|'
  r'^##+ (.*?)[ \t]*(?:\((?:PG [^,()]*, (\d+)|PDF pp?\.[^()]*)\))?[ \t]*$|'
  r'\n\s*\n',
  multiLine: true,
);
final _brokenByColumn = RegExp(
  r'-\s*(\[col\. \d+\])\s*(\p{Ll}[\p{L}\p{M}]*[^\s\p{L}\[]*)',
  unicode: true,
);

/// The accent that the files have for the sign of elision: `καθ´ ἡμᾶς`.
final _elision = RegExp(r'(?<=\p{L})´', unicode: true);
