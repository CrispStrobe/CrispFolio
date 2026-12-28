import 'links.dart';
import 'pack.dart';

/// The indexed editions use one passage per column. A title alone does
/// not identify the coordinate system of an imported text.
bool hasBekkerColumns(Pack pack) =>
    pack.info.source.contains('aristotle.johnhboyer.com') &&
    Uri.tryParse(pack.info.source)?.host == 'aristotle.johnhboyer.com';

/// A suggested translation boundary, not a verified citation. The counters
/// refer to distinct source/target token links on each side of the source
/// boundary. [crossingWeight] is the weighted count that contradicts the
/// proposed cut (a sure link weighs three, another link weighs one).
typedef LineProjection = ({
  String ref,
  int sourceToken,
  int targetToken,
  int beforeLinks,
  int afterLinks,
  int crossingWeight,
});

/// Projects line markers through existing word links. Limit this to matching
/// passage references: crossing or mismatched columns must be reconciled
/// before projecting finer references. The result is deliberately separate
/// from source milestones and never changes the translation text or marks.
///
/// A boundary is proposed only when links attest words on both sides. Choose
/// each cut in sequence to minimize disagreements with word links, subject to the preceding cut,
/// breaking ties by proximity to the first linked word of the following line,
/// then by the relative source position. This handles translated clauses
/// that change word order without forcing links to become monotone.
List<LineProjection> projectLineMarkers(Pack source, int passage, Pack translation) {
  final ref = source.refs[passage];
  final candidates = translation.find(ref);
  if (candidates.length != 1 || translation.refs[candidates.single] != ref) {
    return const [];
  }
  final target = candidates.single;
  final a = source.start(passage), b = source.end(passage);
  final x = translation.start(target), y = translation.end(target);
  if (a == b || x == y) return const [];
  final links = <(int, int), int>{};
  for (final l in linksOf(source, passage, translation)) {
    if (l.source < a || l.source >= b || l.word < x || l.word >= y) continue;
    final pair = (l.source, l.word);
    if (l.sure || !links.containsKey(pair)) links[pair] = l.sure ? 3 : 1;
  }
  final marks = [
    for (final m in source.annotationsOf(passage))
      if (m.type == 'milestone' &&
          m.data['unit'] == 'line' &&
          m.start > a &&
          m.start < b &&
          m.data['n'] != null)
        m,
  ]..sort((p, q) => p.start.compareTo(q.start));
  final out = <LineProjection>[];
  var last = x;
  for (final mark in marks) {
    var before = 0, after = 0, cost = 0;
    var nearest = b, firstAfter = y;
    final deltas = List.filled(y - x, 0);
    for (final MapEntry(key: (s, t), value: weight) in links.entries) {
      if (s < mark.start) {
        before++;
        cost += weight;
        deltas[t - x] -= weight;
      } else {
        after++;
        deltas[t - x] += weight;
        if (s < nearest || s == nearest && t < firstAfter) {
          nearest = s;
          firstAfter = t;
        }
      }
    }
    if (before == 0 || after == 0) continue;
    final expected = x + (mark.start - a) * (y - x) / (b - a);
    int? best;
    var bestCost = 0;
    for (var t = x; t < y; t++) {
      if (t >= last &&
          (best == null ||
              cost < bestCost ||
              cost == bestCost &&
                  ((t - firstAfter).abs() < (best - firstAfter).abs() ||
                      (t - firstAfter).abs() == (best - firstAfter).abs() &&
                          (t - expected).abs() < (best - expected).abs()))) {
        best = t;
        bestCost = cost;
      }
      cost += deltas[t - x];
    }
    if (best == null) continue;
    out.add((
      ref: mark.data['n']!,
      sourceToken: mark.start,
      targetToken: best,
      beforeLinks: before,
      afterLinks: after,
      crossingWeight: bestCost,
    ));
    last = best;
  }
  return out;
}
