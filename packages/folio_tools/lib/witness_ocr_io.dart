/// Desktop execution of a configured witness OCR worker or remote relay.
library;

import 'dart:convert';
import 'dart:io';

import 'src/cancel.dart';
import 'src/library.dart';
import 'src/witness_ocr.dart';

String get _worker => Platform.environment['FOLIO_WITNESS_OCR_WORKER']?.trim() ?? '';

bool get witnessOcrWorkerConfigured =>
    (Platform.isMacOS || Platform.isLinux || Platform.isWindows) && _worker.isNotEmpty;

Future<String> runWitnessOcrWorker(
  String plan, {
  CancellationToken? cancel,
  void Function(String)? progress,
}) async {
  if (!witnessOcrWorkerConfigured) {
    throw UserError('Set FOLIO_WITNESS_OCR_WORKER to your worker or remote relay executable');
  }
  if (WitnessOcrJob.parse(plan).complete) throw UserError('This OCR job already has a result');
  cancel?.throwIfCancelled();
  final directory = await Directory.systemTemp.createTemp('folio-witness-ocr-');
  try {
    final input = await File('${directory.path}/plan$witnessOcrSuffix').writeAsString(plan);
    final output = File('${directory.path}/result$witnessOcrSuffix');
    final process = await Process.start(_worker, [input.path, output.path]);
    await process.stdin.close();
    final remove = cancel?.onCancel(() => process.kill());
    String? lastError;
    Future<void> read(Stream<List<int>> stream, {bool error = false}) async {
      await for (final line
          in stream
              .transform(const Utf8Decoder(allowMalformed: true))
              .transform(const LineSplitter())) {
        if (error && line.isNotEmpty) lastError = line;
        progress?.call(line);
      }
    }

    try {
      final code =
          (await Future.wait<Object?>([
                process.exitCode,
                read(process.stdout),
                read(process.stderr, error: true),
              ])).first!
              as int;
      cancel?.throwIfCancelled();
      if (code != 0 || !await output.exists()) {
        final detail = lastError == null ? '' : ' $lastError';
        throw UserError('Witness OCR worker exited with code $code.$detail');
      }
      final result = await output.readAsString();
      if (!WitnessOcrJob.parse(result).completes(plan)) {
        throw const FormatException('The OCR worker returned a result for a different job');
      }
      return result;
    } finally {
      remove?.call();
    }
  } finally {
    await directory.delete(recursive: true);
  }
}
