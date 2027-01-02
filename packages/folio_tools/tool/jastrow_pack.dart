import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

/// Builds the prebuilt Jastrow pack from the print-collated TEI XML.
///
///     dart run tool/jastrow_pack.dart SOURCE.xml OUTPUT.folio.gz
Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tool/jastrow_pack.dart SOURCE.xml OUTPUT.folio.gz');
    exitCode = 64;
    return;
  }
  final entry = catalogue.firstWhere((e) => e.info().id == 'jastrow');
  final info = entry.info();
  final source = File(args[0]).readAsStringSync();
  final result = importTeiDictionary(source, info);
  final bytes = result.pack.build();
  final opened = Pack.open(bytes);
  if (opened.passageCount != 32512) {
    throw StateError('Expected 32512 Jastrow articles, got ${opened.passageCount}');
  }
  final packed = GZipCodec(level: 9).encode(bytes);
  final out = File(args[1])..parent.createSync(recursive: true);
  out.writeAsBytesSync(packed);
  stdout.writeln(
    '${info.id}: ${opened.passageCount} articles, ${opened.tokenCount} tokens, '
    '${bytes.length} bytes, ${packed.length} packed, ${result.warnings.length} warnings',
  );
}
