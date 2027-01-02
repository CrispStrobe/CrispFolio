import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';
import 'vetera_novis.dart' show headingNumber, nameParts;

/// Imports a plain text of Project Gutenberg. What the project puts before and
/// after the text, its notes on who made it and the table of contents are left
/// out. Books, chapters and sections are told by their headings, so that a
/// paragraph is cited as `2.4.1`: the first of the fourth chapter of the second
/// book. Verses keep their lines.
ImportResult importGutenberg(String source, PackInfo info) {
  if (info.id == 'spiritual-texts.pg2526') return _johnston(_blocks(source), info);
  final blocks = _withoutContents(_blocks(source));
  // A numeral alone is a chapter only where nothing else is called one.
  final chapters = blocks.indexWhere(
    (b) => const {'chapter', 'section'}.contains(_heading(b)?.kind),
  );
  final counted = {
    for (final b in chapters < 0 ? blocks : blocks.take(chapters)) ?_numeralOf(b)?.number,
  };
  final numerals = counted.containsAll(const [1, 2, 3]);
  final whole = _Part('', '', '');
  final open = <_Part>[whole];
  // Where the text stood before an introduction or the like in between.
  var left = const <_Part>[];
  for (final (i, block) in blocks.indexed) {
    final part = open.last;
    var h = _heading(block, numerals: numerals);
    // A list of parts in a sentence is no heading, and neither is the title.
    if (i == 0 && h?.rank == 'around') h = null;
    if (h != null) {
      final same = open.indexWhere((p) => p.rank == h!.rank);
      final back = left.indexWhere((p) => p.rank == h!.rank);
      if (h.rank == 'around' && !h.isInside) {
        // A preface belongs to the book that has just begun, or to the whole.
        if (!part.isEmpty || part.number == null) {
          if (open.any((p) => p.number != null)) left = [...open];
          open.length = 1;
        }
      } else if (same > 0) {
        open.length = same;
      } else if (back > 0 && h.number != 1) {
        // Move only the intervening branch. The saved branch can be the
        // parent of the chapter we just resumed and must stay attached.
        if (back > 1 && open.length > 1 && open[1] != left[1]) {
          left[back - 1].parts.add(whole.parts.removeLast());
        }
        open
          ..clear()
          ..addAll(left.take(back));
        left = const [];
      } else if (h.rank != 'around') {
        open.removeWhere((p) => p.rank == 'around' && p.kind != 'notes');
      }
      open.last.parts.add(h);
      open.add(h);
    } else if (part != whole &&
        part.isEmpty &&
        (_isTitle(block) || part.isBare && block.length < 100 && !_closed.hasMatch(block))) {
      part.heading += '\n${_line(block)}';
    } else {
      part.blocks.add(block);
    }
  }

  _prune(whole);
  final result = ImportResult(PackBuilder(info));
  _add(result.pack, whole, '');
  return result;
}

/// Leaves out parts without text. Their headings go to the next one.
void _prune(_Part part) {
  part.parts.forEach(_prune);
  for (var i = part.parts.length - 1; i >= 0; i--) {
    final p = part.parts[i];
    if (!p.isEmpty) continue;
    part.parts.removeAt(i);
    if (i < part.parts.length && !part.parts[i].heading.startsWith(p.heading)) {
      part.parts[i].heading = '${p.heading}\n${part.parts[i].heading}';
    }
  }
}

