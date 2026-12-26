import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart' show Reading, compose, decompose, isMark, wordPattern;

import 'gsub.dart';

/// Points Hebrew by the substitution rules of the font Niqqud Noto, so that a
/// text says what the font would show. The letters stay as they are, and so do
/// marks that are there.
///
/// After `Diacritizer` of the package crisp_diacritics 0.2.0 (MIT License,
/// Copyright (c) 2026 CrispStrobe). Its rules file `hebrew.cdr` is under the SIL
/// Open Font License 1.1.
class RuleMarker {
  RuleMarker._(this._table, this._glyphs, this._marks, this._blank);

  factory RuleMarker.ofFile(Uint8List file) {
    if (!isRules(file)) throw _wrong;
    final Uint8List data;
    try {
      data = XZDecoder().decodeBytes(file);
    } catch (_) {
      throw _wrong;
    }
    if (data.length < 8 || ascii.decode(data.sublist(0, 4), allowInvalid: true) != 'CDR1') {
      throw _wrong;
    }
    final end = 8 + ByteData.sublistView(data).getUint32(4);
    if (end > data.length) throw _wrong;
    final header = jsonDecode(utf8.decode(data.sublist(8, end))) as Map<String, Object?>;
    if (header['script'] != 'hebr') throw _wrong;
    Map<int, T> table<T>(String key) => {
      for (final MapEntry(:key, :value) in (header[key]! as Map<String, Object?>).entries)
        int.parse(key): value as T,
    };
    final options = header['options'];
    final additional = options is Map ? options['mishnah'] : null;
    if (additional != null && (additional is! List || additional.any((x) => x is! int))) {
      throw _wrong;
    }
    final glyphs = table<int>('characters');
    return RuleMarker._(
      GsubTable(
        Uint8List.sublistView(data, end),
        glyphCount: header['glyphs']! as int,
        marks: (header['marks']! as List).cast(),
        lookups: (header['lookups']! as List).cast(),
        options: {
          if (additional is List && additional.isNotEmpty) 'mishnah': additional.cast<int>(),
        },
      ),
      glyphs,
      {
        for (final MapEntry(key: rune, value: glyph) in glyphs.entries)
          if (isMark(rune)) glyph: [rune],
        for (final MapEntry(:key, :value) in table<String>('markers').entries)
          key: value.runes.toList(),
      },
      header['blank']! as int,
    );
  }

  /// Whether [file] can be one, and no model. It is compressed with XZ.
  static bool isRules(Uint8List file) =>
      file.length > 5 && String.fromCharCodes(file.sublist(1, 5)) == '7zXZ';

  static const _wrong = FormatException('This is no file with rules for Hebrew');

  final GsubTable _table;
  final Map<int, int> _glyphs;

  /// The marks that a glyph stands for.
  final Map<int, List<int>> _marks;
  final int _blank;

  /// The reading of each word of [text]. Its share is 0, as rules do not say how
  /// sure they are. Abbreviations and single letters stay bare.
  List<Reading> read(String text, {bool mishnah = false}) {
    if (mishnah && !_table.hasOption('mishnah')) {
      throw const FormatException(
        'Update marks-older-hebrew-rules to use Kaufmann Mishnah readings.',
      );
    }
    final letters = _lettersOf(text);
    final run = GlyphRun(
      [
        for (final l in letters)
          for (final r in l.runes) _glyphs[r] ?? (isMark(r) ? _blank : 0),
      ],
      [
        for (final (i, l) in letters.indexed)
          for (final _ in l.runes) i,
      ],
    );
    _table.apply(run, options: mishnah ? const ['mishnah'] : const []);
    final added = [for (final _ in letters) <int>{}];
    for (final (i, glyph) in run.glyphs.indexed) {
      added[run.sources[i]].addAll(_marks[glyph] ?? const []);
    }
    var next = 0;
    return [
      for (final word in wordPattern.allMatches(text))
        () {
          // What is printed is copied as it is, and the marks go behind their letters.
          final marked = StringBuffer();
          var at = word.start;
          for (; next < letters.length && letters[next].end <= word.end; next++) {
            final letter = letters[next];
            if (letter.end <= word.start) continue;
            marked
              ..write(text.substring(at, letter.end))
              ..write(String.fromCharCodes(_missing(letter.runes, added[next])));
            at = letter.end;
          }
          marked.write(text.substring(at, word.end));
          final read = compose('$marked');
          return Reading(read == compose(word[0]!) ? word[0]! : read, 0);
        }(),
    ];
  }

  /// Those of [added] that [letter] does not have yet.
  static Iterable<int> _missing(List<int> letter, Set<int> added) {
    final there = decompose(String.fromCharCodes(letter));
    // A shin has one dot: that which was printed.
    final dotted = there.contains(0x5C1) || there.contains(0x5C2);
    return added.where((m) => !there.contains(m) && !(dotted && (m == 0x5C1 || m == 0x5C2)));
  }

  /// The letters of [text], each with its marks in the order in which the rules
  /// expect them, and with where the last of them ends.
  static List<({int end, List<int> runes})> _lettersOf(String text) {
    final letters = <({int end, List<int> runes})>[];
    var at = 0;
    for (final rune in text.runes) {
      at += rune > 0xFFFF ? 2 : 1;
      // Joiners and signs of direction do not part a word.
      if (_isInvisible(rune)) continue;
      if (isMark(rune) && letters.isNotEmpty) {
        letters.last = (end: at, runes: letters.last.runes..add(rune));
      } else {
        letters.add((end: at, runes: [rune]));
      }
    }
    // As a shaper puts them: the dot of the shin, dagesh, vowels, accents.
    int rank(int rune) => switch (rune) {
      0x5C1 || 0x5C2 => 1,
      0x5BC => 2,
      0x5BF => 3,
      >= 0x5B0 && <= 0x5C7 => 4,
      _ => 5,
    };
    for (final (:runes, end: _) in letters) {
      if (runes.length < 3) continue;
      final marks = runes.sublist(1).indexed.toList()
        ..sort((a, b) => rank(a.$2) != rank(b.$2) ? rank(a.$2) - rank(b.$2) : a.$1 - b.$1);
      runes.setAll(1, [for (final (_, m) in marks) m]);
    }
    return letters;
  }

  static bool _isInvisible(int rune) =>
      rune == 0xAD ||
      (rune >= 0x200B && rune <= 0x200F) ||
      (rune >= 0x202A && rune <= 0x202E) ||
      (rune >= 0x2060 && rune <= 0x2069) ||
      rune == 0xFEFF;
}
