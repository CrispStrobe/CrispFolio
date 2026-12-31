import 'package:folio_tools/folio_tools.dart';

const witnessOcrWorkerConfigured = false;

Future<String> runWitnessOcrWorker(
  String plan, {
  CancellationToken? cancel,
  void Function(String)? progress,
}) async => throw UnsupportedError('Run witness OCR on a desktop or worker');
