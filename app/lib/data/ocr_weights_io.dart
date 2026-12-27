import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_tools/folio_tools.dart';

import 'ocr_weights.dart';

Future<String> fingerprint(String path) async {
  if (path.isEmpty) return '';
  final stat = FileStat.statSync(path);
  return '$path:${stat.size}:${stat.modified.microsecondsSinceEpoch}:${stat.changed.microsecondsSinceEpoch}';
}

Future<bool> installed(String path) => File(path).exists();
Future<void> removeWeight(String path) => File(path).delete();

Future<void> installWeight(OcrWeight model, String folder, bool Function(double) progress) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  try {
    final response = await (await client.getUrl(model.uri)).close();
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}', uri: model.uri);
    }
    await saveWeight(model, folder, response.timeout(const Duration(minutes: 2)), progress);
  } finally {
    client.close(force: true);
  }
}

Future<void> saveWeight(
  OcrWeight model,
  String folder,
  Stream<List<int>> data,
  bool Function(double) progress,
) async {
  final dest = model.path(folder);
  final tmp = File('$dest.${DateTime.now().microsecondsSinceEpoch}.part');
  try {
    var total = 0;
    final sink = await tmp.open(mode: FileMode.write);
    late final Digest digest;
    try {
      digest = await sha256
          .bind(
            data.asyncMap((chunk) async {
              total += chunk.length;
              if (total > model.file.bytes) throw const FormatException('GGUF length');
              if (!progress(total / model.file.bytes)) throw UserError('OCR cancelled');
              await sink.writeFrom(chunk);
              return chunk;
            }),
          )
          .single;
    } finally {
      await sink.close();
    }
    if (total != model.file.bytes || digest.toString() != model.file.sha256) {
      throw const FormatException('GGUF SHA-256');
    }
    if (!progress(1)) throw UserError('OCR cancelled');
    await tmp.rename(dest);
  } finally {
    if (await tmp.exists()) await tmp.delete();
  }
}

Map<String, String> get ocrEnvironment => Platform.environment;
