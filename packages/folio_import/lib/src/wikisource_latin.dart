import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// The paragraphs, or verses, of a page of Latin Wikisource and whether each is a heading, without what Wikisource has
/// around the text. [poems] have numbers of verses in the margin, which are left out.
List<(String, bool)> latinParagraphs(String text, String title, bool poems, ImportResult result) {
  final book = title.split('/').first;
  text = text.replaceAll(_tags, '').replaceAll('\u00ad', '');
  for (final note in _notes) {
    text = text.replaceFirstMapped(note, (m) {
      result.warn('remark of today left out');
      return '\n';
    });
  }
  if (_pageMarks[book] case final mark?) {
    final count = mark.allMatches(text).length;
    if (count > 0) result.warn('number of a printed page left out', count);
    text = text.replaceAll(mark, ' ');
  }
  if (_brokenLines.contains(book)) {
    text = text
        .replaceAll(_wordOverLines, '')
        .replaceAllMapped(_brokenLine, (m) => ' ')
        .replaceAll(_beforeHeading, '\n');
  }
  var lines = [
    for (final line in text.split('\n'))
      if (line.trim() case final line when line.isNotEmpty) line,
  ];
  // Links to the same work in other languages, and categories, or their names in the first line.
  var kept = lines.length;
  while (kept > 0 && (_elsewhere.hasMatch(lines[kept - 1]) || _isCategory(lines[kept - 1]))) {
    kept--;
  }
  var from = 0;
  while (from < kept && _isCategory(lines[from])) {
    from++;
  }
  if (from + lines.length - kept case final count when count > 0) {
    result.warn('category or link to another language left out', count);
  }
  lines = lines.sublist(from, kept);
  // A list of the other pages.
  final list = lines.takeWhile(_book.hasMatch).length;
  if (list > 4) {
    result.warn('line of a table of contents left out', list);
    lines = lines.sublist(list);
  }
  if (lines.isNotEmpty && title.endsWith('/${lines.first}')) lines.removeAt(0);
  final out = <(String, bool)>[];
  for (var line in lines) {
    if (_pageName.hasMatch(line)) {
      result.warn('line of a table of contents left out');
      continue;
    }
    if (poems) {
      final verse = line.replaceFirst(_verseNumber, '');
      if (verse.length < line.length) result.warn('number of a verse left out');
      if (verse.isEmpty) continue;
      line = verse;
    }
    line = line.replaceAll(_equals, '').trim();
    if (wordPattern.hasMatch(line)) {
      out.add((
        line,
        _isHeading(line) ||
            !poems && _numbered.hasMatch(line) ||
            book == 'Historia Scholastica' && _chapter.hasMatch(line),
      ));
    } else {
      result.warn('part without words left out');
    }
  }
  return out;
}

/// What Wikisource's pages have besides the text. Additions of editors, such as `<et>`, look much the same.
final _tags = RegExp(r'<[/(]?(?:center|div|poem|span|br|p|small|big|i|b|u|ref|sup|sub)\b[^>\n]*>');

final _notes = [
  RegExp(r"^\s*From Baur's edition\.\n"),
  RegExp(r'^\s*Fons praefationis et editionis:[\s\S]*?\(pp\. [^)]*\)\s*\n'),
  // Of the manuscripts and editions, or that the note is not of the book.
  RegExp(r'\n(?:Notae|Nota) *\n[\s\S]{0,400}$'),
];

/// The marks of the pages, or leaves, of the printed editions or manuscripts that these came from.
final _pageMarks = {
  'De sphaera': RegExp(r'/\d+/'),
  'De motu supercaelestium': RegExp(r'/\d+/'),
  'Regulae ad directionem ingenii': RegExp(r'\|'),
  'Historia Septem Sapientium': RegExp(r'\|'),
  'Historia Scholastica': RegExp(r'\[Col\. ?\d+[A-D]\]'),
  'Chrysis': RegExp(r'\[Page \d+\]'),
  'De studiis et litteris': RegExp(r'\[?A\d+[rv]\]'),
  'Informatio super statu provincie Marchie Anconitane': RegExp(r'\[\d+[rv]\]'),
  'Banderia Prutenorum': RegExp(r'/Tęsinys[^/\n]*/\.?'),
  'Mare liberum': RegExp(r'\[\d+\]'),
};

/// Here the lines are those of a print; an empty line is between the paragraphs.
const _brokenLines = {
  'Summa logicae',
  'De nominum analogia',
  'De sphaera',
  'De motu supercaelestium',
};
final _wordOverLines = RegExp(r'(?<=\p{Ll})- *\n(?=\p{Ll})', unicode: true);
final _brokenLine = RegExp(r'(?<=\S)[ \t]*\n(?=[ \t]*\S)');
final _beforeHeading = RegExp(r'\n{2,}');

final _elsewhere = RegExp(r'^[a-z]{2,3}:\S.*$');
bool _isCategory(String line) => _categories.contains(line) || _century.hasMatch(line);
const _categories = {'Philosophia', 'Theologia', 'Carmina', 'Polonia', 'Textus', ..._emptyNotes};
const _emptyNotes = {'Annotationes.', 'Annotamenta'};
final _century = RegExp(r'^Saeculi \w+(?: \w+)? opera$');
final _book = RegExp(r'^Liber \p{Ll}+(?: \p{Ll}+)?$', unicode: true);
final _verseNumber = RegExp(r'(?:^|\s+)\d*[05]$');
final _equals = RegExp('=+');
final _pageName = RegExp(r'^Historia Scholastica(?: //.*)?$');

/// `XII. De captione Acconis`, and the names of the chapters of Peter Comestor.
final _numbered = RegExp(r'^[IVXLC]+\. \S.{2,110}$');
final _chapter = RegExp(r'^(?:De|Quod|Quare|Item de|Quomodo) .{3,130}\.$');

bool _isHeading(String line) {
  if (_heading.hasMatch(line)) return true;
  final letters = line.replaceAll(RegExp(r'[^\p{L} ]', unicode: true), '').trim();
  return letters.length > 6 &&
      line.length < 160 &&
      (letters.contains(' ') || !line.endsWith('.')) &&
      letters == letters.toUpperCase();
}

const _ordinal =
    r'(?:prim|secund|terti|quart|quint|sext|septim|octav|non|decim|undecim|duodecim|vicesim|tricesim)(?:us|um|a)';
final _heading = RegExp(
  '^(?:(?:[\\[<]?(?:liber|caput|cap\\.|capitulum|pars|tractatus|problema|regula|propositio|actus|scaena|scena|ecloga|elegia)\\s+'
  '(?:\\d+|[ivxlc]+|$_ordinal)\\b.{0,130}|(?:prologus|prooemium|prohemium|praefatio|prefatio|dedicatio|epilogus|appendix)\\b.{0,60})'
  r'(?<![,;])|[IVXLC]+\.?|\d{1,3}\.?|§ ?\d+|Ad v\. \d+)$',
  caseSensitive: false,
);
