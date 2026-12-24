import 'package:folio_core/folio_core.dart';

import 'tustep_codes.g.dart';

/// The meaning of TUSTEP's character codes: its own complete table, and codes
/// of the user's own.
class TustepCodes {
  TustepCodes({this.characters = const {}, this.diacritics = const {}, this.tags = const {}});

  /// Complete code, such as `^a` or `@Z`, to text.
  final Map<String, String> characters;

  /// Code before a letter, such as `%<`, to combining mark.
  final Map<String, String> diacritics;

  /// Tag, such as `<gr>`, to the TUSTEP notation it stands for, such as `#g+`.
  final Map<String, String> tags;

  final _characters = <String, Map<String, String>>{};
  final _marks = <String, Map<String, String>>{};

  Map<String, String> _charactersOf(String script) => _characters[script] ??= {
    ...tustepCharacters['']!,
    ...?tustepCharacters[script],
    ...characters,
  };

  Map<String, String> _marksOf(String script) =>
      _marks[script] ??= {...tustepMarks['L']!, ...?tustepMarks[script], ...diacritics};

  /// Reads a table with one code and its Unicode text per line, separated by a
  /// tab. `%<` with a combining mark is a diacritic, anything else a character;
  /// a code without a text is left out. The text may be written as `U+0302`.
  /// A tag such as `<gr>` is replaced by the TUSTEP codes beside it. Lines
  /// starting with `//` are remarks.
  static TustepCodes parse(String table) {
    final diacritics = <String, String>{}, characters = <String, String>{};
    final tags = <String, String>{};
    for (final line in table.split(RegExp(r'\r?\n'))) {
      if (line.trim().isEmpty || line.startsWith('//')) continue;
      final cells = line.split('\t');
      if (cells.length < 2) throw FormatException('Expected code, tab, text', line);
      final text = cells[1].trim().replaceAllMapped(
        RegExp(r'U\+([0-9A-Fa-f]{4,6})\s*'),
        (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
      );
      final code = cells[0];
      if (code.startsWith('<')) {
        tags[code] = cells[1].trim();
      } else if (code.startsWith('%') && text.runes.length == 1 && isMark(text.runes.first)) {
        diacritics[code] = text;
      } else {
        characters[code] = text;
      }
    }
    return TustepCodes(diacritics: diacritics, characters: characters, tags: tags);
  }
}

const _longest = 12;
const _umlauts = {'ä': '^a', 'ö': '^o', 'ü': '^u', 'ß': '^s', 'Ä': '^A', 'Ö': '^O', 'Ü': '^U'};

/// Greek accents in Unicode's order, whichever way they were typed.
const _greekOrder = [
  ...['\u0304', '\u0306', '\u0344', '\u0308', '\u0313', '\u0314'],
  ...['\u0300', '\u0301', '\u0303', '\u0345'],
];

/// Turns TUSTEP's notation into Unicode. It remembers the script across calls,
/// because `#g+` holds until `#g-`.
class TustepDecoder {
  TustepDecoder(this._codes, this._warn, {this.converted = false});

  final TustepCodes _codes;

  /// Told about every code that is unknown or has no counterpart in plain text.
  final void Function(String problem) _warn;

  /// The text went through TUSTEP's own conversion to Unicode: other scripts
  /// are already in their letters.
  final bool converted;

  String _script = 'L', _s = '';
  int _at = 0;

  /// Back to Latin script, as at the start of a paragraph.
  void reset() => _script = 'L';

  /// Decodes [text] in Latin script without disturbing the active script of
  /// surrounding text (used for inline footnotes, apparatus, and margin notes).
  String decodeIsolated(String text) {
    final saved = _script;
    _script = 'L';
    try {
      return decode(text);
    } finally {
      _script = saved;
    }
  }

  String decode(String text) {
    _s = converted
        ? text.replaceAll('\u00AD', '')
        : text.replaceAllMapped(RegExp('[äöüßÄÖÜ]'), (m) => _umlauts[m[0]]!);
    _at = 0;
    final out = StringBuffer();
    while (_at < _s.length) {
      out.write(_unit());
    }
    return compose(out.toString());
  }

