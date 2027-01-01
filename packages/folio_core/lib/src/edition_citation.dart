import 'line_projection.dart';
import 'pack.dart';
import 'places.dart';
import 'wroot_evidence.dart';

/// Scholarly citation formatting styles supported by [EditionCitation] (`CAT-05`).
enum CitationStyle {
  chicagoNote('Chicago (note)'),
  chicagoBibliography('Chicago (bibliography)'),
  mlaInText('MLA (in-text)'),
  mlaWorksCited('MLA (works cited)');

  const CitationStyle(this.label);

  final String label;
}

/// Kind of locator / pagination evidence backing a passage citation (`CAT-05`).
enum CitationLocationKind {
  /// Verified print-edition page, folio, or canonical print column (e.g. Bekker, PG/PL, daf).
  editionPrintPage('Edition print page'),

  /// Facsimile scan, IIIF canvas, or image leaf identifier without independent print pagination.
  scanImage('Facsimile scan / image'),

  /// Canonical structural passage reference (chapter/verse, surah/ayah, book/section).
  canonicalPassage('Canonical passage'),

  /// Edition-local or synthetic chunk/paragraph segmentation without print-page mapping.
  syntheticSegment('Synthetic segmentation');

  const CitationLocationKind(this.label);

  final String label;
}

/// Explicit pagination and locator provenance for an [EditionCitation] (`CAT-05`).
class CitationPageEvidence {
  const CitationPageEvidence({
    required this.kind,
    required this.labels,
    required this.verifiedPrintPagination,
    this.omissionReason,
  });

  final CitationLocationKind kind;

  /// Exact source volume/page/folio/scan labels preserved verbatim, even when non-numeric.
  final List<String> labels;

  /// `true` only when printed edition pagination is explicitly attested for this passage.
  final bool verifiedPrintPagination;

  /// Explains why printed pagination is omitted when [verifiedPrintPagination] is `false`.
  final String? omissionReason;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'label': kind.label,
    'labels': labels,
    'verifiedPrintPagination': verifiedPrintPagination,
    if (omissionReason != null) 'omissionReason': omissionReason,
  };
}

/// Repeatable citations for an identified reading edition. Each line marker
/// retains its placement evidence; suggested positions are never promoted to
/// exact source citations. Edition-local chunk references are always present.
class EditionCitation {
  EditionCitation._(
    this.info,
    this.firstRef,
    this.lastRef,
    this.text,
    this.printedPlace,
    this.marks,
    this.pageEvidence,
  );

  final PackInfo info;
  final String firstRef, lastRef, text;
  final String? printedPlace;
  final List<({String reference, String unit, String evidence})> marks;

  /// Explicit locator classification and verified-pagination evidence (`CAT-05`).
  final CitationPageEvidence pageEvidence;

  factory EditionCitation.passages(Pack pack, int first, int last) {
    if (first < 0 || last < first || last >= pack.passageCount) {
      throw RangeError('Invalid citation passage range');
    }
    final from = pack.start(first), to = pack.end(last);
    final marks = <({String reference, String unit, String evidence})>[];
    final printLabels = <String>[];
    final scanLabels = <String>[];
    Annotation? containingPage;
    for (final a in pack.annotations) {
      if (a.type != 'page' || a.start > from) continue;
      if (containingPage == null || a.start >= containingPage.start) containingPage = a;
    }
    if (containingPage?.data['scan'] == null) containingPage = null;

    for (final a in pack.annotations) {
      final rawN = a.data['n']?.trim() ?? '';
      final continuesPage = a.type == 'page' && a.start == containingPage?.start;
      if (rawN.isEmpty || a.start < from && !continuesPage || a.start >= to) continue;
      if (a.type == 'page') {
        final page = pageAnnotationLocator(a.data);
        if (page == null) continue;
        marks.add((
          reference: page.label,
          unit: page.isScan ? 'scan' : 'page',
          evidence: page.isScan ? 'scan-marker' : 'source-marker',
        ));
        if (page.isScan && !scanLabels.contains(page.label)) scanLabels.add(page.label);
        if (page.printedLabel case final printed?) {
          if (!printLabels.contains(printed)) printLabels.add(printed);
          if (page.isScan) marks.add((reference: printed, unit: 'page', evidence: 'reviewed'));
        }
      } else if (a.type == 'milestone' && a.data['unit'] == 'line' && hasBekkerColumns(pack)) {
        final placement = a.data['placement'];
        marks.add((
          reference: rawN,
          unit: 'edition line',
          evidence: switch (placement) {
            'source' || 'printed' || 'reviewed' || 'aligned' || 'approximate' => placement!,
            _ => pack.info.language == 'grc' ? 'source' : 'approximate',
          },
        ));
      }
    }

    final firstRef = pack.refs[first];
    final lastRef = pack.refs[last];
    final printed = citedPlace(pack, from, to);
    final pageEvidence = _classifyPageEvidence(
      info: pack.info,
      firstRef: firstRef,
      lastRef: lastRef,
      printedPlace: printed,
      printLabels: printLabels,
      scanLabels: scanLabels,
    );

    return EditionCitation._(
      pack.info,
      firstRef,
      lastRef,
      [for (var p = first; p <= last; p++) pack.passageText(p)].join('\n'),
      printed,
      List.unmodifiable(marks),
      pageEvidence,
    );
  }

