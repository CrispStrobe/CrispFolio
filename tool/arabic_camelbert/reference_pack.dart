/// Builds an unpointed pack for the offline Arabic reference benchmark.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/arabic_camelbert/reference_pack.dart SOURCE.json OUTPUT.folio',
    );
    exitCode = 64;
    return;
  }
  final [input, output] = args;
  if (File(output).existsSync()) throw FileSystemException('Choose a new output file', output);
  final data = jsonDecode(File(input).readAsStringSync()) as Map<String, Object?>;
  final id = data['id'] as String;
  final title = data['title'] as String;
  final pack = PackBuilder(
    PackInfo(
      id: '$id-reference-benchmark',
      title: title,
      edition: title,
      language: 'ar',
      licence: Licence.parse(data['license'] as String),
      source: data['source'] as String,
      attribution: data['attribution'] as String,
      revision: 'sha256:${data['sha256']}',
    ),
  );
  for (final passage in (data['passages'] as List<Object?>).cast<Map<String, Object?>>()) {
    pack.passage(passage['ref'] as String);
    for (final token in (passage['tokens'] as List<Object?>).cast<Map<String, Object?>>()) {
      pack.token(token['word'] as String, after: token['after'] as String);
    }
  }
  File(output).writeAsBytesSync(pack.build());
}
