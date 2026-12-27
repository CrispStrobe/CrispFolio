part of 'historical_ocr.dart';

/// Stable mapping between an image, a physical leaf and a printed page.
class HistoricalOcrScan {
  const HistoricalOcrScan({
    required this.id,
    required this.imageName,
    required this.printedPage,
    this.leaf,
    this.witness,
    this.expectedSha256,
    this.pageOrder = false,
  });

  /// When true, the reference is an assigned sequence number. The number
  /// actually observed in print (possibly absent) stays in the OCR result.
  final bool pageOrder;
  String? get expectedPage => pageOrder ? null : printedPage;
  final String id, imageName, printedPage;
  final String? leaf, witness, expectedSha256;

  String checkImage(Uint8List bytes) {
    final actual = sha256.convert(bytes).toString();
    if (expectedSha256 != null && actual != expectedSha256!.toLowerCase()) {
      throw UserError('Image differs from manifest checksum for $id');
    }
    return actual;
  }
}

/// Parse an ordered inventory for CLI replay, live OCR and file selection.
List<HistoricalOcrScan> historicalOcrPageMap(Object? doc) {
  final rows = doc is Map<String, Object?> ? doc['pages'] : doc;
  if (rows is! List<Object?>) throw UserError('Expected a page list');
  final scans = <HistoricalOcrScan>[];
  for (final item in rows) {
    if (item is! Map<String, Object?> || item['image'] is! String || item['printed_page'] == null) {
      throw UserError('Missing manifest image or printed_page');
    }
    final image = item['image'] as String;
    final hash = item['image_sha256'] ?? item['sha256'];
    if (hash != null &&
        (hash is! String ||
            !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hash) ||
            item['sha256'] != null &&
                item['sha256'].toString().toLowerCase() != hash.toLowerCase())) {
      throw UserError('Invalid or conflicting image checksum for $image');
    }
    scans.add(
      HistoricalOcrScan(
        id: item['id']?.toString() ?? historicalOcrScans([image]).single.id,
        printedPage: item['printed_page'].toString().trim(),
        imageName: image,
        pageOrder: item['page_order'] == true,
        leaf: item['leaf']?.toString(),
        witness: item['witness']?.toString(),
        expectedSha256: hash?.toString().toLowerCase(),
      ),
    );
  }
  _checkScans(scans);
  return scans;
}

/// Preserve caller order. Filenames such as drey_p100.jpg imply page 100.
List<HistoricalOcrScan> historicalOcrScans(
  List<String> imageNames, {
  int? firstPage,
  int? firstLeaf,
  bool pageOrder = false,
}) {
  final scans = <HistoricalOcrScan>[];
  final used = <String>{};
  for (final (i, name) in imageNames.indexed) {
    final stem = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final digits = RegExp(r'\d+$').firstMatch(stem)?.group(0);
    final id = stem.replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    var key = RegExp('^[A-Za-z_]').hasMatch(id) ? id : 'p$id';
    // Transliteration is lossy for non-Latin names. Assigned page references
    // allow disambiguation without changing strict legacy manifest validation.
    if (pageOrder) {
      while (!used.add(key.toLowerCase())) {
        key = '$key-${i + 1}';
      }
    }
    scans.add(
      HistoricalOcrScan(
        id: key,
        imageName: name,
        pageOrder: pageOrder,
        printedPage: '${firstPage == null ? int.tryParse(digits ?? '') ?? i + 1 : firstPage + i}',
        leaf: firstLeaf == null ? null : 'n${firstLeaf + i}',
      ),
    );
  }
  _checkScans(scans);
  return scans;
}

void _checkScans(Iterable<HistoricalOcrScan> scans) {
  final ids = <String>{}, pages = <String>{}, names = <String>{};
  if (scans.isEmpty) throw UserError('No scans to transcribe');
  for (final s in scans) {
    if (!RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_.-]*$').hasMatch(s.id) ||
        !ids.add(s.id.toLowerCase()) ||
        s.imageName.trim().isEmpty ||
        const {'.', '..'}.contains(s.imageName) ||
        RegExp(r'[/\\\x00-\x1f]').hasMatch(s.imageName) ||
        !names.add(s.imageName) ||
        s.printedPage.trim().isEmpty ||
        !pages.add(s.printedPage)) {
      throw UserError('Invalid or duplicate scan id, image name or printed page for ${s.id}');
    }
  }
}

