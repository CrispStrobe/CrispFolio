/// Build the full Gesenius–Tregelles 1857 Hebrew–English pack from yesudas JSON data.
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
      '091f208407a5bd83a95c265c4c27c5966e54457c0fcc9053be8504bdad41e4a2') {
    throw const FormatException('Unexpected full Gesenius TEI SHA-256');
  }
  final info = PackInfo(
    id: 'gesenius-hebrew-en',
    title: 'Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, full)',
    author: 'Wilhelm Gesenius; translated by S. P. Tregelles',
    edition: '1857 · yesudas/bible-dictionary-app transcription, 8,641 entries',
    language: 'hbo',
    licence: Licence.parse('MIT'),
    attribution:
        'Wilhelm Gesenius, A Hebrew and Chaldee Lexicon to the Old Testament '
        'Scriptures, translated by Samuel Prideaux Tregelles (1857), public domain. '
        'Transcription distributed in yesudas/bible-dictionary-app '
        '(https://github.com/yesudas/bible-dictionary-app at '
        'da1cd42f36dc75affa0dae8ff8b43972b1c08c7e), MIT License; source '
        'wordofgod.in. CrispFolio converted HTML paragraphs to plain Unicode text.',
    source: 'https://github.com/yesudas/bible-dictionary-app',
    revision: 'da1cd42f36dc75affa0dae8ff8b43972b1c08c7e',
    references: 'lexicon',
    notes: const [
      'Full article transcription, not independently collated against printed '
          'Gesenius 1857; check printed page scans before quoting. One source row '
          'for letter פ is empty in the dataset and omitted (8,642 source words -> '
          '8,641 entries).',
      'Raw repository subset archive and generated TEI are mirrored at '
          'lexicons/a/gesenius-hebrew-en/. The separate RBT `gesenius-tregelles-en` '
          'pack contains short extracts (7,506), not this full transcription.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 8641 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete full Gesenius conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
