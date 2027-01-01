/// Build the Tier A Döderlein Latin synonymes pack from tool/doederlein.py.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) throw ArgumentError('Expected source.xml new-output.folio');
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() !=
      '1d88a3e00318c3ebb55f5f5104900ed76bef42caf65799836cd232d9351b85d8') {
    throw const FormatException('Unexpected Döderlein TEI SHA-256');
  }
  final info = PackInfo(
    id: 'doederlein-synonymes',
    title: 'Döderlein’s Hand-book of Latin Synonymes',
    author: 'Ludwig von Doederlein; translated by H. H. Arnold',
    edition: 'Andover 1875 · Project Gutenberg #33197',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Ludwig von Doederlein, Döderlein’s Hand-book of Latin Synonymes, '
        'translated by Henry Hamilton Arnold, with an introduction by Samuel H. '
        'Taylor (Andover: Warren F. Draper, 1875). Project Gutenberg eBook #33197; '
        'public domain in the USA. Converted by CrispFolio; each synonym headword '
        'points to its article.',
    source: 'https://www.gutenberg.org/ebooks/33197',
    revision:
        'Project Gutenberg #33197; text SHA-256 '
        '213e18ea524e5f79eedb39da338c4d2bcef43d9de57b566786709bb18f9b0054',
    references: 'lexicon',
    notes: const [
      'Latin synonym distinctions in English; a usage and synonymy handbook, '
          'not a translation dictionary for every Latin word.',
      'Entries preserve the full article and include redirects; emphasis markup '
          'and Greek remain plain Unicode text. Raw Project Gutenberg text is mirrored.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 3535 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Döderlein conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
