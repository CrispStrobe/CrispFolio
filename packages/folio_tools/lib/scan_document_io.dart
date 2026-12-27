/// Desktop PDF and DjVu rendering. Only the requested page is rasterized.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as image;

import 'scan_inputs.dart' show ScanDocument, maxScanBytes;
import 'src/library.dart' show UserError;

const _side = 2560;

/// The caller owns the temporary local copy. Always await close in a finally
/// block. Render takes a zero-based page index and returns encoded PNG bytes.
Future<ScanDocument> openDocument(String name, Uint8List bytes) async {
  if (Platform.isIOS || Platform.isAndroid) {
    throw UserError('Use CrispFolio in a web browser on this device to import PDF or DjVu files.');
  }
  final ext = name.split('.').last.toLowerCase();
  if (ext != 'pdf' && ext != 'djvu' && ext != 'djv') {
    throw UserError('Select a PDF or DjVu file.');
  }
  if (bytes.isEmpty || bytes.length > maxScanBytes) {
    throw UserError('Select a nonempty document of at most 512 MiB.');
  }
  final pdf = ext == 'pdf';
  // A DjVu indirect index refers to other files. Only self-contained documents
  // are meaningful when a single file is selected.
  if (!pdf) {
    final form = bytes.length >= 4 && latin1.decode(bytes.sublist(0, 4)) == 'AT&T' ? 4 : 0;
    if (bytes.length > form + 20 &&
        latin1.decode(bytes.sublist(form + 8, form + 16)) == 'DJVMDIRM' &&
        bytes[form + 20] & 128 == 0) {
      throw UserError('Select a bundled DjVu file instead of an indirect index.');
    }
  }

  final dir = await Directory.systemTemp.createTemp('crispfolio-scan-');
  try {
    final file = File('${dir.path}/scan.$ext');
    await file.writeAsBytes(bytes);
    final data = pdf
        ? await _run('pdfinfo', [file.path])
        : await _run('djvused', [file.path, '-e', 'n']);
    final info = latin1.decode(data).trim();
    final count = int.tryParse(
      pdf ? RegExp(r'^Pages:\s+(\d+)', multiLine: true).firstMatch(info)?.group(1) ?? '' : info,
    );
    if (count == null || count < 1 || count > 10000) {
      throw UserError('Select a document with 1 to 10000 pages.');
    }
    final doc = _Document(file, pdf, count);
    return (count: count, render: doc.render, close: doc.close);
  } catch (_) {
    await dir.delete(recursive: true);
    rethrow;
  }
}

class _Document {
  _Document(this.file, this.pdf, this.count);

  final File file;
  final bool pdf;
  final int count;
  Future<void> _idle = Future.value();
  Future<void>? _closing;

  Future<Uint8List> render(int index) async {
    if (_closing != null) throw UserError('The scan document has been closed.');
    RangeError.checkValidIndex(index, this, 'page', count);
    // Serialize even rapid page changes and keep cleanup behind any pending work.
    final previous = _idle;
    final done = Completer<void>();
    _idle = done.future;
    try {
      await previous;
      final n = '${index + 1}';
      if (pdf) {
        return await _run('pdftoppm', [
          '-f',
          n,
          '-l',
          n,
          '-singlefile',
          '-scale-to',
          '$_side',
          '-png',
          file.path,
        ], page: true);
      }
      final ppm = await _run('ddjvu', [
        '-page=$n',
        '-size=${_side}x$_side',
        '-format=ppm',
        file.path,
        '-',
      ], page: true);
      return await Isolate.run(() => _png(ppm));
    } finally {
      done.complete();
    }
  }

  Future<void> close() => _closing ??= _remove();

  Future<void> _remove() async {
    await _idle;
    await file.parent.delete(recursive: true);
  }
}

Uint8List _png(Uint8List ppm) {
  final pixels = image.PnmDecoder(maxPixels: _side * _side).decode(ppm);
  if (pixels == null) throw UserError('Could not decode the DjVu page.');
  return image.encodePng(pixels, level: 2);
}

Future<Uint8List> _run(String tool, List<String> args, {bool page = false}) async {
  final pdf = tool.startsWith('pdf');
  final package = pdf ? 'Poppler (pdfinfo and pdftoppm)' : 'DjVuLibre (djvused and ddjvu)';
  final missing = UserError('Install $package on this computer to open the document.');
  var program = tool;
  if (Platform.isMacOS) {
    // Finder-launched applications generally lack Homebrew's PATH.
    for (final bin in ['/opt/homebrew/bin', '/usr/local/bin']) {
      if (await File('$bin/$tool').exists()) {
        program = '$bin/$tool';
        break;
      }
    }
  }
  final Process child;
  try {
    child = await Process.start(program, args, environment: {'LC_ALL': 'C'});
  } on ProcessException {
    throw missing;
  }
  final limit = page ? 32 * 1024 * 1024 : 1024 * 1024;
  final output = BytesBuilder(copy: false);
  var stopped = false;
  void stop() {
    if (stopped) return;
    stopped = true;
    child.kill(ProcessSignal.sigkill);
  }

  final timer = Timer(const Duration(seconds: 90), stop);
  try {
    final (exit, _, _, _) = await (
      child.exitCode,
      child.stdin.close(),
      child.stderr.drain<void>(),
      child.stdout.forEach((chunk) {
        if (output.length + chunk.length > limit) stop();
        if (!stopped) output.add(chunk);
      }),
    ).wait;
    if (stopped) throw UserError('$tool exceeded the time or output size limit.');
    if (exit != 0 || output.isEmpty) {
      throw UserError(
        '$tool could not read this document. Check for damage or password protection.',
      );
    }
    return output.takeBytes();
  } finally {
    timer.cancel();
  }
}
