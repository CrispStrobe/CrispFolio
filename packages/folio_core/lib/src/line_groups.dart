import 'dart:math' as math;

import 'numbering.dart';
import 'pack.dart';
import 'vetera_sections.dart';
import 'source_recensions.dart';

/// A stretch of one text and the one that renders it, as tokens.
typedef LineGroup = ({int from, int to, int otherFrom, int otherTo});

/// How the lines of a poem run beside a translation that numbers only some of them.
///
/// Prose translations of Homer and of the tragedians have a number every five lines or so, at the beginning
/// of a paragraph or within it. So what stands from 35 to 40 renders the lines 35 to 39. The numbers that
/// both texts have divide them into groups; a line belongs to the last one before it.
class LineGroups {
  LineGroups._(this.all, {this.ofLines = true});

  /// In the order of the first text. They do not overlap, and there may be something between them that only one of
  /// the texts has. The other text may have some sections in another place.
  final List<LineGroup> all;

  /// Whether they are groups of lines, and not of the paragraphs within sections of the same number.
  final bool ofLines;

  /// Those of [pack] and [other], or null if their passages belong together by their numbers, or not at all.
  static LineGroups? of(Pack pack, Pack other) {
    final known = _known[pack] ??= Expando();
    return (known[other] ??= (_either(pack, other),)).$1;
  }

  /// The same for both texts, whichever is asked first: stored links count on it.
  static LineGroups? _either(Pack pack, Pack other) {
    final more = pack.passageCount - other.passageCount;
    if (more > 0 || more == 0 && pack.info.id.compareTo(other.info.id) <= 0) {
      return _find(pack, other);
    }
    final groups = of(other, pack);
    return groups == null
        ? null
        : LineGroups._([
            for (final g in [...groups.all]..sort((a, b) => a.otherFrom.compareTo(b.otherFrom)))
              (from: g.otherFrom, to: g.otherTo, otherFrom: g.from, otherTo: g.to),
          ], ofLines: groups.ofLines);
  }

  static final _known = Expando<Expando<(LineGroups?,)>>();

