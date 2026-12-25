import 'dart:typed_data';

import 'edition.dart';
import 'pack.dart';

/// Four-state scholarly proofreading workflow (matching Wikisource's ProofreadPage
/// stages, stored non-destructively as `proofread` annotations in a [Pack]).
enum ProofreadStatus {
  /// Raw OCR / unverified transcription.
  unproofread,

  /// Flagged as problematic or uncertain (e.g. low OCR confidence, damaged folio).
  problematic,

  /// First-pass human proofreading completed.
  proofread,

  /// Independently validated by a second reader / against a second witness.
  validated,
}

/// Proofreading state of a single passage inside a [Pack].
class ProofreadState {
  const ProofreadState({required this.status, this.reviewer = '', this.note = '', this.rawOcr});

  final ProofreadStatus status;
  final String reviewer;
  final String note;

  /// Original raw OCR text preserved before the first edit, or null if untouched.
  final String? rawOcr;

  bool get edited => rawOcr != null;
}

/// Aggregate proofreading progress across all passages of a [Pack].
class ProofreadSummary {
  const ProofreadSummary({
    required this.total,
    required this.unproofread,
    required this.problematic,
    required this.proofread,
    required this.validated,
    required this.editedCount,
  });

  final int total;
  final int unproofread;
  final int problematic;
  final int proofread;
  final int validated;
  final int editedCount;

  int get completed => proofread + validated;
  double get fractionDone => total == 0 ? 0 : completed / total;

  Map<String, Object?> toJson() => {
    'total': total,
    'unproofread': unproofread,
    'problematic': problematic,
    'proofread': proofread,
    'validated': validated,
    'edited': editedCount,
  };
}

/// One segment of a word-level diff between raw OCR and a proofread passage.
enum DiffKind { equal, delete, insert }

class DiffSegment {
  const DiffSegment(this.kind, this.text);

  final DiffKind kind;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is DiffSegment && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);

  @override
  String toString() => 'DiffSegment($kind, "$text")';
}

/// Result of editing a passage inside a [Pack].
class ProofreadEditResult {
  const ProofreadEditResult({
    required this.bytes,
    required this.originalText,
    required this.newText,
    required this.changed,
  });

  final Uint8List bytes;
  final String originalText;
  final String newText;
  final bool changed;
}

/// Reads the current [ProofreadState] of [passage] in [pack].
ProofreadState proofreadStateOf(Pack pack, int passage) {
  final anns = pack.annotationsOf(passage);
  Annotation? proof;
  Annotation? ocr;
  var hasDoubt = false;
  for (final a in anns) {
    if (a.type == 'proofread') proof = a;
    if (a.type == 'ocr') ocr = a;
    if (a.type == 'doubt') hasDoubt = true;
  }
  final parsedStatus = proof != null
      ? ProofreadStatus.values.asNameMap()[proof.data['status']]
      : null;
  final status =
      parsedStatus ?? (hasDoubt ? ProofreadStatus.problematic : ProofreadStatus.unproofread);
  return ProofreadState(
    status: status,
    reviewer: proof?.data['reviewer'] ?? '',
    note: proof?.data['note'] ?? '',
    rawOcr: ocr?.data['raw'],
  );
}

/// Computes overall proofreading progress across [pack].
ProofreadSummary summarizeProofread(Pack pack) {
  var unproofread = 0, problematic = 0, proofread = 0, validated = 0, edited = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    final s = proofreadStateOf(pack, p);
    if (s.edited) edited++;
    switch (s.status) {
      case ProofreadStatus.unproofread:
        unproofread++;
      case ProofreadStatus.problematic:
        problematic++;
      case ProofreadStatus.proofread:
        proofread++;
      case ProofreadStatus.validated:
        validated++;
    }
  }
  return ProofreadSummary(
    total: pack.passageCount,
    unproofread: unproofread,
    problematic: problematic,
    proofread: proofread,
    validated: validated,
    editedCount: edited,
  );
}

