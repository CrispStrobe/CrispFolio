import 'dart:math' as math;
import 'dart:typed_data';

/// Two passages that say the same in two languages, as numbers of words.
typedef Bitext = ({List<int> source, List<int> target});

/// One pair of words that belong together: positions in the passage, and how
/// sure that is, from 0 to 1.
typedef WordLink = ({int source, int target, double score});

/// A short, exclusive translation of one source occurrence. Offsets are
/// zero-based positions in the target passage and the end is exclusive.
/// Discontinuous, overlapping or malformed links cannot identify one span.
({int start, int end, List<double> scores})? linkedWordSpan(
  int source,
  int targetLength,
  List<WordLink> links, {
  int maxWords = 3,
}) {
  if (source < 0) return null;
  final hits = links.where((link) => link.source == source).toList()
    ..sort((a, b) => a.target.compareTo(b.target));
  if (hits.isEmpty || hits.length > maxWords) return null;
  final start = hits.first.target, end = start + hits.length;
  if (start < 0 || end > targetLength) return null;
  for (final (i, hit) in hits.indexed) {
    if (hit.target != start + i || !hit.score.isFinite || hit.score < 0 || hit.score > 1) {
      return null;
    }
  }
  if (links.any((link) => link.source != source && link.target >= start && link.target < end)) {
    return null;
  }
  return (start: start, end: end, scores: [for (final hit in hits) hit.score]);
}

/// Finds which words of a translation render which words of the source, from
/// nothing but the passages themselves: words that keep appearing in the same
/// passages belong together.
///
/// Each word of one side is taken to follow from a word of the other, and
/// neighbours tend to follow from neighbours (a hidden Markov model, Vogel,
/// Ney and Tillmann 1996). Two such models, one for each direction, are trained
/// to agree (Liang, Taskar and Klein 2006).
class WordAligner {
  /// Learns nothing yet: run [train] first. Numbers of words start at 0 on
  /// both sides.
  ///
  /// People may have linked some of the pairs. [given] has their links by the
  /// number of the pair: for each word of the target the places of its words in
  /// the source, none where nothing is known.
  WordAligner(this.pairs, {this.rounds = 4, Map<int, List<List<int>>> given = const {}}) {
    final sources = _count(pairs.map((p) => p.source));
    final targets = _count(pairs.map((p) => p.target));
    _forward = _Direction(
      [for (final p in pairs) p.source],
      [for (final p in pairs) p.target],
      sources,
      targets,
      given,
    );
    _backward = _Direction(
      [for (final p in pairs) p.target],
      [for (final p in pairs) p.source],
      targets,
      sources,
      const {},
    );
  }

  /// Learns from [pairs], in small steps so that a page can stay responsive.
  /// Each step gives the share that is done.
  Iterable<double> train() sync* {
    // The rounds with word order cost about four times as much as the others.
    final total = (_plainRounds + rounds * 4) * pairs.length;
    var done = 0;
    for (var round = 0; round < _plainRounds + rounds; round++) {
      final ordered = round >= _plainRounds;
      for (var p = 0; p < pairs.length; p++) {
        final (:source, :target) = pairs[p];
        done += ordered ? 4 : 1;
        if (source.isEmpty || target.isEmpty) continue;
        _forward.expect(p, ordered: ordered);
        _backward.expect(p, ordered: ordered);
        _forward.collect(p, _backward.posterior);
        _backward.collect(p, _forward.posterior);
        if (p % 64 == 0) yield done / total;
      }
      final last = round + 1 == _plainRounds + rounds;
      _forward.maximise(careful: last);
      _backward.maximise(careful: last);
    }
  }

  static const _plainRounds = 5;

  final List<Bitext> pairs;

  /// Training rounds that look at the order of words.
  final int rounds;
  late final _Direction _forward, _backward;

  static int _count(Iterable<List<int>> passages) {
    var top = -1;
    for (final p in passages) {
      for (final w in p) {
        if (w > top) top = w;
      }
    }
    return top + 1;
  }

