import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_translate/folio_translate.dart';

/// Keeps what an encoder has found, in a folder if there is one, so that no
/// sentence is read twice.
class KeptEncoder implements Encoder {
  KeptEncoder(this._encoder, this._folder);

  final Encoder _encoder;
  final String? _folder;
  final _known = <String, Float32List>{};

  File? _file(String text) => _folder == null
      ? null
      : File('$_folder/${sha1.convert(utf8.encode(text)).toString().substring(0, 20)}.f32');

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      final file = _file(t);
      if (!_known.containsKey(t) && file != null && file.existsSync()) {
        _known[t] = Float32List.sublistView(file.readAsBytesSync());
      }
    }
    final rest = {...texts.where((t) => !_known.containsKey(t))}.toList();
    var i = 0;
    await for (final d in _encoder.encode(rest)) {
      _known[rest[i]] = d;
      _file(rest[i++])?.writeAsBytesSync(Uint8List.sublistView(d));
    }
    yield* Stream.fromIterable([for (final t in texts) _known[t]!]);
  }
}
