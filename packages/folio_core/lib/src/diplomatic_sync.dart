/// Page-synchronized diplomatic and normalized text with reversible character
/// offsets to ALTO/PAGE scan regions and reviewed early-print expansion
/// provenance (`SCH-07`).
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:math' as math;

import 'edition.dart';
import 'manuscript_apparatus.dart';
import 'pack.dart';

/// Pixel bounding box on a page scan (`x, y, width, height`).
typedef ScanRegionBox = ({double x, double y, double width, double height});

/// Provenance status of a token's normalization or abbreviation expansion.
enum ExpansionProvenance {
  /// Diplomatic and normalized forms are identical.
  unchanged,

  /// Expanded or normalized via a reviewed rule table or verified editorial
  /// annotation linked to a source register.
  reviewed,

  /// Supplied by an edition's `edition` layer or TEI `<choice><abbr>/<expan>`
  /// apparatus annotation.
  editorial,

  /// Produced by an unreviewed heuristic/automatic expansion rule.
  automatic,
}

/// One synchronized token linking exact UTF-16 character offsets in the
/// diplomatic view, exact UTF-16 character offsets in the normalized/expanded
/// view, expansion provenance, and its ALTO/PAGE or IIIF scan region (`SCH-07`).
class DiplomaticTokenSync {
  const DiplomaticTokenSync({
    required this.tokenIndex,
    required this.passageIndex,
    required this.ref,
    required this.diplomatic,
    required this.normalized,
    required this.diplomaticStart,
    required this.diplomaticEnd,
    required this.normalizedStart,
    required this.normalizedEnd,
    required this.provenance,
    this.expansionReason = '',
    this.expansionSource = '',
    this.folio = '',
    this.altoRegionId = '',
    this.scanRegion,
  });

  final int tokenIndex;
  final int passageIndex;
  final String ref;
  final String diplomatic;
  final String normalized;

  /// Inclusive start / exclusive end UTF-16 offsets in [DiplomaticPageSync.diplomaticText].
  final int diplomaticStart;
  final int diplomaticEnd;

  /// Inclusive start / exclusive end UTF-16 offsets in [DiplomaticPageSync.normalizedText].
  final int normalizedStart;
  final int normalizedEnd;

  final ExpansionProvenance provenance;
  final String expansionReason;
  final String expansionSource;
  final String folio;
  final String altoRegionId;
  final ScanRegionBox? scanRegion;

  /// Whether this token differs between diplomatic and normalized layers.
  bool get isExpanded => provenance != ExpansionProvenance.unchanged;

  Map<String, Object?> toJson() => {
    'tokenIndex': tokenIndex,
    'passageIndex': passageIndex,
    'ref': ref,
    'diplomatic': diplomatic,
    'normalized': normalized,
    'diplomaticSpan': [diplomaticStart, diplomaticEnd],
    'normalizedSpan': [normalizedStart, normalizedEnd],
    'provenance': provenance.name,
    if (expansionReason.isNotEmpty) 'expansionReason': expansionReason,
    if (expansionSource.isNotEmpty) 'expansionSource': expansionSource,
    if (folio.isNotEmpty) 'folio': folio,
    if (altoRegionId.isNotEmpty) 'altoRegionId': altoRegionId,
    if (scanRegion case final box?)
      'scanRegion': {'x': box.x, 'y': box.y, 'width': box.width, 'height': box.height},
  };
}

/// Page- or passage-level synchronization table between diplomatic text,
/// normalized/expanded text, and ALTO/PAGE or IIIF scan geometry (`SCH-07`).
class DiplomaticPageSync {
  const DiplomaticPageSync({
    required this.editionId,
    required this.folio,
    required this.image,
    required this.width,
    required this.height,
    required this.firstPassage,
    required this.lastPassage,
    required this.diplomaticText,
    required this.normalizedText,
    required this.tokens,
    this.scanNumber,
    this.printedFolio = '',
    this.canvas = '',
  });

  final String editionId;
  final String folio;
  final String image;
  final double? width;
  final double? height;
  final int firstPassage;
  final int lastPassage;
  final int? scanNumber;
  final String printedFolio;
  final String canvas;

  /// Exact diplomatic transcription preserving original spelling and signs.
  final String diplomaticText;

  /// Normalized/expanded reading text with reversible token offsets.
  final String normalizedText;

  /// Ordered token synchronization entries covering [firstPassage]..[lastPassage].
  final List<DiplomaticTokenSync> tokens;

  int get expandedCount => tokens.where((t) => t.isExpanded).length;

  int get reviewedExpansionCount =>
      tokens.where((t) => t.provenance == ExpansionProvenance.reviewed).length;

