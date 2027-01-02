import 'dart:math' as math;
import 'dart:typed_data';

import 'align.dart';
import 'align_texts.dart';
import 'facing_columns.dart' show sameVolume;
import 'line_groups.dart';
import 'numbering.dart';
import 'pack.dart';
import 'transliterate.dart';
import 'unicode.dart';
import 'vetera_sections.dart';
import 'source_recensions.dart';
import 'word_numbers.dart';

/// Whether the passages of the two texts correspond, so that they can stand
/// side by side. One may hold only a part of the other, such as one gospel. If
/// not, a [TextMatcher] can divide the translation anew.
bool dividedAlike(Pack a, Pack b) {
  if (isSourceRecensionPair(a.info, b.info)) {
    for (var p = 0; p < a.passageCount; p++) {
      if (sourceRecensionAt(a, p, b) != null) return true;
    }
    return false;
  }
  if (isVeteraSectionPair(a.info, b.info)) {
    // Even a short excerpt may stand alongside its original. Only the exact
    // intersection is shown, regardless of section lengths or order.
    if (!sharesVeteraSections(a.info, b.info)) return false;
    for (var p = 0; p < a.passageCount; p++) {
      if (veteraSectionAt(a, p, b) != null) return true;
    }
    return false;
  }
  // Each volume of Migne numbers its paragraphs for itself. Only the columns say what belongs together there, as
  // [FacingColumns] has it.
  if (sameVolume(a.info.id).contains(b.info.id) || sameVolume(b.info.id).contains(a.info.id)) {
    return false;
  }

  bool fits(Pack one, Pack other) {
    var found = 0, here = 0, there = 0;
    final counted = <int>{};
    for (var p = 0; p < one.passageCount; p++) {
      final same = besideByNumber(one, p, other);
      if (same.isEmpty) continue;
      found++;
      here += one.end(p) - one.start(p);
      for (final q in same) {
        // Several can belong to one.
        if (counted.add(q)) there += other.end(q) - other.start(q);
      }
    }
    // Chapter 3 is not section 3: the same numbers may stand for more text.
    return found * 2 >= one.passageCount && there * 3 > here && here * 3 > there;
  }

  final groups = LineGroups.of(a, b);
  if (groups != null) {
    if (groups.ofLines) return true;
    var here = 0, there = 0;
    for (final g in groups.all) {
      here += g.to - g.from;
      there += g.otherTo - g.otherFrom;
    }
    if (here > a.tokenCount * 0.7 && there > b.tokenCount * 0.7) return true;
  }
  return fits(a, b) || fits(b, a);
}

/// What names and numbers have in common in two languages, once written in the
/// same letters: `Φίλιππος` and `Philip` give `filip`. Null for short words.
String? likeKey(String word, String language) {
  if (word.isNotEmpty) {
    var allDigits = true;
    for (var i = 0; i < word.length; i++) {
      final c = word.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) {
        allDigits = false;
        break;
      }
    }
    if (allDigits) return word;
  }
  final latin = <int>[];
  for (final r in decompose((transliterate(word, language) ?? word).toLowerCase())) {
    if (r >= 0x61 && r <= 0x7A) latin.add(r);
  }
  final len = latin.length;
  if (len < 5) return null;
  final out = Uint8List(5);
  var outLen = 0;
  for (var i = 0; i < len && outLen < 5;) {
    final c = latin[i];
    if (i + 1 < len && latin[i + 1] == 0x68) {
      if (c == 0x70) {
        out[outLen++] = 0x66; // ph -> f
        i += 2;
        continue;
      }
      if (c == 0x74) {
        out[outLen++] = 0x74; // th -> t
        i += 2;
        continue;
      }
      if (c == 0x63) {
        out[outLen++] = 0x6B; // ch -> k
        i += 2;
        continue;
      }
    }
    out[outLen++] = switch (c) {
      0x63 || 0x71 => 0x6B, // c, q -> k
      0x6A || 0x79 => 0x69, // j, y -> i
      0x77 || 0x76 => 0x75, // w, v -> u
      _ => c,
    };
    i++;
  }
  return String.fromCharCodes(out, 0, outLen);
}

/// A sentence, or part of one, as token positions, and how many letters it has.
typedef _Piece = ({int from, int to, int letters});

/// Region of source and target tokens, end-exclusive.
typedef SemanticRegion = ({int from, int to, int start, int end});

/// Exact all-candidate evidence. A budget failure yields no regions, not
/// partial or locally approximated confidence.
typedef GlobalSemanticEvidence = ({
  List<SemanticRegion> supported,
  List<SemanticRegion> anchors,
  int comparisons,
  int requiredComparisons,
  bool budgetExceeded,
});

class _SemanticEvidence {
  double inside = -1, outside = -1, first = -1, second = -1;
  int index = -1, count = 0, alternatives = 0;
  bool valid = true;

  void add(int j, double score, bool sameBead) {
    if (!score.isFinite) {
      valid = false;
      return;
    }
    count++;
    if (sameBead) {
      inside = math.max(inside, score);
    } else {
      outside = math.max(outside, score);
      alternatives++;
    }
    if (score > first) {
      second = first;
      first = score;
      index = j;
    } else if (score > second) {
      second = score;
    }
  }

