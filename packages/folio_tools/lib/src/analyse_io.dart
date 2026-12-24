import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'analysis.dart';

/// Analyses the words of [text] with several isolates that read the model from
/// [path] and gives the new pack. With [onlyNames], only names are added.
Future<Uint8List> analyseText(
  Uint8List text,
  String path,
  String credit, {
  int workers = 2,
  bool onlyNames = false,
  void Function(double done)? onProgress,
}) async {
  final work = TextAnalysis(text, credit), port = ReceivePort();
  // Starting takes as long as some thousand words.
  final most = (work.text.tokenCount / 3000).ceil();
  final parts = work.parts(workers < most ? workers : most);
  final done = List.filled(parts.length, 0.0);
  port.listen((message) {
    final (int part, double share) = message as (int, double);
    done[part] = share;
    onProgress?.call(done.reduce((a, b) => a + b) / done.length);
  });
  try {
    return work.build(
      await Future.wait([
        for (final (i, (from, to)) in parts.indexed)
          _analysePart(text, path, i, from, to, onlyNames, port.sendPort),
      ]),
    );
  } finally {
    port.close();
  }
}

Future<AnalysedPart> _analysePart(
  Uint8List text,
  String path,
  int part,
  int from,
  int to,
  bool onlyNames,
  SendPort progress,
) => Isolate.run(() {
  AnalysedPart? result;
  var told = 0.0;
  final model = File(path).readAsBytesSync();
  final steps = TextAnalysis(text, '').run(model, from, to, onlyNames: onlyNames);
  for (final (done, found) in steps) {
    result = found;
    if (done - told > 0.01) progress.send((part, told = done));
  }
  return result!;
});
