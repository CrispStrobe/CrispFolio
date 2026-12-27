import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/ocp.dart';

// Offline only: source directory has the pinned static/docs XML files.
// dart run packages/folio_tools/tool/ocp_packs.dart manifest.json source-dir output-dir
Future<void> main(List<String> args) async {
  if (args.length != 3) {
    throw ArgumentError('Expected manifest, source directory, output directory');
  }
  final manifest = jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
  final output = Directory(args[2])..createSync(recursive: true);
  final receipt = <Map<String, dynamic>>[];
  final ids = <String>{};
  for (final raw in manifest['editions'] as List) {
    final row = (raw as Map).cast<String, dynamic>();
    final info = PackInfo.fromJson((row['info'] as Map).cast<String, Object?>());
    if (!ids.add(info.id) ||
        !info.licence.openCorpus ||
        row['tier'] != (info.licence.storeSafe ? 'A' : 'B')) {
      throw FormatException('Duplicate pack or inconsistent rights: ${info.id}');
    }
    final file = row['file'] as String;
    if (!RegExp(r'^[A-Za-z0-9_-]+\.xml$').hasMatch(file)) {
      throw const FormatException('Invalid source filename');
    }
    final bytes = File('${args[1]}/$file').readAsBytesSync();
    if (sha256.convert(bytes).toString() != row['sha256']) {
      throw FormatException('OCP source digest mismatch: $file');
    }
    final result = importOcpWitness(
      utf8.decode(bytes),
      info,
      versionIndex: row['version'] as int,
      versionTitle: row['version_title'] as String,
      witness: row['witness'] as String,
      alternatives: (row['alternatives'] as List).cast<String>().toSet(),
    );
    final packed = result.pack.build();
    final entry = await findEntry(info.id);
    if (entry == null || !entry.canBuild || entry.info().source != info.source) {
      throw FormatException('OCP catalogue entry unavailable: ${info.id}');
    }
    final fromCatalogue = await entry.build((url, {range}) async {
      if (url.toString() != info.source || range != null) {
        throw FormatException('Unexpected OCP catalogue request: $url');
      }
      return bytes;
    });
    if (sha256.convert(fromCatalogue.pack.build()) != sha256.convert(packed)) {
      throw FormatException('Catalogue replay differs from manifest: ${info.id}');
    }

    // Decode the actual output, not merely the builder's counters.
    final pack = Pack.open(packed);
    if (pack.info.id != info.id || pack.tokenCount == 0) {
      throw FormatException('Invalid reconstructed pack: ${info.id}');
    }
    final compressed = Uint8List.fromList(gzip.encode(packed));
    final name = '${info.id}.folio.gz';
    File('${output.path}/$name').writeAsBytesSync(compressed);
    receipt.add({
      'id': info.id,
      'file': name,
      'tier': row['tier'],
      'licence': info.licence.id,
      'tokens': pack.tokenCount,
      'passages': pack.passageCount,
      'annotations': pack.annotations.length,
      'bytes': compressed.length,
      'sha256': sha256.convert(compressed).toString(),
      'warnings': result.warnings,
      'source_sha256': row['sha256'],
    });
  }
  File(
    '${output.path}/receipt.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent("  ").convert(receipt)}\n');
}
