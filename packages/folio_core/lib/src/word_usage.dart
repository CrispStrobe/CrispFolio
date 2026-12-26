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
    final analyses = _Counts<AttestedReading>(), guesses = _Counts<AttestedReading>();
    final guess = pack.layer('guess');
    final previous = _Counts<String>(), next = _Counts<String>();
    final positions = _positions(text, text.value(token), pack.tokenCount);
    // Frequent particles can have tens of thousands of occurrences. Reuse
    // canonical spellings within this query, without retaining an edition.
    final normalized = <String, String>{};
    String canonical(String raw) => normalized[raw] ??= compose(raw);
    for (final t in positions) {
      final reading = (
        lemma: canonical(lemma?.value(t) ?? ''),
        pos: pos?.value(t) ?? '',
        morph: morph?.value(t) ?? '',
      );
      if (reading.lemma.isNotEmpty || reading.pos.isNotEmpty || reading.morph.isNotEmpty) {
        final predicted = generated || (guess?.value(t) ?? '').isNotEmpty;
        (predicted ? guesses : analyses).add(reading, t);
      }
      final passage = pack.passageOf(t);
      if (t > pack.start(passage)) previous.add(canonical(text.value(t - 1)), t);
      if (t + 1 < pack.end(passage)) next.add(canonical(text.value(t + 1)), t);
    }
    final before = previous.ranked();
    final after = next.ranked();
    return WordUsage._(
      positions.length,
      occurrences(pack, head, byLemma: true),
      analyses.ranked(),
      guesses.ranked(),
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

Iterable<int> _positions(Layer layer, String value, int length) {
  final ids = layer.equivalents(value);
  if (!layer.indexed) {
    return [
      for (var i = 0; i < length; i++)
        if (ids.contains(layer.id(i))) i,
    ];
  }
  final out = Uint32List(_count(layer, value, length));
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

  List<UsageExample<T>> ranked() {
    final out = _items.values.toList();
    out.sort((a, b) {
      final order = b.count.compareTo(a.count);
      return order == 0 ? a.example.compareTo(b.example) : order;
    });
    return out;
  }
}
