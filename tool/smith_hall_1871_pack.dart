/// Build and verify the Tier A Smith & Hall 1871 English–Latin OCR candidate pack.
///
/// Usage:
///   dart run tool/smith_hall_1871_pack.dart build/smith-hall-1871 build/smith-hall-1871/smith-hall-1871-ocr.folio.gz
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
  final meta =
      jsonDecode(File('${inputDir.path}/metadata.json').readAsStringSync()) as Map<String, dynamic>;
  final xmlBytes = File('${inputDir.path}/${meta['tei_file']}').readAsBytesSync();
  final xmlSha = sha256.convert(xmlBytes).toString();
  if (xmlSha != meta['tei_sha256']) {
    throw FormatException('Unexpected Smith & Hall TEI SHA-256: $xmlSha');
  }
  final expectedEntries = meta['entries'] as int;
  final senses = meta['senses'] as int;
  final multiSense = meta['multi_sense_entries'] as int;

  final info = PackInfo(
    id: 'smith-hall-1871-ocr',
    title: 'Smith & Hall English–Latin Dictionary · 1871 (OCR, needs review)',
    author: 'William Smith; Theophilus D. Hall',
    edition: 'London & New York 1871 · IA Public Domain OCR, $expectedEntries candidate entries',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: meta['attribution'] as String,
    source: 'https://archive.org/details/copiouscriticale00smit',
    revision: 'London & New York 1871 IA Public Domain TEI SHA-256 $xmlSha',
    references: 'lexicon',
    notes: [
      'Tier A public-domain English–Latin dictionary (IA copiouscriticale00smit, NOT_IN_COPYRIGHT).',
      '$expectedEntries candidate entries with $senses segmented senses ($multiSense multi-sense articles); every entry is marked needs_review and retains its exact 1-based OCR line number.',
      'Generated TEI, compressed candidate JSONL, and SHA-256 provenance metadata are mirrored under lexicons/a/smith-hall-1871-ocr/.',
    ],
  );

  if (!info.licence.availableInCorpus(forStore: true) || info.licence.corpusTier != CorpusTier.a) {
    throw StateError('Expected Tier A store-safe licence for smith-hall-1871-ocr');
  }

  final imported = importTeiDictionary(utf8.decode(xmlBytes), info);
  if (imported.warnings.isNotEmpty) {
    stderr.writeln('warnings: ${imported.warnings.entries.take(5).toList()}');
  }
  final rawPack = imported.pack.build();
  final pack = Pack.open(rawPack);
  if (pack.passageCount != expectedEntries || pack.info.references != 'lexicon') {
    throw FormatException(
      'Incomplete Smith & Hall conversion: ${pack.passageCount} != $expectedEntries',
    );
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
    'smith-hall-1871-ocr | ${pack.passageCount} articles | '
    '${(rawPack.length / 1e6).toStringAsFixed(2)} MB raw -> '
    '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=$gzSha',
  );
  File('${outFile.parent.path}/pack_summary.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({'id': 'smith-hall-1871-ocr', 'articles': pack.passageCount, 'senses': senses, 'multi_sense_entries': multiSense, 'tei_bytes': xmlBytes.length, 'tei_sha256': xmlSha, 'raw_bytes': rawPack.length, 'raw_sha256': sha256.convert(rawPack).toString(), 'gz_bytes': gzBytes.length, 'gz_sha256': gzSha})}\n',
  );
}
