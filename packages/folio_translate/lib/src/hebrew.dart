import 'dart:math';
import 'dart:typed_data';

import 'bert.dart';
import 'gguf.dart';
import 'kernel.dart';
import 'layers.dart';
import 'wordpiece.dart';

/// What a model says about a word in its sentence.
class WordAnalysis {
  const WordAnalysis({
    required this.lemma,
    required this.pos,
    required this.features,
    required this.segments,
    required this.main,
    required this.suffix,
    required this.head,
    required this.relation,
    this.entity,
  });

  /// The dictionary form, without points. It may be a guess of the model or,
  /// if it has none, the word without its prefixes.
  final String lemma;

  /// The part of speech, with the names of Universal Dependencies.
  final String pos;

  /// Such as `Gender: Fem`, with the names of Universal Dependencies.
  final Map<String, String> features;

  /// The parts of the written word: prefixes such as *and*, *in* or *the*, and
  /// the word itself, at [main]. An article that is only heard (*in the*) is
  /// not among them, but gives `Definite: Def`.
  final List<({String text, String pos})> segments;
  final int main;

  /// What a pronoun at the end of the word tells, such as `Person: 3`, or null
  /// if there is none. It is not cut off in [segments].
  final Map<String, String>? suffix;

  /// The number of the word this one depends on, or -1 for the root.
  final int head;

  /// How it depends on that, with the names of the Hebrew treebank.
  final String relation;

  /// `B-PER` where the name of a person begins, `I-PER` where it goes on, and
  /// so on; null if the word belongs to no name.
  final String? entity;

  /// All about the form in one line, as in the column FEATS of a treebank.
  String get morph {
    final all = {
      ...features,
      for (final MapEntry(:key, :value) in (suffix ?? const {}).entries) '$key[suffix]': value,
    };
    return [for (final k in all.keys.toList()..sort()) '$k=${all[k]}'].join('|');
  }
}

/// Analyses Hebrew sentences: DictaBERT for joint parsing, by Dicta. What
/// happens after the encoder follows the Python code published with the model.
class HebrewModel {
  HebrewModel(GgufFile file) : _encoder = BertEncoder(file), _pieces = WordPieces(file) {
    if (!file.matrices.containsKey('syntax.query.weight')) {
      throw const FormatException('This model does not analyse words');
    }
    final size = _encoder.size;
    Linear linear(String name, [int? columns]) =>
        BertEncoder.layer(file, name, columns: columns ?? size);
    _query = linear('syntax.query');
    _key = linear('syntax.key');
    _relation = linear('syntax.cls', 2 * size);
    final prefixClasses = BertEncoder.matrixOf(file, 'prefix.prefix_class_embeddings.weight');
    _prefixClassWidth = prefixClasses.columns;
    _prefixClasses = prefixClasses.toList();
    final classes = _prefixes.length * _prefixClassWidth;
    _prefixTransform = linear('prefix.transform', size + classes);
    _isPrefix = [for (var i = 0; i < _prefixes.length; i++) linear('prefix.classifiers.$i')];
    _prefixPos = linear('morph.prefix_cls');
    _pos = linear('morph.pos_cls');
    _suffix = linear('morph.suffix_cls');
    _features = [for (var i = 0; i < _allFeatures.length; i++) linear('morph.features_cls.$i')];
    _suffixFeatures = [
      for (var i = 0; i < _allFeatures.length; i++) linear('morph.suffix_features_cls.$i'),
    ];
    if (file.matrices.containsKey('classifier.weight')) _entity = linear('classifier');

    const lexeme = 'cls.predictions';
    _lexemeTransform = linear('$lexeme.transform.dense');
    _lexemeNorm = BertEncoder.layerNorm(
      file,
      '$lexeme.transform.LayerNorm',
      least: (file.values['bert.attention.layer_norm_epsilon'] as num).toDouble(),
    );
    final words = BertEncoder.matrixOf(file, 'token_embd.weight', columns: size);
    final bias = BertEncoder.matrixOf(file, '$lexeme.bias').toList();
    for (var i = 0; i < words.rows; i += _block) {
      final to = min(words.rows, i + _block);
      _lexemes.add(
        Linear(
          Matrix.part(words, from: i, to: to),
          Float32List.sublistView(bias, i, to),
          kernel: _encoder.kernel,
        ),
      );
    }
  }

