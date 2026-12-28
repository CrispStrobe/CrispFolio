import 'pack.dart';

/// Imported timestamps refer to a particular recording and edition. They are
/// evidence supplied by the recording manifest, never synthesized timings.
class AudioCue {
  const AudioCue(this.ref, this.startMs, this.endMs, {this.token});
  final String ref;
  final int startMs;
  final int endMs;

  /// Optional zero-based token offset inside the referenced passage.
  final int? token;
}

class ReadAlongManifest {
  ReadAlongManifest({
    required this.edition,
    required this.editionSha256,
    required this.recordingSha256,
    required this.narrator,
    required this.credit,
    required this.source,
    required this.recordingLicence,
    required this.durationMs,
    required Iterable<AudioCue> cues,
  }) : cues = List.unmodifiable(cues) {
    final digest = RegExp(r'^[0-9a-f]{64}$');
    if (!digest.hasMatch(editionSha256) ||
        !digest.hasMatch(recordingSha256) ||
        [edition, narrator, credit, source, recordingLicence].any((s) => s.trim().isEmpty) ||
        durationMs <= 0 ||
        this.cues.isEmpty) {
      throw const FormatException('Incomplete recording provenance or timing');
    }
    var end = 0;
    for (final cue in this.cues) {
      if (cue.ref.isEmpty ||
          cue.startMs < end ||
          cue.endMs <= cue.startMs ||
          cue.endMs > durationMs ||
          (cue.token != null && cue.token! < 0)) {
        throw const FormatException('Invalid or overlapping audio cues');
      }
      end = cue.endMs;
    }
  }

  final String edition, editionSha256, recordingSha256, narrator, credit, source, recordingLicence;
  final int durationMs;
  final List<AudioCue> cues;

  /// Validation is independent of permission to play/download a recording.
  /// The caller verifies both hashes against actual bytes before use.
  bool matches(Pack pack, String packDigest, String recordingDigest) {
    if (pack.info.id != edition ||
        packDigest != editionSha256 ||
        recordingDigest != recordingSha256) {
      return false;
    }
    var previousPassage = -1, previousToken = -1;
    for (final cue in cues) {
      final p = pack.find(cue.ref).where((p) => pack.refs[p] == cue.ref).firstOrNull;
      final t = cue.token ?? -1;
      if (p == null ||
          p < previousPassage ||
          (p == previousPassage && t <= previousToken) ||
          (cue.token != null && t >= pack.end(p) - pack.start(p))) {
        return false;
      }
      previousPassage = p;
      previousToken = t;
    }
    return true;
  }

  /// Seeking in silence or outside the recording yields no highlighted text.
  AudioCue? at(int milliseconds) {
    var low = 0, high = cues.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (cues[mid].startMs <= milliseconds) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    if (low == 0) return null;
    final cue = cues[low - 1];
    return milliseconds < cue.endMs ? cue : null;
  }
}