  bool get supportsBead => valid && alternatives > 0 && inside >= .18 && inside - outside >= .08;
  int? get best =>
      valid && count >= 2 && index >= 0 && first >= .18 && first - second >= .08 ? index : null;
}

/// How far the result of a [TextMatcher] can be relied on: places can be off by a
/// sentence, or by some, or the texts may not belong together at all.
enum MatchTrust { reliable, approximate, doubtful }

/// The beginning of the note in a text about places where the sentences may not
/// belong to the passages that a [TextMatcher] put them in.
const matchDoubt = 'The program was not sure of its division here: ';

/// A word of the source and one of the translation that stand at the same
/// place. [weight] tells how much that counts: 0 only shows where to look.
typedef Anchor = ({int source, int translation, double weight});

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
    this.similarity,
    this.anchors = const [],
  }) : _from = _pieces(source, atPassages: true),
       _to = _pieces(translation, atPassages: false) {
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

  /// How much a sentence of the source, by its place in [sourcePieces], and one
  /// of the translation, by its place in [translationPieces], mean the same, as
  /// a model sees them: 0 if no more than any two sentences of these texts, 1 at
  /// most. It is asked very often. To be set before [run].
  double Function(int source, int translation)? similarity;

  /// Places that are known, in the order of the texts.
  List<Anchor> anchors;

  /// The sentences, or parts of long ones, that are matched.
  late final List<String> sourcePieces = _texts(source, _from);
  late final List<String> translationPieces = _texts(translation, _to);

  static List<String> _texts(Pack pack, List<_Piece> pieces) {
    final text = pack.layer('text')!, after = pack.layer('after')!;
    return [
      for (final p in pieces)
        [for (var t = p.from; t < p.to; t++) '${text.value(t)}${after.value(t)}'].join().trim(),
    ];
  }

  final List<_Piece> _from, _to;
  final _sourceNumbers = <String, int>{}, _targetNumbers = <String, int>{};
  late final List<int> _sourceWords, _targetWords;
  late final Int32List _count;
  late final _positions = _targetPositions();
  final _helpers = <Bitext>[];

  /// For words of the source, words that render them, and how much meeting them
  /// speaks for a match.
  Map<int, Map<int, double>> _dictionary = {};
  late final _names = _likeNames();

  /// The line on which the places of both texts correspond, counted in letters:
  /// `y = shift + slope * x`. Null for the way from corner to corner.
  ({double slope, double shift})? _line;

  /// The pieces that belong together: ranges of [_from] and [_to].
  List<({int a, int b, int c, int d})> _beads = [];

  /// How much of the translation found its place, from 0 to 1.
  double get matched {
    final done = _beads.where((b) => b.b > b.a).fold(0, (n, b) => n + b.d - b.c);
    return _to.isEmpty ? 0 : done / _to.length;
  }

  /// How much of the source found its translation, from 0 to 1.
  double get covered {
    final done = _beads.where((b) => b.d > b.c).fold(0, (n, b) => n + b.b - b.a);
    return _from.isEmpty ? 0 : done / _from.length;
  }

  /// The sentences that belong together, as ranges of tokens.
  Iterable<({int from, int to, int start, int end})> get sentences => [
    for (final b in _beads)
      if (b.b > b.a && b.d > b.c)
        (from: _from[b.a].from, to: _from[b.b - 1].to, start: _to[b.c].from, end: _to[b.d - 1].to),
  ];

  /// Model-supported spans for navigation. Each constituent piece must prefer
  /// its proposed counterpart to nearby alternatives in both directions.
  /// This is a conservative model agreement check, not independent gold or a
  /// probability of translation equivalence. Tiny pieces abstain.
  Iterable<({int from, int to, int start, int end})> get semanticMatches =>
      semanticMatchesWithAlternatives(radius: 4);

  /// Diagnostic variant: compare with all other pieces when [radius] is null,
  /// or with that many neighbouring pieces on each side. The default reader
  /// keeps its original four-piece neighbourhood. This changes neither the
  /// navigation beads nor the fixed score/margin requirements.
  Iterable<({int from, int to, int start, int end})> semanticMatchesWithAlternatives({
    required int? radius,
  }) sync* {
    if (radius != null && radius < 0) throw ArgumentError.value(radius, 'radius');
    final compare = similarity;
    if (compare == null) return;
    bool supported(int i, int from, int to, bool reverse) {
      final own = reverse ? _to : _from, other = reverse ? _from : _to;
      if (own[i].letters < 20) return false;
      double sim(int j) => reverse ? compare(j, i) : compare(i, j);
      var best = -1.0, alternative = -1.0;
      var alternatives = 0;
      final lower = radius == null ? 0 : math.max(0, from - radius);
      final upper = radius == null ? other.length : math.min(other.length, to + radius);
      for (var j = lower; j < upper; j++) {
        if (other[j].letters < 20) continue;
        final score = sim(j);
        if (!score.isFinite) return false;
        if (j >= from && j < to) {
          best = math.max(best, score);
        } else {
          alternatives++;
          alternative = math.max(alternative, score);
        }
      }
      return alternatives > 0 && best >= .18 && best - alternative >= .08;
    }

    for (final b in _beads) {
      if (b.a == b.b || b.c == b.d) continue;
      if ([for (var i = b.a; i < b.b; i++) supported(i, b.c, b.d, false)].contains(false) ||
          [for (var j = b.c; j < b.d; j++) supported(j, b.a, b.b, true)].contains(false)) {
        continue;
      }
      yield (
        from: _from[b.a].from,
        to: _from[b.b - 1].to,
        start: _to[b.c].from,
        end: _to[b.d - 1].to,
      );
    }
  }

  /// Diagnostic high-confidence subset of the existing navigation beads.
  /// Keep whole globally supported beads, and recover globally unique mutual
  /// one-to-one pieces inside the remaining beads. Crossed anchors abstain;
  /// unmatched pieces are never assigned a fallback destination.
  Iterable<SemanticRegion> get semanticGlobalAnchors sync* {
    yield* globalSemanticEvidence().anchors;
  }

  /// Compute whole-bead and reciprocal-anchor evidence in one exact pass.
  /// Each eligible cross-side pair with at least one matched piece is scored
  /// once. Unmatched pieces still compete; unmatched/unmatched pairs cannot
  /// affect any proposed region. O(n*m) worst-case work and O(n+m) storage.
  /// [maxComparisons] is an optional strict budget: exceed it and abstain
  /// before calling the similarity function. Navigation remains unchanged.
  GlobalSemanticEvidence globalSemanticEvidence({int? maxComparisons}) {
    if (maxComparisons != null && maxComparisons < 0) {
      throw ArgumentError.value(maxComparisons, 'maxComparisons');
    }
    final compare = similarity;
    final supported = <SemanticRegion>[], anchors = <SemanticRegion>[];
    if (compare == null) {
      return (
        supported: supported,
        anchors: anchors,
        comparisons: 0,
        requiredComparisons: 0,
        budgetExceeded: false,
      );
    }
    final fromBead = Int32List(_from.length)..fillRange(0, _from.length, -1);
    final toBead = Int32List(_to.length)..fillRange(0, _to.length, -1);
    for (final (k, b) in _beads.indexed) {
      if (b.a == b.b || b.c == b.d) continue;
      fromBead.fillRange(b.a, b.b, k);
      toBead.fillRange(b.c, b.d, k);
    }
    final from = [
      for (var i = 0; i < _from.length; i++)
        if (_from[i].letters >= 20) i,
    ];
    final to = [
      for (var j = 0; j < _to.length; j++)
        if (_to[j].letters >= 20) j,
    ];
    final activeFrom = from.where((i) => fromBead[i] >= 0).length;
    final activeTo = to.where((j) => toBead[j] >= 0).toList();
    final required = activeFrom * to.length + (from.length - activeFrom) * activeTo.length;
    if (maxComparisons != null && required > maxComparisons) {
      return (
        supported: supported,
        anchors: anchors,
        comparisons: 0,
        requiredComparisons: required,
        budgetExceeded: true,
      );
    }
    final rows = List.generate(_from.length, (_) => _SemanticEvidence());
    final cols = List.generate(_to.length, (_) => _SemanticEvidence());
    var comparisons = 0;
    for (final i in from) {
      final assigned = fromBead[i] >= 0;
      for (final j in assigned ? to : activeTo) {
        final same = assigned && fromBead[i] == toBead[j];
        final score = compare(i, j);
        comparisons++;
        if (assigned) rows[i].add(j, score, same);
        if (toBead[j] >= 0) cols[j].add(i, score, same);
      }
    }
    bool whole(int a, int b, List<_Piece> pieces, List<_SemanticEvidence> evidence) {
      for (var i = a; i < b; i++) {
        if (pieces[i].letters < 20 || !evidence[i].supportsBead) return false;
      }
      return true;
    }

    for (final b in _beads) {
      if (b.a == b.b || b.c == b.d) continue;
      final span = (
        from: _from[b.a].from,
        to: _from[b.b - 1].to,
        start: _to[b.c].from,
        end: _to[b.d - 1].to,
      );
      if (whole(b.a, b.b, _from, rows) && whole(b.c, b.d, _to, cols)) {
        supported.add(span);
        anchors.add(span);
        continue;
      }
      final pairs = <(int, int)>[];
      for (var i = b.a; i < b.b; i++) {
        final j = rows[i].best;
        if (j != null && j >= b.c && j < b.d && cols[j].best == i) pairs.add((i, j));
      }
      // A pair crosses if any earlier target is >= it or any later target is
      // <= it. Prefix maxima and suffix minima replace the old pairwise scan.
      final suffix = Int32List(pairs.length);
      var minAfter = _to.length;
      for (var k = pairs.length - 1; k >= 0; k--) {
        suffix[k] = minAfter;
        minAfter = math.min(minAfter, pairs[k].$2);
      }
      var maxBefore = -1;
      for (final (k, (i, j)) in pairs.indexed) {
        if (maxBefore < j && j < suffix[k]) {
          anchors.add((from: _from[i].from, to: _from[i].to, start: _to[j].from, end: _to[j].to));
        }
        maxBefore = math.max(maxBefore, j);
      }
    }
    return (
      supported: supported,
      anchors: anchors,
      comparisons: comparisons,
      requiredComparisons: required,
      budgetExceeded: false,
    );
  }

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

  /// Whether the words bear the result out, see [proof]. In trials with works of
  /// Plato whose sections were hidden, it was 0.80 to 0.93 if nine words of ten
  /// came back into the right one, 0.65 to 0.80 with a freer translation (eight
  /// words of ten, the others mostly one section off), and 0.42 to 0.60 with
  /// another work. A part of the text that fits badly makes the whole doubtful.
  MatchTrust get trust => _proof < _fair || doubtful.isNotEmpty
      ? MatchTrust.doubtful
      : _proof < 0.75
      ? MatchTrust.approximate
      : MatchTrust.reliable;

  static const _fair = 0.65;

  bool get reliable => trust == MatchTrust.reliable;

  /// Stretches of the source, as ranges of tokens, whose words do not bear the
  /// result out although others may.
  List<({int from, int to})> doubtful = const [];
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
    if (!alike) _line = _locate();
    _fixed = {
      for (final a in anchors)
        if (a.weight > 0) (_piece(_from, a.source), _piece(_to, a.translation)): a.weight,
    };
    var best = _beads, dictionary = start;
    Iterable<double> attempt(double gap, double need) sync* {
      _beads = [];
      yield* _attempt(gap, need);
      final evidence = _weigh();
      if (evidence <= _evidence && !alike) return;
      _evidence = evidence;
      best = _beads;
      dictionary = _dictionary;
    }

    for (final (i, (gap, need)) in [(5.0, 0.0), if (!alike) (0.2, 0.08)].indexed) {
      _dictionary = start;
      yield* attempt(gap, need).map((v) => (prepare + i + v) / total);
    }
    _beads = best;
    if (!alike && covered < 0.8) {
      // With the words learnt from the part that was found, the rest may be too.
      _dictionary = dictionary;
      _line = _locate();
      yield* attempt(5, 0).map((_) => 1);
    }
    _beads = best;
    if (!alike) _proof = _prove(start);
    _dictionary = dictionary;
  }

  /// The pairs of pieces that the [anchors] name.
  Map<(int, int), double> _fixed = const {};

  /// The piece that has the word [token].
  static int _piece(List<_Piece> pieces, int token) {
    var low = 0, high = pieces.length - 1;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      pieces[middle].to <= token ? low = middle + 1 : high = middle;
    }
    return low;
  }

  /// How often a sentence fits its counterpart better than one nearby, going by
  /// words learnt from other sentences and names: 0.5 if it
  /// is chance, 1 at most.
  double get proof => _proof;
  var _proof = 0.0;

  static const _stretch = 25;

  /// Learns the words from every other pair of sentences, and tries them on the
  /// rest. Words learnt from the same sentences would always fit.
  double _prove(Map<int, Map<int, double>> known) {
    final pairs = [
      for (final b in _beads)
        if (b.b > b.a && b.d > b.c) b,
    ];
    final learnt = [
      for (var i = 0; i < pairs.length; i += 2)
        (
          source: _sourceWords.sublist(_from[pairs[i].a].from, _from[pairs[i].b - 1].to),
          target: _targetWords.sublist(_to[pairs[i].c].from, _to[pairs[i].d - 1].to),
        ),
    ];
    if (learnt.length < 4) return 0;
    _dictionary = known;
    _learn([...learnt, ..._helpers]).forEach((_) {});
    var won = 0.0, tried = 0;
    final parts = <({int from, int to, double won, int tried})>[];
    var begin = 0, wonBefore = 0.0, triedBefore = 0;
    for (var i = 1; i < pairs.length; i += 2) {
      final own = pairs[i], expected = <int, double>{};
      for (var q = own.a; q < own.b; q++) {
        _expect(_from[q], expected);
      }
      double fit(({int a, int b, int c, int d}) other) {
        var sum = 0.0, words = 0;
        for (var t = _to[other.c].from; t < _to[other.d - 1].to; t++, words++) {
          sum += _gain(expected, t);
        }
        return sum / words;
      }

      final value = fit(own);
      for (final step in const [-14, -10, -6, 6, 10, 14]) {
        if (i + step < 0 || i + step >= pairs.length) continue;
        final other = fit(pairs[i + step]);
        won += value > other ? 1 : (value == other ? 0.5 : 0);
        tried++;
      }
      if (i - begin >= 2 * _stretch || i + 2 >= pairs.length) {
        parts.add((
          from: _from[pairs[begin].a].from,
          to: _from[own.b - 1].to,
          won: won - wonBefore,
          tried: tried - triedBefore,
        ));
        (begin, wonBefore, triedBefore) = (math.min(i + 1, pairs.length - 1), won, tried);
      }
    }
    doubtful = [
      for (final p in parts)
        // A short rest at the end tells too little.
        if (p.tried >= 3 * _stretch && p.won < 0.6 * p.tried) (from: p.from, to: p.to),
    ];
    return tried == 0 ? 0 : won / tried;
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
    return p == null ? 0 : _wordGain(w, p);
  }

  double _wordGain(int word, double weight) =>
      math.log(1 + weight * _targetWords.length / (_count[word] + 1) / 20);

  /// Target pieces for each word, in order, repeating for each occurrence.
  /// Use one packed array so scoring a band visits only words with evidence.
  (Int32List, Int32List) _targetPositions() {
    final starts = Int32List(_count.length + 1);
    for (var w = 0; w < _count.length; w++) {
      starts[w + 1] = starts[w] + _count[w];
    }
    final positions = Int32List(starts.last);
    final used = Int32List.fromList(starts);
    for (var j = 0; j < _to.length; j++) {
      for (var t = _to[j].from; t < _to[j].to; t++) {
        positions[used[_targetWords[t]]++] = j + 1;
      }
    }
    return (starts, positions);
  }

  void _wordEvidence(_Piece source, int first, int width, Float64List scores) {
    final expected = <int, double>{};
    _expect(source, expected);
    final (starts, positions) = _positions;
    for (final MapEntry(key: word, value: weight) in expected.entries) {
      final end = starts[word + 1];
      var low = starts[word], high = end;
      while (low < high) {
        final mid = (low + high) ~/ 2;
        if (positions[mid] < first) {
          low = mid + 1;
        } else {
          high = mid;
        }
      }
      final gain = _wordGain(word, weight);
      for (var at = low; at < end; at++) {
        final index = positions[at] - first;
        if (index >= width) break;
        scores[index] += gain;
      }
    }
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

  /// Kinds of matches, and what the rarer ones cost.
  static const _kinds = [
    (1, 1, 0.0),
    (1, 2, 2.0),
    (2, 1, 2.0),
    (1, 3, 4.0),
    (3, 1, 4.0),
    (2, 2, 4.0), //
    (1, 4, 6.0), (4, 1, 6.0), (1, 0, 5.0), (0, 1, 5.0),
  ];

  /// The best way through both texts, found within a band around a first guess.
  Iterable<double> _match({required bool coarse, required double gap, required double need}) sync* {
    final n = _from.length, m = _to.length;
    final reach = coarse ? math.min(600, math.max(60, m ~/ 6)) : 80;
    final centre = Int32List(n + 1);
    final here = _letters(_from), there = _letters(_to);
    var ratio = there[m] / math.max(1, here[n]);
    // Where nothing else is known yet, matches stay near the places that are.
    final pull = _beads.isEmpty && anchors.isNotEmpty ? 0.1 : 0.0;
    if (_beads.isEmpty && alike) {
      _guess(centre);
    } else if (_beads.isEmpty) {
      final line = _line ?? (slope: ratio, shift: 0.0);
      ratio = line.slope;
      final known = [
        for (final a in anchors)
          (x: here[_piece(_from, a.source)], y: there[_piece(_to, a.translation)]),
      ];
      for (var i = 0, j = 0, next = 0; i <= n; i++) {
        while (next < known.length && known[next].x <= here[i]) {
          next++;
        }
        final before = next > 0 ? known[next - 1] : null;
        final after = next < known.length ? known[next] : null;
        final wanted = switch ((before, after)) {
          (null, null) => line.shift + line.slope * here[i],
          (final b?, null) => b.y + line.slope * (here[i] - b.x),
          (null, final a?) => a.y - line.slope * (a.x - here[i]),
          (final b?, final a?) => b.y + (a.y - b.y) * (here[i] - b.x) / (a.x - b.x),
        };
        while (j < m && there[j] < wanted) {
          j++;
        }
        centre[i] = j;
      }
    } else {
      var ls = 0, lt = 0, last = 0;
      for (final b in _beads) {
        for (var i = b.a; i <= b.b; i++) {
          centre[i] = b.c;
        }
        if (b.a == b.b || b.c == b.d) continue;
        ls += here[b.b] - here[b.a];
        lt += there[b.d] - there[b.c];
        last = b.d;
      }
      if (ls > 0) ratio = lt / ls;
      centre[n] = last;
    }
    // Which pieces are in reach of each place. Where the text goes on far from there, such as after a
    // long passage of its own, the reach goes that far: else no way would lead across.
    final widths = Int32List(n + 1);
    int low(int i) => centre[i] - reach;
    for (var i = 0; i <= n; i++) {
      final last = math.max(centre[math.max(i - 1, 0)], centre[math.min(i + 1, n)]);
      widths[i] = math.max(centre[i] + reach, last) - low(i) + 1;
    }
    final widest = widths.reduce(math.max);
    final like = List.generate(4, (_) => Float32List(widest));
    final close = List.generate(4, (_) => Float32List(widest));
    final wordScores = Float64List(widest);
    final best = List.generate(n + 1, (_) => Float64List(0));
    final kind = List.generate(n + 1, (_) => Int8List(0));
    var highest = double.negativeInfinity, lastI = n, lastJ = m;

    for (var i = 0; i <= n; i++) {
      if (i % 16 == 0) yield i / n;
      final width = widths[i];
      final row = best[i] = Float64List(width)..fillRange(0, width, double.negativeInfinity);
      final choice = kind[i] = Int8List(width);
      // How well each piece in reach fits the source piece before this place.
      final now = like[i % 4]..fillRange(0, width, 0);
      if (i > 0) {
        wordScores.fillRange(0, width, 0);
        _wordEvidence(_from[i - 1], low(i), width, wordScores);
        for (var x = 0; x < width; x++) {
          final j = low(i) + x;
          if (j < 1 || j > m) continue;
          now[x] = wordScores[x] + (_fixed[(i - 1, j - 1)] ?? 0);
        }
        if (similarity case final similarity?) {
          final means = close[i % 4]..fillRange(0, width, 0);
          for (var x = 0; x < width; x++) {
            final j = low(i) + x;
            if (j < 1 || j > m) continue;
            // Of a few words a model cannot tell much.
            final sure = math.min(1, math.min(_from[i - 1].letters, _to[j - 1].letters) / 40);
            means[x] = _meaning * sure * (similarity(i - 1, j - 1) - _alikeByChance);
          }
        }
      }
      for (var x = 0; x < width; x++) {
        final j = low(i) + x;
        if (j < 0 || j > m) continue;
        if (i == 0 || j == 0) {
          row[x] = -_outside(i + j, gap);
          continue;
        }
        for (var k = 0; k < _kinds.length; k++) {
          final (a, b, usual) = _kinds[k];
          final cost = a > 0 && b > 0 ? usual : gap;
          if (a > i || b > j) continue;
          final y = j - b - low(i - a);
          if (y < 0 || y >= widths[i - a]) continue;
          final before = best[i - a][y];
          if (before == double.negativeInfinity) continue;
          var value = before - cost;
          if (a > 0 && b > 0) {
            final ls = here[i] - here[i - a], lt = there[j] - there[j - b];
            final mean = (ls * ratio + lt) / 2;
            final z = (lt - ls * ratio) / math.sqrt(8 * mean + 1);
            value += 1.5 - math.min(z * z / 2, 25) - lt * need - pull * (j - centre[i]).abs();
            for (var q = 0; q < a; q++) {
              for (var r = 0; r < b; r++) {
                final at = j - r - low(i - q);
                if (at >= 0 && at < widths[i - q]) value += like[(i - q) % 4][at];
              }
            }
            if (similarity != null) {
              double at(int q, int r) {
                final at = j - r - low(i - q);
                return at >= 0 && at < widths[i - q]
                    ? close[(i - q) % 4][at]
                    : -_meaning * _alikeByChance;
              }

              // Every sentence needs one that means the same.
              var sum = 0.0;
              for (var q = 0; q < a; q++) {
                var most = at(q, 0);
                for (var r = 1; r < b; r++) {
                  most = math.max(most, at(q, r));
                }
                sum += most;
              }
              for (var r = 0; r < b; r++) {
                var most = at(0, r);
                for (var q = 1; q < a; q++) {
                  most = math.max(most, at(q, r));
                }
                sum += most;
              }
              value += sum / 2;
            }
          }
          if (value > row[x]) {
            row[x] = value;
            choice[x] = k;
          }
        }
      }
      if (i >= 4) best[i - 4] = Float64List(0);
      void end(int j) {
        final x = j - low(i);
        if (x < 0 || x >= width) return;
        final value = row[x] - _outside(n - i + m - j, gap);
        if (value > highest) (highest, lastI, lastJ) = (value, i, j);
      }

      if (i < n) {
        end(m);
      } else {
        for (var j = 0; j <= m; j++) {
          end(j);
        }
      }
    }

    // The inferred band might not connect the two edges. No finite path is
    // evidence for gaps, and there is no valid traceback cell in that case.
    if (!highest.isFinite) {
      _beads = [];
      return;
    }
    final beads = <({int a, int b, int c, int d})>[];
    for (var j = m; j > lastJ; j--) {
      beads.add((a: lastI, b: lastI, c: j - 1, d: j));
    }
    for (var i = n; i > lastI; i--) {
      beads.add((a: i - 1, b: i, c: lastJ, d: lastJ));
    }
    for (var i = lastI, j = lastJ; i > 0 || j > 0;) {
      final (a, b, _) = i > 0 && j > 0
          ? _kinds[kind[i][j - low(i)]]
          : (i > 0 ? (1, 0, 0) : (0, 1, 0));
      final (up, back) = (math.min(a, i), math.min(b, j));
      beads.add((a: i - up, b: i, c: j - back, d: j));
      i -= up;
      j -= back;
    }
    _beads = beads.reversed.toList();
  }

  /// How much the [similarity] counts, and what is still chance.
  static const _meaning = 40.0, _alikeByChance = 0.1;

  /// What it costs that so many pieces at the beginning or end have no
  /// counterpart. One text may be only a part of the other, or have a preface.
  static double _outside(int pieces, double gap) => math.min(pieces * gap, 10);

  /// How many letters stand before each piece, and at the end.
  static Int32List _letters(List<_Piece> pieces) {
    final out = Int32List(pieces.length + 1);
    for (final (i, p) in pieces.indexed) {
      out[i + 1] = out[i] + p.letters;
    }
    return out;
  }

  /// Finds out whether one text is only a part of the other, such as a dialogue
  /// in a volume of several, by where names and known words meet: the straight
  /// line through both texts on which they do so most.
  ({double slope, double shift})? _locate() {
    const most = 300;
    final here = _letters(_from), there = _letters(_to);
    final (x, y) = (here.last, there.last);
    final across = math.min(most, x ~/ 600 + 1), up = math.min(most, y ~/ 600 + 1);
    if (across < 4 || up < 4) return null;
    int column(int i) => (here[i] + here[i + 1]) ~/ 2 * across ~/ x;
    int row(int j) => (there[j] + there[j + 1]) ~/ 2 * up ~/ y;

    // Where each word of the translation stands, and how often.
    final places = <int, Map<int, int>>{};
    for (var j = 0; j < _to.length; j++) {
      for (var t = _to[j].from; t < _to[j].to; t++) {
        (places[_targetWords[t]] ??= {}).update(row(j), (n) => n + 1, ifAbsent: () => 1);
      }
    }
    var met = List.generate(across, (_) => Float64List(up));
    for (var i = 0; i < _from.length;) {
      final expected = <int, double>{}, at = column(i);
      for (; i < _from.length && column(i) == at; i++) {
        _expect(_from[i], expected);
      }
      expected.forEach((w, p) {
        final gain = math.log(1 + p * _targetWords.length / (_count[w] + 1) / 20);
        // The same name ten times in a row says little more than once.
        places[w]?.forEach((b, n) => met[at][b] += gain * math.sqrt(n));
      });
    }
    // Some parts have more names than others: what counts is meeting more than
    // is usual there.
    void compare(double Function(double found, double usual) more) {
      final rows = Float64List(up), columns = Float64List(across);
      var all = 0.0;
      for (var a = 0; a < across; a++) {
        for (var b = 0; b < up; b++) {
          rows[b] += met[a][b];
          columns[a] += met[a][b];
          all += met[a][b];
        }
      }
      if (all == 0) return;
      for (var a = 0; a < across; a++) {
        for (var b = 0; b < up; b++) {
          met[a][b] = more(met[a][b], columns[a] * rows[b] / all);
        }
      }
    }

    compare((found, usual) => (found - usual) / math.sqrt(usual + 1));
    if (similarity case final similarity?) {
      final words = met;
      met = _meetings(similarity, across, up, column, row);
      compare((found, usual) => found - usual);
      var sum = 0.0;
      for (final c in met) {
        sum += c.fold(0.0, (s, v) => s + v * v);
      }
      final usual = math.sqrt(sum / across / up);
      for (var a = 0; a < across; a++) {
        for (var b = 0; b < up; b++) {
          met[a][b] = words[a][b] + (usual == 0 ? 0 : met[a][b] / usual);
        }
      }
    }

    double along(double slope, double shift) {
      var sum = 0.0, n = 0;
      for (var a = 0; a < across; a++) {
        final at = (shift + slope * (a + 0.5) * x / across) * up / y - 0.5;
        final b = at.floor();
        if (b < 0 || b + 1 >= up) continue;
        sum += met[a][b] * (b + 1 - at) + met[a][b + 1] * (at - b);
        n++;
      }
      // A few places may meet by chance.
      return n * 4 < math.min(across, up) || n < 4 ? 0 : sum / math.sqrt(n);
    }

    final whole = along(y / x, 0);
    var best = whole, slope = y / x, shift = 0.0;
    for (var s = 0.6; s < 2.5; s *= 1.04) {
      for (var d = -s * x; d < y; d += y / up / 2) {
        final value = along(s, d);
        if (value > best) (best, slope, shift) = (value, s, d);
      }
    }
    return best > whole * 1.2 + 1 ? (slope: slope, shift: shift) : null;
  }

  /// How much the parts of both texts mean the same, going by some of their
  /// sentences.
  List<Float64List> _meetings(
    double Function(int, int) similarity,
    int across,
    int up,
    int Function(int) column,
    int Function(int) row,
  ) {
    const most = 1500;
    final out = List.generate(across, (_) => Float64List(up));
    final each = (_from.length / most).ceil(), every = (_to.length / most).ceil();
    for (var i = 0; i < _from.length; i += each) {
      if (_from[i].letters < 20) continue;
      final c = out[column(i)];
      for (var j = 0; j < _to.length; j += every) {
        if (_to[j].letters >= 20) c[row(j)] += math.max(0, similarity(i, j) - _alikeByChance);
      }
    }
    return out;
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
      var from = there.isEmpty ? last : first[there.first];
      var to = there.isEmpty ? last : first[there.last + 1];
      // A long paragraph may say itself where its groups of lines begin.
      if (LineGroups.of(source, translation) case final groups? when there.isNotEmpty) {
        final beside = groups.within(source.start(p), source.end(p));
        from = math.max(from, _pieceAt(beside.first.otherFrom));
        to = math.max(from, math.min(to, _pieceAt(beside.last.otherTo)));
      }
      for (var k = i; k < end; k++) {
        centre[k] = from + (to - from) * (k - i) ~/ (end - i);
      }
      last = to;
      i = end;
    }
    centre[_from.length] = _to.length;
  }

  /// The first piece of the translation from the word [token] on.
  int _pieceAt(int token) {
    var low = 0, high = _to.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      _to[middle].from < token ? low = middle + 1 : high = middle;
    }
    return low;
  }

  /// The words of the translation that render the source, once [run] has come to
  /// its end. A volume may have much more before and after them, and an edition a
  /// preface. Less than that is not left out.
  ({int from, int to}) get part {
    final found = _beads.where((b) => b.b > b.a && b.d > b.c);
    if (found.isEmpty) return (from: 0, to: translation.tokenCount);
    // The first sentences often find no partner, being short, or among headings.
    // So as much stays before the first pair as the source has there, and after
    // the last one.
    final here = _letters(_from), there = _letters(_to);
    var ls = 0, lt = 0;
    for (final b in found) {
      ls += here[b.b] - here[b.a];
      lt += there[b.d] - there[b.c];
    }
    final ratio = lt / math.max(1, ls);
    var first = found.first.c, last = found.last.d;
    var lack = here[found.first.b] * ratio - (there[found.first.d] - there[first]);
    while (first > 0 && lack > _to[first - 1].letters / 2) {
      lack -= _to[--first].letters;
    }
    lack = (here.last - here[found.last.a]) * ratio - (there[last] - there[found.last.c]);
    while (last < _to.length && lack > _to[last].letters / 2) {
      lack -= _to[last++].letters;
    }
    final from = _to[first].from, to = _to[last - 1].to;
    return (
      from: from >= _preface ? from : 0,
      to: translation.tokenCount - to >= _preface ? to : translation.tokenCount,
    );
  }

  static const _preface = 300;

  /// Where the match is [doubtful], or everywhere if nothing proves it.
  String _doubtfulPlaces() => proof < _fair
      ? 'everywhere'
      : [
          for (final d in doubtful)
            '${source.refs[source.passageOf(d.from)]}–${source.refs[source.passageOf(d.to - 1)]}',
        ].join(', ');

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

    final (:from, :to) = part;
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
          'A program divided this text like “${source.info.title}”. Places can be off by '
              '${trust == MatchTrust.reliable ? 'a sentence' : 'some sentences'}.',
          if (to - from < translation.tokenCount)
            'Left out was what does not belong to “${source.info.title}”: $from words before and '
                '${translation.tokenCount - to} after it.',
          if (trust == MatchTrust.doubtful) '$matchDoubt${_doubtfulPlaces()}.',
        ],
      ),
    );
    final text = translation.layer('text')!, after = translation.layer('after')!;
    for (var p = 0, t = 0; p < translation.passageCount; p++) {
      for (; t < translation.end(p); t++) {
        if (t < from || t >= to) continue;
        final begins = t == translation.start(p);
        if (t == from || place[t] != place[t - 1]) {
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
      out.layer(name, [for (var t = from; t < to; t++) layer.value(t)]);
    }
    out.annotations
      ..addAll([
        for (final a in translation.annotations)
          if (a.start < to && (a.end > from || a.start >= from))
            Annotation(a.type, math.max(0, a.start - from), math.min(a.end, to) - from, a.data),
      ])
      ..addAll([
        for (var p = 0; p < translation.passageCount; p++)
          if (translation.start(p) < to && translation.end(p) > from)
            Annotation(
              'milestone',
              math.max(0, translation.start(p) - from),
              math.max(0, translation.start(p) - from),
              {'unit': 'place', 'n': translation.refs[p]},
            ),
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

/// Places where a number that is printed in the translation is that of a
/// passage of the source, as editions of Plato have the page of Stephanus in
/// the margin or the text: 227 stands where 227a begins.
///
/// These are only suggestions. The numbers of the pages of the book look the
/// same, and may even rise as fast. So numbers far from where they should be are
/// left out here, and whoever uses the others should match the texts with and
/// without them, and compare the [TextMatcher.proof].
List<Anchor> suggestAnchors(Pack source, Pack translation) {
  final starts = <String, int>{};
  for (var p = source.passageCount - 1; p >= 0; p--) {
    final m = _numbered.firstMatch(source.refs[p]);
    if (m == null || source.end(p) == source.start(p)) continue;
    starts[m[0]!] = source.start(p);
    starts[m[1]!] = source.start(p);
  }
  if (starts.isEmpty) return const [];
  final matcher = TextMatcher(source, translation);
  final here = TextMatcher._letters(matcher._from), there = TextMatcher._letters(matcher._to);
  final line = matcher._locate() ?? (slope: there.last / math.max(1, here.last), shift: 0.0);
  final text = translation.layer('text')!, found = <Anchor>[];
  for (var t = 0; t < translation.tokenCount; t++) {
    final start = starts[text.value(t)];
    if (start == null) continue;
    final x = here[TextMatcher._piece(matcher._from, start)];
    final y = there[TextMatcher._piece(matcher._to, t)];
    if ((line.shift + line.slope * x - y).abs() > 2000 + 0.1 * line.slope * here.last) continue;
    found.add((source: start, translation: t, weight: 30));
  }
  return _rising(found);
}

final _numbered = RegExp(r'^(\d+)[a-z]?$');

/// The most of [anchors] that have the same order in both texts.
List<Anchor> _rising(List<Anchor> anchors) {
  final length = List.filled(anchors.length, 1), before = List.filled(anchors.length, -1);
  var last = -1;
  for (var i = 0; i < anchors.length; i++) {
    for (var j = 0; j < i; j++) {
      if (anchors[j].source < anchors[i].source &&
          anchors[j].translation < anchors[i].translation &&
          length[j] >= length[i]) {
        length[i] = length[j] + 1;
        before[i] = j;
      }
    }
    if (last < 0 || length[i] > length[last]) last = i;
  }
  final out = <Anchor>[];
  for (var i = last; i >= 0; i = before[i]) {
    out.add(anchors[i]);
  }
  return out.reversed.toList();
}