  /// Passage range string (`firstRef` or `firstRef–lastRef`).
  String get refRange => firstRef == lastRef ? firstRef : '$firstRef–$lastRef';

  /// Human-readable reference, including exact edition and source. Page
  /// markers within the selected text are described as markers rather than
  /// silently extrapolating page ranges from neighbouring text.
  String get reference {
    final range = refRange;
    final lines = marks
        .where(
          (m) =>
              m.unit == 'edition line' &&
              const {'source', 'printed', 'reviewed'}.contains(m.evidence),
        )
        .toList();
    final estimated = marks.any(
      (m) => m.unit == 'edition line' && const {'aligned', 'approximate'}.contains(m.evidence),
    );
    final pages = marks.where((m) => m.unit == 'page').map((m) => m.reference).toSet().toList();
    final scans = marks.where((m) => m.unit == 'scan').map((m) => m.reference).toSet().toList();
    return [
      ?info.author,
      info.title,
      ?info.edition,
      if (info.translator case final translator?) 'trans. $translator',
      range,
      ?printedPlace,
      if (pages.isNotEmpty) 'page markers: ${pages.join(', ')}',
      if (scans.isNotEmpty) 'scan markers: ${scans.join(', ')}',
      if (lines.isNotEmpty)
        'attested line markers: ${lines.first.reference}'
            '${lines.length == 1 ? '' : '–${lines.last.reference}'}',
      if (estimated) 'other line placements approximate',
      if (isWrootReading(info)) 'working draft; source chunk reference',
    ].where((s) => s.isNotEmpty).join('; ');
  }

  String get quotation =>
      '$text\n\n$reference\n'
      'Source: ${info.source}${info.revision == null ? '' : ' (revision ${info.revision})'}\n'
      '${info.licence.id}; ${info.attribution}';

  /// Formats this citation in a scholarly style (`CAT-05`).
  ///
  /// [nativeTitle] and [transliteratedTitle] are rendered ONLY when explicitly
  /// supplied (reviewed); neither is ever guessed or synthesized automatically.
  /// Unverified printed pagination is never invented; when
  /// [pageEvidence.verifiedPrintPagination] is `false`, the canonical or
  /// edition-local passage locator is cited instead.
  String format(
    CitationStyle style, {
    String? nativeTitle,
    String? transliteratedTitle,
    String? baseUrl,
  }) => switch (style) {
    CitationStyle.chicagoNote => _chicagoNote(
      nativeTitle: nativeTitle,
      transliteratedTitle: transliteratedTitle,
    ),
    CitationStyle.chicagoBibliography => _chicagoBibliography(
      nativeTitle: nativeTitle,
      transliteratedTitle: transliteratedTitle,
      baseUrl: baseUrl,
    ),
    CitationStyle.mlaInText => _mlaInText(),
    CitationStyle.mlaWorksCited => _mlaWorksCited(
      nativeTitle: nativeTitle,
      transliteratedTitle: transliteratedTitle,
      baseUrl: baseUrl,
    ),
  };

  /// Chicago-style note citation (with verified print pagination or explicit
  /// passage locator, stable edition ID, source revision, and licence).
  String get chicagoNote => format(CitationStyle.chicagoNote);

  /// Chicago-style bibliography entry.
  String get chicagoBibliography => format(CitationStyle.chicagoBibliography);

  /// MLA-style parenthetical in-text citation.
  String get mlaInText => format(CitationStyle.mlaInText);

  /// MLA-style Works Cited entry.
  String get mlaWorksCited => format(CitationStyle.mlaWorksCited);

