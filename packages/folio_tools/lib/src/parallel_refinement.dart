/// Bounded sentence proposals over edition-local token positions. These are
/// navigation evidence, never verified word links or translation units.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';

import 'alignment_semantics.dart';
import 'models.dart';
import 'parallel_navigation.dart';

typedef RefinementWindow = ({int from, int to, int start, int end});
typedef RefinedSpan = ({int from, int to, int start, int end});

const _limit = 6000;

/// For a known editorial pair use its complete chapter, including any parts
/// that cross printed columns. Invalid registered editions must abstain.
/// Other explicitly selected pairs use a small whole work or local windows
/// around existing proposals; those proposals are not treated as anchors.
RefinementWindow? refinementWindow(Pack source, int passage, Pack target) {
  if (passage < 0 ||
      passage >= source.passageCount ||
      source.end(passage) <= source.start(passage) ||
      target.tokenCount == 0) {
    return null;
  }
  // Even a small book can have only one supported passage. Keep the
  // matcher inside that address in both directions.
  // A recension pair supports passage navigation, not sentence equivalence.
  if (teachingReaderPair(source.info, target.info)) return null;
  if (bibleStudyPair(source.info, target.info)) return null;
  if (isSourceRecensionPair(source.info, target.info)) return null;
  if (sharesJudaicaWork(source.info, target.info)) {
    final suggestion = suggestParallel(source, passage, target);
    if (suggestion.method == 'lexical-group' || suggestion.method == 'commentary-quote') {
      return null;
    }
    final choices = suggestion.choices;
    if (choices.length != 1) return null;
    final p = choices.single.passage;
    final w = (
      from: source.start(passage),
      to: source.end(passage),
      start: target.start(p),
      end: target.end(p),
    );
    return _boundedWindow(source, target, w) ? w : null;
  }
  final token = (source.start(passage) + source.end(passage)) ~/ 2;
  final map = registeredEditorialAlignment(source, target);
  if (map != null) {
    final projection = map.project(token)!;
    final i = map.source.indexWhere((a) => a.key == projection.key);
    final from = map.source[i].token;
    final to = i + 1 == map.source.length ? source.tokenCount : map.source[i + 1].token;
    if (to - from > _limit || projection.end - projection.start > _limit) return null;
    return (from: from, to: to, start: projection.start, end: projection.end);
  }
  if (isRegisteredEditorialPair(source, target)) return null;
  // Known shared editorial addresses must never leak across chunks or
  // columns, even when both works would fit inside one small window.
  final index = ParallelIndex(source, target);
  if (index.usesEditorialAddresses) {
    final p = index.editorialPassage(passage);
    if (p == null) return null;
    final w = (
      from: source.start(passage),
      to: source.end(passage),
      start: target.start(p),
      end: target.end(p),
    );
    return _validWindow(source, target, w) ? w : null;
  }
  if (source.tokenCount <= _limit && target.tokenCount <= _limit) {
    return (from: 0, to: source.tokenCount, start: 0, end: target.tokenCount);
  }
  final suggestions = index.at(passage);
  if (suggestions.choices.isEmpty) return null;
  // Limit model and matcher work even for very large books. A guessed window
  // is deliberately wider than the preview; poor evidence remains an abstention.
  final there = suggestions.choices.first.token;
  (int, int) around(Pack pack, int at) {
    final from = math.max(0, at - _limit ~/ 2);
    final to = math.min(pack.tokenCount, from + _limit);
    return (from, to);
  }

  final (from, to) = around(source, token);
  final (start, end) = around(target, there);
  return (from: from, to: to, start: start, end: end);
}

