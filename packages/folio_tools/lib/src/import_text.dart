import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'library.dart';

/// Formats a user can import, with their names.
const importFormats = {
  'docx': 'Word document',
  'epub': 'EPUB',
  'html': 'Web page (HTML)',
  'markdown': 'Markdown',
  'table': 'Table (CSV, TSV) or JSON lines',
  'collation': 'Collation of witnesses (table, CollateX)',
  'tmx': 'Translation memory (TMX)',
  'tei': 'TEI XML, also dictionaries',
  'alto': 'ALTO XML (OCR/HTR)',
  'page': 'PAGE XML (HTR)',
  'witness-ocr': 'Witness OCR job result',
  'lector': 'Lector Markdown (OCR/HTR)',
  'stardict': 'Dictionary (StarDict)',
  'dictan': 'Dictionary (Dictan .fdb)',
  'dictunifier': 'Dictionary (DictUnifier Body.data)',
  'sword': 'SWORD module',
  'tustep': 'TUSTEP',
  'qac': 'Quranic Arabic Corpus (morphology 0.4)',
  'eqtb': 'Enhanced Quranic Treebank (EQTB CoNLL-X)',
  'shamela': 'Shamela classical library book (JSON export)',
  'tuk-tei': 'Corpus Coranicum TUK intertext (TEI-XML)',
  'syriaca-tei': 'Syriaca.org / Digital Syriac Corpus (TEI-XML)',
  'tanzil-xml': 'Tanzil Quran XML',
  'tanzil-txt': 'Tanzil Quran text (sura|ayah|text)',
  'qul-json': 'QUL Quran JSON (verse or word-by-word)',
  'alquran-cloud': 'AlQuran Cloud JSON',
  'quran-csv': 'Quran dataset (CSV/TSV)',
  'tafsir': 'Tafsir (JSON)',
  'usfm': 'USFM (Bible)',
  'openiti': 'OpenITI mARkdown',
  'conllu': 'Universal Dependencies (CoNLL-U)',
  'tf': 'Text-Fabric corpus (.tf directory or ZIP)',
  'text': 'Plain text',
};

/// Imports a ZIP archive containing Text-Fabric `.tf` feature files.
ImportResult importTextFabricZip(List<int> zipBytes, PackInfo info) {
  final archive = ZipDecoder().decodeBytes(zipBytes);
  final files = <String, String>{};
  for (final entry in archive) {
    if (!entry.isFile || !entry.name.endsWith('.tf')) continue;
    final base = entry.name.split('/').last;
    if (base.isEmpty || base.startsWith('.')) continue;
    files[base] = utf8.decode(entry.content as List<int>);
  }
  if (!files.containsKey('otype.tf') || !files.containsKey('oslots.tf')) {
    throw UserError('Text-Fabric archive must contain otype.tf and oslots.tf');
  }
  final result = importTextFabric(files, info);
  if (result.pack.tokenCount == 0) throw UserError('No slots found in Text-Fabric archive');
  return result;
}

/// Imports a ZIP archive of external Text-Fabric `.tf` module files (`mod=` parity)
/// as a stand-off [GraphOverlay] (`.folio-layer`) anchored to [basePack].
({Uint8List bytes, GraphOverlay overlay, List<String> warnings}) importTextFabricOverlayZip(
  List<int> zipBytes, {
  required Pack basePack,
  required PackInfo overlayInfo,
  String? baseSha256,
}) {
  final archive = ZipDecoder().decodeBytes(zipBytes);
  final files = <String, String>{};
  for (final entry in archive) {
    if (!entry.isFile || !entry.name.endsWith('.tf')) continue;
    final base = entry.name.split('/').last;
    if (base.isEmpty || base.startsWith('.')) continue;
    files[base] = utf8.decode(entry.content as List<int>);
  }
  if (files.isEmpty) {
    throw UserError('Text-Fabric overlay archive contains no .tf files');
  }
  return importTextFabricOverlay(
    files,
    basePack: basePack,
    overlayInfo: overlayInfo,
    baseSha256: baseSha256,
  );
}

/// The content of a user's file as text. TUSTEP's own files become the exchange
/// format, and spreadsheets a table with tabs; gzip-compressed `.gz` text files
/// are decompressed automatically; everything else must be UTF-8.
String readText(String name, List<int> bytes) {
  if (bytes.length >= 2 &&
      bytes[0] == 0x1f &&
      bytes[1] == 0x8b &&
      name.toLowerCase().endsWith('.gz')) {
    try {
      bytes = GZipDecoder().decodeBytes(bytes);
    } on Exception {
      throw UserError('$name is not a valid gzip archive.');
    }
  }
  if (isTustepFile(bytes)) return tustepExchange(Uint8List.fromList(bytes));
  if (isSpreadsheetFile(bytes)) return spreadsheetText(bytes);
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw UserError('$name is not UTF-8. Save or export it as UTF-8.');
  }
}

/// Whether [bytes] are a file from Excel or LibreOffice with tables.
bool isSpreadsheetFile(List<int> bytes) {
  if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) return false;
  try {
    return isSpreadsheet(ZipDecoder().decodeBytes(bytes));
  } on Exception {
    return false;
  }
}

