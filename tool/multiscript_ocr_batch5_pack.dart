/// Build and verify CrispFolio `.folio.gz` pack for multi-script column-OCR Batch 5:
/// - `pape-1864-ocr` (Tier A, PDM 1.0, Ancient Greek -> German, complete 2 vols. Α–Ω, UB Marburg)
///
/// Smoke-checks [searchLexiconLemmas], [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/multiscript_ocr_batch5_pack.dart <work-dir> <out-packs-dir>`
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError('Expected <work-dir> <out-packs-dir>');
  }
  final workDir = Directory(args[0]);
  final outDir = Directory(args[1])..createSync(recursive: true);

  final summaries = <Map<String, Object?>>[
    _buildTeiPack(
      id: 'pape-1864-ocr',
      kind: 'pape-1864',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 20000,
      title:
          'Pape Handwörterbuch der griechischen Sprache · 2 vols. Α–Ω (1864, column OCR, needs review)',
      author: 'Wilhelm Pape',
      editionLabel:
          '2nd ed., Braunschweig: Vieweg, 1864 (Vols. I–II Α–Ω, 2,862 scans, grc→de) · UB Marburg PDM 1.0 grc+frk+deu column OCR',
      language: 'grc',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Wilhelm Pape, Handwörterbuch der griechischen Sprache (2nd ed., Braunschweig: '
          'Friedrich Vieweg und Sohn, 1864, Vols. I–II Α–Ω). Universitätsbibliothek Marburg '
          'digital scans (eb/2023/0075 & eb/2023/0070, Public Domain Mark 1.0). 2-column '
          'Tesseract grc+frk+deu OCR candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archiv.ub.uni-marburg.de/eb/2023/0075/mets-11302.xml',
      notes: const [
        'Tier A PDM 1.0 complete 2-volume Ancient Greek -> German classical lexicon (Vol. I Α–Κ & Vol. II Λ–Ω) recovered independently via sharded 2-column Tesseract grc+frk+deu OCR over UB Marburg scans (distinct from CC BY-NC-ND Chaerephon/PTA Pape and Zeno 1880).',
        'Fraktur long-s (ſ) is normalized to s in definitions for German sense lookup, and compound-break hyphens are indexed alongside unhyphenated polytonic Greek headwords.',
        'Every entry is marked needs_review and retains exact Marburg volume, scan, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/pape-1864-ocr/.',
      ],
      smokeLemma: 'μετα*',
      smokeSense: 'Leben',
    ),
  ];

  File(
    '${outDir.path}/packs_summary.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(summaries)}\n');
}

Map<String, Object?> _buildTeiPack({
  required String id,
  required String kind,
  required Directory workDir,
  required Directory outDir,
  required CorpusTier expectedTier,
  required int minArticles,
  required String title,
  required String author,
  required String editionLabel,
  required String language,
  required Licence licence,
  required String attribution,
  required String source,
  required List<String> notes,
  required String smokeLemma,
  required String smokeSense,
}) {
  final dir = Directory('${workDir.path}/$kind');
  final meta =
      jsonDecode(File('${dir.path}/metadata.json').readAsStringSync()) as Map<String, dynamic>;
  final xmlFile = File('${dir.path}/$kind.xml');
  final xmlBytes = xmlFile.readAsBytesSync();
  final xmlSha = sha256.convert(xmlBytes).toString();
  if (xmlSha != meta['tei_sha256']) {
    throw FormatException('TEI SHA-256 mismatch for $id: $xmlSha != ${meta['tei_sha256']}');
  }
  final expectedEntries = meta['entries'] as int;
  if (expectedEntries < minArticles) {
    throw StateError('Too few entries extracted for $id: $expectedEntries < $minArticles');
  }
  if (licence.corpusTier != expectedTier) {
    throw StateError('Unexpected corpus tier for $id: ${licence.corpusTier}');
  }

  final info = PackInfo(
    id: id,
    title: title,
    author: author,
    edition: '$editionLabel · $expectedEntries candidate entries',
    language: language,
    licence: licence,
    attribution: attribution,
    source: source,
    revision: 'TEI SHA-256 $xmlSha',
    references: 'lexicon',
    notes: notes,
  );

  final imported = importTeiDictionary(utf8.decode(xmlBytes), info);
  if (imported.warnings.isNotEmpty) {
    throw FormatException('Unexpected warnings importing $id: ${imported.warnings}');
  }
  final rawPack = imported.pack.build();
  final pack = Pack.open(rawPack);
  if (pack.passageCount != expectedEntries || pack.info.references != 'lexicon') {
    throw FormatException(
      'Incomplete conversion for $id: ${pack.passageCount} != $expectedEntries',
    );
  }
  if (listsPlaces(pack)) {
    throw StateError('$id must not trigger biblical UBS listsPlaces');
  }

  var multiSense = 0;
  var totalSenses = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    final senses = extractArticleSenses(pack, p);
    totalSenses += senses.length;
    if (senses.length >= 2) multiSense++;
  }
  final lemmaSmoke = searchLexiconLemmas(pack, smokeLemma, limit: 10);
  if (lemmaSmoke.total == 0) {
    throw StateError('Smoke lemma search "$smokeLemma" returned 0 hits in $id');
  }
  final senseSmoke = searchLexiconSenses(pack, smokeSense, limit: 10);
  if (senseSmoke.total == 0) {
    throw StateError('Smoke sense search "$smokeSense" returned 0 hits in $id');
  }

  final gzBytes = gzip.encode(rawPack);
  final outFile = File('${outDir.path}/$id.folio.gz')..writeAsBytesSync(gzBytes);
  final gzSha = sha256.convert(gzBytes).toString();
  stdout.writeln(
    '$id: ${pack.passageCount} articles, $totalSenses senses ($multiSense multi-sense), '
    'lemma("$smokeLemma")=${lemmaSmoke.total}, sense("$smokeSense")=${senseSmoke.total}, '
    '${gzBytes.length} B gz, sha256=$gzSha',
  );
  return {
    'id': id,
    'tier': expectedTier.name,
    'articles': pack.passageCount,
    'total_senses': totalSenses,
    'multi_sense_articles': multiSense,
    'smoke_lemma': smokeLemma,
    'smoke_lemma_hits': lemmaSmoke.total,
    'smoke_sense': smokeSense,
    'smoke_sense_hits': senseSmoke.total,
    'tei_sha256': xmlSha,
    'gz_bytes': gzBytes.length,
    'gz_sha256': gzSha,
    'file': outFile.path,
  };
}
