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

/// Folio, column, and IIIF canvas anchor associated with a passage or variant.
class FolioAnchor {
  const FolioAnchor({
    this.folio = '',
    this.column = '',
    this.canvas = '',
    this.manifest = '',
    this.page = '',
  });

  final String folio;
  final String column;
  final String canvas;
  final String manifest;
  final String page;

  bool get isEmpty =>
      folio.isEmpty && column.isEmpty && canvas.isEmpty && manifest.isEmpty && page.isEmpty;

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
  };
}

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

/// Resolves the folio, column, page, and IIIF canvas anchor active at token
/// [tokenIndex] in [pack] from `page` and `milestone` annotations.
FolioAnchor folioAnchorAt(Pack pack, int tokenIndex) {
  var folio = '', column = '', canvas = '', manifest = '', page = '';
  for (final a in pack.annotations) {
    if (a.start > tokenIndex) continue;
    if (a.type == 'page') {
      final f = a.data['folio'] ?? a.data['n'] ?? '';
      if (f.isNotEmpty) folio = f;
      if ((a.data['column'] ?? a.data['cb'] ?? '').isNotEmpty) {
        column = a.data['column'] ?? a.data['cb']!;
      }
      if ((a.data['canvas'] ?? a.data['facs'] ?? '').isNotEmpty) {
        canvas = a.data['canvas'] ?? a.data['facs']!;
      }
      if ((a.data['manifest'] ?? '').isNotEmpty) manifest = a.data['manifest']!;
      if ((a.data['n'] ?? '').isNotEmpty && a.data['folio'] == null) page = a.data['n']!;
    } else if (a.type == 'milestone') {
      final unit = (a.data['unit'] ?? '').toLowerCase();
      final n = a.data['n'] ?? '';
      if (n.isEmpty) continue;
      if (unit == 'folio' || unit == 'pb' || unit == 'leaf') {
        folio = n;
      } else if (unit == 'column' || unit == 'cb' || unit == 'col') {
        column = n;
      } else if (unit == 'page' || unit == 'p') {
        page = n;
      }
      if ((a.data['facs'] ?? a.data['canvas'] ?? '').isNotEmpty) {
        canvas = a.data['facs'] ?? a.data['canvas']!;
      }
    }
  }
  return FolioAnchor(folio: folio, column: column, canvas: canvas, manifest: manifest, page: page);
}

/// Extracts all structured TEI apparatus entries (`reading`, `alternative`,
/// `deleted`, `added`, `supplied`, `unclear`, `gap`, `doubt`) for [passage] in
/// [pack] without altering the diplomatic base tokens.
List<ApparatusEntry> extractApparatus(Pack pack, int passage) {
  final lang = pack.info.language;
  final out = <ApparatusEntry>[];
  for (final a in pack.annotationsOf(passage)) {
    if (!const {
      'reading',
      'alternative',
      'deleted',
      'added',
      'supplied',
      'unclear',
      'gap',
      'doubt',
    }.contains(a.type)) {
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

/// Filters [entries] by manuscript variant [kinds], certainty
/// ([includeUncertain] / [onlyUncertain]), and overlap status
/// ([onlyOverlapping]) for reader apparatus controls (`SCH-09`).
List<ApparatusEntry> filterApparatus(
  List<ApparatusEntry> entries, {
  Set<VariantKind>? kinds,
  bool includeUncertain = true,
  bool onlyUncertain = false,
  bool onlyOverlapping = false,
}) {
  final overlapping = onlyOverlapping ? overlappingApparatusIndices(entries) : null;
  bool isUncertain(ApparatusEntry e) =>
      e.certainty == 'uncertain' || e.kind == VariantKind.unclear || e.kind == VariantKind.lacuna;
  return [
    for (var i = 0; i < entries.length; i++)
      if ((kinds == null || kinds.isEmpty || kinds.contains(entries[i].kind)) &&
          (!onlyUncertain || isUncertain(entries[i])) &&
          (includeUncertain || !isUncertain(entries[i])) &&
          (overlapping == null || overlapping.contains(i)))
        entries[i],
  ];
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
    final baseFold = fold(base.diplomaticText, base.language);
    final baseWords = _words(base.diplomaticText);
    for (final other in snapshots.skip(1)) {
      if (other.diplomaticText == base.diplomaticText) continue;
      final otherFold = fold(other.diplomaticText, other.language);
      final VariantKind kind;
      if (other.diplomaticText.trim().isEmpty) {
        kind = VariantKind.omission;
      } else if (otherFold == baseFold) {
        kind = VariantKind.orthography;
      } else if (_isTransposition(base.diplomaticText, other.diplomaticText, base.language)) {
        kind = VariantKind.transposition;
      } else {
        final otherWords = _words(other.diplomaticText);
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
  if (raw.trim().isEmpty) return const [];
  return [
    for (final part in raw.split(RegExp(r'[\s,]+')))
      if (part.trim().isNotEmpty) part.trim().replaceFirst(RegExp(r'^#'), ''),
  ];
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
      if (_orthKey(lemma, language) == _orthKey(reading, language)) return VariantKind.orthography;
      if (_isTransposition(lemma, reading, language)) return VariantKind.transposition;
      return VariantKind.substitution;
  }
}

bool _isTransposition(String a, String b, String language) {
  final wa = _words(_orthKey(a, language));
  final wb = _words(_orthKey(b, language));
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

String _orthKey(String text, String language) => fold(
  text.replaceAll(RegExp(r'[^\p{L}\p{N}\s]+', unicode: true), ''),
  language,
).replaceAll(RegExp(r'\s+'), ' ').trim();

List<String> _words(String text) =>
    text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

bool _isSubsequence(List<String> needle, List<String> haystack) {
  var i = 0;
  for (final w in haystack) {
    if (i < needle.length && w == needle[i]) i++;
  }
  return i == needle.length;
}
