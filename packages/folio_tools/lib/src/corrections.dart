import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Fewer words than this in other texts say too little about which words there are.
const correctionWords = 100000;

/// Whether [info] says that a program read the text from pictures, as with all text that
/// the Internet Archive has for its scans.
bool isScanned(PackInfo info) =>
    info.notes.contains(misreadNote) ||
    '${info.edition} ${info.attribution}'.contains(
      RegExp(r'\bOCR\b|text recognition|archive\.org/details'),
    );

/// Whether misread words of a text have been corrected already.
bool isCorrected(PackInfo info) =>
    info.notes.any((n) => n.toLowerCase().contains('a program corrected'));

/// The texts whose words tell which ones of [text] are misread: those in its language
/// that are not themselves only read by a program.
List<PackInfo> correctionSources(Library library, PackInfo text) => [
  for (final p in library.packs)
    if (p.id != text.id &&
        p.language.split('-').first == text.language.split('-').first &&
        const {'bible', 'plain', 'numbers'}.contains(p.references) &&
        !isScanned(p))
      p,
];

/// The id of the corrected copy of a text.
String correctedId(PackInfo text) => '${text.id}-corrected';

/// A copy of [text] whose misread words are corrected by those of [sources].
Uint8List withCorrections(Uint8List text, List<Uint8List> sources) {
  final pack = Pack.open(text);
  return correctMisreadings(pack, sources.map(Pack.open), id: correctedId(pack.info));
}

/// How many words of [pack] were corrected.
int correctedWords(Pack pack) {
  final read = pack.layer(misreadLayer);
  if (read == null) return 0;
  return [
    for (var t = 0; t < pack.tokenCount; t++)
      if (read.value(t).isNotEmpty) t,
  ].length;
}

/// Source kind for a recorded correction in a pack (ARI-07).
enum CorrectionKind { automated, editorial }

/// One inspectable correction entry with passage reference, before/after text,
/// and surrounding context for scholarly correction review (ARI-07).
class CorrectionReviewEntry {
  const CorrectionReviewEntry({
    required this.kind,
    required this.passage,
    required this.ref,
    required this.token,
    required this.before,
    required this.after,
    required this.context,
    this.reviewer,
    this.note,
  });

  final CorrectionKind kind;
  final int passage;
  final String ref;
  final int token;
  final String before;
  final String after;
  final String context;
  final String? reviewer;
  final String? note;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'passage': passage,
    'ref': ref,
    'token': token,
    'before': before,
    'after': after,
    'context': context,
    'reviewer': ?reviewer,
    'note': ?note,
  };
}

/// Aggregate counts from [reviewCorrections].
class CorrectionReviewSummary {
  const CorrectionReviewSummary({
    required this.total,
    required this.automated,
    required this.editorial,
  });

  final int total;
  final int automated;
  final int editorial;
}

/// Extracts all automated OCR corrections (`misreadLayer`) and editorial
/// proofreading revisions (`proofread-revision` annotations) from [pack] in
/// document order so scholars and CI scripts can audit every change.
List<CorrectionReviewEntry> reviewCorrections(Pack pack, {int contextWords = 3}) {
  final out = <CorrectionReviewEntry>[];
  final text = pack.layer('text');
  final read = pack.layer(misreadLayer);
  if (text != null && read != null) {
    for (var t = 0; t < pack.tokenCount; t++) {
      final original = read.value(t);
      if (original.isEmpty) continue;
      final p = pack.passageOf(t);
      final pStart = pack.start(p);
      final pEnd = pack.end(p);
      final ctxStart = t - contextWords < pStart ? pStart : t - contextWords;
      final ctxEnd = t + contextWords + 1 > pEnd ? pEnd : t + contextWords + 1;
      out.add(
        CorrectionReviewEntry(
          kind: CorrectionKind.automated,
          passage: p,
          ref: pack.refs[p],
          token: t,
          before: original,
          after: text.value(t),
          context: pack.text(ctxStart, ctxEnd).trim(),
        ),
      );
    }
  }
  for (final a in pack.annotations) {
    if (a.type != 'proofread-revision') continue;
    if (pack.passageCount == 0) continue;
    final tok = a.start < pack.tokenCount ? a.start : pack.tokenCount - 1;
    final p = pack.passageOf(tok < 0 ? 0 : tok);
    final previous = (a.data['previous'] ?? a.data['orig'] ?? '').trim();
    final current = (a.data['current'] ?? a.data['corr'] ?? pack.passageText(p)).trim();
    if (previous.isEmpty && current.isEmpty) continue;
    final reviewer = (a.data['reviewer'] ?? '').trim();
    final note = (a.data['note'] ?? '').trim();
    out.add(
      CorrectionReviewEntry(
        kind: CorrectionKind.editorial,
        passage: p,
        ref: pack.refs[p],
        token: a.start,
        before: previous,
        after: current,
        context: pack.passageText(p).trim(),
        reviewer: reviewer.isEmpty ? null : reviewer,
        note: note.isEmpty ? null : note,
      ),
    );
  }
  out.sort((a, b) {
    final byPassage = a.passage.compareTo(b.passage);
    if (byPassage != 0) return byPassage;
    return a.token.compareTo(b.token);
  });
  return out;
}

/// Summarizes automated vs. editorial corrections recorded in [pack].
CorrectionReviewSummary summarizeCorrections(Pack pack) {
  final entries = reviewCorrections(pack);
  var automated = 0, editorial = 0;
  for (final e in entries) {
    if (e.kind == CorrectionKind.automated) {
      automated++;
    } else {
      editorial++;
    }
  }
  return CorrectionReviewSummary(total: entries.length, automated: automated, editorial: editorial);
}
