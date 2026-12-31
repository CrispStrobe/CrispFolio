import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/tei.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage: dart run packages/folio_import/tool/reformed_library_pack_smoke.dart <registry.json> <output_dir>',
    );
    exitCode = 2;
    return;
  }
  final reg = jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
  final outDir = args[1];
  final works = (reg['works'] as List).cast<Map<String, dynamic>>();
  var tokens = 0, passages = 0, failed = 0;
  for (final row in works) {
    final slug = row['slug'] as String;
    final tier = row['tier'] as String;
    final lang = (row['language'] as String?) ?? 'en';
    final licence = Licence.parse(row['licence'] as String);
    final path =
        '$outDir/authors/${row['author_id']}/works/${row['work_id']}/${row['source_id']}/$lang-tei.xml';
    try {
      if (tier == 'A' && !licence.storeSafe) {
        throw FormatException('Tier A work is not storeSafe: ${licence.id}');
      }
      if (tier == 'B' && (licence.storeSafe || !licence.openCorpus)) {
        throw FormatException('Tier B work has wrong corpus tier: ${licence.id}');
      }
      final info = PackInfo(
        id: 'reformed-library-${tier.toLowerCase()}.$slug',
        title: row['title'] as String,
        author: row['author'] as String,
        edition: row['edition'] as String,
        language: lang,
        licence: licence,
        attribution: row['credit'] as String,
        source: row['source_page'] as String,
      );
      final pack = Pack.open(
        importTei(
          File(path).readAsStringSync(),
          info,
          cited: true,
          headingsAbove: true,
        ).pack.build(),
      );
      if (pack.passageCount < 1 || pack.tokenCount < 500) {
        throw FormatException(
          'Suspiciously small pack: ${pack.passageCount}p / ${pack.tokenCount}t',
        );
      }
      tokens += pack.tokenCount;
      passages += pack.passageCount;
    } catch (e) {
      failed++;
      stderr.writeln('FAIL $slug: $e');
    }
  }
  print(
    'Reformed library smoke: ${works.length - failed}/${works.length} works, $passages passages, $tokens tokens',
  );
  if (failed > 0) exitCode = 1;
}
