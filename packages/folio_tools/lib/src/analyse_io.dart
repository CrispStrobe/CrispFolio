import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'analysis.dart';
import 'cancel.dart';

/// Analyses the words of [text] with several isolates that read the model from
/// [path] and gives the new pack. With [onlyNames], only names are added.
Future<Uint8List> analyseText(
  Uint8List text,
  String path,
  String credit, {
  int workers = 2,
  bool onlyNames = false,
  void Function(double done)? onProgress,
  CancellationToken? cancel,
}) async {
  cancel?.throwIfCancelled();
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
  final running = <Isolate>[];
  var stopped = false;
  final stopCancel = cancel?.onCancel(() {
    stopped = true;
    for (final isolate in List.of(running)) {
      isolate.kill(priority: Isolate.immediate);
    }
  });
  try {
    final analysed = await Future.wait([
      for (final (i, (from, to)) in parts.indexed)
        _analysePart(text, path, i, from, to, onlyNames, port.sendPort, running, () => stopped),
    ]);
    cancel?.throwIfCancelled();
    return work.build(analysed);
  } finally {
    stopCancel?.call();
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
  List<Isolate> running,
  bool Function() isStopped,
) async {
  if (isStopped()) throw const CancelledException();
  final resultPort = ReceivePort();
  final errorPort = ReceivePort();
  final exitPort = ReceivePort();
  final completer = Completer<AnalysedPart>();
  Isolate? isolate;

  void finish() {
    resultPort.close();
    errorPort.close();
    exitPort.close();
    if (isolate != null) running.remove(isolate);
  }

  resultPort.listen((message) {
    if (!completer.isCompleted) {
      switch (message) {
        case (true, final AnalysedPart found):
          completer.complete(found);
        case (false, final Object error, final StackTrace stack):
          completer.completeError(error, stack);
        default:
          completer.completeError(StateError('Unexpected worker message'));
      }
    }
    finish();
  });
  errorPort.listen((message) {
    if (!completer.isCompleted) {
      final list = message as List<Object?>;
      completer.completeError(
        StateError('${list.first}'),
        list.length > 1 && list[1] is String ? StackTrace.fromString(list[1]! as String) : null,
      );
    }
    finish();
  });
  exitPort.listen((_) {
    if (!completer.isCompleted) {
      completer.completeError(
        isStopped()
            ? const CancelledException()
            : StateError('Analysis worker exited unexpectedly'),
      );
    }
    finish();
  });

  try {
    isolate = await Isolate.spawn(
      _runAnalysisPart,
      (text, path, part, from, to, onlyNames, progress, resultPort.sendPort),
      onError: errorPort.sendPort,
      onExit: exitPort.sendPort,
      errorsAreFatal: true,
    );
  } on Object {
    finish();
    rethrow;
  }
  if (isStopped()) {
    isolate.kill(priority: Isolate.immediate);
    if (!completer.isCompleted) completer.completeError(const CancelledException());
    finish();
    return completer.future;
  }
  running.add(isolate);
  return completer.future;
}

void _runAnalysisPart((Uint8List, String, int, int, int, bool, SendPort, SendPort) args) {
  final (text, path, part, from, to, onlyNames, progress, reply) = args;
  try {
    AnalysedPart? result;
    var told = 0.0;
    final model = File(path).readAsBytesSync();
    final steps = TextAnalysis(text, '').run(model, from, to, onlyNames: onlyNames);
    for (final (done, found) in steps) {
      result = found;
      if (done - told > 0.01) progress.send((part, told = done));
    }
    reply.send((true, result!));
  } on Object catch (e, s) {
    reply.send((false, e, s));
  }
}
