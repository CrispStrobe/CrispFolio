import 'dart:typed_data';

import 'unicode.dart';

/// Reduces [text] to the form used for searching. The text itself is never
/// changed: packs store the original next to its folded form.
///
/// Folding is deliberately generous. It removes case, accents, vowel points
/// and spelling conventions of the script, so a query typed without them
/// still finds the word. Exact spelling stays searchable as `text=`.
///
/// [language] is a BCP 47 or ISO 639 code; subtags are ignored.
String fold(String text, String language) {
  final family = familyOf(language);
  final isLatin = family == 'latin';
  final len = text.length;
  var ascii = true;
  var changed = false;
  for (var i = 0; i < len; i++) {
    final c = text.codeUnitAt(i);
    if (c >= 0x80) {
      ascii = false;
      break;
    }
    if ((c >= 0x41 && c <= 0x5A) || c == 0x27 || (isLatin && (c == 0x6A || c == 0x76))) {
      changed = true;
    }
  }
  if (ascii) {
    if (!changed) return text;
    final codes = Uint8List(len);
    var n = 0;
    for (var i = 0; i < len; i++) {
      var c = text.codeUnitAt(i);
      if (c == 0x27) continue;
      if (c >= 0x41 && c <= 0x5A) c += 0x20;
      if (isLatin) {
        if (c == 0x6A) {
          c = 0x69;
        } else if (c == 0x76) {
          c = 0x75;
        }
      }
      codes[n++] = c;
    }
    return String.fromCharCodes(codes, 0, n);
  }
  final map = _maps[family]!;
  final decomposed = <int>[];
  decomposeWithoutMarks(text.toLowerCase(), decomposed);
  var needsMap = false;
  for (var i = 0; i < decomposed.length; i++) {
    final rune = decomposed[i];
    if (_ignored.contains(rune) || map.containsKey(rune)) {
      needsMap = true;
      break;
    }
  }
  if (!needsMap) return String.fromCharCodes(decomposed);
  final out = <int>[];
  for (var i = 0; i < decomposed.length; i++) {
    final rune = decomposed[i];
    if (_ignored.contains(rune)) continue;
    final to = map[rune];
    if (to == null) {
      out.add(rune);
    } else {
      out.addAll(to);
    }
  }
  return String.fromCharCodes(out);
}

/// The group of languages that share one folding.
String familyOf(String language) {
  final dash = language.indexOf('-');
  return switch (dash < 0 ? language : language.substring(0, dash)) {
    'grc' || 'el' || 'cop' => 'greek',
    'hbo' || 'he' || 'heb' || 'jrb' || 'arc' || 'yi' => 'hebrew',
    'ar' || 'ara' || 'fa' || 'fas' || 'per' || 'ota' || 'ur' => 'arabic',
    'la' || 'lat' => 'latin',
    'de' || 'deu' || 'gmh' || 'goh' || 'gsw' => 'german',
    _ => 'other',
  };
}

/// Apostrophes, joiners, tatweel, maqaf and similar signs inside words.
const _ignored = {
  0x27, 0x2BC, 0x2BE, 0x2BF, 0x2019, 0x2018, 0x1FBD, 0x1FBF, // apostrophes
  0xAD, 0x200B, 0x200C, 0x200D, 0x200E, 0x200F, 0x2060, 0xFEFF, // invisible
  0x640, // Arabic tatweel
  0x5BE, 0x5C0, 0x5C3, 0x5C6, 0x5F3, 0x5F4, // Hebrew punctuation
};

const Map<String, Map<int, List<int>>> _maps = {
  'greek': {
    0x3C2: [0x3C3], // final sigma
  },
  'hebrew': {
    0x5DA: [0x5DB],
    0x5DD: [0x5DE],
    0x5DF: [0x5E0],
    0x5E3: [0x5E4],
    0x5E5: [0x5E6],
  },
  // One folding for Arabic and Persian, so quotations and loanwords match.
  'arabic': {
    0x671: [0x627], // alif wasla
    0x649: [0x64A], 0x6CC: [0x64A], // alif maqsura, Persian yeh
    0x6A9: [0x643], // Persian kaf
    0x629: [0x647], 0x6D5: [0x647], 0x6C1: [0x647], 0x6BE: [0x647], // forms of heh
    0x6F0: [0x30], 0x6F1: [0x31], 0x6F2: [0x32], 0x6F3: [0x33], 0x6F4: [0x34],
    0x6F5: [0x35], 0x6F6: [0x36], 0x6F7: [0x37], 0x6F8: [0x38], 0x6F9: [0x39],
    0x660: [0x30], 0x661: [0x31], 0x662: [0x32], 0x663: [0x33], 0x664: [0x34],
    0x665: [0x35], 0x666: [0x36], 0x667: [0x37], 0x668: [0x38], 0x669: [0x39],
  },
  'latin': {
    0x6A: [0x69], // j to i
    0x76: [0x75], // v to u
    0xE6: [0x61, 0x65], 0x153: [0x6F, 0x65], // ae, oe ligatures
    0x17F: [0x73], // long s
  },
  'german': {
    0x17F: [0x73], // long s
    0xA75B: [0x72], // round r
    0xDF: [0x73, 0x73], // sharp s
  },
  'other': {
    0x17F: [0x73],
    0xA75B: [0x72],
  },
};