void _checkBook(String id, String title, String language, String licence) {
  if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(id) ||
      id.contains('..') ||
      [title, language, licence].any((s) => s.trim().isEmpty)) {
    throw UserError('Invalid book id or missing title, language or licence');
  }
  Licence.parse(licence);
}

class HistoricalOcrRecord {
  const HistoricalOcrRecord({
    required this.scan,
    required this.result,
    this.imageSha256,
    this.provenance = const {},
    this.fraktur = false,
  });
  final bool fraktur;
  final HistoricalOcrScan scan;

  List<String> get warnings {
    final body = result.page.bodyText;
    final medial = 'ſ'.allMatches(body).length;
    final round = 's'.allMatches(body).length;
    return [
      if (fraktur && body.length >= 500 && round >= 40 && medial > 0 && medial * 10 < round)
        'Very few long ſ compared with round s. Compare the scan.',
      if (result.page.blocks.any((b) => b.lines.any((line) => line.length > 95)))
        'Possible merged print lines. Compare the scan.',
    ];
  }

  final HistoricalOcrResult result;
  final String? imageSha256;
  final Map<String, Object?> provenance;

  /// Accept both saved Dart records and Python historical_ocr schema v1.
  factory HistoricalOcrRecord.fromJson(Map<String, Object?> json, {bool fraktur = false}) {
    final source = _asMap(json['source']);
    final provenance = _asMap(json['provenance']) ?? const <String, Object?>{};
    if (json['schema_version'] != 1 || source == null || json['page'] == null) {
      throw const FormatException('Expected a historical OCR page record, schema version 1');
    }
    if (json['id'] is! String || source['image_name'] is! String) {
      throw const FormatException('Missing OCR record id or image name');
    }
    final page = _normalisePage(json);
    final scan = HistoricalOcrScan(
      id: json['id'] as String,
      imageName: source['image_name'] as String,
      pageOrder: source['page_order'] == true,
      printedPage: '${source['printed_page'] ?? page.printedPage ?? ''}',
      leaf: source['leaf']?.toString(),
      witness: source['witness']?.toString(),
    );
    final review = _normaliseReview(json);
    final errors = [
      ..._validatePage(page, expectedPrintedPage: scan.expectedPage, fraktur: fraktur),
      ..._validateReview(review),
    ];
    if (errors.isNotEmpty || _asMap(json['validation'])?['ok'] == false) {
      throw UserError(
        'Rejected ${scan.id}: ${errors.isEmpty ? "source validation failed" : errors.join(", ")}',
      );
    }
    return HistoricalOcrRecord(
      scan: scan,
      fraktur: fraktur,
      imageSha256: source['image_sha256'] as String?,
      provenance: provenance,
      result: HistoricalOcrResult(
        page: page,
        review: review,
        draft: json['draft'] == null ? null : _normalisePage(json['draft']),
        ocrModel: '${provenance['ocr_model'] ?? json['ocr_model'] ?? 'unknown'}',
        reviewModel: '${provenance['review_model'] ?? json['review_model'] ?? 'unknown'}',
        passesUsed: (provenance['passes_used'] ?? json['passes_used'] ?? 0) as int,
      ),
    );
  }

  Map<String, Object?> toJson() => {
    ...result.toJson(),
    'id': scan.id,
    'source': {
      'image_name': scan.imageName,
      'leaf': scan.leaf,
      'witness': ?scan.witness,
      'printed_page': scan.printedPage,
      if (scan.pageOrder) 'page_order': true,
      'image_sha256': imageSha256,
    },
    'provenance': {
      ...provenance,
      'ocr_model': result.ocrModel,
      'review_model': result.reviewModel,
      'passes_used': result.passesUsed,
    },
    'reading': {
      'blocks': [
        for (final b in result.page.blocks)
          {'type': b.type, 'text': _readingLines(b.fullLines), 'marker': ?b.marker},
      ],
    },
    'validation': {'ok': true, 'errors': <String>[], 'warnings': warnings},
  };
}