  static final _tag = RegExp(r'</?[A-Za-z][^<>]*>|<[!?][^<>]*>');
  static final _entity = RegExp(r'&#?\w+;');
  static final _hex = RegExp(r'#\[(?:(\d+)\*)?([0-9A-Fa-f]{2,6})\]');
  static final _switch = RegExp(r'#([ARGTHYCPargthycp])([+-])');
  static final _style = RegExp(r'#(?:([A-Za-z0-9/]{1,2})[+\-=*:]|([A-Za-z])\([:;]?\d+\)[+\-*=]?)');
  static final _named = RegExp(r'#\([^()\s]{1,8}\)');
  static final _footnote = RegExp(r'(?:%\d)+(?:%[a-z])?');
  static final _capital = RegExp(r'(?:%[^\w\s]+)+_(?=\^?[A-Z])');

  /// Decodes one code or character and moves on.
  String _unit() {
    final c = _s[_at];
    if (c == '<') {
      final tag = _tag.matchAsPrefix(_s, _at);
      if (tag != null) return _markup(tag);
    } else if (c == '&') {
      final entity = _entity.matchAsPrefix(_s, _at);
      if (entity != null) {
        _at = entity.end;
        return entity[0]!;
      }
    }
    if (c != '#' && c != '%' && c != '^' && c != r'\' && c != '_') {
      _at++;
      final own = _codes.characters;
      if (own.isNotEmpty) {
        _at--;
        final (code, text) = _longestIn(own);
        if (code > 0) {
          _at += code;
          return text;
        }
        _at++;
      }
      return converted || _script == 'L' ? c : _codes._charactersOf(_script)[c] ?? c;
    }
    return switch (c) {
      '#' => _hash(),
      '%' => _percent(),
      r'\' => _backslash(),
      _ => _known() ?? _unknown(c == '^' ? 2 : 1),
    };
  }

  /// Tags are in Latin script, whatever surrounds them.
  String _markup(Match tag) {
    final script = _script;
    _script = 'L';
    final out = StringBuffer('<');
    _at++;
    while (_at < tag.end) {
      out.write(_unit());
    }
    _script = script;
    return out.toString();
  }

  (int, String) _longestIn(Map<String, String> table) {
    final left = _s.length - _at;
    for (var n = left < _longest ? left : _longest; n > 0; n--) {
      final text = table[_s.substring(_at, _at + n)];
      if (text != null) return (n, text);
    }
    return (0, '');
  }

  String? _known() => _knownIn(_script) ?? (_script == 'L' ? null : _knownIn('L'));

  String? _knownIn(String script) {
    final (length, text) = _longestIn(_codes._charactersOf(script));
    _at += length;
    return length > 0 ? text : null;
  }

  String _unknown(int length) {
    final end = _at + length > _s.length ? _s.length : _at + length;
    final code = _s.substring(_at, end);
    _at++;
    // A sign that stands alone is itself.
    if (end == _at || _s[_at].trim().isEmpty) return code[0];
    _warn('unknown TUSTEP code $code');
    if (code.length > 1) _at = end;
    return code;
  }

  String _backslash() {
    // \- is a dash, \ alone a place where the word may be divided.
    if (_s.startsWith(r'\-', _at)) {
      _at += 2;
      return '–';
    }
    _at++;
    _warn('optional hyphen left out');
    return '';
  }

  String _hash() {
    final hex = _hex.matchAsPrefix(_s, _at);
    if (hex != null) {
      final code = int.parse(hex[2]!, radix: 16);
      _at = hex.end;
      if (code == 0 || code == 0xFFFF || code > 0x10FFFF) return '';
      return String.fromCharCode(code) * int.parse(hex[1] ?? '1');
    }
    final change = _switch.matchAsPrefix(_s, _at);
    if (change != null) {
      _at = change.end;
      if (!converted) _script = change[2] == '+' ? change[1]!.toUpperCase() : 'L';
      return '';
    }
    final style = _style.matchAsPrefix(_s, _at);
    if (style != null) {
      _at = style.end;
      if (!style[0]!.endsWith('-') && !style[0]!.endsWith('=')) {
        _warn('type style #${style[1] ?? style[2]} left out');
      }
      return '';
    }
    final named = _named.matchAsPrefix(_s, _at);
    if (named != null) {
      final text = _codes._charactersOf('L')[named[0]!.toLowerCase()];
      if (text != null) {
        _at = named.end;
        return text;
      }
      return _unknown(named.end - named.start);
    }
    final known = _known();
    if (known != null) return known;
    if (_s.startsWith('#;', _at)) return _accented() ?? _unknown(3);
    final raised = _s.startsWith("#'", _at);
    if ((raised || _s.startsWith('#,', _at)) &&
        _at + 2 < _s.length &&
        RegExp(r'[\w^#%]').hasMatch(_s[_at + 2])) {
      _at += 2;
      final digit = '0123456789'.indexOf(_s[_at]);
      if (raised && digit >= 0) {
        _at++;
        return '⁰¹²³⁴⁵⁶⁷⁸⁹'[digit];
      }
      _warn('${raised ? 'superscript' : 'subscript'} set as an ordinary character');
      return _unit();
    }
    return _unknown(2);
  }

