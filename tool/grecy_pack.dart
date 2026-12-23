import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:folio_translate/folio_translate.dart';

/// Makes one package of what `grecy_transformer.py` took apart, with the
/// transformer in eight bits, and cuts it into parts that a web server without
/// large files can hold.
///
///     dart run tool/grecy_pack.dart FOLDER NAME.zip
Future<void> main(List<String> args) async {
  final folder = args[0], target = args[1];
  final model = BytesBuilder(copy: false);
  await convertBert(
    config: File('$folder/config.json').readAsStringSync(),
    tokenizer: File('$folder/tokenizer.json').readAsStringSync(),
    weights: File('$folder/model.safetensors').openRead(),
    write: (part) async => model.add(part),
  );
  final whole = ZipDecoder().decodeBytes(File('$folder/rest.zip').readAsBytesSync());
  // The numbers hardly get smaller, and stay quick to open this way.
  final bytes = model.takeBytes();
  whole.addFile(ArchiveFile.noCompress('pipeline/transformer/model.gguf', bytes.length, bytes));
  final zip = ZipEncoder().encodeBytes(whole);
  const most = 90000000;
  for (var i = 0; i * most < zip.length; i++) {
    final end = min((i + 1) * most, zip.length);
    File('$target.${i + 1}').writeAsBytesSync(Uint8List.sublistView(zip, i * most, end));
  }
}
