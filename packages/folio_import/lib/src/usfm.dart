import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports a Bible in USFM, the format of most Bible translators and of
/// eBible.org. Each of [files] holds one book or several.
///
/// Notes and headings become annotations, words that the translators added get
/// the layer `supplied`, and Strong's numbers the layer `strong` if [strongs]
/// is set. Some editions carry numbers guessed by a program: leave those out.
/// The title of a psalm becomes verse 0 where the edition does not count it.
/// With [lemmas], dictionary forms and codes for the form of words are read too.
ImportResult importUsfm(
  Iterable<String> files,
  PackInfo info, {
  bool strongs = true,
  bool lemmas = false,
}) {
  final reader = _UsfmReader(ImportResult(PackBuilder(info)), strongs: strongs, lemmas: lemmas);
  for (final file in files) {
    reader.read(file.replaceFirst('\uFEFF', ''));
  }
  return reader.result;
}

/// How a Bible counts its verses, judged by its psalms: `eng`, `vul`, `lxx`, or
/// null for the Hebrew way. [files] as for [importUsfm].
String? guessNumbering(Iterable<String> files, String language) {
  final last = <int, int>{};
  for (final file in files) {
    if (!RegExp(r'\\id\s+PSA').hasMatch(file)) continue;
    var chapter = 0;
    for (final m in RegExp(r'\\([cv])\s+(\d+)').allMatches(file)) {
      final n = int.parse(m[2]!);
      m[1] == 'c' ? chapter = n : last[chapter] = n;
    }
  }
  return numberingOf(last, language);
}

/// The same from the last verse of each psalm.
String? numberingOf(Map<int, int> last, String language) {
  // Greek and Latin join Psalms 9 and 10, so that 22 is the short 23.
  if ((last[22] ?? 99) < 10) return language.startsWith('gr') ? 'lxx' : 'vul';
  return last[3] == 9 ? null : 'eng';
}

/// Parts of a USFM project that are not books of the Bible.
const _notBooks = {
  'FRT', 'BAK', 'OTH', 'INT', 'CNC', 'GLO', 'TDX', 'NDX', //
  'XXA', 'XXB', 'XXC', 'XXD', 'XXE', 'XXF', 'XXG',
};

/// Paragraph marks whose line is a heading.
final _headings = RegExp(r'^(mte?|ms|s|sp|qa)\d?$');

/// Lines about the file: names of the book, encoding, remarks.
final _about = RegExp(r'^(ide|h|toc|toca|rem|sts|usfm|cl|cp|cd|ip|is|iot|io|imt|im|ie|iex|ib)\d?$');

/// Lists of parallel passages below a heading.
final _parallels = RegExp(r'^(r|mr|sr)$');

class _UsfmReader {
  _UsfmReader(this.result, {required this.strongs, required this.lemmas});

  final ImportResult result;
  final bool strongs, lemmas;

  static final _marker = RegExp(r'\\(\+?)([a-z]+-?[a-z]*\d*)(\*| ?)');

  String? _ref;
  final _text = StringBuffer();
  final _fixed = <FixedToken>[];
  final _notes = <(int, String)>[];

  /// Headings and how much of the verse stands before them.
  final _heads = <(int, String)>[];

