import 'dart:math' as math;

import 'numbering.dart';
import 'pack.dart';

/// A stretch of one text and the one that renders it, as tokens.
typedef LineGroup = ({int from, int to, int otherFrom, int otherTo});

/// How the lines of a poem run beside a translation that numbers only some of them.
///
/// Prose translations of Homer and of the tragedians have a number every five lines or so, at the beginning
/// of a paragraph or within it. So what stands from 35 to 40 renders the lines 35 to 39. The numbers that
/// both texts have divide them into groups; a line belongs to the last one before it.
class LineGroups {
  LineGroups._(this.all);

  /// In the order of the text. They do not overlap, and there may be something between them that only one of
  /// the texts has.
  final List<LineGroup> all;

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
            for (final g in groups.all)
              (from: g.otherFrom, to: g.otherTo, otherFrom: g.from, otherTo: g.to),
          ]);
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
    if (identical(pack, other)) return null;
    for (final p in [pack, other]) {
      // Verses of the Bible are counted elsewhere, and a remark on a line does not go on to the next one.
      if (!const {'plain', 'numbers'}.contains(p.info.references) || p.passageCount < 3) {
        return null;
      }
    }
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
      if (!_heading.hasMatch(pack.refs[p])) there.addAll([for (final q in beside) other.refs[q]]);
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
    // The last pair of the best row of each length, and what stands before each pair in its row.
    final ends = <int>[], before = List.filled(pairs.length, -1);
    for (var i = 0; i < pairs.length; i++) {
      var low = 0, high = ends.length;
      while (low < high) {
        final middle = (low + high) >> 1;
        pairs[ends[middle]].$2.at < pairs[i].$2.at ? low = middle + 1 : high = middle;
      }
      if (low > 0) before[i] = ends[low - 1];
      low == ends.length ? ends.add(i) : ends[low] = i;
    }
    final out = <(_Line, _Line)>[];
    for (var i = ends.lastOrNull ?? -1; i >= 0; i = before[i]) {
      if (out.isEmpty || out.last.$1.at > pairs[i].$1.at) out.add(pairs[i]);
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
    while (p > 0 && _heading.hasMatch(pack.refs[p - 1])) {
      p--;
    }
    return pack.start(p);
  }

  static final _heading = RegExp(r'(^|\.)(speaker|stage|head|label)\d*$');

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
