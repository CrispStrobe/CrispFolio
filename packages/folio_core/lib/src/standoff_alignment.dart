/// Stand-off alignment hydration for [AlignmentExchangeDocument] (`EVD-02`, `PAIR-05`).
///
/// Maps paragraph, sentence, and word units from a digest-pinned stand-off
/// alignment document directly onto two immutable [Pack] instances in both
/// directions (`source -> target` and `target -> source`), enabling all four
/// reader modes without destructive `-as-<source>` pack re-slicing:
/// 1. Side-by-side synchronized reading ([partBesideFor], [beginningBesideFor])
/// 2. Per-passage alignment preserving native edition references
/// 3. Per-sentence alignment ([alignedLinesFor] in `alignedLines`)
/// 4. Per-word interlinear & hover/tap links ([wordLinksFor] in `linksOf` / `interlinear`)
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:math' as math;

import 'aligned.dart';
import 'alignment_exchange.dart';
import 'links.dart';
import 'pack.dart';

/// Default confidence threshold at or above which an automatic word link is
/// marked `sure: true`; below this threshold it is shown with `?` doubt.
const double defaultStandoffSureThreshold = 0.65;

/// One indexed half-open token range inside a [Pack], resolved from an
/// [AlignmentSpan] with strict bounds checks.
typedef _ResolvedSpan = ({int passage, int from, int to});

class _IndexedUnit {
  const _IndexedUnit({
    required this.source,
    required this.target,
    required this.origin,
    required this.confidence,
    required this.editedByReader,
  });

  final List<_ResolvedSpan> source;
  final List<_ResolvedSpan> target;
  final AlignmentLinkOrigin origin;
  final double? confidence;
  final bool editedByReader;

  bool get isSure =>
      editedByReader ||
      origin == AlignmentLinkOrigin.editorial ||
      origin == AlignmentLinkOrigin.reviewed ||
      (confidence ?? 0.9) >= defaultStandoffSureThreshold;
}

/// Directed view of a registered stand-off [AlignmentExchangeDocument] from
/// `source` to `target`.
///
/// Registering one document attaches both `StandoffAlignment.of(source, target)`
/// and its inverse `StandoffAlignment.of(target, source)`.
class StandoffAlignment {
  StandoffAlignment._({
    required this.provenance,
    required this.reversed,
    required this.sureThreshold,
    required this.hasParagraphUnits,
    required this.hasSentenceUnits,
    required this.hasWordLinks,
    required this.isEditorial,
    required this._paragraphsBySource,
    required this._sentencesBySource,
    required this._wordsBySource,
  });

  /// Provenance header from the underlying [AlignmentExchangeDocument].
  final AlignmentExchangeProvenance provenance;

  /// True when this view reverses the document's recorded `source -> target` direction.
  final bool reversed;

  /// Confidence cutoff separating sure links from doubtful (`?`) links.
  final double sureThreshold;

  final bool hasParagraphUnits;
  final bool hasSentenceUnits;
  final bool hasWordLinks;

  /// True only when all aligned units carry `editorial` or `reviewed` provenance
  /// (never claims automatic alignments are human-verified gold).
  final bool isEditorial;

  final Map<int, List<_IndexedUnit>> _paragraphsBySource;
  final Map<int, List<_IndexedUnit>> _sentencesBySource;
  final Map<int, List<TextLink>> _wordsBySource;

  /// Honest method label for navigation / provenance badges.
  String get methodLabel => isEditorial ? 'standoff-editorial' : 'standoff-automatic';

  static final _registry = Expando<Expando<StandoffAlignment>>();

  /// Returns the registered stand-off alignment from [source] to [target], or
  /// `null` if none is registered.
  static StandoffAlignment? of(Pack source, Pack target) => _registry[source]?[target];

