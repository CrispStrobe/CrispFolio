/// Build the Tier A Sen 1841 Persian–English OCR candidate pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _xmlSha = '89fbf5f6fbfe158f99c492e998f34b29c3ec33e0d2c591356ccd1e21ec39bb14';
const _articles = 6581;

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio.gz');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() != _xmlSha) {
    throw const FormatException('Unexpected Sen TEI SHA-256');
  }
  final info = PackInfo(
    id: 'sen-fa-en',
    title: 'Sen Persian–English Dictionary (OCR, needs review)',
    author: 'Ramdhun Sen',
    edition: 'Calcutta 1841 · Internet Archive OCR, 6,581 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Ramdhun Sen, A Dictionary in Persian and English, with the Pronunciation '
        'of Persian Words in the Roman Character (Calcutta: Baptist Mission Press, '
        '1841; second edition completed by Madhub Chunder Sen). Public domain. OCR '
        'from Internet Archive item dictionaryinper00ramduoft; heuristic candidate '
        'extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/dictionaryinper00ramduoft',
    revision: 'OCR SHA-256 0df559caff7aa8e7579734ed200458b66d622dcae78c3b53f4bac9ac17f2269c',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1841 print; OCR is preserved and heuristic segmentation is marked needs_review, not gold.',
      'Persian-script glyphs are often garbled by OCR; entries use the Roman-character headword candidate and retain OCR errors, continuation fragments and cross-reference stubs.',
      'Raw OCR, candidate JSONL and generated TEI are mirrored under lexicons/a/sen-fa-en/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != _articles || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Sen conversion: ${pack.passageCount}');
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