/// Sequential, one scan in memory at a time. Checkpoint before starting the next scan.
Future<HistoricalOcrBook> runHistoricalOcrBatch({
  required TranslationService service,
  required List<HistoricalOcrScan> scans,
  required Future<Uint8List> Function(HistoricalOcrScan scan) readImage,
  required String id,
  required String title,
  required String language,
  required String source,
  required String licence,
  String author = '',
  String ocrModel = defaultLlmOcrModel,
  String reviewModel = defaultLlmReviewModel,
  void Function(int index, int pass, String stage)? onProgress,
  Future<void> Function(HistoricalOcrRecord record)? onPage,
  bool Function()? cancelled,
  http.Client? client,
  bool fraktur = false,
}) async {
  _checkBook(id, title, language, licence);
  _checkScans(scans);
  final records = <HistoricalOcrRecord>[];
  void check() {
    if (cancelled?.call() == true) throw UserError('OCR cancelled');
  }

  for (final (i, scan) in scans.indexed) {
    check();
    final bytes = await readImage(scan);
    check();
    final digest = scan.checkImage(bytes);
    final result = await ocrWithLlmPipeline(
      service,
      bytes,
      language: language,
      title: title,
      ref: scan.printedPage,
      context: scan.pageOrder
          ? 'Use only a visible page number, or null if absent.'
          : 'Printed page ${scan.printedPage}. ${fraktur ? "German Fraktur. Preserve every printed long ſ." : ""}',
      expectedPrintedPage: scan.expectedPage,
      fraktur: fraktur,
      ocrModel: ocrModel,
      reviewModel: reviewModel,
      client: client,
      onProgress: (pass, stage) {
        check();
        onProgress?.call(i, pass, stage);
      },
    );
    final record = HistoricalOcrRecord(
      scan: scan,
      fraktur: fraktur,
      result: result,
      imageSha256: digest,
      provenance: {
        'generated_at': DateTime.now().toUtc().toIso8601String(),
        'provider': service.kind.name,
      },
    );
    await onPage?.call(record);
    records.add(record);
  }
  return HistoricalOcrBook(
    id: id,
    title: title,
    language: language,
    source: source,
    licence: licence,
    author: author,
    pages: records,
  );
}

String _xml(String value) => htmlEscape.convert(value);

class HistoricalOcrBook {
  HistoricalOcrBook({
    required this.id,
    required this.title,
    required this.language,
    required this.source,
    required this.licence,
    this.author = '',
    required List<HistoricalOcrRecord> pages,
  }) : pages = List.unmodifiable(pages) {
    _checkBook(id, title, language, licence);
    _checkScans(pages.map((p) => p.scan));
    for (final p in pages) {
      final errors = _validatePage(p.result.page, expectedPrintedPage: p.scan.expectedPage);
      if (errors.isNotEmpty) throw UserError('${p.scan.id}: ${errors.join(", ")}');
    }
  }

  final String id, title, language, source, licence, author;
  final List<HistoricalOcrRecord> pages;

  String get readingText => historicalReading(pages.map((p) => p.result.page));

  Map<String, Object?> manifest() => {
    'schema_version': 1,
    'id': id,
    'title': title,
    'language': language,
    'source': source,
    'licence': licence,
    'author': author,
    'pages': [
      for (final p in pages)
        {
          'id': p.scan.id,
          'image': p.scan.imageName,
          'printed_page': p.scan.printedPage,
          if (p.scan.pageOrder) 'page_order': true,
          'leaf': p.scan.leaf,
          'witness': ?p.scan.witness,
          'image_sha256': p.imageSha256,
          'ocr_model': p.result.ocrModel,
          'review_model': p.result.reviewModel,
          'passes_used': p.result.passesUsed,
          'review_confidence': p.result.review.confidence,
          'review_change_count': p.result.review.changes.where((c) => c.before != c.after).length,
          'validation_ok': true,
          'validation_warnings': p.warnings,
          'metrics': {
            'blocks': p.result.page.blocks.length,
            'lines': p.result.page.blocks.fold<int>(0, (n, b) => n + b.lines.length),
            'long_s': 'ſ'.allMatches(p.result.diplomaticText).length,
            'footnotes': p.result.page.blocks.where((b) => b.type == 'footnote').length,
          },
          'page_sha256': sha256.convert(utf8.encode(jsonEncode(p.result.page.toJson()))).toString(),
        },
    ],
  };

