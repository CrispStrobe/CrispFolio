import 'dart:math' as math;
import 'dart:typed_data';

import 'editorial_alignment.dart';
import 'facing_columns.dart';
import 'interlinear.dart';
import 'line_groups.dart';
import 'links.dart';
import 'match_texts.dart';
import 'numbering.dart';
import 'marks_layer.dart';
import 'pack.dart';
import 'standoff_alignment.dart';
import 'speakers.dart';

/// A stretch of tokens; [to] is exclusive.
typedef Stretch = ({int from, int to});

/// A sentence, or a few, and what renders it in another text. One of the two
/// may be missing, but never both.
class AlignedLine {
  AlignedLine(this.source, this.other);

  /// Tokens of the text, or null if only the other one says this.
  final Stretch? source;

  /// Tokens of the other text, one stretch for each of its passages.
  final List<Stretch> other;
}

/// Divides [passage] and the passages of [other] that correspond to it into
/// sentences that belong together, for reading line by line.
///
/// Linked words tell which belong together; without them, names and numbers do,
/// and long sentences are taken to have long translations (Gale and Church
/// 1993). The order must be the
/// same in both. Without [other], every sentence stands alone.
///
/// Of the columns of Migne, those that face each other belong together, whatever the passages are.
List<AlignedLine> alignedLines(Pack pack, int passage, [Pack? other]) {
  if (other != null) {
    if (registeredEditorialAlignment(pack, other) case final map?) {
      // A reviewed chapter is shared; do not pretend its projected cuts are
      // matched sentences. Reveal only the half-open range for each row.
      return [
        for (final span in map.spans(pack.start(passage), pack.end(passage)))
          AlignedLine((from: span.from, to: span.to), map.beside(other, span.from, span.to)),
      ];
    }
    if (StandoffAlignment.of(pack, other)?.alignedLinesFor(pack, passage, other)
        case final lines?) {
      return lines;
    }
    if (FacingColumns.of(pack, other) case final facing?) {
      final from = pack.start(passage), to = pack.end(passage), there = facing.beside(from, to);
      // The line of a scan is short enough.
      return to > from && to - from < 15
          ? [AlignedLine((from: from, to: to), there)]
          : _align(pack, [passage], other, there);
    }
  }
  final parts = other == null ? null : partsBeside(pack, passage, other);
  if (parts == null) {
    // A long paragraph has many groups of lines, each beside its own.
    final groups = other == null ? null : LineGroups.of(pack, other);
    if (groups != null) {
      final from = pack.start(passage), to = pack.end(passage), out = <AlignedLine>[];
      var done = from;
      for (final g in groups.within(from, to)) {
        final a = math.max(g.from, from), b = math.min(g.to, to);
        if (a > done) {
          out.addAll(_align(pack, [passage], null, const [], part: (from: done, to: a)));
        }
        // What renders a line that began in the passage before stands there.
        final there = g.from < from ? const <Stretch>[] : _byPassages(other!, g);
        out.addAll(_align(pack, [passage], other, there, part: (from: a, to: b)));
        done = b;
      }
      if (done < to) {
        out.addAll(_align(pack, [passage], null, const [], part: (from: done, to: to)));
      }
      return out;
    }
    return _align(
      pack,
      [passage],
      other,
      other == null ? const [] : _whole(other, alongside(pack, passage, other)),
    );
  }
  // The other text has all of these as one passage. They are divided together,
  // and each shows its own part.
  final known = _divided[other!];
  final Map<int, List<AlignedLine>> lines;
  if (known != null && identical(known.pack, pack) && known.first == parts.first) {
    lines = known.lines;
  } else {
    lines = _byPassage(pack, parts, _align(pack, parts, other, _groupBeside(pack, passage, other)));
    _divided[other] = (pack: pack, first: parts.first, lines: lines);
  }
  return lines[passage] ?? const [];
}

/// What was divided last, as the parts are shown one after the other.
final _divided = Expando<({Pack pack, int first, Map<int, List<AlignedLine>> lines})>();