  static const _block = 8192;

  final BertEncoder _encoder;
  final WordPieces _pieces;
  late final Linear _query, _key, _relation, _prefixTransform, _prefixPos, _pos, _suffix;
  late final List<Linear> _isPrefix, _features, _suffixFeatures;
  Linear? _entity;
  late final Float32List _prefixClasses;
  late final int _prefixClassWidth;
  late final Linear _lexemeTransform;
  late final LayerNorm _lexemeNorm;

  /// The matrix of all possible dictionary forms, in parts.
  final _lexemes = <Linear>[];

  /// Analyses a sentence whose [words] have been told apart, with punctuation
  /// marks as words of their own. Vowel points and accents do not matter.
  ///
  /// The analysis has one entry for each word. Sentences of more than about 500
  /// pieces are divided, each part with a root of its own.
  List<WordAnalysis> analyse(List<String> words) => steps(words).last!;

  /// The same in small steps, so that a page can stay responsive. The last one
  /// gives the analysis, the others null.
  Iterable<List<WordAnalysis>?> steps(List<String> words) sync* {
    final out = <WordAnalysis>[];
    for (final part in _parts(words)) {
      for (final found in part.units.isEmpty ? [part.words.map(_empty)] : _read(part, out.length)) {
        if (found == null) {
          yield null;
        } else {
          out.addAll(found);
        }
      }
    }
    yield out;
  }

  static WordAnalysis _empty(String word) => WordAnalysis(
    lemma: word,
    pos: 'X',
    features: const {},
    segments: [(text: word, pos: 'X')],
    main: 0,
    suffix: null,
    head: -1,
    relation: 'dep',
  );

  /// Cuts the [words] as the model does, and into parts that it can take.
  Iterable<_Part> _parts(List<String> words) sync* {
    final longest = _encoder.longest - 2;
    // The rules look at what surrounds a word, so they need the whole sentence.
    final text = StringBuffer(), ends = <int>[];
    for (final w in words) {
      text.write(_pieces.normalise(w).trim());
      ends.add(text.length);
      text.write(' ');
    }
    final units = [for (final _ in words) <_Unit>[]], lengths = Int32List(words.length);
    var word = 0;
    for (final m in _pieces.units('$text')) {
      while (m.start >= ends[word]) {
        word++;
      }
      final unit = _Unit(m[0]!, _pieces.pieces(m[0]!));
      // What is longer than all the model can take is not a word.
      if (lengths[word] + unit.ids.length > longest) continue;
      units[word].add(unit);
      lengths[word] += unit.ids.length;
    }
    for (var from = 0; from < words.length;) {
      var to = from, length = 0;
      while (to < words.length && length + lengths[to] <= longest) {
        length += lengths[to++];
      }
      if (to < words.length) {
        // Better at the end of a sentence, if there is one.
        final stop = words.lastIndexWhere(_stop.hasMatch, to - 1);
        if (stop > (from + to) ~/ 2) to = stop + 1;
      }
      yield _Part(words.sublist(from, to), units.sublist(from, to));
      from = to;
    }
  }

  static final _stop = RegExp(r'^[.:;!?׃]+$');