  /// Registers [doc] for [source] and [target] in both directions.
  ///
  /// Returns `false` and leaves any existing registration untouched if
  /// [doc.provenance] explicitly names different edition IDs or non-matching
  /// revisions when both sides carry revision metadata. A document can opt
  /// into verifying every captured span on a revised edition.
  static bool register(
    Pack source,
    Pack target,
    AlignmentExchangeDocument doc, {
    double sureThreshold = defaultStandoffSureThreshold,
  }) {
    final forwardMatch = _matchesSides(source, target, doc);
    final reverseMatch = !forwardMatch && _matchesSides(target, source, doc);
    if (!forwardMatch && !reverseMatch) return false;

    final docSource = forwardMatch ? source : target;
    final docTarget = forwardMatch ? target : source;

    final forward = _compile(
      docSource,
      docTarget,
      doc,
      reversed: false,
      sureThreshold: sureThreshold,
    );
    final backward = _compile(
      docTarget,
      docSource,
      doc,
      reversed: true,
      sureThreshold: sureThreshold,
    );

    (_registry[docSource] ??= Expando<StandoffAlignment>())[docTarget] = forward;
    (_registry[docTarget] ??= Expando<StandoffAlignment>())[docSource] = backward;
    clearLinksCacheFor(docSource, docTarget);
    return true;
  }

  /// Removes any registered stand-off alignment between [a] and [b] in both directions.
  static void unregister(Pack a, Pack b) {
    if (_registry[a] case final map?) map[b] = null;
    if (_registry[b] case final map?) map[a] = null;
    clearLinksCacheFor(a, b);
  }

  static bool _matchesSides(Pack s, Pack t, AlignmentExchangeDocument doc) {
    final prov = doc.provenance;
    if (prov.sourceEditionId.isNotEmpty && prov.sourceEditionId != s.info.id) return false;
    if (prov.targetEditionId.isNotEmpty && prov.targetEditionId != t.info.id) return false;
    return _matchesRevision(
          s,
          prov.sourceRevision,
          prov.settings['sourceCompatibleRevisions'],
          prov.settings['revalidateSourceSpans'] == true,
          doc.units.expand((u) => u.sourceSpans),
        ) &&
        _matchesRevision(
          t,
          prov.targetRevision,
          prov.settings['targetCompatibleRevisions'],
          prov.settings['revalidateTargetSpans'] == true,
          doc.units.expand((u) => u.targetSpans),
        );
  }

  static bool _matchesRevision(
    Pack pack,
    String revision,
    Object? compatibleRevisions,
    bool revalidate,
    Iterable<AlignmentSpan> spans,
  ) {
    if (revision.isEmpty || (pack.info.revision ?? '').isEmpty || pack.info.revision == revision) {
      return true;
    }
    if (compatibleRevisions is List && compatibleRevisions.contains(pack.info.revision)) {
      return true;
    }
    if (!revalidate || spans.isEmpty) return false;
    final refs = _refIndex(pack);
    return spans.every((span) {
      final passage = refs[span.ref];
      if (passage == null || span.text.isEmpty) return false;
      final start = pack.start(passage), end = pack.end(passage);
      final from = start + (span.startToken ?? 0);
      final to = span.startToken == null ? end : start + (span.endToken ?? span.startToken! + 1);
      return from >= start && to <= end && to > from && pack.text(from, to).trim() == span.text;
    });
  }

  static Map<String, int> _refIndex(Pack pack) {
    final map = <String, int>{};
    for (var i = 0; i < pack.passageCount; i++) {
      map.putIfAbsent(pack.refs[i], () => i);
    }
    return map;
  }

  static List<_ResolvedSpan> _resolveSpans(
    Pack pack,
    Map<String, int> refIndex,
    List<AlignmentSpan> spans,
  ) {
    final out = <_ResolvedSpan>[];
    for (final span in spans) {
      final p = refIndex[span.ref] ?? pack.find(span.ref).firstOrNull;
      if (p == null || p < 0 || p >= pack.passageCount) continue;
      final pStart = pack.start(p), pEnd = pack.end(p);
      if (pEnd <= pStart) continue;
      final from = span.startToken == null ? pStart : pStart + span.startToken!;
      final to = span.startToken == null ? pEnd : pStart + (span.endToken ?? span.startToken! + 1);
      final clampedFrom = from.clamp(pStart, pEnd);
      final clampedTo = to.clamp(pStart, pEnd);
      if (clampedTo > clampedFrom) {
        out.add((passage: p, from: clampedFrom, to: clampedTo));
      }
    }
    return out;
  }

