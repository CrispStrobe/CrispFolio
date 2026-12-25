import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';
import 'tustep.dart' show importPlain;

/// Lines and blocks that Archive.org and Google put around digitised books.
/// They are removed from the reading text; the raw file keeps them.
final _ocrNoise = [
  RegExp(
    r'^(?:This is a (?:reproduction|digital copy) of a (?:library )?book|Dies ist eine digitale Kopie|'
    r'Google books|Google$|https?://books\.google\.com/?$|À propos de ce livre|'
    r'Ceci est une copie numérique|Google est fier|Usage guidelines|Google is proud|'
    r'Nutzungsrichtlinien|Digitized by Google|Digitized by the Internet Archive|'
    r'https?://(?:www\.)?archive\.org/details/|Original from )',
    caseSensitive: false,
  ),
  RegExp(
    r'^Google\b.*\b(?:digitized|books\.google\.com|part of an ongoing effort)',
    caseSensitive: false,
  ),
  RegExp(r'^Digitized by\b.*\b(?:Internet Archive|Google)\b', caseSensitive: false),
  RegExp(r'^Generated on\b', caseSensitive: false),
];

/// Imports an OCR transcription of an old book. Blank-line paragraphs become
/// passages, as with [importPlain], after removing the boilerplate that
/// digitisation projects put before and after the text. The printed OCR text
/// itself is not corrected.
ImportResult importOcr(String source, PackInfo info) {
  final blocks = <String>[];
  final split = source
      .replaceAll('\uFEFF', '')
      .replaceAll(RegExp(r'^[ \t]*\$\d+=[^\r\n]*$', multiLine: true), '\n\n');
  for (final block in split.split(RegExp(r'(?:\r?\n[ \t]*){2,}'))) {
    final text = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || _ocrNoise.any((re) => re.hasMatch(text))) continue;
    blocks.add(text);
  }
  return importPlain(blocks.join('\n\n'), info);
}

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
    final marks = <({int at, String type, Map<String, String> data})>[];
    var from = 0;
    for (final m in _bkvMarks.allMatches(line)) {
      text.write(line.substring(from, m.start));
      from = m.end;
      final note = m[1], page = m[2];
      marks.add((
        at: text.length,
        type: note == null ? 'page' : 'note',
        data: note == null ? {'n': page!} : {'n': note, 'text': notes[int.parse(note) - 1]},
      ));
    }
    text.write(line.substring(from));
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
final _bkvChapter = RegExp(r'^[IVXLC]+\.? KAPITEL\b');

/// The place of a note, as [_placeNotes] writes it, and a page number before a word.
final _bkvMarks = RegExp(
  '\u0001(\\d+)\u0001(?: (?=[.,;:!?)”]))?|\\bS\\. ?(\\d+)(?=\\p{L}|[„»(\\[])',
  unicode: true,
);

/// [body] with the numbers of the [notes] marked, if they count through the
/// whole text; null if they start anew in each chapter, where a number could
/// as well be part of the text.
String? _placeNotes(String body, List<String> notes) {
  final out = StringBuffer();
  var from = 0, found = 0;
  for (var n = 1; n <= notes.length; n++) {
    final number = RegExp(
      '(?:(?<=\\p{L}|[.,;:!?)“”»«\\]’‘])|^)$n(?!\\d)',
      unicode: true,
      multiLine: true,
    ).allMatches(body, from).firstOrNull;
    // A number far away is another; the note keeps the place of the one before.
    if (number != null && number.start - from < 6000) {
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
