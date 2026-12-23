import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'storage.dart';

export 'build_io.dart'
    if (dart.library.js_interop) 'build_web.dart'
    show addTo, downloadPack, linkWords, openModels;

/// Models on this device.
abstract interface class ModelStore {
  /// Whether this device can take [model] in.
  bool canHold(LocalModel model);

  Future<Set<String>> installed();
  Future<void> get(LocalModel model, void Function(double done) onProgress);
  Future<void> remove(String id);
  Future<Translator> open(String id);
  Future<Encoder> openEncoder(String id);
}

typedef OpenModels = ModelStore Function(Storage storage);

/// A finished pack with what the importer could not read.
typedef Built = ({Uint8List bytes, Map<String, int> warnings});

Future<Built> buildFromCatalogue(
  String id,
  void Function(int bytes) onBytes, {
  http.Client? client,
}) async {
  client ??= http.Client();
  try {
    final entry = catalogue.firstWhere((e) => e.info().id == id);
    final result = await download(entry, client, onBytes: onBytes);
    return (bytes: result.pack.build(), warnings: result.warnings);
  } finally {
    client.close();
  }
}

/// What can be added to the words of a text.
enum Addition { lemmas, meanings }

/// A text, and the files to take the addition from.
typedef TextJob = ({Addition add, Uint8List text, List<Uint8List> sources});

Uint8List addNow(TextJob job) => switch (job.add) {
  Addition.lemmas => withLemmas(job.text, job.sources),
  Addition.meanings => withMeanings(job.text, job.sources.single),
};

/// The files of a translation and its source, and of texts to learn from.
typedef LinkJob = ({Uint8List source, Uint8List translation, List<(Uint8List, Uint8List)> helpers});

TranslationLinks startLinking(LinkJob job) =>
    TranslationLinks.ofFiles(job.source, job.translation, helpers: job.helpers);