  /// The links in pair number [p], strongest first where one word has several.
  List<WordLink> links(int p, {double threshold = 0.3}) {
    final (:source, :target) = pairs[p];
    if (source.isEmpty || target.isEmpty) return const [];
    _forward.expect(p, ordered: true);
    _backward.expect(p, ordered: true);
    final out = <WordLink>[];
    for (var j = 0; j < target.length; j++) {
      for (var i = 0; i < source.length; i++) {
        final score = math.sqrt(
          _forward.posterior[j * source.length + i] * _backward.posterior[i * target.length + j],
        );
        if (score >= threshold) out.add((source: i, target: j, score: score));
      }
    }
    return out..sort((a, b) => b.score.compareTo(a.score));
  }
}

/// The model in which every word of the output follows from a word of the
/// input, or from none.
class _Direction {
  _Direction(this.inputs, this.outputs, int inputWords, this.outputWords, this.given)
    : _none = Float64List(outputWords),
      _noneCount = Float64List(outputWords) {
    _number(inputWords);
    _table = Float64List(_pairs)..fillRange(0, _pairs, 1 / outputWords);
    _tableCount = Float64List(_pairs);
    for (final words in outputs) {
      for (final w in words) {
        _none[w]++;
      }
    }
    final total = _none.fold<double>(0, (a, b) => a + b);
    for (var w = 0; w < outputWords; w++) {
      _none[w] /= math.max(total, 1);
    }
    for (var d = -_reach; d <= _reach; d++) {
      _jump[d + _reach] = 1 / (1 + (d - 1).abs());
    }
  }

  final List<List<int>> inputs, outputs;
  final int outputWords;

  /// For pairs that people have linked, the inputs behind each output.
  final Map<int, List<List<int>>> given;

  /// Numbers for the pairs of words that ever meet. For passage `p`, word `j`
  /// of the output and `i` of the input, the pair is
  /// `_cells[_offsets[p] + j * inputs[p].length + i]`.
  late final Int32List _cells;
  late final Float64List _offsets;
  late final int _pairs;

  /// Where the pairs of each input word start.
  late final Int32List _starts;

  /// Probability of an output word, given the input word or none.
  late final Float64List _table, _tableCount;
  final Float64List _none, _noneCount;

  static const _reach = 60;
  static const _noneShare = 0.05;
  final _jump = Float64List(2 * _reach + 1);
  final _jumpCount = Float64List(2 * _reach + 1);

  /// How likely each input word is behind each output word of the passage last
  /// looked at: `[j * inputs + i]`.
  Float64List posterior = Float64List(0);
  Float64List _posteriorNone = Float64List(0);

  void _number(int inputWords) {
    _offsets = Float64List(inputs.length);
    var size = 0;
    final occurrences = Int32List(inputWords + 1);
    for (var p = 0; p < inputs.length; p++) {
      _offsets[p] = size.toDouble();
      size += inputs[p].length * outputs[p].length;
      for (final w in inputs[p]) {
        occurrences[w + 1]++;
      }
    }
    for (var w = 0; w < inputWords; w++) {
      occurrences[w + 1] += occurrences[w];
    }
    final next = Int32List.fromList(occurrences);
    final passage = Int32List(occurrences[inputWords]), place = Int32List(occurrences[inputWords]);
    for (var p = 0; p < inputs.length; p++) {
      for (var i = 0; i < inputs[p].length; i++) {
        final at = next[inputs[p][i]]++;
        passage[at] = p;
        place[at] = i;
      }
    }
    _cells = Int32List(size);
    _starts = Int32List(inputWords + 1);
    final seen = Int32List(outputWords)..fillRange(0, outputWords, -1);
    final number = Int32List(outputWords);
    var pairs = 0;
    for (var w = 0; w < inputWords; w++) {
      _starts[w] = pairs;
      for (var at = occurrences[w]; at < occurrences[w + 1]; at++) {
        final p = passage[at], out = outputs[p], width = inputs[p].length;
        var cell = _offsets[p].toInt() + place[at];
        for (var j = 0; j < out.length; j++, cell += width) {
          final o = out[j];
          if (seen[o] != w) {
            seen[o] = w;
            number[o] = pairs++;
          }
          _cells[cell] = number[o];
        }
      }
    }
    _starts[inputWords] = _pairs = pairs;
  }

