/// Build and verify CrispFolio `.folio.gz` packs for the four classical lexica:
/// - `forcellini-devit-ocr` (Tier A, PDM 1.0, 5 vols. A–Z)
/// - `steingass-1892-ocr`   (Tier A, CC0 1.0, romanized Persian–English)
/// - `payne-smith-1903-ocr` (Tier A, Public Domain, Syriac–English)
/// - `sedra-syriac`         (Tier B, CC BY-NC 4.0, Beth Mardutho Sedra V)
///
/// Every built pack is reopened and smoke-checked with [searchLexiconLemmas]
/// and [extractArticleSenses] to verify live lemma lookup and sense distinction.
///
/// Usage:
///   `dart run tool/classical_lexica_pack.dart <work-dir> <out-packs-dir>`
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

  final summaries = <Map<String, Object?>>[];

  summaries.add(
    _buildTeiPack(
      id: 'forcellini-devit-ocr',
      kind: 'forcellini',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      title: 'Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, needs review)',
      author: 'Egidio Forcellini; Vincenzo De-Vit',
      editionLabel: 'Prato 1864–1875 (5 vols., A–Z) · IA PDM 1.0 OCR',
      language: 'la',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'Egidio Forcellini, Totius Latinitatis Lexicon, ed. Vincenzo De-Vit (Prato 1864–1875, '
          'Vols. I, II, III, IVa, IVb). Internet Archive items forcellini2, forcellini3, '
          'forcellini4, 5forcellini, forcellini6 (Public Domain Mark 1.0). Heuristic OCR '
          'candidate TEI extraction by CrispFolio, marked needs_review.',
      source: 'https://archive.org/details/forcellini2',
      notes: const [
        'Tier A public-domain 5-volume De-Vit edition (A–Z), sourced exclusively from PDM 1.0 Internet Archive scans.',
        'Heuristic candidate extraction from unproofread IA DjVu OCR; every entry is marked needs_review and retains its volume tag and OCR line number.',
      ],
      smokeQuery: 'ratio*',
    ),
  );

  summaries.add(
    _buildTeiPack(
      id: 'steingass-1892-ocr',
      kind: 'steingass-fa',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      title: 'Steingass Persian–English Dictionary · 1892 (romanized OCR, needs review)',
      author: 'Francis Joseph Steingass',
      editionLabel: 'London 1892 (1977 facsimile) · IA CC0 1.0 romanized OCR',
      language: 'fa',
      licence: Licence.parse('CC0-1.0'),
      attribution:
          'Francis Joseph Steingass, A Comprehensive Persian-English Dictionary (London 1892; '
          'unmodified photomechanical facsimile). Internet Archive item '
          'EkdF_persian-english-dictionary-f.-steingass (CC0 1.0 Universal), independent of '
          'DSAL (CC BY-NC-ND). Romanized headword candidate TEI extraction by CrispFolio, '
          'marked needs_review.',
      source: 'https://archive.org/details/EkdF_persian-english-dictionary-f.-steingass',
      notes: const [
        'Tier A CC0 1.0 scan witness, independent of the excluded DSAL CC BY-NC-ND 2.0 digital edition.',
        'Romanized headword candidate extraction from IA DjVu OCR with semicolon-segmented senses and language origin tags; Persian-script headwords require column OCR. Every entry is marked needs_review.',
      ],
      smokeQuery: 'ab*',
    ),
  );

  summaries.add(
    _buildTeiPack(
      id: 'payne-smith-1903-ocr',
      kind: 'payne-smith',
      workDir: workDir,
      outDir: outDir,
      expectedTier: CorpusTier.a,
      title: 'Payne Smith Compendious Syriac Dictionary · 1903 (OCR, needs review)',
      author: 'Jessie Payne Smith (Mrs. Margoliouth); Robert Payne Smith',
      editionLabel: 'Oxford: Clarendon Press, 1903 · IA Public Domain OCR',
      language: 'syc',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'J. Payne Smith (Mrs. Margoliouth), A Compendious Syriac Dictionary founded upon the '
          'Thesaurus Syriacus of R. Payne Smith (Oxford: Clarendon Press, 1903). Internet '
          'Archive item ACompendiousSyriacDictionary (Public Domain), independent of ND uploads. '
          'Heuristic Unicode Syriac+English OCR candidate extraction by CrispFolio, marked '
          'needs_review.',
      source: 'https://archive.org/details/ACompendiousSyriacDictionary',
      notes: const [
        'Tier A public-domain scan witness (ACompendiousSyriacDictionary), independent of excluded CC BY-NC-ND uploads.',
        'Preserves consonantal lemma and vocalized Syriac headword with verbal stem sense divisions (Peal/Pael/Aphel). Every entry is marked needs_review.',
      ],
      smokeQuery: 'ܡܠܟ*',
    ),
  );

  summaries.add(_buildSedraPack(workDir: workDir, outDir: outDir));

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
  required String smokeQuery,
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
  final smoke = searchLexiconLemmas(pack, smokeQuery, limit: 10);
  if (smoke.total == 0) {
    throw StateError('Smoke lemma search "$smokeQuery" returned 0 hits in $id');
  }

  final gzBytes = GZipCodec(level: 9).encode(rawPack);
  final outFile = File('${outDir.path}/$id.folio.gz')..writeAsBytesSync(gzBytes);
  final gzSha = sha256.convert(gzBytes).toString();
  stdout.writeln(
    '$id | ${pack.passageCount} articles | $totalSenses senses ($multiSense multi-sense) | '
    'smoke("$smokeQuery")=${smoke.total} hits | '
    '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=$gzSha',
  );
  return {
    'id': id,
    'tier': expectedTier == CorpusTier.a ? 'a' : 'b',
    'articles': pack.passageCount,
    'total_senses': totalSenses,
    'multi_sense_articles': multiSense,
    'smoke_query': smokeQuery,
    'smoke_hits': smoke.total,
    'tei_bytes': xmlBytes.length,
    'tei_sha256': xmlSha,
    'raw_bytes': rawPack.length,
    'gz_path': outFile.path,
    'gz_bytes': gzBytes.length,
    'gz_sha256': gzSha,
  };
}

