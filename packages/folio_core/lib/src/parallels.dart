import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'similar.dart';

/// Two stretches of text that share words: tokens [start] up to [end] of one,
/// [otherStart] up to [otherEnd] of the other. [shared] are the tokens of the
/// first whose words stand in both.
typedef Parallel = ({
  int start,
  int end,
  int otherStart,
  int otherEnd,
  List<int> shared,
  List<int> otherShared,
  double score,
});

/// Auto uses dictionary forms when both texts have them. Exact compares
/// printed tokens, including case and accents. Lemma skips untagged tokens.
enum ParallelMode { auto, exact, spelling, lemma }

typedef ParallelMatch = ({int token, int otherToken, String basis, String key});

typedef _Key = (String, String);

class _Keys {
  _Keys(Pack pack, this.mode, bool tagged)
    : length = pack.tokenCount,
      language = pack.info.language,
      forms = (mode == ParallelMode.exact ? null : pack.layer('word')) ?? pack.layer('form')!,
      exact = mode == ParallelMode.exact ? pack.layer('text') : null,
      lemmas = tagged ? pack.layer('lemma~') : null;

  final int length;
  final String language;
  final ParallelMode mode;
  final Layer forms;
  final Layer? exact, lemmas;

  _Key _key(String term, String basis) =>
      (basis, basis == 'exact' ? term : spellingKey(term, language));

  _Key at(int t) {
    if (exact != null) return _key(exact!.value(t), 'exact');
    final lemma = lemmas?.value(t) ?? '';
    if (lemma.isNotEmpty) return _key(lemma, 'lemma');
    return _key(forms.value(t), 'form');
  }

  // Normalise once per distinct term, not once per occurrence.
  List<int> numbers(Map<_Key, int> ids) {
    List<int> of(Layer layer, String basis) => [
      for (var i = 0; i < layer.terms.length; i++)
        layer.terms[i].isEmpty
            ? -1
            : ids.putIfAbsent(_key(layer.terms[i], basis), () => ids.length),
    ];
    final byForm = mode == ParallelMode.lemma
        ? const <int>[]
        : of(exact ?? forms, exact == null ? 'form' : 'exact');
    final byLemma = lemmas == null ? const <int>[] : of(lemmas!, 'lemma');
    return [
      for (var t = 0; t < length; t++)
        if (lemmas != null && lemmas!.value(t).isNotEmpty)
          byLemma[lemmas!.id(t)]
        else if (mode == ParallelMode.lemma || (exact != null && forms.value(t).isEmpty))
          -1
        else
          byForm[(exact ?? forms).id(t)],
    ];
  }
}

bool _tagged(Pack a, Pack b, ParallelMode mode) =>
    (mode == ParallelMode.auto || mode == ParallelMode.lemma) &&
    a.layerNames.contains('lemma~') &&
    b.layerNames.contains('lemma~');

// Keep each ending pair separate. These are possible correspondences,
// not dictionary forms. A short stem alone is never a search anchor.
String? _latinPartner(String w) {
  if (w.length < 4) return null;
  if (w.endsWith('a')) return '${w}m';
  if (w.endsWith('i')) return '${w}s';
  if (w.length < 5) return null;
  final stem = w.substring(0, w.length - 2);
  return switch (w.substring(w.length - 2)) {
    'am' => '${stem}a',
    'is' => '${stem}i',
    'um' => '${stem}us',
    'us' => '${stem}um',
    'et' => '${stem}it',
    'it' => '${stem}et',
    _ => null,
  };
}