  /// Analyses a part of a sentence that begins with the word [start].
  Iterable<Iterable<WordAnalysis>?> _read(_Part part, int start) sync* {
    final units = part.units, size = _encoder.size;
    final ids = [_pieces.start, for (final u in units) ...u.ids, _pieces.end], n = ids.length;
    late Float32List x;
    for (final step in _encoder.steps(ids)) {
      if (step != null) x = step;
      yield null;
    }

    // What the word is depends on its first piece alone.
    final m = units.length, first = Int32List(m), unitOf = Int32List(n);
    for (var u = 0, at = 1; u < m; at += units[u++].ids.length) {
      first[u] = at;
      unitOf.fillRange(at, at + units[u].ids.length, u);
    }
    final h = Float32List(m * size);
    for (var u = 0; u < m; u++) {
      h.setRange(u * size, (u + 1) * size, x, first[u] * size);
    }

    final heads = _tree(_scores(x, n), n);
    final pairs = Float32List(m * 2 * size);
    for (var u = 0; u < m; u++) {
      final at = u * 2 * size, head = heads[first[u]] * size;
      pairs
        ..setRange(at, at + size, h, u * size)
        ..setRange(at + size, at + 2 * size, x, head);
    }
    final relations = _best(_relation(pairs, m), m);
    final prefixes = _prefixLengths(units, h);
    final prefixPos = _prefixPos(h, m), pos = _best(_pos(h, m), m);
    final suffixes = _best(_suffix(h, m), m);
    final features = [for (final f in _features) _best(f(h, m), m)];
    final suffixFeatures = [for (final f in _suffixFeatures) _best(f(h, m), m)];
    final entities = _entity == null ? null : _best(_entity!(h, m), m);
    yield null;
    // Finding a dictionary form takes most of the time. Marks have none.
    final written = [
      for (var u = 0; u < m; u++)
        if (_letter.hasMatch(units[u].text)) u,
    ];
    final own = Float32List(written.length * size);
    for (final (i, u) in written.indexed) {
      own.setRange(i * size, (i + 1) * size, h, u * size);
    }
    final lexemes = <int, List<String>>{};
    for (final step in _likelyLexemes(own, written.length)) {
      if (step == null) {
        yield null;
      } else {
        lexemes.addAll(Map.fromIterables(written, step));
      }
    }

    /// The unit that [u] depends on, or -1.
    int headOf(int u) {
      // Pieces of a word can depend on each other.
      var piece = heads[first[u]];
      while (piece != 0 && unitOf[piece] == u) {
        piece = heads[piece];
      }
      return piece == 0 ? -1 : unitOf[piece];
    }

    Map<String, String> featuresOf(List<Int32List> found, int u) => {
      for (final (i, (name, values)) in _allFeatures.indexed)
        if (found[i][u] > 0) name: values[found[i][u] - 1],
    };

    final wordOf = part.wordOf;
    yield [
      for (final (w, word) in part.words.indexed)
        if (part.from[w] == part.from[w + 1])
          _empty(word)
        else
          () {
            final all = [for (var u = part.from[w]; u < part.from[w + 1]; u++) u];
            // Of several units, the one that the others depend on.
            final outside = all.where((u) => headOf(u) < 0 || wordOf[headOf(u)] != w);
            final u = outside.firstWhere(
              (u) => _letter.hasMatch(units[u].text),
              orElse: () => outside.firstOrNull ?? all.first,
            );
            final segments = <({String text, String pos})>[];
            var main = 0;
            var article = false;
            for (final v in all) {
              final text = units[v].text;
              final said = {
                for (final (i, p) in _allPrefixPos.indexed)
                  if (prefixPos[v * _allPrefixPos.length + i] > 0.5) p,
              };
              var at = 0;
              for (final p in _prefixesOf(text.substring(0, prefixes[v]), greedy: true)) {
                final possible = _posOfPrefix[p]!;
                final pos = possible.firstWhere(said.contains, orElse: () => possible.first);
                segments.add((text: p, pos: pos));
                at += p.length;
              }
              if (v == u) {
                main = segments.length;
                article = said.contains('DET');
              }
              segments.add((text: text.substring(at), pos: _allPos[pos[v]]));
            }
            final head = headOf(u);
            final given = _pickLexeme(units[u].text, lexemes[u] ?? const []);
            return WordAnalysis(
              lemma: given ?? segments[main].text,
              pos: _allPos[pos[u]],
              features: {...featuresOf(features, u), if (article) 'Definite': 'Def'},
              segments: segments,
              main: main,
              suffix: suffixes[u] == 0 ? null : featuresOf(suffixFeatures, u),
              head: head < 0 ? -1 : start + wordOf[head],
              relation: _allRelations[relations[u]],
              entity: entities == null || entities[u] == _allEntities.length
                  ? null
                  : _allEntities[entities[u]],
            );
          }(),
    ];
  }

  static final _letter = RegExp(r'\p{L}', unicode: true);

  /// The place of the highest number in each of [m] rows.
  static Int32List _best(Float32List x, int m) {
    final out = Int32List(m), width = x.length ~/ m;
    for (var i = 0; i < m; i++) {
      var best = 0;
      for (var j = 1; j < width; j++) {
        if (x[i * width + j] > x[i * width + best]) best = j;
      }
      out[i] = best;
    }
    return out;
  }