  void read(String source) {
    var book = '', chapter = '', added = false, collecting = '';
    final aside = StringBuffer();
    // What the plain text after a marker is: verse, heading, about, note.
    var mode = 'about';

    void endAside() {
      final text = _tidy(aside.toString());
      aside.clear();
      if (text.isEmpty) return;
      if (mode != 'heading') return;
      _heads.add((_ref == null ? 0 : _text.toString().trimRight().length, text));
    }

    final marks = _marker.allMatches(source).toList();
    for (final (i, m) in marks.indexed) {
      final name = m[2]!, closes = m[3] == '*';
      var text = source.substring(m.end, i + 1 < marks.length ? marks[i + 1].start : source.length);

      if (collecting.isNotEmpty) {
        // Inside a note: keep its words, not the place it names.
        if (closes && name == collecting) {
          final note = _tidy(aside.toString());
          aside.clear();
          if (collecting != 'x' && note.isNotEmpty) _notes.add((_text.length, note));
          collecting = '';
          if (mode == 'verse') _write(text, added: added);
        } else if (!const {'f', 'fr', 'fe', 'xo'}.contains(name)) {
          aside.write(text.split('|').first);
        }
        continue;
      }
      switch (name) {
        case 'f' || 'fe' || 'x' || 'ef' when !closes:
          collecting = name;
          if (mode == 'heading') endAside();
        case 'id':
          _flush();
          book = text.trim().split(RegExp(r'\s')).first.toUpperCase();
          mode = 'about';
        case _ when book.isEmpty || _notBooks.contains(book):
          break;
        case 'c':
          endAside();
          _flush();
          chapter = text.trim().split(RegExp(r'\s')).first;
          mode = 'about';
        case 'v':
          endAside();
          _flush();
          final number = RegExp(r'^\s*(\d+)([a-z]?)(?:[-–,]\S*)?\s*').firstMatch(text);
          if (number == null) {
            result.warn('verse without a number');
            continue;
          }
          if (number[0]!.contains(RegExp('[-–,]'))) result.warn('several verses in one');
          _ref = '$book.$chapter.${number[1]}${number[2]}';
          mode = 'verse';
          // The number in the Hebrew text, printed before the verse.
          text = text
              .substring(number.end)
              .replaceFirst(RegExp(r'^\s*[\[(]\d+[:,]\d+[\])]\s*'), '');
          _write(text, added: added);
        case 'd':
          endAside();
          if (_ref == null || mode != 'verse') {
            _flush();
            _ref = '$book.$chapter.0';
          }
          mode = 'verse';
          _write(text, added: added);
        case 'w' when mode == 'verse':
          if (closes) {
            _write(text, added: added);
            continue;
          }
          final parts = text.split('|');
          final number = parts.length > 1 && strongs
              ? (RegExp(
                  r'strong="([GH]\d+[a-z]?(?: [GH]\d+[a-z]?)*)',
                ).firstMatch(parts[1])?.group(1))
              : null;
          String? about(String name) => parts.length > 1 && lemmas
              ? RegExp('\\b$name="([^"]+)"').firstMatch(parts[1])?.group(1)
              : null;
          _write(
            parts.first,
            added: added,
            strong: number,
            more: {'lemma': ?about('lemma'), 'morph': ?about('x-morph')},
          );
        case _ when _headings.hasMatch(name):
          endAside();
          mode = 'heading';
          aside.write(text);
        case _ when _parallels.hasMatch(name):
          endAside();
          mode = 'parallels';
          result.warn('list of parallel passages');
        case _ when _about.hasMatch(name):
          endAside();
          mode = 'about';
        case _:
          if (name == 'add') added = !closes;
          if (mode == 'verse') {
            // Lines and paragraphs separate words, styles do not.
            if (!closes && _paragraph.hasMatch(name)) _text.write(' ');
            _write(text.split('|').first, added: added);
          } else if (mode == 'heading' && !_paragraph.hasMatch(name)) {
            aside.write(text.split('|').first);
          } else if (_paragraph.hasMatch(name)) {
            endAside();
            // A verse goes on after a heading.
            mode = _ref == null ? 'about' : 'verse';
            if (_ref != null) {
              _text.write(' ');
              _write(text, added: added);
            }
          }
      }
    }
    endAside();
    _flush();
  }

  static final _paragraph = RegExp(
    r'^(p|m|po|pr|cls|pmo|pm|pmc|pmr|pi|mi|nb|pc|ph|b|q|qr|qc|qm|qd|li|lh|lf|lim|tr|tc|th)\d?$',
  );

  void _write(
    String text, {
    required bool added,
    String? strong,
    Map<String, String> more = const {},
  }) {
    final at = _text.length;
    _text.write(text);
    if (!added && strong == null && more.isEmpty) return;
    for (final w in wordPattern.allMatches(text)) {
      _fixed.add((
        start: at + w.start,
        end: at + w.end,
        layers: {'strong': ?strong, ...more, if (added) 'supplied': 'yes'},
      ));
    }
  }

  static String _tidy(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  void _flush() {
    final ref = _ref;
    _ref = null;
    final raw = _text.toString();
    _text.clear();
    final fixed = [..._fixed], notes = [..._notes];
    // A heading behind the last word belongs to the next verse.
    final end = raw.trimRight().length;
    final heads = [
      for (final h in _heads)
        if (end == 0 || h.$1 < end) h.$2,
    ];
    final later = [
      for (final h in _heads)
        if (end > 0 && h.$1 >= end) (0, h.$2),
    ];
    _fixed.clear();
    _notes.clear();
    if (ref == null) return;
    _heads
      ..clear()
      ..addAll(later);
    // Close up spaces, and move everything that points into the text along.
    final text = StringBuffer(), place = List.filled(raw.length + 1, 0);
    for (var i = 0; i < raw.length; i++) {
      place[i] = text.length;
      if (raw[i].trim().isEmpty && raw[i] != '\u00A0') {
        final next = raw.substring(i).trimLeft();
        final before = text.isEmpty || place[i] > 0 && text.toString().endsWith(' ');
        if (before || next.isEmpty || RegExp('^[,.;:!?)]').hasMatch(next)) continue;
        text.write(' ');
      } else {
        text.write(raw[i]);
      }
    }
    place[raw.length] = text.length;
    final printed = text.toString();
    if (!wordPattern.hasMatch(printed)) {
      if (printed.trim().isEmpty) result.warn('verse without text');
      return;
    }
    final pack = result.pack, first = pack.tokenCount;
    final marks = addPassage(
      pack,
      ref,
      printed,
      fixed: [for (final f in fixed) (start: place[f.start], end: place[f.end], layers: f.layers)],
      marks: [for (final n in notes) place[n.$1]],
    );
    for (final head in heads) {
      pack.annotations.add(Annotation('head', first, first, {'text': head}));
    }
    for (final (i, mark) in marks.indexed) {
      final at = mark > first ? mark - 1 : first;
      pack.annotations.add(Annotation('note', at, at + 1, {'text': notes[i].$2}));
    }
  }
}
