import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'hadith.dart';
import 'loader.dart';
import 'report.dart';
import 'sefaria.dart';
import 'tei.dart';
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
    throw const FormatException('Missing or invalid edition revision');
  }
  final [path, digest] = fields;
  if (!RegExp(
        r'^authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9-]+/[a-z0-9-]+\.(txt|json|csv|xml)$',
      ).hasMatch(path) ||
      !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
    throw const FormatException('Invalid edition path or checksum');
  }
  final languages = switch (path.split('.').last) {
    'xml' => const {'ar', 'la'},
    'json' => const {'he', 'arc'},
    _ => const {'ar'},
  };
  if (!languages.contains(info.language)) {
    throw const FormatException('Edition language does not match the file format');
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
    throw FormatException('The text differs from the verified copy of ${info.title}');
  }
  final source = utf8.decode(bytes);
  if (path.endsWith('.xml')) return importTei(source, info, paragraphs: true);
  if (path.endsWith('.json')) return importSefaria(source, info);
  if (path.endsWith('.csv')) return importHadith(source, info);
  return importPlain(source, info);
}
