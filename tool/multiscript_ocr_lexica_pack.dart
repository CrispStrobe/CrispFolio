/// Build and verify CrispFolio `.folio.gz` packs for multi-script column-OCR Tier A lexica:
/// - `sen-1841-ocr`       (Tier A, PDM 1.0, Persian script -> English)
/// - `barb-1886-ocr`      (Tier A, PDM 1.0, romanized Persian -> German)
/// - `wahrmund-1870-ocr`  (Tier A, PDM 1.0, German -> Arabic script)
///
/// Every built pack is reopened and smoke-checked with [searchLexiconLemmas],
/// [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/multiscript_ocr_lexica_pack.dart <work-dir> <out-packs-dir>`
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
      id: 'sen-1841-ocr',
      kind: 'sen-1841',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 2000,
      title: 'Ramdhun Sen Persian–English Dictionary · 1841 (column OCR, needs review)',
      author: 'Ramdhun Sen',
      editionLabel: 'Calcutta: Baptist Mission Press, 1841 · IA PDM 1.0 fas+eng column OCR',
      language: 'fa',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Ramdhun Sen, A Dictionary in Persian and English (Calcutta: Baptist Mission Press, '
          '2nd ed. 1841). Internet Archive item bub_gb_3T1bAAAAQAAJ (Public Domain Mark 1.0). '
          '2-column Tesseract fas+eng OCR candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/bub_gb_3T1bAAAAQAAJ',
      notes: const [
        'Tier A PDM 1.0 full-volume Persian-script -> English dictionary recovered via 2-column Tesseract fas+eng OCR (independent of IA DjVu which dropped Persian script).',
        'Every entry is marked needs_review and retains its exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/sen-1841-ocr/.',
      ],
      smokeLemma: 'جان*',
      smokeSense: 'soul',
    ),
    _buildTeiPack(
      id: 'barb-1886-ocr',
      kind: 'barb-1886',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 400,
      title: 'Barb Persisch–Deutsches Glossar · 1886 (column OCR, needs review)',
      author: 'Heinrich Alfred Barb',
      editionLabel: 'Vienna 1886 · IA PDM 1.0 deu+frk column OCR',
      language: 'fa',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Heinrich Alfred Barb, Persisch-deutsches Glossar zum Transcriptions-Lesebuch der '
          'persischen Sprache (Vienna 1886). Internet Archive item bub_gb_2PlBAAAAYAAJ '
          '(Public Domain Mark 1.0). 2-column Tesseract deu+frk OCR candidate TEI extraction by '
          'CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/bub_gb_2PlBAAAAYAAJ',
      notes: const [
        'Tier A PDM 1.0 romanized Persian -> German glossary recovered via 2-column Tesseract deu+frk OCR.',
        'Every entry is marked needs_review and retains its exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/barb-1886-ocr/.',
      ],
      smokeLemma: 'g*',
      smokeSense: 'Zeit',
    ),
    _buildTeiPack(
      id: 'wahrmund-1870-ocr',
      kind: 'wahrmund-1870',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 1500,
      title: 'Wahrmund Deutsch–Neuarabisches Handwörterbuch · 1870 (column OCR, needs review)',
      author: 'Adolf Wahrmund',
      editionLabel: 'Giessen: J. Ricker, 1870 (Vol. II, de→ar) · IA PDM 1.0 frk+deu+ara column OCR',
      language: 'de',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Adolf Wahrmund, Handwörterbuch der deutschen und neu-arabischen Sprache, Band II: '
          'Deutsch-neuarabischer Theil (Giessen: J. Ricker, 1870). Internet Archive item '
          'bub_gb_-xJRAAAAcAAJ (Public Domain Mark 1.0). 2-column Tesseract frk+deu+ara OCR '
          'candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/bub_gb_-xJRAAAAcAAJ',
      notes: const [
        'Tier A PDM 1.0 German -> Arabic dictionary recovered via 2-column Tesseract frk+deu+ara OCR with explicit part-of-speech tags and Arabic equivalents.',
        'Every entry is marked needs_review and retains its exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/wahrmund-1870-ocr/.',
      ],
      smokeLemma: 'A*',
      smokeSense: 'من',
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

  final gzBytes = GZipCodec(level: 9).encode(rawPack);
  final outFile = File('${outDir.path}/$id.folio.gz')..writeAsBytesSync(gzBytes);
  final gzSha = sha256.convert(gzBytes).toString();
  stdout.writeln(
    '$id | ${pack.passageCount} articles | $totalSenses senses ($multiSense multi-sense) | '
    'lemma("$smokeLemma")=${lemmaSmoke.total} | sense("$smokeSense")=${senseSmoke.total} | '
    '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=$gzSha',
  );
  return {
    'id': id,
    'tier': expectedTier == CorpusTier.a ? 'a' : 'b',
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
