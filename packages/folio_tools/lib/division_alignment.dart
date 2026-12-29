/// Conservative passage-level proposals for two editions of a work.
library;

import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';

typedef Division = ({int a, int b, int c, int d});
typedef Plan = ({List<Division> blocks, double distance, String method});

/// All intervals are half-open. Prefer the printed order unless a
/// relocation has a clear advantage. Limit the search on large inputs.
Plan? divisionPlan(
  List<int> source,
  List<int> target, {
  bool chapterRuns = false,
  bool orderedOnly = false,
}) {
  final n = source.length, m = target.length;
  if (math.min(n, m) < 4 || (n - m).abs() > 1 || [...source, ...target].any((v) => v <= 0)) {
    return null;
  }
  List<double> profile(List<int> sizes) {
    final total = sizes.reduce((a, b) => a + b);
    return [for (final v in sizes) v / total];
  }

  final x = profile(source), y = profile(target);
  Plan? fit(List<Division> blocks, String method) {
    var error = 0.0, spread = 0.0;
    for (final p in blocks) {
      final a = x[p.a] + (p.b - p.a == 2 ? x[p.a + 1] : 0);
      final b = y[p.c] + (p.d - p.c == 2 ? y[p.c + 1] : 0);
      final delta = (a - b).abs();
      if (delta > .25 * math.max(a, b)) return null;
      error += delta;
      spread += (a - 1 / blocks.length).abs() + (b - 1 / blocks.length).abs();
    }
    // A flat histogram carries little information, even with zero error.
    if (error > .09 || spread < .24 || error > spread * .2) return null;
    return (blocks: blocks, distance: error / 2, method: method);
  }

  if (n == m) {
    final direct = fit([for (var i = 0; i < n; i++) (a: i, b: i + 1, c: i, d: i + 1)], 'ordered');
    if (direct != null) return direct;
  }
  if (orderedOnly || math.max(n, m) > 100) return null;
  Plan? best;
  var second = double.infinity;
  void consider(Plan? p) {
    if (p == null) return;
    if (best == null || p.distance < best!.distance) {
      second = best?.distance ?? second;
      best = p;
    } else {
      second = math.min(second, p.distance);
    }
  }

  if (n == m) {
    for (var from = 0; from < n; from++) {
      for (var to = 0; to < n; to++) {
        if (from == to || from == to + 1) continue; // Adjacent swaps occur twice.
        final order = List.generate(n, (i) => i);
        order.insert(to, order.removeAt(from));
        consider(
          fit([for (final (i, j) in order.indexed) (a: i, b: i + 1, c: j, d: j + 1)], 'relocated'),
        );
      }
    }
    // A contiguous move exchanges two adjacent runs. Enumerate each
    // permutation once. Singletons already compete in the search above.
    if (chapterRuns && n >= 6 && n <= 40) {
      for (var start = 0; start <= n - 4; start++) {
        for (var middle = start + 2; middle <= n - 2; middle++) {
          for (var end = middle + 2; end <= n; end++) {
            final order = [
              for (var j = 0; j < start; j++) j,
              for (var j = middle; j < end; j++) j,
              for (var j = start; j < middle; j++) j,
              for (var j = end; j < n; j++) j,
            ];
            consider(
              fit([
                for (final (i, j) in order.indexed) (a: i, b: i + 1, c: j, d: j + 1),
              ], 'relocated-run'),
            );
          }
        }
      }
    }
  } else {
    for (var split = 0; split < math.min(n, m); split++) {
      final blocks = <Division>[];
      for (var i = 0; i < math.min(n, m); i++) {
        final a = i + (n > m && i > split ? 1 : 0), c = i + (m > n && i > split ? 1 : 0);
        blocks.add((
          a: a,
          b: a + (n > m && i == split ? 2 : 1),
          c: c,
          d: c + (m > n && i == split ? 2 : 1),
        ));
      }
      consider(fit(blocks, 'split'));
    }
  }
  final first = best;
  if (first == null || second - first.distance < .005) return null;
  if (first.method == 'relocated-run' && first.distance > .025) return null;
  return first;
}

