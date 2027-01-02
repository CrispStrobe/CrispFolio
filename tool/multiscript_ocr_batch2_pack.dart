/// Build and verify CrispFolio `.folio.gz` packs for multi-script column-OCR Batch 2 Tier A lexica:
/// - `freytag-1837-ocr`         (Tier A, PDM 1.0, Arabic -> Latin, complete 1837 1-vol.)
/// - `wahrmund-1887-ar-de-ocr`  (Tier A, NOT_IN_COPYRIGHT, Arabic -> German, Vol. I Part 1 أ–ش)
///
/// Every built pack is reopened and smoke-checked with [searchLexiconLemmas],
/// [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/multiscript_ocr_batch2_pack.dart <work-dir> <out-packs-dir>`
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
      id: 'freytag-1837-ocr',
      kind: 'freytag-1837',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 3000,
      title: 'Freytag Lexicon Arabico–Latinum · 1837 (column OCR, needs review)',
      author: 'Georg Wilhelm Freytag',
      editionLabel: 'Halle: Schwetschke, 1837 (1-vol. abridgment) · IA PDM 1.0 ara+lat column OCR',
      language: 'ar',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Georg Wilhelm Freytag, Lexicon Arabico-Latinum ex opere suo maiore in usum tironum '
          'excerptum (Halle: C. A. Schwetschke, 1837). Internet Archive item bub_gb_4QRaHXuTzAUC '
          '(Public Domain Mark 1.0). 2-column Tesseract ara+lat OCR candidate TEI extraction by '
          'CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/bub_gb_4QRaHXuTzAUC',
      notes: const [
        'Tier A PDM 1.0 complete 1-volume Arabic -> Latin lexicon recovered via sharded 2-column Tesseract ara+lat OCR (independent of IA DjVu which dropped Arabic roots).',
        'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/freytag-1837-ocr/.',
      ],
      smokeLemma: 'حش*',
      smokeSense: 'Deus',
    ),
    _buildTeiPack(
      id: 'wahrmund-1887-ar-de-ocr',
      kind: 'wahrmund-1887-ar',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 4000,
      title:
          'Wahrmund Neu-Arabisch–Deutsches Handwörterbuch · Part 1 أ–ش, 1887 (column OCR, needs review)',
      author: 'Adolf Wahrmund',
      editionLabel:
          'Giessen: J. Ricker, 1887 (Part 1: أ–ش) · IA Public Domain ara+frk+deu column OCR',
      language: 'ar',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Adolf Wahrmund, Handwörterbuch der neu-arabischen und deutschen Sprache, Erste '
          'Abtheilung: أ–ش (2nd ed., Giessen: J. Ricker, 1887). Internet Archive item '
          'handwrterbuchde00wahrgoog (NOT_IN_COPYRIGHT). 2-column Tesseract ara+frk+deu OCR '
          'candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/handwrterbuchde00wahrgoog',
      notes: const [
        'Tier A NOT_IN_COPYRIGHT Arabic -> German lexicon, Erste Abtheilung (أ–ش only; Part 2 ص–ي awaits a rights-cleared institutional scan), recovered via sharded 2-column Tesseract ara+frk+deu OCR.',
        'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/wahrmund-1887-ar-de-ocr/.',
      ],
      smokeLemma: 'أفض*',
      smokeSense: 'Hand',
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
