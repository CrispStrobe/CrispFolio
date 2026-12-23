import 'dart:async';
import 'dart:js_interop';

import 'package:folio_tools/folio_tools.dart' show UserError;
import 'package:web/web.dart' hide Storage;

import 'jobs_web.dart';
import 'storage.dart';

/// Gives work to one worker, which does one thing after the other. If browsers
/// cannot start it, the page does the work itself.
class Desk {
  Desk(this._storage) {
    const commit = String.fromEnvironment('GIT_HASH');
    try {
      final worker = Worker('worker.js?v=$commit'.toJS);
      worker.onmessage = ((MessageEvent e) => _hear(e.data as JSArray<JSAny?>)).toJS;
      worker.onerror = ((Event e) {
        // The file is missing, as with `flutter run`, or the worker broke down.
        e.preventDefault();
        if (!_ready.isCompleted) return _ready.complete(null);
        for (final job in _open.values) {
          job.done.completeError(StateError('The browser has stopped this work'));
        }
        _open.clear();
      }).toJS;
      _worker = worker;
    } on Object {
      _ready.complete(null);
    }
  }

  final Storage _storage;
  Worker? _worker;

  /// The worker once it is there, or null if there is none.
  final _ready = Completer<Worker?>();
  final _open = <int, ({void Function(JSAny?) tell, Completer<JSAny?> done})>{};
  late final _own = Jobs(_storage);
  var _count = 0;

  /// The browser starts with `ready`. After that, it is the number of a job, what
  /// kind of news there is, and the news.
  void _hear(JSArray<JSAny?> message) {
    final parts = message.toDart;
    if (parts.length == 1) {
      if (!_ready.isCompleted) _ready.complete(_worker);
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
  }) async {
    var stopped = false;
    void hear(JSAny? news) {
      if (!stopped) tell?.call(news);
    }

    final worker = await _ready.future;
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
    worker.postMessage([id.toJS, kind.toJS, given.toJS].toJS);
    return done.future;
  }

  /// What a job tells, as a stream. If nobody listens any more, the job ends.
  Stream<JSAny?> news(String kind, List<JSAny?> given) {
    final stop = Completer<void>();
    late final StreamController<JSAny?> out;
    out = StreamController(
      onListen: () async {
        try {
          await run(kind, given, tell: out.add, stop: stop.future);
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
  void close() => _worker?.terminate();
}

/// How many workers may hold a model at once. Phones have less memory.
final int spareWorkers = () {
  final agent = window.navigator.userAgent;
  final phone =
      agent.contains(RegExp('Mobi|Android|iPhone|iPad')) ||
      agent.contains('Macintosh') && window.navigator.maxTouchPoints > 1;
  return (window.navigator.hardwareConcurrency ~/ 2).clamp(1, phone ? 1 : 4);
}();
