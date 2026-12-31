import 'dart:convert';
import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';

import 'glosses.dart';
import 'report.dart';
import 'talmud_lines.dart';
import 'tokenise.dart';

/// Imports a text of the Sefaria library from its JSON file. The Mishnah has
/// chapters and paragraphs, `1.4`; the Babylonian Talmud has pages with two
/// sides and lines, `2a.3`; the Jerusalem Talmud has chapters, halakhot and
/// parts, `1.1.3`. The comments on a line of the Babylonian Talmud are the lines
/// of one passage with its number. Parts with names have their Hebrew headings, and
/// footnotes go to the words that they follow. If these are [comments] on places with so many
/// numbers, those on one place are the lines of its passage.
ImportResult importSefaria(String source, PackInfo info, {int? comments}) {
  final result = ImportResult(PackBuilder(info));
  _import(source, result, const [], comments: comments);
  return result;
}

/// A commentary on [text], a part of the Shulchan Arukh or the Tur that has the number of each comment as a
/// mark with the [name] of the commentary. Comment 3 on chapter 1 has the place `1.2.3` if its mark
/// is in section 2, and `1.0.3` if it has none and those around it do not tell the section.
ImportResult importMarkedCommentary(String source, String text, String name, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final json = jsonDecode(text) as Map<String, Object?>;
  _read(
    jsonDecode(source) as Map<String, Object?>,
    result,
    const [],
    sections: _Marks(json['text'], name, result).of,
  );
  return result;
}

/// Glosses on [text], a part of the Shulchan Arukh, and on its commentaries, which say at their beginning what
/// they explain. They have places as in [importMarkedCommentary]. If they are on one commentary, [on] is its name.
ImportResult importGlosses(String source, String text, PackInfo info, {String? on}) {
  final result = ImportResult(PackBuilder(info));
  final json = jsonDecode(source) as Map<String, Object?>;
  final chapters = _codeChapters((jsonDecode(text) as Map<String, Object?>)['text']);
  final numbers = {for (final (i, path) in chapters.keys.indexed) path: i};
  final glosses = Glosses([...chapters.values], on: on);
  final sections = <String, List<int>>{};
  void walk(Object? node, List<String> path) {
    switch (node) {
      case final Map<Object?, Object?> parts:
        for (final MapEntry(:key, :value) in parts.entries) {
          final name = '${key ?? ''}'.trim();
          walk(value, [...path, if (name.isNotEmpty) name]);
        }
      case final List<Object?> comments when numbers[path.join('.')] != null:
        sections[path.join('.')] = [
          for (final place in glosses.of(numbers[path.join('.')]!, [
            for (final comment in comments) _strings(comment).join('\n'),
          ]))
            place?.section ?? 0,
        ];
      case final List<Object?> chapters:
        for (final (i, chapter) in chapters.indexed) {
          walk(chapter, [...path, '${i + 1}']);
        }
    }
  }

  walk(json['text'], const []);
  _read(
    json,
    result,
    const [],
    sections: (place) {
      for (var chapter = place.length - 1; chapter > 0; chapter--) {
        if (sections[place.take(chapter).join('.')] case final of?) {
          final section = of[int.parse(place[chapter]) - 1];
          if (section == 0) result.warn('comment that does not tell its place in the text');
          return [...place.take(chapter), '$section', ...place.skip(chapter)];
        }
      }
      return place;
    },
  );
  return result;
}

/// The chapters of a code by their places, such as `Seder HaGet` or `12`.
Map<String, CodeChapter> _codeChapters(Object? text) {
  final chapters = <String, CodeChapter>{};
  void walk(Object? node, List<String> path) {
    switch (node) {
      case final Map<Object?, Object?> parts:
        for (final MapEntry(:key, :value) in parts.entries) {
          final name = '${key ?? ''}'.trim();
          walk(value, [...path, if (name.isNotEmpty) name]);
        }
      case final List<Object?> sections when sections.any((s) => s is String):
        final notes = <String, Map<int, int>>{};
        for (final (i, section) in sections.indexed) {
          for (final m in _mark.allMatches(section is String ? section : '')) {
            final number =
                int.tryParse(_order.firstMatch(m[2]!)?[1] ?? '') ??
                _value(_label.firstMatch(m[2]!)?[1] ?? '');
            if (number != null) (notes[m[1]!] ??= {}).putIfAbsent(number, () => i + 1);
          }
        }
        chapters[path.join('.')] = CodeChapter([
          for (final section in sections) section is String ? section : '',
        ], notes);
      case final List<Object?> parts:
        for (final (i, chapter) in parts.indexed) {
          walk(chapter, [...path, '${i + 1}']);
        }
    }
  }

  walk(text, const []);
  return chapters;
}

