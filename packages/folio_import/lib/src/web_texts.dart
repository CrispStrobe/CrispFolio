import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart' show XmlDefaultEntityMapping;

import 'report.dart';
import 'tokenise.dart';

/// A page of a text on the web. [part] is the book, if the text has several.
typedef TextPage = ({String? part, String text});

/// Imports a text of The Latin Library as gathered by the Classical Language
/// Toolkit. Its pages have no common form, so the numbers are found by what
/// they look like. Where there are none, lines or paragraphs are counted.
ImportResult importLatinLibrary(Iterable<TextPage> pages, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  for (final (:part, :text) in pages) {
    final lines = _body(text);
    if (lines.isEmpty) {
      result.warn('empty page left out');
      continue;
    }
    final before = result.pack.passageCount;
    for (final (:ref, :text) in _isVerse(lines) ? _verses(lines) : _sections(lines, result)) {
      if (wordPattern.hasMatch(text)) {
        addPassage(result.pack, [?part, ref].join('.'), text);
      }
    }
    if (result.pack.passageCount == before) result.warn('page without a text left out');
  }
  return result;
}

typedef _Piece = ({String ref, String text});

/// The lines of the text, without the title, the links to its parts and the
/// foot of the page.
List<String> _body(String text) {
  final lines = [for (final l in text.split('\n')) l.replaceAll(RegExp(r'\s+'), ' ').trim()];
  if (lines.where((l) => l.isNotEmpty).length == 1) {
    // Some pages lost their line breaks, but not the spaces around them.
    lines
      ..clear()
      ..addAll(text.split(RegExp(r'\s{3,}')).map((l) => l.trim()));
  }
  final foot = lines.lastIndexWhere(
    (l) => l.length < 90 && (l.contains('The Latin Library') || l.contains('The Classics ')),
  );
  if (foot >= 0) {
    var end = lines.indexWhere((l) => l.contains('The Latin Library') && l.length < 90, foot - 2);
    if (end < 0) end = foot;
    // Links to the author stand right above it.
    for (var i = 0; i < 3 && end > 0; i++) {
      if (lines[end - 1].isEmpty || lines[end - 1].length > 40) break;
      end--;
    }
    lines.length = end;
  }
  // The first line is the title of the page in the browser.
  final body = [
    for (final l in lines.skip(lines.indexWhere((l) => l.isNotEmpty) + 1))
      if (l.isNotEmpty && !_isRowOfNumbers(l)) l,
  ];
  // Several numbers one below the other are links to the chapters.
  bool alone(int i) => i >= 0 && i < body.length && _alone.hasMatch(body[i]);
  return [
    for (final (i, l) in body.indexed)
      if (!alone(i) || !(alone(i - 1) || alone(i + 1))) l,
  ];
}

final _alone = RegExp(r'^(?:\d{1,3}[a-z]?|[IVXLC]+)\.?$');

bool _isRowOfNumbers(String l) =>
    RegExp(r'^(?:(?:\d+[a-z]?|[IVXLC]+)\.?(?:[\s|-]+|$)){3,}$').hasMatch(l);

final _endNumber = RegExp(r'^(.*\D)\s(\d{1,4})$');

bool _isVerse(List<String> lines) {
  final long = [for (final l in lines) l.length]..sort();
  if (lines.length < 8 || long[lines.length * 9 ~/ 10] > 85) return false;
  // Prose with a short number at the start of each line has other marks.
  final marked = lines.where((l) => RegExp(r'^\[?\s*\d+[\s.\]]').hasMatch(l)).length;
  return marked < lines.length / 4;
}