  /// Finds the token containing diplomatic UTF-16 [offset], or `null` if
  /// [offset] is out of range or falls outside any token span.
  DiplomaticTokenSync? diplomaticOffsetToToken(int offset) =>
      _findByOffset(offset, diplomatic: true);

  /// Finds the token containing normalized UTF-16 [offset], or `null` if
  /// [offset] is out of range or falls outside any token span.
  DiplomaticTokenSync? normalizedOffsetToToken(int offset) =>
      _findByOffset(offset, diplomatic: false);

  DiplomaticTokenSync? _findByOffset(int offset, {required bool diplomatic}) {
    if (offset < 0 || tokens.isEmpty) return null;
    var lo = 0, hi = tokens.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final t = tokens[mid];
      final start = diplomatic ? t.diplomaticStart : t.normalizedStart;
      final end = diplomatic ? t.diplomaticEnd : t.normalizedEnd;
      if (offset < start) {
        hi = mid - 1;
      } else if (offset >= end) {
        lo = mid + 1;
      } else {
        return t;
      }
    }
    return null;
  }

  /// Maps a diplomatic character slice `[start, end)` to the exact covering
  /// range in [normalizedText].
  ({int start, int end})? mapDiplomaticRangeToNormalized(int start, int end) =>
      _mapRange(start, end, diplomaticToNormalized: true);

  /// Maps a normalized character slice `[start, end)` back to the exact
  /// covering range in [diplomaticText].
  ({int start, int end})? mapNormalizedRangeToDiplomatic(int start, int end) =>
      _mapRange(start, end, diplomaticToNormalized: false);

  ({int start, int end})? _mapRange(int start, int end, {required bool diplomaticToNormalized}) {
    if (tokens.isEmpty || start < 0 || end < start) return null;
    final queryEnd = end == start ? start + 1 : end;
    int? outStart, outEnd;
    for (final t in tokens) {
      final srcStart = diplomaticToNormalized ? t.diplomaticStart : t.normalizedStart;
      final srcEnd = diplomaticToNormalized ? t.diplomaticEnd : t.normalizedEnd;
      if (srcEnd <= start) continue;
      if (srcStart >= queryEnd) break;
      final dstStart = diplomaticToNormalized ? t.normalizedStart : t.diplomaticStart;
      final dstEnd = diplomaticToNormalized ? t.normalizedEnd : t.diplomaticEnd;
      outStart = outStart == null ? dstStart : math.min(outStart, dstStart);
      outEnd = outEnd == null ? dstEnd : math.max(outEnd, dstEnd);
    }
    if (outStart == null || outEnd == null) return null;
    return (start: outStart, end: outEnd);
  }

  /// Computes the union scan bounding box covering all tokens overlapping
  /// diplomatic offsets `[start, end)`, or `null` if none carry scan geometry.
  ScanRegionBox? scanRegionForDiplomatic(int start, int end) =>
      _unionScanRegion(start, end, diplomatic: true);

  /// Computes the union scan bounding box covering all tokens overlapping
  /// normalized offsets `[start, end)`, or `null` if none carry scan geometry.
  ScanRegionBox? scanRegionForNormalized(int start, int end) =>
      _unionScanRegion(start, end, diplomatic: false);

  ScanRegionBox? _unionScanRegion(int start, int end, {required bool diplomatic}) {
    if (tokens.isEmpty || start < 0 || end < start) return null;
    final queryEnd = end == start ? start + 1 : end;
    double? minX, minY, maxX, maxY;
    for (final t in tokens) {
      final s = diplomatic ? t.diplomaticStart : t.normalizedStart;
      final e = diplomatic ? t.diplomaticEnd : t.normalizedEnd;
      if (e <= start) continue;
      if (s >= queryEnd) break;
      final box = t.scanRegion;
      if (box == null) continue;
      minX = minX == null ? box.x : math.min(minX, box.x);
      minY = minY == null ? box.y : math.min(minY, box.y);
      maxX = maxX == null ? box.x + box.width : math.max(maxX, box.x + box.width);
      maxY = maxY == null ? box.y + box.height : math.max(maxY, box.y + box.height);
    }
    if (minX == null || minY == null || maxX == null || maxY == null) return null;
    return (x: minX, y: minY, width: maxX - minX, height: maxY - minY);
  }

  /// Returns every token whose ALTO/PAGE or IIIF scan bounding box contains
  /// pixel point `(x, y)` (expanded by optional [tolerance]).
  List<DiplomaticTokenSync> tokensAtScanPoint(double x, double y, {double tolerance = 0.0}) {
    final out = <DiplomaticTokenSync>[];
    for (final t in tokens) {
      final box = t.scanRegion;
      if (box == null) continue;
      if (x >= box.x - tolerance &&
          x <= box.x + box.width + tolerance &&
          y >= box.y - tolerance &&
          y <= box.y + box.height + tolerance) {
        out.add(t);
      }
    }
    return out;
  }

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    if (folio.isNotEmpty) 'folio': folio,
    if (scanNumber != null) 'scanNumber': scanNumber,
    if (printedFolio.isNotEmpty) 'printedFolio': printedFolio,
    if (canvas.isNotEmpty) 'canvas': canvas,
    if (image.isNotEmpty) 'image': image,
    if (width != null) 'width': width,
    if (height != null) 'height': height,
    'firstPassage': firstPassage,
    'lastPassage': lastPassage,
    'diplomaticText': diplomaticText,
    'normalizedText': normalizedText,
    'expandedCount': expandedCount,
    'reviewedExpansionCount': reviewedExpansionCount,
    'tokens': [for (final t in tokens) t.toJson()],
  };
}

