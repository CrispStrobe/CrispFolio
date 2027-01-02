/// Build and verify CrispFolio `.folio.gz` packs for multi-script column-OCR Batch 3 Tier A lexica:
/// - `zenker-1866-ocr`   (Tier A, PDM 1.0, Ottoman/Persian/Arabic -> German & French, complete 2 vols.)
/// - `vullers-1855-ocr`  (Tier A, PDM 1.0 + US PD, Persian -> Latin, Vol. I آ–د + 1867 Verbal Roots Suppl.)
///
/// Every built pack is reopened and smoke-checked with [searchLexiconLemmas],
/// [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/multiscript_ocr_batch3_pack.dart <work-dir> <out-packs-dir>`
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
      id: 'zenker-1866-ocr',
      kind: 'zenker-1866',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 5000,
      title:
          'Zenker Türkisch–Arabisch–Persisches Handwörterbuch · 1866–1876 (column OCR, needs review)',
      author: 'Julius Theodor Zenker',
      editionLabel:
          'Leipzig: Wilhelm Engelmann, 1866–1876 (Vols. I–II, ota/fa/ar→de/fr) · IA PDM 1.0 fas+deu+fra column OCR',
      language: 'fa',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Julius Theodor Zenker, Türkisch-arabisch-persisches Handwörterbuch / Dictionnaire '
          'turc-arabe-persan (Leipzig: Wilhelm Engelmann, 1866–1876, Vols. I–II). Internet '
          'Archive items bub_gb_6wxFAAAAYAAJ (Vol. I) and bub_gb_lw1FAAAAYAAJ (Vol. II), both '
          'Public Domain Mark 1.0. 3-column Tesseract fas+deu+fra OCR candidate TEI extraction by '
          'CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/bub_gb_6wxFAAAAYAAJ',
      notes: const [
        'Tier A PDM 1.0 complete 2-volume Ottoman Turkish / Arabic / Persian -> German & French dictionary recovered via sharded 3-column Tesseract fas+deu+fra OCR.',
        'Every entry is marked needs_review and retains exact volume, PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/zenker-1866-ocr/.',
      ],
      smokeLemma: 'سا*',
      smokeSense: 'Becher',
    ),
    _buildTeiPack(
      id: 'vullers-1855-ocr',
      kind: 'vullers-1855',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 5000,
      title:
          'Vullers Lexicon Persico–Latinum · Vol. I (آ–د) & 1867 Verbal Roots Supplement (column OCR, needs review)',
      author: 'Johann August Vullers',
      editionLabel:
          'Bonn: Adolph Marcus, 1855 & 1867 (Vol. I آ–د + Verborum radices, fa→la) · IA PDM 1.0 / PD fas+lat column OCR',
      language: 'fa',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Johann August Vullers, Lexicon Persico-Latinum Etymologicum, Vol. I (Bonn: Adolph '
          'Marcus, 1855; IA bub_gb_jJQA79bq2EEC, Public Domain Mark 1.0) and Supplementum: '
          'Verborum linguae persicae radices (Bonn 1867; IA verborumlinguaep00vull, Library of '
          'Congress: unaware of copyright restrictions). 2-column Tesseract fas+lat OCR candidate '
          'TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/bub_gb_jJQA79bq2EEC',
      notes: const [
        'Tier A Public Domain Persian -> Latin etymological lexicon covering Vol. I (آ–د, 1855) plus the complete 1867 Verbal Roots Supplement (Verborum linguae persicae radices), recovered via sharded 2-column Tesseract fas+lat OCR.',
        'Vol. II (ذ–ي, 1864) is tracked separately via BSB MDZ NoC-NC 1.0 (Tier B). Every entry is marked needs_review and retains exact volume, PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/vullers-1855-ocr/.',
      ],
      smokeLemma: 'آتش*',
      smokeSense: 'vinum',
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
