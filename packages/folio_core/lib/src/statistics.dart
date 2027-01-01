import 'dart:math' as math;

import 'lexical_exclusions.dart';
import 'pack.dart';
import 'query.dart';

/// A word with its frequency. [word] is the most usual way it is written, or
/// its dictionary form if the text has them. [expected] is how often it would
/// come by chance, and [weight] how surprising the difference is: above 10.8 it
/// comes about by chance once in a thousand cases (log-likelihood, Dunning 1993).
typedef WordCount = ({String word, int count, double expected, double weight});

int _sum(Map<int, int> counts) => counts.values.fold(0, (a, b) => a + b);

/// Counts words in one or several texts.
class WordStatistics {
  WordStatistics(this.pack, {bool? lemmas})
    : _keys = (lemmas ?? hasLemmas(pack))
          ? pack.layer('lemma~')!
          : pack.layer('word') ?? pack.layer('form')!,
      _shown = pack.layer((lemmas ?? hasLemmas(pack)) ? 'lemma' : 'text')!;

  static bool hasLemmas(Pack pack) => pack.layerNames.contains('lemma~');

  final Pack pack;
  final Layer _keys, _shown;

  /// How a word is written most often.
  String _written(int key) {
    // The parts of a Hebrew word are separate tokens, its form is not.
    if (_keys.name == 'word') return _keys.terms[key];
    final positions = _positions(key), counts = <int, int>{};
    for (final t in positions.take(200)) {
      counts.update(_shown.id(t), (n) => n + 1, ifAbsent: () => 1);
    }
    final best = counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return _shown.terms[best];
  }

  List<int> _positions(int key) {
    final out = _positionLists[key];
    if (out != null) return out;
    if (_keys.indexed) return _positionLists[key] = _keys.firstPositions(key, 200);
    final found = <int>[];
    for (var t = 0; t < pack.tokenCount && found.length < 200; t++) {
      if (_keys.id(t) == key) found.add(t);
    }
    return _positionLists[key] = found;
  }

  final _positionLists = <int, List<int>>{};

  late final Map<int, int> _wholeCounts = () {
    if (!_keys.indexed) return _count(_tokens(null));
    final out = <int, int>{};
    final terms = _keys.terms;
    for (var id = 0; id < terms.length; id++) {
      if (terms[id].isEmpty) continue;
      final n = _keys.count(id);
      if (n > 0) out[id] = n;
    }
    return out;
  }();

