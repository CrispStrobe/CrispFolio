import 'dart:math' as math;
import 'dart:typed_data';

import 'align.dart';
import 'align_texts.dart';
import 'numbering.dart';
import 'pack.dart';
import 'transliterate.dart';
import 'unicode.dart';
import 'word_numbers.dart';

/// Whether the passages of the two texts correspond, so that they can stand
/// side by side. One may hold only a part of the other, such as one gospel. If
/// not, a [TextMatcher] can divide the translation anew.
bool dividedAlike(Pack a, Pack b) {
  bool fits(Pack one, Pack other) {
    var found = 0, here = 0, there = 0;
    for (var p = 0; p < one.passageCount; p++) {
      final same = alongside(one, p, other);
      if (same.isEmpty) continue;
      found++;
      here += one.end(p) - one.start(p);
      for (final q in same) {
        there += other.end(q) - other.start(q);
      }
    }
    // Chapter 3 is not section 3: the same numbers may stand for more text.
    return found * 2 >= one.passageCount && there * 3 > here && here * 3 > there;
  }

  return fits(a, b) || fits(b, a);
}

/// What names and numbers have in common in two languages, once written in the
/// same letters: `Φίλιππος` and `Philip` give `filip`. Null for short words.
String? likeKey(String word, String language) {
  if (RegExp(r'^\d+$').hasMatch(word)) return word;
  final latin = String.fromCharCodes(
    decompose(
      (transliterate(word, language) ?? word).toLowerCase(),
    ).where((r) => r >= 0x61 && r <= 0x7A),
  );
  if (latin.length < 5) return null;
  final plain = latin
      .replaceAll('ph', 'f')
      .replaceAll('th', 't')
      .replaceAll('ch', 'k')
      .replaceAll(RegExp('[cq]'), 'k')
      .replaceAll(RegExp('[jy]'), 'i')
      .replaceAll(RegExp('[wv]'), 'u');
  return plain.length > 5 ? plain.substring(0, 5) : plain;
}

/// A sentence, or part of one, as token positions, and how many letters it has.
typedef _Piece = ({int from, int to, int letters});

/// A known pair of token positions that the aligner must pass through. Token
/// positions are zero-based; a token inside a sentence-piece snaps to the start
/// of that piece. Anchors must be monotonic in both texts; conflicting or
/// out-of-order ones are ignored.
class MatchAnchor {
  const MatchAnchor(this.sourceToken, this.translationToken);

  final int sourceToken, translationToken;
}

/// Finds which sentences of a translation render which of its source, for texts
/// that are divided differently, and divides the translation like the source.
///
/// Long sentences have long translations (Gale and Church 1993), names look
/// alike, and the words that keep meeting teach the vocabulary for the next
/// round (as in hunalign, Varga and others 2005). The order must be the same in
/// both; parts missing in one of them are passed over.
class TextMatcher {
  /// [helpers] are other texts in the same languages to learn words from. The
  /// passages of texts [alike] correspond, and only the sentences within them
  /// are to be found.
  TextMatcher(
    this.source,
    this.translation, {
    List<TextPair> helpers = const [],
    this.alike = false,
    this.anchors = const [],
    this.similarity,
    this.similarityWeight = 4.0,
  }) : _from = _pieces(source, atPassages: true),
       _to = _pieces(translation, atPassages: false) {
    _anchorCells = _resolveAnchors();
    final lemmas = [source, for (final h in helpers) h.source].every(hasLemmas);
    _sourceWords = _numbers(source, _sourceNumbers, lemmas: lemmas);
    _targetWords = _numbers(translation, _targetNumbers, lemmas: false);
    for (final h in helpers) {
      final s = _numbers(h.source, _sourceNumbers, lemmas: lemmas);
      final t = _numbers(h.translation, _targetNumbers, lemmas: false);
      for (var p = 0; p < h.translation.passageCount; p++) {
        _helpers.add((
          source: [
            for (final q in alongside(h.translation, p, h.source))
              ...s.sublist(h.source.start(q), h.source.end(q)),
          ],
          target: t.sublist(h.translation.start(p), h.translation.end(p)),
        ));
      }
    }
    _count = Int32List(_targetNumbers.length);
    for (final w in _targetWords) {
      _count[w]++;
    }
  }

  final Pack source, translation;
  final bool alike;
  final List<MatchAnchor> anchors;