/// Counts verses, and trusts the numbers that stand at the end of some.
Iterable<_Piece> _verses(List<String> lines) sync* {
  // Poems of a book: numbers that go up, alone on a line or before a title.
  final poems = <int, int>{};
  var last = 0;
  for (final (i, l) in lines.indexed) {
    final n = _roman(l) ?? _roman(_beforeTitle.firstMatch(l)?[1] ?? '') ?? int.tryParse(l);
    if (n == null || n <= last || n > last + 3) continue;
    // A first poem without a number.
    if (last == 0 && n > 1 && i > 0) poems[0] = 1;
    poems[i] = last = n;
  }
  if (poems.length < 2) poems.clear();

  var poem = 0, number = 0, previous = 0;
  final waiting = <String>[];
  Iterable<_Piece> flush() sync* {
    final first = number - waiting.length + 1;
    for (final (i, l) in waiting.indexed) {
      yield (ref: poem == 0 ? '${first + i}' : '$poem.${first + i}', text: l);
    }
    waiting.clear();
  }

  // Titles stand before the first verse, in capitals.
  final start = lines.indexWhere((l) => l != l.toUpperCase());
  for (final (i, l) in lines.indexed) {
    if (poems[i] case final n?) {
      yield* flush();
      poem = n;
      number = previous = 0;
      if (i > 0 || _roman(l) != null) continue;
    }
    if (i < start) continue;
    number++;
    final m = _endNumber.firstMatch(l);
    if (m == null) {
      waiting.add(l);
      continue;
    }
    waiting.add(m[1]!.trim());
    final given = int.parse(m[2]!);
    // Off by a few because of headings or missing lines; else not a count.
    if (given > previous && (given - number).abs() <= 12 && given - previous >= waiting.length) {
      number = given;
    }
    yield* flush();
    previous = number;
  }
  yield* flush();
}

final _beforeTitle = RegExp(r'^([IVXLC]+)\.? \D{3,50}$');
final _romanAlone = RegExp(r'^(?:(?:CAPUT|CAPVT|CAP\.?|Cap\.|LIBER|Liber)\s+)?([IVXLCDM]+)\.?$');

int? _roman(String l) {
  final digits = _romanAlone.firstMatch(l)?[1] ?? '';
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100, 'D': 500, 'M': 1000};
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    final v = values[digits[i]]!;
    sum += i + 1 < digits.length && values[digits[i + 1]]! > v ? -v : v;
  }
  return sum == 0 ? null : sum;
}

/// A way to write the numbers of chapters and sections in prose.
typedef _Way = ({RegExp sign, int? Function(Match m) number});

final List<_Way> _ways = [
  (sign: RegExp(r'\[\s*(\d{1,4})\w?\.?\s*\]'), number: _digits),
  (sign: RegExp(r'\{\s*(\d{1,4})\s*\}'), number: _digits),
  (sign: RegExp(r'\[\s*([IVXLC]+)\.?\s*\]'), number: _romans),
  (
    sign: RegExp(
      r'^(?:(?:CAPUT|CAPVT|CAP\.?|Cap\.?|Caput)\s+(?=[IVXLC\d]))?([IVXLC]+|(?<=^C[Aa]\S*\s+)\d+)(?:\.(?=\s|$)|$)',
      multiLine: true,
    ),
    number: _romans,
  ),
  (sign: RegExp(r'^(?:Cap\.\s*)?(\d{1,4})[.)]?(?=\s|$)', multiLine: true), number: _digits),
  // Numbers in running text only count if they go up one by one.
  (sign: RegExp(r'(?<![\d.,])\b(\d{1,3})\.?(?=\s[^\d\s])'), number: _digits),
];

int? _digits(Match m) => int.parse(m[1]!);
int? _romans(Match m) => _roman(m[1]!) ?? int.tryParse(m[1]!);

final _places = RegExp(
  r'(?:^|\[)\s*(?:Dig\.\s*)?(\d+(?:\.\d+)+)(?:pr)?\.?\s*(?:\]|(?=\s)|$)',
  multiLine: true,
);

typedef _Mark = ({int start, int end, String ref});

Iterable<_Piece> _sections(List<String> lines, ImportResult result) sync* {
  final text = lines.join('\n');
  // Whole places such as 1.2.3 need no guessing.
  var marks = <_Mark>[
    for (final m in _places.allMatches(text)) (start: m.start, end: m.end, ref: m[1]!),
  ];
  if (marks.length < 3) {
    marks = _numbered(text);
  }
  if (marks.isEmpty) {
    result.warn('page without numbers: its paragraphs are counted');
    var n = 0;
    for (final l in lines) {
      if (l == l.toUpperCase()) continue;
      yield (ref: '${++n}', text: l);
    }
    return;
  }
  // The same number can be a mark of two kinds.
  var last = 0;
  marks = [
    for (final m in marks)
      if (m.start >= last)
        if ((last = m.end) >= 0) m,
  ];
  for (final (i, m) in marks.indexed) {
    final end = i + 1 < marks.length ? marks[i + 1].start : text.length;
    yield (ref: m.ref, text: text.substring(m.end, end).replaceAll(RegExp(r'\s+'), ' ').trim());
  }
}

