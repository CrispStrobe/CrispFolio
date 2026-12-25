import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';

/// A recurring phrase of a text, with its frequency and how far above chance
/// it occurs. [score] is `count * log2(count / expected)` for a single text
/// (as in The Plato Reader's phrase index), or a log-likelihood weight when
/// comparing two texts. [phrase] is written the way the text writes it most
/// often; [key] is the folded form used to match it.
typedef PhraseCount = ({
  String phrase,
  String key,
  int count,
  int length,
  double expected,
  double score,
});

class _Sequence {
  _Sequence(Pack pack) : forms = [], shown = {}, written = {} {
    final formLayer = pack.layer('form');
    final textLayer = pack.layer('text');
    for (var t = 0; t < pack.tokenCount; t++) {
      final text = textLayer?.value(t) ?? '';
      final form = formLayer?.value(t) ?? fold(text, pack.info.language);
      if (form.isEmpty || !RegExp(r'\p{L}', unicode: true).hasMatch(form)) continue;
      forms.add(form);
      final counts = written.putIfAbsent(form, () => {});
      counts.update(text.isEmpty ? form : text, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final MapEntry(key: form, value: counts) in written.entries) {
      String best = form;
      var n = 0;
      for (final MapEntry(key: text, value: count) in counts.entries) {
        if (count > n) {
          best = text;
          n = count;
        }
      }
      shown[form] = best;
    }
  }

  final List<String> forms;
  final Map<String, String> shown;
  final Map<String, Map<String, int>> written;

  String display(String key) => key.split(' ').map((part) => shown[part] ?? part).join(' ');
}

Map<String, int> _phraseCounts(Pack pack, int length) {
  final counts = <String, int>{};
  final formLayer = pack.layer('form'), textLayer = pack.layer('text');
  // Bound each passage so phrases do not run across verses or turns.
  for (var p = 0; p < pack.passageCount; p++) {
    final from = pack.start(p), to = pack.end(p);
    if (from >= to) continue;
    final words = <String>[];
    for (var t = from; t < to; t++) {
      final text = textLayer?.value(t) ?? '';
      final form = formLayer?.value(t) ?? fold(text, pack.info.language);
      if (form.isEmpty || !RegExp(r'\p{L}', unicode: true).hasMatch(form)) continue;
      words.add(form);
    }
    for (var i = 0; i + length <= words.length; i++) {
      final key = words.sublist(i, i + length).join(' ');
      counts.update(key, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return counts;
}

/// Counts the recurrent phrases (2 to 5 words) of one text.
///
/// This follows the phrase index of The Plato Reader: a phrase is kept if it
/// occurs at least twice, its expected count is the product of its words'
/// frequencies, and its distinctiveness is `count * log2(count / expected)`.
/// Phrases never span a passage boundary, so a phrase in a short verse or a
/// speaker turn stays within that passage.
class PhraseStatistics {
  PhraseStatistics(this.pack, {this.lengths = const {2, 3, 4, 5}}) : _sequence = _Sequence(pack) {
    for (final form in _sequence.forms) {
      _unigrams.update(form, (n) => n + 1, ifAbsent: () => 1);
    }
  }

  final Pack pack;
  final Set<int> lengths;
  final _Sequence _sequence;
  final Map<String, int> _unigrams = {};
  final Map<int, Map<String, int>> _counts = {};
  final Map<int, List<({String key, int count, double expected, double score})>> _scored = {};

  int get tokenCount => _sequence.forms.length;

  Map<String, int> _countOfLength(int length) => _counts[length] ??= _phraseCounts(pack, length);

  List<({String key, int count, double expected, double score})> _scoredOfLength(int length) {
    final cached = _scored[length];
    if (cached != null) return cached;
    final total = tokenCount;
    final out = <({String key, int count, double expected, double score})>[];
    if (total == 0) return _scored[length] = out;
    for (final MapEntry(key: key, value: count) in _countOfLength(length).entries) {
      if (count < 2) continue;
      var expected = total.toDouble();
      for (final word in key.split(' ')) {
        expected *= (_unigrams[word] ?? 0) / total;
      }
      final score = expected > 0 ? count * math.log(count / expected) / math.ln2 : 0.0;
      out.add((key: key, count: count, expected: expected, score: score));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return _scored[length] = out;
  }

  /// Recurrent phrases, most distinctive first unless [sort] says otherwise.
  /// [length] restricts the phrase length; [prefix] is a folded prefix of the
  /// first word, or null for all phrases.
  List<PhraseCount> phrases({
    int? length,
    int minCount = 2,
    String? prefix,
    String sort = 'score',
    int limit = 200,
  }) {
    final wanted = length == null ? lengths : {length};
    final prefixKey = prefix == null || prefix.trim().isEmpty
        ? null
        : fold(prefix.trim(), pack.info.language);
    final out = <PhraseCount>[];
    for (final n in wanted) {
      for (final item in _scoredOfLength(n)) {
        if (item.count < minCount) continue;
        if (prefixKey != null && !item.key.startsWith(prefixKey)) continue;
        out.add((
          phrase: _sequence.display(item.key),
          key: item.key,
          count: item.count,
          length: n,
          expected: item.expected,
          score: item.score,
        ));
      }
    }
    switch (sort) {
      case 'frequency':
        out.sort(
          (a, b) => b.count == a.count ? b.score.compareTo(a.score) : b.count.compareTo(a.count),
        );
      case 'length':
        out.sort(
          (a, b) =>
              a.length == b.length ? b.score.compareTo(a.score) : a.length.compareTo(b.length),
        );
      case 'alphabetical':
        out.sort((a, b) => a.phrase.toLowerCase().compareTo(b.phrase.toLowerCase()));
      default:
        out.sort((a, b) => b.score.compareTo(a.score));
    }
    return out.take(limit).toList();
  }

  /// Phrases that one text uses more than another text does, in the same
  /// language. [score] is Dunning's log-likelihood weight.
  static List<PhraseCount> characteristic(
    Pack here,
    Pack other, {
    Set<int> lengths = const {2, 3, 4, 5},
    int limit = 100,
  }) {
    final a = PhraseStatistics(here, lengths: lengths);
    final b = PhraseStatistics(other, lengths: lengths);
    final allHere = a.tokenCount, allThere = b.tokenCount;
    final total = allHere + allThere;
    if (total == 0) return const [];
    final out = <PhraseCount>[];
    for (final n in lengths) {
      final there = b._countOfLength(n);
      for (final item in a._scoredOfLength(n)) {
        if (item.count < 2) continue;
        final countHere = item.count, countThere = there[item.key] ?? 0;
        final all = countHere + countThere;
        if (all == 0) continue;
        final expectedHere = all * allHere / total;
        final expectedThere = all * allThere / total;
        final weight =
            2 *
            (countHere * math.log(countHere / expectedHere) +
                (countThere == 0 ? 0 : countThere * math.log(countThere / expectedThere)));
        if (weight < 6.6 || countHere <= expectedHere) continue;
        out.add((
          phrase: a._sequence.display(item.key),
          key: item.key,
          count: countHere,
          length: n,
          expected: expectedHere,
          score: weight,
        ));
      }
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out.take(limit).toList();
  }
}

/// Counts recurrent phrases across several texts, as one corpus. Phrases are
/// counted inside each passage and scored against all tokens of all texts.
class PhraseCorpus {
  PhraseCorpus(Iterable<Pack> packs, {this.lengths = const {2, 3, 4, 5}}) {
    for (final pack in packs) {
      this.packs.add(pack);
      final sequence = _Sequence(pack);
      _tokens += sequence.forms.length;
      for (final form in sequence.forms) {
        _unigrams.update(form, (n) => n + 1, ifAbsent: () => 1);
      }
      for (final MapEntry(key: form, value: counts) in sequence.written.entries) {
        final all = _written.putIfAbsent(form, () => {});
        for (final MapEntry(key: text, value: n) in counts.entries) {
          all.update(text, (v) => v + n, ifAbsent: () => n);
        }
      }
      for (final form in sequence.written.keys) {
        if (!_shown.containsKey(form)) _shown[form] = sequence.shown[form] ?? form;
      }
    }
    for (final MapEntry(key: form, value: counts) in _written.entries) {
      var best = form, n = 0;
      for (final MapEntry(key: text, value: count) in counts.entries) {
        if (count > n) {
          best = text;
          n = count;
        }
      }
      _shown[form] = best;
    }
  }

  final Set<int> lengths;
  final List<Pack> packs = [];
  final Map<String, int> _unigrams = {};
  final Map<String, Map<String, int>> _written = {};
  final Map<String, String> _shown = {};
  final Map<int, Map<String, int>> _counts = {};
  final Map<int, List<({String key, int count, double expected, double score})>> _scored = {};
  int _tokens = 0;

  int get tokenCount => _tokens;
  int get packCount => packs.length;

  String _display(String key) => key.split(' ').map((part) => _shown[part] ?? part).join(' ');

  Map<String, int> _countOfLength(int length) {
    final cached = _counts[length];
    if (cached != null) return cached;
    final counts = <String, int>{};
    for (final pack in packs) {
      for (final MapEntry(key: key, value: n) in _phraseCounts(pack, length).entries) {
        counts.update(key, (v) => v + n, ifAbsent: () => n);
      }
    }
    return _counts[length] = counts;
  }

  List<({String key, int count, double expected, double score})> _scoredOfLength(int length) {
    final cached = _scored[length];
    if (cached != null) return cached;
    final total = _tokens;
    final out = <({String key, int count, double expected, double score})>[];
    if (total == 0) return _scored[length] = out;
    for (final MapEntry(key: key, value: count) in _countOfLength(length).entries) {
      if (count < 2) continue;
      var expected = total.toDouble();
      for (final word in key.split(' ')) {
        expected *= (_unigrams[word] ?? 0) / total;
      }
      final score = expected > 0 ? count * math.log(count / expected) / math.ln2 : 0.0;
      out.add((key: key, count: count, expected: expected, score: score));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return _scored[length] = out;
  }

  List<PhraseCount> phrases({
    int? length,
    int minCount = 2,
    String? prefix,
    String sort = 'score',
    int limit = 300,
  }) {
    final wanted = length == null ? lengths : {length};
    final prefixKey = prefix == null || prefix.trim().isEmpty
        ? null
        : fold(prefix.trim(), packs.isEmpty ? 'en' : packs.first.info.language);
    final out = <PhraseCount>[];
    for (final n in wanted) {
      for (final item in _scoredOfLength(n)) {
        if (item.count < minCount) continue;
        if (prefixKey != null && !item.key.startsWith(prefixKey)) continue;
        out.add((
          phrase: _display(item.key),
          key: item.key,
          count: item.count,
          length: n,
          expected: item.expected,
          score: item.score,
        ));
      }
    }
    switch (sort) {
      case 'frequency':
        out.sort(
          (a, b) => b.count == a.count ? b.score.compareTo(a.score) : b.count.compareTo(a.count),
        );
      case 'length':
        out.sort(
          (a, b) =>
              a.length == b.length ? b.score.compareTo(a.score) : a.length.compareTo(b.length),
        );
      case 'alphabetical':
        out.sort((a, b) => a.phrase.toLowerCase().compareTo(b.phrase.toLowerCase()));
      default:
        out.sort((a, b) => b.score.compareTo(a.score));
    }
    return out.take(limit).toList();
  }
}
