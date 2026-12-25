import 'dart:io';

import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:http/http.dart' as http;

/// Makes the directions for the search by meaning of the large texts, for the
/// web app's site to offer. What the folder has already stays. The library at
/// `$FOLIO_HOME` needs the model "meaning", keeps the texts, and what is done of
/// them if this is stopped. With `$CRISPEMBED_LIBRARY`, a Bible takes some ten
/// minutes.
///
///     dart run tool/meanings.dart folder [id …]
Future<void> main(List<String> arguments) async {
  final folder = arguments.first, library = FolderLibrary.standard();
  Directory(folder).createSync(recursive: true);
  final client = http.Client();
  for (final id in arguments.length > 1 ? arguments.skip(1) : finishedMeanings.keys) {
    final target = File('$folder/$id.$finishedModel');
    if (target.existsSync()) continue;
    if (!File('${library.folder.path}/$id.folio').existsSync()) {
      final entry = catalogue.firstWhere((e) => e.info().id == id);
      await library.store((await download(entry, client)).bytes);
    }
    final pack = await library.open(id);
    final index = (await openMeaning(library, pack, model: finishedModel))!;
    await prepareMeaning(library, index).drain<void>();
    target.writeAsBytesSync(await index.finished());
    stdout.writeln('$id: ${index.done} parts, ${target.lengthSync() ~/ 1e6} MB');
  }
  client.close();
  exit(0);
}