  /// Works out [posterior] for passage [p]. Without order, only a mild
  /// preference for the same relative place in the passage counts.
  void expect(int p, {required bool ordered}) {
    final n = inputs[p].length, m = outputs[p].length;
    if (posterior.length < n * m) posterior = Float64List(n * m * 2);
    if (_posteriorNone.length < m) _posteriorNone = Float64List(m * 2);
    ordered ? _expectOrdered(p, n, m) : _expectPlain(p, n, m);
    if (given[p] case final links?) _follow(links, n);
  }

  /// Leaves only what people have linked. Where they gave several words
  /// together, what was learnt still says which of them it is.
  void _follow(List<List<int>> links, int n) {
    for (final (j, places) in links.indexed) {
      if (places.isEmpty) continue;
      final row = j * n;
      var sum = 0.0;
      for (final i in places) {
        sum += posterior[row + i] += 1e-6;
      }
      final kept = [for (final i in places) posterior[row + i] / sum];
      posterior.fillRange(row, row + n, 0);
      for (final (k, i) in places.indexed) {
        posterior[row + i] = kept[k];
      }
      _posteriorNone[j] = 0;
    }
  }

  void _expectPlain(int p, int n, int m) {
    final base = _offsets[p].toInt();
    for (var j = 0; j < m; j++) {
      final row = j * n;
      var sum = _none[outputs[p][j]] * _noneShare;
      _posteriorNone[j] = sum;
      var weights = 0.0;
      for (var i = 0; i < n; i++) {
        final weight = math.exp(-4 * ((i + 0.5) / n - (j + 0.5) / m).abs());
        weights += weight;
        posterior[row + i] = weight * _table[_cells[base + row + i]];
      }
      final scale = (1 - _noneShare) / weights;
      for (var i = 0; i < n; i++) {
        sum += posterior[row + i] *= scale;
      }
      for (var i = 0; i < n; i++) {
        posterior[row + i] /= sum;
      }
      _posteriorNone[j] /= sum;
    }
  }

  Float64List _ahead = Float64List(0), _aheadNone = Float64List(0);
  Float64List _norm = Float64List(0), _state = Float64List(0), _message = Float64List(0);
  Float64List _scale = Float64List(0);

  /// Forward and backward pass. A word that follows from none keeps the place
  /// of the word before it.
  void _expectOrdered(int p, int n, int m) {
    if (_ahead.length < n * m) {
      _ahead = Float64List(n * m * 2);
      _aheadNone = Float64List(n * m * 2);
    }
    if (_scale.length < m) _scale = Float64List(m * 2);
    if (_norm.length < n) {
      _norm = Float64List(n * 2);
      _state = Float64List(n * 2);
      _message = Float64List(n * 2);
    }
    final base = _offsets[p].toInt(), out = outputs[p], jump = _jump;
    final ahead = _ahead, aheadNone = _aheadNone, norm = _norm, state = _state, table = _table;
    for (var i = 0; i < n; i++) {
      var sum = 0.0;
      for (var k = 0; k < n; k++) {
        sum += jump[_step(k - i)];
      }
      norm[i] = (1 - _noneShare) / sum;
    }
    for (var j = 0; j < m; j++) {
      final row = j * n, none = _none[out[j]] * _noneShare;
      var sum = 0.0;
      if (j == 0) {
        for (var i = 0; i < n; i++) {
          sum += ahead[i] = (1 - _noneShare) / n * table[_cells[base + i]];
          sum += aheadNone[i] = none / n;
        }
      } else {
        for (var i = 0; i < n; i++) {
          final before = ahead[row - n + i] + aheadNone[row - n + i];
          aheadNone[row + i] = before * none;
          state[i] = before * norm[i];
        }
        for (var k = 0; k < n; k++) {
          var reached = 0.0;
          if (n <= _reach) {
            for (var i = 0, d = k + _reach; i < n; i++, d--) {
              reached += state[i] * jump[d];
            }
          } else {
            for (var i = 0; i < n; i++) {
              reached += state[i] * jump[_step(k - i)];
            }
          }
          sum += ahead[row + k] = reached * table[_cells[base + row + k]];
          sum += aheadNone[row + k];
        }
      }
      final scale = _scale[j] = 1 / sum;
      for (var i = 0; i < n; i++) {
        ahead[row + i] *= scale;
        aheadNone[row + i] *= scale;
      }
    }

    // `state` now holds what the words from j + 1 on say about each place.
    final learn = _learnt < _learnLimit;
    if (learn) _learnt += n * m;
    final message = _message;
    for (var i = 0; i < n; i++) {
      state[i] = 1;
    }
    for (var j = m - 1; j >= 0; j--) {
      final row = j * n;
      var sum = 0.0;
      for (var i = 0; i < n; i++) {
        sum += posterior[row + i] = ahead[row + i] * state[i];
        sum += aheadNone[row + i] * state[i];
      }
      var linked = 0.0;
      for (var i = 0; i < n; i++) {
        linked += posterior[row + i] /= sum;
      }
      _posteriorNone[j] = math.max(0, 1 - linked);
      if (j == 0) break;
      final none = _none[out[j]] * _noneShare;
      for (var k = 0; k < n; k++) {
        message[k] = table[_cells[base + row + k]] * state[k];
      }
      var total = 0.0;
      final weight = _scale[j] / sum;
      for (var i = 0; i < n; i++) {
        final before = learn
            ? (ahead[row - n + i] + aheadNone[row - n + i]) * norm[i] * weight
            : 0.0;
        var reached = 0.0;
        for (var k = 0; k < n; k++) {
          final d = n <= _reach ? k - i + _reach : _step(k - i);
          final part = jump[d] * message[k];
          reached += part;
          if (learn) _jumpCount[d] += part * before;
        }
        total += state[i] = reached * norm[i] + none * state[i];
      }
      for (var i = 0; i < n; i++) {
        state[i] *= n / total;
      }
    }
  }