Map<String, Object?> _buildSedraPack({required Directory workDir, required Directory outDir}) {
  final sedraDir = Directory('${workDir.path}/sedra');
  String readGz(String name) {
    final gz = File('${sedraDir.path}/$name.jsonl.gz').readAsBytesSync();
    return utf8.decode(gzip.decode(gz));
  }

  final info = PackInfo(
    id: 'sedra-syriac',
    title: 'Sedra V Syriac Lexicon',
    author: 'George A. Kiraz & Beth Mardutho',
    edition: 'Beth Mardutho Sedra v5.0 · 33,445 Syriac lexemes with glosses, roots & etymologies',
    language: 'syc',
    licence: Licence.parse('CC-BY-NC-4.0'),
    attribution:
        'Beth Mardutho: The Syriac Institute, SEDRA (Syriac Electronic Data Research Archive) '
        'v5.0 (https://sedra.bethmardutho.org/releases/v5.0/), citing Payne Smith (1879), '
        'Margoliouth (1927), and Brockelmann (1928). Licensed under CC BY-NC 4.0 '
        '(non-commercial Tier B opt-in only).',
    source: 'https://sedra.bethmardutho.org/releases/v5.0/',
    revision: 'v5.0',
    references: 'lexicon',
  );
  if (info.licence.corpusTier != CorpusTier.b || info.licence.availableInCorpus(forStore: true)) {
    throw StateError('sedra-syriac must be strictly Tier B non-store');
  }

  final imported = importSedraV(
    lexemesJsonl: readGz('lexemes'),
    glossesJsonl: readGz('glosses'),
    rootsJsonl: readGz('roots'),
    sourcesJsonl: readGz('sources'),
    categoryTypesJsonl: readGz('category_types'),
    languagesJsonl: readGz('languages'),
    etymologiesJsonl: readGz('etymologies'),
    info: info,
  );
  final rawPack = imported.pack.build();
  final pack = Pack.open(rawPack);
  if (pack.passageCount != 33445) {
    throw FormatException('Unexpected Sedra V article count: ${pack.passageCount}');
  }
  if (listsPlaces(pack)) {
    throw StateError('sedra-syriac must not trigger biblical UBS listsPlaces');
  }

  var multiSense = 0;
  var totalSenses = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    final senses = extractArticleSenses(pack, p);
    totalSenses += senses.length;
    if (senses.length >= 2) multiSense++;
  }
  final smoke = searchLexiconLemmas(pack, 'ܡܠܟ*', limit: 10);
  if (smoke.total == 0) {
    throw StateError('Smoke lemma search "ܡܠܟ*" returned 0 hits in sedra-syriac');
  }

  final gzBytes = GZipCodec(level: 9).encode(rawPack);
  final outFile = File('${outDir.path}/sedra-syriac.folio.gz')..writeAsBytesSync(gzBytes);
  final gzSha = sha256.convert(gzBytes).toString();
  stdout.writeln(
    'sedra-syriac | ${pack.passageCount} articles | $totalSenses senses ($multiSense multi-sense) | '
    'smoke("ܡܠܟ*")=${smoke.total} hits | '
    '${(gzBytes.length / 1e6).toStringAsFixed(2)} MB gz | sha256=$gzSha',
  );
  return {
    'id': 'sedra-syriac',
    'tier': 'b',
    'articles': pack.passageCount,
    'total_senses': totalSenses,
    'multi_sense_articles': multiSense,
    'smoke_query': 'ܡܠܟ*',
    'smoke_hits': smoke.total,
    'raw_bytes': rawPack.length,
    'gz_path': outFile.path,
    'gz_bytes': gzBytes.length,
    'gz_sha256': gzSha,
  };
}
