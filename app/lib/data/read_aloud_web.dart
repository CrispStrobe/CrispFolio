import 'dart:js_interop';

const supportsReading = true;

@JS('folioRead')
external JSPromise<JSBoolean> _play(
  JSString language,
  JSString voice,
  JSString text,
  JSFunction report,
);
@JS('folioStop')
external void stopReading();

Future<bool> readText(
  String language,
  String voice,
  String text,
  void Function(String) report,
) async => (await _play(
  language.toJS,
  voice.toJS,
  text.toJS,
  ((JSString value) => report(value.toDart)).toJS,
).toDart).toDart;

Future<Set<String>> nativeSpeechBackends() async => <String>{};