/// Gives each line to its passage. If it extends over several, the one with
/// most of it gets the translation.
Map<int, List<AlignedLine>> _byPassage(Pack pack, List<int> passages, List<AlignedLine> lines) {
  final out = {for (final p in passages) p: <AlignedLine>[]};
  var sorted = true;
  for (var k = 1; k < passages.length; k++) {
    if (pack.start(passages[k]) < pack.start(passages[k - 1])) {
      sorted = false;
      break;
    }
  }
  var last = passages.first;
  var pi = 0;
  var prevFrom = -1;
  for (final line in lines) {
    final source = line.source;
    if (source == null) {
      out[last]!.add(line);
      continue;
    }
    if (sorted && source.from < prevFrom) sorted = false;
    prevFrom = source.from;
    final pieces = <({int p, Stretch s})>[];
    if (sorted) {
      while (pi < passages.length && pack.end(passages[pi]) <= source.from) {
        pi++;
      }
      for (var pj = pi; pj < passages.length && pack.start(passages[pj]) < source.to; pj++) {
        final p = passages[pj];
        final from = math.max(source.from, pack.start(p));
        final to = math.min(source.to, pack.end(p));
        if (from < to) pieces.add((p: p, s: (from: from, to: to)));
      }
    } else {
      for (final p in passages) {
        final from = math.max(source.from, pack.start(p));
        final to = math.min(source.to, pack.end(p));
        if (from < to) pieces.add((p: p, s: (from: from, to: to)));
      }
    }
    if (pieces.length == 1) {
      final piece = pieces.first;
      out[piece.p]!.add(AlignedLine(piece.s, line.other));
      last = piece.p;
      continue;
    }
    var mostIdx = 0;
    var bestLetters = _letters(pack, pieces.first.s);
    for (var k = 1; k < pieces.length; k++) {
      final letters = _letters(pack, pieces[k].s);
      if (letters > bestLetters) {
        bestLetters = letters;
        mostIdx = k;
      }
    }
    for (var k = 0; k < pieces.length; k++) {
      final piece = pieces[k];
      out[piece.p]!.add(AlignedLine(piece.s, k == mostIdx ? line.other : const []));
    }
    last = pieces.last.p;
  }
  return out;
}

/// The part of [other] that renders [passage] as a whole.
List<Stretch> partBeside(Pack pack, int passage, Pack other) =>
    registeredEditorialAlignment(
      pack,
      other,
    )?.beside(other, pack.start(passage), pack.end(passage)) ??
    StandoffAlignment.of(pack, other)?.partBesideFor(pack, passage, other) ??
    FacingColumns.of(pack, other)?.beside(pack.start(passage), pack.end(passage)) ??
    (LineGroups.of(pack, other) == null && partsBeside(pack, passage, other) == null
        ? _whole(other, alongside(pack, passage, other))
        : _joined(other, [for (final l in alignedLines(pack, passage, other)) ...l.other]));

List<Stretch> _whole(Pack pack, List<int> passages) => [
  for (final p in passages)
    if (pack.end(p) > pack.start(p)) (from: pack.start(p), to: pack.end(p)),
];

/// The passages of [other] that begin with [passage], for their headings.
List<int> beginningBeside(Pack pack, int passage, Pack other) {
  if (registeredEditorialAlignment(pack, other) case final map?) {
    return [
      for (final s in map.beside(other, pack.start(passage), pack.end(passage)))
        if (other.start(other.passageOf(s.from)) == s.from) other.passageOf(s.from),
    ];
  }
  if (StandoffAlignment.of(pack, other)?.beginningBesideFor(pack, passage, other)
      case final passages?) {
    return passages;
  }
  if (FacingColumns.of(pack, other) case final facing?) {
    return [
      for (final s in facing.beside(pack.start(passage), pack.end(passage)))
        for (var q = other.passageOf(s.from); q < other.passageCount && other.start(q) < s.to; q++)
          if (other.start(q) >= s.from) q,
    ];
  }
  if (LineGroups.of(pack, other) case final groups?) {
    final from = pack.start(passage), to = pack.end(passage);
    return [
      for (final g in groups.within(from, to))
        if (g.from >= from)
          for (var q = other.passageOf(g.otherFrom); q <= other.passageOf(g.otherTo - 1); q++)
            if (other.start(q) >= g.otherFrom && other.end(q) > other.start(q)) q,
    ];
  }
  final parts = partsBeside(pack, passage, other);
  return parts == null || parts.first == passage ? alongside(pack, passage, other) : const [];
}