// Some lack the first quotation mark.
final _mark = RegExp('<i [^>]*data-commentator="?([^"]*)"([^>]*)>');
final _order = RegExp(r'data-order="(\d+)(?:\.\d+)?"'), _label = RegExp('data-label="([^"]*)"');

int? _value(String letters) {
  const values = {
    'א': 1, 'ב': 2, 'ג': 3, 'ד': 4, 'ה': 5, 'ו': 6, 'ז': 7, 'ח': 8, 'ט': 9, 'י': 10, 'כ': 20, //
    'ל': 30, 'מ': 40, 'נ': 50, 'ס': 60, 'ע': 70, 'פ': 80, 'צ': 90, 'ק': 100, 'ר': 200, 'ש': 300,
    'ת': 400,
  };
  final sum = letters.split('').fold(0, (sum, c) => sum + (values[c] ?? 0));
  return sum == 0 ? null : sum;
}

/// Where the marks of one commentary stand in the text that it explains.
class _Marks {
  _Marks(Object? text, String name, this._result)
    : _chapters = {
        for (final MapEntry(:key, value: chapter) in _codeChapters(text).entries)
          key: (sections: chapter.sections.length, of: chapter.notes[name] ?? const {}),
      };

  final ImportResult _result;
  final Map<String, ({int sections, Map<int, int> of})> _chapters;

  /// [place] with the section after the chapter.
  List<String> of(List<String> place) {
    var chapter = place.length - 1;
    while (chapter > 0 && !_chapters.containsKey(place.take(chapter).join('.'))) {
      chapter--;
    }
    if (chapter < 1) return place;
    final marks = _chapters[place.take(chapter).join('.')]!, number = int.tryParse(place[chapter]);
    if (number == null) return place;
    var section = marks.of[number] ?? (marks.sections == 1 ? 1 : 0);
    if (section == 0) {
      final before = marks.of.keys.where((n) => n < number),
          after = marks.of.keys.where((n) => n > number);
      final around = {
        if (before.isNotEmpty) marks.of[before.reduce(math.max)]!,
        if (after.isNotEmpty) marks.of[after.reduce(math.min)]!,
      };
      if (before.isNotEmpty && after.isNotEmpty && around.length == 1) section = around.single;
    }
    if (section == 0) _result.warn('comment without a mark in the text that it explains');
    return [...place.take(chapter), '$section', ...place.skip(chapter)];
  }
}

/// A commentary on [talmud], a tractate of the Babylonian Talmud, that only says the page of each
/// comment. Finds the lines, so that it has the same places as those that [importSefaria] reads.
///
/// [beside] has the files of Rashi and others, if it explains those, too.
ImportResult importTalmudCommentary(
  String source,
  String talmud,
  PackInfo info, {
  Map<Beside, String> beside = const {},
}) {
  final result = ImportResult(PackBuilder(info));
  List<Object?> pages(Object? json) => switch (json) {
    {'text': final List<Object?> pages} => pages,
    _ => throw const FormatException('No pages of the Talmud'),
  };
  final tractate = TalmudLines(
    [
      for (final page in pages(jsonDecode(talmud)))
        [
          if (page is List)
            for (final line in page) line is String ? line : '',
        ],
    ],
    beside: {
      for (final MapEntry(:key, :value) in beside.entries)
        key: [
          for (final page in pages(jsonDecode(value)))
            [
              if (page is List)
                for (final line in page) _strings(line).toList(),
            ],
        ],
    },
  );
  List<Object?> placed(List<Object?> commentary) => [
    for (final (p, page) in commentary.indexed)
      () {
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
        return lines;
      }(),
  ];
  final json = jsonDecode(source) as Map<String, Object?>;
  _read(
    {
      ...json,
      'sectionNames': const ['Daf', 'Line'],
      // A second series of comments is a part with a name.
      'text': switch (json['text']) {
        final Map<String, Object?> series => {
          for (final name in series.keys) name: placed(pages({'text': series[name]})),
        },
        _ => placed(pages(json)),
      },
    },
    result,
    const [],
  );
  return result;
}

