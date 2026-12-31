import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:folio_tools/folio_tools.dart';
import 'package:web/web.dart' show Event, MessageEvent, Worker, WorkerOptions;

import 'model_catalogue.dart' show browserModelRequirement;
import 'storage.dart';

/// Keep the reader responsive and allow immediate cancellation during inference.
/// The runtime receives a copy of the installed model, never a URL or credentials.
Future<Json> predictBrowserNlp(
  Storage storage,
  CrispNlpModel model,
  String text,
  CancellationToken cancel, {
  String? candidates,
}) async {
  cancel.throwIfCancelled();
  if (browserModelRequirement(model, 1) != null || model.sha256 == null) {
    throw UserError('CrispNLP requires the desktop app.');
  }
  if (text.trim().isEmpty || text.contains('\u0000') || utf8.encode(text).length > 65536) {
    throw UserError('Choose a non-empty passage of at most 64 KiB.');
  }
  final bytes = await storage.read('model-${model.id}.gguf');
  cancel.throwIfCancelled();
  if (bytes == null) throw UserError('The model is not on this device');
  final result = Completer<String>();
  final worker = Worker('crisp_nlp_worker.mjs'.toJS, WorkerOptions(type: 'module'));
  void fail(Object error) {
    if (!result.isCompleted) result.completeError(error);
  }

  final detach = cancel.onCancel(() => fail(const CancelledException()));
  try {
    worker.onerror = ((Event event) {
      event.preventDefault();
      fail(UserError('Could not load the CrispNLP analysis engine.'));
    }).toJS;
    worker.onmessage = ((MessageEvent event) {
      if (result.isCompleted) return;
      final data = event.data.dartify();
      if (data case [true, final String output]) {
        result.complete(output);
      } else {
        fail(UserError('Invalid token in the CrispNLP analysis.'));
      }
    }).toJS;
    worker.postMessage(
      [
        bytes.toJS,
        model.sha256!.toJS,
        text.toJS,
        model.language.toJS,
        if (candidates != null) candidates.toJS,
      ].toJS,
    );
    final output = await result.future.timeout(const Duration(seconds: 60));
    cancel.throwIfCancelled();
    return parseCrispNlp(text, output);
  } finally {
    detach();
    worker.terminate();
  }
}