/// What stands beside the passages that [passage] is one of, if these are divided together.
List<Stretch> _groupBeside(Pack pack, int passage, Pack other) =>
    switch (LineGroups.of(pack, other)?.within(pack.start(passage), pack.end(passage))) {
      null => _whole(other, alongside(pack, passage, other)),
      final groups => [for (final g in groups) ..._byPassages(other, g)],
    };

/// What renders [group] in [other], each passage for itself.
List<Stretch> _byPassages(Pack other, LineGroup group) => [
  for (var q = other.passageOf(group.otherFrom); q <= other.passageOf(group.otherTo - 1); q++)
    if (other.end(q) > other.start(q))
      (from: math.max(group.otherFrom, other.start(q)), to: math.min(group.otherTo, other.end(q))),
];

/// Divides [passages], or only a [part] of them, and the [whole] of the other text that renders them.
List<AlignedLine> _align(
  Pack pack,
  List<int> passages,
  Pack? other,
  List<Stretch> whole, {
  Stretch? part,
}) {
  final mine = part == null ? _whole(pack, passages) : [part];
  if (mine.isEmpty) return [if (whole.isNotEmpty) AlignedLine(null, whole)];

  // Verses are lines only if both editions print them.
  final verse =
      mine.any((s) => _verse(pack, s)) &&
      (other == null || whole.isNotEmpty && whole.every((s) => _verse(other, s)));
  // Speaker changes survive even when the translation omits line breaks.
  // Use matching turns as anchors only when both sides agree on their count.
  final dialogue = pack.hasLayer(speakerLayer) || other?.hasLayer(speakerLayer) == true;
  List<Stretch> split(Pack book, List<Stretch> ranges, {bool turnsOnly = false}) => [
    for (final range in ranges)
      ..._sentences(
        book,
        range,
        verse: verse,
        dialogue: dialogue || turnsOnly,
        turnsOnly: turnsOnly,
      ),
  ];
  if (other != null &&
      mine.length == 1 &&
      whole.length == 1 &&
      !linked(pack, other) &&
      (dialogue ||
          !verse && _startsWithLabel(pack, mine.single) && _startsWithLabel(other, whole.single))) {
    final left = split(pack, mine, turnsOnly: true), right = split(other, whole, turnsOnly: true);
    if (left.length > 1 &&
        left.length == right.length &&
        (dialogue || _matchingTurns(pack, left, other, right))) {
      return [
        for (final (i, turn) in left.indexed) AlignedLine(turn, [right[i]]),
      ];
    }
  }
  final a = split(pack, mine);
  if (other == null || whole.isEmpty) return [for (final s in a) AlignedLine(s, const [])];
  if (a.length == 1) {
    return [AlignedLine((from: mine.first.from, to: mine.last.to), whole)];
  }
  final b = split(other, whole);
  if (b.length == 1 || a.length * b.length > 400000) {
    return [AlignedLine((from: mine.first.from, to: mine.last.to), whole)];
  }

  // Which sentences share words that are linked, or names and numbers, and how
  // much that says. Use a compact flat grid for typical verses to avoid map
  // allocations and hash lookups.
  final cells = a.length * b.length;
  final Float64List? dense = cells <= 4096 ? Float64List(cells) : null;
  final Map<int, double>? sparse = dense == null ? <int, double>{} : null;
  var anyShared = false;
  void share(int i, int j, double much) {
    final cell = i * b.length + j;
    anyShared = true;
    if (dense != null) {
      dense[cell] += much;
    } else {
      sparse![cell] = (sparse[cell] ?? 0) + much;
    }
  }

  final isLinked = linked(pack, other);
  if (isLinked) {
    for (final p in passages) {
      for (final l in linksOf(pack, p, other)) {
        final i = _stretchOf(a, l.source);
        if (i < 0) continue;
        final j = _stretchOf(b, l.word);
        if (j >= 0) share(i, j, l.sure ? 1 : 0.5);
      }
    }
  } else {
    final here = _keys(pack, a), there = _keys(other, b);
    for (final MapEntry(key: name, value: places) in here.entries) {
      final others = there[name];
      if (others == null) continue;
      final much = 3 / math.max(places.length, others.length);
      for (final i in places) {
        for (final j in others) {
          share(i, j, much);
        }
      }
    }
  }
  return [
    for (final m in _match(
      a,
      b,
      [for (final s in a) _letters(pack, s)],
      [for (final s in b) _letters(other, s)],
      dense,
      sparse,
      told: isLinked && anyShared,
      begins: LineGroups.of(pack, other)?.ofLines ?? true
          ? null
          : ([for (final s in a) _beginning(pack, s)], [for (final s in b) _beginning(other, s)]),
    ))
      AlignedLine(
        m.b == m.a ? null : (from: a[m.a].from, to: a[m.b - 1].to),
        _joinedRange(other, b, m.c, m.d),
      ),
  ];
}

