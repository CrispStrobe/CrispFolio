import 'dart:async';
import 'dart:js_interop';

import 'package:folio_tools/folio_tools.dart' show CancellationToken, CancelledException, UserError;
import 'package:web/web.dart' hide Storage;

import 'jobs_web.dart';
import 'storage.dart';
import 'storage_web.dart' show transferables;

/// Gives work to one worker, which does one thing after the other. If browsers
/// cannot start it, the page does the work itself.
class Desk {
  Desk(this._storage);

  final Storage _storage;
  Worker? _worker;

  /// The worker once it is there, or null if there is none. Reset to null if a
  /// running worker crashes so the next job spawns a fresh one.
  Completer<Worker?>? _ready;
  var _fallback = false;
  var _closed = false;
  final _open = <int, ({void Function(JSAny?) tell, Completer<JSAny?> done})>{};
  late final _own = Jobs(_storage);
  var _count = 0;

  Completer<Worker?> _start() {
    final ready = _ready = Completer<Worker?>();
    const commit = String.fromEnvironment('GIT_HASH');
    try {
      const script = bool.fromEnvironment('dart.tool.dart2wasm')
          ? 'worker_bootstrap.js'
          : 'worker.js';
      final worker = Worker('$script?v=$commit'.toJS);
      worker.onmessage = ((MessageEvent e) => _hear(worker, ready, e.data as JSArray<JSAny?>)).toJS;
      worker.onerror = ((Event e) {
        // The file is missing, as with `flutter run`, or the worker broke down.
        e.preventDefault();
        if (!ready.isCompleted) {
          _fallback = true;
          _worker = null;
          ready.complete(null);
          return;
        }
        // Runtime crash: discard the dead worker so the next job spawns anew.
        if (identical(_worker, worker)) {
          _worker = null;
          _ready = null;
        }
        worker.terminate();
        _failOpen(StateError('The browser has stopped this work'));
      }).toJS;
      _worker = worker;
    } on Object {
      _fallback = true;
      ready.complete(null);
    }
    return ready;
  }

  void _failOpen(Object error) {
    final pending = _open.values.toList();
    _open.clear();
    for (final job in pending) {
      if (!job.done.isCompleted) job.done.completeError(error);
    }
  }

  /// The browser starts with `ready`. After that, it is the number of a job, what
  /// kind of news there is, and the news.
  void _hear(Worker worker, Completer<Worker?> ready, JSArray<JSAny?> message) {
    final parts = message.toDart;
    if (parts.length == 1) {
      if (ready.isCompleted) return;
      const revision = String.fromEnvironment('GIT_HASH_FULL');
      if (revision.isNotEmpty && (parts.single as JSString).toDart != 'ready:$revision') {
        // A cached worker may use a different job format. Run this page's
        // matching implementation locally before sending any text or files.
        worker.terminate();
        _worker = null;
        _fallback = true;
        ready.complete(null);
        return;
      }
      ready.complete(_closed ? null : worker);
      return;
    }
    final id = (parts[0] as JSNumber).toDartInt, job = _open[id];
    if (job == null) return;
    final news = parts[2];
    switch ((parts[1] as JSString).toDart) {
      case 'news':
        job.tell(news);
      case 'done':
        _open.remove(id);
        job.done.complete(news);
      case 'cancelled':
        _open.remove(id);
        job.done.completeError(const CancelledException());
      case 'refused':
        _open.remove(id);
        job.done.completeError(UserError((news as JSString).toDart));
      default:
        _open.remove(id);
        job.done.completeError(FormatException((news as JSString).toDart));
    }
  }

  Future<JSAny?> run(
    String kind,
    List<JSAny?> given, {
    void Function(JSAny? news)? tell,
    Future<void>? stop,
    CancellationToken? cancel,
    bool transfer = false,
  }) async {
    cancel?.throwIfCancelled();
    if (_closed) throw StateError('The browser worker has been closed');
    final token = cancel ?? (stop != null ? CancellationToken() : null);
    if (stop != null && token != null) {
      unawaited(stop.then((_) => token.cancel()));
    }
    void hear(JSAny? news) {
      if (!(token?.isCancelled ?? false)) tell?.call(news);
    }

    final worker = _fallback ? null : await (_ready ?? _start()).future;
    token?.throwIfCancelled();
    if (_closed) throw StateError('The browser worker has been closed');
    if (worker == null) {
      // Let the page show first that something is going on.
      await (token?.delay(const Duration(milliseconds: 100)) ??
          Future<void>.delayed(const Duration(milliseconds: 100)));
      return _own.run(kind, given, (news) {
        token?.throwIfCancelled();
        hear(news);
      }, cancel: token);
    }
    final id = _count++, done = Completer<JSAny?>();
    _open[id] = (tell: hear, done: done);
    final detach = token?.onCancel(() {
      if (_open.containsKey(id)) worker.postMessage([id.toJS].toJS);
    });
    final payload = given.toJS;
    final message = [id.toJS, kind.toJS, payload].toJS;
    if (transfer) {
      final list = transferables(payload);
      if (list.length > 0) {
        worker.postMessage(message, list);
      } else {
        worker.postMessage(message);
      }
    } else {
      worker.postMessage(message);
    }
    try {
      return await done.future;
    } finally {
      detach?.call();
    }
  }

  /// What a job tells, as a stream. If nobody listens any more, the job ends.
  Stream<JSAny?> news(
    String kind,
    List<JSAny?> given, {
    bool transfer = false,
    CancellationToken? cancel,
  }) {
    final token = CancellationToken();
    final detach = cancel?.onCancel(token.cancel);
    late final StreamController<JSAny?> out;
    out = StreamController(
      onListen: () async {
        try {
          await run(kind, given, tell: out.add, cancel: token, transfer: transfer);
        } on CancelledException catch (e, trace) {
          if (cancel?.isCancelled ?? false) out.addError(e, trace);
        } on Object catch (e, trace) {
          if (!token.isCancelled) out.addError(e, trace);
        } finally {
          detach?.call();
          unawaited(out.close());
        }
      },
      onCancel: () {
        detach?.call();
        token.cancel();
      },
    );
    return out.stream;
  }

  /// Ends the worker and frees its memory.
  void close() {
    _closed = true;
    _worker?.terminate();
    _worker = null;
    if (_ready case final r? when !r.isCompleted) r.complete(null);
    _ready = null;
    _failOpen(StateError('The browser worker has been closed'));
  }
}

/// How many workers may hold a model at once. Phones have less memory.
final int spareWorkers = () {
  final agent = window.navigator.userAgent;
  final phone =
      agent.contains(RegExp('Mobi|Android|iPhone|iPad')) ||
      agent.contains('Macintosh') && window.navigator.maxTouchPoints > 1;
  return (window.navigator.hardwareConcurrency ~/ 2).clamp(1, phone ? 1 : 4);
}();