  /// Optional semantic similarity between source piece [i] and translation
  /// piece [j], for example the cosine of sentence embeddings. Higher is
  /// better; it is added with [similarityWeight] to the alignment score.
  final double Function(int sourcePiece, int translationPiece)? similarity;
  final double similarityWeight;

  final List<_Piece> _from, _to;
  late final List<({int a, int c})> _anchorCells;
  late final Map<int, int> _anchorAt = {for (final p in _anchorCells) p.a: p.c};
  final _similarityCache = <int, double>{};

  /// The words of each source piece, in the segmentation used for alignment.
  List<String> get sourcePieces => [for (final p in _from) source.text(p.from, p.to)];

  /// The words of each translation piece, in the segmentation used for alignment.
  List<String> get translationPieces => [for (final p in _to) translation.text(p.from, p.to)];

  double _similarityOf(int sourcePiece, int translationPiece) {
    final key = sourcePiece * _to.length + translationPiece;
    return _similarityCache.putIfAbsent(key, () => similarity!(sourcePiece, translationPiece));
  }

  final _sourceNumbers = <String, int>{}, _targetNumbers = <String, int>{};
  late final List<int> _sourceWords, _targetWords;
  late final Int32List _count;
  final _helpers = <Bitext>[];

  /// For words of the source, words that render them, and how much meeting them
  /// speaks for a match.
  Map<int, Map<int, double>> _dictionary = {};
  late final _names = _likeNames();

  /// The pieces that belong together: ranges of [_from] and [_to].
  List<({int a, int b, int c, int d})> _beads = [];

  /// How much of the translation found its place, from 0 to 1.
  double get matched {
    final done = _beads.where((b) => b.b > b.a).fold(0, (n, b) => n + b.d - b.c);
    return _to.isEmpty ? 0 : done / _to.length;
  }

  /// The sentences that belong together, as ranges of tokens.
  Iterable<({int from, int to, int start, int end})> get sentences => [
    for (final b in _beads)
      if (b.b > b.a && b.d > b.c)
        (from: _from[b.a].from, to: _from[b.b - 1].to, start: _to[b.c].from, end: _to[b.d - 1].to),
  ];

  static List<int> _numbers(Pack pack, Map<String, int> numbers, {required bool lemmas}) {
    final words = WordNumbers(pack, numbers, lemmas: lemmas);
    return [for (var t = 0; t < pack.tokenCount; t++) words[t]];
  }

  static final _stop = RegExp(r'[.;:!?·…؛؟۔׃]');
  static final _pause = RegExp(r'[,،–—(]');

  static List<_Piece> _pieces(Pack pack, {required bool atPassages}) {
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final out = <_Piece>[];
    for (var p = 0; p < pack.passageCount; p++) {
      final end = pack.end(p);
      var from = pack.start(p), letters = 0;
      for (var t = from; t < end; t++) {
        letters += text.value(t).length;
        final gap = after.value(t), words = t + 1 - from;
        if (t + 1 < end &&
            !(words > 2 && _stop.hasMatch(gap)) &&
            !(words >= 30 && _pause.hasMatch(gap)) &&
            words < 60) {
          continue;
        }
        out.add((from: from, to: t + 1, letters: letters));
        from = t + 1;
        letters = 0;
      }
    }
    return out;
  }

  /// Whether the words bear the result out. In trials with Bibles whose verses
  /// were hidden, nine words of ten then stood in the right verse; below, there
  /// were often fewer than half.
  bool get reliable => _evidence >= 1.2;
  var _evidence = 0.0;

  static const _rounds = 4;

  /// Does the work in small steps. Each gives the share that is done.
  ///
  /// It is done twice: once expecting a complete translation, once expecting
  /// gaps. The words tell which was right. Texts that are divided [alike] have
  /// few gaps.
  Iterable<double> run() sync* {
    if (_from.isEmpty || _to.isEmpty) return;
    final prepare = _helpers.isEmpty ? 0 : 1, total = prepare + (alike ? 1 : 2);
    if (_helpers.isNotEmpty) yield* _learn(_helpers).map((v) => v / total);
    final start = _dictionary;
    var best = _beads, dictionary = start;
    for (final (i, (gap, need)) in [(5.0, 0.0), if (!alike) (0.2, 0.08)].indexed) {
      _beads = [];
      _dictionary = start;
      yield* _attempt(gap, need).map((v) => (prepare + i + v) / total);
      final evidence = _weigh();
      if (evidence <= _evidence && !alike) continue;
      _evidence = evidence;
      best = _beads;
      dictionary = _dictionary;
    }
    _beads = best;
    _dictionary = dictionary;
  }

