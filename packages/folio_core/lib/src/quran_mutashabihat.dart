import 'pack.dart';
import 'quran.dart';

/// One internal Quranic parallel (*mutašābiha* — exact or near-identical
/// repeated phrase across ayahs).
class MutashabihaMatch {
  const MutashabihaMatch({
    required this.ref,
    required this.text,
    required this.sharedNgrams,
    required this.similarity,
    required this.exact,
    required this.meccan,
    this.sharedPhrase = '',
  });

  final String ref;
  final String text;
  final int sharedNgrams;

  /// Jaccard similarity in `[0, 1]` over normalized (or bare-*rasm*) word sets.
  final double similarity;

  /// Whether the normalized text matches identically.
  final bool exact;

  final bool meccan;

  /// Longest contiguous shared normalized phrase between query and match.
  final String sharedPhrase;

  Map<String, Object?> toJson() => {
    'ref': ref,
    'text': text,
    'sharedNgrams': sharedNgrams,
    'similarity': double.parse(similarity.toStringAsFixed(4)),
    'exact': exact,
    'revelation': meccan ? 'meccan' : 'medinan',
    if (sharedPhrase.isNotEmpty) 'sharedPhrase': sharedPhrase,
  };
}

/// Finds internal Quranic parallels (*mutašābihāt al-Qurʾān*) for [ref] across
/// [pack] using offline word n-gram indexing and Jaccard similarity.
///
/// When [byRasm] is true, compares bare dotless consonantal skeletons
/// ([toArabicRasm]) to surface orthographic/dotting near-parallels.
List<MutashabihaMatch> findQuranMutashabihat(
  Pack pack,
  String ref, {
  int ngramSize = 3,
  double minSimilarity = 0.25,
  bool byRasm = false,
  int limit = 25,
}) {
  final normRef = ref.trim().replaceAll(':', '.');
  final found = pack.find(normRef);
  if (found.isEmpty) return const [];
  final queryPassage = found.first;
  final queryTokens = _normTokens(pack.passageText(queryPassage), byRasm: byRasm);
  if (queryTokens.isEmpty) return const [];

  final effectiveN = queryTokens.length < ngramSize ? queryTokens.length : ngramSize;
  final queryNgrams = _ngrams(queryTokens, effectiveN);
  final querySet = queryTokens.toSet();
  final queryJoined = queryTokens.join(' ');

  final matches = <MutashabihaMatch>[];
  for (var p = 0; p < pack.passageCount; p++) {
    if (p == queryPassage) continue;
    final candText = pack.passageText(p);
    final candTokens = _normTokens(candText, byRasm: byRasm);
    if (candTokens.isEmpty) continue;
    final candNgrams = _ngrams(candTokens, effectiveN);
    var overlap = 0;
    for (final ng in queryNgrams) {
      if (candNgrams.contains(ng)) overlap++;
    }
    if (overlap == 0) continue;

    final candSet = candTokens.toSet();
    final inter = querySet.intersection(candSet).length;
    final union = querySet.union(candSet).length;
    final sim = union == 0 ? 0.0 : inter / union;
    final exact = candTokens.join(' ') == queryJoined;
    if (!exact && sim < minSimilarity) continue;

    final span = ayahSpan(pack.refs[p]);
    final isMeccan = span == null ? true : suras[span.sura - 1].meccan;
    matches.add(
      MutashabihaMatch(
        ref: pack.refs[p],
        text: candText,
        sharedNgrams: overlap,
        similarity: sim,
        exact: exact,
        meccan: isMeccan,
        sharedPhrase: _longestSharedSpan(queryTokens, candTokens),
      ),
    );
  }

  matches.sort((a, b) {
    if (a.exact != b.exact) return a.exact ? -1 : 1;
    final s = b.similarity.compareTo(a.similarity);
    if (s != 0) return s;
    return b.sharedNgrams.compareTo(a.sharedNgrams);
  });
  return matches.take(limit).toList(growable: false);
}

final _mutashabihatWhitespace = RegExp(r'\s+');
final _mutashabihatPunct = RegExp(r'[،؛؟.,;:()«»﴿﴾\[\]]');

List<String> _normTokens(String text, {required bool byRasm}) {
  final clean = byRasm ? toArabicRasm(text) : stripQuranicMarks(text);
  return clean
      .split(_mutashabihatWhitespace)
      .map((w) => w.replaceAll(_mutashabihatPunct, '').trim())
      .where((w) => w.isNotEmpty)
      .toList(growable: false);
}

Set<String> _ngrams(List<String> tokens, int n) {
  if (tokens.length < n) return {tokens.join(' ')};
  return {for (var i = 0; i + n <= tokens.length; i++) tokens.sublist(i, i + n).join(' ')};
}

String _longestSharedSpan(List<String> a, List<String> b) {
  var bestLen = 0, bestStart = 0;
  for (var i = 0; i < a.length; i++) {
    for (var j = 0; j < b.length; j++) {
      var k = 0;
      while (i + k < a.length && j + k < b.length && a[i + k] == b[j + k]) {
        k++;
      }
      if (k > bestLen) {
        bestLen = k;
        bestStart = i;
      }
    }
  }
  return bestLen == 0 ? '' : a.sublist(bestStart, bestStart + bestLen).join(' ');
}
