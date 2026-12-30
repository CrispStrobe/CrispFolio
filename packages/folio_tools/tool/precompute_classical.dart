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
    var prior = const <String>[];
    for (var i = 0; i < pack.tokenCount;) {
      final start = i;
      final end = pack.end(pack.passageOf(i));
      final span = <Json>[];
      do {
        final raw = layer.value(i);
        final forms = raw.isEmpty ? const <Json>[] : decodeArabicCandidates(raw);
        final gap = after.value(i);
        span.add({
          'text': text.value(i),
          'analyses': forms,
          if (gap.trim().isNotEmpty) 'after': gap.trim(),
          if (i == start && prior.isNotEmpty) 'beforeComma': prior,
        });
        i++;
        if (gap.isEmpty || gap.trim().isNotEmpty) break;
      } while (i < end);
      prior = i < end && after.value(i - 1).trim() == '،'
          ? [for (var j = i - start > 5 ? i - 5 : start; j < i; j++) text.value(j)]
          : const <String>[];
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
            final dart = arabicReadingPreview(pack, token, forms).reading;
            if (identical(dart, forms[index])) {
              same++;
            } else if (count - same <= 20) {
              stderr.writeln(
                'Token $token ($rule) Dart ${dart?['diac']} native ${forms[index]['diac']}',
              );
            }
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