/// What begins with a sentence: nothing, a paragraph, or a heading or the name of a speaker.
enum _Begins { nothing, paragraph, heading }

_Begins _beginning(Pack pack, Stretch s) {
  final p = pack.passageOf(s.from);
  if (pack.start(p) != s.from) return _Begins.nothing;
  return isHeading(pack.refs[p]) ? _Begins.heading : _Begins.paragraph;
}

/// Passages of [other] around [passage] that [pack] does not have, such as
/// headings, or verses that an edition leaves out: those that begin the section
/// before it, and those that follow it. Sections that [pack] lacks as a whole
/// are not among them.
({List<int> before, List<int> after}) onlyBeside(Pack pack, int passage, Pack other) {
  if (registeredEditorialAlignment(pack, other) != null || FacingColumns.of(pack, other) != null) {
    return const (before: [], after: []);
  }
  final here = alongside(pack, passage, other);
  if (here.isEmpty) return const (before: [], after: []);
  bool missing(int q) => !hasAlongside(other, q, pack);
  bool near(int q, int to) => _sameSection(other.refs[q], other.refs[to]);
  var first = here.first, last = first;
  for (var i = 1; i < here.length; i++) {
    final p = here[i];
    if (p < first) first = p;
    if (p > last) last = p;
  }
  List<int>? before;
  var q = first - 1;
  if (q >= 0 && near(q, first) && missing(q)) {
    // Several passages may render the first one. The first of them shows the rest.
    final parts = partsBeside(pack, passage, other);
    if (parts == null || parts.first == passage) {
      before = <int>[];
      for (; q >= 0 && near(q, first) && missing(q); q--) {
        before.insert(0, q);
      }
      // What follows another passage of the section stands there.
      if (q >= 0 && near(q, first)) before = null;
    }
  }
  List<int>? after;
  if (last + 1 < other.passageCount && near(last + 1, last) && missing(last + 1)) {
    // Several passages may render the last one. The last of them shows the rest.
    final back = alongside(other, last, pack);
    if (back.isEmpty || back.last == passage) {
      after = <int>[];
      for (var r = last + 1; r < other.passageCount && near(r, last) && missing(r); r++) {
        after.add(r);
      }
    }
  }
  if (before == null && after == null) return const (before: [], after: []);
  return (before: before ?? const [], after: after ?? const []);
}

bool _sameSection(String a, String b) {
  final da = a.lastIndexOf('.'), db = b.lastIndexOf('.');
  if (da != db) return false;
  if (da < 0) return true;
  for (var i = 0; i < da; i++) {
    if (a.codeUnitAt(i) != b.codeUnitAt(i)) return false;
  }
  return true;
}

