/// Build and verify Tier B CrispFolio `.folio.gz` packs from CAMENA Thesaurus TEI XMLs.
///
/// Usage:
///   dart run tool/camena_lexicon_pack.dart build/camena-lexicons build/camena-packs [id ...]
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length < 2) {
    throw ArgumentError('Expected input-dir output-dir [id ...]');
  }
  final inputDir = Directory(args[0]);
  final outputDir = Directory(args[1])..createSync(recursive: true);
  final filter = args.length > 2 ? args.skip(2).toSet() : null;

  final summaryFile = File('${inputDir.path}/summary.json');
  if (!summaryFile.existsSync()) {
    throw StateError('Missing ${summaryFile.path}; run python3 tool/camena_lexicons.py first.');
  }
  final items = (jsonDecode(summaryFile.readAsStringSync()) as List).cast<Map<String, dynamic>>();
  final results = <Map<String, dynamic>>[];

  for (final meta in items) {
    final id = meta['id'] as String;
    if (filter != null && !filter.contains(id)) continue;

    final xmlFile = File('${inputDir.path}/$id/${meta['tei_file']}');
    final xmlBytes = xmlFile.readAsBytesSync();
    final xmlSha = sha256.convert(xmlBytes).toString();
    if (xmlSha != meta['tei_sha256']) {
      throw FormatException('TEI SHA-256 mismatch for $id: $xmlSha != ${meta['tei_sha256']}');
    }

    final expectedEntries = meta['entries'] as int;
    final info = PackInfo(
      id: id,
      title: meta['title'] as String,
      author: meta['author'] as String,
      edition: '${meta['edition']} · $expectedEntries entries',
      language: meta['language'] as String,
      licence: Licence.parse(meta['licence'] as String),
      attribution: meta['attribution'] as String,
      source: meta['source'] as String,
      revision: 'CAMENA TEI SHA-256 $xmlSha',
      references: 'lexicon',
      notes: [
        ...(meta['notes'] as List).cast<String>(),
        'Source TEI XML and metadata are mirrored under lexicons/b/$id/.',
      ],
    );

    if (info.licence.availableInCorpus(forStore: true) || info.licence.corpusTier != CorpusTier.b) {
      throw StateError('Expected Tier B licence for $id, got ${info.licence.id}');
    }

    final imported = importTeiDictionary(utf8.decode(xmlBytes), info);
    if (imported.warnings.isNotEmpty) {
      stderr.writeln(
        '$id warnings (${imported.warnings.length}): ${imported.warnings.entries.take(5).toList()}',
      );
    }
    final rawPack = imported.pack.build();
    final pack = Pack.open(rawPack);
    if (pack.passageCount != expectedEntries || pack.info.references != 'lexicon') {
      throw FormatException(
        'Entry count mismatch for $id: got ${pack.passageCount}, expected $expectedEntries',
      );
    }
    for (var p = 0; p < pack.passageCount; p++) {
      if (pack.passageText(p).trim().isEmpty) {
        throw FormatException('Empty article $p in $id');
      }
    }

    final gzBytes = GZipCodec(level: 9).encode(rawPack);
    final gzFile = File('${outputDir.path}/$id.folio.gz')..writeAsBytesSync(gzBytes);
    final gzSha = sha256.convert(gzBytes).toString();
    final rawSha = sha256.convert(rawPack).toString();
    stdout.writeln(
      '${id.padRight(32)} | ${pack.passageCount.toString().padLeft(6)} articles | '
      '${(rawPack.length / 1e6).toStringAsFixed(2)} MB raw -> '
      '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=${gzSha.substring(0, 12)}',
    );
    results.add({
      'id': id,
      'articles': pack.passageCount,
      'tei_bytes': xmlBytes.length,
      'tei_sha256': xmlSha,
      'raw_bytes': rawPack.length,
      'raw_sha256': rawSha,
      'gz_path': gzFile.path,
      'gz_bytes': gzBytes.length,
      'gz_sha256': gzSha,
    });
  }

  File(
    '${outputDir.path}/packs_summary.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(results)}\n');
}
