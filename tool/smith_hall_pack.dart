/// Build the Tier A Smith & Hall 1871 English–Latin OCR candidate pack.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const _xmlSha = 'f7ed7152943bae8ffaca5ac2258406ac673f0376880186222da0469daab096b3';
const _articles = 11298;

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected source.xml new-output.folio.gz');
  }
  final input = File(args.first).readAsBytesSync();
  if (sha256.convert(input).toString() != _xmlSha) {
    throw const FormatException('Unexpected Smith & Hall TEI SHA-256');
  }
  final info = PackInfo(
    id: 'smith-hall-en-la',
    title: 'Smith & Hall Copious and Critical English–Latin Dictionary (OCR, needs review)',
    author: 'William Smith and Theophilus D. Hall',
    edition: 'New York 1871 · Internet Archive OCR, 11,298 candidate entries',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'William Smith and Theophilus D. Hall, A Copious and Critical English-Latin '
        'Dictionary (New York, Cincinnati, Chicago: American Book Company, 1871). '
        'Public domain. OCR from Internet Archive item eng-lat-smith-hall; heuristic '
        'candidate extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/eng-lat-smith-hall',
    revision: 'OCR SHA-256 fa734c32f65b8195b5c1b7edc71c697f87277a4a126f15057f082fb41a0c7e94',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1871 print; OCR is preserved and heuristic segmentation is marked needs_review, not gold.',
      'English headwords with Latin equivalents and citations; OCR column interleaving, continuation fragments and OCR substitutions remain. This is an English→Latin reference, not a Latin→English dictionary.',
      'Raw OCR, candidate JSONL and generated TEI are mirrored under lexicons/a/smith-hall-en-la/.',
    ],
  );
  final result = importTeiDictionary(utf8.decode(input), info);
  if (result.warnings.isNotEmpty) stderr.writeln('warnings: ${result.warnings}');
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (pack.passageCount != _articles || pack.info.references != 'lexicon') {
    throw FormatException('Incomplete Smith & Hall conversion: ${pack.passageCount}');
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
