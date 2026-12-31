/// Build the Tier B Dehkhoda Persian–English lexicon pack from tool/dehkhoda.py.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() !=
      'fa075dd3247716fbb7fd43de97dac28f484733cc9a066e27aea1bc52e6ec0ced') {
    throw const FormatException('Unexpected Dehkhoda TEI SHA-256');
  }
  final info = PackInfo(
    id: 'dehkhoda-fa-en',
    title: 'Dehkhoda Persian–English Lexicon (AI-assisted)',
    author: 'Ali-Akbar Dehkhoda; Maani curation',
    edition: 'Maani/Dehkhoda-Lexicon 2025 · 19,895 entries',
    language: 'fa',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Ali-Akbar Dehkhoda (Dehkhoda Dictionary); Maani/Dehkhoda-Lexicon '
        '(https://huggingface.co/datasets/Maani/Dehkhoda-Lexicon), curated with '
        'AI-assisted English translations, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. CrispFolio TEI/pack '
        'conversion preserves every source row and labels the English AI-assisted.',
    source: 'https://huggingface.co/datasets/Maani/Dehkhoda-Lexicon',
    revision: '201a7147736f15d8464cbb590f51a7e3449e76c0',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'AI-assisted English translations of Persian headwords, synonyms and antonyms; '
          'not a full translation of Dehkhoda definitions and not proofread as a '
          'critical dictionary. Check Persian and independent dictionaries before quoting.',
      'Raw JSON and dataset README are mirrored at lexicons/b/dehkhoda-fa-en/; '
          '19,895 source rows preserved, including homographs.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) {
    stderr.writeln('warnings: ${result.warnings}');
  }
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 19895 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Dehkhoda conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) {
      throw FormatException('Empty article $p');
    }
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
