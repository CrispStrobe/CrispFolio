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

/// The phrases of two to five words that come at least twice in a text, or
/// those that it has more often than another text. They do not go beyond a
/// passage. Several texts of one language can be counted as if they were one.
///
/// All counting is done at the start. To find and sort phrases is fast.
class PhraseStatistics {
  PhraseStatistics(Pack pack, {Pack? other}) : this.of([pack], other: other);

  PhraseStatistics.of(this.packs, {Pack? other}) {
    final numbers = <String, int>{};
    final here = _Words(packs, numbers, _numbers);
    _terms = numbers.keys.toList();
    final there = other == null ? null : _Words([other], numbers, null);
    here.count(_least);
    for (var length = 2; length <= longest; length++) {
      if (!_count(here, there, length)) break;
    }
    _found.sort((a, b) => b.score.compareTo(a.score));
    _sequence = here.words;
    _shorter = const [];
  }

  static const longest = 5;
  static const _least = 2;

  /// Smaller differences come about by chance once in a hundred cases or more.
  static const _surprising = 6.6;

  final List<Pack> packs;

  /// All words, by their numbers.
  late final List<String> _terms;

  /// For each text, the numbers of the words in its own list.
  final _numbers = <Int32List>[];
  final _found = <_Phrase>[];
  late final Int32List _sequence;

  static Layer _layerOf(Pack pack) => pack.layer('word') ?? pack.layer('form')!;

  String get _language => packs.isEmpty ? 'en' : packs.first.info.language;

  /// The phrases of the last length counted, by their numbers.
  var _shorter = const <_Phrase?>[];

  /// Counts phrases of [length] words. They are made of a phrase one word
  /// shorter and another word, and only if all shorter phrases in them are
  /// frequent enough. Returns whether any phrase of [length] came at least
  /// [_least] times so longer phrases may still be formed.
  bool _count(_Words here, _Words? there, int length) {
    final ids = <int, int>{}, vocabulary = _terms.length;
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
    var any = false;
    for (var i = 0; i < next.length; i++) {
      if (next[i] < 0) continue;
      if (counts[next[i]] < _least) {
        next[i] = -1;
      } else {
        any = true;
      }
    }
    if (!any) return false;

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

    final byId = List<_Phrase?>.filled(counts.length, null);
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
      _found.add(byId[id] = found);
      for (final i in [at, at + 1]) {
        final shorter = length == 2 ? null : _shorter[here.phrases[i]];
        if (shorter != null && shorter.count == count) shorter.whole = false;
      }
    }
    _shorter = byId;
    here.phrases = next;
    return true;
  }

  static const _apostrophes = '’ʼ᾽᾿\'';
  final _written = <int, String>{};

  /// Finds how [words] are written most often. The parts of a Hebrew word are
  /// separate tokens, of which only the first one has the word.
  void _look(Set<int> words) {
    words.removeWhere(_written.containsKey);
    if (words.isEmpty) return;
    final counts = {for (final w in words) w: <String, int>{}};
    for (final (i, pack) in packs.indexed) {
      final text = pack.layer('text')!, after = pack.layer('after')!;
      final keys = _layerOf(pack), numbers = _numbers[i];
      final parts = keys.name == 'word';
      for (var p = 0; p < pack.passageCount; p++) {
        for (var t = pack.start(p); t < pack.end(p); t++) {
          final forms = counts[numbers[keys.id(t)]];
          if (forms == null) continue;
          var form = text.value(t), last = t;
          while (parts && last + 1 < pack.end(p) && keys.value(last + 1).isEmpty) {
            form += text.value(++last);
          }
          // As in δ’ ἐγώ.
          final gap = after.value(last);
          if (gap.isNotEmpty && _apostrophes.contains(gap[0])) form += gap[0];
          forms.update(form, (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    counts.forEach((word, forms) {
      _written[word] = forms.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    });
  }

  String _key(_Phrase p) =>
      p.key ??= [for (var i = p.at; i < p.at + p.length; i++) _terms[_sequence[i]]].join(' ');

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
    final words = fold(find.trim(), _language).replaceAll(RegExp(r'\s+'), ' ');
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

/// The words of texts one after the other, as numbers, with -1 between
/// passages and -2 for words that the text compared with does not have.
class _Words {
  /// Gives new words the next number in [known] and notes in [numbers] which
  /// ones each text uses. Without [numbers] new words are left out.
  _Words(List<Pack> packs, Map<String, int> known, List<Int32List>? numbers) {
    var room = 0;
    for (final pack in packs) {
      room += pack.tokenCount + pack.passageCount;
    }
    final letter = RegExp(r'\p{L}', unicode: true), out = Int32List(room);
    var n = 0;
    for (final pack in packs) {
      final keys = PhraseStatistics._layerOf(pack), terms = keys.terms;
      final own = Int32List(terms.length);
      for (var i = 0; i < terms.length; i++) {
        final term = terms[i];
        // Numbers and signs are left out, as if they were not there.
        own[i] = !letter.hasMatch(term)
            ? -3
            : numbers == null
            ? known[term] ?? -2
            : known[term] ??= known.length;
      }
      numbers?.add(own);
      for (var p = 0; p < pack.passageCount; p++) {
        for (var t = pack.start(p); t < pack.end(p); t++) {
          final word = own[keys.id(t)];
          if (word == -3) continue;
          out[n++] = word;
          total++;
        }
        out[n++] = -1;
      }
    }
    words = phrases = Int32List.sublistView(out, 0, n);
    counts = Int32List(known.length);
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