  Iterable<double> _attempt(double gap, double need) sync* {
    for (var round = 0; round < _rounds; round++) {
      final first = round < 2;
      yield* _match(
        coarse: first && !alike,
        gap: first ? gap : 0.5,
        need: first ? need : 0.05,
      ).map((v) => (round + v / 2) / _rounds);
      if (round + 1 == _rounds) return;
      final pairs = [
        for (final b in _beads)
          if (b.b > b.a && b.d > b.c)
            (
              source: _sourceWords.sublist(_from[b.a].from, _from[b.b - 1].to),
              target: _targetWords.sublist(_to[b.c].from, _to[b.d - 1].to),
            ),
      ];
      yield* _learn([...pairs, ..._helpers]).map((v) => (round + (1 + v) / 2) / _rounds);
    }
  }

  /// How well the words of the matches fit each other, for each word.
  double _weigh() {
    var sum = 0.0;
    for (final b in _beads) {
      if (b.a == b.b || b.c == b.d) continue;
      final expected = <int, double>{};
      for (var i = b.a; i < b.b; i++) {
        _expect(_from[i], expected);
      }
      for (var t = _to[b.c].from; t < _to[b.d - 1].to; t++) {
        sum += _gain(expected, t);
      }
    }
    return sum / _targetWords.length;
  }

  /// How much word [t] of the translation speaks for a match, if [expected] are
  /// the words to be expected there. Rare words say more.
  double _gain(Map<int, double> expected, int t) {
    final w = _targetWords[t], p = expected[w];
    return p == null ? 0 : math.log(1 + p * _targetWords.length / (_count[w] + 1) / 20);
  }

  /// Names and numbers look alike in two languages, once written in the same
  /// letters.
  Map<int, Map<int, double>> _likeNames() {
    final forms = translation.layer('form')!, text = source.layer('text')!;
    final targets = <String, Set<int>>{};
    for (var t = 0; t < translation.tokenCount; t++) {
      final k = likeKey(forms.value(t), translation.info.language);
      if (k != null) (targets[k] ??= {}).add(_targetWords[t]);
    }
    final keys = [
      for (var i = 0; i < text.terms.length; i++)
        targets[likeKey(text.terms[i], source.info.language)],
    ];
    final out = <int, Map<int, double>>{};
    for (var t = 0; t < source.tokenCount; t++) {
      for (final w in keys[text.id(t)] ?? const <int>{}) {
        (out[_sourceWords[t]] ??= {})[w] = 0.3;
      }
    }
    return out;
  }

  Iterable<double> _learn(List<Bitext> pairs) sync* {
    // What is needed is a dictionary: the order of words adds little to it.
    final aligner = WordAligner(pairs, rounds: 1);
    for (final done in aligner.train()) {
      yield done * 0.9;
    }
    final met = <int, Map<int, double>>{}, seen = <int, int>{};
    for (var p = 0; p < pairs.length; p++) {
      for (final w in pairs[p].source) {
        seen[w] = (seen[w] ?? 0) + 1;
      }
      for (final l in aligner.links(p)) {
        final words = met[pairs[p].source[l.source]] ??= {};
        final w = pairs[p].target[l.target];
        words[w] = (words[w] ?? 0) + l.score;
      }
      if (p % 64 == 0) yield 0.9 + 0.1 * p / pairs.length;
    }
    _dictionary = {
      for (final MapEntry(key: w, value: words) in met.entries)
        w: {
          for (final e in words.entries)
            // Words seen together once may have met by chance.
            if (e.value > 0.6) e.key: e.value / (seen[w]! + 2),
        },
    };
  }

  /// Adds whatever the words of [piece] may be rendered by to [out].
  void _expect(_Piece piece, Map<int, double> out) {
    for (var t = piece.from; t < piece.to; t++) {
      for (final words in [_names[_sourceWords[t]], _dictionary[_sourceWords[t]]]) {
        words?.forEach((w, p) => out[w] = math.max(out[w] ?? 0, p));
      }
    }
  }

