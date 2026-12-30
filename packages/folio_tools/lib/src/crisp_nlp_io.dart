import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'commands.dart' show Json;
import 'cancel.dart';
import 'crisp_nlp.dart';
import 'library.dart';
import 'models.dart';

/// Never resolve an executable against a book's folder or shell input.
final String? crispNlpExecutable = () {
  if (!(Platform.isLinux || Platform.isMacOS || Platform.isWindows)) return null;
  final configured = Platform.environment['CRISPNLP_EXECUTABLE'];
  final file = configured == null
      ? File.fromUri(
          File(
            Platform.resolvedExecutable,
          ).uri.resolve(Platform.isWindows ? 'crisp-ar.exe' : 'crisp-ar'),
        )
      : File(configured);
  return file.isAbsolute && file.existsSync() ? file.path : null;
}();

/// A short-lived child keeps passage text off the command line and isolates
/// the experimental feature switch from OCR and search in the app process.
Future<Json> predictCrispNlp(
  CrispNlpModel model,
  File weights,
  String text, {
  CancellationToken? cancel,
}) async {
  cancel?.throwIfCancelled();
  final binary = crispNlpExecutable;
  if (binary == null) throw UserError('Set CRISPNLP_EXECUTABLE to the full path of crisp-ar.');
  final input = utf8.encode(text);
  if (input.length > 65536 || text.contains('\u0000') || text.trim().isEmpty) {
    throw UserError('Choose a non-empty passage of at most 64 KiB.');
  }
  if (!await weights.exists()) throw UserError('Install the model with folio get ${model.id}');
  final hash = await sha256.bind(weights.openRead()).first;
  if (hash.toString() != model.sha256) throw UserError('Checksum mismatch for ${model.id}');
  cancel?.throwIfCancelled();
  final executable = File(binary).uri.pathSegments.last.toLowerCase();
  final full = executable == 'crispnlp' || executable == 'crispnlp.exe';
  final child = await Process.start(
    binary,
    [
      full ? 'analyze' : '--language',
      model.language,
      '--model',
      weights.absolute.path,
      if (!full) ...classicalArabicArguments(model.language, Platform.environment),
    ],
    // Older helpers require a positive flag. Preserve the operator's opt-out.
    environment: {'CRISPEMBED_ARABIC_NLP': Platform.environment['CRISPEMBED_ARABIC_NLP'] ?? '1'},
  );
  void stop() {
    child.kill(ProcessSignal.sigkill);
  }

  final detach = cancel?.onCancel(stop);
  final timeout = Timer(const Duration(seconds: 60), stop);
  try {
    final (out, _, code, _) = await (
      child.stdout.transform(utf8.decoder).join(),
      child.stderr.drain<void>(),
      child.exitCode,
      (child.stdin..add(input)).close(),
    ).wait;
    cancel?.throwIfCancelled();
    if (code != 0) throw UserError('CrispNLP could not analyse this passage.');
    return parseCrispNlp(text, out);
  } on ParallelWaitError<Object?, Object?> {
    cancel?.throwIfCancelled();
    throw UserError('CrispNLP could not analyse this passage.');
  } finally {
    timeout.cancel();
    detach?.call();
  }
}

/// Opt in only with a pinned local morphology bundle and an updated crisp-ar.
/// Leave model-only installs and other languages on the existing invocation.
List<String> classicalArabicArguments(String language, Map<String, String> env) {
  if (language != 'ar' || env['CRISPNLP_CLASSICAL'] != '1') return const [];
  final manifest = env['CRISPNLP_AR_MANIFEST'];
  final digest = env['CRISPNLP_AR_SHA256'];
  if (manifest == null ||
      manifest.trim().isEmpty ||
      digest == null ||
      !RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) {
    throw const FormatException(
      'Classical Arabic needs CRISPNLP_AR_MANIFEST and CRISPNLP_AR_SHA256',
    );
  }
  return ['--classical', '--manifest', manifest, '--sha256', digest];
}