/// Finds numbers that go up one by one. If those of one kind begin again where
/// those of another go on, they are sections of its chapters.
List<_Mark> _numbered(String text) {
  ({List<({int start, int end, int n})> marks, int runs})? outer, inner, beside;
  for (final (:sign, :number) in _ways) {
    final marks = <({int start, int end, int n})>[];
    var runs = 0, seen = 0;
    for (final m in sign.allMatches(text)) {
      final n = number(m);
      if (n == null) continue;
      seen++;
      final last = marks.lastOrNull?.n ?? 0;
      if (n == last + 1 || last > 0 && n > last && n < last + 4) {
        if (marks.isEmpty) runs = 1;
        marks.add((start: m.start, end: m.end, n: n));
      } else if (n == 1 && last > 0) {
        runs++;
        marks.add((start: m.start, end: m.end, n: n));
      } else if (marks.isEmpty && n < 400) {
        runs = 1;
        marks.add((start: m.start, end: m.end, n: n));
      }
    }
    if (marks.length < 3 || marks.length < seen * 0.4 || marks.length < runs * 1.5) continue;
    final found = (marks: marks, runs: runs);
    if (outer == null) {
      outer = found;
    } else if (outer.runs == 1 && runs > 1 && marks.length > outer.marks.length) {
      inner = found;
      break;
    } else if (runs == 1 && outer.runs > 1 && marks.length < outer.marks.length) {
      inner = outer;
      outer = found;
      break;
    } else if (runs == 1 && outer.runs == 1 && marks.length != outer.marks.length) {
      beside ??= found;
    }
  }
  if (outer == null) return const [];
  // In Cicero, the sections do not begin again with each chapter.
  if (inner == null && beside != null) {
    (outer, inner) = beside.marks.length > outer.marks.length ? (outer, beside) : (beside, outer);
  }
  if (inner == null) {
    var run = outer.marks.first.n == 1 ? 0 : 1;
    return [
      for (final m in outer.marks)
        (
          start: m.start,
          end: m.end,
          ref: outer.runs == 1 ? '${m.n}' : '${m.n == 1 ? ++run : run}.${m.n}',
        ),
    ];
  }
  final chapters = outer.marks,
      all = [...chapters, ...inner.marks]..sort((a, b) => a.start.compareTo(b.start));
  final isChapter = {for (final c in chapters) c.start};
  var chapter = 0;
  return [
    for (final m in all)
      if (isChapter.contains(m.start))
        (start: m.start, end: m.end, ref: '${chapter = m.n}')
      else
        (start: m.start, end: m.end, ref: '$chapter.${m.n}'),
  ];
}

final _tag = RegExp(r'<(/?)([A-Za-z][A-Za-z0-9]*)\b([^>]*)>');
final _place = RegExp(
  r'^(?:(?:[A-Za-z]+|[IVXLC]+)\.)?\d+[A-Za-z]?(?:\.(?:\d+[A-Za-z]?|[a-z]{3,6}\.?))*$',
);
final _notPlace = RegExp(r'^(?:p|P|T|ref|note|cnote)\d');

String? _attribute(String attributes, String name) =>
    RegExp('\\b$name\\s*=\\s*"([^"]*)"', caseSensitive: false).firstMatch(attributes)?[1];

/// Imports a text of LacusCurtius, the site of Bill Thayer. The anchors of his
/// pages name chapter and section, or the verse. The pages of the printed
/// edition are kept, the notes of the site are left out.
ImportResult importLacusCurtius(Iterable<TextPage> pages, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  for (final page in pages) {
    final html = page.text.replaceAll(
      // What the pointer shows has tags of its own inside.
      RegExp(
        r'<!--.*?-->|<(SCRIPT|STYLE)\b.*?</\1>|\bon\w+\s*=\s*"[^"]*"',
        dotAll: true,
        caseSensitive: false,
      ),
      ' ',
    );
    final before = result.pack.passageCount;
    final first = _tag.allMatches(html).where((m) => _placeOf(m) != null).firstOrNull?.start ?? 0;
    final foot = html.indexOf(RegExp(r'Images\s+with\s+borders|CLASS="help_bar"'), first);
    _readPage(foot < 0 ? html : html.substring(0, foot), page.part, result);
    if (result.pack.passageCount == before) result.warn('page without numbered text left out');
  }
  return result;
}