/// Synchronizes diplomatic text, normalized/expanded text, and ALTO/PAGE/IIIF
/// scan regions across passages `[firstPassage]..[lastPassage]` of [pack].
///
/// Reviewed [reviewedRules] (when supplied) take precedence over automatic
/// guesses and record [ExpansionProvenance.reviewed] with [expansionSource].
/// Existing TEI `<expan>` annotations and the pack's `edition` layer are
/// preserved with explicit provenance without mutating diplomatic base text.
DiplomaticPageSync synchronizeDiplomaticPassages(
  Pack pack,
  int firstPassage,
  int lastPassage, {
  List<AbbreviationRule> reviewedRules = const [],
  String expansionSource = '',
  String folio = '',
  String image = '',
  double? width,
  double? height,
  int? scanNumber,
  String printedFolio = '',
  String canvas = '',
}) {
  if (pack.passageCount == 0 ||
      firstPassage < 0 ||
      lastPassage < firstPassage ||
      lastPassage >= pack.passageCount) {
    return DiplomaticPageSync(
      editionId: pack.info.id,
      folio: folio,
      image: image,
      width: width,
      height: height,
      firstPassage: firstPassage,
      lastPassage: lastPassage,
      scanNumber: scanNumber,
      printedFolio: printedFolio,
      canvas: canvas,
      diplomaticText: '',
      normalizedText: '',
      tokens: const [],
    );
  }

  final text = pack.layer('text')!;
  final after = pack.layer('after')!;
  final edition = pack.layer(editionLayer);
  final defaultSource = expansionSource.isNotEmpty
      ? expansionSource
      : (pack.info.edition?.isNotEmpty == true ? pack.info.edition! : pack.info.title);

  // Pre-index line geometry and expansion annotations covering the token slice.
  final sliceStart = pack.start(firstPassage);
  final sliceEnd = pack.end(lastPassage);
  final lineByToken = <int, ({String region, ScanRegionBox? box})>{};
  final expanByToken = <int, Annotation>{};
  for (final a in pack.annotations) {
    if (a.end <= sliceStart || a.start >= sliceEnd) continue;
    if (a.type == 'line') {
      final box = _boxFromLineAnnotation(a.data);
      final region = a.data['region'] ?? '';
      if (box != null || region.isNotEmpty) {
        final lo = math.max(a.start, sliceStart);
        final hi = math.min(a.end, sliceEnd);
        for (var t = lo; t < hi; t++) {
          lineByToken[t] = (region: region, box: box);
        }
      }
    } else if (a.type == 'alternative' && a.data['kind'] == 'expansion') {
      final lo = math.max(a.start, sliceStart);
      final hi = math.min(a.end, sliceEnd);
      for (var t = lo; t < hi; t++) {
        expanByToken.putIfAbsent(t, () => a);
      }
    }
  }

  final dipBuf = StringBuffer();
  final normBuf = StringBuffer();
  final synced = <DiplomaticTokenSync>[];
  var resolvedFolio = folio;

  for (var p = firstPassage; p <= lastPassage; p++) {
    if (p > firstPassage) {
      dipBuf.write('\n');
      normBuf.write('\n');
    }
    final lead = pack.lead(p);
    if (lead.isNotEmpty) {
      dipBuf.write(lead);
      normBuf.write(lead);
    }
    final anchor = folioAnchorAt(pack, p);
    final passageFolio = anchor.folio.isNotEmpty
        ? anchor.folio
        : (folio.isNotEmpty ? folio : anchor.page);
    if (resolvedFolio.isEmpty && passageFolio.isNotEmpty) {
      resolvedFolio = passageFolio;
    }
    final fallbackBox = anchor.iiifRegion;
    final pStart = pack.start(p), pEnd = pack.end(p);
    for (var t = pStart; t < pEnd; t++) {
      final raw = text.value(t);
      final trailing = after.value(t);
      final (:form, :provenance, :reason, :source) = _resolveNormalizedToken(
        raw: raw,
        editionForm: edition?.value(t) ?? '',
        expanAnnotation: expanByToken[t],
        reviewedRules: reviewedRules,
        defaultSource: defaultSource,
      );

      final dStart = dipBuf.length;
      dipBuf.write(raw);
      final dEnd = dipBuf.length;

      final nStart = normBuf.length;
      normBuf.write(form);
      final nEnd = normBuf.length;

      final lineGeo = lineByToken[t];
      synced.add(
        DiplomaticTokenSync(
          tokenIndex: t,
          passageIndex: p,
          ref: pack.refs[p],
          diplomatic: raw,
          normalized: form,
          diplomaticStart: dStart,
          diplomaticEnd: dEnd,
          normalizedStart: nStart,
          normalizedEnd: nEnd,
          provenance: provenance,
          expansionReason: reason,
          expansionSource: source,
          folio: passageFolio,
          altoRegionId: lineGeo?.region ?? '',
          scanRegion: lineGeo?.box ?? fallbackBox,
        ),
      );

      if (trailing.isNotEmpty) {
        final isLastTokenOfPassage = t == pEnd - 1;
        final trimmed = isLastTokenOfPassage ? trailing.trimRight() : trailing;
        if (trimmed.isNotEmpty) {
          dipBuf.write(trimmed);
          normBuf.write(trimmed);
        }
      }
    }
  }

  return DiplomaticPageSync(
    editionId: pack.info.id,
    folio: resolvedFolio,
    image: image,
    width: width,
    height: height,
    firstPassage: firstPassage,
    lastPassage: lastPassage,
    scanNumber: scanNumber,
    printedFolio: printedFolio,
    canvas: canvas,
    diplomaticText: dipBuf.toString(),
    normalizedText: normBuf.toString(),
    tokens: List<DiplomaticTokenSync>.unmodifiable(synced),
  );
}

