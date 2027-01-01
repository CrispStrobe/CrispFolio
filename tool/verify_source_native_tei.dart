import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';

/// Replay every newly mapped source-native TEI edition from the pinned reader
/// index (plus newly page-indexed historical OCR). No source is counted merely
/// because its catalogue row exists.
Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/verify_source_native_tei.dart reader-index.tsv.gz');
    exitCode = 2;
    return;
  }
  final rows = const LineSplitter()
      .convert(utf8.decode(gzip.decode(File(args.single).readAsBytesSync())))
      .where((row) => row.startsWith('dataset-etext\t'))
      .where((row) {
        final path = row.split('\t')[7].split('|').first;
        return path.startsWith('ogl-translations/') ||
            path.startsWith('ogl-german-translations/') ||
            path.startsWith('ogl-english-translations/') ||
            path.startsWith('perseus-renaissance/') ||
            path.startsWith('ancient-library-prints/') ||
            path.endsWith('-provider-page-ocr.txt');
      })
      .toList();
  if (rows.isEmpty) throw StateError('No source-native TEI entries in reader index');
  final client = HttpClient()..maxConnectionsPerHost = 4;
  final failures = <String>[];
  final counts = <String, int>{};
  var next = 0;
  Future<void> worker() async {
    while (next < rows.length) {
      final row = rows[next++];
      final path = row.split('\t')[7].split('|').first;
      try {
        final entry = entryOf(row);
        final result = await entry.build((uri, {range}) async {
          final request = await client.getUrl(uri);
          final response = await request.close();
          if (response.statusCode != 200) {
            throw HttpException('HTTP ${response.statusCode}', uri: uri);
          }
          return Uint8List.fromList(
            await response.fold(<int>[], (bytes, chunk) => bytes..addAll(chunk)),
          );
        });
        if (result.pack.tokenCount == 0) throw StateError('No readable tokens');
        final family = path.endsWith('-provider-page-ocr.txt')
            ? 'provider-ocr'
            : path.split('/').first;
        counts.update(family, (n) => n + 1, ifAbsent: () => 1);
        stdout.writeln('VERIFIED NATIVE $path ${result.pack.tokenCount} tokens');
      } catch (error) {
        failures.add(path);
        stderr.writeln('HELD NATIVE $path $error');
      }
    }
  }

  try {
    await Future.wait(List.generate(4, (_) => worker()));
  } finally {
    client.close(force: true);
  }
  stdout.writeln(jsonEncode({'attempted': rows.length, 'passed': counts, 'held': failures}));
  if (failures.isNotEmpty) {
    throw StateError('${failures.length} source-native readers failed actual replay');
  }
}
