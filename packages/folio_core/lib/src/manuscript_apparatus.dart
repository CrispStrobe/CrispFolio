/// Parallel manuscript, print, and critical-edition apparatus extraction and
/// variant classification without mutating the base diplomatic text (`MED-32`,
/// `SCH-09`).
///
/// Pure Dart, no `dart:io`.
library;

import 'fold.dart';
import 'pack.dart';

/// Scholarly classification of a textual variant or editorial intervention.
enum VariantKind {
  /// Witness omits the base lemma text.
  omission,

  /// Witness adds words not present in the base text (zero-width insertion or
  /// `<add>`).
  addition,

  /// Witness substitutes a different reading (different words).
  substitution,

  /// Witness reorders the same words (word-order transposition).
  transposition,

  /// Reading differs only in spelling, case, punctuation, or diacritics.
  orthography,

  /// Abbreviation expansion (`<choice><abbr>…<expan>`).
  expansion,

  /// Editorial correction or regularisation (`<corr>`, `<reg>`).
  correction,

  /// Physical loss or lacuna (`<gap>`, `<supplied>`).
  lacuna,

  /// Paleographically uncertain reading (`<unclear>`, `doubt`).
  unclear,
}

/// Folio, column, and IIIF canvas/region anchor associated with a passage or variant.
class FolioAnchor {
  const FolioAnchor({
    this.folio = '',
    this.column = '',
    this.canvas = '',
    this.manifest = '',
    this.page = '',
    this.region = '',
  });

  final String folio;
  final String column;
  final String canvas;
  final String manifest;
  final String page;

  /// Optional IIIF region selector (`x,y,w,h` or `#xywh=x,y,w,h`).
  final String region;

  bool get isEmpty =>
      folio.isEmpty &&
      column.isEmpty &&
      canvas.isEmpty &&
      manifest.isEmpty &&
      page.isEmpty &&
      region.isEmpty;

  /// Parsed pixel bounding box from [region] or a `#xywh=x,y,w,h` fragment on
  /// [canvas], or `null` if none is present or valid (`MED-32`).
  ({double x, double y, double width, double height})? get iiifRegion =>
      parseIiifRegion(region.isNotEmpty ? region : canvas);

  String get citation {
    final parts = <String>[
      if (folio.isNotEmpty) 'fol. $folio',
      if (column.isNotEmpty) 'col. $column',
      if (folio.isEmpty && page.isNotEmpty) 'p. $page',
    ];
    return parts.join(', ');
  }

  Map<String, Object?> toJson() => {
    if (folio.isNotEmpty) 'folio': folio,
    if (column.isNotEmpty) 'column': column,
    if (canvas.isNotEmpty) 'canvas': canvas,
    if (manifest.isNotEmpty) 'manifest': manifest,
    if (page.isNotEmpty) 'page': page,
    if (region.isNotEmpty) 'region': region,
  };
}

/// Parses an IIIF `#xywh=x,y,w,h` fragment or bare `x,y,w,h` coordinate string
/// into positive pixel geometry, returning `null` if absent or malformed.
({double x, double y, double width, double height})? parseIiifRegion(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final m = _iiifXywhRe.firstMatch(trimmed);
  final coords = m != null ? m[1]! : trimmed;
  final parts = coords.split(',');
  if (parts.length != 4) return null;
  final x = double.tryParse(parts[0].trim());
  final y = double.tryParse(parts[1].trim());
  final w = double.tryParse(parts[2].trim());
  final h = double.tryParse(parts[3].trim());
  if (x == null ||
      y == null ||
      w == null ||
      h == null ||
      !x.isFinite ||
      !y.isFinite ||
      !w.isFinite ||
      !h.isFinite ||
      w <= 0 ||
      h <= 0) {
    return null;
  }
  return (x: x, y: y, width: w, height: h);
}

final _iiifXywhRe = RegExp(r'(?:#|&|\?)xywh=([0-9.\-+,\s]+)', caseSensitive: false);

/// One structured apparatus entry attached to a token span `[start, end)` of
/// a passage without altering the underlying diplomatic tokens.
class ApparatusEntry {
  const ApparatusEntry({
    required this.type,
    required this.kind,
    required this.start,
    required this.end,
    required this.lemma,
    required this.reading,
    required this.witnesses,
    this.note = '',
    this.certainty = 'attested',
    this.anchor = const FolioAnchor(),
  });

