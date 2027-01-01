/// Build and verify the Tier A Du Cange Venice 1736–1740 (PDM 1.0) OCR candidate pack.
///
/// Usage:
///   dart run tool/ducange_1736_pack.dart build/ducange-1736 build/ducange-1736/ducange-1736-ocr.folio.gz
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected input-dir output.folio.gz');
  }
  final inputDir = Directory(args[0]);
  final meta = jsonDecode(File('${inputDir.path}/metadata.json').readAsStringSync())
      as Map<String, dynamic>;
  final xmlBytes = File('${inputDir.path}/${meta['tei_file']}').readAsBytesSync();
  final xmlSha = sha256.convert(xmlBytes).toString();
  if (xmlSha != meta['tei_sha256']) {
    throw FormatException('Unexpected Du Cange 1736 TEI SHA-256: $xmlSha');
  }
  final expectedEntries = meta['entries'] as int;

  final info = PackInfo(
    id: 'ducange-1736-ocr',
    title: 'Du Cange Glossarium Mediae et Infimae Latinitatis · 1736–1740 (OCR, needs review)',
    author: 'Charles du Fresne, Sieur du Cange; Monachi Ordinis S. Benedicti',
    edition: 'Venice 1736–1740 (6 vols., A–Z) · IA PDM 1.0 OCR, $expectedEntries candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: meta['attribution'] as String,
    source: 'https://archive.org/details/bub_gb_Jc3BYN5IZ30C',
    revision: 'Venice 1736–1740 6-vol IA PDM 1.0 TEI SHA-256 $xmlSha',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 6-volume Venice 1736–1740 Benedictine edition (A–Z), sourced exclusively from institutional Google Books / Italian National Library PDM 1.0 scans (independent of BnF Gallica and of the CC BY-NC-ND École des chartes XML).',
      'Heuristic candidate extraction from unproofread IA DjVu OCR of 18th-century typography (contains long-s "f" substitutions and column artifacts); every entry is marked needs_review and retains its exact volume ID and OCR line number.',
      'Generated TEI, candidate JSONL, and per-volume SHA-256 provenance metadata are mirrored under lexicons/a/ducange-1736-ocr/.',
    ],
  );

  if (!info.licence.availableInCorpus(forStore: true) || info.licence.corpusTier != CorpusTier.a) {
    throw StateError('Expected Tier A store-safe licence for ducange-1736-ocr');
  }

  final imported = importTeiDictionary(utf8.decode(xmlBytes), info);
  if (imported.warnings.isNotEmpty) {
    stderr.writeln('warnings: ${imported.warnings.entries.take(5).toList()}');
  }
  final rawPack = imported.pack.build();
  final pack = Pack.open(rawPack);
  if (pack.passageCount != expectedEntries || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Du Cange 1736 conversion: ${pack.passageCount} != $expectedEntries');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) {
      throw FormatException('Empty article $p');
    }
  }

  final gzBytes = GZipCodec(level: 9).encode(rawPack);
  final outFile = File(args[1])
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(gzBytes);
  final gzSha = sha256.convert(gzBytes).toString();
  stdout.writeln(
    'ducange-1736-ocr | ${pack.passageCount} articles | '
    '${(rawPack.length / 1e6).toStringAsFixed(2)} MB raw -> '
    '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=$gzSha',
  );
  File('${outFile.parent.path}/pack_summary.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({
      'id': 'ducange-1736-ocr',
      'articles': pack.passageCount,
      'tei_bytes': xmlBytes.length,
      'tei_sha256': xmlSha,
      'raw_bytes': rawPack.length,
      'raw_sha256': sha256.convert(rawPack).toString(),
      'gz_bytes': gzBytes.length,
      'gz_sha256': gzSha,
    })}\n',
  );
}