  static StandoffAlignment _compile(
    Pack left,
    Pack right,
    AlignmentExchangeDocument doc, {
    required bool reversed,
    required double sureThreshold,
  }) {
    final leftRefs = _refIndex(left);
    final rightRefs = _refIndex(right);

    final paragraphsByLeft = <int, List<_IndexedUnit>>{};
    final sentencesByLeft = <int, List<_IndexedUnit>>{};
    final wordsByLeft = <int, Map<(int, int), bool>>{};

    var hasParagraphs = false;
    var hasSentences = false;
    var hasWords = false;
    var anyAlignedUnit = false;
    var allEditorial = true;

    for (final u in doc.units) {
      final rawLeft = reversed ? u.targetSpans : u.sourceSpans;
      final rawRight = reversed ? u.sourceSpans : u.targetSpans;
      final lSpans = _resolveSpans(left, leftRefs, rawLeft);
      final rSpans = _resolveSpans(right, rightRefs, rawRight);
      if (lSpans.isEmpty && rSpans.isEmpty) continue;
      if (lSpans.isNotEmpty && rSpans.isNotEmpty) {
        anyAlignedUnit = true;
        if (!u.editedByReader &&
            u.origin != AlignmentLinkOrigin.editorial &&
            u.origin != AlignmentLinkOrigin.reviewed) {
          allEditorial = false;
        }
      }

      switch (u.granularity) {
        case AlignmentGranularity.paragraph:
          hasParagraphs = true;
          final unit = _IndexedUnit(
            source: List<_ResolvedSpan>.unmodifiable(lSpans),
            target: List<_ResolvedSpan>.unmodifiable(rSpans),
            origin: u.origin,
            confidence: u.confidence,
            editedByReader: u.editedByReader,
          );
          final touched = <int>{for (final s in lSpans) s.passage};
          for (final p in touched) {
            (paragraphsByLeft[p] ??= []).add(unit);
          }

        case AlignmentGranularity.sentence:
          hasSentences = true;
          final unit = _IndexedUnit(
            source: List<_ResolvedSpan>.unmodifiable(lSpans),
            target: List<_ResolvedSpan>.unmodifiable(rSpans),
            origin: u.origin,
            confidence: u.confidence,
            editedByReader: u.editedByReader,
          );
          final touched = <int>{for (final s in lSpans) s.passage};
          for (final p in touched) {
            (sentencesByLeft[p] ??= []).add(unit);
          }

        case AlignmentGranularity.word:
          if (lSpans.isEmpty || rSpans.isEmpty) continue;
          final sure =
              u.editedByReader ||
              u.origin == AlignmentLinkOrigin.editorial ||
              u.origin == AlignmentLinkOrigin.reviewed ||
              (u.confidence ?? 0.9) >= sureThreshold;
          for (final ls in lSpans) {
            final bucket = wordsByLeft[ls.passage] ??= <(int, int), bool>{};
            for (var lt = ls.from; lt < ls.to; lt++) {
              for (final rs in rSpans) {
                for (var rt = rs.from; rt < rs.to; rt++) {
                  final pair = (lt, rt);
                  final prev = bucket[pair];
                  bucket[pair] = prev == null ? sure : (prev || sure);
                  hasWords = true;
                }
              }
            }
          }
      }
    }

    final frozenWords = <int, List<TextLink>>{};
    for (final MapEntry(key: p, value: pairs) in wordsByLeft.entries) {
      final list = <TextLink>[
        for (final MapEntry(key: (sTok, tTok), value: sure) in pairs.entries)
          (source: sTok, word: tTok, sure: sure),
      ]..sort((a, b) => a.word == b.word ? a.source.compareTo(b.source) : a.word.compareTo(b.word));
      frozenWords[p] = List<TextLink>.unmodifiable(list);
    }

    return StandoffAlignment._(
      provenance: doc.provenance,
      reversed: reversed,
      sureThreshold: sureThreshold,
      hasParagraphUnits: hasParagraphs,
      hasSentenceUnits: hasSentences,
      hasWordLinks: hasWords,
      isEditorial: anyAlignedUnit && allEditorial,
      paragraphsBySource: {
        for (final e in paragraphsByLeft.entries) e.key: List<_IndexedUnit>.unmodifiable(e.value),
      },
      sentencesBySource: {
        for (final e in sentencesByLeft.entries) e.key: List<_IndexedUnit>.unmodifiable(e.value),
      },
      wordsBySource: frozenWords,
    );
  }

