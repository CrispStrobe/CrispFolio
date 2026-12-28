/// The worker of the web app: does the long work beside the page. It becomes the
/// files `worker.wasm` and `worker.js` (see tool/deploy_web.sh).
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:folio_tools/folio_tools.dart' show CancellationToken, CancelledException, UserError;
import 'package:web/web.dart';

import 'data/jobs_web.dart';
import 'data/storage.dart' as files;
import 'data/storage_web.dart' show transferables;

Future<void> main() async {
  final scope = globalContext as DedicatedWorkerGlobalScope;
  final jobs = files.openStorage().then(Jobs.new);
  final tokens = <int, CancellationToken>{};
  final stopped = <int>{};
  var last = Future<void>.value();

  Future<void> work(int id, String kind, List<JSAny?> given) async {
    void say(String what, JSAny? news) {
      final message = [id.toJS, what.toJS, news].toJS as JSAny;
      final list = transferables(news);
      if (list.length > 0) {
        scope.postMessage(message, list);
      } else {
        scope.postMessage(message);
      }
    }

    if (stopped.remove(id)) {
      say('cancelled', null);
      return;
    }
    final cancel = tokens[id] = CancellationToken();
    try {
      final result = await (await jobs).run(kind, given, (news) {
        cancel.throwIfCancelled();
        say('news', news);
      }, cancel: cancel);
      say('done', result);
    } on CancelledException {
      say('cancelled', null);
    } on UserError catch (e) {
      say('refused', e.message.toJS);
    } on FormatException catch (e) {
      say('failed', e.message.toJS);
    } on Object catch (e) {
      say('failed', '$e'.toJS);
    } finally {
      tokens.remove(id);
      stopped.remove(id);
    }
  }

  scope.onmessage = ((MessageEvent e) {
    final parts = (e.data as JSArray<JSAny?>).toDart;
    final id = (parts[0] as JSNumber).toDartInt;
    if (parts.length == 1) {
      if (tokens[id] case final active?) {
        active.cancel();
      } else {
        stopped.add(id);
      }
      return;
    }
    final kind = (parts[1] as JSString).toDart, given = (parts[2] as JSArray<JSAny?>).toDart;
    last = last.then((_) => work(id, kind, given));
  }).toJS;
  const revision = String.fromEnvironment('GIT_HASH_FULL');
  scope.postMessage(['ready:$revision'.toJS].toJS);
}