  String _percent() {
    final note = _footnote.matchAsPrefix(_s, _at);
    if (note != null) {
      _at = note.end;
      return [
        for (final c in note[0]!.replaceAll('%', '').split(''))
          c.compareTo('9') > 0 ? c : '⁰¹²³⁴⁵⁶⁷⁸⁹'[int.parse(c)],
      ].join();
    }
    // Greek writes accents before a capital with a space in between.
    if (_script == 'G') {
      final space = _capital.matchAsPrefix(_s, _at);
      if (space != null) _s = _s.replaceRange(space.end - 1, space.end, '');
    }
    return _knownIn(_script) ?? _accented() ?? _knownIn('L') ?? _unknown(2);
  }

  /// Marks that the table does not list with their letter: any number of them,
  /// the highest first, then the letter.
  String? _accented() {
    final start = _at;
    final marks = <String>[];
    final table = _codes._marksOf(_script);
    while (_at < _s.length && (_s[_at] == '%' || _s.startsWith('#;', _at))) {
      final (length, mark) = _longestIn(table);
      if (length == 0) break;
      marks.add(mark);
      _at += length;
      // Greek and Arabic also write several signs after one % (including
      // two-character marks such as // for kasra, "" for kasratan, .. for dot below).
      while ((_script == 'G' || _script == 'A') && _at < _s.length) {
        if (_at + 2 <= _s.length) {
          final pair = table['%${_s.substring(_at, _at + 2)}'];
          if (pair != null) {
            marks.add(pair);
            _at += 2;
            continue;
          }
        }
        final next = table['%${_s[_at]}'];
        if (next == null) break;
        marks.add(next);
        _at++;
      }
    }
    if (marks.isNotEmpty && _at < _s.length) {
      final letter = RegExp(r'[\p{L}\p{N}^#]', unicode: true).hasMatch(_s[_at]) ? _unit() : '';
      if (letter.isNotEmpty && RegExp(r'^[\p{L}\p{N}]', unicode: true).hasMatch(letter)) {
        final order = _script == 'G'
            ? (marks..sort((a, b) => _greekOrder.indexOf(a).compareTo(_greekOrder.indexOf(b))))
            : marks.reversed;
        final written = order.join();
        return letter +
            (_script == 'G'
                ? written.replaceAll('\u0303', '\u0342').replaceAll('\u0344', '\u0308\u0301')
                : written);
      }
    }
    _at = start;
    return null;
  }
}

/// Undoes what `#UMWANDLE` does to control signs when it writes Unicode: there
/// `#` is the printed sign and `^#` starts a code.
String fromUnicodeExport(String text) => text.replaceAllMapped(
  RegExp(r'\^([#$%&@^])|[#$%&@]'),
  (m) => m[1] == null
      ? '^${m[0]}'
      : m[1] == '^'
      ? '#[005E]'
      : m[1]!,
);

/// Whether [text] was converted to Unicode by TUSTEP, see [fromUnicodeExport].
bool isUnicodeExport(String text) {
  final converted = RegExp(r'\^[#%&$@](?=\S)').allMatches(text).length;
  final notation = RegExp(
    '(?<!\\^)(?:%[^\\w\\s%]+[A-Za-z^]|#[./\'"A-Za-z0-9\\[(][^\\s;])',
  ).allMatches(text).length;
  return converted > notation;
}
