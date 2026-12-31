import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

// Match the worker's cache name and request keys, including the HF revision.
Future<web.Cache> _cache() => web.window.caches.open('folio-voices-v1').toDart;
String? location(String url) => null;

Future<Set<String>> installed() async {
  final requests = await (await _cache()).keys().toDart;
  return {for (final request in requests.toDart) request.url};
}

Future<void> remove(String url) async {
  await (await _cache()).delete(url.toJS).toDart;
}

Future<Stream<List<int>>?> read(String url) async {
  final response = await (await _cache()).match(url.toJS).toDart;
  final body = response?.body;
  return body == null ? null : _chunks(body);
}

Stream<List<int>> _chunks(web.ReadableStream body) async* {
  final reader = web.ReadableStreamDefaultReader(body);
  try {
    while (true) {
      final result = await reader.read().toDart;
      if (result.done) break;
      yield (result.value as JSUint8Array).toDart;
    }
  } finally {
    await reader.cancel().toDart;
  }
}

extension type _Source._(JSObject _) implements JSObject {
  external factory _Source({required JSFunction pull});
}

Future<void> save(String url, int bytes, Stream<List<int>> source) async {
  final cache = await _cache();
  final chunks = StreamIterator(source);
  Object? failure;
  // Cache.put consumes at its own pace. An errored body rejects the entire put,
  // preserving any prior entry until the final digest and byte count match.
  Future<void> pull(web.ReadableStreamDefaultController controller) async {
    try {
      if (await chunks.moveNext()) {
        final data = chunks.current;
        controller.enqueue((data is Uint8List ? data : Uint8List.fromList(data)).toJS);
      } else {
        controller.close();
      }
    } catch (error) {
      failure = error;
      controller.error(error.toString().toJS);
    }
  }

  final body = web.ReadableStream(
    _Source(pull: ((web.ReadableStreamDefaultController controller) => pull(controller).toJS).toJS),
  );
  try {
    await cache.put(url.toJS, web.Response(body)).toDart;
  } catch (error) {
    throw failure ?? error;
  } finally {
    await chunks.cancel();
  }
}
