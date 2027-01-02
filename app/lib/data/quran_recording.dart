import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show importQulAudioAlignment;

/// A local per-ayah MP3 paired with QUL word segments. EveryAyah streams
/// have no recording-specific verified cues and are never timed by inference.
class QuranRecording {
  QuranRecording._(this.audio, this.manifest, this.passage, this._first);

  final Uint8List audio;
  final ReadAlongManifest manifest;
  final int passage;
  final int _first;

  static const audioLimit = 16 * 1024 * 1024;
  static const jsonLimit = 256 * 1024;

  int? tokenAt(Duration time) {
    final token = manifest.at(time.inMilliseconds)?.token;
    return token == null ? null : _first + token;
  }

  static QuranRecording verify(Pack pack, Uint8List audio, Uint8List json) {
    const invalid = FormatException('Invalid Quran recording or timing data');
    if (!isQuran(pack) ||
        pack.info.language != 'ar' ||
        audio.isEmpty ||
        audio.length > audioLimit ||
        json.length > jsonLimit) {
      throw invalid;
    }
    final source = utf8.decode(json);
    final data = jsonDecode(source);
    if (data is! Map<String, Object?>) throw invalid;
    String field(String key) {
      final value = data[key];
      if (value is! String || value.trim().isEmpty) throw invalid;
      return value;
    }

    final rows = data['verses'];
    if (rows is! List<Object?> || rows.length != 1) throw invalid;
    final row = rows.single;
    if (row is! Map<String, Object?>) throw invalid;
    final segments = row['segments'];
    if (segments is! List<Object?> || segments.isEmpty) throw invalid;
    // The general importer also supports sparse alignments. Here we require
    // every word, in order, and refuse a single dropped or malformed segment.
    for (final (i, segment) in segments.indexed) {
      if (segment case [final int word, final int from, final int to]
          when word == i + 1 && from >= 0 && to > from) {
        continue;
      }
      throw invalid;
    }
    final manifest = importQulAudioAlignment(
      source,
      editionId: field('edition'),
      editionSha256: field('editionSha256'),
      recordingSha256: field('recordingSha256'),
      narrator: field('narrator'),
      credit: field('credit'),
      sourceUrl: field('source'),
      recordingLicence: field('recordingLicence'),
    );
    if (manifest.cues.length != segments.length ||
        !manifest.matches(
          pack,
          sha256.convert(pack.bytes).toString(),
          sha256.convert(audio).toString(),
        )) {
      throw invalid;
    }
    final p = pack.find(manifest.cues.first.ref).single;
    if (pack.end(p) - pack.start(p) != segments.length) throw invalid;
    return QuranRecording._(audio, manifest, p, pack.start(p));
  }
}
