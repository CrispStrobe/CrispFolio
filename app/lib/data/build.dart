import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;

export 'build_io.dart' if (dart.library.js_interop) 'build_web.dart' show downloadPack, linkWords;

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

/// The files of a translation and its source, and of texts to learn from.
typedef LinkJob = ({Uint8List source, Uint8List translation, List<(Uint8List, Uint8List)> helpers});

TranslationLinks startLinking(LinkJob job) =>
    TranslationLinks.ofFiles(job.source, job.translation, helpers: job.helpers);
