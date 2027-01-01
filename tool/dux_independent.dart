import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';


Future<void> main(List<String> args) async {
  final manifest =
      jsonDecode(File('tool/dux_witnesses_published.json').readAsStringSync())
          as Map<String, dynamic>;
  final cache = args.isEmpty ? Directory.systemTemp.createTempSync('dux-') : Directory(args.first);
  final client = HttpClient()..autoUncompress = false;
  try {
    var count = 0;
    for (final w in (manifest['witnesses'] as List<Object?>).cast<Map<String, dynamic>>()) {
      if (w['kind'] != 'print' || !(w['id'] as String).endsWith('bamberg')) continue;
      final path = w['pack_path'] as String;
      final file = File('${cache.path}/$path');
      if (!file.existsSync() && args.isEmpty) {
        final uri = Uri.https(
          'huggingface.co',
          '/datasets/${manifest['dataset']}/resolve/${manifest['revision']}/$path',
        );
        final response = await (await client.getUrl(uri)).close();
        if (response.statusCode != 200) throw HttpException('${response.statusCode} $path');
        file.parent.createSync(recursive: true);
        await response.pipe(file.openWrite());
      }
      final bytes = file.readAsBytesSync();
      if (sha256.convert(bytes).toString() != w['pack_sha256']) throw StateError(path);
      final pack = Pack.open(Uint8List.fromList(gzip.decode(bytes)));
      for (var i = 0; i < pack.passageCount; i++) {
        final page = pack.refs[i].split('.').first;
        if (!{'69', '134', '191'}.contains(page)) continue;
        final words = pack.passageText(i).trim().split(' ');
        final box = pack.annotationsOf(i).where((a) => a.type == 'line').firstOrNull;
        print('BLIND ${pack.refs[i]} ${box?.data["bbox"]} ${words.take(2).join(" ")} … ${words.reversed.take(2).toList().reversed.join(" ")}');
      }
      count++;
    }
    if (count != 1) throw StateError('Expected Bamberg');
  } finally {
    client.close();
    if (args.isEmpty) cache.deleteSync(recursive: true);
  }
}