  /// How likely each piece depends on each other one: rows that sum up to 1.
  List<Float64List> _scores(Float32List x, int n) {
    final q = _query(x, n), k = _key(x, n), width = q.length ~/ n, root = 1 / sqrt(width);
    final useQuads = width & 3 == 0 && q.offsetInBytes & 15 == 0 && k.offsetInBytes & 15 == 0;
    final quads = width >> 2;
    final q4 = useQuads ? quadsOf(q) : null;
    final k4 = useQuads ? quadsOf(k) : null;
    return [
      for (var i = 0; i < n; i++)
        () {
          final row = Float64List(n);
          var top = double.negativeInfinity, sum = 0.0;
          if (q4 != null && k4 != null) {
            final qi = i * quads;
            for (var j = 0; j < n; j++) {
              final v = dot(q4, qi, k4, j * quads, quads) * root;
              row[j] = v;
              if (v > top) top = v;
            }
          } else {
            final qi = i * width;
            for (var j = 0; j < n; j++) {
              var s = 0.0;
              final kj = j * width;
              for (var c = 0; c < width; c++) {
                s += q[qi + c] * k[kj + c];
              }
              final v = s * root;
              row[j] = v;
              if (v > top) top = v;
            }
          }
          for (var j = 0; j < n; j++) {
            sum += row[j] = exp(row[j] - top);
          }
          final invSum = 1.0 / sum;
          for (var j = 0; j < n; j++) {
            row[j] *= invSum;
          }
          return row;
        }(),
    ];
  }

  /// For each piece the one it depends on, such that all lead to one root. The
  /// root depends on the mark at the start, piece 0.
  static Int32List _tree(List<Float64List> scores, int n) {
    // Nothing depends on the mark at the end, nor on itself, nor do the marks
    // depend on anything.
    scores.first.fillRange(0, n, 0);
    scores.last.fillRange(0, n, 0);
    var root = 1;
    for (var i = 1; i < n - 1; i++) {
      scores[i][n - 1] = 0;
      scores[i][i] = 0;
      if (scores[i][0] > scores[root][0]) root = i;
    }
    for (var i = 0; i < n; i++) {
      scores[i][0] = i == root ? 1 : 0;
    }
    final heads = Int32List(n);
    for (var i = 1; i < n - 1; i++) {
      for (var j = 1; j < n; j++) {
        if (scores[i][j] > scores[i][heads[i]]) heads[i] = j;
      }
    }
    final changed = <int>{};
    while (true) {
      final circle = _circle(heads, n);
      if (circle == null) return heads;
      // Change the piece that has the best other choice outside the circle.
      var best = 0.0, from = -1, to = root;
      for (final i in circle) {
        if (changed.contains(i)) continue;
        final now = scores[i][heads[i]];
        // Of those less likely than now, the first that is allowed.
        var other = -1;
        for (var j = 1; j < n; j++) {
          final s = scores[i][j];
          if (s > now || changed.contains(j) || circle.contains(j)) continue;
          if (other < 0 || s > scores[i][other]) other = j;
        }
        if (other >= 0 && scores[i][other] > best) (best, from, to) = (scores[i][other], i, other);
      }
      // If there is none, the root takes it.
      if (from < 0) {
        from = circle.firstWhere((i) => !changed.contains(i), orElse: () => circle.last);
      }
      heads[from] = to;
      changed.add(from);
    }
  }

  /// Pieces that depend on each other in a circle, with those that lead there.
  static Set<int>? _circle(Int32List heads, int n) {
    final seen = <int>{};
    for (var start = 1; start < n - 1; start++) {
      final path = <int>{};
      for (var i = start; i != 0 && seen.add(i);) {
        path.add(i);
        i = heads[i];
        if (path.contains(i)) return path;
      }
    }
    return null;
  }