  String _titleWithScripts({String? nativeTitle, String? transliteratedTitle}) {
    final parts = <String>[info.title.trim()];
    final nat = nativeTitle?.trim() ?? '';
    final tr = transliteratedTitle?.trim() ?? '';
    if (nat.isNotEmpty && nat != info.title.trim()) parts.add(nat);
    if (tr.isNotEmpty && tr != info.title.trim() && tr != nat) parts.add('[$tr]');
    return parts.join(' ');
  }

  String _locatorForNote() {
    if (pageEvidence.verifiedPrintPagination && pageEvidence.labels.isNotEmpty) {
      final labels = pageEvidence.labels.join(', ');
      return '$refRange ($labels)';
    }
    if (pageEvidence.kind == CitationLocationKind.scanImage && pageEvidence.labels.isNotEmpty) {
      return '$refRange (scan ${pageEvidence.labels.join(', ')}; unpaged)';
    }
    if (pageEvidence.kind == CitationLocationKind.syntheticSegment) {
      return 'sec. $refRange';
    }
    return refRange;
  }

  String _sourceProvenanceClause() {
    final rev = (info.revision ?? '').trim();
    final source = info.source.trim();
    return [
      'CrispFolio edition ${info.id}',
      if (source.isNotEmpty) rev.isEmpty ? source : '$source (rev. $rev)',
      info.licence.id,
    ].join(', ');
  }

  String _chicagoNote({String? nativeTitle, String? transliteratedTitle}) {
    final author = (info.author ?? '').trim();
    final title = _titleWithScripts(
      nativeTitle: nativeTitle,
      transliteratedTitle: transliteratedTitle,
    );
    final translator = (info.translator ?? '').trim();
    final edition = (info.edition ?? '').trim();
    final parts = <String>[
      if (author.isNotEmpty) author,
      title,
      if (translator.isNotEmpty) 'trans. $translator',
      if (edition.isNotEmpty) edition,
      _locatorForNote(),
      _sourceProvenanceClause(),
    ];
    return '${parts.join(', ')}.';
  }

  String _chicagoBibliography({String? nativeTitle, String? transliteratedTitle, String? baseUrl}) {
    final author = _invertAuthorName((info.author ?? '').trim());
    final title = _titleWithScripts(
      nativeTitle: nativeTitle,
      transliteratedTitle: transliteratedTitle,
    );
    final translator = (info.translator ?? '').trim();
    final edition = (info.edition ?? '').trim();
    final attribution = info.attribution.trim();
    final parts = <String>[
      if (author.isNotEmpty) _ensurePeriod(author),
      _ensurePeriod(title),
      if (translator.isNotEmpty) _ensurePeriod('Translated by $translator'),
      if (edition.isNotEmpty) _ensurePeriod(edition),
      if (attribution.isNotEmpty) _ensurePeriod(attribution),
      _ensurePeriod(_sourceProvenanceClause()),
      if (baseUrl != null && baseUrl.trim().isNotEmpty)
        _ensurePeriod(portableLink(baseUrl: baseUrl)),
    ];
    return parts.join(' ');
  }

  String _mlaInText() {
    final author = (info.author ?? '').trim();
    final lead = author.isNotEmpty ? _shortAuthorSurname(author) : info.title.trim();
    final locator = switch (pageEvidence.kind) {
      CitationLocationKind.editionPrintPage when pageEvidence.labels.isNotEmpty =>
        pageEvidence.labels.join(', '),
      CitationLocationKind.scanImage when pageEvidence.labels.isNotEmpty =>
        'scan ${pageEvidence.labels.join(', ')}',
      CitationLocationKind.syntheticSegment => 'sec. $refRange',
      _ => refRange,
    };
    return '($lead $locator)';
  }

  String _mlaWorksCited({String? nativeTitle, String? transliteratedTitle, String? baseUrl}) {
    final author = _invertAuthorName((info.author ?? '').trim());
    final title = _titleWithScripts(
      nativeTitle: nativeTitle,
      transliteratedTitle: transliteratedTitle,
    );
    final translator = (info.translator ?? '').trim();
    final edition = (info.edition ?? '').trim();
    final rev = (info.revision ?? '').trim();
    final source = info.source.trim();
    final attribution = info.attribution.trim();
    final container = [
      'CrispFolio',
      'edition ${info.id}',
      if (source.isNotEmpty) rev.isEmpty ? source : '$source (rev. $rev)',
      if (baseUrl != null && baseUrl.trim().isNotEmpty) portableLink(baseUrl: baseUrl),
    ].join(', ');
    final parts = <String>[
      if (author.isNotEmpty) _ensurePeriod(author),
      _ensurePeriod(title),
      if (translator.isNotEmpty) _ensurePeriod('Translated by $translator'),
      if (edition.isNotEmpty) _ensurePeriod(edition),
      _ensurePeriod(container),
      _ensurePeriod(attribution.isEmpty ? info.licence.id : '${info.licence.id}; $attribution'),
    ];
    return parts.join(' ');
  }

