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
ImportResult importTustep(
  String source,
  PackInfo info, {
  TustepCodes? codes,
  Map<String, String> entities = const {},
}) {
  final warnings = <String, int>{};
  void warn(String w) => warnings.update(w, (n) => n + 1, ifAbsent: () => 1);

  final records = isTustepExchange(source) ? readTustepExchange(source) : null;
  // No record contains a line break: control characters are coded.
  var text = records == null ? source : records.map((r) => r.text).join('\n');
  final converted = records == null && isUnicodeExport(source);
  if (converted) text = fromUnicodeExport(text);
  codes ??= TustepCodes();
  if (codes.tags.isNotEmpty) {
    text = text.replaceAllMapped(RegExp('<[^<>]*>'), (m) => codes!.tags[m[0]] ?? m[0]!);
  }
  final decoder = TustepDecoder(codes, warn, converted: converted);

  final ImportResult result;
  if (RegExp(r'<text[\s>]').hasMatch(text)) {
    // A printed & must not look like the start of an entity.
    result = importTei(decoder.decode(text.replaceAll('^&', '&amp;')), info, entities: entities);
  } else {
    if (_isBible(text)) info = PackInfo.fromJson({...info.toJson(), 'references': 'bible'});
    final layout = _Layout(ImportResult(PackBuilder(info)), decoder, warn);
    if (records != null) {
      final texts = text.split('\n');
      layout.records([
        for (final (i, r) in records.indexed) (recordNumber(r.page, r.line), r.page, texts[i]),
      ]);
    } else {
      layout.lines(text.replaceAll('\uFEFF', '').split(RegExp(r'\r?\n')));
    }
    result = layout.result;
  }
  warnings.forEach((w, n) => result.warnings.update(w, (v) => v + n, ifAbsent: () => n));
  return result;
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
  String? _ref, _number, _segment;
  int _page = 0, _passages = 0;
  bool _tagged = false, _comment = false, _space = false;

  /// Text without record numbers: blank lines separate the passages, which are
  /// counted. If every line starts with a number such as `12.7`, as in an
  /// export made for reading, these are the records.
  void lines(List<String> lines) {
    final numbered = RegExp(r'^\s*(\d+)\.(\d+(?:/\d+)?)(?:\s+(.*))?$');
    final filled = lines.where((l) => l.trim().isNotEmpty).toList();
    if (filled.isNotEmpty && filled.every(numbered.hasMatch)) {
      return records([
        for (final m in filled.map((l) => numbered.firstMatch(l)!))
          ('${m[1]}.${m[2]}', int.parse(m[1]!), m[3] ?? ''),
      ]);
    }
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
    final before = _text.toString();
    if (_text.isNotEmpty &&
        RegExp(r'\p{L}-$', unicode: true).hasMatch(before) &&
        RegExp(r'^(?!(?:und|oder|bzw|et|and|or)\b)\^?\p{Ll}', unicode: true).hasMatch(text)) {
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

  /// `^&` and `^$` are printed characters, not instructions.
  static bool _isPrinted(String text, int at) => at > 0 && text[at - 1] == '^';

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
    final word = RegExp(r'\S+\s*$').firstMatch('$_text')?.start ?? 0;
    _marks.add((
      start: word,
      end: _text.length,
      type: 'note',
      data: {'series': 'Apparatus $apparatus', 'text': entry},
    ));
  }

  String _plain(String text) {
    final kept = text.replaceAllMapped(_instruction, (m) => _isPrinted(text, m.start) ? m[0]! : '');
    return _decoder.decode(kept).replaceAll(RegExp(r'\s+'), ' ').trim();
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
