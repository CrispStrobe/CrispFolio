/// Local-only diagnostic vector interchange. Splits encoder and scoring
/// processes to avoid retaining model memory while evaluating candidate pools.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

Map<String, Object> vectorIdentity(
  List<String> texts, {
  required String inputSha,
  required String modelSha,
  required String prompt,
}) => {
  'format': 'crispfolio-semantic-diagnostic-v1',
  'inputSha256': inputSha,
  'modelSha256': modelSha,
  'prompt': prompt,
  'count': texts.length,
  'sequenceSha256': sha256.convert(utf8.encode(jsonEncode(texts))).toString(),
};

/// Stream records to disk rather than holding all model allocations. Refuse
/// partial or swapped caches on reading. The producer's hash is provenance,
/// not an independent attestation of model execution.
void writeDiagnosticVectors(
  File file,
  List<String> texts,
  Map<String, Object> identity,
  ({Float32List vector, bool truncated}) Function(String) encode,
) {
  final sink = file.openSync(mode: FileMode.write);
  try {
    sink.writeStringSync('${jsonEncode(identity)}\n');
    for (final (i, text) in texts.indexed) {
      final result = encode(text);
      sink.writeStringSync(
        '${jsonEncode({'index': i, 'truncated': result.truncated, 'vector': result.vector})}\n',
      );
    }
    sink.flushSync();
  } finally {
    sink.closeSync();
  }
}

({Map<String, Float32List> vectors, int truncated, String digest}) readDiagnosticVectors(
  File file,
  List<String> texts,
  Map<String, Object> identity,
) {
  final raw = file.readAsBytesSync();
  final lines = const LineSplitter().convert(utf8.decode(raw));
  if (lines.length != texts.length + 1 || lines.isEmpty) {
    throw ArgumentError('Incomplete vector cache');
  }
  final header = jsonDecode(lines.first) as Map;
  if (header.length != identity.length ||
      !identity.entries.every((e) => header[e.key] == e.value)) {
    throw ArgumentError('Vector identity mismatch');
  }
  final vectors = <String, Float32List>{};
  var truncated = 0, dimension = 0;
  for (final (i, text) in texts.indexed) {
    final row = jsonDecode(lines[i + 1]) as Map;
    if (row['index'] != i || row['truncated'] is! bool || row['vector'] is! List) {
      throw ArgumentError('Invalid vector record');
    }
    final values = (row['vector'] as List).map((v) => (v as num).toDouble()).toList();
    final vector = Float32List.fromList(values);
    if (dimension == 0) dimension = vector.length;
    if (dimension == 0 ||
        vector.length != dimension ||
        vector.any((v) => !v.isFinite) ||
        vector.every((v) => v == 0)) {
      throw ArgumentError('Invalid vector dimensions or values');
    }
    if (row['truncated'] == true) truncated++;
    vectors[text] = vector;
  }
  return (vectors: vectors, truncated: truncated, digest: sha256.convert(raw).toString());
}

/// Continue an interrupted local diagnostic without re-encoding completed
/// records. Validate the entire complete prefix before appending. Only a
/// final unterminated record may be discarded, never a malformed full line.
void resumeDiagnosticVectors(
  File file,
  List<String> texts,
  Map<String, Object> identity,
  ({Float32List vector, bool truncated}) Function(String) encode, {
  bool Function(String)? requireUntruncated,
}) {
  if (!file.existsSync() || file.lengthSync() == 0) {
    writeDiagnosticVectors(file, texts, identity, (text) {
      final result = encode(text);
      if (result.truncated && (requireUntruncated?.call(text) ?? false)) {
        throw ArgumentError('Invalid vector resume record');
      }
      return result;
    });
    return;
  }
  final raw = file.readAsBytesSync();
  final end = raw.lastIndexOf(10) + 1;
  if (end == 0) throw ArgumentError('Incomplete vector identity');
  final lines = const LineSplitter().convert(utf8.decode(raw.sublist(0, end)));
  final header = jsonDecode(lines.first) as Map;
  if (header.length != identity.length ||
      !identity.entries.every((e) => header[e.key] == e.value) ||
      lines.length > texts.length + 1 ||
      lines.length == texts.length + 1 && end != raw.length) {
    throw ArgumentError('Vector resume identity or count mismatch');
  }
  var dimension = 0;
  void validate(int index, Float32List vector, bool truncated) {
    if (dimension == 0) dimension = vector.length;
    if (dimension == 0 ||
        vector.length != dimension ||
        vector.any((v) => !v.isFinite) ||
        vector.every((v) => v == 0) ||
        truncated && (requireUntruncated?.call(texts[index]) ?? false)) {
      throw ArgumentError('Invalid vector resume record');
    }
  }

  for (var i = 0; i < lines.length - 1; i++) {
    final row = jsonDecode(lines[i + 1]) as Map;
    if (row['index'] != i || row['truncated'] is! bool || row['vector'] is! List) {
      throw ArgumentError('Invalid vector resume sequence');
    }
    validate(
      i,
      Float32List.fromList((row['vector'] as List).map((v) => (v as num).toDouble()).toList()),
      row['truncated'] as bool,
    );
  }
  final sink = file.openSync(mode: FileMode.append);
  try {
    sink.truncateSync(end);
    sink.setPositionSync(end);
    for (var i = lines.length - 1; i < texts.length; i++) {
      final result = encode(texts[i]);
      validate(i, result.vector, result.truncated);
      sink.writeStringSync(
        '${jsonEncode({'index': i, 'truncated': result.truncated, 'vector': result.vector})}\n',
      );
      // Keep every completed record available after a later interruption.
      sink.flushSync();
    }
  } finally {
    sink.closeSync();
  }
}
