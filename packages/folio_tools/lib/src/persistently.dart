import 'dart:async';

import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'library.dart';

/// A server that is too busy, and how long it wants to be left alone.
class _Busy implements Exception {
  _Busy(this.message, this.wait);

  final String message;
  final Duration wait;
}

/// Does [work], and again if the server was busy or the connection broke: four
/// times in all, with a [pause] in between that doubles each time. [furtherOn]
/// tells whether the last attempt got further than all before; then the count
/// begins anew.
Future<T> persistently<T>(
  Duration pause,
  Future<T> Function() work, {
  bool Function()? furtherOn,
  CancellationToken? cancel,
}) async {
  for (var turn = 1; ; turn++) {
    cancel?.throwIfCancelled();
    var wait = Duration.zero;
    try {
      return await work();
    } on CancelledException {
      rethrow;
    } on _Busy catch (e) {
      cancel?.throwIfCancelled();
      if (turn == 4) throw UserError(e.message);
      wait = e.wait;
    } on http.ClientException {
      cancel?.throwIfCancelled();
      if (furtherOn?.call() ?? false) turn = 1;
      if (turn == 4) rethrow;
    } on TimeoutException {
      cancel?.throwIfCancelled();
      if (furtherOn?.call() ?? false) turn = 1;
      if (turn == 4) rethrow;
    }
    final own = pause * (1 << (turn - 1));
    final delay = wait > own ? wait : own;
    if (cancel != null) {
      await cancel.delay(delay);
    } else {
      await Future<void>.delayed(delay);
    }
  }
}

/// The answer to [request], if its status is a [good] one. For use in
/// [persistently].
Future<http.StreamedResponse> answerTo(
  http.Client client,
  http.Request request,
  Duration timeout, {
  Set<int> good = const {200},
  CancellationToken? cancel,
}) async {
  cancel?.throwIfCancelled();
  final response = await _unlessCancelled(client.send(request).timeout(timeout), cancel);
  final status = response.statusCode;
  if (good.contains(status)) return response;
  await (cancel?.bind(response.stream.timeout(timeout)) ?? response.stream.timeout(timeout))
      .drain<void>();
  cancel?.throwIfCancelled();
  final message = '${request.url} answered $status';
  if (!const {429, 500, 502, 503, 504}.contains(status)) throw UserError(message);
  final wait = int.tryParse(response.headers['retry-after'] ?? '') ?? 0;
  throw _Busy(message, Duration(seconds: wait.clamp(0, 60)));
}

/// What [sent] brings, or at once a [CancelledException]. An answer that comes
/// after that is not read, which ends its connection.
Future<http.StreamedResponse> _unlessCancelled(
  Future<http.StreamedResponse> sent,
  CancellationToken? cancel,
) async {
  if (cancel == null) return sent;
  final first = Completer<http.StreamedResponse>();
  final remove = cancel.onCancel(() => first.completeError(const CancelledException()));
  unawaited(
    sent.then(
      (response) {
        if (!first.isCompleted) return first.complete(response);
        unawaited(response.stream.listen(null, onError: (Object _) {}).cancel());
      },
      onError: (Object e, StackTrace s) {
        if (!first.isCompleted) first.completeError(e, s);
      },
    ),
  );
  try {
    return await first.future;
  } finally {
    remove();
  }
}