/// The columns of [interlinear] that begin within [line].
List<InterlinearUnit> unitsOf(List<InterlinearUnit> units, Stretch line) {
  if (units.isEmpty) return const [];
  if (units.first.from >= line.from && units.last.from < line.to) return units;
  return [
    for (final u in units)
      if (u.from >= line.from && u.from < line.to) u,
  ];
}

/// The text of [s] as it stands alone: with the marks that open its first word
/// and without those that open the next. With [marks], its words have the
/// points or accents that were added.
String stretchText(Pack pack, Stretch s, {bool marks = false, bool caseEndings = true}) {
  if (s.from >= s.to) return '';
  final after = pack.layer('after')!;
  final end = pack.end(pack.passageOf(s.to - 1));
  final out = StringBuffer(leadBefore(pack, s.from));
  for (var t = s.from; t < s.to; t++) {
    out
      ..write(shownWord(pack, t, marks: marks, caseEndings: caseEndings))
      ..write(t + 1 < s.to || t + 1 == end ? after.value(t) : closing(after.value(t)));
  }
  return out.toString().trim();
}

/// Marks that open the word [token], such as a quotation mark.
/// Pass [passage] when already resolved to avoid a binary search.
String leadBefore(Pack pack, int token, {int? passage}) {
  final p = passage ?? pack.passageOf(token);
  if (token == pack.start(p)) return pack.lead(p);
  final gap = pack.layer('after')!.value(token - 1), space = _lastSpace(gap);
  if (space < 0 || space + 1 == gap.length) return '';
  return gap.substring(space + 1);
}

/// The part of the [gap] behind a word that belongs to it. A stroke between
/// two verses belongs to neither.
String closing(String gap) {
  if (gap == ' / ') return '';
  final space = _lastSpace(gap);
  return space < 0 ? gap : gap.substring(0, space).trimRight();
}

bool _isSpaceCode(int c) =>
    c == 0x20 ||
    (c >= 0x09 && c <= 0x0D) ||
    c == 0xA0 ||
    c == 0x1680 ||
    (c >= 0x2000 && c <= 0x200A) ||
    c == 0x2028 ||
    c == 0x2029 ||
    c == 0x202F ||
    c == 0x205F ||
    c == 0x3000 ||
    c == 0xFEFF;

int _lastSpace(String s) {
  for (var i = s.length - 1; i >= 0; i--) {
    if (_isSpaceCode(s.codeUnitAt(i))) return i;
  }
  return -1;
}

bool _hasSpace(String s) {
  for (var i = 0; i < s.length; i++) {
    if (_isSpaceCode(s.codeUnitAt(i))) return true;
  }
  return false;
}

bool _hasStop(String s) {
  for (var i = 0; i < s.length; i++) {
    switch (s.codeUnitAt(i)) {
      case 0x2E || // .
          0x3B || // ;
          0x037E || // Greek question mark
          0x0387 || // Greek ano teleia
          0x3A || // :
          0x21 || // !
          0x3F || // ?
          0xB7 || // ·
          0x2026 || // …
          0x061B || // ؛
          0x061F || // ؟
          0x06D4 || // ۔
          0x05C3: // ׃
        return true;
    }
  }
  return false;
}

bool _hasBreak(String s) => s.contains('\n') || s.contains(' / ');

bool _verse(Pack pack, Stretch s) {
  final after = pack.layer('after')!;
  for (var t = s.from; t + 1 < s.to; t++) {
    if (_hasBreak(after.value(t))) return true;
  }
  return false;
}

// Short speech labels in editions without speaker metadata. Restrict this
// heuristic to dialogue pairs, and require a boundary and a following speech.
final _siglum = RegExp(r'^\p{Lu}\p{L}{1,5}$', unicode: true);
final _capital = RegExp(r'^\p{Lu}', unicode: true);

bool _startsWithLabel(Pack pack, Stretch s) =>
    s.to - s.from >= 2 &&
    _isPointSpace(pack.layer('after')!.value(s.from)) &&
    _siglum.hasMatch(pack.layer('text')!.value(s.from));

