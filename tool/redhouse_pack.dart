/// Build the Tier A Redhouse 1890 Turkish–English OCR candidate pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _xmlSha = 'b254aa52c98d44c18a26c775bda498baf12f72d218ad13ce6196145e276b7dfb';
const _articles = 53906;

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio.gz');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() != _xmlSha) {
    throw const FormatException('Unexpected Redhouse TEI SHA-256');
  }
  final info = PackInfo(
    id: 'redhouse-ota-en',
    title: 'Redhouse Turkish and English Lexicon (OCR, needs review)',
    author: 'Sir James W. Redhouse',
    edition: 'Constantinople 1890 · Internet Archive OCR, 53,906 candidate entries',
    language: 'ota',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Sir James W. Redhouse, A Turkish and English Lexicon, shewing in English the '
        'significations of the Turkish terms (Constantinople: A. H. Boyajian for the '
        'American Mission; London: Henry Frowde, 1890). Public domain. OCR from '
        'Internet Archive item redhouse-a-turkish-and-english-lexicon-1890; heuristic '
        'candidate extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/redhouse-a-turkish-and-english-lexicon-1890',
    revision:
        'OCR parts SHA-256 b08c25afc23ad576da9871d0817021e76732f46d21896dd0b10fb11bfd047666 and '
        '1da077dec627e91f97053b9da88ca34ddeb10337f0eb371b737f4dcac7c74ba6',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1890 print; OCR text is preserved and the heuristic segmentation is marked needs_review, not gold.',
      'Each article retains its source part, OCR line and last observed page marker. Arabic-script headwords are frequently garbled by OCR; entries are keyed by the romanized headword candidate and definitions retain OCR errors and column fragments.',
      'Raw OCR part 1 and part 2, candidate JSONL and generated TEI are mirrored under lexicons/a/redhouse-ota-en/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != _articles || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Redhouse conversion: ${pack.passageCount}');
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