  /// Portable deep link targeting this exact edition and passage reference (`PARITY-06`).
  String portableLink({String baseUrl = 'https://crispstrobe.github.io/CrispFolio'}) {
    final cleanBase = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final ed = Uri.encodeComponent(info.id);
    final start = Uri.encodeComponent(firstRef);
    final suffix = firstRef == lastRef ? '' : '?end=${Uri.encodeComponent(lastRef)}';
    return '$cleanBase/#/read/$ed/$start$suffix';
  }

  /// Self-attributing portable link pairing the deep link with edition, source,
  /// revision, licence, and attribution metadata (`PARITY-06`).
  String attributedLink({String baseUrl = 'https://crispstrobe.github.io/CrispFolio'}) =>
      '$reference\n'
      '${portableLink(baseUrl: baseUrl)}\n'
      'Source: ${info.source}${info.revision == null ? '' : ' (revision ${info.revision})'}\n'
      '${info.licence.id}; ${info.attribution}';

  /// Parses a portable CrispFolio reader link (full URL, hash fragment, or
  /// `/read/<edition>/<ref>` path) into exact edition and passage identifiers.
  static ({String edition, String ref, String? endRef})? parsePortableLink(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final routeStr = uri.fragment.startsWith('/')
        ? uri.fragment
        : (uri.path.startsWith('/read/') ? uri.path : '');
    if (routeStr.isEmpty) return null;
    final route = Uri.tryParse(routeStr);
    if (route == null) return null;
    final segments = route.pathSegments;
    if (segments.length < 3 || segments[0] != 'read') return null;
    final edition = segments[1].trim();
    final ref = segments.sublist(2).join('/').trim();
    if (edition.isEmpty || ref.isEmpty) return null;
    final end = (route.queryParameters['end'] ?? uri.queryParameters['end'])?.trim();
    return (edition: edition, ref: ref, endRef: (end == null || end.isEmpty) ? null : end);
  }

  Map<String, Object?> toJson({String? nativeTitle, String? transliteratedTitle}) => {
    'editionId': info.id,
    'edition': info.toJson(),
    'source': info.source,
    if (info.revision != null) 'sourceVersion': info.revision,
    'licence': info.licence.id,
    'attribution': info.attribution,
    'ref': firstRef,
    if (firstRef != lastRef) 'endRef': lastRef,
    'reference': reference,
    'portableLink': portableLink(),
    'text': text,
    if (printedPlace != null) 'printedPlace': printedPlace,
    'pageEvidence': pageEvidence.toJson(),
    'styles': {
      'chicagoNote': format(
        CitationStyle.chicagoNote,
        nativeTitle: nativeTitle,
        transliteratedTitle: transliteratedTitle,
      ),
      'chicagoBibliography': format(
        CitationStyle.chicagoBibliography,
        nativeTitle: nativeTitle,
        transliteratedTitle: transliteratedTitle,
      ),
      'mlaInText': format(CitationStyle.mlaInText),
      'mlaWorksCited': format(
        CitationStyle.mlaWorksCited,
        nativeTitle: nativeTitle,
        transliteratedTitle: transliteratedTitle,
      ),
    },
    'markers': [
      for (final m in marks) {'reference': m.reference, 'unit': m.unit, 'evidence': m.evidence},
    ],
  };
}

/// Interprets an indexed page marker for both citations and catalogue counts.
({String label, bool isScan, String? printedLabel})? pageAnnotationLocator(
  Map<String, String> data,
) {
  final n = data['n']?.trim() ?? '';
  if (n.isEmpty) return null;
  final vol = (data['vol'] ?? data['volume'] ?? '').trim();
  final isScan = _isScanPageAnnotation(data, n);
  final scan = data['scan']?.trim() ?? '';
  final locator = isScan && scan.isNotEmpty ? scan : n;
  final label = vol.isEmpty ? locator : 'vol. $vol, $locator';
  final printed = data['printed_folio']?.trim() ?? '';
  return (
    label: label,
    isScan: isScan,
    printedLabel: !isScan ? label : (printed.isEmpty ? null : printed),
  );
}