  /// Underlying `Annotation.type` (`reading`, `alternative`, `deleted`, etc.).
  final String type;

  /// Classified scholarly variant kind (`MED-32` / `SCH-09`).
  final VariantKind kind;

  /// Inclusive start token index in the pack.
  final int start;

  /// Exclusive end token index in the pack (`start == end` for insertions).
  final int end;

  /// Diplomatic base text in the pack at `[start, end)`.
  final String lemma;

  /// Variant reading, expansion, or editorial text (empty for omissions).
  final String reading;

  /// Witness sigla (`#A`, `B`, etc.) parsed from `wit` / `source` attributes.
  final List<String> witnesses;

  /// Optional editorial note or reason.
  final String note;

  /// `'attested'`, `'uncertain'`, or `'editorial'`.
  final String certainty;

  /// Nearest preceding or enclosing folio/column/IIIF canvas anchor.
  final FolioAnchor anchor;

  Map<String, Object?> toJson() => {
    'type': type,
    'kind': kind.name,
    'start': start,
    'end': end,
    'lemma': lemma,
    'reading': reading,
    if (witnesses.isNotEmpty) 'witnesses': witnesses,
    if (note.isNotEmpty) 'note': note,
    'certainty': certainty,
    if (!anchor.isEmpty) 'anchor': anchor.toJson(),
  };
}

/// Side-by-side alignment of a passage across manuscript, print, and critical
/// witnesses, preserving each edition's own text and apparatus without merging
/// variants into any base text.
class WitnessParallelView {
  const WitnessParallelView({
    required this.ref,
    required this.witnesses,
    required this.divergences,
  });

  final String ref;
  final List<WitnessSnapshot> witnesses;
  final List<WitnessDivergence> divergences;
}

/// One witness's diplomatic text, optional expanded view, folio anchor, and
/// apparatus entries for a single passage.
class WitnessSnapshot {
  const WitnessSnapshot({
    required this.editionId,
    required this.title,
    required this.language,
    required this.ref,
    required this.diplomaticText,
    required this.expandedText,
    required this.apparatus,
    required this.anchor,
  });

  final String editionId;
  final String title;
  final String language;
  final String ref;
  final String diplomaticText;
  final String expandedText;
  final List<ApparatusEntry> apparatus;
  final FolioAnchor anchor;
}

/// A detected divergence between the primary witness and a compared witness.
class WitnessDivergence {
  const WitnessDivergence({
    required this.witnessId,
    required this.kind,
    required this.baseText,
    required this.witnessText,
  });

  final String witnessId;
  final VariantKind kind;
  final String baseText;
  final String witnessText;
}

const _apparatusTypes = {
  'reading',
  'alternative',
  'deleted',
  'added',
  'supplied',
  'unclear',
  'gap',
  'doubt',
};

final _anchorIndexCache = Expando<_AnchorIndex>('folioAnchorIndex');
final _witnessSplitRe = RegExp(r'[\s,]+');
final _nonWordRe = RegExp(r'[^\p{L}\p{N}\s]+', unicode: true);
final _whitespaceRe = RegExp(r'\s+');

class _AnchorIndex {
  const _AnchorIndex.empty() : starts = const [], anchors = const [], fallback = null;
  const _AnchorIndex.monotonic(this.starts, this.anchors) : fallback = null;
  const _AnchorIndex.unsorted(this.fallback) : starts = const [], anchors = const [];

  final List<int> starts;
  final List<FolioAnchor> anchors;
  final List<Annotation>? fallback;
}