/// Synchronizes all pages of [pack] from its `page` annotations (or a single
/// page covering the whole pack when no `page` annotations are present).
List<DiplomaticPageSync> synchronizeDiplomaticPages(
  Pack pack, {
  List<AbbreviationRule> reviewedRules = const [],
  String expansionSource = '',
  String? folio,
  int? scanNumber,
  int? limit,
}) {
  if (pack.passageCount == 0) return const [];
  final pages = [
    for (final a in pack.annotations)
      if (a.type == 'page' && a.start < pack.tokenCount) a,
  ]..sort((a, b) => a.start.compareTo(b.start));

  if (pages.isEmpty) {
    if (folio != null || scanNumber != null) return const [];
    return [
      synchronizeDiplomaticPassages(
        pack,
        0,
        pack.passageCount - 1,
        reviewedRules: reviewedRules,
        expansionSource: expansionSource,
      ),
    ];
  }

  final out = <DiplomaticPageSync>[];
  final requestedFolio = folio?.toLowerCase();
  for (var i = 0; i < pages.length; i++) {
    final ann = pages[i];
    final label = ann.data['n'] ?? '${i + 1}';
    final printed = ann.data['printed_folio'] ?? '';
    final scan = int.tryParse(ann.data['scan'] ?? '');
    if (limit != null && out.length >= limit) break;
    if (requestedFolio != null &&
        label.toLowerCase() != requestedFolio &&
        printed.toLowerCase() != requestedFolio) {
      continue;
    }
    if (scanNumber != null && scanNumber != scan) continue;
    final firstPassage = pack.passageOf(ann.start);
    final nextStart = i + 1 < pages.length ? pages[i + 1].start : pack.tokenCount;
    final lastToken = (nextStart - 1).clamp(ann.start, pack.tokenCount - 1);
    final lastPassage = pack.passageOf(lastToken);
    final width = _positiveDouble(ann.data['width']);
    final height = _positiveDouble(ann.data['height']);
    out.add(
      synchronizeDiplomaticPassages(
        pack,
        firstPassage,
        lastPassage,
        reviewedRules: reviewedRules,
        expansionSource: expansionSource,
        folio: label,
        image: ann.data['image'] ?? '',
        width: width,
        height: height,
        scanNumber: scan,
        printedFolio: printed,
        canvas: ann.data['canvas'] ?? '',
      ),
    );
  }
  return List<DiplomaticPageSync>.unmodifiable(out);
}