  /// Target stretches corresponding to [passage] of [pack] for side-by-side /
  /// per-passage display, split cleanly by native target passage boundaries.
  ///
  /// Returns `null` when this stand-off document has neither paragraph nor
  /// sentence units covering [passage].
  List<Stretch>? partBesideFor(Pack pack, int passage, Pack other) {
    final units = _paragraphsBySource[passage] ?? _sentencesBySource[passage];
    if (units == null) return null;
    return _mergeStretches(other, [
      for (final u in units)
        for (final t in u.target) (from: t.from, to: t.to),
    ]);
  }

  /// Native passages of [other] that begin alongside [passage] of [pack].
  List<int>? beginningBesideFor(Pack pack, int passage, Pack other) {
    final stretches = partBesideFor(pack, passage, other);
    if (stretches == null) return null;
    final seen = <int>{};
    final out = <int>[];
    for (final s in stretches) {
      if (s.to <= s.from) continue;
      for (var q = other.passageOf(s.from); q < other.passageCount && other.start(q) < s.to; q++) {
        if (other.start(q) >= s.from && other.end(q) > other.start(q) && seen.add(q)) {
          out.add(q);
        }
      }
    }
    return out;
  }

  /// Per-sentence aligned lines for [passage] of [pack] against [other].
  ///
  /// Uses stored `sentence` [AlignmentUnit]s directly when present (preserving
  /// `1:0` omissions and `M:N` sentence beads). Falls back to `paragraph` units
  /// if no sentence units exist for [passage]; returns `null` if neither covers
  /// [passage] so [alignedLines] can fall back to Gale–Church.
  List<AlignedLine>? alignedLinesFor(Pack pack, int passage, Pack other) {
    final units = _sentencesBySource[passage];
    if (units == null || units.isEmpty) {
      final pUnits = _paragraphsBySource[passage];
      if (pUnits == null || pUnits.isEmpty) return null;
      return _linesFromUnits(pack, passage, other, pUnits);
    }
    return _linesFromUnits(pack, passage, other, units);
  }

  List<AlignedLine> _linesFromUnits(Pack pack, int passage, Pack other, List<_IndexedUnit> units) {
    final pStart = pack.start(passage), pEnd = pack.end(passage);
    final out = <AlignedLine>[];
    for (final u in units) {
      final mine = <_ResolvedSpan>[
        for (final s in u.source)
          if (s.passage == passage && s.to > s.from) s,
      ];
      if (mine.isEmpty) continue;
      final from = math.max(pStart, mine.map((s) => s.from).reduce(math.min));
      final to = math.min(pEnd, mine.map((s) => s.to).reduce(math.max));
      if (to <= from) continue;
      // If a unit spans multiple source passages, attach the target side only on
      // the first source passage to avoid duplicating target sentences.
      final firstSourcePassage = u.source.map((s) => s.passage).reduce(math.min);
      final targetStretches = firstSourcePassage == passage
          ? _mergeStretches(other, [for (final t in u.target) (from: t.from, to: t.to)])
          : const <Stretch>[];
      out.add(AlignedLine((from: from, to: to), targetStretches));
    }
    return out;
  }

  /// Word links for [passage] of [source] into [translation], ordered by target
  /// token. Returns `null` if this stand-off document carries no word units.
  List<TextLink>? wordLinksFor(Pack source, int passage, Pack translation) {
    if (!hasWordLinks) return null;
    return _wordsBySource[passage] ?? const <TextLink>[];
  }

  /// First aligned target token for [sourceToken] (for continuous scroll /
  /// parallel navigation without destructive re-slicing).
  int? targetTokenFor(Pack source, int sourceToken, Pack target) {
    if (sourceToken < 0 || sourceToken >= source.tokenCount || target.tokenCount == 0) return null;
    final p = source.passageOf(sourceToken);
    final words = _wordsBySource[p];
    if (words != null) {
      for (final l in words) {
        if (l.source == sourceToken) return l.word;
      }
    }
    final sentences = _sentencesBySource[p];
    if (sentences != null) {
      for (final u in sentences) {
        final inside = u.source.any(
          (s) => s.passage == p && sourceToken >= s.from && sourceToken < s.to,
        );
        if (inside && u.target.isNotEmpty) return u.target.first.from;
      }
    }
    final stretches = partBesideFor(source, p, target);
    if (stretches != null && stretches.isNotEmpty) return stretches.first.from;
    return null;
  }