({String folio, String column, String canvas, String manifest, String page, String region})
_applyAnchorMark(
  Annotation a,
  String folio,
  String column,
  String canvas,
  String manifest,
  String page,
  String region,
) {
  if (a.type == 'page') {
    final f = a.data['folio'] ?? a.data['n'] ?? '';
    if (f.isNotEmpty) folio = f;
    final col = a.data['column'] ?? a.data['cb'] ?? '';
    if (col.isNotEmpty) column = col;
    final can = a.data['canvas'] ?? a.data['facs'] ?? '';
    if (can.isNotEmpty) canvas = can;
    final man = a.data['manifest'] ?? '';
    if (man.isNotEmpty) manifest = man;
    final n = a.data['n'] ?? '';
    if (n.isNotEmpty && a.data['folio'] == null) page = n;
    final reg = a.data['xywh'] ?? a.data['region'] ?? '';
    if (reg.isNotEmpty) region = reg;
  } else if (a.type == 'milestone') {
    final unit = (a.data['unit'] ?? '').toLowerCase();
    final n = a.data['n'] ?? '';
    if (n.isNotEmpty) {
      if (unit == 'folio' || unit == 'pb' || unit == 'leaf') {
        folio = n;
      } else if (unit == 'column' || unit == 'cb' || unit == 'col') {
        column = n;
      } else if (unit == 'page' || unit == 'p') {
        page = n;
      }
      final can = a.data['facs'] ?? a.data['canvas'] ?? '';
      if (can.isNotEmpty) canvas = can;
      final reg = a.data['xywh'] ?? a.data['region'] ?? '';
      if (reg.isNotEmpty) region = reg;
    }
  }
  return (
    folio: folio,
    column: column,
    canvas: canvas,
    manifest: manifest,
    page: page,
    region: region,
  );
}

_AnchorIndex _anchorIndexFor(Pack pack) {
  final cached = _anchorIndexCache[pack];
  if (cached != null) return cached;
  final marks = <Annotation>[];
  var monotonic = true;
  var prevStart = -1;
  for (final a in pack.annotations) {
    if (a.type != 'page' && a.type != 'milestone') continue;
    if (marks.isNotEmpty && a.start < prevStart) monotonic = false;
    prevStart = a.start;
    marks.add(a);
  }
  final _AnchorIndex index;
  if (marks.isEmpty) {
    index = const _AnchorIndex.empty();
  } else if (!monotonic) {
    index = _AnchorIndex.unsorted(marks);
  } else {
    final starts = <int>[];
    final anchors = <FolioAnchor>[];
    var folio = '', column = '', canvas = '', manifest = '', page = '', region = '';
    for (final a in marks) {
      final next = _applyAnchorMark(a, folio, column, canvas, manifest, page, region);
      folio = next.folio;
      column = next.column;
      canvas = next.canvas;
      manifest = next.manifest;
      page = next.page;
      region = next.region;
      final anchor = FolioAnchor(
        folio: folio,
        column: column,
        canvas: canvas,
        manifest: manifest,
        page: page,
        region: region,
      );
      if (starts.isNotEmpty && starts.last == a.start) {
        anchors[anchors.length - 1] = anchor;
      } else {
        starts.add(a.start);
        anchors.add(anchor);
      }
    }
    index = _AnchorIndex.monotonic(starts, anchors);
  }
  _anchorIndexCache[pack] = index;
  return index;
}

