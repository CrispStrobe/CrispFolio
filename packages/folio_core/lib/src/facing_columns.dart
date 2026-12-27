import 'match_texts.dart';
import 'pack.dart';
import 'work_identity.dart' show basePackId;

/// The ids that the volume of the Patrologia Graeca with [id] can have in another language or reading: `pg.124` for
/// `migne-graeca.124`. For a single work, `pg46.vita-macrinae`, that is the volume that holds its Latin,
/// `migne-graeca.46.la`. None for other texts.
Set<String> sameVolume(String id) {
  if (_workId.firstMatch(id) case final m?) {
    return {'migne-graeca.${m[1]}${m[2] == null ? '' : '.${m[2]}'}.la'};
  }
  final volume = _volumeId.firstMatch(id)?[1];
  return volume == null
      ? const {}
      : ({
          for (final kind in const ['pg.', 'migne-graeca.']) '$kind$volume',
          for (final language in const ['grc', 'la']) 'migne-graeca.$volume.$language',
        }..remove(id));
}

final _volumeId = RegExp(r'^(?:pg|migne-graeca)\.(\d+(?:\.\d+)?)(?:\.(?:grc|la))?$');

/// A work by itself: `pg87-2.in-isaiam`.
final _workId = RegExp(r'^pg(\d+)(?:-(\d))?\.[a-z]');

/// Whether the two texts can stand side by side as they are.
bool standTogether(Pack a, Pack b) => FacingColumns.of(a, b) != null || dividedAlike(a, b);

/// How the Greek columns of a volume of the Patrologia Graeca run beside the Latin ones that translate them, if
/// two texts have them apart. Migne printed both on each page, line by line at the same height, so that `124.501B`
/// stands beside `124.502B`.
class FacingColumns {
  FacingColumns._(this._stretches, Pack pack, Pack other)
    : _here = _LikeWords(pack),
      _there = _LikeWords(other),
      _fine = List.filled(_stretches.length, null);

  /// Those of [pack] and [other], or null if these are not two languages of the same volume.
  static FacingColumns? of(Pack pack, Pack other) {
    final known = _known[pack] ??= Expando();
    return (known[other] ??= (_find(pack, other),)).$1;
  }

  static final _known = Expando<Expando<(FacingColumns?,)>>();

  static FacingColumns? _find(Pack pack, Pack other) {
    if (pack.info.language == other.info.language) return null;
    final a = _parts(pack), b = a.isEmpty ? a : _parts(other);
    if (b.isEmpty) return null;
    final out = <_Stretch>[];
    for (final MapEntry(key: (volume, column), value: here) in a.entries) {
      // The two columns of a page are 501 and 502, never 502 and 503.
      final there = b[(volume, column.isOdd ? column + 1 : column - 1)];
      if (there == null) continue;
      final letters = [
        for (final l in here.keys)
          if (there.containsKey(l)) l,
      ]..sort();
      for (final (i, l) in letters.indexed) {
        // Where one of the two lacks a letter, the part before it goes on.
        final next = i + 1 < letters.length ? letters[i + 1] : null;
        (int, int) span(Map<String, (int, int)> parts) => (
          parts[l]!.$1,
          next != null && parts[next]!.$1 > parts[l]!.$1
              ? parts[next]!.$1
              : parts.entries
                    .where((e) => e.key.compareTo(l) >= 0)
                    .map((e) => e.value.$2)
                    .reduce((x, y) => x > y ? x : y),
        );
        final s = span(here), t = span(there);
        if (s.$2 > s.$1 && t.$2 > t.$1) {
          out.add((from: s.$1, to: s.$2, otherFrom: t.$1, otherTo: t.$2));
        }
      }
    }
    // A short work may be all there with fewer.
    if (out.length < 8 && out.length * 2 < a.length) return null;
    out.sort((x, y) => x.from - y.from);
    return FacingColumns._(out, pack, other);
  }

  /// So many words from its place, by the length of the lines, a translation is looked for.
  static const _reach = 70;

