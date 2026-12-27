import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'cancel.dart';
import 'commands.dart' show Json;
import 'library.dart';

/// Ignore relative PATH entries so opening a book cannot supply a helper.
/// An explicit override that no longer exists must not fall through to PATH.
final String? arudExecutable = () {
  if (!(Platform.isLinux || Platform.isMacOS || Platform.isWindows)) return null;
  final configured = Platform.environment['CRISP_ARUD_EXECUTABLE'];
  final name = Platform.isWindows ? 'crisp-arud.exe' : 'crisp-arud';
  final paths = (Platform.environment['PATH'] ?? '').split(Platform.isWindows ? ';' : ':');
  final candidates = configured == null
      ? [
          for (final p in paths)
            if (Directory(p).isAbsolute) '$p${Platform.pathSeparator}$name',
        ]
      : [configured];
  for (final path in candidates) {
    final file = File(path);
    if (!file.isAbsolute || !file.existsSync()) continue;
    if (Platform.isWindows || (file.statSync().mode & 0x49) != 0) return file.path;
  }
  return null;
}();

const _badReport = 'Crisp Arud returned an invalid verse report.';

/// One result per input line, even when the helper finds no metre.
List<Json> parseArud(String output, int lines) {
  final rows = <Json>[];
  for (final line in const LineSplitter().convert(output)) {
    final Object? row;
    try {
      row = jsonDecode(line);
    } on FormatException {
      throw UserError(_badReport);
    }
    if (row is! Json) throw UserError(_badReport);
    switch (row['status']) {
      case 'separator' || 'needs_vowels' || 'invalid_utf8':
        break;
      case 'exact' || 'first' || 'second' || 'both' || 'incompatible':
        final matches = row['matches'], review = row['review'];
        if (row['first'] is! String ||
            row['second'] is! String ||
            row['ending'] is! String ||
            matches is! List<Object?> ||
            review is! List<Object?> ||
            (row['status'] == 'exact') != matches.isNotEmpty ||
            (matches.isNotEmpty && review.isNotEmpty) ||
            !matches.every(
              (m) =>
                  m is Json &&
                  m['name'] is String &&
                  m['form'] is String &&
                  m['first'] is String &&
                  m['second'] is String,
            ) ||
            !review.every(
              (m) =>
                  m is Json &&
                  m['name'] is String &&
                  m['form'] is String &&
                  (m['half'] == 1 || m['half'] == 2) &&
                  m['position'] is int &&
                  m['pattern'] is String,
            )) {
          throw UserError(_badReport);
        }
      default:
        throw UserError(_badReport);
    }
    rows.add(row);
  }
  if (rows.length != lines) throw UserError(_badReport);
  return rows;
}

/// Preserve spaces between hemistichs. Never pass a draft on the command line.
Future<List<Json>> scanArud(String text, CancellationToken cancel) async {
  cancel.throwIfCancelled();
  if (text.trim().isEmpty || text.contains('\u0000') || utf8.encode(text).length > 65536) {
    throw UserError('Choose a non-empty passage of at most 64 KiB.');
  }
  final binary = arudExecutable;
  if (binary == null) {
    throw UserError('Install crisp-arud on PATH or set CRISP_ARUD_EXECUTABLE to its full path.');
  }
  final lines = const LineSplitter().convert(text);
  const failed = 'Crisp Arud could not scan these verses.';
  final Process child;
  try {
    child = await Process.start(binary, const []);
  } on ProcessException {
    throw UserError(failed);
  }
  void stop() {
    child.kill(ProcessSignal.sigkill);
  }

  final detach = cancel.onCancel(stop);
  final timeout = Timer(const Duration(seconds: 30), stop);
  try {
    final (out, _, code, _) = await (
      child.stdout.transform(utf8.decoder).join(),
      child.stderr.drain<void>(),
      child.exitCode,
      (child.stdin..add(utf8.encode('${lines.join('\n')}\n'))).close(),
    ).wait;
    cancel.throwIfCancelled();
    if (code != 0) throw UserError(failed);
    return parseArud(out, lines.length);
  } on ParallelWaitError<Object?, Object?> {
    cancel.throwIfCancelled();
    throw UserError(failed);
  } finally {
    timeout.cancel();
    detach();
  }
}
