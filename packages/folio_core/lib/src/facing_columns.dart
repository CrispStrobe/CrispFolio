import 'match_texts.dart';
import 'pack.dart';

/// The ids that the volume of the Patrologia Graeca with [id] can have in another language or reading: `pg.124` for
/// `migne-graeca.124`. None for other texts.
Set<String> sameVolume(String id) {
  final volume = _volumeId.firstMatch(id)?[1];
  return volume == null
      ? const {}
      : ({'pg.$volume', 'migne-graeca.$volume', 'migne-graeca.$volume.grc'}..remove(id));
}

final _volumeId = RegExp(r'^(?:pg|migne-graeca)\.(\d+(?:\.\d+)?)(?:\.grc)?$');

/// Whether the two texts can stand side by side as they are.
bool standTogether(Pack a, Pack b) => FacingColumns.of(a, b) != null || dividedAlike(a, b);

/// How the Greek columns of a volume of the Patrologia Graeca run beside the Latin ones that translate them, if
/// two texts have them apart. Migne printed both on each page, line by line at the same height, so that `124.501B`
/// stands beside `124.502B`.
class FacingColumns {
  FacingColumns._(this._stretches);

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
    if (out.length < 8) return null;
    out.sort((x, y) => x.from - y.from);
    return FacingColumns._(out);
  }

  /// The parts of the columns: where the words of each letter begin and end.
  static Map<(String, int), Map<String, (int, int)>> _parts(Pack pack) {
    final out = <(String, int), Map<String, (int, int)>>{};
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
      final s = _stretches[i];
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
    return out;
  }
}

typedef _Stretch = ({int from, int to, int otherFrom, int otherTo});
