import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tei.dart';
import 'tokenise.dart';
import 'tustep_decode.dart';
import 'tustep_file.dart';

export 'tustep_decode.dart' show TustepCodes, TustepDecoder;

/// Imports a TUSTEP text: a file in the data exchange format (see
/// [tustepExchange] for TUSTEP's own files), an export to Unicode with
/// `#UMWANDLE, …, CODE=UTF8`, or text in TUSTEP's notation.
///
/// XML with a TEI `<text>` is read as TEI after its characters are decoded. In
/// any other text, paragraphs and headings become passages, named by the number
/// of the record they start with or by a tag such as `<v ref="Gn 1,1"/>`;
/// apparatus entries become notes, and typesetting instructions are left out
/// and counted.
///
/// Footnotes stand in the text, between `@F+` and `@F-` or `%0%0` and `%0%0{`,
/// or in a file of their own, [footnotes], where each starts a line with the
/// number that the text has in its place, such as `%1%2`.
ImportResult importTustep(
  String source,
  PackInfo info, {
  TustepCodes? codes,
  Map<String, String> entities = const {},
  String? footnotes,
}) {
  final warnings = <String, int>{};
  void warn(String w) => warnings.update(w, (n) => n + 1, ifAbsent: () => 1);

  final own = codes ?? TustepCodes();
  final (:records, :text, :converted) = _read(source, own);
  final decoder = TustepDecoder(own, warn, converted: converted);

  final ImportResult result;
  if (RegExp(r'<text[\s>]').hasMatch(text)) {
    // A printed & must not look like the start of an entity.
    result = importTei(decoder.decode(text.replaceAll('^&', '&amp;')), info, entities: entities);
    if (footnotes != null) warn('file with footnotes not used, since the text is TEI');
  } else {
    if (_isBible(text)) info = PackInfo.fromJson({...info.toJson(), 'references': 'bible'});
    final layout = _Layout(ImportResult(PackBuilder(info)), decoder, warn);
    if (footnotes != null) layout.notes = _Footnotes(_notesIn(footnotes, own, warn));
    if (records != null) {
      final texts = text.split('\n');
      layout.records([
        for (final (i, r) in records.indexed) (recordNumber(r.page, r.line), r.page, texts[i]),
      ]);
    } else {
      layout.lines(text.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n')));
    }
    result = layout.result;
    for (var i = layout.notes?.unused ?? 0; i > 0; i--) {
      warn('footnote without its number in the text left out');
    }
  }
  warnings.forEach((w, n) => result.warnings.update(w, (v) => v + n, ifAbsent: () => n));
  return result;
}

/// What a file holds: its records, if it has any, and its text without the
/// differences between the ways of writing it.
({List<TustepRecord>? records, String text, bool converted}) _read(
  String source,
  TustepCodes codes,
) {
  final records = isTustepExchange(source) ? readTustepExchange(source) : null;
  // No record contains a line break: control characters are coded.
  var text = records == null ? source : records.map((r) => r.text).join('\n');
  final converted = records == null && isUnicodeExport(source);
  if (converted) text = fromUnicodeExport(text);
  if (codes.tags.isNotEmpty) {
    text = text.replaceAllMapped(RegExp('<[^<>]*>'), (m) => codes.tags[m[0]] ?? m[0]!);
  }
  return (records: records, text: text, converted: converted);
}

/// The footnotes of a file that holds nothing else, with their numbers.
List<(String, String)> _notesIn(String source, TustepCodes codes, void Function(String) warn) {
  final (:records, :text, :converted) = _read(source, codes);
  final decoder = TustepDecoder(codes, warn, converted: converted);
  final layout = _Layout(ImportResult(PackBuilder(_noInfo)), decoder, warn);
  final lines = text.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n'));
  final out = <(String, StringBuffer)>[];
  for (final line in records == null ? _numbered(lines)?.map((r) => r.$3) ?? lines : lines) {
    final number = _noteNumber.matchAsPrefix(line);
    if (number != null) {
      out.add((_plainNumber(number[0]!), StringBuffer(line.substring(number.end))));
    } else if (out.isNotEmpty) {
      _join(out.last.$2, line);
    } else if (line.trim().isNotEmpty) {
      warn('text before the first footnote left out');
    }
  }
  if (out.isEmpty) {
    throw const FormatException(
      'The file with the footnotes has none: each must start a line with its number, such as %1%2',
    );
  }
  return [
    for (final (number, note) in out)
      (
        number,
        () {
          decoder.reset();
          return layout._plain('$note');
        }(),
      ),
  ];
}

final _noInfo = PackInfo(
  id: 'notes',
  title: '',
  language: 'und',
  licence: Licence.parse('LicenseRef-Unknown'),
  attribution: '',
  source: '',
);

/// Up to four digits and a letter, each with its sign.
final _noteNumber = RegExp(r'(?:%\d){1,4}(?:%[a-z])?');

String _plainNumber(String number) => number.replaceAll('%', '');

/// The records of an export made for reading, in which every line starts with
/// a number such as `12.7`.
List<(String, int, String)>? _numbered(List<String> lines) {
  final numbered = RegExp(r'^\s*(\d+)\.(\d+(?:/\d+)?)(?:\s+(.*))?$');
  final filled = lines.where((l) => l.trim().isNotEmpty).toList();
  if (filled.isEmpty || !filled.every(numbered.hasMatch)) return null;
  return [
    for (final m in filled.map((l) => numbered.firstMatch(l)!))
      ('${m[1]}.${m[2]}', int.parse(m[1]!), m[3] ?? ''),
  ];
}

final _divided = RegExp(r'\p{L}\p{M}*-$', unicode: true);
final _goesOn = RegExp(r'^(?!(?:und|oder|bzw|et|and|or)\b)\^?\p{Ll}', unicode: true);

/// Adds the next [line] to [text], and puts a word together that was divided
/// between them. Says whether there was one.
bool _join(StringBuffer text, String line) {
  final before = '$text';
  if (_divided.hasMatch(before) && _goesOn.hasMatch(line)) {
    text
      ..clear()
      ..write(before.substring(0, before.length - 1))
      ..write(line);
    return true;
  }
  text.write(' $line');
  return false;
}

/// Finds the footnote for a number in the text. The numbers may start again,
/// with every chapter or page.
class _Footnotes {
  _Footnotes(List<(String, String)> notes) {
    var last = double.infinity;
    for (final (number, text) in notes) {
      final digits = int.parse(RegExp(r'\d+').firstMatch(number)![0]!);
      final letter = RegExp('[a-z]').firstMatch(number)?[0]?.codeUnitAt(0) ?? 0;
      final value = digits + letter / 1000;
      if (value <= last) _series.add({});
      last = value;
      _series.last[number] = text;
    }
  }

  final _series = <Map<String, String>>[];
  final _used = <(int, String)>{};
  int _now = 0;

  String? of(String number) {
    final next = _series.elementAtOrNull(_now + 1);
    final known = _series[_now].containsKey(number) && !_used.contains((_now, number));
    if (!known && next?.keys.first == number) _now++;
    final text = _series[_now][number];
    if (text != null) _used.add((_now, number));
    return text;
  }

  int get unused => _series.fold<int>(0, (sum, s) => sum + s.length) - _used.length;
}

/// Whether the references in tags are verses, such as `<v ref="Gn 1,1"/>`. Then
/// the text can stand beside other Bibles.
bool _isBible(String text) {
  final books = {
    for (final m in _reference.allMatches(text))
      m[1]!.replaceFirst(RegExp(r'\s*\d+[a-z]?(?:\s*[,.:]\s*\d+\w*)?$'), ''),
  };
  return books.where((b) => bookCode(b) != null).length * 2 > books.length;
}

/// Tags that start a passage of their own in texts that are not TEI.
final _block = RegExp(r'^(?:p|h\d?|u\d|head|title|l|lg|li|item|div|quote|tr|dt|dd)$');

/// One pattern for everything between the characters. The named groups say what
/// it is; see the chapter on `#SATZ` in the TUSTEP manual.
final _instruction = RegExp(
  [
    r'(?<apparatus>&[xX][xX]\d)|(?<apparatusEnd>&[xX][xX]\{)',
    r'(?<note>@F\+|(?<!%\d)%0%0(?:%0){0,2}(?![%{]))|(?<noteEnd>@F-|(?<!%\d)%0%0\{)',
    r'(?<recount>@F(?:@F)?(?![\w+-]))|(?<number>(?<!%\d)(?:%\d){1,4}(?:%[a-z])?)',
    r'(?<comment>&[xX](?![xX{])|&&&&)|(?<commentEnd>&[xX]\{)',
    // Page and column breaks, room for pictures, spacing.
    r'(?<skip>(?<break>&{2,3})(?:[-+=*]\d+|[RLNS])\k<break>\{'
        r'|\$\$[^\s$]+\$\{'
        r'|&!(?:[^\sA-Za-z(]{0,2}\((?:[^()]|\([^()]*\))*\)|D[-=?/\\]?\d+|[A-Z][-+=.?]?(?:\([^)]*\))?\{?)'
        r'|&=[-–]?(?:\d{3}|\([^)]*\)|\\)'
        r'|&\.[a-z0-9]{2}'
        r'|@-[A-Z](?:\([^)]*\))?|@[-.:]+[0O](?!\d)|@-?\d|@[-–]?\([\d/]+\)|@\+|@@\{?)',
    r'(?<running>@[=/"'
        "'"
        r'][^@]*@\{)|(?<margin>@[AILRST](?<side>[^@]*)@\{)',
    // Headings and paragraphs: the instruction stands at the start of a word.
    r'(?<titleEnd>&{1,3}\{|&[1-9a-w]&\{|\$\$\{)',
    r'(?<title>(?<![^\s])(?:&[1-9a-w]&|&{1,3}(?![#\w]*;)))',
    r'(?<paragraph>\${3,4}[^\s$]{1,8}\${3}|(?<![^\s])(?:\${1,4}|&:))',
    r'(?<remark><!--.*?-->|<[!?][^<>]*>)|(?<tag></?[A-Za-z][^<>]*>)',
  ].join('|'),
);

final _reference = RegExp(r'''<\w+\s+(?:ref|n)\s*=\s*["']([^"'<>]+)["'][^<>]*/>''');
final _cocoa = RegExp(r'^<([A-Za-z]+(?:\.\w+)*\.\d+[a-z]?)>$');

class _Layout {
  _Layout(this.result, this._decoder, this._warn);

  final ImportResult result;
  final TustepDecoder _decoder;
  final void Function(String) _warn;

  final _text = StringBuffer();
  final _marks = <({int start, int end, String type, Map<String, String> data})>[];

  /// Entries that wait for the end of the words they refer to, by apparatus.
  final _open = <String, int>{};

  /// The footnotes, if they have a file of their own.
  _Footnotes? notes;

  /// A footnote in the text that goes on in the next line.
  StringBuffer? _footnote;
  String? _ref, _number, _segment;
  int _page = 0, _passages = 0;
  bool _onlyNotes = false, _tagged = false, _comment = false, _space = false;

  /// Text without record numbers: blank lines separate the passages, which are
  /// counted, or the lines have the numbers of their records.
  void lines(List<String> lines) {
    if (_numbered(lines) case final numbered?) return records(numbered);
    for (final line in lines) {
      _record(line);
    }
    _flush();
  }

  void records(List<(String, int, String)> records) {
    for (final (number, page, text) in records) {
      // Segment files hold several texts, each under a line with its name.
      if (text.startsWith('#=')) {
        _flush();
        _segment = RegExp(r'^#=:\s*(\S+)').firstMatch(text)?[1] ?? _segment;
        continue;
      }
      _number = _segment == null ? number : '$_segment.$number';
      if (page != _page) {
        _page = page;
        _mark('page', {'n': '$page'});
      }
      if (!_tagged && text.trim().isNotEmpty) _mark('milestone', {'unit': 'line', 'n': _number!});
      _record(text);
      // Texts without marked paragraphs would be one endless passage.
      if (_text.length > 1200 && RegExp('[.!?:]["”»“«\']?\\s*\$').hasMatch('$_text')) _flush();
    }
    _flush();
  }

  void _record(String text) {
    if (text.trim().isEmpty) return _flush();
    if (_footnote case final open?) {
      final end = text.indexOf(_noteEnd);
      _join(open, end < 0 ? text : text.substring(0, end));
      if (end < 0) return;
      _closeNote();
      return _run(text.substring(_noteEnd.matchAsPrefix(text, end)!.end));
    }
    // A file with footnotes alone: each is a passage.
    final number = _noteNumber.matchAsPrefix(text);
    if (number != null && (_onlyNotes || _passages == 0 && _text.isEmpty && notes == null)) {
      _flush();
      _onlyNotes = true;
      _ref = _plainNumber(number[0]!);
      return _run(text.substring(number.end).trimLeft());
    }
    final before = _text.toString();
    if (_text.isNotEmpty && _divided.hasMatch(before) && _goesOn.hasMatch(text)) {
      _text
        ..clear()
        ..write(before.substring(0, before.length - 1));
      _warn('word divided at the end of a line joined');
    } else {
      _write(' ');
    }
    _run(text);
  }

  void _run(String text) {
    var at = 0;
    for (final m in _instruction.allMatches(text)) {
      if (m.start < at) continue;
      if (_isPrinted(text, m.start)) continue;
      _write(_comment ? '' : text.substring(at, m.start));
      at = m.end;
      if (m.namedGroup('commentEnd') != null) {
        _comment = false;
      } else if (_comment) {
        continue;
      } else if (m.namedGroup('note') != null) {
        final end = text.indexOf(_noteEnd, at);
        _footnote = StringBuffer(text.substring(at, end < 0 ? text.length : end));
        if (end < 0) return;
        _closeNote();
        at = _noteEnd.matchAsPrefix(text, end)!.end;
      } else if (m.namedGroup('noteEnd') != null) {
        _warn('end of a footnote without its beginning left out');
      } else if (m.namedGroup('recount') != null) {
        continue;
      } else if (m.namedGroup('number') case final number?) {
        final plain = _plainNumber(number), found = notes?.of(plain);
        if (found != null) {
          _afterWord({'n': plain, 'text': found});
        } else {
          _write(number);
          if (notes != null) _warn('number of a footnote that the file does not have');
        }
      } else if (m.namedGroup('comment') != null) {
        _comment = true;
        _warn('comment left out');
      } else if (m.namedGroup('apparatus') case final entry?) {
        final end = text.indexOf(RegExp(r'&[xX][xX]\{'), at);
        _entry(entry[3], text.substring(at, end < 0 ? text.length : end));
        at = end < 0 ? text.length : end + 4;
      } else if (m.namedGroup('margin') != null) {
        _mark('note', {'series': 'Margin', 'text': _plain(m.namedGroup('side')!)});
      } else if (m.namedGroup('title') != null ||
          m.namedGroup('titleEnd') != null ||
          m.namedGroup('paragraph') != null) {
        _flush();
      } else if (m.namedGroup('tag') case final tag?) {
        _tag(tag);
      } else if (m.namedGroup('skip') ?? m.namedGroup('running') case final skipped?) {
        final name = RegExp(r'^[&@$][!.&$]*[A-Za-z=-]?').firstMatch(skipped)![0]!;
        _warn(
          m.namedGroup('running') != null
              ? 'running title left out'
              : 'typesetting instruction $name left out',
        );
      }
    }
    _write(_comment ? '' : text.substring(at));
  }

  /// `^&` and `^$` are printed characters, not instructions; an even number of
  /// preceding `^` signs (such as `^^`) stands for literal carets before a real
  /// instruction.
  static bool _isPrinted(String text, int at) {
    var carets = 0;
    while (at - 1 - carets >= 0 && text[at - 1 - carets] == '^') {
      carets++;
    }
    return carets.isOdd;
  }

  void _tag(String tag) {
    final ref = _reference.firstMatch(tag)?[1] ?? _cocoa.firstMatch(tag)?[1];
    if (ref != null) {
      final name = normaliseRef(ref, result.pack.info.references);
      if (_tagged && name == _ref) return;
      _flush();
      _tagged = true;
      _ref = name;
      _marks.removeWhere((m) => m.type == 'milestone');
      return;
    }
    final name = RegExp(r'\w+').firstMatch(tag)![0]!;
    if (_block.hasMatch(name)) {
      if (!_tagged) _flush();
    } else if (name == 'br' || name == 'lb') {
      _write(' ');
    } else if (!tag.startsWith('</')) {
      _warn('tag <$name> left out');
    }
  }

  /// An apparatus entry follows the word it belongs to. If its line number is
  /// to be a range, `0-0`, it belongs to all words up to an empty entry.
  void _entry(String apparatus, String text) {
    if (text.isEmpty || text == r'\') {
      final open = _open.remove(apparatus);
      if (open != null && open < _marks.length) {
        final m = _marks[open];
        _marks[open] = (start: m.start, end: _text.length, type: m.type, data: m.data);
      }
      return;
    }
    // 00 and 0-0 stand for line numbers that only typesetting fills in.
    final entry = _plain(text.replaceFirst(RegExp(r'(?<!\d)(?:00|0-0)(?!\d)_?'), ''));
    if (RegExp(r'(?<!\d)0-0(?!\d)').hasMatch(text)) _open[apparatus] = _marks.length;
    _afterWord({'series': 'Apparatus $apparatus', 'text': entry});
  }

  static final _noteEnd = RegExp(r'(?<!\^)(?:@F-|(?<!%\d)%0%0\{)');

  void _closeNote() {
    final text = _plain('$_footnote');
    _footnote = null;
    if (text.isNotEmpty) _afterWord({'text': text});
  }

  /// A note on the word before.
  void _afterWord(Map<String, String> data) {
    final word = RegExp(r'\S+\s*$').firstMatch('$_text')?.start ?? 0;
    _marks.add((start: word, end: _text.length, type: 'note', data: data));
  }

  String _plain(String text) {
    final kept = text.replaceAllMapped(
      _instruction,
      (m) =>
          _isPrinted(text, m.start) || (m as RegExpMatch).namedGroup('number') != null ? m[0]! : '',
    );
    return _decoder.decodeIsolated(kept).replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  void _mark(String type, Map<String, String> data) =>
      _marks.add((start: _text.length, end: _text.length, type: type, data: data));

  void _write(String notation) {
    for (final part in _decoder.decode(notation).split(RegExp(r'(?<=\s)|(?=\s)'))) {
      if (part.trim().isNotEmpty) {
        _ref ??= _number;
        _text.write(part);
        _space = false;
      } else if (part.isNotEmpty && _text.isNotEmpty && !_space) {
        _text.write(' ');
        _space = true;
      }
    }
  }

  void _flush() {
    if (_footnote != null) {
      _warn('footnote without its end');
      _closeNote();
    }
    _decoder.reset();
    final text = _text.toString().trimRight();
    if (text.isNotEmpty) {
      _passages++;
      final at = addPassage(
        result.pack,
        _ref ?? '$_passages',
        text,
        marks: [
          for (final m in _marks) ...[m.start, m.end],
        ],
      );
      for (final (i, m) in _marks.indexed) {
        final start = at[2 * i], end = at[2 * i + 1];
        result.pack.annotations.add(Annotation(m.type, start, end < start ? start : end, m.data));
      }
      _marks.clear();
    } else {
      // Nothing is lost: pages and entries wait for the next words.
      for (final (i, m) in _marks.indexed) {
        _marks[i] = (start: 0, end: 0, type: m.type, data: m.data);
      }
    }
    _open.clear();
    _text.clear();
    _ref = null;
  }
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
