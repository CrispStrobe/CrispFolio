import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'hadith.dart';
import 'loader.dart';
import 'report.dart';
import 'sefaria.dart';
import 'tei.dart';
import 'tokenise.dart';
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
  // The DCGAS supplement omits the usual /works/ component. Permit only
  // its edition-specific TEI layout, with matching catalogue ID and language.
  final supplement = RegExp(
    r'^authors/(?:aristotle|galen)/[a-z0-9-]+/(dcgas-2025-[a-z0-9-]+)/(ar|grc)-tei\.xml$',
  ).firstMatch(path);
  // Full DCGAS witnesses use the standard author/work/source layout.
  // Greek XML is accepted only with an exact DCGAS edition ID and language.
  final dcgas =
      supplement ??
      RegExp(
        r'^authors/[a-z0-9-]+/works/[a-z0-9-]+/(dcgas-2025-[a-z0-9-]+)/(ar|grc)-tei\.xml$',
      ).firstMatch(path);
  final validPath = dcgas != null
      ? info.id == 'dcgas.${dcgas[1]}' && info.language == dcgas[2]
      : !info.id.startsWith('dcgas.') &&
            RegExp(
              r'^authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9-]+/[a-z0-9-]+\.(txt|json|csv|xml)$',
            ).hasMatch(path);
  if (!validPath || !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
    throw const FormatException('Invalid edition path or checksum');
  }
  final scholarly = RegExp(
    r'^authors/(paul-of-tarsus/works/[a-z0-9-]+-marciana/humarec-(ar|grc|la)/(ar|grc|la)-etext|shams-al-din-al-samarqandi/works/ayn-al-nazar/ceres-2019-(ar|en)/(ar|en)-etext)\.txt$',
  ).hasMatch(path);
  final language = path.split('/').last.split('-').first;
  final sourceId = supplement?[1] ?? path.split('/')[4];
  if (scholarly && (!sourceId.endsWith('-$language') || language != info.language)) {
    throw const FormatException('Scholarly witness language mismatch');
  }
  final independentJudaica = RegExp(r'^sefaria-tc-[a-f0-9]{12}$').hasMatch(sourceId);
  if (independentJudaica && (language != info.language || !path.endsWith('-json.json'))) {
    throw const FormatException('Judaica witness language mismatch');
  }
  final languages = switch (path.split('.').last) {
    'xml' => dcgas == null ? const {'ar', 'la'} : {language},
    'json' =>
      independentJudaica ? const {'he', 'en', 'de', 'fr', 'ar', 'jrb', 'arc'} : const {'he', 'arc'},
    _ => scholarly ? {language} : const {'ar'},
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
  if (scholarly) return importScholarlyRows(source, info);
  if (path.endsWith('.xml')) return importTei(source, info, paragraphs: true);
  if (path.endsWith('.json')) {
    if (independentJudaica && info.language == 'arc') {
      final edition = jsonDecode(source) as Map<String, dynamic>;
      final categories = edition['categories'];
      if (!path.startsWith('authors/talmud/works/bavli-') ||
          edition['language'] != 'he' ||
          edition['versionTitle'] != 'Wikisource Talmud Bavli' ||
          categories is! List ||
          categories.length < 2 ||
          categories[0] != 'Talmud' ||
          categories[1] != 'Bavli') {
        throw const FormatException('Unverified mixed Hebrew/Aramaic edition');
      }
    }
    return importSefaria(source, info);
  }
  if (path.endsWith('.csv')) return importHadith(source, info);
  return importPlain(source, info);
}

/// Keep the original numbered passages (including holes). Repeated source
/// references receive a stable local suffix, not a fabricated verse number.
ImportResult importScholarlyRows(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final seen = <String, int>{};
  for (final line in const LineSplitter().convert(source)) {
    if (line.isEmpty) continue;
    final m = RegExp(r'^(\d+(?::\d+)?)\t([^\t]+)$').firstMatch(line);
    if (m == null || m[2]!.trim().isEmpty) {
      throw const FormatException('Invalid scholarly passage row');
    }
    final ref = m[1]!;
    final occurrence = seen.update(ref, (n) => n + 1, ifAbsent: () => 1);
    if (occurrence > 1) result.warn('Repeated source reference $ref');
    addPassage(result.pack, occurrence == 1 ? ref : '$ref.$occurrence', m[2]!);
  }
  return result;
}
