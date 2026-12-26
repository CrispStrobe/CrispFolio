import 'dart:typed_data';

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
  List<Map<String, String>> ocrRuns = const [],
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

  // Each completed recognition survives corrections and status-only edits.
  for (final run in ocrRuns) {
    builder.annotations.add(Annotation('ocr-run', targetNewStart, targetNewEnd, Map.of(run)));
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

/// One matched occurrence in a CrispSorter-style bulk correction preview.
class BulkCorrectionMatch {
  const BulkCorrectionMatch({
    required this.passage,
    required this.ref,
    required this.before,
    required this.after,
  });

  final int passage;
  final String ref;
  final String before;
  final String after;
}

/// Preview of a bulk find-and-replace operation before applying it to a [Pack].
class BulkCorrectionPreview {
  const BulkCorrectionPreview({
    required this.find,
    required this.replace,
    required this.matches,
    required this.skippedProofread,
    required this.skippedProtected,
  });

  final String find;
  final String replace;
  final List<BulkCorrectionMatch> matches;

  /// Number of `proofread` or `validated` passages left untouched.
  final int skippedProofread;

  /// Number of occurrences skipped because they overlapped a protected term.
  final int skippedProtected;

  int get matchCount => matches.length;
}

/// Previews a bulk find-and-replace across [pack] without mutating it.
///
/// Mirrors CrispSorter's proofreading safety guards:
/// - skips `proofread` and `validated` passages unless [includeProofread] is true;
/// - skips occurrences overlapping any entry in [protectedTerms].
BulkCorrectionPreview previewBulkCorrection(
  Pack pack, {
  required String find,
  required String replace,
  bool caseSensitive = true,
  bool wholeWord = false,
  bool includeProofread = false,
  Iterable<String> protectedTerms = const [],
}) {
  if (find.isEmpty) {
    return BulkCorrectionPreview(
      find: find,
      replace: replace,
      matches: const [],
      skippedProofread: 0,
      skippedProtected: 0,
    );
  }
  final escaped = RegExp.escape(find);
  final pattern = RegExp(
    wholeWord ? '(?<![\\p{L}\\p{M}\\p{N}_])$escaped(?![\\p{L}\\p{M}\\p{N}_])' : escaped,
    caseSensitive: caseSensitive,
    unicode: true,
  );
  final protected = [
    for (final term in protectedTerms)
      if (term.trim().isNotEmpty)
        RegExp(
          '(?<![\\p{L}\\p{M}\\p{N}_])${RegExp.escape(term.trim())}(?![\\p{L}\\p{M}\\p{N}_])',
          caseSensitive: caseSensitive,
          unicode: true,
        ),
  ];

  final matches = <BulkCorrectionMatch>[];
  var skippedProofread = 0;
  var skippedProtected = 0;

  for (var p = 0; p < pack.passageCount; p++) {
    final text = pack.passageText(p).trim();
    if (!pattern.hasMatch(text)) continue;
    final state = proofreadStateOf(pack, p);
    if (!includeProofread &&
        (state.status == ProofreadStatus.proofread || state.status == ProofreadStatus.validated)) {
      skippedProofread++;
      continue;
    }
    final protectedSpans = <(int, int)>[
      for (final re in protected)
        for (final m in re.allMatches(text)) (m.start, m.end),
    ];
    final buf = StringBuffer();
    var cursor = 0;
    var passageChanged = false;
    for (final m in pattern.allMatches(text)) {
      final hitsProtected = protectedSpans.any((s) => m.start < s.$2 && m.end > s.$1);
      if (hitsProtected) {
        skippedProtected++;
        continue;
      }
      buf
        ..write(text.substring(cursor, m.start))
        ..write(replace);
      cursor = m.end;
      passageChanged = true;
    }
    if (!passageChanged) continue;
    buf.write(text.substring(cursor));
    matches.add(
      BulkCorrectionMatch(passage: p, ref: pack.refs[p], before: text, after: buf.toString()),
    );
  }

  return BulkCorrectionPreview(
    find: find,
    replace: replace,
    matches: matches,
    skippedProofread: skippedProofread,
    skippedProtected: skippedProtected,
  );
}

/// Applies every match in [preview] non-destructively to [pack], preserving
/// raw OCR snapshots and folio line geometry on every touched passage.
Uint8List applyBulkCorrection(Pack pack, BulkCorrectionPreview preview, {String reviewer = ''}) {
  var current = pack;
  Uint8List? latest;
  for (final match in preview.matches) {
    final result = editPassage(current, match.passage, match.after, reviewer: reviewer);
    latest = result.bytes;
    current = Pack.open(latest);
  }
  return latest ?? PackBuilder.from(pack).build();
}

/// One ranked OCR spelling suggestion derived from confusion pairs and edit distance.
class OcrSuggestion {
  const OcrSuggestion({required this.word, required this.distance, required this.confusionMatch});

  final String word;
  final int distance;
  final bool confusionMatch;
}

String _ocrConfusionKey(String s) => s
    .toLowerCase()
    .replaceAll('ſ', 's')
    .replaceAll('rn', 'm')
    .replaceAll('cl', 'd')
    .replaceAll('0', 'o')
    .replaceAll('1', 'l')
    .replaceAll('v', 'u')
    .replaceAll('ν', 'v')
    .replaceAll('ο', 'o');

int _editDistanceBounded(String a, String b, {int maxDist = 2}) {
  final la = a.runes.toList(), lb = b.runes.toList();
  if ((la.length - lb.length).abs() > maxDist) return maxDist + 1;
  var prev = List<int>.generate(lb.length + 1, (i) => i);
  for (var i = 0; i < la.length; i++) {
    final curr = List<int>.filled(lb.length + 1, 0);
    curr[0] = i + 1;
    var rowMin = curr[0];
    for (var j = 0; j < lb.length; j++) {
      final cost = la[i] == lb[j] ? 0 : 1;
      final v = [prev[j + 1] + 1, curr[j] + 1, prev[j] + cost].reduce((x, y) => x < y ? x : y);
      curr[j + 1] = v;
      if (v < rowMin) rowMin = v;
    }
    if (rowMin > maxDist) return maxDist + 1;
    prev = curr;
  }
  return prev.last;
}

/// A vocabulary by what OCR mistakes for each other, to look up many words
/// without going through all of it for each.
class OcrConfusions {
  OcrConfusions(Iterable<String> vocabulary) {
    for (final word in vocabulary) {
      _lower.add(word.toLowerCase());
      (_byKey[_ocrConfusionKey(word)] ??= []).add(word);
    }
  }

  final _lower = <String>{};
  final _byKey = <String, List<String>>{};

  /// The word that [word] may be a misreading of; null if it is a word itself
  /// or like none.
  String? of(String word) {
    if (_lower.contains(word.toLowerCase())) return null;
    final alike = _byKey[_ocrConfusionKey(word)];
    if (alike == null) return null;
    return suggestOcrCorrections(word, alike, limit: 1).firstOrNull?.word;
  }
}

/// Suggests OCR corrections for [word] from [vocabulary] using CrispSorter-style
/// confusion-pair matching (`ſ↔s`, `rn↔m`, `cl↔d`, `0↔o`, `1↔l`, `v↔u`,
/// Greek `ν↔v`, `ο↔o`) and bounded Levenshtein distance (≤ 2).
List<OcrSuggestion> suggestOcrCorrections(
  String word,
  Iterable<String> vocabulary, {
  int limit = 6,
}) {
  final target = word.trim();
  if (target.isEmpty) return const [];
  final targetLower = target.toLowerCase();
  final targetConf = _ocrConfusionKey(target);
  final seen = <String>{targetLower};
  final out = <OcrSuggestion>[];

  for (final raw in vocabulary) {
    final cand = raw.trim();
    if (cand.isEmpty) continue;
    final lower = cand.toLowerCase();
    if (!seen.add(lower)) continue;
    final confHit = _ocrConfusionKey(cand) == targetConf;
    final dist = _editDistanceBounded(targetLower, lower, maxDist: 2);
    if (confHit || dist <= 2) {
      out.add(OcrSuggestion(word: cand, distance: dist, confusionMatch: confHit));
    }
  }

  out.sort((a, b) {
    if (a.confusionMatch != b.confusionMatch) return a.confusionMatch ? -1 : 1;
    final d = a.distance.compareTo(b.distance);
    return d != 0 ? d : a.word.compareTo(b.word);
  });
  return out.length > limit ? out.sublist(0, limit) : out;
}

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