/// The Mishnah in one text, `Berakhot.1.4`, from a JSON file for each tractate, or
/// another work with a file for each part, with [comments] as in [importSefaria].
ImportResult importMishnah(Map<String, String> tractates, PackInfo info, {int? comments}) {
  final result = ImportResult(PackBuilder(info));
  tractates.forEach(
    (name, source) =>
        _import(source, result, [name.replaceAll(' ', '-')], comments: comments, headed: true),
  );
  return result;
}

/// A commentary on [code], a treatise of the Mishneh Torah in a file of Sefaria, as such a file: chapters with the
/// comments on each halakhah. [page] has it from Wikisource, a paragraph for each comment, which begins with the
/// words that it explains. The import finds the halakhah by these. A comment whose words are not found goes with
/// the one before it, or with the first that is found in its chapter.
String commentsByWords(String page, String code, ImportResult result) {
  final chapters = [
    for (final chapter in (jsonDecode(code) as Map<String, Object?>)['text']! as List<Object?>)
      [
        if (chapter is List)
          for (final section in chapter) _strings(section).join(' ').replaceAll(_tag, ' '),
      ],
  ];
  final lines = TalmudLines(chapters);
  final comments = <int, List<({int? at, String text})>>{};
  var chapter = 0;
  int? heading;
  final paragraphs = [
    for (final line in page.split('\n'))
      if (line.trim() case final text when text.isNotEmpty) text,
  ];
  for (final (i, text) in paragraphs.indexed) {
    if (_headed.firstMatch(text) case final m?) {
      final digits = m[2] ?? m[3]!;
      final number = int.tryParse(digits) ?? _value(digits)!;
      if (m[1] == 'פרק') {
        (chapter, heading) = (number, null);
      } else {
        heading = number;
      }
    } else if (i > 0 && i == paragraphs.length - 1 && _category.hasMatch(text)) {
      // The name of its category at Wikisource.
      result.warn('category left out');
    } else {
      final lost = _lost.allMatches(text).length;
      if (lost > 0) result.warn('reference that the source lacks', lost);
      if (_numbered.firstMatch(text) case final m?) heading = _value(m[1]!);
      (comments[chapter] ??= []).add((at: heading, text: text));
    }
  }
  return jsonEncode({
    'text': [
      for (var c = 1; c <= comments.keys.fold(chapters.length, math.max); c++)
        if (comments[c] case final here?)
          () {
            final count = c <= chapters.length ? chapters[c - 1].length : 0;
            final found = count == 0
                ? List<int?>.filled(here.length, null)
                : lines.between(
                    c - 1,
                    [for (final comment in here) comment.text.replaceFirst(_said, '')],
                    0,
                    count - 1,
                  );
            var at = found.nonNulls.firstOrNull ?? 0;
            final sections = <int, List<String>>{};
            for (final (i, comment) in here.indexed) {
              at = comment.at == null ? found[i] ?? at : comment.at! - 1;
              (sections[at] ??= []).add(comment.text);
            }
            return [
              for (var s = 0; s <= sections.keys.reduce(math.max); s++)
                sections[s] ?? const <String>[],
            ];
          }()
        else
          const <Object?>[],
    ],
  });
}

final _category = RegExp('^[א-ת"]+(?: [א-ת"]+){0,4}\$');
final _tag = RegExp('<[^>]*>');
final _headed = RegExp(
  '^"?(?:(פרק|הלכה) +([א-ת"\']{1,4}?|\\d+)(?: *- *[א-ת"\']{1,4})?|הלכות +([א-ת"\']{1,4}?) *- *[א-ת"\']{1,4})[:.]?\$',
);

