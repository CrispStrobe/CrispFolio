import 'package:folio_core/folio_core.dart';

import 'albert.dart';
import 'report.dart';
import 'tokenise.dart';
import 'tustep.dart' show importPlain;

/// Lines and blocks that Archive.org and Google put around digitised books.
/// They are removed from the reading text; the raw file keeps them.
final _ocrNoise = [
  RegExp(
    r'^(?:This is a (?:reproduction|digital copy) of a (?:library )?book|'
    r'This is a digital copy|It has survived long enough for the copyright|'
    r'Marks, notations and other marginalia|Usage guidelines|Google is proud|'
    r'The public and we are merely their custodians|We also ask that you:|'
    r'Make non-commercial use of the files|Refrain from automated querying|'
    r'Maintain attribution The Google|Keep it legal Whatever your use|'
    r'About Google Book Search|Google.s mission is to organize the world|'
    r'Dies ist eine digitale Kopie|Google books|Google$|'
    r'https?://books\.google\.com/?$|https?://books\.google\.com/?.*|'
    r'alkttp:.*books\.google|À propos de ce livre|Ceci est une copie numérique|'
    r'Google est fier|Ce livre étant relativement ancien|'
    r'Les notes de bas de page et autres annotations|Consignes d.utilisation|'
    r'Nous vous demandons également|\+ Ne pas |\+ Rester dans la légalité|'
    r'En favorisant la recherche et l.accès|Nutzungsrichtlinien|'
    r'Digitized by Google|Digitized by the Internet Archive|'
    r'https?://(?:www\.)?archive\.org/details/|Original from )',
    caseSensitive: false,
  ),
  RegExp(
    r'^Google\b.*\b(?:digitized|books\.google\.com|part of an ongoing effort)',
    caseSensitive: false,
  ),
  RegExp(r'^Digiti[sz]ed by\b.*\b(?:Internet Archive|Google)\b', caseSensitive: false),
  RegExp(r'^Generated on\b', caseSensitive: false),
];

final _preambleStartRe = RegExp(
  r'This is a (?:digital copy of a book|reproduction of a library book)|'
  r'Dies ist eine digitale Kopie|Ceci est une copie numérique',
  caseSensitive: false,
);
final _googleLineRe = RegExp(r'(?:^|\n)[ \t]*Google[ \t]*(?:\n|$)', caseSensitive: false);
final _preambleEndRe = RegExp(
  r'books\.google\.com|Google\s+Book\s+Search|alkttp:[^\n]*google[^\n]*',
  caseSensitive: false,
);
final _blankLineRe = RegExp(r'\r?\n[ \t]*\r?\n');
final _trailingGoogleSkipRe = RegExp(r'^\s*(?:Google\b[^\n]*(?:\n|$))?\s*', caseSensitive: false);

/// The multi-paragraph Google Books front matter is one scanner unit. Cut it
/// as a whole; block-by-block matching leaves the middle paragraphs behind.
String _withoutScannerPreamble(String source) {
  final found = _preambleStartRe.firstMatch(source);
  if (found == null || found.start > 24000) return source;
  var start = found.start;
  // Include the standalone Google line/logo just before the notice.
  final before = source.substring(0, start);
  final googleLine = _googleLineRe.allMatches(before).toList();
  if (googleLine.isNotEmpty && start - googleLine.last.start < 400) {
    start = googleLine.last.start == 0 ? 0 : googleLine.last.start + 1;
  } else {
    final lineStart = before.lastIndexOf('\n');
    if (lineStart >= 0 && start - lineStart < 120) start = lineStart + 1;
  }
  final tail = source.substring(found.end);
  var end = found.end;
  for (final m in _preambleEndRe.allMatches(tail)) {
    if (m.start > 28000) break;
    end = found.end + m.end;
  }
  if (end == found.end) {
    // Unknown ending: only cut the notice paragraph itself; the block noise
    // patterns above remove the remaining standard paragraphs.
    final blank = _blankLineRe.firstMatch(tail);
    if (blank == null || blank.start > 3000) return source;
    end = found.end + blank.end;
  } else {
    while (end < source.length && source[end] != '\n' && source[end] != '\r') {
      end++;
    }
    final after = source.substring(end);
    final skip = _trailingGoogleSkipRe.firstMatch(after);
    if (skip != null) end += skip.end;
  }
  return source.substring(0, start) + source.substring(end);
}

/// The stamp that Google puts on each page, which its own program reads as
/// "Digitized by LjOOQ le".
final _stamp = RegExp(
  r'^[ \t]*Digiti[sz]ed by\b.{0,24}(?:\r?\n|$)',
  multiLine: true,
  caseSensitive: false,
);

