/// dart run .../precompute_classical.dart /path/to/crisp-ar input.folio.gz output.folio.gz
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

Future<void> main(List<String> args) async {
  if (args.length != 3 || !File(args[0]).isAbsolute) {
    throw ArgumentError('Provide an absolute crisp-ar path, input and new output .folio.gz files');
  }
  final file = File(args[2]);
  if (await file.exists()) throw ArgumentError('Output already exists');
  final pack = Pack.open(Uint8List.fromList(gzip.decode(await File(args[1]).readAsBytes())));
  final layer = pack.layer('camelCandidates');
  if (layer == null || pack.info.language != 'ar') {
    throw const FormatException('Expected an Arabic CAMeL pack');
  }
  final text = pack.layer('text')!, after = pack.layer('after')!;
  final values = List.filled(pack.tokenCount, '');
  final helper = await Process.start(args[0], ['--rank-classical'], mode: ProcessStartMode.normal);
  helper.stdin.encoding = utf8;
  final errors = helper.stderr.forEach(stderr.add);
  final lines = StreamIterator(
    helper.stdout.transform(utf8.decoder).transform(const LineSplitter()),
  );
  var count = 0, same = 0;
  try {
    for (var i = 0; i < pack.tokenCount;) {
      final start = i;
      final end = pack.end(pack.passageOf(i));
      final span = <Json>[];
      do {
        final raw = layer.value(i);
        final forms = raw.isEmpty ? const <Json>[] : decodeArabicCandidates(raw);
        span.add({'text': text.value(i), 'analyses': forms});
        final gap = after.value(i++);
        if (gap.isEmpty || gap.trim().isNotEmpty) break;
      } while (i < end);
      helper.stdin.writeln(jsonEncode(span));
      await helper.stdin.flush();
      if (!await lines.moveNext().timeout(const Duration(seconds: 60))) {
        throw const FormatException('Missing ranking');
      }
      final rows = jsonDecode(lines.current);
      if (rows is! List || rows.length != span.length) {
        throw const FormatException('Unaligned ranking');
      }
      for (final (j, row) in rows.indexed) {
        final token = start + j;
        final forms = span[j]['analyses']! as List<Json>;
        if (row case [final int index, final String rule]) {
          if (index == -1 && rule.isEmpty) continue;
          if (index >= 0 && index < forms.length && rule.isNotEmpty) {
            final stored = classicalSuggestion(pack, token, index, forms[index], rule);
            if (stored.isEmpty) continue;
            values[token] = stored;
            count++;
            if (identical(arabicReadingPreview(pack, token, forms).reading, forms[index])) same++;
            continue;
          }
        }
        throw const FormatException('Invalid ranking');
      }
    }
    await helper.stdin.close();
    if (await lines.moveNext().timeout(const Duration(seconds: 60)) ||
        await helper.exitCode.timeout(const Duration(seconds: 60)) != 0) {
      throw const FormatException('Ranking failed');
    }
    await errors;
    final bytes = (PackBuilder.from(pack)..layer(classicalLayer, values)).build();
    await file.create(exclusive: true);
    await file.writeAsBytes(gzip.encode(bytes));
    stdout.writeln('Native suggestions $count, identical Dart candidates $same');
  } finally {
    helper.kill();
    await lines.cancel();
  }
}
