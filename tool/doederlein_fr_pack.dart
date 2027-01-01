/// Build the Tier A French Döderlein Latin synonymes pack.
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
      '4fc2921dca310e0a5d30a0be639a095b916d71ff361b32e7d7be889e79f1b3d4') {
    throw const FormatException('Unexpected Döderlein French TEI SHA-256');
  }
  final info = PackInfo(
    id: 'doederlein-synonymes-fr',
    title: 'Döderlein, Manuel de synonymie latine (1865)',
    author: 'Louis Döderlein; French edition by Th. Leclaire',
    edition: 'Paris 1865 · Project Gutenberg #73700 · 3,311 entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Louis Döderlein, Manuel de synonymie latine, édition française publiée par '
        'Th. Leclaire (Paris, 1865). Project Gutenberg eBook #73700; public domain in '
        'the USA. CrispFolio extracted synonym-headed entries and stripped asterisk '
        'emphasis; French text retains transcription forms.',
    source: 'https://www.gutenberg.org/ebooks/73700',
    revision:
        'Project Gutenberg #73700; text SHA-256 '
        '480b3fbd9e571877803318594afc024b0f7175b305a5e1ae708fec126c671247',
    references: 'lexicon',
    notes: const [
      'Latin synonym distinctions in French; a usage and synonymy handbook, not a '
          'translation dictionary for every Latin word. French target.',
      'Raw PG text and generated TEI are mirrored at lexicons/a/doederlein-synonymes-fr/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 3311 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete French Döderlein conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
