import 'match_texts.dart';
import 'pack.dart';

/// Suggests a small set of high-precision anchors for [TextMatcher].
///
/// The suggestions come from two sources:
/// - standalone numerals in the translation matching numeric references of the
///   source (for example `227` and the source passage `227a`, as printed in
///   many page-numbered editions);
/// - words that occur exactly once in both texts and look alike after
///   transliteration (`likeKey`), such as rare proper names.
///
/// They are suggestions, not proof: callers should review them or require
/// monotonic agreement. Out-of-order suggestions are dropped.
List<MatchAnchor> suggestAnchors(Pack source, Pack translation, {int max = 64}) {
  final candidates = <MatchAnchor>[];

  // Standalone numerals matching a leading number in a source reference.
  final pageRef = RegExp(r'^(\d{1,4})(?:[a-z]|$)');
  final sourcePages = <int, int>{};
  for (var p = 0; p < source.passageCount; p++) {
    final m = pageRef.firstMatch(source.refs[p]);
    if (m == null) continue;
    final n = int.parse(m[1]!);
    sourcePages.putIfAbsent(n, () => source.start(p));
  }
  if (sourcePages.isNotEmpty) {
    final seenNumbers = <int, List<int>>{};
    final text = translation.layer('text')!;
    for (var t = 0; t < translation.tokenCount; t++) {
      final s = text.value(t);
      if (!RegExp(r'^\d{1,4}$').hasMatch(s)) continue;
      final n = int.parse(s);
      if (sourcePages.containsKey(n)) (seenNumbers[n] ??= []).add(t);
    }
    for (final MapEntry(key: n, value: tokens) in seenNumbers.entries) {
      if (tokens.length == 1) {
        candidates.add(MatchAnchor(sourcePages[n]!, tokens.single));
      }
    }
  }

  // Unique shared names or numerals, written differently in either script.
  int tokenCount(Pack p) => p.tokenCount;
  List<String?> keys(Pack p) {
    final text = p.layer('text')!;
    return [
      for (var t = 0; t < tokenCount(p); t++)
        () {
          final w = text.value(t);
          if (w.isEmpty || RegExp(r'^\d+$').hasMatch(w)) return null;
          final k = likeKey(w, p.info.language);
          return k != null && k.length >= 5 ? k : null;
        }(),
    ];
  }

  final aKeys = keys(source), bKeys = keys(translation);
  final aPos = <String, int>{}, bPos = <String, int>{};
  final repeated = <String>{};
  for (final (i, k) in aKeys.indexed) {
    if (k == null) continue;
    if (aPos.containsKey(k)) {
      repeated.add(k);
    } else {
      aPos[k] = i;
    }
  }
  for (final (i, k) in bKeys.indexed) {
    if (k == null || repeated.contains(k)) continue;
    if (bPos.containsKey(k)) {
      repeated.add(k);
    } else {
      bPos[k] = i;
    }
  }
  for (final k in repeated) {
    aPos.remove(k);
    bPos.remove(k);
  }
  for (final MapEntry(key: k, value: a) in aPos.entries) {
    final b = bPos[k];
    if (b == null) continue;
    candidates.add(MatchAnchor(a, b));
  }

  // Keep one longest monotonic sequence of candidates, preferring numeric
  // anchors first when two occupy the same piece of either text.
  candidates.sort(
    (a, b) => a.sourceToken == b.sourceToken
        ? a.translationToken.compareTo(b.translationToken)
        : a.sourceToken.compareTo(b.sourceToken),
  );
  // The candidate anchors must be monotonic in both texts: longest increasing
  // subsequence on the target positions, with one anchor per source token.
  final unique = <int, MatchAnchor>{};
  for (final c in candidates) {
    unique.putIfAbsent(c.sourceToken, () => c);
  }
  final ordered = unique.values.toList()..sort((a, b) => a.sourceToken.compareTo(b.sourceToken));
  final tails = <int>[], tailAt = <int>[], prev = List.filled(ordered.length, -1);
  for (var i = 0; i < ordered.length; i++) {
    final t = ordered[i].translationToken;
    var lo = 0, hi = tails.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (tails[mid] < t) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo > 0) prev[i] = tailAt[lo - 1];
    if (lo == tails.length) {
      tails.add(t);
      tailAt.add(i);
    } else {
      tails[lo] = t;
      tailAt[lo] = i;
    }
  }
  final chosen = <MatchAnchor>[];
  for (var i = tailAt.isEmpty ? -1 : tailAt.last; i >= 0; i = prev[i]) {
    chosen.add(ordered[i]);
  }
  final monotonic = chosen.reversed.toList();
  if (monotonic.length <= max) return monotonic;
  final out = <MatchAnchor>[];
  final used = <int>{};
  for (var i = 0; i < max; i++) {
    final at = (i * (monotonic.length - 1) / (max - 1)).round();
    if (used.add(at)) out.add(monotonic[at]);
  }
  return out;
}
