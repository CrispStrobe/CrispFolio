/// Build the Tier A Wahrmund 1887 Arabic–German OCR candidate pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _xmlSha = '50d3be76781473197e15d2ba6096566e78e6508ade0e3771943ab608fb4169ad';
const _articles = 28412;

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio.gz');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() != _xmlSha) {
    throw const FormatException('Unexpected Wahrmund TEI SHA-256');
  }
  final info = PackInfo(
    id: 'wahrmund-ar-de',
    title: 'Wahrmund Arabic–German Dictionary (OCR, needs review)',
    author: 'Adolf Wahrmund',
    edition: 'Giessen 1887 · Internet Archive OCR, 28,412 candidate entries',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Adolf Wahrmund, Handwörterbuch der neu-arabischen und deutschen Sprache '
        '(Giessen: J. Rickersche Buchhandlung, 1887; II. Abtheilung). Public domain. '
        'OCR from Internet Archive items handwrterbuch01wahr and handwrterbuch02wahr; '
        'heuristic candidate extraction by CrispFolio, needs_review; not independently '
        'collated.',
    source: 'https://archive.org/details/handwrterbuch01wahr',
    revision:
        'OCR parts SHA-256 d1f5d5bb1a6c8cdd8d3b5237518673283f91b25fe0f56b93879e45ddebf3d540 and '
        'f3d59ffacd848aabaffeb98037ea1f61a1753c057dd659ad92bd68f248f88524',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1887 print; OCR is preserved and the heuristic segmentation is marked needs_review, not gold.',
      'Arabic-script headwords are often garbled by OCR; entries use romanized transliteration candidates and retain German OCR errors, column fragments and continuation fragments.',
      'Raw OCR part 1 and part 2, candidate JSONL and generated TEI are mirrored under lexicons/a/wahrmund-ar-de/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != _articles || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Wahrmund conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) {
      throw FormatException('Empty article $p');
    }
  }
  final compressed = gzip.encode(bytes);
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(compressed);
  stdout.writeln(
    '${pack.passageCount} articles · ${bytes.length} raw bytes · ${compressed.length} gzip bytes · '
    '${sha256.convert(compressed)}',
  );
}
