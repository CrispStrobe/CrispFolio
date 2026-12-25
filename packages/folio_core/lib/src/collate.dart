import 'fold.dart';
import 'pack.dart';
import 'same_words.dart';
import 'similar.dart';

/// Category of discrepancy reported by [collateWitnesses].
enum CollationKind {
  /// Words present in the base witness but missing in the second witness.
  omission,

  /// Words missing in the base witness but present in the second witness.
  insertion,

  /// Substantively different words aligned between the same anchors.
  substitution,

  /// Orthographic difference where aligned words match under historical [similar].
  spelling,

  /// Opening quotation-mark or editorial bracket (`[ ]` vs `( )`) mismatch on
  /// an otherwise identical word.
  punctuation,
}

/// One auditable discrepancy between two witnesses of a work.
class CollationFlag {
  const CollationFlag({
    required this.kind,
    required this.baseRef,
    required this.witnessRef,
    required this.baseText,
    required this.witnessText,
    required this.context,
    this.detail,
  });

  final CollationKind kind;
  final String baseRef;
  final String witnessRef;
  final String baseText;
  final String witnessText;
  final String context;
  final String? detail;
}

/// Full report of [collateWitnesses].
class CollationReport {
  const CollationReport({
    required this.baseId,
    required this.witnessId,
    required this.baseLayer,
    required this.witnessLayer,
    required this.baseWords,
    required this.witnessWords,
    required this.matchedBaseWords,
    required this.matchedWitnessWords,
    required this.flags,
    required this.counts,
  });

  final String baseId;
  final String witnessId;
  final String baseLayer;
  final String witnessLayer;
  final int baseWords;
  final int witnessWords;
  final int matchedBaseWords;
  final int matchedWitnessWords;
  final List<CollationFlag> flags;
  final Map<CollationKind, int> counts;

  /// Share of tokens matched across both witnesses, in `[0, 1]`.
  double get agreementRate {
    final total = baseWords + witnessWords;
    if (total == 0) return 1.0;
    return (matchedBaseWords + matchedWitnessWords) / total;
  }
}

class _WitnessToken {
  const _WitnessToken({
    required this.ref,
    required this.surface,
    required this.norm,
    required this.before,
    required this.after,
  });

  final String ref;
  final String surface;
  final String norm;
  final String before;
  final String after;
}

