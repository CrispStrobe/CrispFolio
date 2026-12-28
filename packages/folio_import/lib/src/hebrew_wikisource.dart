import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// The pages of a book in Wikimedia's dump of Hebrew Wikisource, in the order for reading.
///
/// The place of such a work is `digest;Name=row:number*pages|…`. The first page of `Genesis=72256:1*22` has the
/// row 72256 and the place `Genesis.1`; the next 21 follow it. A page without a number has only the name, or none if
/// it is the whole book.
class HebrewWikisourcePages {
  HebrewWikisourcePages(String place)
    : digest = place.split(';').first,
      pages = [
        for (final part in place.split(';').last.split('|'))
          if (_part.firstMatch(part) case final m?)
            for (var i = 0; i < int.parse(m[4] ?? '1'); i++)
              (
                row: int.parse(m[2]!) + i,
                place: [
                  if (m[1]!.isNotEmpty) m[1]!.replaceAll(' ', '-'),
                  if (m[3] case final n?) '${int.parse(n) + i}',
                ],
              ),
      ];

  static final _part = RegExp(r'^(.*)=(\d+)(?::(\d+))?(?:\*(\d+))?$');

  /// The SHA-256 of the titles and texts, each with a new line after it.
  final String digest;
  final List<({int row, List<String> place})> pages;

  /// Where to get them.
  late final List<Uri> addresses = wikisourceAddresses(pages.map((page) => page.row));

  /// Imports the pages from the [answers] to [addresses]: a passage for each paragraph.
  ImportResult read(List<String> answers, PackInfo info) {
    final texts = wikisourceTexts(answers);
    final all = StringBuffer();
    for (final page in pages) {
      final (:title, :text) = texts[page.row] ?? (title: '', text: '');
      all.write('$title\n$text\n');
    }
    if (sha256.convert(utf8.encode('$all')).toString() != digest) {
      throw FormatException('The text differs from the verified copy of ${info.title}');
    }
    final result = ImportResult(PackBuilder(info)), pack = result.pack;
    var above = const <String>[];
    for (final (:row, :place) in pages) {
      final (:title, :text) = texts[row]!;
      final [book, ...path] = title.split('/');
      final at = pack.tokenCount, heads = pack.annotations.length;
      for (final (i, paragraph) in _paragraphs(text, book, path, result).indexed) {
        final lost = _lost.allMatches(paragraph).length;
        if (lost > 0) result.warn('reference that the source lacks', lost);
        addPassage(pack, [...place, '${i + 1}'].join('.'), paragraph.replaceAll(_spaces, ' '));
      }
      if (pack.tokenCount == at) continue;
      // The headings that the page before had not. What it says of the book itself is its title.
      var same = 0;
      while (same < math.min(above.length, path.length) && above[same] == path[same]) {
        same++;
      }
      pack.annotations.insertAll(heads, [
        for (final heading in path.skip(same)) Annotation('head', at, at, {'text': heading.trim()}),
      ]);
      above = path;
    }
    return result;
  }
}

/// Where to get the pages with these [rows] of the dump, at most a hundred with each request.
List<Uri> wikisourceAddresses(Iterable<int> rows) {
  final runs = <(int, int)>[];
  for (final row in {...rows}.toList()..sort()) {
    if (runs.lastOrNull case (final first, final last) when row - last <= 20 && row - first < 100) {
      runs.last = (first, row);
    } else {
      runs.add((row, row));
    }
  }
  return [
    for (final (first, last) in runs)
      Uri.https('datasets-server.huggingface.co', '/rows', {
        'dataset': 'wikimedia/wikisource',
        'config': '20231201.he',
        'split': 'train',
        'offset': '$first',
        'length': '${last - first + 1}',
      }).replace(fragment: 'hebrew-wikisource-$first-$last.json'),
  ];
}

/// The pages in the [answers] by their rows.
Map<int, ({String title, String text})> wikisourceTexts(Iterable<String> answers) => {
  for (final answer in answers)
    if (jsonDecode(answer) case {'rows': final List<Object?> rows})
      for (final row in rows)
        if (row case {
          'row_idx': final int index,
          'row': {'title': final String title, 'text': final String text},
        })
          index: (title: title, text: text),
};

/// The paragraphs of a page, without its own name and what Wikisource has below the text.
List<String> _paragraphs(String text, String book, List<String> path, ImportResult result) {
  var lines = [
    for (final line in text.replaceAll(_markup, '').split('\n'))
      if (line.trim() case final line when line.isNotEmpty) line,
  ];
  if (lines.indexWhere((line) => line == 'תוכן הספר' || line == 'תוכן עניינים') case final at
      when at >= 0) {
    result.warn('line of a table of contents left out', lines.length - at);
    lines = lines.sublist(0, at);
  }
  String letters(String s) => s.replaceAll(RegExp('[^א-ת]'), '');
  final last = path.isEmpty ? '' : letters(path.last);
  final names = {letters(book), letters(path.join()), last, 'סימן$last', 'פרק$last'};
  while (lines.isNotEmpty && (lines.first == '../' || names.contains(letters(lines.first)))) {
    lines.removeAt(0);
  }
  bool isBelow(String line) =>
      _below.contains(line) || line.startsWith('$book/') || line.startsWith('$book על ');
  var kept = lines.length;
  while (kept > 0 && (lines[kept - 1] == book || isBelow(lines[kept - 1]))) {
    kept--;
  }
  final out = <String>[];
  for (final line in lines.take(kept)) {
    if (line == book || _link.hasMatch(line)) {
      result.warn('category left out');
    } else if (!wordPattern.hasMatch(line) || line == 'Add Hebrew for Paragraph') {
      result.warn('part without words left out');
    } else {
      out.add(line);
    }
  }
  if (kept < lines.length) result.warn('category left out', lines.length - kept);
  return out;
}

/// The names of categories, and headings of lists that the dump lacks, if they are the last lines of a page.
final _below = {
  ...'הערות|הערות שוליים|מראי מקומות|טקסטים מנוקדים|תניא|קבלה|הקדמות|מחלוקות ביהדות'.split('|'),
  ...'האר"י|כיבוד אב ואם|אבלות|קדיש|ארץ ישראל|קבורה|נכרי|ברכות הראיה|ברכות|עבודת אלילים|כישוף|שכירות'
      .split('|'),
  ...'עדויות|שחיטה|מס|דיני תערובות|מאכלות אסורות|חלומות|נישואין|בגדים|נדרים|ברית מילה|סת"ם'.split(
    '|',
  ),
  ...'ספר תורה|רופאים|שבועה|י"ג מידות של רחמים|עשר ספירות|מידת החסד|ספירות הנצח וההוד'.split('|'),
  for (final one in 'הכתר|החכמה|הבינה|החסד|הגבורה|התפארת|היסוד|המלכות'.split('|')) 'ספירת $one',
};
final _link = RegExp(r'^/.*/$');
final _markup = RegExp(r'<[a-zA-Z/][^>\n]*>|[\u200e\u200f\u202a-\u202e\ufeff]');
final _spaces = RegExp(r'\s+');

/// Where Wikisource has a template, such as the page of the Talmud, the dump has only the blanks around it.
final _lost = RegExp(r'\S  \S|\S [:.,)]|\( ?\)');