/// Pair repeated keys in reading order. Both lists in [p] are sorted
/// independently, so zipping them would lose changes in word order.
List<ParallelMatch> parallelMatches(
  Pack pack,
  Pack other,
  Parallel p, {
  ParallelMode mode = ParallelMode.auto,
}) {
  final tagged = _tagged(pack, other, mode);
  final here = _Keys(pack, mode, tagged), there = _Keys(other, mode, tagged);
  final positions = <_Key, List<int>>{};
  for (final t in p.otherShared.reversed) {
    (positions[there.at(t)] ??= []).add(t);
  }
  final matches = <ParallelMatch>[];
  final unmatched = <int>[];
  for (final t in p.shared) {
    final k = here.at(t);
    final tokens = positions[k];
    if (tokens == null || tokens.isEmpty) {
      unmatched.add(t);
      continue;
    }
    final u = tokens.removeLast();
    matches.add((token: t, otherToken: u, basis: k.$1, key: k.$2));
  }
  if (unmatched.isNotEmpty) {
    final rest = positions.values.expand((tokens) => tokens);
    if (mode != ParallelMode.auto ||
        tagged ||
        familyOf(pack.info.language) != 'latin' ||
        unmatched.length != 1 ||
        rest.length != 1) {
      throw ArgumentError('Use the same packs and matching mode as the parallel search');
    }
    final t = unmatched.single, u = rest.single;
    final a = here.at(t).$2, b = there.at(u).$2;
    if (_latinPartner(a) != b) {
      throw ArgumentError('Incompatible Latin endings');
    }
    matches.add((token: t, otherToken: u, basis: 'ending', key: '$a / $b'));
    matches.sort((a, b) => a.token.compareTo(b.token));
  }
  return matches;
}

/// Finds quotations that nobody marked, borrowed phrases and parallel accounts:
/// places where several uncommon words of one text stand close together in
/// another, in whatever form and order.
///
/// The idea of weighing rare words and their closeness is that of Tesserae
/// (Coffee and others 2012).
class ParallelFinder {
  ParallelFinder(this.pack, this.other, {int? from, int? to, this.mode = ParallelMode.auto})
    : from = from ?? 0,
      to = to ?? pack.tokenCount;

  final Pack pack, other;
  final ParallelMode mode;

  /// The part of [pack] to compare.
  final int from, to;

  /// What was found, the closest first, once [run] has come to its end.
  List<Parallel> found = const [];

  bool get _same => pack.info.id == other.info.id;

  /// Words between two shared ones.
  static const _gap = 7;

  /// What the uncommon words must weigh. In a Bible, two words that occur a
  /// hundred times each weigh 18.
  static const _least = 14.0;

  /// What all shared words must weigh, less the more others stand between.
  static const _leastScore = 18.0;