/// Collates two witnesses or editions of a work using anchor-based word
/// alignment ([sameWords]).
///
/// Words are aligned after case/accent/diacritic folding (and hyphen stripping)
/// while preserving surface text and surrounding punctuation. Discrepancies are
/// classified into omissions, insertions, substitutions, spelling variants, and
/// opening-quote / editorial-bracket mismatches.
CollationReport collateWitnesses(
  Pack base,
  Pack witness, {
  String baseLayer = 'text',
  String witnessLayer = 'text',
  Iterable<int>? basePassages,
  Iterable<int>? witnessPassages,
  bool checkPunctuation = true,
  bool classifySpelling = true,
}) {
  final a = _extractTokens(base, baseLayer, basePassages);
  final b = _extractTokens(witness, witnessLayer, witnessPassages);
  final lang = base.info.language;

  final alignment = sameWords([for (final t in a) t.norm], [for (final t in b) t.norm]);

  // Group aligned spans (handling both 1-to-2 and 2-to-1 word splits).
  final spans = <(int aStart, int aEnd, int bStart, int bEnd)>[];
  var i = 0;
  while (i < a.length) {
    final hit = alignment[i];
    if (hit == null) {
      i++;
      continue;
    }
    final (bStart, bCount) = hit;
    var aEnd = i + 1;
    while (aEnd < a.length && alignment[aEnd] == hit) {
      aEnd++;
    }
    spans.add((i, aEnd, bStart, bStart + bCount));
    i = aEnd;
  }

  final flags = <CollationFlag>[];
  final counts = <CollationKind, int>{};

  void addFlag(CollationFlag flag) {
    flags.add(flag);
    counts[flag.kind] = (counts[flag.kind] ?? 0) + 1;
  }

  void emitRawGap(int aFrom, int aTo, int bFrom, int bTo) {
    if (aFrom == aTo && bFrom == bTo) return;
    final baseRef = _refAt(a, aFrom);
    final witnessRef = _refAt(b, bFrom);
    final baseText = [for (var k = aFrom; k < aTo; k++) a[k].surface].join(' ');
    final witnessText = [for (var k = bFrom; k < bTo; k++) b[k].surface].join(' ');
    final context = _contextAround(a, aFrom, aTo);

    if (aFrom == aTo) {
      addFlag(
        CollationFlag(
          kind: CollationKind.insertion,
          baseRef: baseRef,
          witnessRef: witnessRef,
          baseText: '',
          witnessText: witnessText,
          context: context,
        ),
      );
      return;
    }
    if (bFrom == bTo) {
      addFlag(
        CollationFlag(
          kind: CollationKind.omission,
          baseRef: baseRef,
          witnessRef: witnessRef,
          baseText: baseText,
          witnessText: '',
          context: context,
        ),
      );
      return;
    }

    addFlag(
      CollationFlag(
        kind: CollationKind.substitution,
        baseRef: baseRef,
        witnessRef: witnessRef,
        baseText: baseText,
        witnessText: witnessText,
        context: context,
      ),
    );
  }

  void checkSpanPunctuation(int aStart, int aEnd, int bStart, int bEnd) {
    if (!checkPunctuation) return;
    final aFirst = a[aStart], aLast = a[aEnd - 1];
    final bFirst = b[bStart], bLast = b[bEnd - 1];
    final baseWord = [for (var k = aStart; k < aEnd; k++) a[k].surface].join(' ');
    final witnessWord = [for (var k = bStart; k < bEnd; k++) b[k].surface].join(' ');
    final context = _contextAround(a, aStart, aEnd);

    final aQuote = _hasOpeningQuote(aFirst.before);
    final bQuote = _hasOpeningQuote(bFirst.before);
    if (aQuote != bQuote) {
      addFlag(
        CollationFlag(
          kind: CollationKind.punctuation,
          baseRef: aFirst.ref,
          witnessRef: bFirst.ref,
          baseText: '${aFirst.before.trimLeft()}$baseWord',
          witnessText: '${bFirst.before.trimLeft()}$witnessWord',
          context: context,
          detail: aQuote ? 'opening quote only in base' : 'opening quote only in witness',
        ),
      );
    }

    final aOpenBracket = _openBracketKind(aFirst.before);
    final bOpenBracket = _openBracketKind(bFirst.before);
    final aCloseBracket = _closeBracketKind(aLast.after);
    final bCloseBracket = _closeBracketKind(bLast.after);
    final openSquareMismatch =
        aOpenBracket != bOpenBracket && (aOpenBracket == 'square' || bOpenBracket == 'square');
    final closeSquareMismatch =
        aCloseBracket != bCloseBracket && (aCloseBracket == 'square' || bCloseBracket == 'square');
    if (openSquareMismatch || closeSquareMismatch) {
      final detail = _bracketDetail(
        openSquareMismatch ? aOpenBracket : aCloseBracket,
        openSquareMismatch ? bOpenBracket : bCloseBracket,
      );
      addFlag(
        CollationFlag(
          kind: CollationKind.punctuation,
          baseRef: aFirst.ref,
          witnessRef: bFirst.ref,
          baseText: '${aFirst.before.trimLeft()}$baseWord${aLast.after.trimRight()}',
          witnessText: '${bFirst.before.trimLeft()}$witnessWord${bLast.after.trimRight()}',
          context: context,
          detail: detail,
        ),
      );
    }
  }

  void emitGap(int aFrom, int aTo, int bFrom, int bTo) {
    if (aFrom == aTo || bFrom == bTo || !classifySpelling) {
      emitRawGap(aFrom, aTo, bFrom, bTo);
      return;
    }
    // Refine non-empty gaps by aligning historical spelling keys so spelling
    // variants (e.g. iustitia/iusticia) anchor cleanly instead of swallowing
    // adjacent omissions or insertions into a single substitution.
    final subAlign = sameWords(
      [for (var k = aFrom; k < aTo; k++) spellingKey(a[k].norm, lang)],
      [for (var k = bFrom; k < bTo; k++) spellingKey(b[k].norm, lang)],
    );
    var curA = aFrom, curB = bFrom;
    var k = 0;
    final subLen = aTo - aFrom;
    while (k < subLen) {
      final hit = subAlign[k];
      if (hit == null) {
        k++;
        continue;
      }
      final (relB, bCount) = hit;
      var kEnd = k + 1;
      while (kEnd < subLen && subAlign[kEnd] == hit) {
        kEnd++;
      }
      final matchAStart = aFrom + k;
      final matchAEnd = aFrom + kEnd;
      final matchBStart = bFrom + relB;
      final matchBEnd = matchBStart + bCount;

      emitRawGap(curA, matchAStart, curB, matchBStart);
      addFlag(
        CollationFlag(
          kind: CollationKind.spelling,
          baseRef: a[matchAStart].ref,
          witnessRef: b[matchBStart].ref,
          baseText: [for (var m = matchAStart; m < matchAEnd; m++) a[m].surface].join(' '),
          witnessText: [for (var m = matchBStart; m < matchBEnd; m++) b[m].surface].join(' '),
          context: _contextAround(a, matchAStart, matchAEnd),
        ),
      );
      checkSpanPunctuation(matchAStart, matchAEnd, matchBStart, matchBEnd);
      curA = matchAEnd;
      curB = matchBEnd;
      k = kEnd;
    }
    emitRawGap(curA, aTo, curB, bTo);
  }

  var prevA = 0, prevB = 0;
  var matchedA = 0, matchedB = 0;

  for (final (aStart, aEnd, bStart, bEnd) in spans) {
    emitGap(prevA, aStart, prevB, bStart);
    matchedA += aEnd - aStart;
    matchedB += bEnd - bStart;
    checkSpanPunctuation(aStart, aEnd, bStart, bEnd);
    prevA = aEnd;
    prevB = bEnd;
  }

  emitGap(prevA, a.length, prevB, b.length);

  return CollationReport(
    baseId: base.info.id,
    witnessId: witness.info.id,
    baseLayer: baseLayer,
    witnessLayer: witnessLayer,
    baseWords: a.length,
    witnessWords: b.length,
    matchedBaseWords: matchedA,
    matchedWitnessWords: matchedB,
    flags: flags,
    counts: counts,
  );
}

