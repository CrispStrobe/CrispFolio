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

/// A saved change, including the review state immediately after that change.
class ProofreadRevision {
  const ProofreadRevision({
    required this.before,
    required this.after,
    required this.status,
    required this.reviewer,
    required this.note,
    required this.timestamp,
  });

  final String before;
  final String after;
  final ProofreadStatus status;
  final String reviewer;
  final String note;

  /// ISO 8601 UTC time of the edit.
  final String timestamp;
}

final _statusByName = ProofreadStatus.values.asNameMap();
final _brokenHyphenRe = RegExp(r'([\p{L}])[-‐‑¬]\s+([\p{Ll}])', unicode: true);
final _capitalVFixRe = RegExp(r'\bV([bcdfghklmnpqrstxz])');
final _diffTokenRe = RegExp(r'\S+|\s+');

/// Passage revisions in save order, oldest first. Pack annotations retain
/// insertion order even when two edits have the same timestamp.
List<ProofreadRevision> proofreadHistoryOf(Pack pack, int passage) {
  final revisions = <ProofreadRevision>[];
  for (final a in pack.annotationsOf(passage)) {
    if (a.type != 'proofread-revision') continue;
    final data = a.data;
    final status = _statusByName[data['status']];
    final before = data['before'], after = data['after'], timestamp = data['timestamp'];
    if (status == null || before == null || after == null || timestamp == null) continue;
    revisions.add(
      ProofreadRevision(
        before: before,
        after: after,
        status: status,
        reviewer: data['reviewer'] ?? '',
        note: data['note'] ?? '',
        timestamp: timestamp,
      ),
    );
  }
  return revisions;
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
  final parsedStatus = proof != null ? _statusByName[proof.data['status']] : null;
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
  final count = pack.passageCount;
  if (count == 0) {
    return const ProofreadSummary(
      total: 0,
      unproofread: 0,
      problematic: 0,
      proofread: 0,
      validated: 0,
      editedCount: 0,
    );
  }
  // -1 means the latest `proofread` annotation had no valid status (or none exists).
  final statusIdx = Int8List(count)..fillRange(0, count, -1);
  final hasDoubt = Uint8List(count);
  final editedFlags = Uint8List(count);
  final tokenCount = pack.tokenCount;

  for (final a in pack.annotations) {
    final type = a.type;
    if (type != 'proofread' && type != 'ocr' && type != 'doubt') continue;
    final empty = a.end > a.start ? null : pack.emptyPassage(a.data['in'] ?? a.data['sourceRef']);
    var first = empty ?? pack.passageOf(a.start < tokenCount ? a.start : tokenCount);
    var last = first;
    if (a.end > a.start) {
      last = pack.passageOf(a.end - 1);
    } else if (empty == null && a.data['at'] == null && a.start == pack.start(first)) {
      while (first > 0 && pack.start(first) == a.start) {
        first--;
      }
      last = first;
    }
    if (type == 'proofread') {
      final code = _statusByName[a.data['status']]?.index ?? -1;
      for (var p = first; p <= last; p++) {
        statusIdx[p] = code;
      }
    } else if (type == 'ocr') {
      final isEdited = a.data['raw'] != null ? 1 : 0;
      for (var p = first; p <= last; p++) {
        editedFlags[p] = isEdited;
      }
    } else {
      for (var p = first; p <= last; p++) {
        hasDoubt[p] = 1;
      }
    }
  }

  var unproofread = 0, problematic = 0, proofread = 0, validated = 0, edited = 0;
  for (var p = 0; p < count; p++) {
    if (editedFlags[p] != 0) edited++;
    final code = statusIdx[p];
    if (code >= 0) {
      switch (ProofreadStatus.values[code]) {
        case ProofreadStatus.unproofread:
          unproofread++;
        case ProofreadStatus.problematic:
          problematic++;
        case ProofreadStatus.proofread:
          proofread++;
        case ProofreadStatus.validated:
          validated++;
      }
    } else if (hasDoubt[p] != 0) {
      problematic++;
    } else {
      unproofread++;
    }
  }
  return ProofreadSummary(
    total: count,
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
  bool replaceMetadata = false,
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

  final effectiveReviewer = replaceMetadata || reviewer.isNotEmpty
      ? reviewer
      : existingState.reviewer;
  final effectiveNote = replaceMetadata || note.isNotEmpty ? note : existingState.note;
  final revised =
      changed ||
      effectiveStatus != existingState.status ||
      effectiveReviewer != existingState.reviewer ||
      effectiveNote != existingState.note;
  if (!revised && ocrRuns.isEmpty) {
    return ProofreadEditResult(
      bytes: PackBuilder.from(pack).build(),
      originalText: originalRaw,
      newText: cleaned,
      changed: false,
    );
  }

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
    if (p == passage && (changed || oldStarts[p] == oldEnds[p])) {
      final (:lead, :tokens) = tokenisePassage(cleaned);
      builder.passage(pack.refs[p], lead: lead);
      newStarts[p] = builder.tokenCount;
      for (final (:word, :after) in tokens) {
        builder.token(word, after: after);
      }
      // An empty correction still needs a span. A point between passages
      // would attach the line, OCR and history to the preceding passage.
      if (tokens.isEmpty) builder.token('', after: '');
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

  final reanchor = changed || delta != 0;

  int remapStart(int index) {
    if (!reanchor) return index;
    if (index < targetOldStart) return index;
    if (index >= targetOldEnd) return index + delta;
    return targetNewStart;
  }

  int remapEnd(int index) {
    if (!reanchor) return index;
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

    final mappedStart = inTarget && reanchor ? targetNewStart : remapStart(a.start);
    final mappedEnd = inTarget && reanchor
        ? (a.start == a.end && a.type != 'line' ? targetNewStart : targetNewEnd)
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

  // Explicitly resetting a problematic passage must override inferred doubt.
  if (effectiveStatus != ProofreadStatus.unproofread ||
      pack.annotationsOf(passage).any((a) => a.type == 'doubt') ||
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

  if (revised) {
    builder.annotations.add(
      Annotation('proofread-revision', targetNewStart, targetNewEnd, {
        'before': currentText,
        'after': cleaned,
        'status': effectiveStatus.name,
        if (effectiveReviewer.isNotEmpty) 'reviewer': effectiveReviewer,
        if (effectiveNote.isNotEmpty) 'note': effectiveNote,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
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
    out = out.replaceAllMapped(_brokenHyphenRe, (m) => '${m[1]}${m[2]}');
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
    out = out.replaceAllMapped(_capitalVFixRe, (m) => 'U${m[1]}');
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

  var prefix = 0;
  final minLen = n < m ? n : m;
  while (prefix < minLen && a[prefix] == b[prefix]) {
    prefix++;
  }
  var suffix = 0;
  while (suffix < minLen - prefix && a[n - 1 - suffix] == b[m - 1 - suffix]) {
    suffix++;
  }

  final merged = <DiffSegment>[];
  DiffKind? currentKind;
  final buf = StringBuffer();
  void emit(DiffKind kind, String text) {
    if (currentKind == kind) {
      buf.write(text);
    } else {
      if (currentKind case final prev?) {
        merged.add(DiffSegment(prev, buf.toString()));
        buf.clear();
      }
      currentKind = kind;
      buf.write(text);
    }
  }

  for (var k = 0; k < prefix; k++) {
    emit(DiffKind.equal, a[k]);
  }

  final midN = n - prefix - suffix;
  final midM = m - prefix - suffix;
  if (midN > 0 && midM > 0) {
    // Standard LCS dynamic programming on the differing middle slice.
    final cols = midM + 1;
    final dp = Int32List((midN + 1) * cols);
    for (var i = midN - 1; i >= 0; i--) {
      final row = i * cols;
      final nextRow = row + cols;
      final ai = a[prefix + i];
      for (var j = midM - 1; j >= 0; j--) {
        if (ai == b[prefix + j]) {
          dp[row + j] = dp[nextRow + j + 1] + 1;
        } else {
          final down = dp[nextRow + j];
          final right = dp[row + j + 1];
          dp[row + j] = down >= right ? down : right;
        }
      }
    }

    var i = 0, j = 0;
    while (i < midN && j < midM) {
      if (a[prefix + i] == b[prefix + j]) {
        emit(DiffKind.equal, a[prefix + i]);
        i++;
        j++;
      } else if (dp[(i + 1) * cols + j] >= dp[i * cols + j + 1]) {
        emit(DiffKind.delete, a[prefix + i]);
        i++;
      } else {
        emit(DiffKind.insert, b[prefix + j]);
        j++;
      }
    }
    while (i < midN) {
      emit(DiffKind.delete, a[prefix + i++]);
    }
    while (j < midM) {
      emit(DiffKind.insert, b[prefix + j++]);
    }
  } else {
    for (var i = 0; i < midN; i++) {
      emit(DiffKind.delete, a[prefix + i]);
    }
    for (var j = 0; j < midM; j++) {
      emit(DiffKind.insert, b[prefix + j]);
    }
  }

  for (var k = n - suffix; k < n; k++) {
    emit(DiffKind.equal, a[k]);
  }
  if (currentKind case final lastKind?) {
    merged.add(DiffSegment(lastKind, buf.toString()));
  }
  return merged;
}

List<String> _diffTokens(String s) => [for (final m in _diffTokenRe.allMatches(s)) m.group(0)!];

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
    final after = buf.toString();
    if (after.trim() == text) continue;
    matches.add(BulkCorrectionMatch(passage: p, ref: pack.refs[p], before: text, after: after));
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
  final passageCount = pack.passageCount;
  final currentTextByPassage = <int, String>{};
  final initialTextByPassage = <int, String>{};
  final editedOrder = <int, int>{};
  final revisions = <({int passage, String before, String after})>[];

  for (final match in preview.matches) {
    final p = match.passage;
    if (p < 0 || p >= passageCount) {
      throw RangeError.index(p, pack.refs, 'passage');
    }
    final currentText = currentTextByPassage[p] ??= pack.passageText(p).trim();
    initialTextByPassage.putIfAbsent(p, () => currentText);
    final cleaned = match.after.trim();
    if (cleaned == currentText) continue;
    editedOrder.putIfAbsent(p, () => editedOrder.length);
    revisions.add((passage: p, before: currentText, after: cleaned));
    currentTextByPassage[p] = cleaned;
  }
  if (revisions.isEmpty) return PackBuilder.from(pack).build();

  final passageMeta =
      <
        int,
        ({
          ProofreadStatus status,
          String reviewer,
          String note,
          String originalRaw,
          bool hasDoubt,
          bool clearDoubt,
        })
      >{};
  for (final p in editedOrder.keys) {
    Annotation? proof;
    Annotation? ocr;
    var hasDoubt = false;
    for (final a in pack.annotationsOf(p)) {
      if (a.type == 'proofread') proof = a;
      if (a.type == 'ocr') ocr = a;
      if (a.type == 'doubt') hasDoubt = true;
    }
    final parsedStatus = proof != null ? _statusByName[proof.data['status']] : null;
    final existingStatus =
        parsedStatus ?? (hasDoubt ? ProofreadStatus.problematic : ProofreadStatus.unproofread);
    final effectiveReviewer = reviewer.isNotEmpty ? reviewer : (proof?.data['reviewer'] ?? '');
    final effectiveNote = proof?.data['note'] ?? '';
    final originalRaw = ocr?.data['raw'] ?? initialTextByPassage[p]!;
    final clearDoubt =
        existingStatus == ProofreadStatus.proofread || existingStatus == ProofreadStatus.validated;
    passageMeta[p] = (
      status: existingStatus,
      reviewer: effectiveReviewer,
      note: effectiveNote,
      originalRaw: originalRaw,
      hasDoubt: hasDoubt,
      clearDoubt: clearDoubt,
    );
  }

  // Preserve non-derived layer names (PackBuilder.from drops fold/word caches).
  final extraLayers = [
    for (final name in pack.layerNames)
      if (name != 'text' &&
          name != 'after' &&
          name != 'form' &&
          name != 'word' &&
          !name.endsWith('~'))
        (name, pack.layer(name)!),
  ];
  final textLayer = pack.layer('text')!;
  final afterLayer = pack.layer('after')!;

  final builder = PackBuilder(pack.info);
  final oldStarts = Int32List(passageCount);
  final oldEnds = Int32List(passageCount);
  final newStarts = Int32List(passageCount);
  final newEnds = Int32List(passageCount);

  for (var p = 0; p < passageCount; p++) {
    final os = pack.start(p);
    final oe = pack.end(p);
    oldStarts[p] = os;
    oldEnds[p] = oe;
    if (editedOrder.containsKey(p)) {
      final (:lead, :tokens) = tokenisePassage(currentTextByPassage[p]!);
      builder.passage(pack.refs[p], lead: lead);
      newStarts[p] = builder.tokenCount;
      for (final (:word, :after) in tokens) {
        builder.token(word, after: after);
      }
      // An empty correction still needs a span. A point between passages
      // would attach the line, OCR and history to the preceding passage.
      if (tokens.isEmpty) builder.token('', after: '');
      newEnds[p] = builder.tokenCount;
    } else {
      builder.passage(pack.refs[p], lead: pack.lead(p));
      newStarts[p] = builder.tokenCount;
      if (extraLayers.isEmpty) {
        for (var t = os; t < oe; t++) {
          builder.token(textLayer.value(t), after: afterLayer.value(t));
        }
      } else {
        for (var t = os; t < oe; t++) {
          builder.token(
            textLayer.value(t),
            after: afterLayer.value(t),
            layers: {
              for (final (name, layer) in extraLayers)
                if (layer.value(t) case final v when v.isNotEmpty) name: v,
            },
          );
        }
      }
      newEnds[p] = builder.tokenCount;
    }
  }

  final oldTokenCount = pack.tokenCount;
  final totalDelta = builder.tokenCount - oldTokenCount;

  int? targetPassageFor(Annotation a) {
    if (a.start < a.end) {
      if (a.start < 0 || a.start >= oldTokenCount) return null;
      final p = pack.passageOf(a.start);
      if (a.end <= oldEnds[p] && editedOrder.containsKey(p)) return p;
      return null;
    }
    final x = a.start;
    if (x < 0 || x > oldTokenCount) return null;
    final lastP = x < oldTokenCount ? pack.passageOf(x) : passageCount - 1;
    if (x == oldTokenCount && (oldStarts[lastP] != x || oldEnds[lastP] != x)) return null;
    int? best;
    var bestOrder = 0x7fffffff;
    if (editedOrder[lastP] case final ord?) {
      if (x >= oldStarts[lastP] &&
          x <= oldEnds[lastP] &&
          (x < oldEnds[lastP] || x == oldStarts[lastP])) {
        best = lastP;
        bestOrder = ord;
      }
    }
    var q = lastP - 1;
    while (q >= 0 && oldStarts[q] == x && oldEnds[q] == x) {
      if (editedOrder[q] case final ord? when ord < bestOrder) {
        best = q;
        bestOrder = ord;
      }
      q--;
    }
    return best;
  }

  int remapStart(int index) {
    if (index < 0) return index;
    if (index >= oldTokenCount) return index + totalDelta;
    final p = pack.passageOf(index);
    return editedOrder.containsKey(p) ? newStarts[p] : newStarts[p] + (index - oldStarts[p]);
  }

  int remapEnd(int index) {
    if (index <= 0) return index;
    if (index >= oldTokenCount) return index + totalDelta;
    final p = pack.passageOf(index - 1);
    return editedOrder.containsKey(p) ? newEnds[p] : newStarts[p] + (index - oldStarts[p]);
  }

  for (final a in pack.annotations) {
    final target = targetPassageFor(a);
    if (target != null) {
      if (a.type == 'proofread') continue;
      if (a.type == 'ocr') continue;
      if (passageMeta[target]!.clearDoubt && a.type == 'doubt') continue;
      final ns = newStarts[target];
      final ne = newEnds[target];
      final mappedEnd = a.start == a.end && a.type != 'line' ? ns : ne;
      builder.annotations.add(Annotation(a.type, ns, mappedEnd, a.data));
    } else {
      builder.annotations.add(Annotation(a.type, remapStart(a.start), remapEnd(a.end), a.data));
    }
  }

  final timestamp = DateTime.now().toUtc().toIso8601String();
  for (final MapEntry(key: p, value: meta) in passageMeta.entries) {
    final ns = newStarts[p];
    final ne = newEnds[p];
    builder.annotations.add(Annotation('ocr', ns, ne, {'raw': meta.originalRaw}));
    if (meta.status != ProofreadStatus.unproofread ||
        meta.hasDoubt ||
        meta.reviewer.isNotEmpty ||
        meta.note.isNotEmpty) {
      builder.annotations.add(
        Annotation('proofread', ns, ne, {
          'status': meta.status.name,
          if (meta.reviewer.isNotEmpty) 'reviewer': meta.reviewer,
          if (meta.note.isNotEmpty) 'note': meta.note,
        }),
      );
    }
  }
  for (final rev in revisions) {
    final p = rev.passage;
    final meta = passageMeta[p]!;
    builder.annotations.add(
      Annotation('proofread-revision', newStarts[p], newEnds[p], {
        'before': rev.before,
        'after': rev.after,
        'status': meta.status.name,
        if (meta.reviewer.isNotEmpty) 'reviewer': meta.reviewer,
        if (meta.note.isNotEmpty) 'note': meta.note,
        'timestamp': timestamp,
      }),
    );
  }

  return builder.build();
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
  final na = la.length, nb = lb.length;
  if ((na - nb).abs() > maxDist) return maxDist + 1;
  var prev = Int32List(nb + 1);
  var curr = Int32List(nb + 1);
  for (var j = 0; j <= nb; j++) {
    prev[j] = j;
  }
  for (var i = 0; i < na; i++) {
    curr[0] = i + 1;
    var rowMin = curr[0];
    final ai = la[i];
    for (var j = 0; j < nb; j++) {
      final del = prev[j + 1] + 1;
      final ins = curr[j] + 1;
      final sub = prev[j] + (ai == lb[j] ? 0 : 1);
      var v = del < ins ? del : ins;
      if (sub < v) v = sub;
      curr[j + 1] = v;
      if (v < rowMin) rowMin = v;
    }
    if (rowMin > maxDist) return maxDist + 1;
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[nb];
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
    final key = _ocrConfusionKey(word);
    final alike = _byKey[key];
    if (alike == null) return null;
    return _suggestOcrCorrections(
      word,
      alike,
      limit: 1,
      knownConfusionKey: key,
      candidatesMatchKey: true,
    ).firstOrNull?.word;
  }
}

/// Suggests OCR corrections for [word] from [vocabulary] using CrispSorter-style
/// confusion-pair matching (`ſ↔s`, `rn↔m`, `cl↔d`, `0↔o`, `1↔l`, `v↔u`,
/// Greek `ν↔v`, `ο↔o`) and bounded Levenshtein distance (≤ 2).
List<OcrSuggestion> suggestOcrCorrections(
  String word,
  Iterable<String> vocabulary, {
  int limit = 6,
}) => _suggestOcrCorrections(word, vocabulary, limit: limit);

List<OcrSuggestion> _suggestOcrCorrections(
  String word,
  Iterable<String> vocabulary, {
  required int limit,
  String? knownConfusionKey,
  bool candidatesMatchKey = false,
}) {
  final target = word.trim();
  if (target.isEmpty) return const [];
  final targetUntrimmed = target.length == word.length;
  final targetLower = target.toLowerCase();
  final targetConf = knownConfusionKey != null && targetUntrimmed
      ? knownConfusionKey
      : _ocrConfusionKey(target);
  final seen = <String>{targetLower};
  final out = <OcrSuggestion>[];

  for (final raw in vocabulary) {
    final cand = raw.trim();
    if (cand.isEmpty) continue;
    final lower = cand.toLowerCase();
    if (!seen.add(lower)) continue;
    final confHit =
        (candidatesMatchKey && targetUntrimmed && cand.length == raw.length) ||
        _ocrConfusionKey(cand) == targetConf;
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

/// The words of [text] with what stands between them.
({String lead, List<({String word, String after})> tokens}) tokenisePassage(String text) {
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