/// The number of a halakhah before the first of its comments, `ב'- `.
final _numbered = RegExp("^([א-ת]{1,2})'- ");

/// "What our master wrote" before the words of Maimonides.
final _said = RegExp(
  '^(?:ו?מ"ש|ומה שכתב|ו?כתב|וכן מ"ש|זה שכתב|וז"ל)[ :.]+(?:רבינו |הרמב"ם |עוד |ז"ל )?',
);

/// Where Wikisource has a template, such as the page of the Talmud, the dump has only the blanks around it.
final _lost = RegExp(r'\S  \S|\S [:.,)]|\( ?\)');

/// A file of Sefaria with [sections] of its text added, where it has none. If they are all sections of a chapter,
/// and the file has fewer, they replace that, since the numbers there are wrong.
String withSections(String source, Iterable<({int chapter, int section, String text})> sections) {
  final json = jsonDecode(source) as Map<String, Object?>;
  final text = [...json['text']! as List<Object?>];
  final chapters = <int, Map<int, String>>{};
  for (final (:chapter, :section, text: words) in sections) {
    (chapters[chapter] ??= {})[section] = words;
  }
  for (final MapEntry(key: chapter, value: added) in chapters.entries) {
    while (text.length < chapter) {
      text.add(const <Object?>[]);
    }
    final had = switch (text[chapter - 1]) {
      final List<Object?> sections => sections,
      _ => const <Object?>[],
    };
    final whole = had.length < added.length && added.length == added.keys.reduce(math.max);
    text[chapter - 1] = [
      for (var i = 1; i <= math.max(had.length, added.keys.reduce(math.max)); i++)
        switch (had.elementAtOrNull(i - 1)) {
          final section? when !whole && section.toString().trim().isNotEmpty => section,
          _ => added[i] ?? '',
        },
    ];
  }
  return jsonEncode({...json, 'text': text});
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
        if (_noted(comment, notes) case final text
            when wordPattern.hasMatch(text) || text.contains(noteMark))
          text,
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

/// The words of a part, or nothing if it has none. Its footnotes go to [notes].
String? _wordsOf(
  String text,
  ImportResult result, [
  List<({String n, String text})>? notes,
  String lines = ' ',
]) {
  if (text.contains('<img')) result.warn('picture left out');
  final plain = notes == null ? _plain(text) : _noted(text, notes, lines);
  if (wordPattern.hasMatch(plain) || plain.contains(noteMark)) return plain;
  if (plain.isNotEmpty) result.warn('part without words left out');
  return null;
}

void _import(
  String source,
  ImportResult result,
  List<String> above, {
  int? comments,
  bool headed = false,
}) => _read(
  jsonDecode(source) as Map<String, Object?>,
  result,
  above,
  comments: comments,
  headed: headed,
);

/// The places of [json] begin with [above], which has the title of the file above it if [headed].
/// [sections] gives those of a commentary the section that it explains.
void _read(
  Map<String, Object?> json,
  ImportResult result,
  List<String> above, {
  int? comments,
  bool headed = false,
  List<String> Function(List<String> place)? sections,
}) {
  final leaves = (json['sectionNames'] as List<Object?>?)?.firstOrNull == 'Daf';
  final pack = result.pack;

  void add(List<String> place, Iterable<String> texts, String lines) {
    final notes = <({String n, String text})>[];
    final plain = [for (final text in texts) ?_wordsOf(text, result, notes, lines)];
    if (plain.isEmpty) return;
    final whole = [...above, ...(sections?.call(place) ?? place)];
    addNoted(pack, whole.join('.'), plain.join('\n'), notes);
  }

  /// [node] with a heading above it, if there is one and it has any words.
  void under(Object? heading, void Function() read) {
    final at = pack.tokenCount, heads = pack.annotations.length;
    read();
    if (heading case final String text when text.trim().isNotEmpty && pack.tokenCount > at) {
      // Before the headings of its own parts.
      pack.annotations.insert(heads, Annotation('head', at, at, {'text': text.trim()}));
    }
  }

  // [numbers] counts the parts without names down to [node].
  void walk(Object? node, List<String> place, Object? schema, int numbers) {
    switch (node) {
      case final List<Object?> comments when leaves && numbers == 2:
        add(place, _strings(comments), ' ');
      case final List<Object?> on when numbers == comments:
        add(place, _strings(on), '\n');
      case final Map<Object?, Object?> sections:
        final parts = {
          if (schema case {'nodes': final List<Object?> nodes})
            for (final node in nodes)
              if (node case {'enTitle': final String name}) name.trim(): node,
        };
        for (final entry in sections.entries) {
          final name = '${entry.key ?? ''}'.trim();
          final part = parts[name];
          under(
            name.isEmpty ? null : part?['heTitle'],
            () => walk(entry.value, [...place, if (name.isNotEmpty) name], part, 0),
          );
        }
      case final List<Object?> parts:
        for (final (i, part) in parts.indexed) {
          // Two sides to each leaf, and the first text is on leaf 2.
          final name = leaves && numbers == 0 ? '${i ~/ 2 + 1}${i.isEven ? 'a' : 'b'}' : '${i + 1}';
          walk(part, [...place, name], null, numbers + 1);
        }
      case final String text:
        add(place, [text], '\n');
      case null || false:
        break;
      default:
        result.warn('part that is not text left out');
    }
  }

  under(headed ? json['heTitle'] : null, () => walk(json['text'], const [], json['schema'], 0));
}

// Its text can have words in italics, too.
const _noteText = r'<i class="footnote">((?:[^<]|<(?!/?i\b)|<i\b[^>]*>[^<]*</i>)*)</i>';
final _footnote = RegExp('<sup class="footnote-marker">(.*?)</sup>\\s*$_noteText', dotAll: true);

final _spaceBeforeNote = RegExp(' +(?=$noteMark+(?:\\s|\$))');
final _supOrNote = RegExp('<sup\\b[^>]*>.*?</sup>|$_noteText', dotAll: true);
final _spaces = RegExp(r'\s+');
final _brTag = RegExp(r'<br\s*/?>');
final _spaceEntity = RegExp(r'&nbsp;|&thinsp;');
final _bidiMarks = RegExp('[\u200e\u200f\u202a-\u202e\ufeff]');
final _inlineSpaces = RegExp(r'[^\S\n]+');
final _blankLines = RegExp(r' ?\n[ \n]*');

/// The text without its marks. Its footnotes go to [notes], with a [noteMark] in place of each.
/// [lines] stands where the edition begins a line.
String _noted(String text, List<({String n, String text})> notes, [String lines = ' ']) =>
    _plain(
      text.replaceAllMapped(_footnote, (m) {
        // A footnote to a footnote stands in it.
        final text = m[2]!.replaceAllMapped(_footnote, (m) => ' [${m[1]} ${m[2]}] ');
        notes.add((n: _plain(m[1]!), text: _plain(text, '\n')));
        return noteMark;
      }),
      lines,
    )
    // The space before the number of a note, if there is one after it.
    .replaceAll(_spaceBeforeNote, '');

/// The text without its marks. Footnotes, the pages of other prints and the
/// small letters that count the sentences go too.
String _plain(String text, [String lines = ' ']) => text
    .replaceAll(_supOrNote, '')
    .replaceAll(_counted, ' ')
    .replaceAll(_spaces, ' ')
    .replaceAll(_brTag, lines)
    .replaceAll(_tag, '')
    .replaceAll(_spaceEntity, ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    // Marks for the direction of the text are no part of it.
    .replaceAll(_bidiMarks, '')
    .replaceAll(_inlineSpaces, ' ')
    .replaceAll(_blankLines, '\n')
    .trim();

/// Numbers up to 99 in small letters. Other words in them are of the text.
final _counted = RegExp(r'<small>(?:[\u05d0-\u05d8]|[\u05d9-\u05e6][\u05d0-\u05d8]?)</small>');
