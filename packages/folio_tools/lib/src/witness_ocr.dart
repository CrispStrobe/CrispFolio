import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const witnessOcrSuffix = '.witness-ocr.json';
const witnessOcrSchema = 'crispfolio.witness-ocr.v1';

/// A portable witness OCR task and, after recognition, its sealed draft.
/// Image and manifest URLs are references. Importing the result is offline.
class WitnessOcrJob {
  WitnessOcrJob._(this.document, this.info, this.pages, this._result);

  factory WitnessOcrJob.parse(String source) {
    final document = _object(jsonDecode(source), 'job');
    if (document['schema'] != witnessOcrSchema) {
      throw const FormatException('Unknown witness OCR job schema');
    }
    final witness = _object(document['witness'], 'witness');
    for (final key in ['id', 'title', 'author', 'language', 'edition', 'licence', 'attribution']) {
      _text(witness[key], 'witness $key');
    }
    _url(witness['source'], 'witness source');
    final info = PackInfo.fromJson(witness);
    for (final key in ['work', 'expression', 'shelfmark', 'coverage']) {
      _text(document[key], key);
    }
    final manifest = _object(document['manifest'], 'manifest');
    _url(manifest['url'], 'manifest URL');
    _sha(manifest['sha256'], 'manifest checksum');
    _url(manifest['rights'], 'facsimile rights');
    final recipe = _object(document['recipe'], 'recipe');
    _text(recipe['id'], 'recipe ID');
    _text(recipe['layout'], 'recipe layout');
    final model = _object(recipe['recognizer'], 'recognizer');
    _text(model['name'], 'recognizer name');
    _sha(model['sha256'], 'recognizer checksum');
    final pages = <WitnessOcrPage>[];
    final ids = <String>{}, canvases = <String>{}, references = <String>{};
    var before = 0;
    for (final raw in _list(document['pages'], 'pages')) {
      final page = _object(raw, 'page');
      final id = _text(page['id'], 'page ID');
      final scan = page['scan'];
      final reference = _text(page['reference'], 'page reference');
      final canvas = _url(page['canvas'], 'page canvas');
      final image = _url(page['image'], 'page image');
      final printed = page['printed_folio'];
      if (scan is! int ||
          scan <= before ||
          !ids.add(id) ||
          !canvases.add(canvas) ||
          !references.add(reference)) {
        throw const FormatException('Expected unique pages in increasing scan order');
      }
      pages.add(
        WitnessOcrPage(
          id,
          scan,
          reference,
          canvas,
          image,
          printed == null ? null : _text(printed, 'printed folio'),
        ),
      );
      before = scan;
    }
    if (pages.isEmpty) throw const FormatException('The witness OCR job has no pages');
    final rawResult = document['result'];
    final result = rawResult == null ? null : _object(rawResult, 'result');
    if (result != null) _sha(result['plan_sha256'], 'job checksum');
    return WitnessOcrJob._(Map.unmodifiable(document), info, List.unmodifiable(pages), result);
  }

  final Map<String, Object?> document;
  final PackInfo info;
  final List<WitnessOcrPage> pages;
  final Map<String, Object?>? _result;
  bool get complete => _result != null;
  String get coverage => document['coverage']! as String;

  bool completes(String input) {
    if (_result?['plan_sha256'] != sha256.convert(utf8.encode(input)).toString()) return false;
    final original = WitnessOcrJob.parse(input);
    return !original.complete &&
        jsonEncode(original.document) == jsonEncode({...document}..remove('result'));
  }

  ImportResult toPack({String? id, String? revision}) {
    final result = _result;
    if (result == null) throw const FormatException('Run this witness OCR job before importing it');
    final declared = {for (final page in pages) page.id: page};
    final recognized = <String, ManuscriptPage>{};
    final repairedScans = <int>[];
    for (final raw in _list(result['artifacts'], 'OCR artifacts')) {
      final artifact = _object(raw, 'OCR artifact');
      final xml = _text(artifact['xml'], 'OCR XML');
      if (sha256.convert(utf8.encode(xml)).toString() != artifact['sha256']) {
        throw const FormatException('Witness OCR XML checksum failed');
      }
      final format = artifact['format'];
      final parsed = switch (format) {
        'alto' => parseAltoPages(xml),
        'page' => [parsePageXml(xml)],
        _ => throw const FormatException('Expected ALTO or PAGE XML in witness OCR result'),
      };
      final pageIds = _list(artifact['pages'], 'artifact pages');
      if (parsed.length != pageIds.length) {
        throw const FormatException('Witness OCR artifact page count differs from the job');
      }
      final repaired = format == 'page' && artifact['layout_repair'] == true;
      for (final (i, parsedPage) in parsed.indexed) {
        final page = declared[pageIds[i]];
        if (page == null ||
            recognized.containsKey(page.id) ||
            format == 'alto' && parsedPage.folio != '${page.scan}') {
          throw const FormatException('Unexpected, duplicate or out-of-order OCR page');
        }
        if (repaired) repairedScans.add(page.scan);
        recognized[page.id] = ManuscriptPage(
          folio: page.reference,
          regions: parsedPage.regions,
          width: parsedPage.width,
          height: parsedPage.height,
          image: page.image,
          metadata: {
            'canvas': page.canvas,
            'scan': '${page.scan}',
            'printed_folio': ?page.printedFolio,
            if (repaired) 'layout_repair': 'kraken-line-envelopes',
          },
        );
      }
    }
    if (recognized.length != pages.length) {
      throw FormatException('Witness OCR completed ${recognized.length} of ${pages.length} pages');
    }
    return importManuscriptPages(
      pages.map((p) => recognized[p.id]!),
      PackInfo.fromJson({
        ...info.toJson(),
        'id': id ?? info.id,
        'revision': revision,
        'notes': [
          ...info.notes,
          'Machine transcription draft. $coverage',
          'Work ${document['work']}',
          'Expression ${document['expression']}',
          'Shelfmark ${document['shelfmark']}',
          'IIIF ${_object(document['manifest'], 'manifest')['url']}',
          if (repairedScans.isNotEmpty)
            'Review automatic line-envelope repair on scans ${repairedScans.join(', ')}.',
        ],
      }),
    );
  }
}

class WitnessOcrPage {
  const WitnessOcrPage(
    this.id,
    this.scan,
    this.reference,
    this.canvas,
    this.image,
    this.printedFolio,
  );

  final String id, reference, canvas, image;
  final int scan;
  final String? printedFolio;
}

Map<String, Object?> _object(Object? value, String name) =>
    value is Map<String, Object?> ? value : throw FormatException('Expected an object for $name');

List<Object?> _list(Object? value, String name) =>
    value is List<Object?> ? value : throw FormatException('Expected a list for $name');

String _text(Object? value, String name) => value is String && value.trim().isNotEmpty
    ? value
    : throw FormatException('Missing $name in witness OCR job');

String _url(Object? value, String name) {
  final text = _text(value, name);
  final uri = Uri.tryParse(text);
  if (uri == null ||
      !(uri.isScheme('https') || uri.isScheme('http')) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw FormatException('Expected a public HTTP URL for $name');
  }
  return text;
}

void _sha(Object? value, String name) {
  if (value is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(value)) {
    throw FormatException('Invalid $name in witness OCR job');
  }
}
