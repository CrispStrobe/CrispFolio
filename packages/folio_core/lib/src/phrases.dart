import 'dart:math' as math;
import 'dart:typed_data';

import 'fold.dart';
import 'pack.dart';

/// Words that stand together more than once. [phrase] has each word as the text
/// writes it most often, [key] as the search compares it. [there] is how often
/// the phrase is in the text compared with. [expected] is how often it would
/// come by chance, or if both texts used it equally.
///
/// [score] is `count × log2(count / expected)`, as in the phrase index of The
/// Plato Reader, or how surprising the difference between two texts is
/// (log-likelihood, Dunning 1993).
typedef PhraseCount = ({
  String phrase,
  String key,
  int count,
  int there,
  int length,
  double expected,
  double score,
});

/// What phrases are sorted by. The longest and the most frequent come first.
enum PhraseOrder { score, frequency, length, alphabet }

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

/// The phrases of two to five words that come at least twice in a text, or
/// those that it has more often than another text. They do not go beyond a
/// passage.
///
/// All counting is done at the start. To find and sort phrases is fast.
class PhraseStatistics {
  PhraseStatistics(this.pack, {Pack? other}) {
    final here = _Words(pack, null), there = other == null ? null : _Words(other, _keys.terms);
    here.count(_least);
    for (var length = 2; length <= longest; length++) {
      final found = _count(here, there, length);
      if (found.isEmpty) break;
      _found.addAll(found);
    }
    _found.sort((a, b) => b.score.compareTo(a.score));
    _sequence = here.words;
    _shorter = const [];
  }

  static const longest = 5;
  static const _least = 2;

  /// Smaller differences come about by chance once in a hundred cases or more.
  static const _surprising = 6.6;

  final Pack pack;
  late final Layer _keys = _layerOf(pack);
  final _found = <_Phrase>[];
  late final Int32List _sequence;

  static Layer _layerOf(Pack pack) => pack.layer('word') ?? pack.layer('form')!;

  /// The phrases of the last length counted, by their numbers.
  var _shorter = const <_Phrase?>[];

  /// Counts phrases of [length] words. They are made of a phrase one word
  /// shorter and another word, and only if all shorter phrases in them are
  /// frequent enough. So little has to be kept.
  List<_Phrase> _count(_Words here, _Words? there, int length) {
    final ids = <int, int>{}, vocabulary = _keys.terms.length;
    final counts = <int>[], first = <int>[];
    void each(_Words words, void Function(int at, int key) act) {
      final shorter = words.phrases;
      for (var i = 0; i + 1 < shorter.length; i++) {
        if (shorter[i] < 0 || shorter[i + 1] < 0) continue;
        act(i, shorter[i] * vocabulary + words.words[i + length - 1]);
      }
    }

    final next = Int32List(here.words.length)..fillRange(0, here.words.length, -1);
    each(here, (at, key) {
      final id = ids.putIfAbsent(key, () {
        counts.add(0);
        first.add(at);
        return counts.length - 1;
      });
      counts[id]++;
      next[at] = id;
    });
    for (var i = 0; i < next.length; i++) {
      if (next[i] >= 0 && counts[next[i]] < _least) next[i] = -1;
    }

    final elsewhere = Int32List(counts.length);
    if (there != null) {
      final other = Int32List(there.words.length)..fillRange(0, there.words.length, -1);
      each(there, (at, key) {
        final id = ids[key];
        if (id == null || counts[id] < _least) return;
        elsewhere[id]++;
        other[at] = id;
      });
      there.phrases = other;
    }

    final out = <_Phrase>[], byId = List<_Phrase?>.filled(counts.length, null);
    for (var id = 0; id < counts.length; id++) {
      final count = counts[id], at = first[id];
      if (count < _least) continue;
      double expected, score;
      if (there == null) {
        expected = here.total.toDouble();
        for (var i = at; i < at + length; i++) {
          expected *= here.counts[here.words[i]] / here.total;
        }
        score = count * math.log(count / expected) / math.ln2;
      } else {
        final all = count + elsewhere[id], total = here.total + there.total;
        expected = all * here.total / total;
        final other = elsewhere[id], expectedThere = all * there.total / total;
        score =
            2 *
            (count * math.log(count / expected) +
                (other == 0 ? 0 : other * math.log(other / expectedThere)));
        if (score < _surprising || count <= expected) continue;
      }
      final found = _Phrase(at, length, count, elsewhere[id], expected, score);
      out.add(byId[id] = found);
      for (final i in [at, at + 1]) {
        final shorter = length == 2 ? null : _shorter[here.phrases[i]];
        if (shorter != null && shorter.count == count) shorter.whole = false;
      }
    }
    _shorter = byId;
    here.phrases = next;
    return out;
  }

