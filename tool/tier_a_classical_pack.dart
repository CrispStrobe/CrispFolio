/// Build and verify Tier A classical OCR candidate packs from TEI XMLs produced
/// by `tool/tier_a_classical_packs.py`.
///
/// Usage:
///   dart run tool/tier_a_classical_pack.dart build/tier-a-classical build/tier-a-classical-packs
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected input-dir output-dir');
  }
  final inputDir = Directory(args[0]);
  final outputDir = Directory(args[1])..createSync(recursive: true);
  final summary = jsonDecode(File('${inputDir.path}/summary.json').readAsStringSync()) as List;
  final packSummaries = <Map<String, Object>>[];

  for (final rawMeta in summary) {
    final meta = rawMeta as Map<String, dynamic>;
    final id = meta['id'] as String;
    final xmlBytes = File('${inputDir.path}/$id/${meta['tei_file']}').readAsBytesSync();
    final xmlSha = sha256.convert(xmlBytes).toString();
    if (xmlSha != meta['tei_sha256']) {
      throw FormatException('Unexpected TEI SHA-256 for $id: $xmlSha');
    }
    final expectedEntries = meta['entries'] as int;
    final licence = Licence.parse(meta['licence'] as String);
    if (!licence.availableInCorpus(forStore: true) || licence.corpusTier != CorpusTier.a) {
      throw StateError('Expected Tier A store-safe licence for $id, got ${licence.id}');
    }

    final info = PackInfo(
      id: id,
      title: meta['title'] as String,
      author: meta['author'] as String,
      edition: '${meta['edition']} · $expectedEntries candidate entries',
      language: meta['language'] as String,
      licence: licence,
      attribution: meta['attribution'] as String,
      source: meta['source'] as String,
      revision: '$id IA OCR TEI SHA-256 $xmlSha',
      references: 'lexicon',
      notes: (meta['notes'] as List).cast<String>(),
    );

    final imported = importTeiDictionary(utf8.decode(xmlBytes), info);
    if (imported.warnings.isNotEmpty) {
      stderr.writeln('$id warnings: ${imported.warnings.entries.take(5).toList()}');
    }
    final rawPack = imported.pack.build();
    final pack = Pack.open(rawPack);
    if (pack.passageCount != expectedEntries || pack.info.references != 'lexicon') {
      throw FormatException(
        'Incomplete conversion for $id: ${pack.passageCount} != $expectedEntries',
      );
    }
    for (var p = 0; p < pack.passageCount; p++) {
      if (pack.passageText(p).trim().isEmpty) {
        throw FormatException('Empty article $p in $id');
      }
    }

    final gzBytes = GZipCodec(level: 9).encode(rawPack);
    final outFile = File('${outputDir.path}/$id.folio.gz')..writeAsBytesSync(gzBytes);
    final gzSha = sha256.convert(gzBytes).toString();
    stdout.writeln(
      '${id.padRight(28)} | ${pack.passageCount.toString().padLeft(6)} articles | '
      '${(rawPack.length / 1e6).toStringAsFixed(2)} MB raw -> '
      '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=${gzSha.substring(0, 12)}',
    );
    packSummaries.add({
      'id': id,
      'articles': pack.passageCount,
      'tei_bytes': xmlBytes.length,
      'tei_sha256': xmlSha,
      'raw_bytes': rawPack.length,
      'raw_sha256': sha256.convert(rawPack).toString(),
      'gz_bytes': gzBytes.length,
      'gz_sha256': gzSha,
      'file': outFile.path,
    });
  }

  File('${outputDir.path}/packs_summary.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(packSummaries)}\n',
  );
}