({String form, ExpansionProvenance provenance, String reason, String source})
_resolveNormalizedToken({
  required String raw,
  required String editionForm,
  required Annotation? expanAnnotation,
  required List<AbbreviationRule> reviewedRules,
  required String defaultSource,
}) {
  // 1. Explicit reviewed abbreviation table rules (linked to a source register).
  if (reviewedRules.isNotEmpty) {
    var current = raw;
    final reasons = <String>[];
    for (final rule in reviewedRules) {
      final next = rule.apply(current);
      if (next != current) {
        current = next;
        reasons.add(rule.reason);
      }
    }
    if (current != raw) {
      return (
        form: current,
        provenance: ExpansionProvenance.reviewed,
        reason: reasons.join('; '),
        source: defaultSource,
      );
    }
  }

  // 2. TEI/editorial <choice><abbr>/<expan> annotation.
  if (expanAnnotation != null) {
    final expanded = (expanAnnotation.data['text'] ?? '').trim();
    if (expanded.isNotEmpty && expanded != raw) {
      final status = (expanAnnotation.data['status'] ?? '').toLowerCase();
      final provenance = switch (status) {
        'reviewed' || 'verified' => ExpansionProvenance.reviewed,
        'automatic' || 'candidate' => ExpansionProvenance.automatic,
        _ => ExpansionProvenance.editorial,
      };
      final source = (expanAnnotation.data['source'] ?? '').isNotEmpty
          ? expanAnnotation.data['source']!
          : defaultSource;
      return (
        form: expanded,
        provenance: provenance,
        reason: expanAnnotation.data['reason'] ?? 'TEI <expan>',
        source: source,
      );
    }
  }

  // 3. Pack's `edition` layer (pre-computed editorial/normalized reading).
  if (editionForm.isNotEmpty && editionForm != raw) {
    return (
      form: editionForm,
      provenance: ExpansionProvenance.editorial,
      reason: 'edition layer',
      source: defaultSource,
    );
  }

  return (form: raw, provenance: ExpansionProvenance.unchanged, reason: '', source: '');
}

ScanRegionBox? _boxFromLineAnnotation(Map<String, String> data) {
  final bbox = data['bbox'];
  if (bbox != null && bbox.isNotEmpty) {
    final parsed = parseIiifRegion(bbox);
    if (parsed != null) return parsed;
  }
  final poly = data['polygon'] ?? data['baseline'];
  if (poly == null || poly.trim().isEmpty) return null;
  double? minX, minY, maxX, maxY;
  for (final pair in poly.trim().split(RegExp(r'\s+'))) {
    final parts = pair.split(',');
    if (parts.length != 2) continue;
    final x = double.tryParse(parts[0]);
    final y = double.tryParse(parts[1]);
    if (x == null || y == null || !x.isFinite || !y.isFinite) continue;
    minX = minX == null ? x : math.min(minX, x);
    minY = minY == null ? y : math.min(minY, y);
    maxX = maxX == null ? x : math.max(maxX, x);
    maxY = maxY == null ? y : math.max(maxY, y);
  }
  if (minX == null || minY == null || maxX == null || maxY == null) return null;
  final w = maxX - minX, h = maxY - minY;
  if (w <= 0 || h <= 0) return null;
  return (x: minX, y: minY, width: w, height: h);
}

double? _positiveDouble(String? raw) {
  final n = double.tryParse(raw ?? '');
  return n != null && n.isFinite && n > 0 ? n : null;
}

/// Reviewed conservative early-print typographic normalization rules (long-s,
/// standard typographic ligatures, Latin diphthongs, and early-modern German
/// superscript-e umlauts) (`SCH-07`).
List<AbbreviationRule> reviewedEarlyPrintExpansionRules() => [
  AbbreviationRule(pattern: 'ſ', expansion: 's', note: 'long-s'),
  AbbreviationRule(pattern: 'ﬀ', expansion: 'ff', note: 'ligature ff'),
  AbbreviationRule(pattern: 'ﬁ', expansion: 'fi', note: 'ligature fi'),
  AbbreviationRule(pattern: 'ﬂ', expansion: 'fl', note: 'ligature fl'),
  AbbreviationRule(pattern: 'ﬃ', expansion: 'ffi', note: 'ligature ffi'),
  AbbreviationRule(pattern: 'ﬄ', expansion: 'ffl', note: 'ligature ffl'),
  AbbreviationRule(pattern: 'ﬅ', expansion: 'st', note: 'ligature long-s t'),
  AbbreviationRule(pattern: 'ﬆ', expansion: 'st', note: 'ligature st'),
  AbbreviationRule(pattern: 'æ', expansion: 'ae', note: 'ligature ae'),
  AbbreviationRule(pattern: 'œ', expansion: 'oe', note: 'ligature oe'),
  AbbreviationRule(pattern: 'Æ', expansion: 'Ae', note: 'ligature AE'),
  AbbreviationRule(pattern: 'Œ', expansion: 'Oe', note: 'ligature OE'),
  AbbreviationRule(pattern: 'aͤ', expansion: 'ä', note: 'early-print superscript-e umlaut ä'),
  AbbreviationRule(pattern: 'oͤ', expansion: 'ö', note: 'early-print superscript-e umlaut ö'),
  AbbreviationRule(pattern: 'uͤ', expansion: 'ü', note: 'early-print superscript-e umlaut ü'),
  AbbreviationRule(pattern: '&', expansion: 'et', kind: AbbreviationKind.token, note: 'ampersand'),
];