  /// How many letters of each unit are prefixes.
  List<int> _prefixLengths(List<_Unit> units, Float32List h) {
    final m = units.length, size = _encoder.size, small = _prefixClassWidth;
    final kinds = _prefixes.length, wide = size + kinds * small;
    final x = Float32List(m * wide), classes = _prefixClasses;
    for (final (u, unit) in units.indexed) {
      final possible = <int>{};
      // The model learnt from words whose first piece has at least two letters.
      if (_pieces.tokens[unit.ids.first].length > 1 && unit.ids.first != _pieces.unknown) {
        possible.addAll(_prefixesOf(unit.text).map((p) => _kindOfPrefix[p]!));
      }
      x.setRange(u * wide, u * wide + size, h, u * size);
      for (var k = 0; k < kinds; k++) {
        final kind = possible.contains(k) ? k : kinds, at = u * wide + size + k * small;
        x.setRange(at, at + small, classes, kind * small);
      }
    }
    final y = _prefixTransform(x, m);
    for (var i = 0; i < y.length; i++) {
      final e = exp(-2 * y[i].abs());
      y[i] = (1 - e) / (1 + e) * y[i].sign;
    }
    final found = [for (final c in _isPrefix) _best(c(y, m), m)];
    return [
      for (final (u, unit) in units.indexed)
        unit.ids.first == _pieces.unknown ? 0 : _prefixLength(unit.text, (k) => found[k][u] == 1),
    ];
  }

  /// Goes through the possible prefixes of [word] as long as the model says yes.
  static int _prefixLength(String word, bool Function(int kind) says) {
    final seen = <String>{};
    var length = 0, skip = false, last = false;
    for (final p in _prefixesOf(word)) {
      if (skip) {
        skip = false;
        continue;
      }
      if (!seen.add(p)) break;
      if (says(_kindOfPrefix[p]!)) {
        length += p.length;
        if (last) break;
        skip = p.length > 1;
      } else if (p.length > 1) {
        // Perhaps only its first letter is a prefix.
        last = true;
      } else {
        break;
      }
    }
    // Something must be left that it can stand before.
    return length < word.length ? length : 0;
  }

  /// What a word may begin with. A prefix of several letters is followed by its
  /// first letter as another possibility, unless [greedy].
  static Iterable<String> _prefixesOf(String word, {bool greedy = false}) sync* {
    for (var at = 0; at < word.length;) {
      final next = _longFirst.where((p) => word.startsWith(p, at)).firstOrNull;
      if (next == null) return;
      yield next;
      if (!greedy && next.length > 1) yield next[0];
      at += next.length;
    }
  }

  /// The three most likely dictionary forms for each of [m] units.
  Iterable<List<List<String>>?> _likelyLexemes(Float32List h, int m) sync* {
    final x = _lexemeNorm(gelu(_lexemeTransform(h, m)), m);
    const most = 3;
    if (m == 0) return;
    final best = List.generate(m, (_) => List.filled(most, -1));
    final scores = List.generate(
      m,
      (_) => Float64List(most)..fillRange(0, most, double.negativeInfinity),
    );
    for (final (b, block) in _lexemes.indexed) {
      final y = block(x, m), rows = block.weight.rows;
      for (var u = 0; u < m; u++) {
        final own = scores[u], ids = best[u];
        var least = own[most - 1];
        for (var r = 0, at = u * rows; r < rows; r++, at++) {
          final s = y[at];
          if (s <= least) continue;
          var place = most - 1;
          for (; place > 0 && s > own[place - 1]; place--) {
            own[place] = own[place - 1];
            ids[place] = ids[place - 1];
          }
          own[place] = s;
          ids[place] = b * _block + r;
          least = own[most - 1];
        }
      }
      yield null;
    }
    yield [
      for (final ids in best)
        [
          for (final i in ids)
            if (i >= 0) _pieces.tokens[i],
        ],
    ];
  }

  static final _nonLexeme = RegExp(r'^(\[.+|##.*)$');

  // Weak Hebrew letters (אהוי) that often come and go in inflections.
  static bool _isWeak(int c) => c == 0x05D0 || c == 0x05D4 || c == 0x05D5 || c == 0x05D9;

  /// The first of [lexemes] that shares enough letters with [word]. The letters
  /// that often come and go do not count.
  static String? _pickLexeme(String word, List<String> lexemes) {
    final letters = <int>{};
    for (var i = 0; i < word.length; i++) {
      final c = word.codeUnitAt(i);
      if (!_isWeak(c)) letters.add(c);
    }
    for (final l in lexemes) {
      var strong = 0, shared = 0;
      for (var i = 0; i < l.length; i++) {
        final c = l.codeUnitAt(i);
        if (!_isWeak(c)) {
          strong++;
          if (letters.contains(c)) shared++;
        }
      }
      if (shared >= min(2, min(letters.length, strong))) {
        // The model can also say that it knows none, or name a mere piece of a word.
        return _nonLexeme.hasMatch(l) ? null : l;
      }
    }
    return null;
  }

