/// Replay a local line recognizer against an exported OCR JSON and the exact
/// rendered page images. Never replace the saved transcription or scans.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';

Future<void> main(List<String> args) async {
  if (args.length != 4) {
    stderr.writeln(
      'dart packages/folio_tools/tool/replay_ocr.dart export.ocr.json scans/ recognizer.gguf output/',
    );
    exitCode = 64;
    return;
  }
  final library = nativeLibrary('crispembed');
  if (library == null) throw const FormatException('Set CRISPEMBED_LIBRARY to the native library.');
  final source = jsonDecode(await File(args[0]).readAsString()) as Map<String, dynamic>;
  final pages = (source['pages'] as List).cast<Map<String, dynamic>>();
  if (pages.isEmpty) throw const FormatException('Empty OCR JSON.');
  final model = File(args[2]);
  final kind = NativeHtrEngine.resolveKind(HtrRecognizerKind.auto, model.path);
  if (kind.isFullPageVlm) throw const FormatException('A line recognizer is required.');
  final target = Directory(args[3]);
  if (await target.exists()) throw const FormatException('Select a new output directory.');
  final digest = await sha256.bind(model.openRead()).single;
  final engine = NativeHtrEngine(
    library,
    recognizerModel: model.path,
    recognizerKind: kind,
    threads: 1,
  );
  try {
    await target.create(recursive: true);
    final receipts = <Map<String, Object>>[];
    final seen = <String>{};
    for (final page in pages) {
      final name = page['image'] as String;
      if (name.contains(RegExp(r'[/\\:\x00]')) || name.startsWith('.') || name.isEmpty) {
        throw const FormatException('Expected a bare image filename.');
      }
      final dot = name.lastIndexOf('.');
      final stem = dot < 0 ? name : name.substring(0, dot);
      if (!seen.add(stem.toLowerCase())) throw FormatException('Repeated page name: $stem');
      final file = File('${args[1]}/$name');
      final data = await file.readAsBytes();
      final hash = sha256.convert(data).toString();
      if (hash != page['sha256']) throw FormatException('Scan checksum mismatch: $name');
      final input = HtrPageResult.fromJson(page['ocr'] as Map<String, dynamic>);
      if (input.lines.isEmpty ||
          input.lines.any((l) => l.bbox.length != 4 || l.text.contains('\n'))) {
        throw FormatException('Missing line geometry: $name');
      }
      final timer = Stopwatch()..start();
      final lines = await engine.recognizeLines(data, input.lines);
      timer.stop();
      if (lines.length != input.lines.length) throw FormatException('Line count changed: $name');
      final out = File('${target.path}/$stem.txt');
      await out.create(exclusive: true);
      await out.writeAsString(lines.map((l) => l.text).join('\n'));
      receipts.add({
        'image': name,
        'sha256': hash,
        'elapsed_ms': timer.elapsedMilliseconds,
        'geometry_from': input.recognizer,
        'lines': [for (final line in lines) line.toJson()],
      });
      stdout.writeln('$name · ${lines.length} · ${timer.elapsedMilliseconds} ms');
    }
    await File('${target.path}/run.json').writeAsString(
      jsonEncode({
        'recognizer': kind.name,
        'model_sha256': digest.toString(),
        'threads': 1,
        'pages': receipts,
      }),
    );
  } finally {
    await engine.close();
  }
}