/// Imports an OCR transcription of an old book. Blank-line paragraphs become
/// passages, as with [importPlain], after removing the boilerplate that
/// digitisation projects put before and after the text, and joining the words
/// that lines break off. The optional reviewed variant records every change.
ImportResult importOcr(String source, PackInfo info) {
  final blocks = <String>[];
  final start = RegExp(
    r'\*\*\*\s*START OF (?:THE|THIS) PROJECT GUTENBERG EBOOK[^\r\n]*\*\*\*',
    caseSensitive: false,
  ).firstMatch(source);
  if (start != null) {
    final end = RegExp(
      r'\*\*\*\s*END OF (?:THE|THIS) PROJECT GUTENBERG EBOOK[^\r\n]*\*\*\*',
      caseSensitive: false,
    ).firstMatch(source.substring(start.end));
    source = source.substring(start.end, end == null ? source.length : start.end + end.start);
  }
  final split = _withoutScannerPreamble(source)
      .replaceAll('\uFEFF', '')
      .replaceAll(_stamp, '')
      .replaceAll(RegExp(r'^[ \t]*\$\d+=[^\r\n]*$', multiLine: true), '\n\n');
  for (final block in joinLines(
    split,
    language: info.language,
  ).split(RegExp(r'(?:\r?\n[ \t]*){2,}'))) {
    final text = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || _ocrNoise.any((re) => re.hasMatch(text))) continue;
    blocks.add(text);
  }
  if (info.id == dionysiusOutlineId || info.id == sentencesOutlineId) {
    return albertVolume(blocks, info);
  }
  return importPlain(blocks.join('\n\n'), info);
}

/// Joins the words that a printed line breaks off: `con-` and `sectetur`.
///
/// A hyphen stays if the text has the same word with it inside a line and never
/// without it (`lui-même`), and between a French verb and its pronoun. German
/// `Haupt- und` stays as it is. A line that goes on with a capital is left alone.
String joinLines(String text, {String language = ''}) {
  final out = StringBuffer();
  var from = 0;
  for (final b in brokenWords(text, _lineBreak, language: language)) {
    out
      ..write(text.substring(from, b.start))
      ..write(b.between);
    from = b.end;
  }
  out.write(text.substring(from));
  return '$out';
}

/// The places that match [pattern], a hyphen and the end of a line or a space, inside a word, and what belongs
/// [between] its two parts: nothing, a hyphen, or a hyphen and a space.
Iterable<({int start, int end, String between})> brokenWords(
  String text,
  RegExp pattern, {
  String language = '',
}) sync* {
  final breaks = pattern.allMatches(text).toList();
  if (breaks.isEmpty) return;
  // By hand, since a volume of Migne has four million letters.
  final whole = <String>{}, hyphened = <String>{};
  for (var i = 0; i < text.length; i++) {
    if (!_isLetter(text.codeUnitAt(i))) continue;
    var end = i, part = i;
    for (; end < text.length; end++) {
      final c = text.codeUnitAt(end);
      if (_isLetter(c)) continue;
      whole.add(text.substring(part, end).toLowerCase());
      if (c != 0x2D || end + 1 >= text.length || !_isLetter(text.codeUnitAt(end + 1))) break;
      part = end + 1;
    }
    if (part > i) hyphened.add(text.substring(i, end).toLowerCase());
    if (end == text.length) whole.add(text.substring(part).toLowerCase());
    i = end;
  }

  for (final m in breaks) {
    var start = m.start, end = m.end;
    while (start > 0 && _isLetter(text.codeUnitAt(start - 1))) {
      start--;
    }
    while (end < text.length && _isLetter(text.codeUnitAt(end))) {
      end++;
    }
    if (start == m.start) continue;
    final first = text.substring(start, m.start).toLowerCase(), last = text.substring(m.end, end);
    // Without the end of a line it may be a dash, unless the text has the word elsewhere.
    if (!m[0]!.contains('\n') && !whole.contains('$first$last')) continue;
    final between = language == 'de' && const {'und', 'oder', 'bis'}.contains(last)
        ? '- '
        : !whole.contains('$first$last') &&
              (hyphened.contains('$first-$last') ||
                  language == 'fr' &&
                      whole.contains(first) &&
                      (const {'très', 'non'}.contains(first) || _pronouns.contains(last)))
        ? '-'
        : '';
    yield (start: m.start, end: m.end, between: between);
  }
}

/// Letters with their marks; the few signs among them do no harm here.
bool _isLetter(int c) =>
    c >= 0x61 && c <= 0x7A ||
    c >= 0x41 && c <= 0x5A ||
    c >= 0xC0 && c != 0xD7 && c != 0xF7 && (c < 0x2000 || c > 0x2BFF) && c != 0xFEFF;

