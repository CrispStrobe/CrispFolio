import 'dart:async';

/// Thrown when a long-running operation is stopped through a [CancellationToken].
class CancelledException implements Exception {
  const CancelledException([this.message = 'Cancelled']);

  final String message;

  @override
  String toString() => message;
}

final _cancelZoneKey = Object();

/// Runs [body] with [token] bound as [CancellationToken.current].
T runWithCancellation<T>(CancellationToken token, T Function() body) =>
    runZoned(body, zoneValues: {_cancelZoneKey: token});

/// Coordinates cooperative cancellation across downloads, model transfers,
/// analysis workers, CLI commands, and MCP tool calls.
class CancellationToken {
  /// The active [CancellationToken] in the current zone, if any.
  static CancellationToken? get current => Zone.current[_cancelZoneKey] as CancellationToken?;

  var _cancelled = false;
  final _listeners = <void Function()>[];

  /// Whether [cancel] has been called.
  bool get isCancelled => _cancelled;

  /// Throws [CancelledException] if [isCancelled] is true.
  void throwIfCancelled() {
    if (_cancelled) throw const CancelledException();
  }

  /// Marks this token cancelled and notifies all registered listeners once.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final current = List.of(_listeners);
    _listeners.clear();
    for (final listener in current) {
      listener();
    }
  }

  /// Registers [listener] to run when [cancel] is called, and returns a
  /// callback that removes it. If already cancelled, [listener] runs at once.
  void Function() onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
      return _noop;
    }
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  /// Waits for [duration], or completes early with [CancelledException] if
  /// cancelled first.
  Future<void> delay(Duration duration) {
    if (_cancelled) return Future<void>.error(const CancelledException());
    if (duration <= Duration.zero) return Future<void>.value();
    final completer = Completer<void>();
    late final void Function() remove;
    final timer = Timer(duration, () {
      remove();
      if (!completer.isCompleted) completer.complete();
    });
    remove = onCancel(() {
      timer.cancel();
      if (!completer.isCompleted) completer.completeError(const CancelledException());
    });
    return completer.future;
  }

  /// Returns a stream forwarding [source] that cancels its subscription and
  /// emits [CancelledException] immediately when this token is cancelled.
  Stream<T> bind<T>(Stream<T> source) {
    if (_cancelled) return Stream<T>.error(const CancelledException());
    late final StreamController<T> controller;
    StreamSubscription<T>? sub;
    void Function()? remove;

    void stop() {
      remove?.call();
      remove = null;
      final cancelSub = sub?.cancel();
      sub = null;
      if (cancelSub != null) unawaited(cancelSub.catchError((Object _) {}));
    }

    controller = StreamController<T>(
      onListen: () {
        if (_cancelled) {
          controller.addError(const CancelledException());
          unawaited(controller.close());
          return;
        }
        sub = source.listen(
          controller.add,
          onError: (Object e, StackTrace s) {
            if (_cancelled) {
              controller.addError(const CancelledException());
            } else {
              controller.addError(e, s);
            }
          },
          onDone: () {
            remove?.call();
            remove = null;
            sub = null;
            if (!controller.isClosed) unawaited(controller.close());
          },
        );
        remove = onCancel(() {
          stop();
          if (!controller.isClosed) {
            controller.addError(const CancelledException());
            unawaited(controller.close());
          }
        });
      },
      onPause: () => sub?.pause(),
      onResume: () => sub?.resume(),
      onCancel: () {
        remove?.call();
        remove = null;
        final active = sub;
        sub = null;
        return active?.cancel();
      },
    );
    return controller.stream;
  }

  static void _noop() {}
}