/// Without encoded speakers, require a repeated speaker and the same sequence
/// of distinct labels on both sides, even across scripts (e.g. A B A).
bool _matchingTurns(Pack a, List<Stretch> left, Pack b, List<Stretch> right) {
  if (left.length < 3) return false;
  final source = <String, int>{}, target = <String, int>{};
  for (var i = 0; i < left.length; i++) {
    if (!_startsWithLabel(a, left[i]) || !_startsWithLabel(b, right[i])) return false;
    final x = a.layer('text')!.value(left[i].from);
    final y = b.layer('text')!.value(right[i].from);
    if ((source[x] ??= i) != (target[y] ??= i)) return false;
  }
  return source.length > 1 && source.length < left.length;
}

List<Stretch> _sentences(
  Pack pack,
  Stretch s, {
  required bool verse,
  required bool dialogue,
  required bool turnsOnly,
}) {
  final text = pack.layer('text')!, after = pack.layer('after')!, out = <Stretch>[];
  final speakers = pack.layer(speakerLayer);
  bool sign(int i) {
    if (i + 1 >= s.to || !_isPointSpace(after.value(i)) || !_siglum.hasMatch(text.value(i))) {
      return false;
    }
    if (i == s.from || _hasBreak(after.value(i - 1))) return true;
    final before = after.value(i - 1);
    return (_hasStop(before) || before.contains(',')) && _capital.hasMatch(text.value(i + 1));
  }

  var from = s.from;
  for (var t = s.from; t + 1 < s.to; t++) {
    final gap = after.value(t);
    final turn =
        dialogue &&
        (speakers != null
            ? speakers.value(t) != speakers.value(t + 1) && speakers.value(t + 1).isNotEmpty
            : sign(t + 1));
    if (!turn) {
      if (turnsOnly || (dialogue && sign(t))) continue;
      // A question can be a single word in a rapid exchange.
      final ends =
          (t - from >= 2 || dialogue && (gap.contains('?') || gap.contains(';'))) &&
          _hasStop(gap) &&
          _hasSpace(gap) &&
          !_abbreviated(text.value(t), gap, pack.info.language);
      if (!ends && !(verse && _hasBreak(gap))) continue;
    }
    out.add((from: from, to: t + 1));
    from = t + 1;
  }
  return out..add((from: from, to: s.to));
}

bool _isPointSpace(String gap) {
  if (gap.length < 2 || gap.codeUnitAt(0) != 0x2E) return false;
  for (var i = 1; i < gap.length; i++) {
    if (!_isSpaceCode(gap.codeUnitAt(i))) return false;
  }
  return true;
}

bool _isAsciiLetter(String word) {
  if (word.length != 1) return false;
  final c = word.codeUnitAt(0);
  return (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A);
}

bool _isOrdinal(String word) {
  final n = word.length;
  if (n != 1 && n != 2) return false;
  for (var i = 0; i < n; i++) {
    final c = word.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) return false;
  }
  return true;
}

/// Whether the stop in [gap] marks [word] as shortened, as in `a P. Scipione`,
/// or as an ordinal number, as in `am 2. April`.
bool _abbreviated(String word, String gap, String language) {
  if (!_isPointSpace(gap)) return false;
  if (_isAsciiLetter(word)) return !(language == 'en' && word == 'I');
  if (language == 'de' && _isOrdinal(word)) return true;
  return _short.contains(word);
}

/// Roman first names, and what is commonly shortened before another word.
const _short = {
  ...{'Ap', 'Cn', 'Mam', 'Ser', 'Sex', 'Sp', 'Ti', 'Tib', 'Kal', 'Id'},
  ...{'Mr', 'Mrs', 'Messrs', 'Dr', 'St', 'vol', 'ch', 'cf', 'viz', 'Mme', 'Mgr'},
  ...{'bzw', 'ca', 'Hl', 'hl', 'Hr', 'Fr', 'Nr', 'Bd', 'Kap', 'vgl', 'Vgl', 'sog', 'evtl', 'Prof'},
};