  static List<Stretch> _mergeStretches(Pack target, List<Stretch> raw) {
    if (raw.isEmpty) return const [];
    final sorted = [...raw]
      ..sort((a, b) => a.from != b.from ? a.from.compareTo(b.from) : a.to.compareTo(b.to));
    final merged = <Stretch>[];
    for (final s in sorted) {
      if (s.to <= s.from) continue;
      if (merged.isNotEmpty && s.from <= merged.last.to) {
        final last = merged.removeLast();
        merged.add((from: last.from, to: math.max(last.to, s.to)));
      } else {
        merged.add(s);
      }
    }
    // Split cleanly along target passage boundaries so native refs stay intact.
    final byPassage = <Stretch>[];
    for (final s in merged) {
      for (
        var q = target.passageOf(s.from);
        q < target.passageCount && target.start(q) < s.to;
        q++
      ) {
        final a = math.max(s.from, target.start(q));
        final b = math.min(s.to, target.end(q));
        if (b > a) byPassage.add((from: a, to: b));
      }
    }
    return byPassage;
  }
}

final _safeStandoffSegment = RegExp(r'^[A-Za-z0-9._:-]+$');
final _safeStandoffPairKeyPattern = RegExp(r'^[A-Za-z0-9._-]+__[A-Za-z0-9._-]+$');

/// Whether [editionId] is a valid, path-safe edition identifier for stand-off
/// alignment persistence.
bool isValidStandoffEditionId(String editionId) {
  final id = editionId.trim();
  if (id.isEmpty || id.length > 180) return false;
  if (id == '.' || id == '..' || id.contains('..')) return false;
  if (id.contains('/') || id.contains('\\') || id.contains('__')) return false;
  return _safeStandoffSegment.hasMatch(id);
}

/// Canonical, order-independent, filesystem-safe pair key for storing a
/// stand-off alignment between [editionA] and [editionB].
///
/// `(a, b)` and `(b, a)` always resolve to the exact same key because
/// [StandoffAlignment] hydrates both directions from a single exchange file.
String standoffPairKey(String editionA, String editionB) {
  final a = editionA.trim();
  final b = editionB.trim();
  if (!isValidStandoffEditionId(a)) {
    throw FormatException('Invalid stand-off alignment edition id "$editionA"');
  }
  if (!isValidStandoffEditionId(b)) {
    throw FormatException('Invalid stand-off alignment edition id "$editionB"');
  }
  if (a == b) {
    throw FormatException('Stand-off alignment requires two distinct editions ("$a")');
  }
  String sanitize(String id) => id.replaceAll(':', '_');
  final first = a.compareTo(b) <= 0 ? sanitize(a) : sanitize(b);
  final second = a.compareTo(b) <= 0 ? sanitize(b) : sanitize(a);
  return '${first}__$second';
}

/// Whether [key] is a valid canonical stand-off pair key produced by
/// [standoffPairKey].
bool isValidStandoffPairKey(String key) =>
    key.isNotEmpty &&
    key.length <= 370 &&
    !key.contains('..') &&
    _safeStandoffPairKeyPattern.hasMatch(key);

/// Structured provenance and unit-coverage summary of a stand-off
/// [AlignmentExchangeDocument].
class StandoffAlignmentSummary {
  const StandoffAlignmentSummary({
    required this.pairKey,
    required this.sourceEditionId,
    required this.targetEditionId,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.sourceRevision,
    required this.targetRevision,
    required this.modelId,
    required this.modelRevision,
    required this.totalUnits,
    required this.paragraphUnits,
    required this.sentenceUnits,
    required this.wordUnits,
    required this.unalignedUnits,
    required this.manyToManyUnits,
    required this.editorialUnits,
    required this.reviewedUnits,
    required this.automaticUnits,
    required this.isEditorial,
  });

