import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;

export 'build_io.dart' if (dart.library.js_interop) 'build_web.dart' show downloadPack;

/// A finished pack with what the importer could not read.
typedef Built = ({Uint8List bytes, Map<String, int> warnings});

Future<Built> buildFromCatalogue(String id, void Function(int bytes) onBytes) async {
  final client = http.Client();
  try {
    final entry = catalogue.firstWhere((e) => e.info().id == id);
    final result = await download(entry, client, onBytes: onBytes);
    return (bytes: result.pack.build(), warnings: result.warnings);
  } finally {
    client.close();
  }
}
