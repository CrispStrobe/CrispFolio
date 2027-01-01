import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

Future<void> main(List<String> args) async {
  final manifest = jsonDecode(File('tool/dux_witnesses_published.json').readAsStringSync())
      as Map<String, dynamic>;
  final client = HttpClient()..autoUncompress = false;
  try {
    var count = 0;
    for (final w in (manifest['witnesses'] as List).cast<Map<String, dynamic>>()) {
      if (w['kind'] != 'print') continue;
      final path = w['pack_path'] as String;
      final file = File('${args.firstOrNull ?? Directory.systemTemp.path}/$path');
      if (!file.existsSync() && args.isEmpty) {
        final uri = Uri.https('huggingface.co',
            '/datasets/${manifest['dataset']}/resolve/${manifest['revision']}/$path');
        final response = await (await client.getUrl(uri)).close();
        if (response.statusCode != 200) throw HttpException('${response.statusCode} $path');
        file.parent.createSync(recursive: true);
        await response.pipe(file.openWrite());
      }
      final bytes = file.readAsBytesSync();
      if (sha256.convert(bytes).toString() != w['pack_sha256']) throw StateError(path);
      final pack = Pack.open(Uint8List.fromList(gzip.decode(bytes)));
      compare(pack);
      count++;
    }
    if (count != 4) throw StateError('Expected four Dux prints');
  } finally {
    client.close();
  }
}

void compare(Pack pack) {
  final lines = List.generate(pack.passageCount, pack.passageText);
  final ends = <String, int>{};
  for (final s in lines) {
    final mark = RegExp(r'[^\p{L}\p{M}\s]\s*$', unicode: true).firstMatch(s)?.group(0)?.trim();
    if (mark != null) ends.update(mark, (v) => v + 1, ifAbsent: () => 1);
  }
  final regions = <String, int>{};
  for (final a in pack.annotations.where((a) => a.type == 'line')) {
    regions.update('${a.data['region']}', (v) => v + 1, ifAbsent: () => 1);
  }
  print('${pack.info.id} passages=${lines.length} tokens=${pack.tokenCount} ends=$ends regions=$regions');
  for (var i = 940; i < 946; i++) {
    print('${pack.refs[i]} ${lines[i]}');
  }
}