  final String pairKey;
  final String sourceEditionId;
  final String targetEditionId;
  final String sourceLanguage;
  final String targetLanguage;
  final String sourceRevision;
  final String targetRevision;
  final String modelId;
  final String modelRevision;
  final int totalUnits;
  final int paragraphUnits;
  final int sentenceUnits;
  final int wordUnits;
  final int unalignedUnits;
  final int manyToManyUnits;
  final int editorialUnits;
  final int reviewedUnits;
  final int automaticUnits;
  final bool isEditorial;

  String get methodLabel => isEditorial ? 'standoff-editorial' : 'standoff-automatic';

  Map<String, Object?> toJson() => {
    'pair_key': pairKey,
    'source_edition_id': sourceEditionId,
    'target_edition_id': targetEditionId,
    if (sourceLanguage.isNotEmpty) 'source_language': sourceLanguage,
    if (targetLanguage.isNotEmpty) 'target_language': targetLanguage,
    if (sourceRevision.isNotEmpty) 'source_revision': sourceRevision,
    if (targetRevision.isNotEmpty) 'target_revision': targetRevision,
    if (modelId.isNotEmpty) 'model_id': modelId,
    if (modelRevision.isNotEmpty) 'model_revision': modelRevision,
    'method': methodLabel,
    'is_editorial': isEditorial,
    'total_units': totalUnits,
    'paragraph_units': paragraphUnits,
    'sentence_units': sentenceUnits,
    'word_units': wordUnits,
    'unaligned_units': unalignedUnits,
    'many_to_many_units': manyToManyUnits,
    'editorial_units': editorialUnits,
    'reviewed_units': reviewedUnits,
    'automatic_units': automaticUnits,
  };
}

/// Computes a provenance and granularity breakdown for [doc].
StandoffAlignmentSummary summarizeStandoffAlignment(AlignmentExchangeDocument doc) {
  final prov = doc.provenance;
  var paragraphs = 0;
  var sentences = 0;
  var words = 0;
  var unaligned = 0;
  var manyToMany = 0;
  var editorial = 0;
  var reviewed = 0;
  var automatic = 0;
  var anyAligned = false;
  var allEditorial = true;

  for (final u in doc.units) {
    switch (u.granularity) {
      case AlignmentGranularity.paragraph:
        paragraphs++;
      case AlignmentGranularity.sentence:
        sentences++;
      case AlignmentGranularity.word:
        words++;
    }
    if (u.isUnaligned) unaligned++;
    if (u.isManyToMany) manyToMany++;
    if (u.editedByReader || u.origin == AlignmentLinkOrigin.reviewed) {
      reviewed++;
    } else if (u.origin == AlignmentLinkOrigin.editorial) {
      editorial++;
    } else {
      automatic++;
    }
    if (!u.isUnaligned) {
      anyAligned = true;
      if (!u.editedByReader &&
          u.origin != AlignmentLinkOrigin.editorial &&
          u.origin != AlignmentLinkOrigin.reviewed) {
        allEditorial = false;
      }
    }
  }

  final key =
      isValidStandoffEditionId(prov.sourceEditionId) &&
          isValidStandoffEditionId(prov.targetEditionId) &&
          prov.sourceEditionId != prov.targetEditionId
      ? standoffPairKey(prov.sourceEditionId, prov.targetEditionId)
      : '';

  return StandoffAlignmentSummary(
    pairKey: key,
    sourceEditionId: prov.sourceEditionId,
    targetEditionId: prov.targetEditionId,
    sourceLanguage: prov.sourceLanguage,
    targetLanguage: prov.targetLanguage,
    sourceRevision: prov.sourceRevision,
    targetRevision: prov.targetRevision,
    modelId: prov.modelId,
    modelRevision: prov.modelRevision,
    totalUnits: doc.units.length,
    paragraphUnits: paragraphs,
    sentenceUnits: sentences,
    wordUnits: words,
    unalignedUnits: unaligned,
    manyToManyUnits: manyToMany,
    editorialUnits: editorial,
    reviewedUnits: reviewed,
    automaticUnits: automatic,
    isEditorial: anyAligned && allEditorial,
  );
}