void _add(PackBuilder pack, _Part part, String path) {
  final names = nameParts([for (final p in part.parts) (kind: p.kind, heading: p.numbered)]);
  for (final (i, p) in part.parts.indexed) {
    final only = part.parts.where((other) => other.kind == p.kind).length == 1;
    if (only && p.rank == 'around') names[i] = p.kind;
  }
  final before = path.isEmpty && part.parts.isNotEmpty ? 'front.' : path;
  // Next to chapters 1 and 2, paragraphs 1 and 2 would be taken for them.
  final sign = part.parts.isNotEmpty && path.isNotEmpty ? 'p' : '';
  final heads = [if (part.heading.isNotEmpty) part.heading];
  String? page;
  var n = 0;
  void head() {
    final at = pack.tokenCount;
    if (page case final p?) pack.annotations.add(Annotation('page', at, at, {'n': p}));
    if (heads.isNotEmpty) {
      pack.annotations.add(Annotation('head', at, at, {'text': heads.join('\n')}));
    }
    heads.clear();
    page = null;
  }

  for (final (i, block) in part.blocks.indexed) {
    if (_page.firstMatch(block) case final m? when m[0] == block) {
      page = m[1];
      continue;
    }
    if (_isTitle(block) && i + 1 < part.blocks.length) {
      heads.add(_line(block));
      continue;
    }
    // Printed page numbers in the text become marks.
    final marks = <(int, String)>[], out = StringBuffer();
    var from = 0;
    for (final m in _page.allMatches(block)) {
      out.write(block.substring(from, m.start));
      marks.add((out.length, m[1]!));
      from = m.end;
      if (out.isEmpty || '$out'.endsWith(' ')) {
        while (from < block.length && block[from] == ' ') {
          from++;
        }
      }
    }
    out.write(block.substring(from));
    head();
    final at = addPassage(pack, '$before$sign${++n}', '$out', marks: [for (final m in marks) m.$1]);
    for (final (k, token) in at.indexed) {
      pack.annotations.add(Annotation('page', token, token, {'n': marks[k].$2}));
    }
  }
  if (heads.isNotEmpty && part.parts.isNotEmpty) {
    final next = part.parts.first;
    next.heading = [...heads, if (next.heading.isNotEmpty) next.heading].join('\n');
  }
  for (final (i, p) in part.parts.indexed) {
    _add(pack, p, '$path${names[i]}.');
  }
}

class _Part {
  _Part(this.kind, this.rank, this.heading, [this.number]);

  /// What it is called: `book`, `preface`.
  final String kind;

  /// Parts of the same rank stand beside each other.
  final String rank;
  String heading;
  final int? number;
  final blocks = <String>[];
  final parts = <_Part>[];

  bool get isEmpty => blocks.isEmpty && parts.isEmpty;

  /// Whether it is a part of the book it stands in, never beside it.
  bool get isInside =>
      const {
        'definitions',
        'axioms',
        'postulates',
        'propositions',
        'introduction',
      }.contains(kind) ||
      kind == 'appendix' && !heading.contains(' ');

  /// Whether it has a number but no title yet.
  bool get isBare => number != null && _bare.hasMatch(heading);
  String get numbered => number == null ? '' : '$number.';
}

final _closed = RegExp('[.,;:!?]["”’)*\\]]*\$');
final _bare = RegExp(
  r'^(?:THE )?\p{L}+\.? ?(?:[IVXLC]+|\d+|\p{L}+)?[.:]?$',
  unicode: true,
  caseSensitive: false,
);
final _page = RegExp(r'\{(\d+)\}');

/// Notes of those who made the file, ornaments, and names for a computer.
final _made = RegExp(
  r'^(?:(?:Produced|Transcribed|Prepared) by\b.*|(?:This )?e-?text (?:was )?(?:prepared|produced)\b.*|'
  r'HTML version by\b.*|End of (?:the |this )?Project Gutenberg.*|\[Illustration[^\]]*\]|[\s*_=-]+|'
  r'\{?(?:[A-Z]+_\d+|[A-Z]+)(?:\|[A-Z]+_\d+)*(?: \^paragraph \d+)\}|[A-Z]+_\d+(?:\|[A-Z]+_\d+)*)$',
  caseSensitive: false,
  dotAll: true,
);

List<String> _blocks(String source) {
  var text = source.replaceAll('\uFEFF', '').replaceAll('\r\n', '\n');
  RegExp edge(String word) => RegExp(
    '^[ \\t]*\\*\\*\\* ?$word OF (?:THE|THIS) PROJECT GUTENBERG EBOOK[^\\n]*(?:\\n[^\\n]+)*?\\*\\*\\*',
    caseSensitive: false,
    multiLine: true,
  );
  if (edge('START').firstMatch(text) case final m?) text = text.substring(m.end);
  if (edge('END').firstMatch(text) case final m?) text = text.substring(0, m.start);
  return [
    for (final b in text.split(RegExp(r'\n[ \t]*\n\s*')))
      if (b.trim().isNotEmpty && !_made.hasMatch(b.trim())) _isVerse(b) ? _verse(b) : _line(b),
  ];
}

