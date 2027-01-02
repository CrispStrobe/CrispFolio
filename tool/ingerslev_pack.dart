/// Build the Tier A Ingerslev 1853 Latin–German OCR candidate pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _xmlSha = 'e737ef0949d4ad48a07346602003a5b3741814e27d27915f5d0cd89958674570';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() != _xmlSha) {
    throw const FormatException('Unexpected Ingerslev TEI SHA-256');
  }
  final info = PackInfo(
    id: 'ingerslev-de',
    title: 'Ingerslev Latin–German School Dictionary (OCR, needs review)',
    author: 'C. F. Ingerslev',
    edition: 'Braunschweig 1853 · ETH OCR, 21,169 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'C. F. Ingerslev, Lateinisch-deutsches Schulwörterbuch (Braunschweig: '
        'Friedrich Vieweg und Sohn, 1853). ETH-Bibliothek Zürich, Rar 43608, '
        'Public Domain Mark 1.0. OCR from e-rara; heuristic candidate extraction '
        'by CrispFolio, needs_review; not independently collated.',
    source: 'https://www.e-rara.ch/zut/content/titleinfo/26789026',
    revision: 'ETH OCR SHA-256 6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain print; OCR text from ETH is preserved and the '
          'heuristic segmentation is marked needs_review, not gold.',
      'Each article retains its OCR line number and last OCR page marker in a '
          'note. Page numbers, running heads, OCR substitutions and article '
          'boundaries need review; raw OCR is mirrored alongside candidates.',
      'Raw OCR, candidate JSONL and generated TEI are mirrored under '
          'lexicons/a/ingerslev-1853/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) {
    stderr.writeln('warnings: ${result.warnings}');
  }
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 21169 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Ingerslev conversion: ${pack.passageCount}');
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
