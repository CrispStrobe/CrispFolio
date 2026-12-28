import 'dart:math';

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
    required this.words,
    this.detail,
  });

  final CollationKind kind;
  final String baseRef;
  final String witnessRef;
  final String baseText;
  final String witnessText;
  final String context;
  final String? detail;

  /// Where the words of the base are, or the words before and after which the others stand.
  final ({int start, int end, bool behind})? words;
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

  /// The report on several parts of the same witnesses together.
  factory CollationReport.of(Iterable<CollationReport> parts) {
    final all = parts.toList(), counts = <CollationKind, int>{};
    int sum(int Function(CollationReport r) of) => all.fold(0, (n, r) => n + of(r));
    for (final r in all) {
      r.counts.forEach((kind, n) => counts.update(kind, (v) => v + n, ifAbsent: () => n));
    }
    return CollationReport(
      baseId: all.first.baseId,
      witnessId: all.first.witnessId,
      baseLayer: all.first.baseLayer,
      witnessLayer: all.first.witnessLayer,
      baseWords: sum((r) => r.baseWords),
      witnessWords: sum((r) => r.witnessWords),
      matchedBaseWords: sum((r) => r.matchedBaseWords),
      matchedWitnessWords: sum((r) => r.matchedWitnessWords),
      flags: [for (final r in all) ...r.flags],
      counts: counts,
    );
  }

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
    required this.token,
  });

  final int token;
  final String ref;
  final String surface;
  final String norm;
  final String before;
  final String after;
}

/// Passages of two witnesses to be compared with each other.
typedef CollationPart = ({List<int> base, List<int> witness});

/// Divides two witnesses into the chapters that both have, so that nothing is
/// compared with the text of another chapter, and a long work does not take
/// the square of its length. Witnesses that are not cited alike are one part.
List<CollationPart> collationParts(Pack base, Pack witness) {
  final a = base.info, b = witness.info;
  final biblical = a.references == 'bible' && b.references == 'bible';
  // Verses that are counted differently can be in another chapter, not in another book.
  final byBook = biblical && a.numbering != b.numbering;
  Map<String, List<int>> chapters(Pack pack) {
    final out = <String, List<int>>{};
    for (var p = 0; p < pack.passageCount; p++) {
      final ref = pack.refs[p].replaceFirst(_headRefRe, '.0');
      final dot = byBook ? ref.indexOf('.') : ref.lastIndexOf('.');
      (out[dot < 0 ? '' : ref.substring(0, dot)] ??= []).add(p);
    }
    return out;
  }

  final mine = chapters(base), theirs = chapters(witness);
  final shared = mine.keys.where(theirs.containsKey).length;
  if (shared * 2 < mine.length || shared * 2 < theirs.length) {
    return [
      (
        base: [for (var p = 0; p < base.passageCount; p++) p],
        witness: [for (var p = 0; p < witness.passageCount; p++) p],
      ),
    ];
  }
  return [
    for (final MapEntry(:key, :value) in mine.entries)
      (base: value, witness: theirs.remove(key) ?? const []),
    for (final rest in theirs.values) (base: const [], witness: rest),
  ];
}

/// Whether two texts can be witnesses of one work: whether enough of the rows of
/// four words in [witness] are in [base], too. Comparing two different long works
/// word by word takes very long and tells nothing.
bool sharesText(Pack base, Pack witness, {double share = 0.05}) {
  String row(List<String> words, int at) => words.getRange(at, at + 4).join(' ');
  final a = [for (final t in _extractTokens(base, 'text', null)) t.norm];
  final b = [for (final t in _extractTokens(witness, 'text', null)) t.norm];
  if (a.length < 4 || b.length < 4) return a.isNotEmpty && b.isNotEmpty;
  // The rows of the shorter text, so that an excerpt counts as well.
  final (short, long) = a.length < b.length ? (a, b) : (b, a);
  final rows = {for (var i = 0; i + 4 <= long.length; i++) row(long, i)};
  final step = short.length ~/ 2000 + 1;
  var all = 0, known = 0;
  for (var i = 0; i + 4 <= short.length; i += step) {
    all++;
    if (rows.contains(row(short, i))) known++;
  }
  return known >= all * share;
}

