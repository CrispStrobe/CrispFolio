/// Build the Tier A Horae Latinae OCR candidate pack.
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
      '7eca80112011f2349d838adf0808c2bc958d1c3574ca490f7777bbb2422bd65b') {
    throw const FormatException('Unexpected Horae Latinae TEI SHA-256');
  }
  final info = PackInfo(
    id: 'horae-latinae',
    title: 'Horae Latinae: Studies in Synonyms and Syntax (OCR, needs review)',
    author: 'Robert Ogilvie; edited by Alexander Souter',
    edition: 'London/New York 1901 · OCR, 462 English-headword articles',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Robert Ogilvie, Horae Latinae: Studies in Synonyms and Syntax, edited by '
        'Alexander Souter (London/New York: Longmans, Green, 1901), public domain. '
        'OCR from Internet Archive item horaelatinaestud00ogilrich; heuristic article '
        'segmentation by CrispFolio, needs_review.',
    source: 'https://archive.org/details/horaelatinaestud00ogilrich',
    revision: 'OCR SHA-256 771e5575f0902d1a9634ed4a79daa44c952ad5a0ddb51e081424e0569d82e51a',
    references: 'lexicon',
    notes: const [
      'English headword phrases with Latin synonym/syntax explanations and citations; '
          'a Latin usage reference, not a Latin-to-English dictionary.',
      'Tier A public-domain 1901 print; OCR text preserved and candidate segmentation '
          'marked needs_review. Each article keeps its OCR line number; page headers '
          'and OCR errors may remain. Raw OCR and generated TEI are mirrored under '
          'lexicons/a/horae-latinae/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != 462 || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Horae Latinae conversion: ${pack.passageCount}');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    if (pack.passageText(p).trim().isEmpty) throw FormatException('Empty article $p');
  }
  File(args.last)
    ..createSync(exclusive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
