import 'fold.dart';
import 'pack.dart';
import 'unicode.dart';
import 'universal.dart';

/// A dictionary form in some texts, which `lemma=` finds. [gloss] and [pos] are
/// those it has most often. It comes [count] times, in [texts] of them.
typedef LexiconEntry = ({String lemma, String gloss, String pos, int count, int texts});

/// The dictionary forms of texts of one language, the most frequent first.
///
/// Forms that differ only in their accents or points are different words, such
/// as εἰς and εἷς or עִם and עַם. Forms that only look the same because they
/// are encoded in another way are one.
class Lexicon {
  /// With [pos], only words of this class are counted.
  Lexicon(Iterable<Pack> packs, {this.pos}) {
    packs.forEach(add);
  }

  /// As the texts name it, or as Universal Dependencies do.
  final String? pos;
  final _words = <String, _Word>{};

  /// How many texts have dictionary forms, and how many do not.
  var texts = 0, without = 0;

  /// Counts the words of another text, which is not needed any more then.
  void add(Pack pack) {
    _entries = null;
    _folded.clear();
    final lemmas = pack.layer('lemma');
    if (lemmas == null) {
      without++;
      return;
    }
    texts++;
    final glosses = pack.layer('gloss'), classes = pack.layer('pos');
    // Texts are long, and their lists of different words are short.
    final own = List<_Word?>.generate(lemmas.terms.length, (i) {
      final form = lemmas.terms[i].trim();
      if (form.isEmpty) return null;
      return _words.putIfAbsent(compose(form), _Word.new);
    });
    final wanted = pos == null || classes == null
        ? null
        : [
            for (var i = 0; i < classes.terms.length; i++)
              wordClassOf(classes.terms[i]) == wordClassOf(pos!),
          ];
    if (pos != null && classes == null) return;
    final seen = List.filled(own.length, 0);
    final senses = <int, int>{}, kinds = <int, int>{};
    for (var t = 0; t < pack.tokenCount; t++) {
      final id = lemmas.id(t);
      if (own[id] == null || wanted?[classes!.id(t)] == false) continue;
      seen[id]++;
      if (glosses != null) {
        senses.update(id * glosses.terms.length + glosses.id(t), _more, ifAbsent: _one);
      }
      if (classes != null) {
        kinds.update(id * classes.terms.length + classes.id(t), _more, ifAbsent: _one);
      }
    }
    final here = <_Word>{};
    for (var i = 0; i < seen.length; i++) {
      if (seen[i] == 0) continue;
      own[i]!.count += seen[i];
      if (here.add(own[i]!)) own[i]!.texts++;
    }
    void collect(Layer? layer, Map<int, int> counts, Map<String, int> Function(_Word) of) {
      if (layer == null) return;
      for (final MapEntry(:key, value: n) in counts.entries) {
        final value = layer.terms[key % layer.terms.length].trim();
        if (value.isEmpty) continue;
        of(own[key ~/ layer.terms.length]!).update(value, (v) => v + n, ifAbsent: () => n);
      }
    }

    collect(glosses, senses, (w) => w.glosses);
    collect(classes, kinds, (w) => w.classes);
  }

  List<LexiconEntry>? _entries;
  List<LexiconEntry> get entries => _entries ??= [
    for (final MapEntry(key: lemma, value: w) in _words.entries)
      if (w.count > 0)
        (
          lemma: lemma,
          gloss: _mostly(w.glosses),
          pos: _mostly(w.classes),
          count: w.count,
          texts: w.texts,
        ),
  ]..sort((a, b) => a.count != b.count ? b.count.compareTo(a.count) : a.lemma.compareTo(b.lemma));

  static int _one() => 1;
  static int _more(int n) => n + 1;

  static String _mostly(Map<String, int> counts) =>
      counts.isEmpty ? '' : counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;

  final _folded = <String, List<String>>{};

  /// The entries whose dictionary form contains [query], or whose meaning
  /// has a word that begins with it. An explicitly accented Greek form keeps
  /// its accents; an unaccented query remains forgiving. [alphabetical]
  /// sorts by folded lemma (then the written form), rather than count.
  Iterable<LexiconEntry> find(String query, String language, {bool alphabetical = false}) {
    final sought = fold(query.trim(), language), meant = query.trim().toLowerCase();
    final preserveGreek = familyOf(language) == 'greek' && decompose(meant).any(isMark);
    final exact = compose(meant);
    final folded = _folded[language] ??= [for (final e in entries) fold(e.lemma, language)];
    final sense = RegExp('(?<![\\p{L}])${RegExp.escape(meant)}', unicode: true);
    final found = [
      for (final (i, e) in entries.indexed)
        if (meant.isEmpty ||
            (preserveGreek
                ? compose(e.lemma.toLowerCase()).contains(exact)
                : sought.isNotEmpty && folded[i].contains(sought)) ||
            sense.hasMatch(e.gloss.toLowerCase()))
          e,
    ];
    if (alphabetical) {
      found.sort((a, b) {
        final order = fold(a.lemma, language).compareTo(fold(b.lemma, language));
        return order == 0 ? a.lemma.compareTo(b.lemma) : order;
      });
    }
    return found;
  }
}

class _Word {
  final glosses = <String, int>{}, classes = <String, int>{};
  var count = 0, texts = 0;
}
