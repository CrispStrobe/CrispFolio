/// Build and verify CrispFolio `.folio.gz` packs for multi-script column-OCR Batch 7 Tier A lexica:
/// - `steingass-1892-fa-ocr`   (Tier A, CC0-1.0, Persian-script -> English, 1,556 pp.)
/// - `steingass-1882-en-ar-ocr` (Tier A, NOT_IN_COPYRIGHT, English -> Arabic, 484 pp.)
///
/// Smoke-checks [searchLexiconLemmas], [searchLexiconSenses], and [extractArticleSenses].
///
/// Usage:
///   `dart run tool/multiscript_ocr_batch7_pack.dart <work-dir> <out-packs-dir>`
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
      id: 'steingass-1892-fa-ocr',
      kind: 'steingass-1892-fa',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 15000,
      title:
          'Steingass Comprehensive Persian–English Dictionary · 1892 (Persian-script column OCR, needs review)',
      author: 'Francis Joseph Steingass',
      editionLabel:
          'London: W. H. Allen / Routledge, 1892 (1,556 pp., fa→en) · IA CC0 1.0 fas+eng column OCR',
      language: 'fa',
      licence: Licence.parse('CC0-1.0'),
      attribution:
          'Francis Joseph Steingass, A Comprehensive Persian-English Dictionary (London: '
          'W. H. Allen / Routledge, 1892; 1,556 pp.). Internet Archive item '
          'EkdF_persian-english-dictionary-f.-steingass (CC0 1.0). 2-column Tesseract fas+eng OCR '
          'candidate TEI extraction by CrispFolio recovering Persian-script headwords alongside '
          'romanized variants, marked needs_review.',
      source: 'https://archive.org/details/EkdF_persian-english-dictionary-f.-steingass',
      notes: const [
        'Tier A CC0 1.0 Persian-script column-OCR upgrade of Steingass 1892 (1,556 pp., independent of CC BY-NC-ND DSAL), recovering searchable Persian-script headwords alongside romanized transliteration variants.',
        'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/steingass-1892-fa-ocr/.',
      ],
      smokeLemma: 'اک*',
      smokeSense: 'king',
    ),
    _buildTeiPack(
      id: 'steingass-1882-en-ar-ocr',
      kind: 'steingass-1882-en-ar',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      minArticles: 5000,
      title: 'Steingass English–Arabic Dictionary · 1882 (column OCR, needs review)',
      author: 'Francis Joseph Steingass',
      editionLabel:
          'London: W. H. Allen, 1882 (484 pp., en→ar) · IA Public Domain eng+ara column OCR',
      language: 'en',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Francis Joseph Steingass, English-Arabic Dictionary for the Use of Both Travellers '
          'and Students (London: W. H. Allen, 1882; 484 pp.). Internet Archive item '
          'englisharabicdi00steigoog (NOT_IN_COPYRIGHT). 2-column Tesseract eng+ara OCR candidate '
          'TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/englisharabicdi00steigoog',
      notes: const [
        'Tier A Public Domain complete A–Z English -> Arabic historical dictionary (484 pp.) with Arabic script, transliteration, imperfect stems, POS markers, and parenthesized sense distinctions.',
        'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL and TEI XML are mirrored under lexicons/a/steingass-1882-en-ar-ocr/.',
      ],
      smokeLemma: 'absorb*',
      smokeSense: 'شرب',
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
