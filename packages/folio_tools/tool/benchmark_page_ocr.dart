/// Produce predictions for tool/ocr_benchmark.py without reading reference text.
/// Run one model at a time, retaining page receipts for reproducible retries.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';

Future<String> _digest(String path) async =>
    (await sha256.bind(File(path).openRead()).single).toString();

Future<void> main(List<String> args) async {
  if (args.length < 4 || args.length > 5) {
    stderr.writeln(
      'dart packages/folio_tools/tool/benchmark_page_ocr.dart refs/ scans/ model.gguf output/ [layout.gguf]',
    );
    exitCode = 64;
    return;
  }
  final library = nativeLibrary('crispembed');
  if (library == null) throw const FormatException('Set CRISPEMBED_LIBRARY to the native library.');
  final stems = await Directory(args[0])
      .list(followLinks: false)
      .where((f) => f is File && f.path.endsWith('.txt'))
      .map((f) => f.uri.pathSegments.last.replaceFirst(RegExp(r'\.txt$'), ''))
      .toList();
  if (stems.isEmpty) throw const FormatException('No panel pages.');
  stems.sort((a, b) {
    final x = int.tryParse(a), y = int.tryParse(b);
    return x != null && y != null ? x.compareTo(y) : a.compareTo(b);
  });
  final target = Directory(args[3]);
  final model = args[2], layout = args.length == 5 ? args[4] : '';
  final kind = NativeHtrEngine.resolveKind(HtrRecognizerKind.auto, model);
  if (!kind.isFullPageVlm) throw const FormatException('A full-page recognizer is required.');
  final gates = missingOcrGates(kind, Platform.environment, model: model);
  if (gates.isNotEmpty) throw FormatException('Restart with ${gates.map((g) => "$g=1").join(" ")}');
  final config = {
    'schema': 1,
    'kind': kind.name,
    'threads': 1,
    'library': await _digest(library),
    'model': await _digest(model),
    if (layout.isNotEmpty) 'layout': await _digest(layout),
    'options': {
      for (final name in Platform.environment.keys.toList()..sort())
        if (RegExp(r'^CRISPEMBED_(PADDLEOCR_VL|MINICPM_OCR|QWEN35|LECTOR_OCR)').hasMatch(name) &&
            const {'0', '1'}.contains(Platform.environment[name]))
          name: Platform.environment[name],
    },
  };
  final engine = NativeHtrEngine(
    library,
    recognizerModel: model,
    recognizerKind: kind,
    layoutModel: layout,
    threads: 1,
  );
  try {
    await target.create(recursive: true);
    for (final stem in stems) {
      final file = File('${args[1]}/$stem.png');
      final bytes = await file.readAsBytes();
      final identity = {...config, 'image': sha256.convert(bytes).toString()};
      final receipt = File('${target.path}/$stem.json');
      final output = File('${target.path}/$stem.txt');
      if (await receipt.exists()) {
        final row = jsonDecode(await receipt.readAsString()) as Map;
        if (jsonEncode(row['identity']) != jsonEncode(identity) ||
            await _digest(output.path) != row['text_sha256']) {
          throw FormatException('Input or output changed on $stem. Use a fresh directory.');
        }
        stdout.writeln('$stem cached');
        continue;
      }
      if (await output.exists()) throw FormatException('Unverified existing prediction on $stem.');
      stdout.writeln('$stem recognizing');
      final clock = Stopwatch()..start();
      final page = await engine.transcribeImage(bytes);
      clock.stop();
      final text = page.lines.map((l) => l.text).join('\n');
      final record = jsonEncode({
        'identity': identity,
        'elapsed_ms': clock.elapsedMilliseconds,
        'text_sha256': sha256.convert(utf8.encode(text)).toString(),
        'page': page.toJson(),
      });
      await output.create(exclusive: true);
      await output.writeAsString(text, flush: true);
      await receipt.writeAsString(record, flush: true);
      stdout.writeln(
        '$stem · ${text.runes.length} chars · ${page.regions.length} regions · ${clock.elapsedMilliseconds} ms',
      );
    }
  } finally {
    await engine.close();
  }
}