  /// The groups that have words between the tokens [from] and [to].
  List<LineGroup> within(int from, int to) {
    var low = 0, high = all.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      all[middle].to <= from ? low = middle + 1 : high = middle;
    }
    return [for (var i = low; i < all.length && all[i].from < to; i++) all[i]];
  }

  static LineGroups? _find(Pack pack, Pack other) {
    // A missing source section is an omission, never part of a nearby paragraph.
    if (identical(pack, other) ||
        isVeteraSectionPair(pack.info, other.info) ||
        isSourceRecensionPair(pack.info, other.info)) {
      return null;
    }
    for (final p in [pack, other]) {
      // Verses of the Bible are counted elsewhere, and a remark on a line does not go on to the next one.
      if (!const {'plain', 'numbers'}.contains(p.info.references) || p.passageCount < 3) {
        return null;
      }
    }
    final lines = _ofLines(pack, other);
    final groups = lines == null ? _ofParagraphs(pack, other) : LineGroups._(_joined(lines.all));
    if (groups == null) return null;
    // Where most of a long text is a single group, its numbers tell nothing.
    final most = groups.all.map((g) => g.to - g.from).reduce(math.max);
    return most > _most && most * 2 > pack.tokenCount ? null : groups;
  }

  static LineGroups? _ofLines(Pack pack, Pack other) {
    final one = _byNumber(pack, other), two = _byNumber(other, pack);
    if (one.share >= 0.8 && two.share >= 0.8) return null;
    final found = [
      for (final here in _numbered(pack))
        for (final there in _numbered(other)) ...[
          ?_tried(pack, other, here, there, through: false),
          // The scenes of a play may be counted in different ways, but its lines go on through all of them.
          if (_goesOn(here) && _goesOn(there)) ?_tried(pack, other, here, there, through: true),
        ],
    ]..sort((a, b) => b.length - a.length);
    // What tells most is right, unless the numbers only happen to be the same.
    for (final groups in found) {
      // They must tell more than the references alone, as with a play whose speakers one text does not name.
      if (groups.length < math.min(one.passages, two.passages) * 0.95) continue;
      if (_isFine(pack, other, groups) && _fits(pack, other, groups)) return LineGroups._(groups);
    }
    return null;
  }

  /// The paragraphs of prose only have the numbers that the import gave them. If a section has seven of them in
  /// one text and eight in the other, the third need not render the third. Then the section is one group.
  ///
  /// The numbers of the sections may be wrong as well, which their lengths show ([_joined]).
  ///
  /// Null if the numbers are right everywhere, or if a passage would lose what stands beside it.
  static LineGroups? _ofParagraphs(Pack pack, Pack other) {
    final there = {for (final u in _units(other)) u.name: u};
    final pairs = [
      for (final u in _units(pack))
        if (there[u.name] case final o?) (u, o),
    ];
    final out = <LineGroup>[];
    void add(int first, int last, int otherFirst, int otherLast) {
      final from = pack.start(first), to = pack.end(last);
      final otherFrom = other.start(otherFirst), otherTo = other.end(otherLast);
      if (to > from && otherTo > otherFrom) {
        out.add((from: from, to: to, otherFrom: otherFrom, otherTo: otherTo));
      }
    }

    var differ = false;
    for (final (a, b) in pairs) {
      final count = a.last - a.first + 1;
      final same = count == b.last - b.first + 1;
      if (same &&
          [
            for (var i = 0; i < count; i++) i,
          ].every((i) => pack.refs[a.first + i] == other.refs[b.first + i])) {
        for (var i = 0; i < count; i++) {
          add(a.first + i, a.first + i, b.first + i, b.first + i);
        }
        continue;
      }
      if (pack.end(a.last) - pack.start(a.first) > _long ||
          other.end(b.last) - other.start(b.first) > _long) {
        return null;
      }
      differ = true;
      // As many paragraphs, but one text has more headings or names of speakers.
      final here = _paragraphs(pack, a), beside = _paragraphs(other, b);
      if (here.length == beside.length &&
          here.length > 1 &&
          here.indexed.every((h) => pack.refs[h.$2.last] == other.refs[beside[h.$1].last])) {
        for (final (i, h) in here.indexed) {
          add(h.first, h.last, beside[i].first, beside[i].last);
        }
      } else {
        add(a.first, a.last, b.first, b.last);
      }
    }
    // Where many numbers are missing, one stands for several sections, and lengths tell nothing about it.
    final all = _byNumber(pack, other).share >= 0.8 && _byNumber(other, pack).share >= 0.8;
    final joined = all ? _joined(out) : out;
    if (!differ && joined.length == out.length) return null;
    final groups = LineGroups._(joined, ofLines: false);
    for (var p = 0; p < pack.passageCount; p++) {
      if (pack.end(p) > pack.start(p) &&
          groups.within(pack.start(p), pack.end(p)).isEmpty &&
          besideByNumber(pack, p, other).any((q) => other.end(q) > other.start(q))) {
        return null;
      }
    }
    return groups;
  }

  static const _long = 20000, _most = 5000;

  /// [groups] with those made one that follow each other and whose lengths do not fit together. An edition may
  /// have left out a number, or divide the sections elsewhere, so that a long one stands beside a short one
  /// for a while. Which sentences belong together tells more there than the numbers do.
  ///
  /// Lengths say nothing where all are much the same, as with verses.
  static List<LineGroup> _joined(List<LineGroup> groups) {
    final n = groups.length;
    if (n < _row) return groups;
    final ratios = [for (final g in groups) math.log((g.otherTo - g.otherFrom) / (g.to - g.from))];
    final usual = ([...ratios]..sort())[n ~/ 2];
    // How badly the length of one fits that of another: 0 is best.
    double misfit(LineGroup a, LineGroup b) {
      final length = a.to - a.from;
      final off = math.log((b.otherTo - b.otherFrom) / length) - usual;
      return math.min(4.5, off * off / (0.08 + 4 / length));
    }

    // Of couplets nearly any would fit any other.
    var strange = 0.0;
    for (final far in _apart) {
      for (var i = 0; i < n; i++) {
        strange += misfit(groups[i], groups[(i + far) % n]);
      }
    }
    final doubtful = strange < n * _apart.length * _telling
        ? List.filled(n, false)
        : _shifted(n, (i, far) => misfit(groups[i], groups[i + far]));
    for (var from = 0; from + _row <= n; from++) {
      var own = 0.0, others = 0.0;
      for (var i = 0; i < _row; i++) {
        own += misfit(groups[from + i], groups[from + i]);
        for (final far in _apart) {
          others += misfit(groups[from + i], groups[from + (i + far) % _row]) / _apart.length;
        }
      }
      if (others > _row * _telling && own > others * 0.8) {
        doubtful.fillRange(from, from + _row, true);
      }
    }
    final out = <LineGroup>[];
    for (var i = 0; i < n;) {
      var last = i;
      while (doubtful[i] &&
          last + 1 < n &&
          doubtful[last + 1] &&
          groups[last + 1].otherFrom >= groups[last].otherTo &&
          groups[last + 1].to - groups[i].from <= _long ~/ 2) {
        last++;
      }
      out.add((
        from: groups[i].from,
        to: groups[last].to,
        otherFrom: groups[i].otherFrom,
        otherTo: groups[last].otherTo,
      ));
      i = last + 1;
    }
    return out;
  }

  /// Which of [n] groups lie where a neighbour fits clearly better than what has the same number, as when all
  /// numbers from 40 to 60 are one too high. [misfit] tells how badly a group fits the one so far after its own.
  static List<bool> _shifted(int n, double Function(int, int far) misfit) {
    const most = 3, ways = 2 * most + 1;
    // The best way to come to each group with each shift, and with which one the group before was reached.
    var cost = [for (var k = 0; k < ways; k++) k == most ? 0.0 : _change];
    final before = <List<int>>[];
    int least(List<double> of) =>
        [for (var k = 0; k < ways; k++) k].reduce((a, b) => of[b] < of[a] ? b : a);
    for (var i = 0; i < n; i++) {
      final best = least(cost), from = List.filled(ways, best), now = List.filled(ways, 0.0);
      for (var k = 0; k < ways; k++) {
        final at = i + k - most, stays = cost[k] <= cost[best] + _change;
        if (stays) from[k] = k;
        now[k] =
            (stays ? cost[k] : cost[best] + _change) +
            (at < 0 || at >= n ? 4.5 : misfit(i, k - most));
      }
      before.add(from);
      cost = now;
    }
    final out = List.filled(n, false);
    final last = least(cost);
    var k = cost[most] <= cost[last] + _change ? most : last;
    for (var i = n - 1; i >= 0; i--) {
      if (k != most) out.fillRange(math.max(0, i - 2), math.min(n, i + 3), true);
      k = before[i][k];
    }
    return out;
  }

  /// How much better the neighbours must fit in all before their numbers are thought to be shifted.
  static const _change = 5.0;

  /// How badly texts that do not belong together must fit for lengths to tell anything.
  static const _telling = 1.2;

  /// How many are looked at together, and how far apart those are that surely do not belong together.
  static const _row = 12, _apart = [2, 3, 5, 7];

  /// The sections with a number: `136` for `136.speaker1`, `136.p1` and `136.p2`, which follow each other. If a
  /// section goes on after another one, that is a section of its own.
  static List<_Unit> _units(Pack pack) {
    final out = <_Unit>[], times = <String, int>{};
    String? before;
    for (var p = 0; p < pack.passageCount; p++) {
      final ref = pack.refs[p], parts = _numbersOf(ref), dot = ref.lastIndexOf('.');
      final section = parts.isNotEmpty ? parts.join('.') : ref.substring(0, math.max(0, dot));
      if (section == before) {
        out.last = (name: out.last.name, first: out.last.first, last: p);
      } else {
        final n = times.update(section, (n) => n + 1, ifAbsent: () => 1);
        out.add((name: '$section $n', first: p, last: p));
      }
      before = section;
    }
    return out;
  }

  /// The paragraphs of a section, each with the headings above it.
  static List<({int first, int last})> _paragraphs(Pack pack, _Unit section) {
    final out = <({int first, int last})>[];
    var first = section.first;
    for (var p = first; p <= section.last; p++) {
      if (p < section.last && isHeading(pack.refs[p])) continue;
      out.add((first: first, last: p));
      first = p + 1;
    }
    return out;
  }

  /// The groups if the lines [here] and [there] are counted alike. Null if hardly any number is in both.
  static List<LineGroup>? _tried(
    Pack pack,
    Pack other,
    List<_Line> here,
    List<_Line> there, {
    required bool through,
  }) {
    if (here.length < _fewest || there.length < _fewest) return null;
    final anchors = _common(here, there, through: through);
    final least = math.min(_names(here, through).length, _names(there, through).length);
    // Of a short hymn all have to fit.
    if (anchors.length < _fewest || anchors.length < least * (least < 5 ? 1 : 0.7)) return null;
    return _between(pack, other, here, there, anchors, through: through);
  }

  /// Whether most of a text is in groups, and most of that in small ones. For whole books, a comparison of
  /// the sentences tells more.
  static bool _isFine(Pack pack, Pack other, List<LineGroup> groups) {
    var here = 0, there = 0, small = 0;
    for (final g in groups) {
      final a = g.to - g.from, b = g.otherTo - g.otherFrom;
      here += a;
      there += b;
      if (a <= _small && b <= _small * 2) small += a;
    }
    return small * 2 >= here && (here >= pack.tokenCount * 0.7 || there >= other.tokenCount * 0.7);
  }

  static const _small = 1500;

  static const _fewest = 2;

  /// How much of [pack] has a passage beside it by its number, and how many different ones there are.
  static ({double share, int passages}) _byNumber(Pack pack, Pack other) {
    var found = 0;
    final there = <String>{};
    for (var p = 0; p < pack.passageCount; p++) {
      final beside = besideByNumber(pack, p, other);
      if (beside.isEmpty) continue;
      found++;
      if (!isHeading(pack.refs[p])) there.addAll([for (final q in beside) other.refs[q]]);
    }
    return (share: found / pack.passageCount, passages: there.length);
  }

  /// Where a line begins of which the number is known, in the order of the text. The number can be the last
  /// part of a reference, or the one before it: `7.170.230` can be line 230 of an English *Aeneid* and render the
  /// Latin from line 170 on. A first part that all have, as `1.7.170`, may say nothing.
  static List<List<_Line>> _numbered(Pack pack) {
    final parts = [for (var p = 0; p < pack.passageCount; p++) _numbersOf(pack.refs[p])];
    final same =
        parts.every((p) => p.isEmpty || p.first == parts.first.firstOrNull) &&
        parts.any((p) => p.length > 1);
    return [
      for (final up in const [0, 1])
        for (final skip in [0, if (same) 1])
          if (parts.any((p) => p.length > up + skip)) _lines(pack, parts, up, skip),
    ];
  }

  static List<_Line> _lines(Pack pack, List<List<String>> parts, int up, int skip) {
    final sections = [
      for (final p in parts)
        p
            .sublist(
              math.min(skip, p.length),
              math.max(math.min(skip, p.length), p.length - 1 - up),
            )
            .join('.'),
    ];
    final out = <_Line>[];
    String? before;
    for (var p = 0; p < pack.passageCount; p++) {
      if (parts[p].length <= up + skip || pack.end(p) <= pack.start(p)) continue;
      final number = int.tryParse(parts[p][parts[p].length - 1 - up]);
      final name = '${sections[p]}.$number';
      if (number == null || up == 0 && !_isNumbered(pack.refs[p]) || up > 0 && name == before) {
        continue;
      }
      before = name;
      out.add((at: pack.start(p), section: sections[p], number: number, first: true));
    }
    // Marks can follow the count of another edition, so the numbers of the passages come first.
    final known = {for (final l in out) _name(l, false)};
    for (final a in pack.annotations) {
      if (a.type != 'milestone' || !const {'line', 'card'}.contains(a.data['unit'])) continue;
      final number = int.tryParse(a.data['n'] ?? '');
      if (number == null || a.start >= pack.tokenCount) continue;
      final p = pack.passageOf(a.start);
      final line = (
        at: a.start,
        section: sections[p],
        number: number,
        first: a.start == pack.start(p),
      );
      if (!known.contains(_name(line, false))) out.add(line);
    }
    return out.indexed.toList().sorted();
  }

  /// `1`, `33` for `1.33.p1`.
  static List<String> _numbersOf(String ref) {
    final parts = ref.split('.');
    while (parts.isNotEmpty && !_digit.hasMatch(parts.last)) {
      parts.removeLast();
    }
    return parts;
  }

  static final _digit = RegExp(r'^\d');

  /// `1.33` and `1.33.p1`, but not the name of a speaker, `1.speaker3`, nor a second paragraph.
  static bool _isNumbered(String ref) {
    final last = ref.substring(ref.lastIndexOf('.') + 1);
    return _digit.hasMatch(last) || last == 'p1';
  }

  /// Whether the numbers grow through the whole text, and do not begin anew in each book.
  static bool _goesOn(List<_Line> lines) {
    if (_names(lines, true).length < _names(lines, false).length * 0.5) return false;
    var back = 0;
    for (var i = 1; i < lines.length; i++) {
      if (lines[i].number < lines[i - 1].number) back++;
    }
    return back * 50 < lines.length;
  }

  static String _name(_Line l, bool through) =>
      through ? '${l.number}' : '${l.section}.${l.number}';

  /// The first place of each number.
  static Map<String, _Line> _names(List<_Line> lines, bool through) {
    final out = <String, _Line>{};
    for (final l in lines) {
      out.putIfAbsent(_name(l, through), () => l);
    }
    return out;
  }

  /// The lines whose number both have, in the longest row that has the same order in both. Editors move
  /// lines, and there are misprints.
  static List<(_Line, _Line)> _common(
    List<_Line> here,
    List<_Line> there, {
    required bool through,
  }) {
    final other = _names(there, through);
    final pairs = [
      for (final MapEntry(key: name, value: l) in _names(here, through).entries)
        if (other[name] case final o?) (l, o),
    ];
    return _inOrder(pairs, (l) => l.at);
  }

  /// The longest row of [pairs] that is in the same order in both texts. The pairs are in the order of the first.
  static List<(T, T)> _inOrder<T>(List<(T, T)> pairs, int Function(T) place) {
    // The last pair of the best row of each length, and what stands before each pair in its row.
    final ends = <int>[], before = List.filled(pairs.length, -1);
    for (var i = 0; i < pairs.length; i++) {
      var low = 0, high = ends.length;
      while (low < high) {
        final middle = (low + high) >> 1;
        place(pairs[ends[middle]].$2) < place(pairs[i].$2) ? low = middle + 1 : high = middle;
      }
      if (low > 0) before[i] = ends[low - 1];
      low == ends.length ? ends.add(i) : ends[low] = i;
    }
    final out = <(T, T)>[];
    for (var i = ends.lastOrNull ?? -1; i >= 0; i = before[i]) {
      if (out.isEmpty || place(out.last.$1) > place(pairs[i].$1)) out.add(pairs[i]);
    }
    return out.reversed.toList();
  }

  static List<LineGroup> _between(
    Pack pack,
    Pack other,
    List<_Line> here,
    List<_Line> there,
    List<(_Line, _Line)> anchors, {
    required bool through,
  }) {
    // Names of speakers and headings belong to what follows them, and to each other.
    final heads = [for (final (a, b) in anchors) (_headsBefore(pack, a), _headsBefore(other, b))];

    // Where the lines after one end at the latest: with the book, if the numbers begin anew in each.
    int limit(Pack p, List<_Line> lines, _Line from) {
      if (through) return p.tokenCount;
      var low = 0, high = lines.length;
      while (low < high) {
        final middle = (low + high) >> 1;
        lines[middle].at <= from.at ? low = middle + 1 : high = middle;
      }
      while (low < lines.length && lines[low].section == from.section) {
        low++;
      }
      return low < lines.length ? _headsBefore(p, lines[low]) : p.tokenCount;
    }

    final out = <LineGroup>[];
    void add(int from, int to, int otherFrom, int otherTo) {
      if (to > from && otherTo > otherFrom) {
        out.add((from: from, to: to, otherFrom: otherFrom, otherTo: otherTo));
      }
    }

    // What stands above the first number that both have, unless one has a whole introduction there.
    void above(int from, int to, int otherFrom, int otherTo) {
      final a = to - from, b = otherTo - otherFrom;
      if (a <= math.max(b * 4, 40) && b <= math.max(a * 4, 40)) add(from, to, otherFrom, otherTo);
    }

    above(0, heads.first.$1, 0, heads.first.$2);
    for (final (i, (a, b)) in anchors.indexed) {
      final (top, otherTop) = heads[i];
      final both = top < a.at && otherTop < b.at;
      if (both) add(top, a.at, otherTop, b.at);
      final next = i + 1 < anchors.length ? heads[i + 1] : (pack.tokenCount, other.tokenCount);
      final end = math.min(next.$1, limit(pack, here, a));
      final otherEnd = math.min(next.$2, limit(other, there, b));
      add(both ? a.at : top, end, both ? b.at : otherTop, otherEnd);
      if (i + 1 < anchors.length) above(end, next.$1, otherEnd, next.$2);
    }
    return out;
  }

  /// Where the headings begin that stand directly above [line].
  static int _headsBefore(Pack pack, _Line line) {
    if (!line.first) return line.at;
    var p = pack.passageOf(line.at);
    while (p > 0 && isHeading(pack.refs[p - 1])) {
      p--;
    }
    return pack.start(p);
  }

  /// Whether what stands between two numbers renders all lines there. If a translation leaves out
  /// sections, it renders only those whose numbers it has.
  static bool _fits(Pack pack, Pack other, List<LineGroup> groups) {
    var single = (0, 0), several = (0, 0, 0), near = 0, all = 0;
    for (final g in groups) {
      // The side with more passages is the one whose lines are grouped.
      final a = pack.passageOf(g.to - 1) - pack.passageOf(g.from);
      final b = other.passageOf(g.otherTo - 1) - other.passageOf(g.otherFrom);
      final here = g.to - g.from, there = g.otherTo - g.otherFrom;
      if (a == b) {
        single = (single.$1 + here, single.$2 + there);
      } else if (a > b) {
        several = (several.$1 + here, several.$2 + there, several.$3 + _first(pack, g.from, g.to));
      } else {
        // Counted the other way round, as a share of the same lengths.
        final first = _first(other, g.otherFrom, g.otherTo);
        several = (several.$1 + here, several.$2 + there, several.$3 + here * there ~/ first);
      }
    }
    final average = (single.$2 + several.$2) / (single.$1 + several.$1);
    // A few missing lines do no harm where nearly all have their own.
    if (single.$1 < several.$1 * 2) {
      final whole = several.$2 / several.$1, only = several.$2 / several.$3;
      // How long a translation is, as far as enough single lines tell.
      final told = single.$2 > 0 && single.$1 > math.min(1000, math.max(200, several.$1 / 4));
      final usual = told ? single.$2 / single.$1 : 1.0;
      double off(double ratio) => math.log(ratio / usual).abs();
      if (off(whole) >= off(only) || off(whole) > math.log(3)) return false;
    }
    for (final g in groups) {
      final here = g.to - g.from, ratio = (g.otherTo - g.otherFrom) / here;
      all += here;
      if (ratio < average * 3 && ratio * 3 > average) near += here;
    }
    return near >= all * 0.7;
  }

  /// How many words the first passage has that begins at [from].
  static int _first(Pack pack, int from, int to) =>
      math.max(1, math.min(pack.end(pack.passageOf(from)), to) - from);
}

/// A place where the line [number] of [section] begins. It is the [first] word of its passage, or a mark
/// stands within it.
typedef _Line = ({int at, String section, int number, bool first});

extension on List<(int, _Line)> {
  /// By their place, and as they were found where two are at the same one.
  List<_Line> sorted() {
    sort((a, b) => a.$2.at != b.$2.at ? a.$2.at - b.$2.at : a.$1 - b.$1);
    return [for (final (_, l) in this) l];
  }
}

/// The passages from [first] to [last], a section.
typedef _Unit = ({String name, int first, int last});

/// Whether [ref] is a heading, a stage direction or the name of a speaker, as the import calls them: `1.speaker3`.
bool isHeading(String ref) => _heading.hasMatch(ref);

final _heading = RegExp(r'(^|\.)(speaker|stage|head|label)\d*$');
