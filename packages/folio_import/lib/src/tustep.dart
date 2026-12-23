import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tei.dart';
import 'tokenise.dart';

/// TUSTEP character codes this importer can decode.
///
/// TUSTEP writes a diacritic as `%` plus a sign before its letter. Only codes
/// seen in published documentation are built in; the full table is in the
/// chapter "Zeichenvorrat" of the TUSTEP manual. Add codes with [parse].
class TustepCodes {
  const TustepCodes({this.diacritics = documented, this.characters = const {}});

  /// `%/` and `%\`: manual supplement, "Ergänzungen zum TUSTEP-Handbuch".
  /// `%:`: TUSTEP wiki, page "Sonderzeichen".
  static const documented = {
    '/': '\u0301', // acute
    r'\': '\u0300', // grave
    ':': '\u0308', // diaeresis
  };

  /// Sign after `%` to combining mark.
  final Map<String, String> diacritics;

  /// Complete code, such as `^a` or `#.s`, to text.
  final Map<String, String> characters;

  /// Reads a table with one code and its Unicode text per line, separated by a
  /// tab. `%<` with a combining mark is a diacritic, anything else a character.
  /// The text may be written as `U+0302`. Lines starting with `//` are remarks.
  static TustepCodes parse(String table) {
    final diacritics = {...documented};
    final characters = <String, String>{};
    for (final line in table.split(RegExp(r'\r?\n'))) {
      if (line.trim().isEmpty || line.startsWith('//')) continue;
      final cells = line.split('\t');
      if (cells.length < 2) throw FormatException('Expected code, tab, text', line);
      final text = cells[1].trim().replaceAllMapped(
        RegExp(r'U\+([0-9A-Fa-f]{4,6})\s*'),
        (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
      );
      final code = cells[0];
      if (code.length == 2 &&
          code[0] == '%' &&
          text.runes.length == 1 &&
          isMark(text.runes.first)) {
        diacritics[code[1]] = text;
      } else {
        characters[code] = text;
      }
    }
    return TustepCodes(diacritics: diacritics, characters: characters);
  }
}

/// Replaces TUSTEP codes in a UTF-8 export. Codes without a known meaning stay
/// in the text as they are and are reported to [warn].
String decodeTustep(String text, TustepCodes codes, void Function(String) warn) {
  var out = text;
  final longestFirst = codes.characters.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  if (longestFirst.isNotEmpty) {
    out = out.replaceAllMapped(
      RegExp(longestFirst.map(RegExp.escape).join('|')),
      (m) => codes.characters[m[0]]!,
    );
  }
  // One or more diacritics, then the letter that carries them.
  out = out.replaceAllMapped(RegExp(r'((?:%[^\p{L}\p{N}\s%])+)(\p{L}\p{M}*)', unicode: true), (m) {
    final marks = StringBuffer();
    for (var i = 1; i < m[1]!.length; i += 2) {
      final mark = codes.diacritics[m[1]![i]];
      if (mark == null) {
        warn('unknown TUSTEP code %${m[1]![i]}');
        return m[0]!;
      }
      marks.write(mark);
    }
    return compose('${m[2]}$marks');
  });
  // Switches such as #/+ and #/-, and characters written with # or ^.
  final left = RegExp(r'#[^\s#]{0,2}[+-]|#\.\S|\^\S');
  for (final m in left.allMatches(out)) {
    warn('unknown TUSTEP code ${m[0]}');
  }
  return out;
}

/// Imports a text exported from TUSTEP as UTF-8:
/// `#UMWANDLE, tustepfile, export.xml, LO=+, CO=UTF8`.
///
/// If the text is XML with a TEI `<text>`, it is read as TEI after decoding.
/// Otherwise blank lines separate the passages.
ImportResult importTustep(
  String source,
  PackInfo info, {
  TustepCodes codes = const TustepCodes(),
  Map<String, String> entities = const {},
}) {
  final warnings = <String, int>{};
  final decoded = decodeTustep(
    source,
    codes,
    (w) => warnings.update(w, (n) => n + 1, ifAbsent: () => 1),
  );
  final result = RegExp(r'<text[\s>]').hasMatch(decoded)
      ? importTei(decoded, info, entities: entities)
      : importPlain(decoded, info);
  warnings.forEach((w, n) => result.warnings.update(w, (v) => v + n, ifAbsent: () => n));
  return result;
}

/// Imports plain text; blank lines separate the passages, numbered from 1.
ImportResult importPlain(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  var n = 0;
  for (final block in source.replaceAll('\uFEFF', '').split(RegExp(r'(?:\r?\n[ \t]*){2,}'))) {
    final text = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isNotEmpty) addPassage(result.pack, '${++n}', text);
  }
  return result;
}