  /// Stretch [i], divided further at words that look alike in both languages, such as names, or `ἀπόστολος` and
  /// `apostolus`, if they stand once in each and not far from where they are expected.
  List<_Stretch> _divided(int i) => _fine[i] ??= () {
    final s = _stretches[i], much = (s.otherTo - s.otherFrom) / (s.to - s.from);
    final there = _there.once(s.otherFrom, s.otherTo);
    final pairs = [
      for (final MapEntry(key: word, value: t) in _here.once(s.from, s.to).entries)
        if (there[word] case final u?)
          if ((s.otherFrom + (t - s.from) * much - u).abs() <= _reach) (t, u),
    ]..sort((x, y) => x.$1 - y.$1);
    // The longest row of them that has the same order in both.
    final longest = List.filled(pairs.length, 1), before = List.filled(pairs.length, -1);
    var last = -1;
    for (var i = 0; i < pairs.length; i++) {
      for (var j = 0; j < i; j++) {
        if (pairs[j].$2 < pairs[i].$2 && longest[j] >= longest[i]) {
          longest[i] = longest[j] + 1;
          before[i] = j;
        }
      }
      if (last < 0 || longest[i] > longest[last]) last = i;
    }
    final cuts = [(s.to, s.otherTo)];
    for (var i = last; i >= 0; i = before[i]) {
      if (pairs[i].$1 > s.from && pairs[i].$2 > s.otherFrom) cuts.add(pairs[i]);
    }
    cuts.add((s.from, s.otherFrom));
    return [
      for (var i = cuts.length - 1; i > 0; i--)
        (from: cuts[i].$1, to: cuts[i - 1].$1, otherFrom: cuts[i].$2, otherTo: cuts[i - 1].$2),
    ];
  }();

  /// The parts of the columns: where the words of each letter begin and end.
  static Map<(String, int), Map<String, (int, int)>> _parts(Pack pack) {
    final out = <(String, int), Map<String, (int, int)>>{};
    // The passages of single works are numbered by the columns: `585.2` is the second in column 585.
    if (_workId.firstMatch(basePackId(pack.info.id))?[1] case final volume?) {
      for (var i = 0; i < pack.passageCount; i++) {
        final column = int.tryParse(pack.refs[i].split('.').first);
        if (column == null || column == 0) continue;
        out.update(
          (volume, column),
          (parts) => {'A': (parts['A']!.$1, pack.end(i))},
          ifAbsent: () => {'A': (pack.start(i), pack.end(i))},
        );
      }
      return out;
    }
    final marks = [
      for (final (i, a) in pack.annotations.indexed)
        if (a.type == 'milestone' && a.data['unit'] == 'PG' && a.data['n'] != null) (i, a),
    ]..sort((x, y) => x.$2.start != y.$2.start ? x.$2.start - y.$2.start : x.$1 - y.$1);
    for (final (i, (_, a)) in marks.indexed) {
      final m = _place.firstMatch(a.data['n']!);
      if (m == null) continue;
      final end = i + 1 < marks.length ? marks[i + 1].$2.start : pack.tokenCount;
      (out[(m[1]!, int.parse(m[2]!))] ??= {}).putIfAbsent(m[3] ?? 'A', () => (a.start, end));
    }
    return out;
  }

  static final _place = RegExp(r'^([\d.]+)\.(\d+)([A-D])?$');

  final List<_Stretch> _stretches;
  final List<List<_Stretch>?> _fine;
  final _LikeWords _here, _there;

  /// What stands beside the words [from] up to [to]: a stretch of the other text for each column, none if nothing
  /// does.
  List<({int from, int to})> beside(int from, int to) {
    final out = <({int from, int to})>[];
    var low = 0, high = _stretches.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      _stretches[mid].to <= from ? low = mid + 1 : high = mid;
    }
    for (var i = low; i < _stretches.length && _stretches[i].from < to; i++) {
      for (final s in _divided(i)) {
        if (s.to <= from || s.from >= to) continue;
        final much = (s.otherTo - s.otherFrom) / (s.to - s.from);
        int at(int t) => s.otherFrom + ((t.clamp(s.from, s.to) - s.from) * much).round();
        final a = at(from), b = at(to);
        if (b <= a) continue;
        if (out.isNotEmpty && out.last.to == a) {
          out.last = (from: out.last.from, to: b);
        } else {
          out.add((from: a, to: b));
        }
      }
    }
    return out;
  }
}

/// The words of a text as they look in any language, see [likeKey].
class _LikeWords {
  _LikeWords(this._pack) : _text = _pack.layer('text')!;

  final Pack _pack;
  final Layer _text;
  final _known = <int, String?>{};

  /// Where the words stand that occur once from [from] up to [to].
  Map<String, int> once(int from, int to) {
    final out = <String, int>{}, twice = <String>{};
    for (var t = from; t < to; t++) {
      final word = _known.putIfAbsent(
        _text.id(t),
        () => likeKey(_text.value(t), _pack.info.language),
      );
      if (word == null) continue;
      if (out.containsKey(word)) twice.add(word);
      out[word] = t;
    }
    return out..removeWhere((word, _) => twice.contains(word));
  }
}

typedef _Stretch = ({int from, int to, int otherFrom, int otherTo});
