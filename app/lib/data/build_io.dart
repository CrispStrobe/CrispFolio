import 'dart:isolate';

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