int _letters(Pack pack, Stretch s) {
  final text = pack.layer('text')!;
  var n = 0;
  for (var t = s.from; t < s.to; t++) {
    n += text.value(t).length;
  }
  return n;
}

/// Joins neighbours, but not across passages, which need not follow each other.
List<Stretch> _joined(Pack pack, List<Stretch> pieces) {
  final out = <Stretch>[];
  for (final p in pieces) {
    // A passage may end without a space.
    if (out.isNotEmpty && out.last.to == p.from && pack.start(pack.passageOf(p.from)) != p.from) {
      out.last = (from: out.last.from, to: p.to);
    } else {
      out.add(p);
    }
  }
  return out;
}

/// Joins neighbours in `pieces[from..to)`, without allocating a sublist.
List<Stretch> _joinedRange(Pack pack, List<Stretch> pieces, int from, int to) {
  if (from >= to) return const [];
  if (to == from + 1) return [pieces[from]];
  final out = <Stretch>[pieces[from]];
  for (var i = from + 1; i < to; i++) {
    final p = pieces[i];
    // A passage may end without a space.
    if (out.last.to == p.from && pack.start(pack.passageOf(p.from)) != p.from) {
      out.last = (from: out.last.from, to: p.to);
    } else {
      out.add(p);
    }
  }
  return out;
}

/// The index of the stretch containing [token], or -1 if none.
int _stretchOf(List<Stretch> pieces, int token) {
  final n = pieces.length;
  if (n <= 8) {
    for (var i = 0; i < n; i++) {
      final s = pieces[i];
      if (token >= s.from && token < s.to) return i;
    }
    return -1;
  }
  var lo = 0, hi = n - 1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    final s = pieces[mid];
    if (token < s.from) {
      hi = mid - 1;
    } else if (token >= s.to) {
      lo = mid + 1;
    } else {
      return mid;
    }
  }
  return -1;
}

/// Names and numbers, and the sentences they stand in.
Map<String, Set<int>> _keys(Pack pack, List<Stretch> pieces) {
  final text = pack.layer('text')!, out = <String, Set<int>>{};
  for (final (i, s) in pieces.indexed) {
    for (var t = s.from; t < s.to; t++) {
      final key = likeKey(text.value(t), pack.info.language);
      if (key != null) (out[key] ??= {}).add(i);
    }
  }
  return out;
}

const _kinds = <(int, int, double)>[
  (1, 1, 0.0),
  (2, 2, 4.0),
  (1, 2, 2.0),
  (2, 1, 2.0),
  (1, 3, 4.0),
  (3, 1, 4.0),
  (1, 4, 6.0),
  (4, 1, 6.0),
  (1, 5, 8.0),
  (5, 1, 8.0),
  (1, 6, 10.0),
  (6, 1, 10.0),
  (1, 7, 12.0),
  (7, 1, 12.0),
  (1, 8, 14.0),
  (8, 1, 14.0),
  (1, 0, 5.0),
  (0, 1, 5.0),
];

/// What the paragraphs say for it that the sentences from [a] to [b] of one text render those from [c] to [d] of
/// the other. Most begin at the same place in both. A translator joins some, but hardly divides them elsewhere.
double _breaks((List<_Begins>, List<_Begins>) begins, int a, int b, int c, int d) {
  final (here, there) = begins;
  var value = 0.0;
  if (here[a] == there[c]) {
    if (here[a] != _Begins.nothing) value += _alike;
  } else if (here[a] == _Begins.heading || there[c] == _Begins.heading) {
    value -= _across;
  }
  for (var x = a + 1; x < b; x++) {
    if (here[x] != _Begins.nothing) value -= _across;
  }
  for (var y = c + 1; y < d; y++) {
    if (there[y] != _Begins.nothing) value -= _across;
  }
  return value;
}

const _alike = 2.0, _across = 3.0;

