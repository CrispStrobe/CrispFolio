/// Replay publication from a directory of original OpenITI files named
/// after their upstream filenames. The catalogue checks size and SHA-256.
library;

import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  final [inputs, destination] = args;
  final dir = Directory(destination)..createSync(recursive: true);
  for (final entry in catalogue.where((e) => e.ticket.startsWith('openiti-'))) {
    final result = await entry.build(
      (uri, {range}) => File('$inputs/${uri.pathSegments.last}').readAsBytes(),
    );
    final pack = Pack.open(result.pack.build());
    final out = File('${dir.path}/${entry.ticket}.txt').openWrite();
    try {
      for (var i = 0; i < pack.passageCount; i++) {
        if (i > 0) out.write('\n');
        out.write(pack.passageText(i));
      }
    } finally {
      await out.close();
    }
  }
}
