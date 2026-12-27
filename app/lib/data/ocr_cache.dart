import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_translate/folio_translate.dart';

import 'storage.dart';

/// One resumable batch per device. A slot only matches the same rendered
/// pixels, engine version, weights, layout and language.
class OcrCache {
  OcrCache(this.storage);
  final Storage storage;
  static const _count = 'ocr-resume.count';
  Future<int> count() async => int.tryParse(utf8.decode(await storage.read(_count) ?? [])) ?? 0;
  Future<void> clear() async {
    for (var i = await count(); i > 0; i--) {
      await storage.delete('ocr-resume-${i - 1}.json');
    }
    await storage.delete(_count);
  }

  Future<HtrPageResult> run(
    int slot,
    String image,
    String config,
    Future<HtrPageResult> Function() recognize,
  ) async {
    final key = sha256
        .convert(utf8.encode(jsonEncode(['ocr-v1-ce2fb321e1-tess7-87416418', image, config])))
        .toString();
    final file = 'ocr-resume-$slot.json';
    final bytes = await storage.read(file);
    if (bytes != null) {
      try {
        final row = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        if (row['key'] == key) return HtrPageResult.fromJson(row['page'] as Map<String, dynamic>);
      } on FormatException {
        // Interrupted cache writes can always be regenerated.
      } on TypeError {
        // Incompatible schema.
      }
    }
    final result = await recognize();
    if (await count() <= slot) await storage.write(_count, utf8.encode('${slot + 1}'));
    await storage.write(file, utf8.encode(jsonEncode({'key': key, 'page': result.toJson()})));
    return result;
  }
}