  int _pieceOf(List<_Piece> pieces, int token, int count) {
    if (token <= 0) return 0;
    if (token >= count) return pieces.length;
    var low = 0, high = pieces.length - 1, found = pieces.length;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (pieces[mid].to > token) {
        found = mid;
        high = mid - 1;
      } else {
        low = mid + 1;
      }
    }
    return found;
  }

  List<({int a, int c})> _resolveAnchors() {
    final cells = <({int a, int c})>[];
    for (final anchor in anchors) {
      final a = _pieceOf(_from, anchor.sourceToken, source.tokenCount);
      final c = _pieceOf(_to, anchor.translationToken, translation.tokenCount);
      // Endpoints are implied by the texts; an anchor inside either text must
      // have a piece on both sides.
      if (a <= 0 || c <= 0 || a >= _from.length || c >= _to.length) continue;
      cells.add((a: a, c: c));
    }
    cells.sort((x, y) => x.a == y.a ? x.c.compareTo(y.c) : x.a.compareTo(y.a));
    final out = <({int a, int c})>[];
    for (final cell in cells) {
      if (out.isEmpty || (cell.a > out.last.a && cell.c > out.last.c)) out.add(cell);
    }
    return out;
  }

  /// Puts the band centre on the fixed anchors, with a straight interpolation
  /// between them. The band can then be narrow without losing a wanted path.
  void _anchorCentres(Int32List centre) {
    final points = <({int a, int c})>[
      (a: 0, c: 0),
      ..._anchorCells,
      (a: _from.length, c: _to.length),
    ];
    for (var k = 0; k + 1 < points.length; k++) {
      final p0 = points[k], p1 = points[k + 1];
      final da = p1.a - p0.a, dc = p1.c - p0.c;
      for (var i = p0.a; i <= p1.a; i++) {
        centre[i] = da == 0 ? p0.c : p0.c + (dc * (i - p0.a) / da).round();
      }
    }
  }

  /// Kinds of matches, and what the rarer ones cost.
  static const _kinds = [
    (1, 1, 0.0), (1, 2, 2.0), (2, 1, 2.0), (1, 3, 4.0), (3, 1, 4.0), (2, 2, 4.0), //
    (1, 4, 6.0), (4, 1, 6.0), (1, 0, 5.0), (0, 1, 5.0),
  ];

  /// The best way through both texts, found within a band around a first guess.
  Iterable<double> _match({required bool coarse, required double gap, required double need}) sync* {
    final n = _from.length, m = _to.length;
    final reach = coarse ? math.min(600, math.max(60, m ~/ 6)) : 80;
    final centre = Int32List(n + 1);
    if (_beads.isEmpty && alike) {
      _guess(centre);
    } else if (_beads.isEmpty) {
      final all = _from.fold(0, (s, p) => s + p.letters), other = Int32List(m + 1);
      for (var j = 0; j < m; j++) {
        other[j + 1] = other[j] + _to[j].letters;
      }
      for (var i = 0, j = 0, at = 0; i <= n; i++) {
        while (j < m && other[j] / other[m] < at / all) {
          j++;
        }
        centre[i] = j;
        if (i < n) at += _from[i].letters;
      }
    } else {
      for (final b in _beads) {
        for (var i = b.a; i <= b.b; i++) {
          centre[i] = b.c;
        }
      }
      centre[n] = m;
    }
    if (_anchorCells.isNotEmpty) _anchorCentres(centre);

    final ratio =
        _to.fold(0, (s, p) => s + p.letters) / math.max(1, _from.fold(0, (s, p) => s + p.letters));
    final width = 2 * reach + 1;
    final like = List.generate(4, (_) => Float32List(width));
    final best = List.generate(n + 1, (_) => Float64List(0));
    final kind = List.generate(n + 1, (_) => Int8List(0));
    int low(int i) => centre[i] - reach;

    for (var i = 0; i <= n; i++) {
      if (i % 16 == 0) yield i / n;
      final row = best[i] = Float64List(width)..fillRange(0, width, double.negativeInfinity);
      final choice = kind[i] = Int8List(width);
      // How well each piece in reach fits the source piece before this place.
      final now = like[i % 4]..fillRange(0, width, 0);
      if (i > 0) {
        final expected = <int, double>{};
        _expect(_from[i - 1], expected);
        for (var x = 0; x < width; x++) {
          final j = low(i) + x;
          if (j < 1 || j > m) continue;
          var sum = 0.0;
          for (var t = _to[j - 1].from; t < _to[j - 1].to; t++) {
            sum += _gain(expected, t);
          }
          now[x] = sum;
        }
      }
      for (var x = 0; x < width; x++) {
        final j = low(i) + x;
        if (j < 0 || j > m) continue;
        if (i == 0 && j == 0) {
          row[x] = 0;
          continue;
        }
        for (var k = 0; k < _kinds.length; k++) {
          final (a, b, usual) = _kinds[k];
          final cost = a > 0 && b > 0 ? usual : gap;
          if (a > i || b > j) continue;
          final y = j - b - low(i - a);
          if (y < 0 || y >= width) continue;
          final before = best[i - a][y];
          if (before == double.negativeInfinity) continue;
          var value = before - cost;
          if (a > 0 && b > 0) {
            var ls = 0, lt = 0;
            for (var q = 1; q <= a; q++) {
              ls += _from[i - q].letters;
            }
            for (var q = 1; q <= b; q++) {
              lt += _to[j - q].letters;
            }
            final mean = (ls * ratio + lt) / 2;
            final z = (lt - ls * ratio) / math.sqrt(8 * mean + 1);
            value += 1.5 - math.min(z * z / 2, 25) - lt * need;
            for (var q = 0; q < a; q++) {
              for (var r = 0; r < b; r++) {
                final at = j - r - low(i - q);
                if (at >= 0 && at < width) value += like[(i - q) % 4][at];
              }
            }
            if (similarity != null) {
              var sum = 0.0;
              for (var q = i - a; q < i; q++) {
                for (var r = j - b; r < j; r++) {
                  sum += _similarityOf(q, r);
                }
              }
              value += similarityWeight * sum / (a * b);
            }
          }
          if (value > row[x]) {
            row[x] = value;
            choice[x] = k;
          }
        }
        final anchor = _anchorAt[i];
        if (anchor != null && anchor == j && row[x] != double.negativeInfinity) {
          // A known pair is worth more than any length or vocabulary evidence.
          row[x] += 1e8;
        }
      }
      if (i >= 4) best[i - 4] = Float64List(0);
    }

    final beads = <({int a, int b, int c, int d})>[];
    for (var i = n, j = m; i > 0 || j > 0;) {
      final x = j - low(i);
      // Outside the band there is nothing but parts one side lacks.
      final (a, b, _) = x >= 0 && x < width && (i > 0 || j > 0)
          ? _kinds[kind[i][x]]
          : (i > 0 ? (1, 0, 0) : (0, 1, 0));
      final (up, back) = (math.min(a, i), math.min(b, j));
      beads.add((a: i - up, b: i, c: j - back, d: j));
      i -= up;
      j -= back;
    }
    _beads = beads.reversed.toList();
  }

  /// Where each piece of the source may stand in the translation, going by the
  /// passages of both and by the place within the passage.
  void _guess(Int32List centre) {
    final first = Int32List(translation.passageCount + 1)
      ..fillRange(0, translation.passageCount + 1, _to.length);
    for (var j = _to.length - 1; j >= 0; j--) {
      first[translation.passageOf(_to[j].from)] = j;
    }
    // Passages without words begin where the next one does.
    for (var p = translation.passageCount - 1; p >= 0; p--) {
      if (first[p] > first[p + 1]) first[p] = first[p + 1];
    }
    var last = 0;
    for (var i = 0; i < _from.length;) {
      final p = source.passageOf(_from[i].from);
      var end = i;
      // Passages that the translation has as one are looked for together.
      final lastPart = partsBeside(source, p, translation)?.last ?? p;
      while (end < _from.length && source.passageOf(_from[end].from) <= lastPart) {
        end++;
      }
      final there = alongside(source, p, translation);
      final from = there.isEmpty ? last : first[there.first];
      final to = there.isEmpty ? last : first[there.last + 1];
      for (var k = i; k < end; k++) {
        centre[k] = from + (to - from) * (k - i) ~/ (end - i);
      }
      last = to;
      i = end;
    }
    centre[_from.length] = _to.length;
  }

  /// The translation, divided like the source, once [run] has come to its end.
  /// Marks in the text keep the places it had before.
  Uint8List build({required String id}) {
    // The passage of the source that each word belongs to.
    final place = Int32List(translation.tokenCount);
    var last = 0;
    for (final b in _beads) {
      if (b.d == b.c) continue;
      final from = _to[b.c].from, to = _to[b.d - 1].to;
      if (b.b == b.a) {
        place.fillRange(from, to, last);
        continue;
      }
      final first = source.passageOf(_from[b.a].from);
      last = source.passageOf(_from[b.b - 1].from);
      first == last ? place.fillRange(from, to, last) : _divide(b.a, b.b, from, to, place);
    }

    final info = translation.info;
    final out = PackBuilder(
      PackInfo(
        id: id,
        title: info.title,
        author: info.author,
        edition: info.edition,
        language: info.language,
        licence: info.licence,
        attribution: info.attribution,
        source: info.source,
        revision: info.revision,
        references: source.info.references,
        numbering: source.info.numbering,
        notes: [
          ...info.notes,
          'A program divided this text like “${source.info.title}”. Places can be off by a sentence.',
        ],
      ),
    );
    final text = translation.layer('text')!, after = translation.layer('after')!;
    for (var p = 0, t = 0; p < translation.passageCount; p++) {
      for (; t < translation.end(p); t++) {
        final begins = t == translation.start(p);
        if (t == 0 || place[t] != place[t - 1]) {
          out.passage(source.refs[place[t]], lead: begins ? translation.lead(p) : '');
        } else if (begins && translation.lead(p).isNotEmpty) {
          out.append(translation.lead(p));
        }
        out.token(
          text.value(t),
          after: t + 1 == translation.end(p) && !after.value(t).contains(RegExp(r'\s'))
              ? '${after.value(t)} '
              : after.value(t),
        );
      }
    }
    for (final name in translation.layerNames) {
      if (const {'text', 'after', 'form', 'word'}.contains(name) || name.endsWith('~')) continue;
      // Links count words from the start of a passage, which has moved.
      if (name.startsWith('link:')) continue;
      final layer = translation.layer(name)!;
      out.layer(name, [for (var t = 0; t < translation.tokenCount; t++) layer.value(t)]);
    }
    out.annotations
      ..addAll(translation.annotations)
      ..addAll([
        for (var p = 0; p < translation.passageCount; p++)
          Annotation('milestone', translation.start(p), translation.start(p), {
            'unit': 'place',
            'n': translation.refs[p],
          }),
      ])
      ..sort((a, b) => a.start.compareTo(b.start));
    return out.build();
  }

  /// Divides the words [from]..[to] of a sentence between the passages it runs
  /// through: where the words change sides, best at a comma.
  void _divide(int a, int b, int from, int to, Int32List place) {
    final after = translation.layer('after')!;
    var score = List.filled(to - from + 1, double.negativeInfinity)..[0] = 0;
    final cuts = <List<int>>[], passages = <int>[];
    final letters = [for (var i = a; i < b; i++) _from[i].letters].fold(0, (x, y) => x + y);
    for (var i = a; i < b;) {
      final passage = source.passageOf(_from[i].from), expected = <int, double>{};
      var size = 0;
      for (; i < b && source.passageOf(_from[i].from) == passage; i++) {
        size += _from[i].letters;
        _expect(_from[i], expected);
      }
      final wanted = size / letters * (to - from);
      final gain = [for (var t = from; t < to; t++) _gain(expected, t)];
      final next = List.filled(score.length, double.negativeInfinity),
          cut = List.filled(score.length, 0);
      for (var x = 0; x < score.length; x++) {
        if (score[x] == double.negativeInfinity) continue;
        var sum = score[x];
        for (var y = x; y < score.length; y++) {
          if (y > x) sum += gain[y - 1];
          final off = (y - x - wanted) / math.sqrt(wanted + 1);
          final pause =
              y == score.length - 1 || y > 0 && after.value(from + y - 1).trim().isNotEmpty;
          final value = sum - off * off / 2 + (pause ? 2 : 0);
          if (value > next[y]) {
            next[y] = value;
            cut[y] = x;
          }
        }
      }
      score = next;
      cuts.add(cut);
      passages.add(passage);
    }
    for (var k = passages.length - 1, end = to - from; k >= 0; k--) {
      final start = cuts[k][end];
      place.fillRange(from + start, from + end, passages[k]);
      end = start;
    }
  }
}