/// Non-destructively updates the text and/or [ProofreadStatus] of [passage] in
/// [pack], preserving the original raw OCR snapshot in an `ocr` annotation and
/// keeping all folio geometry (`page`, `line`, `bbox`, `polygon`, `baseline`)
/// and downstream annotations accurately anchored.
ProofreadEditResult editPassage(
  Pack pack,
  int passage,
  String newText, {
  ProofreadStatus? status,
  String reviewer = '',
  String note = '',
}) {
  if (passage < 0 || passage >= pack.passageCount) {
    throw RangeError.index(passage, pack.refs, 'passage');
  }
  final currentText = pack.passageText(passage).trim();
  final cleaned = newText.trim();
  final existingState = proofreadStateOf(pack, passage);
  final originalRaw = existingState.rawOcr ?? currentText;
  final changed = cleaned != currentText;
  final effectiveStatus = status ?? existingState.status;

  // Preserve non-derived layer names (PackBuilder.from drops fold/word caches).
  final extraLayers = [
    for (final name in pack.layerNames)
      if (name != 'text' &&
          name != 'after' &&
          name != 'form' &&
          name != 'word' &&
          !name.endsWith('~'))
        name,
  ];
  final textLayer = pack.layer('text')!;
  final afterLayer = pack.layer('after')!;
  final layersByName = {for (final name in extraLayers) name: pack.layer(name)!};

  final builder = PackBuilder(pack.info);
  final oldStarts = [for (var p = 0; p < pack.passageCount; p++) pack.start(p)];
  final oldEnds = [for (var p = 0; p < pack.passageCount; p++) pack.end(p)];
  final newStarts = List<int>.filled(pack.passageCount, 0);
  final newEnds = List<int>.filled(pack.passageCount, 0);

  for (var p = 0; p < pack.passageCount; p++) {
    if (p == passage && changed) {
      final (:lead, :tokens) = _tokenisePassage(cleaned);
      builder.passage(pack.refs[p], lead: lead);
      newStarts[p] = builder.tokenCount;
      for (final (:word, :after) in tokens) {
        builder.token(word, after: after);
      }
      newEnds[p] = builder.tokenCount;
    } else {
      builder.passage(pack.refs[p], lead: pack.lead(p));
      newStarts[p] = builder.tokenCount;
      for (var t = oldStarts[p]; t < oldEnds[p]; t++) {
        builder.token(
          textLayer.value(t),
          after: afterLayer.value(t),
          layers: {
            for (final name in extraLayers)
              if (layersByName[name]!.value(t).isNotEmpty) name: layersByName[name]!.value(t),
          },
        );
      }
      newEnds[p] = builder.tokenCount;
    }
  }

  final targetOldStart = oldStarts[passage];
  final targetOldEnd = oldEnds[passage];
  final targetNewStart = newStarts[passage];
  final targetNewEnd = newEnds[passage];
  final delta = (targetNewEnd - targetNewStart) - (targetOldEnd - targetOldStart);

  int remapStart(int index) {
    if (index < targetOldStart) return index;
    if (index >= targetOldEnd) return index + delta;
    return targetNewStart;
  }

  int remapEnd(int index) {
    if (index <= targetOldStart) return index;
    if (index >= targetOldEnd) return index + delta;
    return targetNewEnd;
  }

  final clearDoubt =
      effectiveStatus == ProofreadStatus.proofread || effectiveStatus == ProofreadStatus.validated;

  for (final a in pack.annotations) {
    final inTarget =
        a.start >= targetOldStart &&
        a.end <= targetOldEnd &&
        (a.start < targetOldEnd || a.start == targetOldStart);
    if (inTarget && a.type == 'proofread') continue;
    if (inTarget && a.type == 'ocr') continue;
    if (inTarget && clearDoubt && a.type == 'doubt') continue;

    final mappedStart = inTarget && changed ? targetNewStart : remapStart(a.start);
    final mappedEnd = inTarget && changed
        ? (a.start == a.end ? targetNewStart : targetNewEnd)
        : remapEnd(a.end);
    builder.annotations.add(Annotation(a.type, mappedStart, mappedEnd, a.data));
  }

  // Record raw OCR snapshot once text has diverged from original (or if already present).
  if (existingState.rawOcr != null || cleaned != originalRaw) {
    builder.annotations.add(Annotation('ocr', targetNewStart, targetNewEnd, {'raw': originalRaw}));
  }

  // Record proofread status annotation when non-default or metadata is attached.
  final effectiveReviewer = reviewer.isNotEmpty ? reviewer : existingState.reviewer;
  final effectiveNote = note.isNotEmpty ? note : existingState.note;
  if (effectiveStatus != ProofreadStatus.unproofread ||
      effectiveReviewer.isNotEmpty ||
      effectiveNote.isNotEmpty) {
    builder.annotations.add(
      Annotation('proofread', targetNewStart, targetNewEnd, {
        'status': effectiveStatus.name,
        if (effectiveReviewer.isNotEmpty) 'reviewer': effectiveReviewer,
        if (effectiveNote.isNotEmpty) 'note': effectiveNote,
      }),
    );
  }

  return ProofreadEditResult(
    bytes: builder.build(),
    originalText: originalRaw,
    newText: cleaned,
    changed: changed,
  );
}