// ---------------------------------------------------------------------------
// Internal helpers
// ---------------------------------------------------------------------------

final _stripHyphensRe = RegExp(r'[\-\u00AD\u2010\u2011\u2E17]');
final _openingQuoteRe = RegExp('["«“„‘‹]');

List<_WitnessToken> _extractTokens(Pack pack, String layerName, Iterable<int>? passages) {
  final layer = pack.layer(layerName);
  if (layer == null) {
    throw ArgumentError('Pack "${pack.info.id}" has no layer "$layerName"');
  }
  final afterLayer = pack.layer('after');
  final lang = pack.info.language;
  final list = <_WitnessToken>[];
  final indices = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];
  for (final p in indices) {
    final ref = pack.refs[p];
    final start = pack.start(p);
    final end = pack.end(p);
    for (var t = start; t < end; t++) {
      final surface = layer.value(t);
      final cleaned = surface.replaceAll(_stripHyphensRe, '');
      final norm = fold(cleaned, lang);
      if (norm.isEmpty) continue;
      final before = t == start ? pack.lead(p) : (afterLayer?.value(t - 1) ?? '');
      final after = afterLayer?.value(t) ?? '';
      list.add(_WitnessToken(ref: ref, surface: surface, norm: norm, before: before, after: after));
    }
  }
  return list;
}

String _refAt(List<_WitnessToken> tokens, int index) {
  if (tokens.isEmpty) return '';
  if (index < tokens.length) return tokens[index].ref;
  return tokens.last.ref;
}

String _contextAround(List<_WitnessToken> tokens, int from, int to) {
  if (tokens.isEmpty) return '';
  final start = from - 3 < 0 ? 0 : from - 3;
  final end = to + 3 > tokens.length ? tokens.length : to + 3;
  return [for (var i = start; i < end; i++) tokens[i].surface].join(' ');
}

bool _hasOpeningQuote(String before) {
  // Look only at punctuation after the last whitespace, or the whole lead if no whitespace.
  final lastSpace = before.lastIndexOf(RegExp(r'\s'));
  final tail = lastSpace < 0 ? before : before.substring(lastSpace + 1);
  return _openingQuoteRe.hasMatch(tail);
}

String _openBracketKind(String before) {
  final lastSpace = before.lastIndexOf(RegExp(r'\s'));
  final tail = lastSpace < 0 ? before : before.substring(lastSpace + 1);
  if (tail.contains('[')) return 'square';
  if (tail.contains('(')) return 'paren';
  return 'none';
}

String _closeBracketKind(String after) {
  final firstSpace = after.indexOf(RegExp(r'\s'));
  final head = firstSpace < 0 ? after : after.substring(0, firstSpace);
  if (head.contains(']')) return 'square';
  if (head.contains(')')) return 'paren';
  return 'none';
}

String _bracketDetail(String baseKind, String witnessKind) {
  String label(String k) => switch (k) {
    'square' => 'square bracket [ ]',
    'paren' => 'parenthesis ( )',
    _ => 'no bracket',
  };
  if (witnessKind == 'none') return '${label(baseKind)} only in base';
  if (baseKind == 'none') return '${label(witnessKind)} only in witness';
  return '${label(baseKind)} in base vs ${label(witnessKind)} in witness';
}
