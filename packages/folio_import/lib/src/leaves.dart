import 'dart:math';

import 'package:folio_core/folio_core.dart';

import 'scanned_columns.dart' show pageWords;

/// Leaves of a scan that follow one another: from the image [first] to [last], both sides of each, beginning
/// with the recto of [leaf] in the [volume].
typedef LeafRun = ({int first, int last, String? volume, int leaf});

/// Marks in [pack] where the leaves of a print begin, `12r` and `12v`, of which only the
/// rectos have a number.
///
/// [pack] has the text of the same scan without its pages. They are found by their words in [xml],
/// the DjVu XML of the Internet Archive. Gives how many of the pages with words were not found.
int markLeaves(PackBuilder pack, String xml, List<LeafRun> runs) {
  final words = pack.words;
  const length = 4;
  final places = <String, List<int>>{};
  for (var i = 0; i + length <= words.length; i++) {
    (places[words.sublist(i, i + length).join(' ')] ??= []).add(i);
  }
  final pages = pageWords(xml);
  var from = 0, missing = 0;
  for (final run in runs) {
    // What follows the last leaf is not on it.
    for (var i = run.first; i < pages.length; i++) {
      if (i > run.last && runs.any((r) => r.first == i)) break;
      final page = pages[i], found = <int, int>{};
      if (page.length < length) continue;
      // Words that a line cut in two are one in the text, so the distance changes on the way.
      for (var k = 0; k + length <= min(page.length, 150); k++) {
        for (final at in places[page.sublist(k, k + length).join(' ')] ?? const <int>[]) {
          final start = at - k;
          if (start + length >= from) found.putIfAbsent(start, () => k);
        }
      }
      // The first words of the page that are followed by others near their place.
      int near(int start) => found.keys.where((s) => (s - start).abs() < 12).length;
      final start = found.isEmpty
          ? null
          : (found.keys.toList()
                  ..sort((a, b) => near(a) != near(b) ? near(b) - near(a) : found[a]! - found[b]!))
                .first;
      if (start == null) {
        if (i <= run.last) missing++;
        continue;
      }
      from = max(start, from);
      if (i > run.last) {
        pack.annotations.add(
          Annotation('milestone', from, from, const {'unit': leafUnit, 'n': ''}),
        );
        break;
      }
      final leaf = run.leaf + (i - run.first) ~/ 2, side = (i - run.first).isEven ? 'r' : 'v';
      pack.annotations.add(
        Annotation('milestone', from, from, {
          'unit': leafUnit,
          'n': '${run.volume == null ? '' : '${run.volume}.'}$leaf$side',
        }),
      );
    }
  }
  return missing;
}