/// Imports a user's own text. [entities] is a table of character entities,
/// [codes] a table of further TUSTEP codes, [footnotes] the file with the notes
/// of a TUSTEP text, all as file contents. [base] is the witness whose words the text of a collation has.
ImportResult importText(
  String format,
  String source,
  PackInfo info, {
  String? entities,
  String? codes,
  String? footnotes,
  String? base,
  bool preserveGraph = false,
}) {
  final characters = entities == null
      ? const <String, String>{}
      : parseEntities(entities, hexWithoutX: true);
  final result = switch (format) {
    'tei' when isTeiDictionary(source) => importTeiDictionary(source, info),
    'tei' =>
      preserveGraph
          ? importTeiWithGraph(source, info, entities: characters)
          : importTei(source, info, entities: characters),
    'alto' => () {
      final r = importAlto(source, info);
      if (preserveGraph) attachGraphFromPackBuilder(r.pack, sourceFormat: 'alto');
      return r;
    }(),
    'page' => () {
      final r = importPageXml(source, info);
      if (preserveGraph) attachGraphFromPackBuilder(r.pack, sourceFormat: 'page');
      return r;
    }(),
    'lector' => importLector(source, info),
    'tustep' => importTustep(
      source,
      info,
      entities: characters,
      codes: codes == null ? null : TustepCodes.parse(codes),
      footnotes: footnotes,
    ),
    'qac' => importQuranMorphology(source, info),
    'eqtb' => importEqtbConllx(source, info),
    'shamela' => importShamelaJson(source, info),
    'tuk-tei' => importCorpusCoranicumTukTei(source, info),
    'syriaca-tei' => importSyriacaTei(source, info),
    'tanzil-xml' => importTanzilXml(source, info),
    'tanzil-txt' => importTanzilText(source, info),
    'qul-json' => importQulJson(source, info),
    'alquran-cloud' => importAlQuranCloudJson(source, info),
    'quran-csv' => importQuranCsv(source, info),
    'tafsir' => importTafsir(source, info),
    'collation' => importCollation(
      readCollation(source, sure: true) ??
          (throw UserError(
            'This is not a collation. It needs a column for each witness, with its sign above, or a row '
            'with its sign in front',
          )),
      info,
      base: base,
    ),
    'usfm' => importUsfm([source], _bible(info, source)),
    'openiti' => importOpenIti(source, info),
    'conllu' => ImportResult(parseConllu(source, info)),
    'text' => importPlain(source, info),
    'html' => readHtml(source).$1(info),
    'markdown' => readMarkdown(source).$1(info),
    _ => throw UserError('Unknown format "$format"'),
  };
  if (result.pack.tokenCount == 0) throw UserError('No text found in this file');
  return result;
}

/// The format a file most likely has. XML from TUSTEP looks like TEI and is told
/// apart by its codes.
String guessFormat(String source) {
  if (isQuranMorphology(source)) return 'qac';
  if (isEqtbConllx(source)) return 'eqtb';
  if (isShamelaJson(source)) return 'shamela';
  if (isCorpusCoranicumTukTei(source)) return 'tuk-tei';
  if (isSyriacaTei(source)) return 'syriaca-tei';
  if (isTanzilXml(source)) return 'tanzil-xml';
  if (isTanzilText(source)) return 'tanzil-txt';
  if (isAlQuranCloudJson(source)) return 'alquran-cloud';
  if (isQulJson(source)) return 'qul-json';
  if (isQuranCsv(source)) return 'quran-csv';
  if (isCollateX(source)) return 'collation';
  if (source.startsWith('######OpenITI#')) return 'openiti';
  if (RegExp(r'^#\s*sent_id\s*=', multiLine: true).hasMatch(source) &&
      RegExp(r'^1\t[^\t]+\t[^\t]+\t[^\t]+\t', multiLine: true).hasMatch(source)) {
    return 'conllu';
  }
  if (RegExp(r'^\uFEFF?\s*\\id\s+[A-Z0-9]{3}').hasMatch(source)) return 'usfm';
  if (source.contains(RegExp(r'<tmx[\s>]'))) return 'tmx';
  if (isAltoXml(source)) return 'alto';
  if (isPageXml(source)) return 'page';
  if (isLectorMarkdown(source)) return 'lector';
  if (source.startsWith('^TUSTEP[X]:')) return 'tustep';
  final tustep = RegExp(
    r'%[/\\:<>()?]+[A-Za-z]|#[A-Za-z/]\+[^#]*#[A-Za-z/]-|&!?[xX]{1,2}\d|@F\+[^@]*@F-|%0%0\{',
  ).hasMatch(source);
  if (tustep) return 'tustep';
  if (RegExp(r'<TEI[\s>.]|<text[\s>]').hasMatch(source)) return 'tei';
  return RegExp(r'<!doctype html|<html[\s>]', caseSensitive: false).hasMatch(source)
      ? 'html'
      : 'text';
}

/// A user need not know how a Bible counts its verses: its psalms show it.
PackInfo _bible(PackInfo info, String source) => PackInfo.fromJson({
  ...info.toJson(),
  'references': 'bible',
  'numbering': ?guessNumbering([source], info.language),
});
