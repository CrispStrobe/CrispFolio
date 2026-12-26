import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'hadith.dart';
import 'loader.dart';
import 'report.dart';
import 'sefaria.dart';
import 'tustep.dart' show importPlain;

/// Fetch a high-quality text from an immutable HF revision, verify its exact
/// source bytes, then read the appropriate text format. Never apply OCR cleanup
/// or silently switch source editions.
Future<ImportResult> importHqEtext(
  PackInfo info,
  String place,
  Loader fetch,
  String revision,
) async {
  final fields = place.split('|');
  if (fields.length != 2 || !RegExp(r'^[a-f0-9]{40}$').hasMatch(revision)) {
    throw const FormatException('HQ edition lacks an immutable revision/pin');
  }
  final [path, digest] = fields;
  if (!RegExp(
        r'^authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9-]+/[a-z0-9-]+\.(txt|json|csv)$',
      ).hasMatch(path) ||
      !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
    throw const FormatException('Invalid HQ edition path or digest');
  }
  final uri = Uri(
    scheme: 'https',
    host: 'huggingface.co',
    pathSegments: [
      'datasets',
      'cstr',
      'crispfolio-sources',
      'resolve',
      revision,
      ...path.split('/'),
    ],
  );
  final bytes = await fetch.bytes(uri);
  if (sha256.convert(bytes).toString() != digest) {
    throw FormatException('HQ edition differs from the verified copy of ${info.title}');
  }
  final source = utf8.decode(bytes);
  if (path.endsWith('.json')) {
    if (info.language != 'he' && info.language != 'arc') {
      throw const FormatException('Unexpected JSON edition language');
    }
    return importSefaria(source, info);
  }
  if (info.language != 'ar') {
    throw const FormatException('Unexpected plain edition language');
  }
  if (path.endsWith('.csv')) return importHadith(source, info);
  return importPlain(source, info);
}
