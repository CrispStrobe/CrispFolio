import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

/// Known external NLP backend presets that accept/emit Universal Dependencies CoNLL-U
/// over stdin/stdout (DH-07, DH-41).
const externalNlpPresets = <String, List<String>>{
  'combo': ['python3', '-m', 'combo.cli', '--format=conllu'],
  'udpipe': ['udpipe', '--tag', '--parse'],
  'stanza': ['python3', '-m', 'stanza.utils.conll'],
  'spacy': ['python3', '-m', 'spacy_conll'],
  'cltk': ['python3', '-m', 'cltk.cli', '--format=conllu'],
  'treetagger': ['treetagger-conllu'],
};

/// Result of running an external CoNLL-U NLP process on a [Pack].
class ExternalNlpResult {
  const ExternalNlpResult({
    required this.pack,
    required this.backend,
    required this.tokenCount,
    this.conllu = '',
  });

  final PackBuilder pack;
  final String backend;
  final int tokenCount;
  final String conllu;
}

/// Result of running an external CoNLL-U NLP process and emitting a non-destructive
/// stand-off `.folio-layer` [GraphOverlay] without mutating base pack bytes (DH-41).
class ExternalNlpOverlayResult {
  const ExternalNlpOverlayResult({
    required this.overlayBytes,
    required this.overlayId,
    required this.backend,
    required this.tokenCount,
    this.agreement,
  });

  final Uint8List overlayBytes;
  final String overlayId;
  final String backend;
  final int tokenCount;
  final NlpAgreementReport? agreement;
}

Future<String> _pipeConlluProcess(
  Pack pack, {
  required String executable,
  List<String> arguments = const [],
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
  return stdoutBuf.toString();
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
  final outConllu = await _pipeConlluProcess(
    pack,
    executable: executable,
    arguments: arguments,
    timeout: timeout,
  );
  final label = backendLabel ?? executable;
  final merged = applyConlluAnnotations(pack, outConllu, provenance: label);
  return ExternalNlpResult(
    pack: merged,
    backend: label,
    tokenCount: pack.tokenCount,
    conllu: outConllu,
  );
}

/// Pipes [pack] as CoNLL-U to an external NLP backend and builds a standalone
/// `.folio-layer` overlay without mutating [pack.bytes], preserving separate
/// overlay attribution/licence and computing tagger agreement against any
/// existing annotations on [pack] (DH-41).
Future<ExternalNlpOverlayResult> runExternalConlluOverlay(
  Pack pack, {
  required String executable,
  List<String> arguments = const [],
  required String overlayId,
  String? backendLabel,
  Licence? licence,
  String? attribution,
  Duration timeout = const Duration(minutes: 5),
}) async {
  final outConllu = await _pipeConlluProcess(
    pack,
    executable: executable,
    arguments: arguments,
    timeout: timeout,
  );
  final label = backendLabel ?? executable;
  final overlayBytes = buildNlpGraphOverlay(
    pack,
    outConllu,
    overlayId: overlayId,
    backend: label,
    licence: licence,
    attribution: attribution,
  );
  final overlay = GraphOverlay.open(overlayBytes);
  final hasBaseUd = pack.hasLayer('pos') || pack.hasLayer('lemma') || pack.hasLayer('head');
  final agreement = hasBaseUd ? compareNlpGraphOverlay(pack, overlay) : null;
  return ExternalNlpOverlayResult(
    overlayBytes: overlayBytes,
    overlayId: overlayId,
    backend: label,
    tokenCount: pack.tokenCount,
    agreement: agreement,
  );
}

class TimeoutException implements Exception {
  TimeoutException(this.message);
  final String message;
  @override
  String toString() => message;
}