bool _isScanPageAnnotation(Map<String, String> data, String rawN) {
  if (const ['image', 'canvas', 'iiif', 'scan'].any(data.containsKey)) return true;
  final kind = (data['kind'] ?? data['unit'] ?? '').trim().toLowerCase();
  if (kind == 'scan' || kind == 'image' || kind == 'canvas') return true;
  final lower = rawN.toLowerCase();
  return lower.startsWith('scan:') || lower.startsWith('canvas:') || lower.startsWith('img:');
}

CitationPageEvidence _classifyPageEvidence({
  required PackInfo info,
  required String firstRef,
  required String lastRef,
  required String? printedPlace,
  required List<String> printLabels,
  required List<String> scanLabels,
}) {
  if (printLabels.isNotEmpty) {
    return CitationPageEvidence(
      kind: CitationLocationKind.editionPrintPage,
      labels: List<String>.unmodifiable(printLabels),
      verifiedPrintPagination: true,
    );
  }
  if (scanLabels.isNotEmpty) {
    return CitationPageEvidence(
      kind: CitationLocationKind.scanImage,
      labels: List<String>.unmodifiable(scanLabels),
      verifiedPrintPagination: false,
      omissionReason:
          'Only facsimile scan/image identifiers are attested for this passage; printed edition '
          'pagination is omitted.',
    );
  }
  if (printedPlace != null && printedPlace.trim().isNotEmpty) {
    return CitationPageEvidence(
      kind: CitationLocationKind.editionPrintPage,
      labels: List<String>.unmodifiable([printedPlace.trim()]),
      verifiedPrintPagination: true,
    );
  }
  final range = firstRef == lastRef ? firstRef : '$firstRef–$lastRef';
  final refs = info.references.trim().toLowerCase();
  const syntheticSchemes = {'', 'plain', 'numbers', 'chunks', 'paragraphs'};
  if (isWrootReading(info) || syntheticSchemes.contains(refs)) {
    return CitationPageEvidence(
      kind: CitationLocationKind.syntheticSegment,
      labels: List<String>.unmodifiable([range]),
      verifiedPrintPagination: false,
      omissionReason:
          'No verified print-edition page mapping exists for this passage; citing edition-local '
          'synthetic segmentation instead.',
    );
  }
  return CitationPageEvidence(
    kind: CitationLocationKind.canonicalPassage,
    labels: List<String>.unmodifiable([range]),
    verifiedPrintPagination: false,
    omissionReason:
        'No verified print-edition page mapping exists for this passage; citing canonical '
        'passage reference instead.',
  );
}

String _ensurePeriod(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.endsWith('.') || trimmed.endsWith('?') || trimmed.endsWith('!')) {
    return trimmed;
  }
  return '$trimmed.';
}

/// Inverts Western "First Last" names for bibliographies while preserving
/// mononyms ("Aristotle", "Plato"), Arabic/Hebrew nasab/nisba names
/// ("Ibn Sina", "al-Ghazali", "Judah ben Samuel"), and already-inverted names.
String _invertAuthorName(String name) {
  if (name.isEmpty || name.contains(',')) return name;
  final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.length < 2) return name;
  const nonInvertedMarkers = {'ibn', 'bin', 'ben', 'bar', 'abu', 'abū', 'al-', 'of', 'de', 'von'};
  final lower = name.toLowerCase();
  if (parts.any((p) => nonInvertedMarkers.contains(p.toLowerCase())) ||
      lower.startsWith('al-') ||
      lower.startsWith('pseudo-') ||
      lower.startsWith('ps.')) {
    return name;
  }
  final surname = parts.last;
  final given = parts.sublist(0, parts.length - 1).join(' ');
  return '$surname, $given';
}

String _shortAuthorSurname(String name) {
  if (name.contains(',')) return name.split(',').first.trim();
  final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.length < 2) return name;
  const keepFull = {'ibn', 'bin', 'ben', 'bar', 'abu', 'abū', 'of'};
  if (parts.any((p) => keepFull.contains(p.toLowerCase())) ||
      name.toLowerCase().startsWith('al-')) {
    return name;
  }
  return parts.last;
}