/// Reviewed medieval & incunabula Latin abbreviation expansion register
/// extending [reviewedEarlyPrintExpansionRules] with Cappelli-standard
/// scholastic contractions (`SCH-07`).
List<AbbreviationRule> reviewedMedievalExpansionRules() => [
  ...reviewedEarlyPrintExpansionRules(),
  AbbreviationRule(pattern: 'ꝑ', expansion: 'per', note: 'barred p (per)'),
  AbbreviationRule(pattern: 'ꝓ', expansion: 'pro', note: 'hooked p (pro)'),
  AbbreviationRule(pattern: 'ꝯ', expansion: 'con', note: 'con- prefix sign'),
  AbbreviationRule(pattern: 'ꝝ', expansion: 'rum', note: 'crossed r (-rum)'),
  AbbreviationRule(
    pattern: 'ꝙ',
    expansion: 'quod',
    kind: AbbreviationKind.token,
    note: 'crossed q (quod)',
  ),
  AbbreviationRule(
    pattern: 'ꝗ',
    expansion: 'qui',
    kind: AbbreviationKind.token,
    note: 'barred q (qui)',
  ),
  AbbreviationRule(
    pattern: 'ꝫ',
    expansion: 'et',
    kind: AbbreviationKind.token,
    note: 'Tironian et',
  ),
  AbbreviationRule(
    pattern: '⁊',
    expansion: 'et',
    kind: AbbreviationKind.token,
    note: 'Tironian et',
  ),
  AbbreviationRule(
    pattern: 'q̃',
    expansion: 'quae',
    kind: AbbreviationKind.token,
    note: 'q-tilde (quae)',
  ),
  AbbreviationRule(
    pattern: 'q̄',
    expansion: 'quae',
    kind: AbbreviationKind.token,
    note: 'q-macron (quae)',
  ),
  AbbreviationRule(
    pattern: 'ē',
    expansion: 'est',
    kind: AbbreviationKind.token,
    note: 'macron e (est)',
  ),
  AbbreviationRule(
    pattern: 'ēē',
    expansion: 'esse',
    kind: AbbreviationKind.token,
    note: 'double macron e (esse)',
  ),
  AbbreviationRule(
    pattern: 'ñ',
    expansion: 'non',
    kind: AbbreviationKind.token,
    note: 'n-tilde (non)',
  ),
  AbbreviationRule(
    pattern: 'cũ',
    expansion: 'cum',
    kind: AbbreviationKind.token,
    note: 'c-u-tilde (cum)',
  ),
  AbbreviationRule(
    pattern: 'vñ',
    expansion: 'unde',
    kind: AbbreviationKind.token,
    note: 'v-n-tilde (unde)',
  ),
  AbbreviationRule(
    pattern: 'sʒ',
    expansion: 'sed',
    kind: AbbreviationKind.token,
    note: 'sed contraction',
  ),
  AbbreviationRule(
    pattern: 'p̃',
    expansion: 'prae',
    kind: AbbreviationKind.token,
    note: 'p-tilde (prae)',
  ),
  AbbreviationRule(
    pattern: 'g°',
    expansion: 'ergo',
    kind: AbbreviationKind.token,
    note: 'g-ring (ergo)',
  ),
  AbbreviationRule(
    pattern: 'igʳ',
    expansion: 'igitur',
    kind: AbbreviationKind.token,
    note: 'igitur contraction',
  ),
  AbbreviationRule(
    pattern: 'tñ',
    expansion: 'tamen',
    kind: AbbreviationKind.token,
    note: 'tamen contraction',
  ),
  AbbreviationRule(
    pattern: 'dñs',
    expansion: 'dominus',
    kind: AbbreviationKind.token,
    note: 'nomen sacrum dominus',
  ),
  AbbreviationRule(
    pattern: 'iħs',
    expansion: 'Iesus',
    kind: AbbreviationKind.token,
    note: 'nomen sacrum Iesus',
  ),
  AbbreviationRule(
    pattern: 'xps',
    expansion: 'Christus',
    kind: AbbreviationKind.token,
    note: 'nomen sacrum Christus',
  ),
  AbbreviationRule(
    pattern: 'scʒ',
    expansion: 'scilicet',
    kind: AbbreviationKind.token,
    note: 'scilicet contraction',
  ),
  AbbreviationRule(
    pattern: r'ā$',
    expansion: 'am',
    kind: AbbreviationKind.regex,
    note: 'final nasal a-macron',
  ),
  AbbreviationRule(
    pattern: r'ũ$',
    expansion: 'um',
    kind: AbbreviationKind.regex,
    note: 'final nasal u-tilde',
  ),
  AbbreviationRule(
    pattern: r'ū$',
    expansion: 'um',
    kind: AbbreviationKind.regex,
    note: 'final nasal u-macron',
  ),
];

