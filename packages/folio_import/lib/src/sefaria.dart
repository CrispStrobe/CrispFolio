import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports a text of the Sefaria library from its JSON file. The Mishnah has
/// chapters and paragraphs, `1.4`; the Babylonian Talmud has pages with two
/// sides and lines, `2a.3`; the Jerusalem Talmud has chapters, halakhot and
/// parts, `1.1.3`.
ImportResult importSefaria(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  _import(source, result, const []);
  return result;
}

/// The Mishnah in one text, `Berakhot.1.4`, from a JSON file for each tractate.
ImportResult importMishnah(Map<String, String> tractates, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  tractates.forEach((name, source) => _import(source, result, [name.replaceAll(' ', '-')]));
  return result;
}

/// A commentary on the Bible with one passage for each verse, `GEN.1.1`, from a
/// JSON file for each [books], whose keys are codes. Each comment begins a line.
ImportResult importVerseCommentary(Map<String, String> books, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  books.forEach((code, source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    for (final (c, chapter as List) in (json['text']! as List).indexed) {
      for (final (v, verse as List) in chapter.indexed) {
        final comments = [
          for (final comment in verse.cast<String>())
            if (_plain(comment) case final plain when wordPattern.hasMatch(plain)) plain,
        ];
        if (comments.isEmpty) continue;
        addPassage(result.pack, '$code.${c + 1}.${v + 1}', comments.join('\n'));
      }
    }
  });
  return result;
}

void _import(String source, ImportResult result, List<String> above) {
  final json = jsonDecode(source) as Map<String, Object?>;
  final leaves = (json['sectionNames'] as List<Object?>?)?.firstOrNull == 'Daf';
  void walk(Object? node, List<String> place) {
    switch (node) {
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
        final plain = _plain(text);
        if (!wordPattern.hasMatch(plain)) {
          if (plain.isNotEmpty) result.warn('part without words left out');
          return;
        }
        addPassage(result.pack, [...above, ...place].join('.'), plain);
      case null || false:
        break;
      default:
        result.warn('part that is not text left out');
    }
  }

  walk(json['text'], const []);
}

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
