import 'pack.dart';

/// Places that are cited by what stands beside the text in a print or a manuscript: the columns of
/// Migne with the letters A to D (`199.823B`), and the leaves with their sides and columns (`12rb`).
///
/// They are milestones. Those of Migne have `PL` or `PG` as their unit and the volume before the
/// column. The others have [leafUnit], and as `witness` the siglum of the book, if a text has one.
const leafUnit = 'leaf';

/// The unit of the columns of Migne that are left out, as they cannot be read. Their numbers lead to the
/// translation beside them.
const besideUnit = 'PG beside';

/// The leaves that [annotations] name in other ways, as marks of [leafUnit]: pages with a side
/// (`12r`), also with a column below them (`<cb n="b"/>`), and milestones like `f. 65r`. Where a
/// text has several kinds of milestones of this sort, their unit is taken for the siglum of the book.
List<Annotation> leavesAmong(Iterable<Annotation> annotations) {
  final byUnit = <String, List<(Annotation, String)>>{};
  // The columns come after the page that they are on.
  String? side;
  for (final a in annotations) {
    if (isPlace(a) || !const {'page', 'milestone', 'column'}.contains(a.type)) continue;
    final n = a.data['n'] ?? a.data['folio'] ?? '';
    final m = _side.firstMatch(n);
    final String place;
    if (m != null) {
      place = '${m[1]}${m[2]}${m[3] ?? ''}';
      if (a.type == 'page') side = '${m[1]}${m[2]}';
    } else if (a.type == 'column' && side != null && const {'a', 'b'}.contains(n)) {
      place = '$side$n';
    } else {
      if (a.type == 'page') side = null;
      continue;
    }
    (byUnit[a.type == 'milestone' ? a.data['unit'] ?? '' : ''] ??= []).add((a, place));
  }
  return [
    for (final MapEntry(key: unit, value: marks) in byUnit.entries)
      for (final (a, place) in marks)
        Annotation('milestone', a.start, a.end, {
          'unit': leafUnit,
          'n': place,
          if (byUnit.length > 1 && unit.isNotEmpty) 'witness': unit,
        }),
  ];
}

final _side = RegExp(r'^(?:f|ff|fol|folio)?\.?\s*(\d{1,4})\s?([rv])\.?\s?([ab])?$');

/// Whether [a] marks a column of Migne or a part of one.
bool isColumn(Annotation a) => const {'PL', 'PG', besideUnit}.contains(a.data['unit']);

/// Whether the place [part] is [whole] or lies in it: `12rb` in `12r`, `199.823B` in `199.823`.
bool isPlaceWithin(String part, String whole) =>
    part.startsWith(whole) &&
    (part.length == whole.length ||
        _whole.hasMatch(whole) && _rest.hasMatch(part.substring(whole.length)));

final _whole = RegExp(r'\d[rv]?$');
final _rest = RegExp(r'^(?:[rv]?[a-e]?|[A-D])$');

/// What `12rb` lies in, from the smallest: `12r`, `12`.
Iterable<String> placesAbove(String n) sync* {
  final m = _parts.firstMatch(n);
  if (m == null) return;
  if (m[2] != null && m[3] != null) yield '${m[1]}${m[2]}';
  yield m[1]!;
}

final _parts = RegExp(r'^(.*\d)(?=[^\d])([rv])?([a-eA-D])?$');

/// [ref] as the marks have it, if a reader writes a place of a print: `PL 199, 823 B`,
/// `fol. 12 recto b`, `f. XIIv`, `vol. II, fol. 3v`. Null for anything else.
String? writtenPlace(String ref) {
  final text = ref.trim();
  if (_migne.firstMatch(text) case final m?) {
    final volume = m[1] == null ? null : _number(m[1]!);
    if (m[1] != null && volume == null) return null;
    final letter = (m[3] ?? '').toUpperCase();
    // A number alone may be anything.
    if (volume == null && letter.isEmpty) return null;
    return '${volume == null ? '' : '$volume.'}${m[2]}$letter';
  }
  if (_leaf.firstMatch(text) case final m?) {
    final volume = m[1] == null ? null : _number(m[1]!), leaf = _number(m[2]!);
    if (leaf == null || m[1] != null && volume == null) return null;
    // `xiv` is a number, and `civ` part of a title.
    if (int.tryParse(m[2]!) == null && !text.contains(_leafSign)) return null;
    final side = (m[3] ?? '').toLowerCase();
    return [
      if (volume != null) '$volume.',
      '$leaf',
      if (side.isNotEmpty) side.startsWith('r') ? 'r' : 'v',
      (m[4] ?? '').toLowerCase(),
    ].join();
  }
  // With a sign before it, the number of a page alone will do.
  if (_page.firstMatch(text) case final m?) return '${m[1]}${(m[2] ?? '').toLowerCase()}';
  return null;
}

