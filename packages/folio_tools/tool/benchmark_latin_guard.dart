/// Compare mixed screening with and without local Latin quantity evidence.
/// Run the compiled executable for timings. Use --dump for parity checks.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.isEmpty ||
      args.length > 2 ||
      (args.length == 2 && !const ['--dump', '--load-only'].contains(args.last))) {
    stderr.writeln('Usage: benchmark_latin_guard FILE.jsonl [--dump] or HINTS.json --load-only');
    exitCode = 64;
    return;
  }
  final file = File(args.first);
  final loadOnly = args.length == 2 && args.last == '--load-only';
  final dictionary = loadOnly ? file : File('${file.parent.path}/hints.json');
  final memory = ProcessInfo.currentRss;
  final timerLoad = Stopwatch()..start();
  final hints = (jsonDecode(dictionary.readAsStringSync())['hints'] as Map).cast<String, String>();
  timerLoad.stop();
  if (hints.isEmpty) throw const FormatException('Empty dictionary');
  if (loadOnly) {
    final rss = ProcessInfo.currentRss;
    stdout.writeln(
      jsonEncode({
        'forms': hints.length,
        'loadMicros': timerLoad.elapsedMicroseconds,
        'rssDeltaBytes': rss - memory,
        'peakRssBytes': ProcessInfo.maxRss,
      }),
    );
    return;
  }
  final lines = file.readAsLinesSync().map((row) => jsonDecode(row)['text'] as String).toList();
  if (lines.isEmpty) throw const FormatException('Empty sample');
  if (args.length == 2) {
    for (final line in lines) {
      stdout.writeln(
        jsonEncode(scanLatinHexameter(line, mixedText: true, quantityHints: hints).toJson()),
      );
    }
    return;
  }
  final times = [<int>[], <int>[]];
  final counts = <int, int>{};
  for (var round = 0; round <= 5; round++) {
    for (final mode in round.isEven ? [0, 1] : [1, 0]) {
      final votes = mode == 0 ? null : hints;
      var accepted = 0;
      final timer = Stopwatch()..start();
      for (final line in lines) {
        if (scanLatinHexameter(line, mixedText: true, quantityHints: votes).resolved) accepted++;
      }
      timer.stop();
      if ((counts[mode] ??= accepted) != accepted) throw StateError('Inconsistent results');
      if (round > 0) times[mode].add(timer.elapsedMicroseconds);
    }
  }
  for (final mode in [0, 1]) {
    final samples = times[mode]..sort();
    stdout.writeln(
      jsonEncode({
        'guarded': mode == 1,
        'lines': lines.length,
        'accepted': counts[mode],
        'medianMicrosPerLine': samples[2] / lines.length,
        'micros': samples,
      }),
    );
  }
}
