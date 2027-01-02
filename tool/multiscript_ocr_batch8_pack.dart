/// Build and verify CrispFolio `.folio.gz` packs for Column-OCR Batch 8 Tier A French-target lexica:
/// - `alexandre-1861-ocr`  (Tier A, PDM 1.0, Ancient Greek -> French, 1,662 pp., 3-col grc+fra OCR)
/// - `quicherat-1892-ocr`  (Tier A, PDM 1.0, Latin -> French, 1,562 pp., IA DjVu OCR)
///
/// Smoke-checks [searchLexiconLemmas], [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/multiscript_ocr_batch8_pack.dart <work-dir> <out-packs-dir>`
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
      id: 'alexandre-1861-ocr',
      kind: 'alexandre-1861',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 15000,
      title: 'Alexandre Dictionnaire grec–français · 1861 (3-column OCR, needs review)',
      author: 'Charles Alexandre',
      editionLabel:
          'Paris: L. Hachette, 1861 (11th ed., 1,662 pp., grc→fr) · IA PDM 1.0 grc+fra 3-column OCR',
      language: 'grc',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Charles Alexandre, Dictionnaire grec-français (11th ed., Paris: L. Hachette, 1861; '
          '1,662 pp.). Internet Archive item '
          'alexandre-dictionnaire-grec-francais-1861-11th-edition-ucla (Public Domain Mark 1.0). '
          '3-column Tesseract grc+fra OCR candidate TEI extraction by CrispFolio, marked needs_review.',
      source:
          'https://archive.org/details/alexandre-dictionnaire-grec-francais-1861-11th-edition-ucla',
      notes: const [
        'Tier A PDM 1.0 comprehensive Ancient Greek -> French historical lexicon (11th ed. 1861, 1,662 pp.) recovered via sharded 3-column Tesseract grc+fra OCR.',
        'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/alexandre-1861-ocr/.',
      ],
      smokeLemma: 'ἀνα*',
      smokeSense: 'empire',
    ),
    _buildTeiPack(
      id: 'quicherat-1892-ocr',
      kind: 'quicherat-1892',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 20000,
      title: 'Quicherat & Daveluy Dictionnaire Latin–Français · 1892 (OCR, needs review)',
      author: 'Louis Quicherat & Adolphe Daveluy',
      editionLabel: 'Paris: Hachette, 1892 (1,562 pp., la→fr) · IA PDM 1.0 OCR',
      language: 'la',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Louis Quicherat & Adolphe Daveluy, Dictionnaire Latin-Français (nouvelle éd., '
          'Paris: Hachette, 1892; 1,562 pp.). Internet Archive item '
          'quicherat-daveluy-dictionnaire-latin-francais-1892 (Public Domain Mark 1.0). '
          'Heuristic Latin-French candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/quicherat-daveluy-dictionnaire-latin-francais-1892',
      notes: const [
        'Tier A PDM 1.0 comprehensive Latin -> French historical dictionary (1892, 1,562 pp.), independent of CC BY-NC-ND Gaffiot 2016.',
        'Every entry is marked needs_review with normalized Latin lookup lemmas alongside printed quantity-marked forms and segmented French senses; raw OCR text, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/quicherat-1892-ocr/.',
      ],
      smokeLemma: 'aestim*',
      smokeSense: 'chaleur',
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