  static const _apostrophes = '’ʼ᾽᾿\'';
  final _written = <int, String>{};

  /// Finds how [words] are written most often. The parts of a Hebrew word are
  /// separate tokens, of which only the first one has the word.
  void _look(Set<int> words) {
    words.removeWhere(_written.containsKey);
    if (words.isEmpty) return;
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final parts = _keys.name == 'word';
    final counts = {for (final w in words) w: <String, int>{}};
    for (var p = 0; p < pack.passageCount; p++) {
      for (var t = pack.start(p); t < pack.end(p); t++) {
        final forms = counts[_keys.id(t)];
        if (forms == null) continue;
        var form = text.value(t), last = t;
        while (parts && last + 1 < pack.end(p) && _keys.value(last + 1).isEmpty) {
          form += text.value(++last);
        }
        // As in δ’ ἐγώ.
        final gap = after.value(last);
        if (gap.isNotEmpty && _apostrophes.contains(gap[0])) form += gap[0];
        forms.update(form, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    counts.forEach((word, forms) {
      _written[word] = forms.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    });
  }

  String _key(_Phrase p) =>
      p.key ??= [for (var i = p.at; i < p.at + p.length; i++) _keys.terms[_sequence[i]]].join(' ');

  /// The first [limit] phrases that come at least [minCount] times. Those that
  /// are always part of one longer phrase are left out, unless [length] asks for
  /// them. With
  /// [find], only those that have these words, the last of them perhaps begun.
  List<PhraseCount> phrases({
    int? length,
    int minCount = _least,
    String find = '',
    PhraseOrder order = PhraseOrder.score,
    int limit = 200,
  }) {
    final words = fold(find.trim(), pack.info.language).replaceAll(RegExp(r'\s+'), ' ');
    final found = [
      for (final p in _found)
        if ((length == null ? p.whole : p.length == length) &&
            p.count >= minCount &&
            (words.isEmpty || ' ${_key(p)}'.contains(' $words')))
          p,
    ];
    // They are in the order of their scores already, which decides between equals.
    int Function(_Phrase, _Phrase)? compare = switch (order) {
      PhraseOrder.score => null,
      PhraseOrder.frequency => (a, b) => b.count.compareTo(a.count),
      PhraseOrder.length => (a, b) => b.length.compareTo(a.length),
      PhraseOrder.alphabet => (a, b) => _key(a).compareTo(_key(b)),
    };
    if (compare != null) {
      found.sort((a, b) {
        final by = compare(a, b);
        return by != 0 ? by : b.score.compareTo(a.score);
      });
    }
    final shown = found.take(limit).toList();
    Iterable<int> wordsOf(_Phrase p) => _sequence.getRange(p.at, p.at + p.length);
    _look({for (final p in shown) ...wordsOf(p)});
    return [
      for (final p in shown)
        (
          phrase: wordsOf(p).map((w) => _written[w]).join(' '),
          key: _key(p),
          count: p.count,
          there: p.there,
          length: p.length,
          expected: p.expected,
          score: p.score,
        ),
    ];
  }
}

class _Phrase {
  _Phrase(this.at, this.length, this.count, this.there, this.expected, this.score);

  /// Where it stands first, among the words that are counted.
  final int at;
  final int length, count, there;
  final double expected, score;
  String? key;

  /// Whether it also stands without the words of a longer phrase.
  var whole = true;
}

/// The words of a text one after the other, as numbers, with -1 between
/// passages and -2 for words that the other text does not have.
class _Words {
  /// With [known], words get the numbers they have in this list.
  _Words(Pack pack, Strings? known) {
    final keys = PhraseStatistics._layerOf(pack), terms = keys.terms;
    final letter = RegExp(r'\p{L}', unicode: true);
    final numbers = Int32List(terms.length);
    final places = known == null ? null : {for (var i = 0; i < known.length; i++) known[i]: i};
    for (var i = 0; i < terms.length; i++) {
      final term = terms[i];
      // Numbers and signs are left out, as if they were not there.
      numbers[i] = !letter.hasMatch(term)
          ? -3
          : places == null
          ? i
          : places[term] ?? -2;
    }
    final out = Int32List(pack.tokenCount + pack.passageCount);
    var n = 0;
    for (var p = 0; p < pack.passageCount; p++) {
      for (var t = pack.start(p); t < pack.end(p); t++) {
        final word = numbers[keys.id(t)];
        if (word == -3) continue;
        out[n++] = word;
        total++;
      }
      out[n++] = -1;
    }
    words = phrases = Int32List.sublistView(out, 0, n);
    counts = Int32List(terms.length);
  }

  late final Int32List words;

  /// The number of the phrase that begins at each word, or less than 0 if it is
  /// not one to count. At first these are single words.
  late Int32List phrases;
  late final Int32List counts;
  var total = 0;

  /// Counts single words, and leaves out phrases with those that come less
  /// than [least] times.
  void count(int least) {
    for (final w in words) {
      if (w >= 0) counts[w]++;
    }
    phrases = Int32List.fromList([for (final w in words) w >= 0 && counts[w] >= least ? w : -1]);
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
    String find = '',
    String? prefix,
    PhraseOrder order = PhraseOrder.score,
    String? sort,
    int limit = 300,
  }) {
    final wanted = length == null ? lengths : {length};
    final raw = (prefix ?? find).trim();
    final lang = packs.isEmpty ? 'en' : packs.first.info.language;
    final words = raw.isEmpty ? '' : fold(raw, lang).replaceAll(RegExp(r'\s+'), ' ');
    final out = <PhraseCount>[];
    for (final n in wanted) {
      for (final item in _scoredOfLength(n)) {
        if (item.count < minCount) continue;
        if (words.isNotEmpty && !' ${item.key}'.contains(' $words')) continue;
        out.add((
          phrase: _display(item.key),
          key: item.key,
          count: item.count,
          there: 0,
          length: n,
          expected: item.expected,
          score: item.score,
        ));
      }
    }
    final effectiveOrder = switch (sort) {
      'frequency' => PhraseOrder.frequency,
      'length' => PhraseOrder.length,
      'alphabetical' => PhraseOrder.alphabet,
      'score' => PhraseOrder.score,
      _ => order,
    };
    switch (effectiveOrder) {
      case PhraseOrder.frequency:
        out.sort(
          (a, b) => b.count == a.count ? b.score.compareTo(a.score) : b.count.compareTo(a.count),
        );
      case PhraseOrder.length:
        out.sort(
          (a, b) =>
              b.length == a.length ? b.score.compareTo(a.score) : b.length.compareTo(a.length),
        );
      case PhraseOrder.alphabet:
        out.sort((a, b) => a.key.compareTo(b.key));
      case PhraseOrder.score:
        out.sort((a, b) => b.score.compareTo(a.score));
    }
    return out.take(limit).toList();
  }
}