  /// Does the work in small steps. Each gives the share that is done.
  Iterable<double> run() sync* {
    found = const [];
    if (familyOf(pack.info.language) != familyOf(other.info.language)) return;
    final tagged = _tagged(pack, other, mode);
    if (!tagged && mode == ParallelMode.lemma) return;
    final numbers = <_Key, int>{};
    final here = _Keys(pack, mode, tagged).numbers(numbers);
    final there = _same ? here : _Keys(other, mode, tagged).numbers(numbers);
    yield 0.1;

    final places = List.generate(numbers.length, (_) => <int>[]);
    final counts = List.filled(numbers.length, 0);
    for (var t = 0; t < there.length; t++) {
      if (there[t] < 0) continue;
      places[there[t]].add(t);
      counts[there[t]]++;
    }
    var all = there.length;
    if (!_same) {
      for (final w in here) {
        if (w >= 0) counts[w]++;
      }
      all += here.length;
    }
    // Words like “and” say nothing, and stand everywhere.
    final common = math.max(20, all ~/ 700);
    double weight(int word) => math.log(all / counts[word]);
    yield 0.2;

    final open = <int, _Cluster>{};
    final out = <Parallel>[];
    void close(_Cluster c) {
      final p = _finish(c, here, there, weight);
      if (p != null) out.add(p);
    }

    for (var i = from; i < to; i++) {
      if ((i - from) % 512 == 0) {
        yield 0.2 + 0.8 * (i - from) / (to - from);
        open.removeWhere((_, c) {
          if (i - c.last <= _gap) return false;
          close(c);
          return true;
        });
      }
      final word = here[i];
      if (word < 0 || counts[word] > common) continue;
      for (final p in places[word]) {
        // Each pair of places once, and no text beside itself.
        if (_same && (from == 0 && to == pack.tokenCount ? p <= i + 20 : (p - i).abs() <= 20)) {
          continue;
        }
        final at = p ~/ _gap;
        _Cluster? near;
        for (final b in [at, at - 1, at + 1]) {
          final c = open[b];
          if (c == null) continue;
          if (i - c.last > _gap) {
            open.remove(b);
            close(c);
          } else if (p >= c.low - _gap && p <= c.high + _gap) {
            near = c;
            break;
          }
        }
        if (near == null) {
          open[at] = _Cluster(i, p, at);
          continue;
        }
        near.add(i, p);
        // It is looked for where it grows.
        if (open[at] == null) {
          open.remove(near.place);
          open[near.place = at] = near;
        }
      }
    }
    open.values.forEach(close);
    // A phrase may have only one uncommon anchor. For short tagged
    // selections also look beyond a matching introductory formula.
    final width = to - from;
    final shortTagged = tagged && width <= 32;
    final hasHit = out.any((hit) => hit.score >= _leastScore);
    final latin = !tagged && width <= 64 && familyOf(pack.info.language) == 'latin';
    if ((hasHit && !shortTagged && !latin) ||
        mode != ParallelMode.auto ||
        width < 5 ||
        width > 512 ||
        (from == 0 && to == pack.tokenCount) ||
        pack.passageOf(from) != pack.passageOf(to - 1)) {
      out.sort((a, b) => b.score.compareTo(a.score));
      found = _distinct(out);
      return;
    }
    // Index only the possible partners of words in this query.
    final variants = <int, int>{};
    if (latin) {
      final keys = _Keys(pack, mode, false);
      for (var t = from; t < to; t++) {
        final w = here[t];
        if (w < 0 || counts[w] > common) continue;
        final partner = _latinPartner(keys.at(t).$2);
        if (partner == null) continue;
        final k = numbers[('form', partner)];
        if (k != null && counts[k] <= common) variants[w] = k;
      }
    }
    // Relax word order only if the two-anchor search failed.
    final reorder = tagged && width >= 6 && width <= 16 && !hasHit;
    final checked = <int>{};
    for (var i = from; i < to; i++) {
      final word = here[i];
      if (word < 0 || counts[word] > common) continue;
      for (final p in places[word]) {
        if (_same && (p - i).abs() <= 20) continue;
        final passage = other.passageOf(p);
        final left = other.start(passage), right = other.end(passage);
        if (reorder &&
            right - left <= width * 2 &&
            checked.add(passage) &&
            (!_same || right + 20 <= from || left >= to + 20)) {
          final available = <int, List<int>>{};
          for (var t = right - 1; t >= left; t--) {
            if (there[t] >= 0) (available[there[t]] ??= []).add(t);
          }
          final keys = <int>{};
          _Cluster? nearby;
          for (var t = from; t < to; t++) {
            final positions = available[here[t]];
            if (positions == null || positions.isEmpty) continue;
            final u = positions.removeLast();
            keys.add(here[t]);
            if (nearby == null) {
              nearby = _Cluster(t, u, 0);
            } else {
              nearby.add(t, u);
            }
          }
          if (nearby != null && keys.length >= 5 && nearby.pairs.length * 5 >= width * 4) {
            close(nearby);
          }
        }
        // Require an unchanged uncommon word and one inflected neighbour
        // in the same order. Score the latter by the more frequent spelling.
        if (variants.isNotEmpty) {
          for (final direction in [-1, 1]) {
            for (var d = 1; d <= 5; d++) {
              final j = i + direction * d;
              if (j < from || j >= to) break;
              final key = here[j], partner = variants[key];
              if (partner == null || key == word || partner == word) continue;
              for (var e = 1; e <= 5; e++) {
                final q = p + direction * e;
                if (q < left || q >= right) break;
                if (there[q] != partner || (_same && (q - j).abs() <= 20)) continue;
                final c = _Cluster(i, p, 0)..add(j, q);
                final hit = _finish(
                  c,
                  here,
                  there,
                  (k) => k == key ? math.min(weight(k), weight(partner)) : weight(k),
                );
                if (hit != null) out.add(hit);
              }
            }
          }
        }
        if (hasHit && !shortTagged) continue;
        bool agrees(int t) => here[t] >= 0 && here[t] == there[p + t - i];
        var lo = i, hi = i + 1;
        while (lo > from && p + lo - i > left && agrees(lo - 1)) {
          lo--;
        }
        // Only the first uncommon word in this run seeds a candidate.
        if (lo < i && here.getRange(lo, i).any((key) => counts[key] <= common)) continue;
        while (hi < to && p + hi - i < right && agrees(hi)) {
          hi++;
        }
        if (hi - lo < 5 || here.getRange(lo, hi).toSet().length < 3) continue;
        final phrase = _Cluster(lo, p + lo - i, 0);
        for (var t = lo + 1; t < hi; t++) {
          phrase.add(t, p + t - i);
        }
        close(phrase);
      }
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    found = _distinct(out);
    if (latin && found.length > 3) found = _balance(found);
  }

  // A repeated introductory formula can occupy every visible result.
  // Keep three strong matches intact. Discount a later hit only when every
  // source token it explains has already appeared in stronger matches.
  List<Parallel> _balance(List<Parallel> hits) {
    final coverage = List.filled(to - from, 0);
    final ranked = <Parallel>[];
    for (final hit in hits) {
      var repeats = hits.length;
      for (final t in hit.shared) {
        repeats = math.min(repeats, coverage[t - from]++);
      }
      if (repeats < 3) {
        ranked.add(hit);
        continue;
      }
      ranked.add((
        start: hit.start,
        end: hit.end,
        otherStart: hit.otherStart,
        otherEnd: hit.otherEnd,
        shared: hit.shared,
        otherShared: hit.otherShared,
        score: hit.score / (1 + math.log(repeats - 1)),
      ));
    }
    return ranked..sort((a, b) => b.score.compareTo(a.score));
  }

  /// Weighs a cluster and adds the common words that agree as well.
  Parallel? _finish(_Cluster c, List<int> here, List<int> there, double Function(int) weight) {
    if (c.pairs.length < 2) return null;
    // Every word counts once on each side.
    final usedHere = <int>{}, usedThere = <int>{}, words = <int>{};
    var sum = 0.0;
    for (final (i, p) in c.pairs) {
      if (usedHere.contains(i) || usedThere.contains(p)) continue;
      usedHere.add(i);
      usedThere.add(p);
      if (words.add(here[i])) sum += weight(here[i]);
    }
    if (words.length < 2 || sum < _least) return null;
    final start = usedHere.reduce(math.min), end = usedHere.reduce(math.max) + 1;
    final otherStart = usedThere.reduce(math.min), otherEnd = usedThere.reduce(math.max) + 1;
    final left = <int, List<int>>{};
    for (var p = otherStart; p < otherEnd; p++) {
      if (!usedThere.contains(p)) (left[there[p]] ??= []).add(p);
    }
    for (var i = start; i < end; i++) {
      if (usedHere.contains(i) || here[i] < 0) continue;
      final p = left[here[i]];
      if (p == null || p.isEmpty) continue;
      usedHere.add(i);
      usedThere.add(p.removeAt(0));
      if (words.add(here[i])) sum += weight(here[i]);
    }
    final share = 2 * usedHere.length / (end - start + otherEnd - otherStart);
    return (
      start: start,
      end: end,
      otherStart: otherStart,
      otherEnd: otherEnd,
      shared: usedHere.toList()..sort(),
      otherShared: usedThere.toList()..sort(),
      score: sum * share,
    );
  }

  /// Leaves out what lies within a better one.
  static List<Parallel> _distinct(List<Parallel> sorted) {
    final out = <Parallel>[], at = <int, List<Parallel>>{};
    for (final p in sorted) {
      if (p.score < _leastScore) break;
      final key = p.start ~/ 64;
      final covered = [for (var k = key - 1; k <= key + 1; k++) ...?at[k]].any(
        (q) =>
            p.start < q.end &&
            q.start < p.end &&
            p.otherStart < q.otherEnd &&
            q.otherStart < p.otherEnd,
      );
      if (covered) continue;
      out.add(p);
      (at[key] ??= []).add(p);
    }
    return out;
  }
}

class _Cluster {
  _Cluster(int i, int p, this.place) : last = i, low = p, high = p, pairs = [(i, p)];

  final List<(int, int)> pairs;
  int last, low, high;

  /// Where it is kept.
  int place;

  void add(int i, int p) {
    pairs.add((i, p));
    last = i;
    low = math.min(low, p);
    high = math.max(high, p);
  }
}