String _line(String block) => block.replaceAll(RegExp(r'\s+'), ' ').trim();

String _verse(String block) => [
  for (final l in block.split('\n'))
    if (l.trim().isNotEmpty) _line(l),
].join('\n');

/// Whether the lines of a block are verses: they begin with a capital and are
/// shorter than the page is wide.
bool _isVerse(String block) {
  final lines = [
    for (final l in block.split('\n'))
      if (l.trim().isNotEmpty) l.trim(),
  ];
  if (lines.length < 2) return false;
  final capital = RegExp(r'^[^\p{L}\p{N}]*\p{Lu}', unicode: true);
  return lines.every((l) => l.length < 66) &&
      lines.where(capital.hasMatch).length >= lines.length * 0.85;
}

/// A line in capitals, such as `THE VOID`, or a numeral.
bool _isTitle(String block) =>
    block.length < 200 &&
    block == block.toUpperCase() &&
    RegExp(r'\p{Lu}{2}|^[IVX]\.?$', unicode: true).hasMatch(block);

const _ordinals = [
  'first', 'second', 'third', 'fourth', 'fifth', 'sixth', 'seventh', 'eighth', 'ninth', //
  'tenth', 'eleventh', 'twelfth',
];

final _ranked = RegExp(
  r'^(BOOK|PART|DIVISION|CHAPTER|SECTION|SECT\.)\s+([IVXLC]+|\d+)(?=$|[\s.:,—-])[.:]?\s*(.*)$',
  caseSensitive: false,
  dotAll: true,
);
final _counted = RegExp(
  '^(?:THE )?(${_ordinals.join('|')})(?: AND LAST)?\\s+(BOOK|PART|DIVISION|CHAPTER|SECTION)\\b(.*)\$',
  caseSensitive: false,
  dotAll: true,
);
final _numeral = RegExp(r'^([IVXLC]+)\.?(\s+\p{Lu}[^\p{Ll}]+)?$', unicode: true);

final _before = RegExp(
  '^[^a-z]{3,60}?(?:—|\\. )(?=(?:THE )?(?:${_ordinals.join('|').toUpperCase()}|BOOK|PART) )',
);

/// Parts around the others or before them, cited by their names.
final _around = RegExp(
  r'^(PREFACE|PREFATORY NOTE|INTRODUCTION|DEDICATION|BIBLIOGRAPHY|BIOGRAPHICAL SKETCH|DEFINITIONS|'
  r'AXIOMS|POSTULATES|PROPOSITIONS|CONCLUSION|APPENDIX|INDEX|FOOTNOTES|NOTES)\b(.*)$',
  caseSensitive: false,
  dotAll: true,
);

_Part? _heading(String block, {bool numerals = false}) {
  if (block.length > 300 || !RegExp(r'^\p{Lu}', unicode: true).hasMatch(block)) return null;
  // As in TRANSCENDENTAL DIALECTIC—BOOK I—OF THE CONCEPTIONS.
  final own = _isTitle(block) ? block.replaceFirst(_before, '') : block;
  // What goes on with a small letter or is long is a sentence.
  bool fits(String rest) =>
      rest == rest.toUpperCase() ||
      rest.length < 160 && !RegExp(r'^\s*[\p{Ll},;]', unicode: true).hasMatch(rest);
  if (_ranked.firstMatch(own) case final m? when fits(m[3]!)) {
    final kind = switch (m[1]!.toLowerCase()) {
      'sect.' => 'section',
      final k => k,
    };
    return _Part(kind, kind, _line(block), int.tryParse(m[2]!) ?? headingNumber(m[2]!));
  }
  if (_counted.firstMatch(own) case final m? when fits(m[3]!)) {
    final kind = m[2]!.toLowerCase();
    return _Part(kind, 'counted $kind', _line(block), _ordinals.indexOf(m[1]!.toLowerCase()) + 1);
  }
  if (_around.firstMatch(block) case final m?
      when m[1] == m[1]!.toUpperCase() && _isTitle(block) ||
          m[2]!.length < 60 && !block.endsWith('.')) {
    if (!fits(m[2]!)) return null;
    final kind = m[1]!.toLowerCase().split(' ').first;
    final number = RegExp(r'^\s+([IVXLC]+|\d+)\b').firstMatch(m[2]!)?[1];
    return _Part(kind, 'around', _line(block), number == null ? null : headingNumber(number));
  }
  return numerals ? _numeralOf(block) : null;
}