final _lineBreak = RegExp(r'[-¬][ \t]*\r?\n[ \t]*(?=\p{Ll})', unicode: true);
const _pronouns = {
  'même', 'mêmes', 'je', 'tu', 'il', 'elle', 'nous', 'vous', 'ils', 'elles', 'moi', 'toi', //
  'lui', 'leur', 'là', 'ci',
};

/// Imports a text of the Bibliothek der Kirchenväter as its EPUB gives it: each
/// line is a paragraph, page numbers stand in the text (`S. 241Lausche`), and
/// the notes are at the end, their numbers right after a word (`Herzens2`).
///
/// Chapters are counted by their headings, since the numerals have misprints:
/// `4.2` is the second paragraph of chapter IV. Before the first it is `0.2`;
/// a text without such headings has its paragraphs numbered from 1.
ImportResult importBkv(String source, PackInfo info) {
  const end = '↩︎';
  final lines = [
    for (final line in source.replaceAll('\uFEFF', '').split('\n'))
      if (line.trim().isNotEmpty && !_bkvHead.hasMatch(line)) line.trim(),
  ];
  var first = lines.indexWhere((l) => l.endsWith(end));
  if (first < 0) first = lines.length;
  final notes = [for (final line in lines.skip(first)) line.replaceAll(end, '').trim()];
  var body = lines.take(first).toList();
  final placed = _placeNotes(body.join('\n'), notes);
  if (placed != null) {
    body = placed.split('\n');
  } else {
    body.addAll(notes);
  }

  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final chaptered = body.any(_bkvChapter.hasMatch);
  var chapter = 0, paragraph = 0;
  for (final line in body) {
    final heading = _bkvChapter.hasMatch(line);
    if (heading) {
      chapter++;
      paragraph = 0;
    }
    final text = StringBuffer();
    void add(String s) => text.write(text.isEmpty ? s.trimLeft() : s);
    final marks = <({int at, String type, Map<String, String> data})>[];
    var from = 0;
    for (final m in _bkvMarks.allMatches(line)) {
      add(line.substring(from, m.start));
      from = m.end;
      final note = m[1], page = m[2];
      marks.add((
        at: text.length,
        type: note == null ? 'page' : 'note',
        data: note == null ? {'n': page!} : {'n': note, 'text': notes[int.parse(note) - 1]},
      ));
    }
    add(line.substring(from));
    final last = heading ? 'head1' : '${++paragraph}';
    final at = addPassage(
      pack,
      chaptered ? '$chapter.$last' : last,
      '$text'.trimRight(),
      marks: [for (final m in marks) m.at],
    );
    for (final (i, m) in marks.indexed) {
      pack.annotations.add(Annotation(m.type, at[i], at[i], m.data));
    }
  }
  return result;
}

final _bkvHead = RegExp(
  r'^(?:Source: Bibliothek der Kirchenväter|Text converted from the BKV EPUB|'
  r'Titel Werk: |Titel Version: )',
);
final _bkvChapter = RegExp(r'^[IVXLC]+\.?\s+Kapitel\b', caseSensitive: false);

/// The place of a note, as [_placeNotes] writes it, and a page number before a word.
/// A reference such as "S. 24 f." is not a page marker.
final _bkvMarks = RegExp(
  '\u0001(\\d+)\u0001(?: (?=[.,;:!?)”]))?|'
  '\\bS\\. ?(\\d+)(?!\\s*f(?:f)?\\.)(?=\\s*(?:\\p{L}|[„»(\\[]))',
  unicode: true,
);

/// [body] with the numbers of the [notes] marked, if they count through the
/// whole text; null if they start anew in each chapter, where a number could
/// as well be part of the text.
String? _placeNotes(String body, List<String> notes) {
  Match? next(int n, int from) => RegExp(
    '(?:(?<=\\p{L}|[.,;:!?)“”»«\\]’‘])|^)$n(?!\\d)',
    unicode: true,
    multiLine: true,
  ).allMatches(body, from).firstOrNull;

  final out = StringBuffer();
  var from = 0, found = 0;
  for (var n = 1; n <= notes.length; n++) {
    final number = next(n, from), after = next(n + 1, from);
    // A number far away, or behind the one that follows it, is another; the
    // note keeps the place of the one before.
    if (number != null &&
        number.start - from < 6000 &&
        (after == null || number.start < after.start)) {
      out.write(body.substring(from, number.start));
      from = number.end;
      found++;
    }
    out.write('\u0001$n\u0001');
  }
  if (found * 10 < notes.length * 8) return null;
  out.write(body.substring(from));
  return '$out';
}
