import 'dart:async';
import 'dart:js_interop';

import 'package:folio_tools/folio_tools.dart' show UserError;
import 'package:web/web.dart' hide Storage;

import 'jobs_web.dart';
import 'storage.dart';
import 'storage_web.dart' show transferables;

/// Gives work to one worker, which does one thing after the other. If browsers
/// cannot start it, the page does the work itself.
class Desk {
  Desk(this._storage) {
    _start();
  }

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
      final worker = Worker('worker.js?v=$commit'.toJS);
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
      if (!ready.isCompleted) ready.complete(_closed ? null : worker);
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
    bool transfer = false,
  }) async {
    if (_closed) throw StateError('The browser worker has been closed');
    var stopped = false;
    void hear(JSAny? news) {
      if (!stopped) tell?.call(news);
    }

    final worker = _fallback ? null : await (_ready ?? _start()).future;
    if (_closed) throw StateError('The browser worker has been closed');
    if (worker == null) {
      unawaited(stop?.then((_) => stopped = true));
      // Let the page show first that something is going on.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      return _own.run(kind, given, (news) {
        if (stopped) throw StateError('Stopped');
        hear(news);
      });
    }
    final id = _count++, done = Completer<JSAny?>();
    _open[id] = (tell: hear, done: done);
    unawaited(
      stop?.then((_) {
        stopped = true;
        if (_open.containsKey(id)) worker.postMessage([id.toJS].toJS);
      }),
    );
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
    return done.future;
  }

  /// What a job tells, as a stream. If nobody listens any more, the job ends.
  Stream<JSAny?> news(String kind, List<JSAny?> given, {bool transfer = false}) {
    final stop = Completer<void>();
    late final StreamController<JSAny?> out;
    out = StreamController(
      onListen: () async {
        try {
          await run(kind, given, tell: out.add, stop: stop.future, transfer: transfer);
        } on Object catch (e, trace) {
          if (!stop.isCompleted) out.addError(e, trace);
        }
        unawaited(out.close());
      },
      onCancel: () {
        if (!stop.isCompleted) stop.complete();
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
