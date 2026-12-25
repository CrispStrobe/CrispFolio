import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// A place that shares words with another, and the text it is in.
typedef SimilarPlace = ({Pack pack, Parallel parallel});

/// Places in the installed texts of the same language that share words with
/// tokens [from] up to [to] of [pack], the closest first. Other editions of the
/// same Bible are left out, unless [texts] names them.
///
/// It pauses often, so that a page stays responsive.
Future<List<SimilarPlace>> similarPlaces(
  Library library,
  Pack pack, {
  int? from,
  int? to,
  List<String>? texts,
  ParallelMode mode = ParallelMode.auto,
}) async {
  final out = <SimilarPlace>[];
  final candidates = [
    for (final p in library.packs)
      if (texts?.contains(p.id) ??
          const {'bible', 'plain'}.contains(p.references) &&
              familyOf(p.language) == familyOf(pack.info.language) &&
              p.language.split('-').first == pack.info.language.split('-').first)
        p.id,
  ];
  for (final id in texts ?? candidates) {
    final other = await library.open(id);
    if (texts == null &&
        other.info.id != pack.info.id &&
        [pack, other].every((p) => p.info.references == 'bible') &&
        dividedAlike(pack, other)) {
      continue;
    }
    final finder = ParallelFinder(pack, other, from: from, to: to, mode: mode);
    final clock = Stopwatch()..start();
    for (final _ in finder.run()) {
      if (clock.elapsedMilliseconds < 12) continue;
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    }
    out.addAll([for (final p in finder.found) (pack: other, parallel: p)]);
  }
  return out..sort((a, b) => b.parallel.score.compareTo(a.parallel.score));
}