final _page = RegExp(
  r'^(?:pp?\.|pag\.|S\.|fol(?:io|\.)?|ff?\.|Bl\.)\s*(\d{1,4})\s?([a-d])?$',
  caseSensitive: false,
);
final _leafSign = RegExp(r'\b(?:f|ff|bl|fol|folio)\b', caseSensitive: false);
final _migne = RegExp(
  r'^(?:(?:PL|PG|P\.\s?[LG]\.)\s*,?\s*)?(?:(?:vol\.|t\.)?\s*(\d{1,3}|[IVXLC]+)\s*[.,:]\s*)?(?:col\.\s*)?'
  r'(\d{1,4})\s?([A-Da-d])?$',
);
final _leaf = RegExp(
  r'^(?:(?:vol\.|t\.|Bd\.)?\s*(\d{1,3}|[IVXLC]+)\s*[.,:]\s*)?(?:(?:fol(?:io|\.)?|ff?\.|Bl\.)\s*)?'
  r'(\d{1,4}|[ivxlc]+?)\s?(recto|verso|ro|vo|[rv])[°º]?\.?(?:\s*,?\s*(?:col\.\s*)?([a-d]))?$',
  caseSensitive: false,
);

int? _number(String s) {
  if (int.tryParse(s) case final n?) return n;
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100};
  var sum = 0, last = 0;
  for (final c in s.toUpperCase().split('').reversed) {
    final value = values[c];
    if (value == null) return null;
    sum += value < last ? -value : value;
    if (value > last) last = value;
  }
  return sum;
}

/// How the words [from] up to [to] of [pack] are cited by the print or the manuscript that they
/// stand in: `PL 199, 823 B–D`, `fol. 12rb–va`. Null if there are no such marks.
String? citedPlace(Pack pack, int from, int to) {
  final all = pack.places;
  if (all.isEmpty || from >= to) return null;
  final out = <String>[];
  for (final MapEntry(key: witness, value: marks) in all.entries) {
    final last = _before(marks, to - 1);
    if (last < 0) continue;
    // What stands before the first mark is cited by the first.
    final first = _before(marks, from);
    final a = marks[first < 0 ? 0 : first].data['n']!, b = marks[last].data['n']!;
    // Beyond the leaves that have a number.
    if (a.isEmpty || b.isEmpty) continue;
    final unit = marks[last].data['unit'];
    final place = unit == leafUnit ? _leaves(a, b) : '$unit ${_columns(a, b)}';
    out.add(all.length > 1 && witness.isNotEmpty ? '$witness: $place' : place);
  }
  return out.isEmpty ? null : out.join('; ');
}

/// The last of [marks] that stands at [token] or before it, or -1.
int _before(List<Annotation> marks, int token) {
  var low = -1, high = marks.length - 1;
  while (low < high) {
    final mid = (low + high + 1) >> 1;
    marks[mid].start <= token ? low = mid : high = mid - 1;
  }
  return low;
}

(String, String) _volume(String n) {
  final dot = n.indexOf('.');
  return dot < 0 ? ('', n) : (n.substring(0, dot), n.substring(dot + 1));
}

String _spaced(String column) => column.replaceFirstMapped(RegExp(r'[A-D]$'), (m) => ' ${m[0]}');

String _columns(String a, String b) {
  final (volume, first) = _volume(a);
  final (volumeB, last) = _volume(b);
  if (a == b) return '$volume, ${_spaced(first)}';
  if (volume != volumeB) return '$volume, ${_spaced(first)} – $volumeB, ${_spaced(last)}';
  final column = RegExp(r'^\d+').stringMatch(first);
  if (column != null && last.startsWith(RegExp('$column[A-D]'))) {
    final letter = first.substring(column.length);
    return '$volume, $column ${letter.isEmpty ? 'A' : letter}–${last.substring(column.length)}';
  }
  return '$volume, ${_spaced(first)}–${_spaced(last)}';
}

String _leaves(String a, String b) {
  final (volume, first) = _volume(a);
  final (volumeB, last) = _volume(b);
  final sign = first.contains(RegExp('[rv]')) || last.contains(RegExp('[rv]')) ? 'fol.' : 'p.';
  final before = volume.isEmpty ? '' : 'vol. $volume, ';
  if (a == b) return '$before$sign $first';
  if (volume != volumeB) return '$before$sign $first – vol. $volumeB, $sign $last';
  final leaf = RegExp(r'^\d+').stringMatch(first);
  final rest = leaf != null && last.startsWith(RegExp('$leaf[rva-e]'))
      ? last.substring(leaf.length)
      : last;
  return '$before$sign $first–$rest';
}

/// How [mark] is shown within the text, without the volume: `823 B`, `12rb`. Null for marks of
/// another kind.
String? shownPlace(Annotation mark) {
  if (!isPlace(mark) || mark.data['n']!.isEmpty) return null;
  final (_, place) = _volume(mark.data['n']!);
  return _spaced(place);
}

/// Whether [a] marks a place of a print or a manuscript. One without a number ends the last of them.
bool isPlace(Annotation a) =>
    a.type == 'milestone' &&
    const {'PL', 'PG', leafUnit}.contains(a.data['unit']) &&
    a.data['n'] != null;
