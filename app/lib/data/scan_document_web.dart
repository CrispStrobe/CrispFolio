import 'dart:js_interop';
import 'dart:typed_data';

extension type _Codecs(JSObject _) implements JSObject {
  external JSPromise<_Document> openScan(JSString format, JSUint8Array bytes);
}

extension type _Document(JSObject _) implements JSObject {
  external int get count;
  external JSPromise<JSUint8Array> render(int page);
  external JSPromise<JSAny?> close();
}

/// Only the chosen decoder loads. The module, workers and fonts all live beside
/// the app. No file name, document data or user-provided URL is fetched.
Future<({int count, Future<Uint8List> Function(int) render, Future<void> Function() close})>
openDocument(String name, Uint8List bytes) async {
  final format = name.split('.').last.toLowerCase();
  const version = String.fromEnvironment('GIT_HASH');
  final url = Uri.base.resolve('scan_document.mjs?v=$version');
  final codecs = _Codecs(await importModule(url.toString().toJS).toDart);
  final doc = await codecs.openScan(format.toJS, bytes.toJS).toDart;
  return (
    count: doc.count,
    render: (int index) async {
      RangeError.checkValidIndex(index, doc, 'index', doc.count);
      return (await doc.render(index).toDart).toDart;
    },
    close: () async {
      await doc.close().toDart;
    },
  );
}