/// The best way through both lists of sentences: one renders one, or one renders
/// several, or two render two.
List<({int a, int b, int c, int d})> _match(
  List<Stretch> a,
  List<Stretch> b,
  List<int> lettersA,
  List<int> lettersB,
  Float64List? dense,
  Map<int, double>? sparse, {
  required bool told,
  (List<_Begins>, List<_Begins>)? begins,
}) {
  final n = a.length, m = b.length, width = m + 1;
  const kinds = _kinds;
  var sumA = 0, sumB = 0;
  for (final l in lettersA) {
    sumA += l;
  }
  for (final l in lettersB) {
    sumB += l;
  }
  final ratio = sumB / math.max(1, sumA);
  final inA = List.filled(n, false), inB = List.filled(m, false);
  if (dense != null) {
    for (var i = 0; i < n; i++) {
      final row = i * m;
      for (var j = 0; j < m; j++) {
        if (dense[row + j] > 0) {
          inA[i] = true;
          inB[j] = true;
        }
      }
    }
  } else {
    for (final cell in sparse!.keys) {
      inA[cell ~/ m] = inB[cell % m] = true;
    }
  }
  final best = Float64List((n + 1) * width)..fillRange(1, (n + 1) * width, double.negativeInfinity);
  final choice = Int32List((n + 1) * width);
  for (var i = 0; i <= n; i++) {
    for (var j = i == 0 ? 1 : 0; j <= m; j++) {
      for (var k = 0; k < kinds.length; k++) {
        final (up, back, cost) = kinds[k];
        if (up > i || back > j) continue;
        var value = best[(i - up) * width + j - back] - cost;
        if (up == 0) {
          if (told && !inB[j - 1]) value += 1.25;
        } else if (back == 0) {
          if (told && !inA[i - 1]) value += 1.25;
        } else {
          // A sentence none of whose words are linked here hardly belongs.
          if (told && up + back > 2) {
            for (var x = i - up; x < i; x++) {
              var any = false;
              for (var y = j - back; y < j && !any; y++) {
                any = dense != null ? dense[x * m + y] > 0 : sparse!.containsKey(x * m + y);
              }
              if (!any) value -= 2;
            }
            for (var y = j - back; y < j; y++) {
              var any = false;
              for (var x = i - up; x < i && !any; x++) {
                any = dense != null ? dense[x * m + y] > 0 : sparse!.containsKey(x * m + y);
              }
              if (!any) value -= 2;
            }
          }
          var la = 0.0, lb = 0.0;
          for (var x = i - up; x < i; x++) {
            la += lettersA[x] * ratio;
            for (var y = j - back; y < j; y++) {
              value += dense != null ? dense[x * m + y] : (sparse![x * m + y] ?? 0);
            }
          }
          for (var y = j - back; y < j; y++) {
            lb += lettersB[y];
          }
          if (begins != null) value += _breaks(begins, i - up, i, j - back, j);
          final z = (lb - la) / math.sqrt(4 * (la + lb) + 1);
          value += 1.5 - math.min(z * z / 2, 25);
        }
        if (value > best[i * width + j]) {
          best[i * width + j] = value;
          choice[i * width + j] = k;
        }
      }
    }
  }
  final out = <({int a, int b, int c, int d})>[];
  for (var i = n, j = m; i > 0 || j > 0;) {
    final (up, back, _) = kinds[choice[i * width + j]];
    out.add((a: i - up, b: i, c: j - back, d: j));
    i -= up;
    j -= back;
  }

  // Only linked words show that a sentence has no counterpart. Otherwise it goes
  // with its neighbour.
  final merged = <({int a, int b, int c, int d})>[];
  var waiting = false;
  for (var idx = out.length - 1; idx >= 0; idx--) {
    final x = out[idx];
    final alone = (x.a == x.b || x.c == x.d) && !told;
    if (merged.isNotEmpty && (alone || waiting)) {
      final l = merged.last;
      merged.last = (a: l.a, b: x.b, c: l.c, d: x.d);
      waiting = merged.last.a == merged.last.b || merged.last.c == merged.last.d;
    } else {
      merged.add(x);
      waiting = alone;
    }
  }
  return merged;
}