  Map<int, int> _count(Iterable<int> tokens) {
    final counts = <int, int>{};
    final emptyId = _keys.terms.length > 0 && _keys.terms[0].isEmpty ? 0 : -1;
    for (final t in tokens) {
      final key = _keys.id(t);
      if (key != emptyId) counts.update(key, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  Iterable<int> _tokens(Iterable<int>? passages) sync* {
    if (passages == null) {
      for (var t = 0; t < pack.tokenCount; t++) {
        yield t;
      }
      return;
    }
    for (final p in passages) {
      for (var t = pack.start(p); t < pack.end(p); t++) {
        yield t;
      }
    }
  }

  /// Smaller differences come about by chance once in a hundred cases or more.
  static const _least = 6.6;

  List<WordCount> _compare(
    Map<int, int> here,
    int Function(int key) elsewhere,
    int allElsewhere, {
    required int limit,
    List<String> excludeTerms = const [],
  }) {
    final exclusions = LexicalExclusions(excludeTerms, pack.info.language);
    final all = _sum(here);
    final out = <(int, int, double, double)>[];
    here.forEach((key, count) {
      if (count < 2 || exclusions.matches(_keys.terms[key])) return;
      final other = elsewhere(key), share = (count + other) / (all + allElsewhere);
      final expected = share * all, expectedThere = share * allElsewhere;
      if (count <= expected) return;
      final weight =
          2 *
          (count * math.log(count / expected) +
              (other == 0 ? 0 : other * math.log(other / expectedThere)));
      if (weight >= _least) out.add((key, count, expected, weight));
    });
    out.sort((a, b) => b.$4.compareTo(a.$4));
    return [
      for (final (key, count, expected, weight) in out.take(limit))
        (word: _written(key), count: count, expected: expected, weight: weight),
    ];
  }

  /// The most frequent words, in [passages] or in the whole text.
  List<WordCount> frequent({
    Iterable<int>? passages,
    int limit = 100,
    List<String> excludeTerms = const [],
  }) {
    final exclusions = LexicalExclusions(excludeTerms, pack.info.language);
    final counts =
        (passages == null ? _wholeCounts : _count(_tokens(passages))).entries
            .where((e) => !exclusions.matches(_keys.terms[e.key]))
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (final MapEntry(:key, value: n) in counts.take(limit))
        (word: _written(key), count: n, expected: n.toDouble(), weight: 0),
    ];
  }

  /// Words that [passages] use more than the rest of the text does.
  List<WordCount> characteristicOf(
    Iterable<int> passages, {
    int limit = 50,
    List<String> excludeTerms = const [],
  }) {
    final here = _count(_tokens(passages)), whole = _wholeCounts;
    final all = _sum(whole) - _sum(here);
    return _compare(
      here,
      (key) => whole[key]! - here[key]!,
      all,
      limit: limit,
      excludeTerms: excludeTerms,
    );
  }

  /// Words that the text uses more than [others] do, which are in the same
  /// language. Dictionary forms count if all have them.
  static List<WordCount> characteristic(
    Pack pack,
    List<Pack> others, {
    int limit = 50,
    List<String> excludeTerms = const [],
  }) {
    LexicalExclusions.forLanguages(excludeTerms, [
      pack.info.language,
      for (final p in others) p.info.language,
    ]);
    final lemmas = [pack, ...others].every(hasLemmas);
    final here = WordStatistics(pack, lemmas: lemmas);
    final there = <String, int>{};
    var all = 0;
    for (final other in others) {
      final s = WordStatistics(other, lemmas: lemmas);
      s._wholeCounts.forEach((key, n) {
        there.update(s._keys.terms[key], (v) => v + n, ifAbsent: () => n);
        all += n;
      });
    }
    return here._compare(
      here._wholeCounts,
      (key) => there[here._keys.terms[key]] ?? 0,
      math.max(1, all),
      limit: limit,
      excludeTerms: excludeTerms,
    );
  }

  /// Words that stand up to [distance] words from [hits] more often than
  /// elsewhere in the text.
  List<WordCount> near(
    List<Hit> hits, {
    int distance = 5,
    int limit = 40,
    List<String> excludeTerms = const [],
  }) {
    final own = <int>{}, around = <int>{};
    for (final hit in hits) {
      for (final s in hit.spans) {
        for (var t = s.start; t < s.end; t++) {
          own.add(t);
        }
        final from = pack.start(hit.passage), to = pack.end(pack.passageOf(s.end - 1));
        for (var t = math.max(from, s.start - distance); t < math.min(to, s.end + distance); t++) {
          around.add(t);
        }
      }
    }
    final words = {for (final t in own) _keys.id(t)};
    final here = _count(around.difference(own))..removeWhere((key, _) => words.contains(key));
    final whole = _wholeCounts;
    final all = _sum(whole) - _sum(here);
    return _compare(
      here,
      (key) => whole[key]! - here[key]!,
      all,
      limit: limit,
      excludeTerms: excludeTerms,
    );
  }
}

/// How the hits are spread over the main parts of [pack]: matches, words of the
/// part, and how many matches that makes in ten thousand words.
List<({String part, int matches, int words, double rate})> spread(Pack pack, List<Hit> hits) {
  final matches = <String, int>{}, words = <String, int>{};
  for (var p = 0; p < pack.passageCount; p++) {
    final size = pack.end(p) - pack.start(p);
    words.update(pack.partOf(p), (n) => n + size, ifAbsent: () => size);
  }
  for (final h in hits) {
    matches.update(
      pack.partOf(h.passage),
      (n) => n + h.spans.length,
      ifAbsent: () => h.spans.length,
    );
  }
  return [
    for (final MapEntry(:key, value: n) in matches.entries)
      (part: key, matches: n, words: words[key]!, rate: n * 10000 / math.max(1, words[key]!)),
  ];
}

/// [hits] with the passages first that say most about the words looked for:
/// short ones, with many of them, above all with the rare ones (BM25).
List<Hit> byRelevance(Pack pack, List<Hit> hits) {
  if (hits.isEmpty) return hits;
  final forms = pack.layer('form')!;
  final average = pack.tokenCount / math.max(1, pack.passageCount);
  String form(Span s) => [for (var t = s.start; t < s.end; t++) forms.value(t)].join(' ');
  final counts = [
    for (final h in hits)
      () {
        final n = <String, int>{};
        for (final s in h.spans) {
          n.update(form(s), (v) => v + 1, ifAbsent: () => 1);
        }
        return n;
      }(),
  ];
  final passages = <String, int>{};
  for (final c in counts) {
    for (final f in c.keys) {
      passages.update(f, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  double score(int i) {
    final length = pack.end(hits[i].passage) - pack.start(hits[i].passage);
    final norm = 1.2 * (0.25 + 0.75 * length / average);
    return counts[i].entries.fold(0.0, (sum, e) {
      final n = passages[e.key]!;
      final rarity = math.log(1 + (pack.passageCount - n + 0.5) / (n + 0.5));
      return sum + rarity * e.value * 2.2 / (e.value + norm);
    });
  }

  final order = [for (var i = 0; i < hits.length; i++) (i, score(i))]
    ..sort((a, b) => b.$2 == a.$2 ? a.$1.compareTo(b.$1) : b.$2.compareTo(a.$2));
  return [for (final (i, _) in order) hits[i]];
}