/// Updates only the [ProofreadStatus] (and optional [reviewer]/[note]) of [passage].
Uint8List setProofreadStatus(
  Pack pack,
  int passage,
  ProofreadStatus status, {
  String reviewer = '',
  String note = '',
}) => editPassage(
  pack,
  passage,
  pack.passageText(passage),
  status: status,
  reviewer: reviewer,
  note: note,
).bytes;

/// Applies common deterministic OCR mechanical cleanups to [text] inside the
/// proofreading editor without mutating the underlying diplomatic snapshot.
String applyQuickOcrFixes(
  String text, {
  bool longS = true,
  bool ligatures = true,
  bool brokenHyphens = true,
  bool capitalV = false,
}) {
  var out = text;
  if (brokenHyphens) {
    // Rejoin hyphenated line breaks like `con- sectetur` or `con-\nsectetur`.
    out = out.replaceAllMapped(
      RegExp(r'([\p{L}])[-‐‑¬]\s+([\p{Ll}])', unicode: true),
      (m) => '${m[1]}${m[2]}',
    );
  }
  if (longS) {
    out = out.replaceAll('ſ', 's');
  }
  if (ligatures) {
    const map = {'ﬁ': 'fi', 'ﬂ': 'fl', 'ﬀ': 'ff', 'ﬃ': 'ffi', 'ﬄ': 'ffl', 'ﬅ': 'st', 'ﬆ': 'st'};
    for (final MapEntry(:key, :value) in map.entries) {
      out = out.replaceAll(key, value);
    }
  }
  if (capitalV) {
    out = out.replaceAllMapped(RegExp(r'\bV([bcdfghklmnpqrstxz])'), (m) => 'U${m[1]}');
  }
  // Also allow callers to run edition normaliser checks if needed.
  assert(editionLayer.isNotEmpty);
  return out;
}

/// Computes a word-level diff between [original] and [corrected] text.
List<DiffSegment> proofreadDiff(String original, String corrected) {
  final a = _diffTokens(original);
  final b = _diffTokens(corrected);
  final n = a.length, m = b.length;
  if (n == 0 && m == 0) return const [];
  if (n == 0) return [DiffSegment(DiffKind.insert, corrected)];
  if (m == 0) return [DiffSegment(DiffKind.delete, original)];

  // Standard LCS dynamic programming on passage-length word lists.
  final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = a[i] == b[j]
          ? dp[i + 1][j + 1] + 1
          : (dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
    }
  }

  final raw = <DiffSegment>[];
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (a[i] == b[j]) {
      raw.add(DiffSegment(DiffKind.equal, a[i]));
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      raw.add(DiffSegment(DiffKind.delete, a[i]));
      i++;
    } else {
      raw.add(DiffSegment(DiffKind.insert, b[j]));
      j++;
    }
  }
  while (i < n) {
    raw.add(DiffSegment(DiffKind.delete, a[i++]));
  }
  while (j < m) {
    raw.add(DiffSegment(DiffKind.insert, b[j++]));
  }

  // Merge adjacent segments of the same DiffKind.
  final merged = <DiffSegment>[];
  for (final seg in raw) {
    if (merged.isNotEmpty && merged.last.kind == seg.kind) {
      merged[merged.length - 1] = DiffSegment(seg.kind, '${merged.last.text}${seg.text}');
    } else {
      merged.add(seg);
    }
  }
  return merged;
}

List<String> _diffTokens(String s) => [
  for (final m in RegExp(r'\S+|\s+').allMatches(s)) m.group(0)!,
];

final _wordPattern = RegExp(r"[\p{L}\p{M}\p{N}]+(?:['’ʼ\-][\p{L}\p{M}\p{N}]+)*", unicode: true);

({String lead, List<({String word, String after})> tokens}) _tokenisePassage(String text) {
  final matches = _wordPattern.allMatches(text).toList();
  if (matches.isEmpty) {
    if (text.isEmpty) return (lead: '', tokens: const []);
    return (lead: '', tokens: [(word: text, after: '')]);
  }
  final lead = text.substring(0, matches.first.start);
  final tokens = <({String word, String after})>[];
  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    final nextStart = i + 1 < matches.length ? matches[i + 1].start : text.length;
    tokens.add((word: m.group(0)!, after: text.substring(m.end, nextStart)));
  }
  return (lead: lead, tokens: tokens);
}
