import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

/// Known external NLP backend presets that accept/emit Universal Dependencies CoNLL-U
/// over stdin/stdout (DH-07).
const externalNlpPresets = <String, List<String>>{
  'udpipe': ['udpipe', '--tag', '--parse'],
  'stanza': ['python3', '-m', 'stanza.utils.conll'],
  'spacy': ['python3', '-m', 'spacy_conll'],
  'cltk': ['python3', '-m', 'cltk.cli', '--format=conllu'],
  'treetagger': ['treetagger-conllu'],
};

/// Result of running an external CoNLL-U NLP process on a [Pack].
class ExternalNlpResult {
  const ExternalNlpResult({required this.pack, required this.backend, required this.tokenCount});

  final PackBuilder pack;
  final String backend;
  final int tokenCount;
}

/// Pipes [pack] as CoNLL-U to an external command (either a preset from
/// [externalNlpPresets] or an explicit [executable] + [arguments]) and merges
/// the returned Universal Dependencies annotations back into a [PackBuilder].
Future<ExternalNlpResult> runExternalConlluNlp(
  Pack pack, {
  required String executable,
  List<String> arguments = const [],
  String? backendLabel,
  Duration timeout = const Duration(minutes: 5),
}) async {
  final inputConllu = exportConllu(pack);
  final process = await Process.start(executable, arguments);
  final stdoutBuf = StringBuffer();
  final stderrBuf = StringBuffer();

  final outDone = process.stdout.transform(utf8.decoder).forEach(stdoutBuf.write);
  final errDone = process.stderr.transform(utf8.decoder).forEach(stderrBuf.write);

  process.stdin.write(inputConllu);
  await process.stdin.close();

  final exitCode = await process.exitCode.timeout(
    timeout,
    onTimeout: () {
      process.kill(ProcessSignal.sigterm);
      throw TimeoutException('External NLP backend "$executable" timed out');
    },
  );
  await Future.wait([outDone, errDone]);

  if (exitCode != 0) {
    final err = stderrBuf.toString().trim();
    throw ProcessException(
      executable,
      arguments,
      err.isEmpty ? 'Exited with code $exitCode' : err,
      exitCode,
    );
  }

  final label = backendLabel ?? executable;
  final merged = applyConlluAnnotations(pack, stdoutBuf.toString(), provenance: label);
  return ExternalNlpResult(pack: merged, backend: label, tokenCount: pack.tokenCount);
}

class TimeoutException implements Exception {
  TimeoutException(this.message);
  final String message;
  @override
  String toString() => message;
}
