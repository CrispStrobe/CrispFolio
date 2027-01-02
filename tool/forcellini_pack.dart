/// Build the Tier A Forcellini 1828 Latin–Latin OCR candidate pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _xmlSha = '108b56bf009fa1a078549db4c84bbf909dbf31eee0e7cccaab22eba01370fb6d';
const _articles = 35832;

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio.gz');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() != _xmlSha) {
    throw const FormatException('Unexpected Forcellini TEI SHA-256');
  }
  final info = PackInfo(
    id: 'forcellini-1828',
    title: 'Forcellini Totius Latinitatis Lexicon (OCR, needs review)',
    author: 'Aegidius Forcellini and Jacobus Facciolati; James Bailey edition',
    edition: 'London 1828 · Internet Archive OCR, 35,832 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Aegidius Forcellini and Jacobus Facciolati, Totius Latinitatis Lexicon: '
        'The Universal Latin Lexicon of Facciolatus and Forcellinus, new edition '
        'by James Bailey (London, 1828), 2 vols. Public domain. OCR from Internet '
        'Archive items totiuslatinitati01forc and totiuslatinitati02forc; heuristic '
        'candidate extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/totiuslatinitati01forc',
    revision:
        'OCR vols SHA-256 864e189ff0557826c17a1d38a9b2ff036700476e9ca70d0ab5d977e368fa88c0 and '
        '66fb6a78d7a2d21ef2f33409d9121d28d6584200c5862f7fee8e9e958aff1491',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1828 edition; OCR is preserved and heuristic segmentation is marked needs_review, not gold.',
      'Latin–Latin dictionary with Latin definitions, citations and Greek cognates; OCR substitutions, running heads, column scraps and continuation fragments remain. Use for candidate lookups and check the print scans before quoting.',
      'Raw OCR volumes 1 and 2, candidate JSONL and generated TEI are mirrored under lexicons/a/forcellini-1828/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != _articles || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Forcellini conversion: ${pack.passageCount}');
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