/// Aggregate verification summary over one or more [DiplomaticPageSync] pages (`SCH-07`).
class DiplomaticSyncSummary {
  const DiplomaticSyncSummary({
    required this.pageCount,
    required this.tokenCount,
    required this.expandedCount,
    required this.tokensWithScanGeometry,
    required this.countsByProvenance,
    required this.offsetVerificationErrors,
  });

  final int pageCount;
  final int tokenCount;
  final int expandedCount;
  final int tokensWithScanGeometry;
  final Map<ExpansionProvenance, int> countsByProvenance;
  final List<String> offsetVerificationErrors;

  double get scanGeometryCoverage => tokenCount == 0 ? 0.0 : tokensWithScanGeometry / tokenCount;
  bool get offsetsVerified => offsetVerificationErrors.isEmpty;

  Map<String, Object?> toJson() => {
    'pageCount': pageCount,
    'tokenCount': tokenCount,
    'expandedCount': expandedCount,
    'tokensWithScanGeometry': tokensWithScanGeometry,
    'scanGeometryCoverage': double.parse(scanGeometryCoverage.toStringAsFixed(4)),
    'offsetsVerified': offsetsVerified,
    'countsByProvenance': {for (final e in countsByProvenance.entries) e.key.name: e.value},
    if (offsetVerificationErrors.isNotEmpty) 'offsetVerificationErrors': offsetVerificationErrors,
  };
}

/// Verifies every token's diplomatic/normalized UTF-16 slice alignment and
/// reversible offset lookup on [page], returning any discrepancies (empty list
/// means 100% verified) (`SCH-07`).
List<String> verifyDiplomaticOffsets(DiplomaticPageSync page) {
  final errors = <String>[];
  for (final t in page.tokens) {
    if (t.diplomaticStart < 0 ||
        t.diplomaticEnd > page.diplomaticText.length ||
        t.diplomaticEnd < t.diplomaticStart) {
      errors.add(
        'Token ${t.tokenIndex}: invalid diplomatic span [${t.diplomaticStart}, ${t.diplomaticEnd})',
      );
      continue;
    }
    final dipSlice = page.diplomaticText.substring(t.diplomaticStart, t.diplomaticEnd);
    if (dipSlice != t.diplomatic) {
      errors.add('Token ${t.tokenIndex}: diplomatic slice "$dipSlice" != "${t.diplomatic}"');
    }
    if (t.normalizedStart < 0 ||
        t.normalizedEnd > page.normalizedText.length ||
        t.normalizedEnd < t.normalizedStart) {
      errors.add(
        'Token ${t.tokenIndex}: invalid normalized span [${t.normalizedStart}, ${t.normalizedEnd})',
      );
      continue;
    }
    final normSlice = page.normalizedText.substring(t.normalizedStart, t.normalizedEnd);
    if (normSlice != t.normalized) {
      errors.add('Token ${t.tokenIndex}: normalized slice "$normSlice" != "${t.normalized}"');
    }
    if (t.diplomaticEnd > t.diplomaticStart) {
      final mapped = page.mapDiplomaticRangeToNormalized(t.diplomaticStart, t.diplomaticEnd);
      if (mapped == null || mapped.start != t.normalizedStart || mapped.end != t.normalizedEnd) {
        errors.add('Token ${t.tokenIndex}: diplomatic→normalized mapping mismatch');
      }
      final back = page.mapNormalizedRangeToDiplomatic(t.normalizedStart, t.normalizedEnd);
      if (back == null || back.start != t.diplomaticStart || back.end != t.diplomaticEnd) {
        errors.add('Token ${t.tokenIndex}: normalized→diplomatic round-trip mismatch');
      }
    }
  }
  return errors;
}