Pack _slice(Pack pack, int from, int to) {
  final b = PackBuilder(pack.info);
  final words = pack.layer('text')!, after = pack.layer('after')!, lemmas = pack.layer('lemma~');
  for (var p = pack.passageOf(from); p <= pack.passageOf(to - 1); p++) {
    final a = math.max(from, pack.start(p)), z = math.min(to, pack.end(p));
    if (a >= z) continue;
    b.passage(pack.refs[p], lead: a == pack.start(p) ? pack.lead(p) : '');
    for (var t = a; t < z; t++) {
      b.token(
        words.value(t),
        after: after.value(t),
        layers: {if (lemmas != null) 'lemma~': lemmas.value(t)},
      );
    }
  }
  return Pack.open(b.build());
}

/// The model's byte digest and prompt are included in cache identity. A
/// model without a pinned digest can be used but its results aren't cached.
String? refinementModelKey(MeaningSearchModel? model) => model == null
    ? 'statistical'
    : model.sha256 == null
    ? null
    : '${model.id}:${model.sha256}:${model.prompt}';

List<int> _window(RefinementWindow w) => [w.from, w.to, w.start, w.end];
// Check direct requests and old cached windows against current evidence too.
bool _validWindow(Pack a, Pack b, RefinementWindow w) =>
    _boundedWindow(a, b, w) &&
    (!sharesJudaicaWork(a.info, b.info) || w == refinementWindow(a, a.passageOf(w.from), b));

bool _boundedWindow(Pack a, Pack b, RefinementWindow w) =>
    !teachingReaderPair(a.info, b.info) &&
    !bibleStudyPair(a.info, b.info) &&
    !isSourceRecensionPair(a.info, b.info) &&
    w.from >= 0 &&
    w.from < w.to &&
    w.to <= a.tokenCount &&
    w.start >= 0 &&
    w.start < w.end &&
    w.end <= b.tokenCount &&
    w.to - w.from <= _limit &&
    w.end - w.start <= _limit &&
    // Check direct calls and previously saved refinement windows too.
    (!isVeteraSectionPair(a.info, b.info) || veteraReadingSpan(a, w.from, w.to, b, w.start, w.end));

/// Cache name includes the window, direction and model; bytes are validated
/// against both full packs and the algorithm version upon reopening.
String refinementMapName(Pack a, Pack b, RefinementWindow w, String modelKey) =>
    '${sha256.convert(utf8.encode(jsonEncode([a.info.id, b.info.id, _window(w), modelKey])))}.refinement';

/// A monotone sequence of matched half-open spans; an omitted or doubtful range
/// remains unmapped. [proof] is the matcher's held-out lexical score,
/// not a calibrated probability that a particular sentence is correct.
class ParallelRefinement {
  ParallelRefinement._(this.window, this.proof, this.spans, this.modelKey, this._fingerprint);
  final RefinementWindow window;
  final double proof;
  final List<RefinedSpan> spans;
  final String? modelKey, _fingerprint;