void _readPage(String html, String? part, ImportResult result) {
  final pack = result.pack, text = StringBuffer();
  final leaves = <({int at, String type, Map<String, String> data})>[];
  // Places in the edition of Stephanus. If there are no others, they are used.
  final byStephanus = !_tag.allMatches(html).any((m) => _placeOf(m) != null);
  String? ref;
  // What is inside of these is not text: the end of which is waited for.
  String? hidden;
  var depth = 0, from = 0;

  void flush() {
    String plain(String s) => _entities(s).replaceAll(RegExp(r'\s+'), ' ').trimLeft();
    // Some numbers stand beside their anchor.
    final own = RegExp('^${RegExp.escape(ref?.split('.').last ?? '')}[.)]? ');
    final whole = plain('$text').replaceFirst(own, '').replaceAll('❦', '').trimRight();
    if (ref != null && wordPattern.hasMatch(whole)) {
      final at = addPassage(
        pack,
        [?part, ref].join('.'),
        whole,
        marks: [for (final l in leaves) plain('$text'.substring(0, l.at)).length],
      );
      for (final (i, l) in leaves.indexed) {
        pack.annotations.add(Annotation(l.type, at[i], at[i], l.data));
      }
      leaves.clear();
    }
    text.clear();
  }

  for (final m in _tag.allMatches(html)) {
    if (hidden == null && ref != null) text.write(html.substring(from, m.start));
    from = m.end;
    final closing = m[1] == '/', name = m[2]!.toUpperCase(), attributes = m[3]!;
    if (hidden != null) {
      // The number of a chapter can stand in its title.
      if (_placeOf(m) case final place? when hidden.startsWith('H')) {
        flush();
        ref = place;
      }
      if (name == hidden) depth += closing ? -1 : 1;
      // Paragraphs are often not closed; the next one ends them.
      if (depth == 0 ||
          hidden == 'P' && !closing && name.startsWith(RegExp('P|H|DIV')) ||
          hidden.startsWith('H') && (closing ? name.startsWith('H') : name == 'P')) {
        hidden = null;
      } else {
        continue;
      }
    }
    if (closing) {
      if (name == 'P' || name == 'DIV') text.write(' ');
      continue;
    }
    final kind = _attribute(attributes, 'CLASS') ?? '';
    if (kind.contains('footer') || kind == 'endnotes') break;
    if (name == 'A') {
      if ((_attribute(attributes, 'NAME') ?? _attribute(attributes, 'ID')) == 'endnotes') break;
      final stephanus = RegExp(r'^T(\d+[a-f]?)$').firstMatch(_attribute(attributes, 'NAME') ?? '');
      final place = _placeOf(m) ?? (byStephanus && stephanus != null ? stephanus[1] : null);
      if (place != null) {
        flush();
        ref = place;
      } else if (stephanus != null && ref != null) {
        final data = {'unit': 'section', 'n': stephanus[1]!};
        leaves.add((at: text.length, type: 'milestone', data: data));
      }
      // The number itself, and links to notes and to the translation.
      final silent = RegExp(r'^(?:T?(?:sub)?sec|chapter|linenum|verse|ref|note|translation)');
      if (silent.hasMatch(kind) || place != null) {
        hidden = 'A';
        depth = 1;
      }
    } else if (kind.contains('pagenum')) {
      final end = html.indexOf('</', m.end);
      final n = end < 0 ? null : RegExp(r'\d+').firstMatch(html.substring(m.end, end))?[0];
      if (n != null) {
        leaves.add((at: text.length, type: 'page', data: {'n': n}));
      }
      hidden = name;
      depth = 1;
    } else if (RegExp(r'^H\d$').hasMatch(name) ||
        ref != null && RegExp('apparatus|critical_note|headerbox|contents').hasMatch(kind)) {
      hidden = name;
      depth = 1;
    } else if (const {'P', 'BR', 'DIV', 'BLOCKQUOTE', 'LI'}.contains(name)) {
      text.write(' ');
    }
  }
  flush();
}

/// The place that an anchor of the text names, or null for other tags.
String? _placeOf(Match tag) {
  if (tag[1] == '/' || tag[2]!.toUpperCase() != 'A') return null;
  // A note has the number of its place too, and leads back there.
  if (RegExp(r'#[^"]*-ref\s*"').hasMatch(tag[3]!)) return null;
  final anchor = _attribute(tag[3]!, 'NAME') ?? _attribute(tag[3]!, 'ID');
  if (anchor == null || !_place.hasMatch(anchor) || _notPlace.hasMatch(anchor)) return null;
  return anchor.replaceFirst(RegExp(r'\.$'), '');
}

const _entity = XmlDefaultEntityMapping.html();

String _entities(String s) => s.contains('&') ? _entity.decode(s).replaceAll('\u00AD', '') : s;
