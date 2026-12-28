import 'dart:math' as math;
import 'dart:typed_data';

import 'pack.dart';
import 'unicode.dart';

/// A grammatical reading stored for one or more occurrences of a form.
typedef AttestedReading = ({String lemma, String pos, String morph});

/// [example] is a token of the selected form in a passage with this reading
/// or neighbour. Count immediate neighbours only within the passage.
typedef UsageExample<T> = ({T value, int count, int example});

/// An immediate neighbour scored against its background frequency in the pack
/// (`score = count × log2(count / expected)` where `expected = wordCount ×
/// background / tokenCount`).
typedef Collocation = ({String value, int count, int background, double score, int example});

class WordUsage {
  WordUsage._(
    this.count,
    this.lemmaCount,
    this.readings,
    this.suggestions,
    this.before,
    this.after,
    this.collocationsBefore,
    this.collocationsAfter,
  );

  final int count;
  final int? lemmaCount;
  final List<UsageExample<AttestedReading>> readings, suggestions;
  final List<UsageExample<String>> before, after;
  final List<Collocation> collocationsBefore, collocationsAfter;

  /// Missing annotation is distinct from a recorded count of zero.
  static int? occurrences(Pack pack, String value, {required bool byLemma}) {
    final layer = pack.layer(byLemma ? 'lemma' : 'text');
    if (layer == null || value.isEmpty) return null;
    return _count(layer, value, pack.tokenCount);
  }

  /// Keep accents and case while equating canonical Unicode spellings.
  /// The unit is a pack token, including individual parts of divided words.
  factory WordUsage(Pack pack, int token, {bool generated = false}) {
    final text = pack.layer('text')!, lemma = pack.layer('lemma');
    final pos = pack.layer('pos'), morph = pack.layer('morph');
    final head = lemma?.value(token) ?? '';
    final guess = pack.layer('guess');
    final hasEmptyGuess = guess != null && guess.terms.length > 0 && guess.terms[0].isEmpty;
    final guessEmptyId = hasEmptyGuess ? 0 : -1;
    final hasReadingLayers = lemma != null || pos != null || morph != null;
    final analysisIds = _Counts<(int, int, int)>(), guessIds = _Counts<(int, int, int)>();
    final previousIds = _Counts<int>(), nextIds = _Counts<int>();
    final positions = _positions(text, text.value(token), pack.tokenCount);
    final passageCount = pack.passageCount;
    var p = -1, pStart = 0, pEnd = 0;
    for (final t in positions) {
      if (hasReadingLayers) {
        final readingId = (
          lemma == null ? -1 : lemma.id(t),
          pos == null ? -1 : pos.id(t),
          morph == null ? -1 : morph.id(t),
        );
        final predicted = generated || (guess != null && guess.id(t) != guessEmptyId);
        (predicted ? guessIds : analysisIds).add(readingId, t);
      }
      if (t >= pEnd) {
        if (p >= 0 && p + 1 < passageCount && pack.start(p + 1) <= t && t < pack.end(p + 1)) {
          p++;
        } else {
          p = pack.passageOf(t);
        }
        pStart = pack.start(p);
        pEnd = pack.end(p);
      }
      if (t > pStart) previousIds.add(text.id(t - 1), t);
      if (t + 1 < pEnd) nextIds.add(text.id(t + 1), t);
    }
    // Frequent particles can have tens of thousands of occurrences. Reuse
    // canonical spellings within this query, without retaining an edition.
    final lemmaCanon = <int, String>{};
    final textCanon = <int, String>{};
    List<UsageExample<AttestedReading>> decodeReadings(_Counts<(int, int, int)> raw) {
      final merged = _Counts<AttestedReading>();
      for (final item in raw._items.values) {
        final (lemmaId, posId, morphId) = item.value;
        final l = lemmaId < 0 ? '' : (lemmaCanon[lemmaId] ??= compose(lemma!.terms[lemmaId]));
        final ps = posId < 0 ? '' : pos!.terms[posId];
        final m = morphId < 0 ? '' : morph!.terms[morphId];
        if (l.isEmpty && ps.isEmpty && m.isEmpty) continue;
        merged.addAll((lemma: l, pos: ps, morph: m), item.count, item.example);
      }
      return merged.ranked();
    }

    List<UsageExample<String>> decodeNeighbours(_Counts<int> raw) {
      final merged = _Counts<String>();
      for (final item in raw._items.values) {
        final word = textCanon[item.value] ??= compose(text.terms[item.value]);
        merged.addAll(word, item.count, item.example);
      }
      return merged.ranked();
    }

    final before = decodeNeighbours(previousIds);
    final after = decodeNeighbours(nextIds);
    return WordUsage._(
      positions.length,
      occurrences(pack, head, byLemma: true),
      decodeReadings(analysisIds),
      decodeReadings(guessIds),
      before,
      after,
      _scoreCollocations(before, text, positions.length, pack.tokenCount),
      _scoreCollocations(after, text, positions.length, pack.tokenCount),
    );
  }
}

List<Collocation> _scoreCollocations(
  List<UsageExample<String>> neighbours,
  Layer text,
  int wordCount,
  int totalTokens,
) {
  if (neighbours.isEmpty || wordCount <= 0 || totalTokens <= 0) return const [];
  final scored = <Collocation>[];
  for (final item in neighbours) {
    final bg = _count(text, item.value, totalTokens);
    if (bg <= 0) continue;
    final expected = wordCount * bg / totalTokens;
    if (expected <= 0) continue;
    final score = item.count * math.log(item.count / expected) / math.ln2;
    if (score <= 0) continue;
    scored.add((
      value: item.value,
      count: item.count,
      background: bg,
      score: score,
      example: item.example,
    ));
  }
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : a.example.compareTo(b.example);
  });
  return scored;
}

int _count(Layer layer, String value, int length) {
  final ids = layer.equivalents(value);
  if (layer.indexed) return ids.fold<int>(0, (n, id) => n + layer.count(id));
  var count = 0;
  for (var i = 0; i < length; i++) {
    if (ids.contains(layer.id(i))) count++;
  }
  return count;
}

List<int> _positions(Layer layer, String value, int length) {
  final ids = layer.equivalents(value);
  if (!layer.indexed) {
    if (ids.length == 1) {
      final only = ids.first;
      return [
        for (var i = 0; i < length; i++)
          if (layer.id(i) == only) i,
      ];
    }
    final idSet = ids.toSet();
    return [
      for (var i = 0; i < length; i++)
        if (idSet.contains(layer.id(i))) i,
    ];
  }
  var total = 0;
  for (final id in ids) {
    total += layer.count(id);
  }
  final out = Uint32List(total);
  var at = 0;
  for (final id in ids) {
    at = layer.positions(id, out, at);
  }
  if (ids.length > 1) out.sort();
  return out;
}

class _Counts<T> {
  final _items = <T, UsageExample<T>>{};

  void add(T value, int token) {
    final item = _items[value];
    _items[value] = (value: value, count: (item?.count ?? 0) + 1, example: item?.example ?? token);
  }

  void addAll(T value, int count, int example) {
    final item = _items[value];
    if (item == null) {
      _items[value] = (value: value, count: count, example: example);
    } else {
      _items[value] = (
        value: value,
        count: item.count + count,
        example: example < item.example ? example : item.example,
      );
    }
  }

  List<UsageExample<T>> ranked() {
    final out = _items.values.toList();
    out.sort((a, b) {
      final order = b.count.compareTo(a.count);
      return order == 0 ? a.example.compareTo(b.example) : order;
    });
    return out;
  }
}