/// Collates two witnesses or editions of a work using anchor-based word
/// alignment ([sameWords]).
///
/// Words are aligned after case/accent/diacritic folding (and hyphen stripping)
/// while preserving surface text and surrounding punctuation. Discrepancies are
/// classified into omissions, insertions, substitutions, spelling variants, and
/// opening-quote / editorial-bracket mismatches.
///
/// Without a choice of passages the whole witnesses are compared, in their
/// [collationParts].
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
  if (basePassages == null && witnessPassages == null) {
    final parts = collationParts(base, witness);
    if (parts.length > 1) {
      return CollationReport.of([
        for (final part in parts)
          collateWitnesses(
            base,
            witness,
            baseLayer: baseLayer,
            witnessLayer: witnessLayer,
            basePassages: part.base,
            witnessPassages: part.witness,
            checkPunctuation: checkPunctuation,
            classifySpelling: classifySpelling,
          ),
      ]);
    }
  }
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

  // Where both count alike, each verse has a difference of its own.
  List<(int, int, int, int)> byRef(int aFrom, int aTo, int bFrom, int bTo) {
    final whole = [(aFrom, aTo, bFrom, bTo)];
    if (bFrom == bTo) return whole;
    final refs = <String>[];
    for (var k = max(0, aFrom - 1); k < min(a.length, aTo + 1); k++) {
      if (refs.lastOrNull != a[k].ref) refs.add(a[k].ref);
    }
    final out = <(int, int, int, int)>[];
    var i = aFrom, j = bFrom;
    for (final ref in refs) {
      final (iFrom, jFrom) = (i, j);
      while (i < aTo && a[i].ref == ref) {
        i++;
      }
      while (j < bTo && b[j].ref == ref) {
        j++;
      }
      if (i > iFrom || j > jFrom) out.add((iFrom, i, jFrom, j));
    }
    return j == bTo ? out : whole;
  }

  void emitOne(int aFrom, int aTo, int bFrom, int bTo) {
    // A chapter that only one of them has is at the same place in the other.
    final baseRef = _refAt(a.isEmpty ? b : a, a.isEmpty ? bFrom : aFrom);
    final witnessRef = _refAt(b.isEmpty ? a : b, b.isEmpty ? aFrom : bFrom);
    final baseText = [for (var k = aFrom; k < aTo; k++) a[k].surface].join(' ');
    final witnessText = [for (var k = bFrom; k < bTo; k++) b[k].surface].join(' ');
    final context = _contextAround(a, aFrom, aTo);

    if (aFrom == aTo) {
      // Words at the beginning of a verse belong to it, and not to the end of the one before.
      final behind =
          aFrom > 0 &&
          (aFrom == a.length || a[aFrom - 1].ref == b[bFrom].ref || a[aFrom].ref != b[bFrom].ref);
      final at = a.isEmpty
          ? null
          : behind
          ? a[aFrom - 1].token
          : a[aFrom].token;
      addFlag(
        CollationFlag(
          kind: CollationKind.insertion,
          baseRef: baseRef,
          witnessRef: witnessRef,
          baseText: '',
          witnessText: witnessText,
          context: context,
          words: at == null ? null : (start: at, end: at, behind: behind),
        ),
      );
      return;
    }
    final words = (start: a[aFrom].token, end: a[aTo - 1].token + 1, behind: false);
    if (bFrom == bTo) {
      addFlag(
        CollationFlag(
          kind: CollationKind.omission,
          baseRef: baseRef,
          witnessRef: witnessRef,
          baseText: baseText,
          witnessText: '',
          context: context,
          words: words,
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
        words: words,
      ),
    );
  }

  void emitRawGap(int aFrom, int aTo, int bFrom, int bTo) {
    if (aFrom == aTo && bFrom == bTo) return;
    for (final (i, iTo, j, jTo) in byRef(aFrom, aTo, bFrom, bTo)) {
      emitOne(i, iTo, j, jTo);
    }
  }

  void checkSpanPunctuation(int aStart, int aEnd, int bStart, int bEnd) {
    if (!checkPunctuation) return;
    final aFirst = a[aStart], aLast = a[aEnd - 1];
    final bFirst = b[bStart], bLast = b[bEnd - 1];
    final beforeDiffers = aFirst.before != bFirst.before;
    final afterDiffers = aLast.after != bLast.after;
    if (!beforeDiffers && !afterDiffers) return;

    String? baseWord, witnessWord, context;
    void loadContext() {
      baseWord ??= [for (var k = aStart; k < aEnd; k++) a[k].surface].join(' ');
      witnessWord ??= [for (var k = bStart; k < bEnd; k++) b[k].surface].join(' ');
      context ??= _contextAround(a, aStart, aEnd);
    }

    if (beforeDiffers) {
      final aQuote = _hasOpeningQuote(aFirst.before);
      final bQuote = _hasOpeningQuote(bFirst.before);
      if (aQuote != bQuote) {
        loadContext();
        addFlag(
          CollationFlag(
            kind: CollationKind.punctuation,
            baseRef: aFirst.ref,
            witnessRef: bFirst.ref,
            baseText: '${aFirst.before.trimLeft()}$baseWord',
            witnessText: '${bFirst.before.trimLeft()}$witnessWord',
            context: context!,
            words: (start: aFirst.token, end: aLast.token + 1, behind: false),
            detail: aQuote ? 'opening quote only in base' : 'opening quote only in witness',
          ),
        );
      }
    }

    var openSquareMismatch = false;
    var aOpenBracket = 'none', bOpenBracket = 'none';
    if (beforeDiffers) {
      aOpenBracket = _openBracketKind(aFirst.before);
      bOpenBracket = _openBracketKind(bFirst.before);
      openSquareMismatch =
          aOpenBracket != bOpenBracket && (aOpenBracket == 'square' || bOpenBracket == 'square');
    }
    var closeSquareMismatch = false;
    var aCloseBracket = 'none', bCloseBracket = 'none';
    if (afterDiffers) {
      aCloseBracket = _closeBracketKind(aLast.after);
      bCloseBracket = _closeBracketKind(bLast.after);
      closeSquareMismatch =
          aCloseBracket != bCloseBracket &&
          (aCloseBracket == 'square' || bCloseBracket == 'square');
    }
    if (openSquareMismatch || closeSquareMismatch) {
      loadContext();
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
          context: context!,
          words: (start: aFirst.token, end: aLast.token + 1, behind: false),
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
          words: (start: a[matchAStart].token, end: a[matchAEnd - 1].token + 1, behind: false),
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
final _openingQuoteRe = RegExp('["«»“„‚‘‹›]');
final _spaceRe = RegExp(r'\s');
final _headRefRe = RegExp(r'\.head\d*$');

/// French sets a space after an opening mark: `« Je suis`.
final _spacedQuoteRe = RegExp(r'([«‹])[\s\u00A0\u202F]+$');

final _normTerms = Expando<List<String?>>();

List<_WitnessToken> _extractTokens(Pack pack, String layerName, Iterable<int>? passages) {
  final layer = pack.layer(layerName);
  if (layer == null) {
    throw ArgumentError('Pack "${pack.info.id}" has no layer "$layerName"');
  }
  final afterLayer = pack.layer('after');
  final lang = pack.info.language;
  final normCache = _normTerms[layer] ??= List<String?>.filled(layer.terms.length, null);
  final list = <_WitnessToken>[];
  final indices = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];
  for (final p in indices) {
    final ref = pack.refs[p];
    final start = pack.start(p);
    final end = pack.end(p);
    for (var t = start; t < end; t++) {
      final id = layer.id(t);
      final surface = layer.terms[id];
      final norm = normCache[id] ??= fold(surface.replaceAll(_stripHyphensRe, ''), lang);
      if (norm.isEmpty) continue;
      final before = t == start ? pack.lead(p) : (afterLayer?.value(t - 1) ?? '');
      final after = afterLayer?.value(t) ?? '';
      list.add(
        _WitnessToken(
          ref: ref,
          surface: surface,
          norm: norm,
          before: before,
          after: after,
          token: t,
        ),
      );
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
  // What stands before the last space closes the words before it, as `»` does in
  // French; right before a word it opens them, as in German.
  final near = before.replaceFirstMapped(_spacedQuoteRe, (m) => m[1]!);
  final lastSpace = near.lastIndexOf(_spaceRe);
  return _openingQuoteRe.hasMatch(lastSpace < 0 ? near : near.substring(lastSpace + 1));
}

String _openBracketKind(String before) {
  final lastSpace = before.lastIndexOf(_spaceRe);
  final tail = lastSpace < 0 ? before : before.substring(lastSpace + 1);
  if (tail.contains('[')) return 'square';
  if (tail.contains('(')) return 'paren';
  return 'none';
}

String _closeBracketKind(String after) {
  final firstSpace = after.indexOf(_spaceRe);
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
