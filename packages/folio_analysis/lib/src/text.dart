// What spaCy sees of a word. It follows Python's rules for letters and case,
// which differ from Dart's in details, and Dart's differ between devices and
// browsers.

final _letters = RegExp(r'^\p{L}+$', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
final _capital = RegExp(r'\p{Uppercase}', unicode: true);
final _digit = RegExp(
  r'[\p{Nd}\u00B2\u00B3\u00B9\u1369-\u1371\u19DA\u2070\u2074-\u2079\u2080-\u2089\u2460-\u2468'
  r'\u2474-\u247C\u2488-\u2490\u24EA\u24F5-\u24FD\u24FF\u2776-\u277E\u2780-\u2788\u278A-\u2792'
  r'\u{10A40}-\u{10A43}\u{10E60}-\u{10E68}\u{11052}-\u{1105A}\u{1F100}-\u{1F10A}]',
  unicode: true,
);
final _punctuation = RegExp(r'^\p{P}*$', unicode: true);
final _space = RegExp(
  r'^[\t-\r\x1C-\x1F \x85\xA0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000]+$',
);
final _cased = RegExp(r'\p{Cased}', unicode: true);
final _ignorable = RegExp(r'\p{Case_Ignorable}', unicode: true);

/// Whether [text] has letters only, as `str.isalpha`.
bool isAlpha(String text) => _letters.hasMatch(text);

bool isPunctuation(String text) => _punctuation.hasMatch(text);

bool isSpace(String text) => _space.hasMatch(text);

/// Whether the first letter of [text] is a capital.
bool startsWithCapital(String text) =>
    text.isNotEmpty && _capital.hasMatch(String.fromCharCode(text.runes.first));

/// Lower case, as `str.lower`.
String lower(String text) {
  var plain = true;
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c > 0x7F) {
      plain = false;
      break;
    }
  }
  if (plain) return text.toLowerCase();
  final runes = text.runes.toList(), out = StringBuffer();
  for (final (i, rune) in runes.indexed) {
    if (rune == 0x3A3) {
      out.writeCharCode(_isFinal(runes, i) ? 0x3C2 : 0x3C3);
    } else if (rune == 0x130) {
      out.write('i\u0307');
    } else {
      out.write(String.fromCharCode(rune).toLowerCase());
    }
  }
  return out.toString();
}

/// Whether the sigma at [at] ends a word: a letter before it and none after.
bool _isFinal(List<int> runes, int at) {
  bool letterFrom(int i, int step) {
    for (; i >= 0 && i < runes.length; i += step) {
      final c = String.fromCharCode(runes[i]);
      if (_ignorable.hasMatch(c)) continue;
      return _cased.hasMatch(c);
    }
    return false;
  }

  return letterFrom(at - 1, -1) && !letterFrom(at + 1, 1);
}

/// The outline of a word: `Xxxx` for Rome, `dddd` for 1799. At most four of a
/// kind in a row are kept.
String shape(String text) {
  final runes = text.runes.toList();
  if (runes.length >= 100) return 'LONG';
  final out = StringBuffer();
  var last = '', run = 0;
  for (final rune in runes) {
    final String c;
    if (rune < 0x80) {
      c = rune >= 0x61 && rune <= 0x7A
          ? 'x'
          : rune >= 0x41 && rune <= 0x5A
          ? 'X'
          : rune >= 0x30 && rune <= 0x39
          ? 'd'
          : String.fromCharCode(rune);
    } else {
      final own = String.fromCharCode(rune);
      c = _letter.hasMatch(own)
          ? _capital.hasMatch(own)
                ? 'X'
                : 'x'
          : _digit.hasMatch(own)
          ? 'd'
          : own;
    }
    run = c == last ? run + 1 : 0;
    last = c;
    if (run < 4) out.write(c);
  }
  return out.toString();
}

/// The characters of [text] from [from] to [end]. Positions count characters,
/// not halves of them.
String slice(String text, int from, int end) {
  if (!_hasPairs(text)) return text.substring(from, end);
  return String.fromCharCodes(text.runes.toList().sublist(from, end));
}

int lengthOf(String text) => _hasPairs(text) ? text.runes.length : text.length;

bool _hasPairs(String text) {
  for (var i = 0; i < text.length; i++) {
    if (text.codeUnitAt(i) & 0xF800 == 0xD800) return true;
  }
  return false;
}

/// Spellings that count as one in every language (spacy/lang/norm_exceptions.py).
const commonNorms = {
  "'s": "'s",
  "'S": "'s",
  '’s': "'s",
  '’S': "'s",
  '’': "'",
  '‘': "'",
  '´': "'",
  '`': "'",
  '”': '"',
  '“': '"',
  "''": '"',
  '``': '"',
  '´´': '"',
  '„': '"',
  '»': '"',
  '«': '"',
  '‘‘': '"',
  '’’': '"',
  '？': '?',
  '！': '!',
  '，': ',',
  '；': ';',
  '：': ':',
  '。': '.',
  '।': '.',
  '…': '...',
  '—': '-',
  '–': '-',
  '--': '-',
  '---': '-',
  '——': '-',
  '€': '\$',
  '£': '\$',
  '¥': '\$',
  '฿': '\$',
  'US\$': '\$',
  'C\$': '\$',
  'A\$': '\$',
  '₺': '\$',
  '₹': '\$',
  '৳': '\$',
  '₩': '\$',
  'Mex\$': '\$',
  '₣': '\$',
  'E£': '\$',
};