/// Computes an aggregate [DiplomaticSyncSummary] across [pages], running
/// [verifyDiplomaticOffsets] on every page (`SCH-07`).
DiplomaticSyncSummary summarizeDiplomaticSync(List<DiplomaticPageSync> pages) {
  var tokens = 0;
  var expanded = 0;
  var withGeo = 0;
  final byProv = <ExpansionProvenance, int>{};
  final errors = <String>[];
  for (final page in pages) {
    tokens += page.tokens.length;
    expanded += page.expandedCount;
    for (final t in page.tokens) {
      if (t.scanRegion != null) withGeo++;
      byProv[t.provenance] = (byProv[t.provenance] ?? 0) + 1;
    }
    for (final err in verifyDiplomaticOffsets(page)) {
      errors.add('${page.folio.isNotEmpty ? 'fol. ${page.folio}: ' : ''}$err');
    }
  }
  return DiplomaticSyncSummary(
    pageCount: pages.length,
    tokenCount: tokens,
    expandedCount: expanded,
    tokensWithScanGeometry: withGeo,
    countsByProvenance: Map<ExpansionProvenance, int>.unmodifiable(byProv),
    offsetVerificationErrors: List<String>.unmodifiable(errors),
  );
}

String _dipTsvCell(String raw) =>
    raw.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

String _dipMdEsc(String raw) =>
    raw.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Serializes synchronized diplomatic and normalized [pages] to UTF-8 TSV with
/// folio/scan anchors, expansion counts, and reversible offset verification
/// status (`SCH-07`).
String exportDiplomaticSyncTsv(List<DiplomaticPageSync> pages) {
  final out = StringBuffer(
    'edition_id\tfolio\tscan_number\tfirst_passage\tlast_passage\ttoken_count\t'
    'expanded_count\treviewed_expansion_count\toffsets_verified\tdiplomatic_text\tnormalized_text\n',
  );
  for (final p in pages) {
    final verified = verifyDiplomaticOffsets(p).isEmpty;
    out.writeln(
      [
        _dipTsvCell(p.editionId),
        _dipTsvCell(p.printedFolio.isNotEmpty ? p.printedFolio : p.folio),
        p.scanNumber == null ? '' : '${p.scanNumber}',
        '${p.firstPassage}',
        '${p.lastPassage}',
        '${p.tokens.length}',
        '${p.expandedCount}',
        '${p.reviewedExpansionCount}',
        verified ? 'yes' : 'no',
        _dipTsvCell(p.diplomaticText),
        _dipTsvCell(p.normalizedText),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats synchronized diplomatic and normalized [pages] as a side-by-side
/// Markdown report with aggregate offset verification counts (`SCH-07`).
String exportDiplomaticSyncMarkdown(List<DiplomaticPageSync> pages) {
  final summary = summarizeDiplomaticSync(pages);
  final out = StringBuffer()
    ..writeln('# Diplomatic / Normalized Synchronization Report')
    ..writeln()
    ..writeln(
      '- Pages: **${summary.pageCount}** · Tokens: **${summary.tokenCount}** · '
      'Expanded: **${summary.expandedCount}** · Offsets verified: **${summary.offsetsVerified}** · '
      'Scan geometry: **${(summary.scanGeometryCoverage * 100).toStringAsFixed(0)}%**',
    )
    ..writeln();
  if (pages.isEmpty) {
    out.writeln('_No synchronized pages._');
    return out.toString();
  }
  out
    ..writeln('| Folio / Scan | Expanded | Verified | Diplomatic | Normalized |')
    ..writeln('|---|---:|---|---|---|');
  for (final p in pages) {
    final folioLabel = p.printedFolio.isNotEmpty ? p.printedFolio : p.folio;
    final loc = [
      if (folioLabel.isNotEmpty) 'fol. $folioLabel',
      if (p.scanNumber != null) 'scan ${p.scanNumber}',
      if (folioLabel.isEmpty && p.scanNumber == null) p.editionId,
    ].join(' · ');
    final verified = verifyDiplomaticOffsets(p).isEmpty ? 'yes' : 'no';
    out.writeln(
      '| ${_dipMdEsc(loc)} | ${p.expandedCount}/${p.tokens.length} | $verified | '
      '${_dipMdEsc(p.diplomaticText)} | ${_dipMdEsc(p.normalizedText)} |',
    );
  }
  return out.toString();
}