  RefinedSpan? at(int token, {bool reverse = false}) {
    var lo = 0, hi = spans.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      final s = spans[mid];
      final a = reverse ? s.start : s.from;
      final b = reverse ? s.end : s.to;
      if (token < a) {
        hi = mid;
      } else if (token >= b) {
        lo = mid + 1;
      } else {
        return reverse ? (from: s.start, to: s.end, start: s.from, end: s.to) : s;
      }
    }
    return null;
  }

  /// Pick a preview within the matched span, preserving the target's own
  /// passage and avoiding snippets from outside the span.
  ParallelPreview? preview(Pack target, int token, {bool reverse = false}) {
    final s = this.at(token, reverse: reverse);
    if (s == null || s.end > target.tokenCount) return null;
    final at = (s.start + s.end - 1) ~/ 2, passage = target.passageOf(at);
    final from = math.max(s.start, math.max(target.start(passage), at - 22));
    final to = math.min(s.end, math.min(target.end(passage), at + 23));
    return (passage: passage, token: at, text: target.text(from, to).trim());
  }

  // Bump when windows, matching semantics or serialization change.
  static const _version = 2;

  static String _identity(Pack a, Pack b, RefinementWindow w, String key) => jsonEncode([
    _version,
    sha256.convert(a.bytes).toString(),
    sha256.convert(b.bytes).toString(),
    _window(w),
    key,
  ]);

  Uint8List? encode(Pack a, Pack b) {
    final key = modelKey;
    if (key == null || !_validWindow(a, b, window)) return null;
    final data = jsonEncode([
      proof,
      for (final s in spans) [s.from, s.to, s.start, s.end],
    ]);
    final identity = _identity(a, b, window, key);
    if (identity != _fingerprint) return null;
    return Uint8List.fromList(
      utf8.encode(jsonEncode([sha256.convert(utf8.encode('$identity\n$data')).toString(), data])),
    );
  }

  static ParallelRefinement? decode(
    Pack a,
    Pack b,
    RefinementWindow w,
    String key,
    Uint8List bytes,
  ) {
    if (!_validWindow(a, b, w) || bytes.length > 1024 * 1024) return null;
    try {
      final outer = jsonDecode(utf8.decode(bytes));
      if (outer is! List || outer.length != 2 || outer[0] is! String || outer[1] is! String) {
        return null;
      }
      final data = outer[1] as String;
      if (outer[0] != sha256.convert(utf8.encode('${_identity(a, b, w, key)}\n$data')).toString()) {
        return null;
      }
      final rows = jsonDecode(data);
      if (rows is! List || rows.isEmpty || rows.first is! num) return null;
      final proof = (rows.first as num).toDouble();
      if (!proof.isFinite ||
          proof < 0 ||
          proof > 1 ||
          (rows.length > 1 && proof < .65 && key == 'statistical')) {
        return null;
      }
      final spans = <RefinedSpan>[];
      var from = w.from, start = w.start;
      for (final row in rows.skip(1)) {
        if (row is! List || row.length != 4 || row.any((x) => x is! int)) return null;
        final [a as int, b as int, c as int, d as int] = row;
        if (a < from || b <= a || b > w.to || c < start || d <= c || d > w.end) return null;
        spans.add((from: a, to: b, start: c, end: d));
        from = b;
        start = d;
      }
      return ParallelRefinement._(w, proof, List.unmodifiable(spans), key, _identity(a, b, w, key));
    } on FormatException {
      return null;
    }
  }

  /// Existing sentence matcher plus optional installed multilingual embeddings.
  /// All returned spans stay within [window]. Never fill gaps by interpolation.
  static Future<ParallelRefinement> build(
    Pack source,
    Pack target,
    RefinementWindow window, {
    Encoder? encoder,
    MeaningSearchModel? model,
    void Function(double done)? onProgress,
  }) async {
    if (!_validWindow(source, target, window) || (encoder == null) != (model == null)) {
      throw ArgumentError('Invalid refinement window or model');
    }
    final key = refinementModelKey(model);
    final matcher = TextMatcher(
      _slice(source, window.from, window.to),
      _slice(target, window.start, window.end),
    );
    final share = model == null ? 0.0 : .5;
    if (model != null) {
      final directions = await sentenceDirections(
        encoder!,
        model,
        piecesOf(matcher)!,
        onProgress: (done) => onProgress?.call(share * done),
      );
      matcher.similarity = similarityOf(directions);
    }
    for (final done in matcher.run()) {
      onProgress?.call(share + (1 - share) * done);
    }
    final proof = matcher.proof.isFinite ? matcher.proof.clamp(0, 1).toDouble() : 0.0;
    final spans = <RefinedSpan>[
      for (final s in model != null ? matcher.semanticMatches : matcher.sentences)
        if (model != null ||
            (proof >= .65 && !matcher.doubtful.any((d) => d.from < s.to && d.to > s.from)))
          (
            from: window.from + s.from,
            to: window.from + s.to,
            start: window.start + s.start,
            end: window.start + s.end,
          ),
    ];
    onProgress?.call(1);
    return ParallelRefinement._(
      window,
      proof,
      List.unmodifiable(spans),
      key,
      key == null ? null : _identity(source, target, window, key),
    );
  }
}
