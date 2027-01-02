/// Build the Tier B Latin WordNet 2.0 Latin–English pack.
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
      '651da6ecd29a543bba550485e9b51f8e1e7b462605e8c7cec1a8f9d1f1e73f5c') {
    throw const FormatException('Unexpected Latin WordNet TEI SHA-256');
  }
  final info = PackInfo(
    id: 'latin-wordnet',
    title: 'Latin WordNet 2.0 (Latin–English glosses)',
    author: 'Latin WordNet project (Minozzi; Exeter)',
    edition: 'Latin WordNet 2.0 CSV export · 36,294 lemmas',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Latin WordNet 2.0, ThomasK81/latinwordnet2 (commit '
        'a5620e46e81821d010ea88e1c778a0717f1a8c4f), CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. Latin lemmas with English '
        'WordNet-style glosses; CSV converted to CrispFolio entries.',
    source: 'https://github.com/ThomasK81/latinwordnet2',
    revision: 'a5620e46e81821d010ea88e1c778a0717f1a8c4f',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A semantic lexicon/synset resource, not a historical dictionary edition; '
          'glosses are English WordNet-style definitions and should be checked '
          'against a classical lexicon. Raw CSV archive and TEI mirrored.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 36294 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Latin WordNet conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
