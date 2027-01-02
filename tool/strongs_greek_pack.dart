/// Build the Tier A Strong's Greek Dictionary pack.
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
      '6af256ce9ff916bc806a18c627d0256605100c47972121d626c8d5103c536440') {
    throw const FormatException('Unexpected Strong Greek TEI SHA-256');
  }
  final info = PackInfo(
    id: 'strongs-greek',
    title: 'Strong’s Greek Dictionary',
    author: 'James Strong',
    edition: 'Strong’s Exhaustive Concordance, 1890 · Open Scriptures XML 1.4',
    language: 'grc',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'James Strong, Strong’s Greek Dictionary (Strong’s Exhaustive Concordance, 1890), '
        'public domain. XML e-text version 1.4 by Ulrik Petersen, Open Scriptures '
        '(https://github.com/openscriptures/strongs at '
        '0acd2f251c2d35ff8db2dece4e0593979d3ac223). CrispFolio converted the XML '
        'to plain-text entries.',
    source: 'https://github.com/openscriptures/strongs',
    revision: '0acd2f251c2d35ff8db2dece4e0593979d3ac223 · XML 1.4',
    references: 'lexicon',
    notes: const [
      'Strong’s concise Greek dictionary, keyed G1–G5624; public-domain 1890 text. '
          'References to Strong numbers are rendered as G/H numbers; not a full '
          'classical lexicon—use LSJ/Abbott-Smith for extended senses.',
      'Raw XML, README and generated TEI mirrored at lexicons/a/strongs-greek/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 5624 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Strong Greek conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
