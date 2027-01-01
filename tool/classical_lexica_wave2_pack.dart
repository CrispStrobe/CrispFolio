/// Build and verify CrispFolio `.folio.gz` packs for Wave 2 Tier A classical lexica:
/// - `smith-hall-1871-ocr`  (Tier A, NOT_IN_COPYRIGHT, English–Latin)
/// - `steingass-1884-ocr`   (Tier A, PDM 1.0, Arabic–English)
/// - `kazimirski-1860-ocr`  (Tier A, NOT_IN_COPYRIGHT, Arabic–French, 2 vols.)
///
/// Every built pack is reopened and smoke-checked with [searchLexiconLemmas],
/// [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/classical_lexica_wave2_pack.dart <work-dir> <out-packs-dir>`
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
      id: 'smith-hall-1871-ocr',
      kind: 'smith-hall',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      title: 'Smith & Hall English–Latin Dictionary · 1871 (OCR, needs review)',
      author: 'William Smith; Theophilus D. Hall',
      editionLabel: 'New York: Harper & Brothers, 1871 · IA Public Domain OCR',
      language: 'en',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'William Smith & Theophilus D. Hall, A Copious and Critical English-Latin Dictionary '
          '(New York: Harper & Brothers, 1871). Internet Archive item copiouscriticale00smit '
          '(NOT_IN_COPYRIGHT). Heuristic OCR candidate TEI extraction by CrispFolio, marked '
          'needs_review.',
      source: 'https://archive.org/details/copiouscriticale00smit',
      notes: const [
        'Tier A public-domain English–Latin lexicon (1,044 pp., IA NOT_IN_COPYRIGHT), complementing Latin→English Lewis & Short and Forcellini.',
        'Heuristic candidate extraction from unproofread IA DjVu OCR with Roman/numbered sense segmentation; every entry is marked needs_review.',
      ],
      smokeLemma: 'music*',
      smokeSense: 'administratio',
    ),
    _buildTeiPack(
      id: 'steingass-1884-ocr',
      kind: 'steingass-ar',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      title: 'Steingass Student’s Arabic–English Dictionary · 1884 (OCR, needs review)',
      author: 'Francis Joseph Steingass',
      editionLabel: 'London: W. H. Allen, 1884 · IA PDM 1.0 OCR',
      language: 'ar',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Francis Joseph Steingass, The Student’s Arabic-English Dictionary '
          '(London: W. H. Allen, 1884). Internet Archive item '
          'steingass-the-students-arabic-english-dictionary (Public Domain Mark 1.0). '
          'Heuristic Arabic+English OCR candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/steingass-the-students-arabic-english-dictionary',
      notes: const [
        'Tier A PDM 1.0 scan witness preserving Arabic-script headwords alongside transliterations, verbal stems (II–X), and English glosses.',
        'Heuristic candidate extraction from unproofread IA DjVu OCR; every entry is marked needs_review and retains its OCR line number.',
      ],
      smokeLemma: 'فكر*',
      smokeSense: 'garden',
    ),
    _buildTeiPack(
      id: 'kazimirski-1860-ocr',
      kind: 'kazimirski',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      title: 'Kazimirski Dictionnaire arabe–français · 1860 (2 vols., OCR, needs review)',
      author: 'Albert de Biberstein-Kazimirski',
      editionLabel: 'Paris: Maisonneuve, 1860 (2 vols.) · IA Public Domain OCR',
      language: 'ar',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Albert de Biberstein-Kazimirski, Dictionnaire arabe-français '
          '(Paris: Maisonneuve, 1860, Vols. I–II). Internet Archive items '
          'dictionnairearab01bibeuoft and dictionnairearab02bibeuoft (NOT_IN_COPYRIGHT). '
          'Heuristic Arabic+French OCR candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/dictionnairearab01bibeuoft',
      notes: const [
        'Tier A complete 2-volume public-domain Arabic–French lexicon (IA NOT_IN_COPYRIGHT), independent of BnF Gallica commercial terms and BSB MDZ NoC-NC.',
        'Extracts only paragraphs with verified Arabic-script headwords from IA DjVu OCR, with numbered French senses and verb forms; paragraphs missing Arabic script await dedicated column OCR. Every entry is marked needs_review.',
      ],
      smokeLemma: 'قابل*',
      smokeSense: 'futur',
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
