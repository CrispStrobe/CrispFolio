import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'talmud_lines.dart';
import 'tokenise.dart';

/// Imports a text of the Sefaria library from its JSON file. The Mishnah has
/// chapters and paragraphs, `1.4`; the Babylonian Talmud has pages with two
/// sides and lines, `2a.3`; the Jerusalem Talmud has chapters, halakhot and
/// parts, `1.1.3`. The comments on a line of the Babylonian Talmud are the lines
/// of one passage with its number.
ImportResult importSefaria(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  _import(source, result, const []);
  return result;
}

/// A commentary on [talmud], a tractate of the Babylonian Talmud, that only says the page of each
/// comment. Finds the lines, so that it has the same places as those that [importSefaria] reads.
ImportResult importTalmudCommentary(String source, String talmud, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  List<Object?> pages(Object? json) => switch (json) {
    {'text': final List<Object?> pages} => pages,
    _ => throw const FormatException('No pages of the Talmud'),
  };
  final tractate = TalmudLines([
    for (final page in pages(jsonDecode(talmud)))
      [
        if (page is List)
          for (final line in page) line is String ? line : '',
      ],
  ]);
  final json = jsonDecode(source) as Map<String, Object?>;
  final placed = <Object?>[];
  for (final (p, page) in pages(json).indexed) {
    final comments = [
      for (final comment in _strings(page))
        // What is left out is counted here, and what is in the others when they are read.
        if (wordPattern.hasMatch(_plain(comment)) || _wordsOf(comment, result) != null) comment,
    ];
    final lines = <List<String>>[];
    for (final (i, (:line, :found)) in tractate.of(p, comments).indexed) {
      if (!found) result.warn('comment whose line was not found put after the one before');
      while (lines.length <= line) {
        lines.add([]);
      }
      lines[line].add(comments[i]);
    }
    placed.add(lines);
  }
  _read({...json, 'text': placed}, result, const []);
  return result;
}

/// The Mishnah in one text, `Berakhot.1.4`, from a JSON file for each tractate, or
/// another work with a file for each part.
ImportResult importMishnah(Map<String, String> tractates, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  tractates.forEach((name, source) => _import(source, result, [name.replaceAll(' ', '-')]));
  return result;
}

/// A commentary on the Bible, or a translation, with one passage for each verse,
/// `GEN.1.1`, from JSON files. The keys of [books] are codes, or empty for a file
/// that has several books. Each comment begins a line. Introductions come where
/// they stand, as passages of chapter 0, `GEN.0.1`, with their names above.
/// Footnotes go to the words that they follow.
ImportResult importVerseCommentary(Map<String, String> books, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final introduced = <String, int>{};
  var book = 'GEN';
  bool add(String ref, Object? comments) {
    final notes = <({String n, String text})>[];
    final plain = [
      for (final comment in _strings(comments))
        if (_plain(
              comment.replaceAllMapped(_footnote, (m) {
                notes.add((n: _plain(m[1]!), text: _plain(m[2]!)));
                return noteMark;
              }),
            )
            case final text when wordPattern.hasMatch(text) || text.contains(noteMark))
          // The space before the number of a note, if there is one after it.
          text.replaceAll(RegExp(' +(?=$noteMark+(?: |\$))'), ''),
    ];
    if (plain.isEmpty) return false;
    addNoted(result.pack, ref, plain.join('\n'), notes);
    return true;
  }

  void part(String name, Object? text) {
    // An introduction can have parts, too, which are no chapters.
    if (name.isEmpty && text is List) {
      for (final (c, chapter) in text.indexed) {
        for (final (v, verse) in (chapter is List ? chapter : [chapter]).indexed) {
          add('$book.${c + 1}.${v + 1}', verse);
        }
      }
      return;
    }
    final at = result.pack.tokenCount;
    for (final paragraph in _strings(text)) {
      final n = (introduced[book] ?? 0) + 1;
      if (add('$book.0.$n', paragraph)) introduced[book] = n;
    }
    if (name.isNotEmpty && result.pack.tokenCount > at) {
      result.pack.annotations.add(Annotation('head', at, at, {'text': name}));
    }
  }

  books.forEach((code, source) {
    if (code.isNotEmpty) book = code;
    switch ((jsonDecode(source) as Map<String, Object?>)['text']) {
      case final Map<Object?, Object?> parts:
        parts.forEach((name, text) {
          book = _torah['$name'] ?? book;
          part(_torah.containsKey('$name') ? '' : '$name', text);
        });
      case final text:
        part('', text);
    }
  });
  return result;
}

const _torah = {
  'Genesis': 'GEN', 'Exodus': 'EXO', 'Leviticus': 'LEV', 'Numbers': 'NUM', 'Deuteronomy': 'DEU', //
  'Bereshit': 'GEN', 'Shemot': 'EXO', 'Vayikra': 'LEV', 'Bamidbar': 'NUM', 'Devarim': 'DEU',
};

Iterable<String> _strings(Object? node) sync* {
  if (node is String) yield node;
  if (node is Map) node = node.values.toList();
  if (node is List) {
    for (final part in node) {
      yield* _strings(part);
    }
  }
}

/// The words of a part, or nothing if it has none.
String? _wordsOf(String text, ImportResult result) {
  if (text.contains('<img')) result.warn('picture left out');
  final plain = _plain(text);
  if (wordPattern.hasMatch(plain)) return plain;
  if (plain.isNotEmpty) result.warn('part without words left out');
  return null;
}

void _import(String source, ImportResult result, List<String> above) =>
    _read(jsonDecode(source) as Map<String, Object?>, result, above);

void _read(Map<String, Object?> json, ImportResult result, List<String> above) {
  final leaves = (json['sectionNames'] as List<Object?>?)?.firstOrNull == 'Daf';

  void walk(Object? node, List<String> place) {
    switch (node) {
      case final List<Object?> comments when leaves && place.length == 2:
        final lines = [for (final comment in _strings(comments)) ?_wordsOf(comment, result)];
        if (lines.isNotEmpty) {
          addPassage(result.pack, [...above, ...place].join('.'), lines.join('\n'));
        }
      case final Map<Object?, Object?> sections:
        for (final entry in sections.entries) {
          final name = '${entry.key ?? ''}'.trim();
          walk(entry.value, [...place, if (name.isNotEmpty) name]);
        }
      case final List<Object?> parts:
        for (final (i, part) in parts.indexed) {
          // Two sides to each leaf, and the first text is on leaf 2.
          final name = leaves && place.isEmpty
              ? '${i ~/ 2 + 1}${i.isEven ? 'a' : 'b'}'
              : '${i + 1}';
          walk(part, [...place, name]);
        }
      case final String text:
        if (_wordsOf(text, result) case final words?) {
          addPassage(result.pack, [...above, ...place].join('.'), words);
        }
      case null || false:
        break;
      default:
        result.warn('part that is not text left out');
    }
  }

  walk(json['text'], const []);
}

final _footnote = RegExp(
  r'<sup class="footnote-marker">(.*?)</sup>\s*<i class="footnote">(.*?)</i>',
  dotAll: true,
);

/// The text without its marks. Footnotes, the pages of other prints and the
/// small letters that count the sentences go too.
String _plain(String text) => text
    .replaceAll(RegExp(r'<sup\b[^>]*>.*?</sup>|<i class="footnote">.*?</i>', dotAll: true), '')
    .replaceAll(RegExp(r'<small>[\u05d0-\u05ea]{1,3}</small>'), ' ')
    .replaceAll(RegExp(r'<br\s*/?>'), ' ')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll(RegExp(r'&nbsp;|&thinsp;'), ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
