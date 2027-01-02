import 'dart:convert';

import 'package:folio_core/folio_core.dart';

/// Imports OpenSLR SLR132 (`MIT`, Tier A) `all_ayat.json` or TSV recitation
/// alignment metadata into a SHA-256-verified [ReadAlongManifest].
///
/// Multi-GB audio recordings stay external/on-demand; only the cue manifest
/// and cryptographic digests are stored locally.
ReadAlongManifest importOpenSlrSlr132Manifest(
  String allAyatJson, {
  required String editionId,
  required String editionSha256,
  required String recordingSha256,
  required String narrator,
  required String sourceUrl,
  int? suraFilter,
  int defaultAyahDurationMs = 4000,
}) {
  final decoded = jsonDecode(allAyatJson);
  final List<Object?> items;
  if (decoded is List) {
    items = decoded;
  } else if (decoded is Map<String, Object?> && decoded['ayat'] is List) {
    items = decoded['ayat']! as List<Object?>;
  } else {
    throw const FormatException('Expected JSON list or {"ayat": [...]} for OpenSLR SLR132');
  }

  final cues = <AudioCue>[];
  var cursorMs = 0;
  for (final raw in items) {
    if (raw is! Map<String, Object?>) continue;
    final s = (raw['sura'] ?? raw['surah'] ?? raw['chapter']) as num?;
    final a = (raw['aya'] ?? raw['ayah'] ?? raw['verse']) as num?;
    if (s == null || a == null) continue;
    if (suraFilter != null && s.toInt() != suraFilter) continue;

    final start =
        (raw['start_ms'] as num?)?.round() ??
        (raw['start'] is num ? ((raw['start']! as num) * 1000).round() : cursorMs);
    final end =
        (raw['end_ms'] as num?)?.round() ??
        (raw['end'] is num
            ? ((raw['end']! as num) * 1000).round()
            : start + ((raw['duration_ms'] as num?)?.round() ?? defaultAyahDurationMs));
    if (end <= start) continue;
    cues.add(AudioCue('${s.toInt()}.${a.toInt()}', start, end));
    cursorMs = end;
  }
  if (cues.isEmpty) {
    throw const FormatException('No valid OpenSLR SLR132 ayah cues found');
  }
  final durationMs = cues.last.endMs;
  return ReadAlongManifest(
    edition: editionId,
    editionSha256: editionSha256,
    recordingSha256: recordingSha256,
    narrator: narrator,
    credit: 'OpenSLR SLR132 Quran Speech-to-Text Dataset (MIT), https://www.openslr.org/132/',
    source: sourceUrl,
    recordingLicence: 'MIT',
    durationMs: durationMs,
    cues: cues,
  );
}

/// Imports QUL (`qul.tarteel.ai`) ayah- and word-level audio alignment JSON
/// (`{"verses": [{"verse_key": "1:1", "timestamp_from": 0, "timestamp_to": 3500, "segments": [[1, 0, 800], ...]}]}`)
/// into a [ReadAlongManifest], enforcing explicit per-reciter [Licence.parse].
ReadAlongManifest importQulAudioAlignment(
  String sourceJson, {
  required String editionId,
  required String editionSha256,
  required String recordingSha256,
  required String narrator,
  required String credit,
  required String sourceUrl,
  required String recordingLicence,
  bool wordLevel = true,
}) {
  // Reject unreviewed/unknown licences immediately.
  Licence.parse(recordingLicence);
  final decoded = jsonDecode(sourceJson);
  final List<Object?> verses;
  if (decoded is Map<String, Object?> && decoded['verses'] is List) {
    verses = decoded['verses']! as List<Object?>;
  } else if (decoded is List) {
    verses = decoded;
  } else {
    throw const FormatException('Expected QUL audio alignment JSON with "verses" list');
  }

  final cues = <AudioCue>[];
  var maxEnd = 0;
  for (final raw in verses) {
    if (raw is! Map<String, Object?>) continue;
    final key = '${raw['verse_key'] ?? raw['ref'] ?? ''}'.trim().replaceAll(':', '.');
    if (key.isEmpty) continue;
    final segments = raw['segments'] as List?;
    if (wordLevel && segments != null && segments.isNotEmpty) {
      for (final seg in segments) {
        if (seg is! List || seg.length < 3) continue;
        final wordNum = (seg[0] as num?)?.toInt();
        final startMs = (seg[1] as num?)?.round();
        final endMs = (seg[2] as num?)?.round();
        if (wordNum == null ||
            wordNum < 1 ||
            startMs == null ||
            endMs == null ||
            endMs <= startMs) {
          continue;
        }
        if (cues.isNotEmpty && startMs < cues.last.endMs) continue;
        cues.add(AudioCue(key, startMs, endMs, token: wordNum - 1));
        if (endMs > maxEnd) maxEnd = endMs;
      }
    } else {
      final startMs = (raw['timestamp_from'] as num?)?.round();
      final endMs = (raw['timestamp_to'] as num?)?.round();
      if (startMs == null || endMs == null || endMs <= startMs) continue;
      if (cues.isNotEmpty && startMs < cues.last.endMs) continue;
      cues.add(AudioCue(key, startMs, endMs));
      if (endMs > maxEnd) maxEnd = endMs;
    }
  }
  if (cues.isEmpty) {
    throw const FormatException('No valid QUL audio alignment cues found');
  }
  return ReadAlongManifest(
    edition: editionId,
    editionSha256: editionSha256,
    recordingSha256: recordingSha256,
    narrator: narrator,
    credit: credit,
    source: sourceUrl,
    recordingLicence: recordingLicence,
    durationMs: maxEnd,
    cues: cues,
  );
}