  static const _prefixes = [
    ['לכש', 'כש', 'מש', 'בש', 'לש'],
    ['מ'],
    ['ש'],
    ['ה'],
    ['ו'],
    ['כ'],
    ['ל'],
    ['ב'],
  ];
  static final _kindOfPrefix = {
    for (final (i, list) in _prefixes.indexed)
      for (final p in list) p: i,
  };
  static final _longFirst = _kindOfPrefix.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  static const _posOfPrefix = {
    'ש': ['SCONJ'],
    'מש': ['SCONJ'],
    'כש': ['SCONJ'],
    'לכש': ['SCONJ'],
    'בש': ['SCONJ'],
    'לש': ['SCONJ'],
    'ו': ['CCONJ'],
    'ל': ['ADP'],
    'ה': ['DET', 'SCONJ'],
    'מ': ['ADP', 'SCONJ'],
    'ב': ['ADP'],
    'כ': ['ADP', 'ADV'],
  };
  static const _allPrefixPos = ['SCONJ', 'DET', 'ADV', 'CCONJ', 'ADP', 'NUM'];
  static const _allPos = [
    'DET', 'NOUN', 'VERB', 'CCONJ', 'ADP', 'PRON', 'PUNCT', 'ADJ', //
    'ADV', 'SCONJ', 'NUM', 'PROPN', 'AUX', 'X', 'INTJ', 'SYM',
  ];
  static const _allFeatures = [
    ('Gender', ['Masc', 'Fem', 'Fem,Masc']),
    ('Number', ['Sing', 'Plur', 'Plur,Sing', 'Dual', 'Dual,Plur']),
    ('Person', ['1', '2', '3', '1,2,3']),
    ('Tense', ['Past', 'Fut', 'Pres', 'Imp']),
  ];
  static const _allRelations = [
    'nsubj', 'nsubj:cop', 'punct', 'mark', 'mark:q', 'case', 'case:gen', 'case:acc', 'fixed', //
    'obl', 'det', 'amod', 'acl:relcl', 'nmod', 'cc', 'conj', 'root', 'compound:smixut', 'cop',
    'compound:affix', 'advmod', 'nummod', 'appos', 'nsubj:pass', 'nmod:poss', 'xcomp', 'obj',
    'aux', 'parataxis', 'advcl', 'ccomp', 'csubj', 'acl', 'obl:tmod', 'csubj:pass', 'dep',
    'dislocated', 'nmod:tmod', 'nmod:npmod', 'flat', 'obl:npmod', 'goeswith', 'reparandum',
    'orphan', 'list', 'discourse', 'iobj', 'vocative', 'expl', 'flat:name',
  ];
  static const _allEntities = [
    'B-ANG', 'B-DUC', 'B-EVE', 'B-FAC', 'B-GPE', 'B-LOC', 'B-ORG', 'B-PER', 'B-WOA', //
    'B-INFORMAL', 'B-MISC', 'B-TIMEX', 'B-TTL', 'I-DUC', 'I-EVE', 'I-FAC', 'I-GPE', 'I-LOC',
    'I-ORG', 'I-PER', 'I-WOA', 'I-ANG', 'I-INFORMAL', 'I-MISC', 'I-TIMEX', 'I-TTL',
  ];
}

/// A word or mark as the model sees it: several can make up a written word.
class _Unit {
  _Unit(this.text, this.ids);

  final String text;
  final List<int> ids;
}

/// A sentence, or as much of it as the model can take.
class _Part {
  _Part(this.words, List<List<_Unit>> own) {
    for (final (i, list) in own.indexed) {
      units.addAll(list);
      wordOf.addAll([for (final _ in list) i]);
      from.add(units.length);
    }
  }

  final List<String> words;
  final units = <_Unit>[];

  /// The word of each unit.
  final wordOf = <int>[];

  /// The first unit of each word, and the end.
  final from = [0];
}