/// Resolves the folio, column, page, and IIIF canvas/region anchor active at
/// token [tokenIndex] in [pack] from `page` and `milestone` annotations.
FolioAnchor folioAnchorAt(Pack pack, int tokenIndex) {
  final index = _anchorIndexFor(pack);
  final fallback = index.fallback;
  if (fallback != null) {
    var folio = '', column = '', canvas = '', manifest = '', page = '', region = '';
    for (final a in fallback) {
      if (a.start > tokenIndex) continue;
      final next = _applyAnchorMark(a, folio, column, canvas, manifest, page, region);
      folio = next.folio;
      column = next.column;
      canvas = next.canvas;
      manifest = next.manifest;
      page = next.page;
      region = next.region;
    }
    return FolioAnchor(
      folio: folio,
      column: column,
      canvas: canvas,
      manifest: manifest,
      page: page,
      region: region,
    );
  }
  final starts = index.starts;
  if (starts.isEmpty || tokenIndex < starts.first) return const FolioAnchor();
  var low = 0, high = starts.length;
  while (low < high) {
    final mid = (low + high) >> 1;
    if (starts[mid] <= tokenIndex) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return low == 0 ? const FolioAnchor() : index.anchors[low - 1];
}

/// Whether [passage] in [pack] carries at least one structured TEI apparatus
/// annotation, without constructing [ApparatusEntry] objects or resolving folio
/// anchors.
bool hasApparatus(Pack pack, int passage) {
  for (final a in pack.annotationsOf(passage)) {
    if (_apparatusTypes.contains(a.type)) return true;
  }
  return false;
}

/// Extracts all structured TEI apparatus entries (`reading`, `alternative`,
/// `deleted`, `added`, `supplied`, `unclear`, `gap`, `doubt`) for [passage] in
/// [pack] without altering the diplomatic base tokens.
List<ApparatusEntry> extractApparatus(Pack pack, int passage) {
  final lang = pack.info.language;
  final out = <ApparatusEntry>[];
  for (final a in pack.annotationsOf(passage)) {
    if (!_apparatusTypes.contains(a.type)) {
      continue;
    }
    final lemma = a.end > a.start ? pack.text(a.start, a.end).trim() : '';
    final reading = (a.data['text'] ?? '').trim();
    final witnesses = _parseWitnesses(a.data['wit'] ?? a.data['source'] ?? '');
    final kind = _classifyVariant(a, lemma, reading, lang);
    final rawCert = (a.data['cert'] ?? a.data['certainty'] ?? '').trim().toLowerCase();
    final certainty =
        rawCert == 'low' || rawCert == 'medium' || rawCert == 'unknown' || rawCert == 'uncertain'
        ? 'uncertain'
        : switch (kind) {
            VariantKind.unclear || VariantKind.lacuna => 'uncertain',
            VariantKind.expansion || VariantKind.correction => 'editorial',
            _ => 'attested',
          };
    out.add(
      ApparatusEntry(
        type: a.type,
        kind: kind,
        start: a.start,
        end: a.end,
        lemma: lemma,
        reading: reading,
        witnesses: witnesses,
        note: (a.data['note'] ?? a.data['reason'] ?? '').trim(),
        certainty: certainty,
        anchor: folioAnchorAt(pack, a.start),
      ),
    );
  }
  return out;
}

/// Whether two [ApparatusEntry] spans overlap on at least one token (or occupy
/// the same zero-width insertion point, or insert strictly inside the other span).
bool apparatusEntriesOverlap(ApparatusEntry a, ApparatusEntry b) {
  final aEmpty = a.end <= a.start;
  final bEmpty = b.end <= b.start;
  if (aEmpty && bEmpty) return a.start == b.start;
  if (aEmpty) return b.start < a.start && a.start < b.end;
  if (bEmpty) return a.start < b.start && b.start < a.end;
  return a.start < b.end && b.start < a.end;
}

/// Returns the indices of all entries in [entries] that overlap at least one
/// other apparatus entry (`SCH-09`).
Set<int> overlappingApparatusIndices(List<ApparatusEntry> entries) {
  final overlapping = <int>{};
  for (var i = 0; i < entries.length; i++) {
    for (var j = i + 1; j < entries.length; j++) {
      if (apparatusEntriesOverlap(entries[i], entries[j])) {
        overlapping.add(i);
        overlapping.add(j);
      }
    }
  }
  return overlapping;
}

/// Returns every entry in [entries] whose token span overlaps at least one
/// other entry (including two insertions at the same token boundary or an
/// insertion strictly inside a multi-token reading).
List<ApparatusEntry> overlappingApparatus(List<ApparatusEntry> entries) {
  final indices = overlappingApparatusIndices(entries);
  return [
    for (var i = 0; i < entries.length; i++)
      if (indices.contains(i)) entries[i],
  ];
}

/// Filters [entries] by manuscript variant [kinds], witness sigla ([witnesses]),
/// certainty ([includeUncertain] / [onlyUncertain]), and overlap status
/// ([onlyOverlapping]) for reader apparatus controls (`SCH-09`).
List<ApparatusEntry> filterApparatus(
  List<ApparatusEntry> entries, {
  Set<VariantKind>? kinds,
  Set<String>? witnesses,
  bool includeUncertain = true,
  bool onlyUncertain = false,
  bool onlyOverlapping = false,
}) {
  final overlapping = onlyOverlapping ? overlappingApparatusIndices(entries) : null;
  final normalizedWitnesses = witnesses == null || witnesses.isEmpty
      ? null
      : {
          for (final w in witnesses)
            if (w.trim().isNotEmpty)
              (w.trim().startsWith('#') ? w.trim().substring(1) : w.trim()).toLowerCase(),
        };
  bool isUncertain(ApparatusEntry e) =>
      e.certainty == 'uncertain' || e.kind == VariantKind.unclear || e.kind == VariantKind.lacuna;
  bool matchesWitness(ApparatusEntry e) =>
      normalizedWitnesses == null ||
      e.witnesses.any((w) => normalizedWitnesses.contains(w.toLowerCase()));
  return [
    for (var i = 0; i < entries.length; i++)
      if ((kinds == null || kinds.isEmpty || kinds.contains(entries[i].kind)) &&
          matchesWitness(entries[i]) &&
          (!onlyUncertain || isUncertain(entries[i])) &&
          (includeUncertain || !isUncertain(entries[i])) &&
          (overlapping == null || overlapping.contains(i)))
        entries[i],
  ];
}

/// Quantitative apparatus summary across a multi-witness edition (`SCH-09`).
class ApparatusSummary {
  const ApparatusSummary({
    required this.passageCount,
    required this.passagesWithApparatus,
    required this.totalEntries,
    required this.overlappingEntries,
    required this.uncertainEntries,
    required this.countsByKind,
    required this.witnessSigla,
  });

  final int passageCount;
  final int passagesWithApparatus;
  final int totalEntries;
  final int overlappingEntries;
  final int uncertainEntries;
  final Map<VariantKind, int> countsByKind;
  final List<String> witnessSigla;

  Map<String, Object?> toJson() => {
    'passageCount': passageCount,
    'passagesWithApparatus': passagesWithApparatus,
    'totalEntries': totalEntries,
    'overlappingEntries': overlappingEntries,
    'uncertainEntries': uncertainEntries,
    'countsByKind': {for (final MapEntry(:key, :value) in countsByKind.entries) key.name: value},
    'witnessSigla': witnessSigla,
  };
}

/// Summarizes all apparatus entries across [pack], reporting variant-kind
/// distribution, overlapping spans, uncertain readings, and distinct witness
/// sigla (`SCH-09`).
ApparatusSummary summarizeApparatus(Pack pack) {
  var passagesWithApp = 0;
  var total = 0;
  var overlapping = 0;
  var uncertain = 0;
  final counts = <VariantKind, int>{};
  final sigla = <String>{};

  for (var p = 0; p < pack.passageCount; p++) {
    final entries = extractApparatus(pack, p);
    if (entries.isEmpty) continue;
    passagesWithApp++;
    total += entries.length;
    overlapping += overlappingApparatusIndices(entries).length;
    for (final e in entries) {
      counts[e.kind] = (counts[e.kind] ?? 0) + 1;
      if (e.certainty == 'uncertain' ||
          e.kind == VariantKind.unclear ||
          e.kind == VariantKind.lacuna) {
        uncertain++;
      }
      sigla.addAll(e.witnesses);
    }
  }
  final sortedSigla = sigla.toList()..sort();
  return ApparatusSummary(
    passageCount: pack.passageCount,
    passagesWithApparatus: passagesWithApp,
    totalEntries: total,
    overlappingEntries: overlapping,
    uncertainEntries: uncertain,
    countsByKind: Map<VariantKind, int>.unmodifiable(counts),
    witnessSigla: List<String>.unmodifiable(sortedSigla),
  );
}

/// Renders [passage] in [pack] either strictly diplomatically (default, exact
/// source tokens) or with optional non-destructive abbreviation expansion
/// (`<choice><abbr>/<expan>`) and/or editorial corrections (`<corr>`, `<reg>`).
/// Never mutates [pack] and never injects witness `<rdg>` variants into the
/// base text.
String renderDiplomaticView(
  Pack pack,
  int passage, {
  bool expandAbbreviations = false,
  bool applyCorrections = false,
}) {
  if (!expandAbbreviations && !applyCorrections) {
    return pack.passageText(passage);
  }
  final pStart = pack.start(passage), pEnd = pack.end(passage);
  final replacements = <int, ({int end, String text})>{};
  for (final a in pack.annotationsOf(passage)) {
    if (a.type != 'alternative' || a.start < pStart || a.end > pEnd || a.end <= a.start) {
      continue;
    }
    final kind = a.data['kind'] ?? '';
    final replacement = (a.data['text'] ?? '').trim();
    if (replacement.isEmpty) continue;
    final wanted =
        (expandAbbreviations && kind == 'expan') ||
        (applyCorrections && (kind == 'corr' || kind == 'reg'));
    if (wanted && !replacements.containsKey(a.start)) {
      replacements[a.start] = (end: a.end, text: replacement);
    }
  }
  if (replacements.isEmpty) return pack.passageText(passage);

  final textLayer = pack.layer('text')!, afterLayer = pack.layer('after')!;
  final out = StringBuffer();
  var t = pStart;
  while (t < pEnd) {
    final rep = replacements[t];
    if (rep != null) {
      out.write(rep.text);
      final gap = afterLayer.value(rep.end - 1);
      out.write(rep.end < pEnd ? gap : gap.trimRight());
      t = rep.end;
    } else {
      out.write(textLayer.value(t));
      final gap = afterLayer.value(t);
      out.write(t + 1 < pEnd ? gap : gap.trimRight());
      t++;
    }
  }
  return out.toString();
}

/// Compares [ref] side-by-side across [witnesses] (manuscript, print, and
/// critical editions), preserving each witness's diplomatic text, expanded view,
/// apparatus, and folio anchor, and classifying divergences against the first
/// witness that attests [ref].
WitnessParallelView compareWitnessPassages(List<Pack> witnesses, String ref) {
  final snapshots = <WitnessSnapshot>[];
  for (final pack in witnesses) {
    final idx = pack.find(ref).firstOrNull;
    if (idx == null) continue;
    final start = pack.start(idx);
    snapshots.add(
      WitnessSnapshot(
        editionId: pack.info.id,
        title: pack.info.title,
        language: pack.info.language,
        ref: ref,
        diplomaticText: pack.passageText(idx),
        expandedText: renderDiplomaticView(pack, idx, expandAbbreviations: true),
        apparatus: extractApparatus(pack, idx),
        anchor: folioAnchorAt(pack, start),
      ),
    );
  }
  final divergences = <WitnessDivergence>[];
  if (snapshots.length >= 2) {
    final base = snapshots.first;
    final baseKey = _orthKey(base.diplomaticText, base.language);
    final baseWords = _orthWords(baseKey);
    for (final other in snapshots.skip(1)) {
      if (other.diplomaticText == base.diplomaticText) continue;
      final otherKey = _orthKey(other.diplomaticText, base.language);
      final VariantKind kind;
      if (other.diplomaticText.trim().isEmpty) {
        kind = VariantKind.omission;
      } else if (otherKey == baseKey) {
        kind = VariantKind.orthography;
      } else if (_isTranspositionKeys(baseKey, otherKey)) {
        kind = VariantKind.transposition;
      } else {
        final otherWords = _orthWords(otherKey);
        if (otherWords.length < baseWords.length && _isSubsequence(otherWords, baseWords)) {
          kind = VariantKind.omission;
        } else if (otherWords.length > baseWords.length && _isSubsequence(baseWords, otherWords)) {
          kind = VariantKind.addition;
        } else {
          kind = VariantKind.substitution;
        }
      }
      divergences.add(
        WitnessDivergence(
          witnessId: other.editionId,
          kind: kind,
          baseText: base.diplomaticText,
          witnessText: other.diplomaticText,
        ),
      );
    }
  }
  return WitnessParallelView(ref: ref, witnesses: snapshots, divergences: divergences);
}

List<String> _parseWitnesses(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const [];
  final out = <String>[];
  for (final part in trimmed.split(_witnessSplitRe)) {
    if (part.isEmpty) continue;
    out.add(part.startsWith('#') ? part.substring(1) : part);
  }
  return out;
}

VariantKind _classifyVariant(Annotation a, String lemma, String reading, String language) {
  switch (a.type) {
    case 'alternative':
      return a.data['kind'] == 'expan' ? VariantKind.expansion : VariantKind.correction;
    case 'deleted':
      return VariantKind.omission;
    case 'added':
      return VariantKind.addition;
    case 'supplied' || 'gap':
      return VariantKind.lacuna;
    case 'unclear' || 'doubt':
      return VariantKind.unclear;
    default:
      if (reading.isEmpty && lemma.isNotEmpty) return VariantKind.omission;
      if (lemma.isEmpty && reading.isNotEmpty) return VariantKind.addition;
      final lemmaKey = _orthKey(lemma, language);
      final readingKey = _orthKey(reading, language);
      if (lemmaKey == readingKey) return VariantKind.orthography;
      if (_isTranspositionKeys(lemmaKey, readingKey)) return VariantKind.transposition;
      return VariantKind.substitution;
  }
}

bool _isTranspositionKeys(String keyA, String keyB) {
  if (keyA.isEmpty || keyB.isEmpty) return false;
  final wa = keyA.split(' ');
  final wb = keyB.split(' ');
  if (wa.length < 2 || wa.length != wb.length) return false;
  var sameOrder = true;
  for (var i = 0; i < wa.length; i++) {
    if (wa[i] != wb[i]) {
      sameOrder = false;
      break;
    }
  }
  if (sameOrder) return false;
  final sa = [...wa]..sort();
  final sb = [...wb]..sort();
  for (var i = 0; i < sa.length; i++) {
    if (sa[i] != sb[i]) return false;
  }
  return true;
}

String _orthKey(String text, String language) =>
    fold(text.replaceAll(_nonWordRe, ''), language).replaceAll(_whitespaceRe, ' ').trim();

List<String> _orthWords(String key) => key.isEmpty ? const [] : key.split(' ');

bool _isSubsequence(List<String> needle, List<String> haystack) {
  var i = 0;
  for (final w in haystack) {
    if (i < needle.length && w == needle[i]) i++;
  }
  return i == needle.length;
}

/// Formats one [ApparatusEntry] in concise critical-edition notation:
/// `lemma ] reading  sigla  (kind; fol. X)` (`SCH-09`).
String formatCriticalApparatusEntry(ApparatusEntry e) {
  final lemma = e.lemma.isEmpty ? '∅' : e.lemma;
  final reading = switch (e.kind) {
    VariantKind.omission => 'om.',
    VariantKind.addition => 'add. ${e.reading}'.trim(),
    VariantKind.transposition => 'tr. ${e.reading}'.trim(),
    VariantKind.lacuna => e.reading.isEmpty ? '[lacuna]' : '[${e.reading}]',
    _ => e.reading.isEmpty ? '—' : e.reading,
  };
  final sigla = e.witnesses.join(' ');
  final meta = <String>[
    e.kind.name,
    if (e.certainty != 'attested') e.certainty,
    if (e.anchor.citation.isNotEmpty) e.anchor.citation,
    if (e.note.isNotEmpty) e.note,
  ].join('; ');
  return '$lemma ] $reading${sigla.isNotEmpty ? '  $sigla' : ''} ($meta)';
}

/// Exports filtered critical apparatus entries from [pack] (all passages or a
/// single [passage]) as a UTF-8 TSV table (`SCH-09`).
String exportApparatusTsv(
  Pack pack, {
  int? passage,
  Set<VariantKind>? kinds,
  Set<String>? witnesses,
  bool onlyOverlapping = false,
}) {
  String cell(String s) => s.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final out = StringBuffer(
    'ref\tkind\tstart\tend\tlemma\treading\twitnesses\tcertainty\tfolio\tcanvas\tnote\n',
  );
  final passages = passage != null
      ? [if (passage >= 0 && passage < pack.passageCount) passage]
      : [for (var p = 0; p < pack.passageCount; p++) p];
  for (final p in passages) {
    final entries = filterApparatus(
      extractApparatus(pack, p),
      kinds: kinds,
      witnesses: witnesses,
      onlyOverlapping: onlyOverlapping,
    );
    for (final e in entries) {
      out.writeln(
        [
          cell(pack.refs[p]),
          cell(e.kind.name),
          '${e.start}',
          '${e.end}',
          cell(e.lemma),
          cell(e.reading),
          cell(e.witnesses.join(' ')),
          cell(e.certainty),
          cell(e.anchor.citation),
          cell(e.anchor.canvas),
          cell(e.note),
        ].join('\t'),
      );
    }
  }
  return out.toString();
}

/// Exports filtered critical apparatus entries from [pack] as readable
/// Markdown grouped by passage reference (`SCH-09`).
String exportApparatusMarkdown(
  Pack pack, {
  int? passage,
  Set<VariantKind>? kinds,
  Set<String>? witnesses,
  bool onlyOverlapping = false,
}) {
  final out = StringBuffer();
  final passages = passage != null
      ? [if (passage >= 0 && passage < pack.passageCount) passage]
      : [for (var p = 0; p < pack.passageCount; p++) p];
  for (final p in passages) {
    final entries = filterApparatus(
      extractApparatus(pack, p),
      kinds: kinds,
      witnesses: witnesses,
      onlyOverlapping: onlyOverlapping,
    );
    if (entries.isEmpty) continue;
    out.writeln('### ${pack.refs[p]}');
    for (final e in entries) {
      out.writeln('- ${formatCriticalApparatusEntry(e)}');
    }
    out.writeln();
  }
  return out.toString();
}

/// Pairwise textual agreement statistics between two witnesses across shared
/// passages (`SCH-09`).
class WitnessAgreementPair {
  const WitnessAgreementPair({
    required this.witnessA,
    required this.witnessB,
    required this.sharedPassages,
    required this.exactMatches,
    required this.orthographicOnlyMatches,
    required this.substantiveDivergences,
  });

  final String witnessA;
  final String witnessB;
  final int sharedPassages;
  final int exactMatches;
  final int orthographicOnlyMatches;
  final int substantiveDivergences;

  /// Share of shared passages agreeing substantively (exact + orthographic-only).
  double get substantiveAgreement =>
      sharedPassages == 0 ? 0.0 : (exactMatches + orthographicOnlyMatches) / sharedPassages;

  Map<String, Object?> toJson() => {
    'witnessA': witnessA,
    'witnessB': witnessB,
    'sharedPassages': sharedPassages,
    'exactMatches': exactMatches,
    'orthographicOnlyMatches': orthographicOnlyMatches,
    'substantiveDivergences': substantiveDivergences,
    'substantiveAgreement': double.parse(substantiveAgreement.toStringAsFixed(4)),
  };
}

/// Computes pairwise agreement rates across all witness pairs in [witnesses]
/// over shared passage references (`SCH-09`).
List<WitnessAgreementPair> witnessAgreementMatrix(List<Pack> witnesses) {
  final out = <WitnessAgreementPair>[];
  for (var i = 0; i < witnesses.length; i++) {
    final a = witnesses[i];
    final aRefs = <String, int>{for (var p = 0; p < a.passageCount; p++) a.refs[p]: p};
    for (var j = i + 1; j < witnesses.length; j++) {
      final b = witnesses[j];
      var shared = 0;
      var exact = 0;
      var ortho = 0;
      var substantive = 0;
      for (var p = 0; p < b.passageCount; p++) {
        final ref = b.refs[p];
        final aIdx = aRefs[ref];
        if (aIdx == null) continue;
        shared++;
        final tA = a.passageText(aIdx);
        final tB = b.passageText(p);
        if (tA == tB) {
          exact++;
        } else if (_orthKey(tA, a.info.language) == _orthKey(tB, a.info.language)) {
          ortho++;
        } else {
          substantive++;
        }
      }
      out.add(
        WitnessAgreementPair(
          witnessA: a.info.id,
          witnessB: b.info.id,
          sharedPassages: shared,
          exactMatches: exact,
          orthographicOnlyMatches: ortho,
          substantiveDivergences: substantive,
        ),
      );
    }
  }
  return out;
}

String _appTsvCell(String raw) =>
    raw.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

String _appMdEsc(String raw) =>
    raw.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Serializes pairwise [WitnessAgreementPair] statistics to UTF-8 TSV (`SCH-09`).
String exportWitnessAgreementTsv(List<WitnessAgreementPair> pairs) {
  final out = StringBuffer(
    'witness_a\twitness_b\tshared_passages\texact\torthographic_only\t'
    'substantive_divergences\tsubstantive_agreement\n',
  );
  for (final p in pairs) {
    out.writeln(
      [
        _appTsvCell(p.witnessA),
        _appTsvCell(p.witnessB),
        '${p.sharedPassages}',
        '${p.exactMatches}',
        '${p.orthographicOnlyMatches}',
        '${p.substantiveDivergences}',
        p.substantiveAgreement.toStringAsFixed(4),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats pairwise [WitnessAgreementPair] statistics as a readable Markdown
/// agreement table (`SCH-09`).
String exportWitnessAgreementMarkdown(List<WitnessAgreementPair> pairs) {
  final out = StringBuffer()
    ..writeln('# Witness Agreement Matrix')
    ..writeln();
  if (pairs.isEmpty) {
    out.writeln('_No witness pairs to compare._');
    return out.toString();
  }
  out
    ..writeln(
      '| Witness A | Witness B | Shared | Exact | Orthographic Only | Substantive Divergences | Agreement |',
    )
    ..writeln('|---|---|---:|---:|---:|---:|---:|');
  for (final p in pairs) {
    out.writeln(
      '| `${_appMdEsc(p.witnessA)}` | `${_appMdEsc(p.witnessB)}` | ${p.sharedPassages} | '
      '${p.exactMatches} | ${p.orthographicOnlyMatches} | ${p.substantiveDivergences} | '
      '${(p.substantiveAgreement * 100).toStringAsFixed(1)}% |',
    );
  }
  return out.toString();
}
