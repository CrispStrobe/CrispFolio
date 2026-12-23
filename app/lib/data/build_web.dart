import 'dart:typed_data';

import 'build.dart';

/// Browsers have no isolates: the page stands still while a pack is built.
Future<Built> downloadPack(String id, void Function(int bytes) onBytes) =>
    buildFromCatalogue(id, onBytes);

/// Links the words of a translation to its source and gives the new pack. The
/// work is cut into pieces, with time for the page between them.
Future<Uint8List> linkWords(LinkJob job, void Function(double done) onProgress) async {
  final links = startLinking(job);
  final clock = Stopwatch()..start();
  for (final done in links.run()) {
    if (clock.elapsedMilliseconds < 40) continue;
    onProgress(done);
    await Future<void>.delayed(Duration.zero);
    clock.reset();
  }
  return links.pack;
}