List<int> passageSizes(Pack p) => [for (var i = 0; i < p.passageCount; i++) p.end(i) - p.start(i)];

/// Learn tentative word correspondences from independent occurrences near
/// comparable positions. A burst of repeats in one sentence counts only once.
List<List<(int, int)>> landmarks(Pack a, Pack b, Plan plan) {
  final left = a.layer('form')!, right = b.layer('form')!;
  final lx = List.filled(left.terms.length, 0), ly = List.filled(right.terms.length, 0);
  for (var i = 0; i < a.tokenCount; i++) {
    lx[left.id(i)]++;
  }
  for (var j = 0; j < b.tokenCount; j++) {
    ly[right.id(j)]++;
  }
  final radius = 24;
  bool eligible(int count, int size) => count >= 3 && count <= math.min(200, size ~/ 50);
  // Retain a sparse table of word pairs. Bound memory on book-length inputs.
  final counts = <(int, int), ({int hits, int last})>{};
  final empty = [for (final _ in plan.blocks) <(int, int)>[]];
  if (a.tokenCount > 150000 || b.tokenCount > 150000) return empty;
  void visit(Division p, void Function(int, int, int, int) pair) {
    final x = a.start(p.a), y = b.start(p.c), end = a.end(p.b - 1), stop = b.end(p.d - 1);
    for (var i = x; i < end; i++) {
      final u = left.id(i);
      if (!eligible(lx[u], a.tokenCount)) continue;
      final center = y + ((i - x) * (stop - y) ~/ (end - x));
      for (var j = math.max(y, center - radius); j < math.min(stop, center + radius + 1); j++) {
        final v = right.id(j);
        if (eligible(ly[v], b.tokenCount)) pair(i, j, u, v);
      }
    }
  }

  for (final p in plan.blocks) {
    visit(p, (i, j, u, v) {
      final old = counts[(u, v)];
      if (old == null) {
        if (counts.length < 500000) counts[(u, v)] = (hits: 1, last: i);
      } else if (i - old.last > 2 * radius) {
        counts[(u, v)] = (hits: old.hits + 1, last: i);
      }
    });
    if (counts.length >= 500000) return empty;
  }
  final bestX = List.filled(lx.length, -1), bestY = List.filled(ly.length, -1);
  final scoresX = List.filled(lx.length, 0.0), scoresY = List.filled(ly.length, 0.0);
  void rank(int u, int v, double score, List<int> best, List<double> scores) {
    if (score > scores[u]) {
      best[u] = v;
      scores[u] = score;
    } else if (score == scores[u]) {
      best[u] = -1;
    }
  }

  counts.forEach((key, stat) {
    final (u, v) = key;
    if (stat.hits < 3) return;
    final score = stat.hits / math.sqrt(lx[u] * ly[v]);
    if (score < .35) return;
    rank(u, v, score, bestX, scoresX);
    rank(v, u, score, bestY, scoresY);
  });
  // Longest strictly increasing chain. Reverse equal-source runs so that a
  // token cannot be used twice, even if its translation recurs nearby.
  List<(int, int)> chain(Division p) {
    final pairs = <(int, int)>[];
    visit(p, (i, j, u, v) {
      if (bestX[u] == v && bestY[v] == u) pairs.add((i, j));
    });
    pairs.sort((a, b) => a.$1 == b.$1 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
    final tails = <int>[], previous = <int>[];
    for (final (i, pair) in pairs.indexed) {
      var low = 0, high = tails.length;
      while (low < high) {
        final mid = (low + high) ~/ 2;
        if (pairs[tails[mid]].$2 < pair.$2) {
          low = mid + 1;
        } else {
          high = mid;
        }
      }
      previous.add(low == 0 ? -1 : tails[low - 1]);
      if (low == tails.length) {
        tails.add(i);
      } else {
        tails[low] = i;
      }
    }
    final result = <(int, int)>[];
    for (var i = tails.lastOrNull ?? -1; i >= 0; i = previous[i]) {
      result.add(pairs[i]);
    }
    return result.reversed.toList();
  }

  return plan.blocks.map(chain).toList();
}
