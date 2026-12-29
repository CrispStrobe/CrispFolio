/// Offline reader E5 encoder; separate from labels and policy selection.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_translate/src/gguf.dart';
import 'package:folio_translate/src/meaning.dart';

import 'semantic_vector_cache.dart';

const smallModelSha =
    '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8';
const baseModelSha =
    '30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf';
void main(List<String> args) {
  final flags = args.skip(3).toList();
  if (args.length < 3 ||
      flags.toSet().length != flags.length ||
      flags.any((flag) => flag != '--passage' && flag != '--base')) {
    throw ArgumentError(
      'Usage: <prepared split JSON> <E5 GGUF> <local vector jsonl> [--passage] [--base]',
    );
  }
  final prompt = flags.contains('--passage') ? 'passage: ' : 'query: ';
  final base = flags.contains('--base');
  final modelSha = base ? baseModelSha : smallModelSha;
  final input = File(args[0]).readAsBytesSync();
  final data = jsonDecode(utf8.decode(input)) as Map;
  final strings = <String>{
    for (final panel in (data['pairs'] as Map).values)
      for (final row in panel['rows'] as List)
        for (final side in ['source', 'target']) row[side] as String,
  }.toList();
  final model = File(args[1]).readAsBytesSync();
  if (model.length != (base ? 301746048 : 131624960) ||
      sha256.convert(model).toString() != modelSha) {
    throw ArgumentError('Unverified reader E5 model');
  }
  final encoder = MeaningModel(GgufFile(model));
  final identity = vectorIdentity(
    strings,
    inputSha: sha256.convert(input).toString(),
    modelSha: modelSha,
    prompt: prompt,
  );
  var n = 0;
  resumeDiagnosticVectors(File(args[2]), strings, identity, (text) {
    final truncated = encoder.encode('$prompt$text', longest: 257).length > 256;
    if (truncated) throw StateError('Unexpected truncated sentence');
    final vector = encoder.vector('$prompt$text');
    if (++n % 20 == 0) stderr.writeln('Encoded $n new vectors');
    return (vector: vector, truncated: truncated);
  }, requireUntruncated: (_) => true);
}