/// A chapter with only its numeral, or with that and a title in capitals.
_Part? _numeralOf(String block) {
  final m = block.length > 200 ? null : _numeral.firstMatch(block);
  final number = m == null ? null : headingNumber(m[1]!);
  return number == null ? null : _Part('chapter', 'numeral', _line(block), number);
}

/// Leaves out tables of contents: from the heading up to where something that
/// it names comes again, or up to the first prose.
List<String> _withoutContents(List<String> blocks) {
  final at = blocks.indexWhere(
    (b) => RegExp(r'^(TABLE OF )?CONTENTS( PAGE)?[.:]?$', caseSensitive: false).hasMatch(b),
  );
  if (at < 0 || at + 2 >= blocks.length) return blocks;
  final signs = RegExp(r'[^\p{L}]+', unicode: true);
  final numeral = RegExp(r'^\s*(?:\w+\.?\s+)?[IVXLC]+\.\s+(?=\S)');
  String plain(String s) => s.replaceFirst(numeral, '').toLowerCase().replaceAll(signs, '');
  final parts = RegExp(
    r'\b(?:SECT(?:ION)?|CHAPTER|PART|BOOK)\.? (?:[IVXLC]+|\d+)\b',
    caseSensitive: false,
  );
  final entries = [for (final b in blocks.skip(at + 1).take(4)) plain(b.split('\n').first)];
  for (var i = at + 2; i < blocks.length; i++) {
    final b = blocks[i], here = plain(b);
    final prose = b.length > 250 && _closed.hasMatch(b) && parts.allMatches(b).length < 2;
    final again =
        here.length > 4 &&
        b.length < 200 &&
        entries.take(i - at - 1).any((e) => e.startsWith(here));
    if (!prose && !again) continue;
    // What stands above it may belong to it: SECTION I. above its title.
    var from = i;
    while (from - 1 > at) {
      final above = blocks[from - 1];
      final own =
          _heading(blocks[from]) == null &&
          (_heading(above)?.number != null ||
              prose &&
                  above.length < 95 &&
                  (_isTitle(above) || above.startsWith(RegExp(r'[(\[]'))) &&
                  !above.startsWith(RegExp('APPENDIX|INDEX')));
      if (!own) break;
      from--;
    }
    return _withoutContents([...blocks.take(at), ...blocks.skip(from)]);
  }
  return blocks;
}

// Johnston interleaves his commentary with the numbered interpretations.
// Only the opening paragraph is a switch target. Preserve all surrounding prose.
ImportResult _johnston(List<String> blocks, PackInfo info) {
  const books = ['I', 'II', 'III', 'IV'];
  const lengths = [51, 55, 55, 34];
  final marker = RegExp(r'^([1-9]\d*)\. ');
  final pack = PackBuilder(info);
  var book = 0, number = 0, prose = 0;
  var introduction = false;
  for (final block in blocks) {
    final text = _line(block);
    if (text.startsWith('INTRODUCTION TO BOOK ')) introduction = true;
    if (text.startsWith('BOOK ')) {
      if (book >= 4 || text != 'BOOK ${books[book]}' || (book > 0 && number != lengths[book - 1])) {
        throw const FormatException('Unexpected Yoga book boundary');
      }
      book++;
      number = 0;
      introduction = false;
    }
    // Two numbers in this transcription lack the usual full stop.
    final n = switch (book) {
      2 when text.startsWith('5 The darkness of ignorance') => 5,
      3 when text.startsWith('34 By perfectly concentrated Meditation') => 34,
      _ => int.tryParse(marker.firstMatch(text)?[1] ?? ''),
    };
    if (book > 0 && !introduction && n != null) {
      if (n != number + 1) throw const FormatException('Unexpected Yoga sūtra sequence');
      number = n;
      addPassage(pack, 'ys.$book.$number', text);
    } else {
      addPassage(pack, 'prose.${++prose}', text);
    }
  }
  if (book != 4 || number != lengths.last) throw const FormatException('Incomplete Yoga edition');
  return ImportResult(pack);
}