  /// ALTO v4 text-only transcription. No synthetic boxes, scores or baselines.
  String alto() {
    final out = StringBuffer('''<?xml version="1.0" encoding="UTF-8"?>
<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#">
<Description><MeasurementUnit>pixel</MeasurementUnit>
<Processing ID="ocr"><processingStepDescription>${_xml(source)}</processingStepDescription>
<processingSoftware><softwareName>CrispFolio historical_ocr</softwareName><softwareVersion>1</softwareVersion></processingSoftware>
</Processing></Description><Styles/><Tags>
<OtherTag ID="tag_main" LABEL="MainZone"/>
<OtherTag ID="tag_heading" LABEL="Heading"/>
<OtherTag ID="tag_footnote" LABEL="Footnote"/>
''');
    for (final (i, p) in pages.indexed) {
      out.writeln(
        '<OtherTag ID="scan_${i + 1}" TYPE="CrispFolioImage" LABEL="${_xml(p.scan.imageName)}"/>',
      );
    }
    out.writeln('</Tags><Layout>');
    for (final (i, p) in pages.indexed) {
      final s = p.scan;
      final stem = RegExp(r'^[0-9]').hasMatch(s.id) ? 'p-${s.id}' : s.id;
      out.writeln(
        '<Page ID="page-$stem" PHYSICAL_IMG_NR="${i + 1}" PRINTED_IMG_NR="${_xml(s.printedPage)}"><PrintSpace>',
      );
      for (final (j, b) in p.result.page.blocks.indexed) {
        final tag = switch (b.type) {
          'heading' => 'tag_heading',
          'footnote' => 'tag_footnote',
          _ => 'tag_main',
        };
        final key = '$stem-b${j + 1}';
        out.writeln('<TextBlock ID="$key" TAGREFS="$tag scan_${i + 1}">');
        for (final (k, line) in b.fullLines.indexed) {
          out.writeln('<TextLine ID="$key-l${k + 1}"><String CONTENT="${_xml(line)}"/></TextLine>');
        }
        out.writeln('</TextBlock>');
      }
      out.writeln('</PrintSpace></Page>');
    }
    out.writeln('</Layout></alto>');
    return out.toString();
  }

  /// TEI with a facsimile pointer for each printed page in both layers.
  String tei() {
    final out = StringBuffer('''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="book-$id">
<teiHeader><fileDesc><titleStmt><title>${_xml(title)}</title><author>${_xml(author)}</author></titleStmt>
<publicationStmt><p>${_xml(licence)}</p></publicationStmt>
<sourceDesc><p>${_xml(source)}</p></sourceDesc></fileDesc></teiHeader><facsimile>
''');
    for (final p in pages) {
      out.writeln(
        '<surface xml:id="surface-${p.scan.id}" n="${_xml(p.scan.printedPage)}"><graphic url="${_xml(p.scan.imageName)}"/></surface>',
      );
    }
    out.writeln('</facsimile><text xml:lang="${_xml(language)}"><body>');
    for (final layer in ['diplomatic', 'normalized']) {
      out.writeln('<div type="edition" subtype="$layer">');
      for (final p in pages) {
        final n = _xml(p.scan.printedPage);
        out.writeln('<pb n="$n" facs="#surface-${p.scan.id}"/><fw type="pageNum">$n</fw>');
        if (p.result.page.runningHeader case final header?) {
          out.writeln('<fw type="runningHead">${_xml(header)}</fw>');
        }
        for (final b in p.result.page.blocks) {
          final tag = switch (b.type) {
            'heading' => 'head',
            'footnote' => 'note',
            'quote' => 'quote',
            'other' => 'ab',
            'list' => 'list',
            _ => 'p',
          };
          final marker = b.marker;
          final attrs = tag == 'note'
              ? ' type="footnote"${marker == null ? '' : ' n="${_xml(marker)}"'}'
              : tag == 'ab'
              ? ' type="other"'
              : '';
          var text = layer == 'diplomatic'
              ? b.lines.map(_xml).join('<lb/>')
              : _xml(_readingLines(b.lines));
          if (tag == 'list') text = '<item>$text</item>';
          out.writeln('<$tag$attrs>$text</$tag>');
        }
      }
      out.writeln('</div>');
    }
    out.writeln('</body></text></TEI>');
    return out.toString();
  }

  /// Diplomatic pack, preserving line references and marginal notes.
  Uint8List pack() {
    final xml = alto();
    final info = PackInfo(
      id: id,
      title: title,
      author: author,
      language: language,
      source: source,
      licence: Licence.parse(licence),
      edition: 'CrispFolio historical_ocr 1',
      attribution: '$id.alto.xml',
      revision: 'sha256:${sha256.convert(utf8.encode(xml))}',
    );
    return importAlto(xml, info).pack.build();
  }
}
