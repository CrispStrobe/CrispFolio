import 'dart:isolate';
import 'dart:typed_data';

import 'build.dart';

/// Downloads and builds a pack beside the app, so that it stays responsive.
Future<Built> downloadPack(String id, void Function(int bytes) onBytes) async {
  final port = ReceivePort()..listen((bytes) => onBytes(bytes as int));
  try {
    return await _inIsolate(id, port.sendPort);
  } finally {
    port.close();
  }
}

Future<Built> _inIsolate(String id, SendPort progress) =>
    Isolate.run(() => buildFromCatalogue(id, progress.send));

/// Links the words of a translation to its source and gives the new pack.
Future<Uint8List> linkWords(LinkJob job, void Function(double done) onProgress) async {
  final port = ReceivePort()..listen((done) => onProgress(done as double));
  try {
    return await _linkInIsolate(job, port.sendPort);
  } finally {
    port.close();
  }
}

Future<Uint8List> _linkInIsolate(LinkJob job, SendPort progress) => Isolate.run(() {
  final links = startLinking(job);
  var told = 0.0;
  for (final done in links.run()) {
    if (done - told < 0.01) continue;
    progress.send(told = done);
  }
  return links.pack;
});
