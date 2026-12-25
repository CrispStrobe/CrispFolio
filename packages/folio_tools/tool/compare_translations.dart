import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';

/// Compares one or more translation packs against a source text and printed
/// reference translation using CrispFolio's `Doubt` checks, chrF-4, and word F1.
///
///     dart run tool/compare_translations.dart \
///       --source=sblgnt --reference=luther --candidates=sblgnt-de,elberfelder \
///       [--within=JHN.1] [--glossary="logos = Wort"] [--json] [--passages]
Future<void> main(List<String> args) async {
  final options = <String, String>{};
  final flags = <String>{};
  for (final arg in args) {
    if (arg == '--help' || arg == '-h') {
      _usage();
      return;
    }
    if (arg.startsWith('--')) {
      final eq = arg.indexOf('=');
      if (eq < 0) {
        flags.add(arg.substring(2));
      } else {
        options[arg.substring(2, eq)] = arg.substring(eq + 1);
      }
    }
  }
  final sourceId = options['source'];
  final referenceId = options['reference'];
  final candidateList = options['candidates'];
  if (sourceId == null || referenceId == null || candidateList == null) {
    _usage();
    exitCode = 2;
    return;
  }

  final dir = options['folder'];
  final library = dir != null ? FolderLibrary(Directory(dir)) : FolderLibrary.standard();
  try {
    final source = await library.open(sourceId);
    final reference = await library.open(referenceId);
    final candidates = <String, Pack>{};
    for (final raw in candidateList.split(',')) {
      final id = raw.trim();
      if (id.isEmpty) continue;
      candidates[id] = await library.open(id);
    }
    final within = options['within'];
    final passages = within != null && within.isNotEmpty ? source.find(within) : null;
    final guide = Guide(
      glossary: Guide.parseGlossary(options['glossary'] ?? ''),
      wishes: options['wishes'] ?? '',
    );

    final comparison = compareTranslations(
      source: source,
      reference: reference,
      candidates: candidates,
      guide: guide,
      passages: passages,
    );
    if (flags.contains('json')) {
      stdout.writeln(
        const JsonEncoder.withIndent(
          '  ',
        ).convert(comparison.toJson(includePassages: flags.contains('passages'))),
      );
    } else {
      stdout.write(comparison.toMarkdown());
    }
  } finally {
    await library.close();
  }
}

void _usage() {
  stderr.writeln(
    'Usage: dart run tool/compare_translations.dart '
    '--source=<id> --reference=<id> --candidates=<id1,id2,...> '
    '[--within=<ref>] [--glossary=<text>] [--folder=<path>] [--json] [--passages]',
  );
}