  /// The habit of word order is the same everywhere, so part of a long text is
  /// enough to learn it.
  static const _learnLimit = 3000000;
  var _learnt = 0;

  static int _step(int d) => d < -_reach
      ? 0
      : d > _reach
      ? 2 * _reach
      : d + _reach;

  /// Counts what the last [expect] found, as far as the [other] direction,
  /// `[i * outputs + j]`, agrees.
  void collect(int p, Float64List other) {
    final n = inputs[p].length, m = outputs[p].length, base = _offsets[p].toInt();
    for (var j = 0; j < m; j++) {
      final row = j * n;
      for (var i = 0; i < n; i++) {
        _tableCount[_cells[base + row + i]] += posterior[row + i] * other[i * m + j];
      }
      _noneCount[outputs[p][j]] += _posteriorNone[j];
    }
  }

  static const _smooth = 0.01, _doubt = 0.1;

  /// Learns from what was counted. A [careful] look trusts pairs that were
  /// counted once or less much less than their share (variational Bayes, Riley
  /// and Gildea 2012). Otherwise frequent small words draw rare ones to them.
  void maximise({required bool careful}) {
    for (var w = 0; w + 1 < _starts.length; w++) {
      final from = _starts[w], to = _starts[w + 1];
      var sum = 0.0;
      for (var c = from; c < to; c++) {
        sum += _tableCount[c] + _smooth;
      }
      final all = careful ? _discounted(sum + (_doubt - _smooth) * (to - from)) : sum;
      for (var c = from; c < to; c++) {
        _table[c] = careful
            ? _discounted(_tableCount[c] + _doubt) / all
            : (_tableCount[c] + _smooth) / all;
        _tableCount[c] = 0;
      }
    }
    var sum = 0.0;
    for (var w = 0; w < outputWords; w++) {
      sum += _noneCount[w] + _smooth;
    }
    for (var w = 0; w < outputWords; w++) {
      _none[w] = (_noneCount[w] + _smooth) / sum;
      _noneCount[w] = 0;
    }
    if (_learnt > 0) {
      final total = _jumpCount.fold<double>(0, (a, b) => a + b) + 1e-9;
      for (var d = 0; d < _jump.length; d++) {
        _jump[d] = _jumpCount[d] / total + 1e-5;
        _jumpCount[d] = 0;
      }
      _learnt = 0;
    }
  }
}

/// `exp(digamma(x))`: near `x - 0.5` for large numbers, and next to nothing for
/// those far below 1.
double _discounted(double x) {
  var sum = 0.0;
  for (; x < 6; x++) {
    sum -= 1 / x;
  }
  final f = 1 / (x * x);
  return math.exp(sum + math.log(x) - 0.5 / x - f * (1 / 12 - f * (1 / 120 - f / 252)));
}
