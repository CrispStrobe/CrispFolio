import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart' show Licence, PackInfo;
import 'package:folio_import/folio_import.dart' show importAlto;
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'library.dart' show UserError;
import 'ocr_service.dart' show detectImageMediaType;
import 'services.dart';

part 'historical_batch.dart';

/// Default OCR model for the two-pass historical transcription pipeline.
const defaultLlmOcrModel = 'qwen/qwen3-vl-235b-a22b-instruct';

/// Default page-grounded review model for the two-pass historical pipeline.
const defaultLlmReviewModel = 'deepseek/deepseek-v4.1-flash-1214';

const _blockTypes = {'heading', 'paragraph', 'footnote', 'quote', 'list', 'other'};

/// A structured block on a transcribed page.
class HistoricalOcrBlock {
  const HistoricalOcrBlock({required this.type, required this.lines, this.marker});

  final String type;
  final List<String> lines;
  final String? marker;

  /// Lines including the footnote marker, for display and line-level consumers.
  List<String> get fullLines {
    final mark = marker;
    if (mark == null || mark.isEmpty || lines.isEmpty) return lines;
    if (lines.first == mark || lines.first.startsWith('$mark ')) {
      return lines;
    }
    return ['$mark ${lines.first}', ...lines.skip(1)];
  }

  Map<String, Object?> toJson() => {
    'type': type,
    'lines': lines,
    if (marker != null) 'marker': marker,
  };
}

/// One page as structured diplomatic transcription and reading text.
class HistoricalOcrPage {
  const HistoricalOcrPage({required this.blocks, this.printedPage, this.runningHeader});

  final String? printedPage;
  final String? runningHeader;
  final List<HistoricalOcrBlock> blocks;

  /// Literal diplomatic text, preserving long s and printed line breaks.
  String get diplomaticText {
    final parts = <String>[];
    if (printedPage != null) parts.add(printedPage!);
    if (runningHeader != null) parts.add(runningHeader!);
    for (final block in blocks) {
      parts.add(block.fullLines.join('\n'));
    }
    return parts.join('\n\n');
  }

  /// Body blocks only, without page number/running header.
  String get bodyText => blocks.map((b) => b.fullLines.join('\n')).join('\n\n');

  /// Long-s-normalised, dehyphenated reading text.
  String get readingText {
    final parts = <String>[];
    if (printedPage != null) parts.add(printedPage!);
    if (runningHeader != null) parts.add(runningHeader!);
    for (final block in blocks) {
      final text = _readingLines(block.fullLines);
      if (text.isEmpty) continue;
      parts.add(text);
    }
    return parts.join('\n\n');
  }

  Map<String, Object?> toJson() => {
    'printed_page': printedPage,
    'running_header': runningHeader,
    'blocks': [for (final b in blocks) b.toJson()],
  };
}

class HistoricalOcrChange {
  const HistoricalOcrChange({
    required this.kind,
    required this.before,
    required this.after,
    required this.reason,
  });

  final String kind, before, after, reason;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'before': before,
    'after': after,
    'reason': reason,
  };
}

class HistoricalOcrReview {
  const HistoricalOcrReview({required this.confidence, required this.changes, required this.notes});

  final String confidence;
  final List<HistoricalOcrChange> changes;
  final List<String> notes;

  Map<String, Object?> toJson() => {
    'confidence': confidence,
    'changes': [for (final c in changes) c.toJson()],
    'notes': notes,
  };
}

/// Complete result of the two-pass LLM OCR pipeline for one page scan.
class HistoricalOcrResult {
  const HistoricalOcrResult({
    this.draft,
    required this.page,
    required this.review,
    required this.ocrModel,
    required this.reviewModel,
    required this.passesUsed,
  });

  final HistoricalOcrPage? draft;
  final HistoricalOcrPage page;
  final HistoricalOcrReview review;
  final String ocrModel, reviewModel;
  final int passesUsed;

  /// Literal diplomatic text to insert in an editor or raw OCR layer.
  String get diplomaticText => page.diplomaticText;

  /// Long-s-normalised reading text.
  String get readingText => page.readingText;

  Map<String, Object?> toJson() => {
    'schema_version': 1,
    if (draft != null) 'draft': draft!.toJson(),
    'page': page.toJson(),
    'review': review.toJson(),
    'ocr_model': ocrModel,
    'review_model': reviewModel,
    'passes_used': passesUsed,
  };

  /// Converts the structured page into the diplomatic HTR representation used
  /// by `folio transcribe` and `.folio` pack import.
  HtrPageResult toHtrPageResult() {
    final regions = <HtrRegion>[];
    final lines = <HtrLine>[];
    var blockIndex = 0, lineIndex = 0;
    for (final block in page.blocks) {
      blockIndex++;
      final regionId = 'b$blockIndex';
      final regionType = switch (block.type) {
        'heading' => 'Heading',
        'footnote' => 'Footnote',
        'quote' => 'Quote',
        _ => 'MainZone',
      };
      regions.add(
        HtrRegion(id: regionId, type: regionType, bbox: const [], polygon: const [], score: 1.0),
      );
      for (final line in block.fullLines) {
        lineIndex++;
        lines.add(
          HtrLine(
            id: '$regionId-l$lineIndex',
            type: 'default',
            regionId: regionId,
            column: 0,
            baseline: const [],
            boundary: const [],
            bbox: const [],
            score: 1.0,
            text: line,
            confidence: 1.0,
          ),
        );
      }
    }
    return HtrPageResult(
      width: 0,
      height: 0,
      regions: regions,
      lines: lines,
      recognizer: 'Qwen3-VL-235B + DeepSeek V4.1 Flash',
    );
  }
}

final _wordSplit = RegExp(r'\p{L}[⸗=¬-]$', unicode: true);
final _letterStart = RegExp(r'^\p{L}', unicode: true);
final _upperStart = RegExp(r'^\p{Lu}', unicode: true);
final _elision = RegExp(r'^(?:und|oder|bzw|bis)(?![\p{L}\p{N}_])', unicode: true);
final _spacing = RegExp(r'\s+');

bool _joinSplit(String left, String right) =>
    _wordSplit.hasMatch(left) && _letterStart.hasMatch(right) && !_elision.hasMatch(right);

String _readingLines(List<String> lines) {
  final parts = <String>[];
  for (final raw in lines) {
    final line = raw.replaceAll(_spacing, ' ').trim();
    if (line.isEmpty) continue;
    if (parts.isNotEmpty && _joinSplit(parts.last, line)) {
      final left = parts.removeLast();
      parts.add(left.substring(0, left.length - 1));
      if (_upperStart.hasMatch(line)) parts.add('-');
    } else if (parts.isNotEmpty) {
      parts.add(' ');
    }
    parts.add(line);
  }
  return parts.join().replaceAll('ſ', 's');
}

/// Bridge only explicit paragraph splits on consecutive printed pages.
String historicalReading(Iterable<HistoricalOcrPage> pages) =>
    historicalParagraphs(pages).map((p) => p.text).join('\n\n');

/// The start of each paragraph in the flattened sequence of diplomatic lines.
List<({int line, String text})> historicalParagraphs(Iterable<HistoricalOcrPage> pages) {
  final groups = <List<String>>[];
  int? previous;
  String? lastType;
  for (final page in pages) {
    final number = int.tryParse(page.printedPage ?? '');
    for (final (i, block) in page.blocks.indexed) {
      final lines = block.fullLines;
      if (i == 0 &&
          previous != null &&
          number == previous + 1 &&
          lastType == 'paragraph' &&
          block.type == 'paragraph' &&
          groups.last.isNotEmpty &&
          lines.isNotEmpty &&
          _joinSplit(groups.last.last, lines.first)) {
        groups.last.addAll(lines);
      } else {
        groups.add([...lines]);
      }
      lastType = block.type;
    }
    previous = page.blocks.isEmpty ? null : number;
  }
  var line = 0;
  final result = <({int line, String text})>[];
  for (final group in groups) {
    result.add((line: line, text: _readingLines(group)));
    line += group.length;
  }
  return result;
}

Map<String, Object?>? _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return {for (final e in value.entries) '${e.key}': e.value};
  return null;
}

List<String> _normaliseLines(Object? raw) {
  final lines = <String>[];
  void add(Object? item) {
    if (item is List) {
      for (final child in item) {
        add(child);
      }
      return;
    }
    final text = item == null ? '' : '$item';
    for (final rawLine in text.replaceAll('\r', '').replaceAll('\t', ' ').split('\n')) {
      final line = rawLine.replaceAll(RegExp(r' +$'), '').trim();
      if (line.isNotEmpty) lines.add(line);
    }
  }

  if (raw is String) {
    add(raw);
  } else if (raw is List) {
    for (final item in raw) {
      add(item);
    }
  } else if (raw != null) {
    throw const FormatException('block.lines must be a list of strings');
  }
  return lines;
}

HistoricalOcrPage _normalisePage(Object? raw) {
  final wrapper = _asMap(raw);
  if (wrapper == null) throw const FormatException('page payload must be a JSON object');
  final page = _asMap(wrapper['page']) ?? wrapper;
  final printedRaw = page['printed_page'];
  final printed = printedRaw == null || '$printedRaw'.trim().isEmpty ? null : '$printedRaw'.trim();
  final headerRaw = page['running_header'];
  final header = headerRaw == null || '$headerRaw'.trim().isEmpty ? null : '$headerRaw'.trim();
  final rawBlocks = page['blocks'];
  if (rawBlocks is! List) throw const FormatException('page.blocks must be a list');
  final blocks = <HistoricalOcrBlock>[];
  for (final item in rawBlocks) {
    final block = _asMap(item);
    if (block == null) throw const FormatException('each block must be an object');
    final type = '${block['type'] ?? 'paragraph'}'.trim().toLowerCase();
    final lines = _normaliseLines(block['lines']);
    var marker = block['marker'] == null ? null : '${block['marker']}'.trim();
    if (marker != null && marker.isEmpty) marker = null;
    if (type == 'footnote' && marker == null && lines.isNotEmpty) {
      final match = RegExp(r'^(\*+|†+|‡+|\d{1,3}[.)]?|[a-z][.)])\s+(.*)$').firstMatch(lines.first);
      if (match != null) {
        marker = match.group(1);
        lines[0] = match.group(2)!.trim();
      }
    }
    if (marker != null && lines.isNotEmpty && lines.first.startsWith('$marker ')) {
      lines[0] = lines.first.substring(marker.length + 1).trim();
    }
    blocks.add(
      HistoricalOcrBlock(type: type.isEmpty ? 'paragraph' : type, lines: lines, marker: marker),
    );
  }
  return HistoricalOcrPage(printedPage: printed, runningHeader: header, blocks: blocks);
}

HistoricalOcrReview _normaliseReview(Object? raw) {
  final wrapper = _asMap(raw);
  // Keep the canonical field authoritative even if it is malformed.
  final container = wrapper != null && wrapper.containsKey('review')
      ? wrapper
      : _asMap(wrapper?['page']);
  final review = _asMap(container?['review']);
  if (review == null) {
    return const HistoricalOcrReview(
      confidence: 'unknown',
      changes: [],
      notes: ['review object missing'],
    );
  }
  final confidenceRaw = '${review['confidence'] ?? 'unknown'}'.trim().toLowerCase();
  final confidence = const {'high', 'medium', 'low'}.contains(confidenceRaw)
      ? confidenceRaw
      : 'unknown';
  final changes = <HistoricalOcrChange>[];
  if (review['changes'] case final List<Object?> list) {
    for (final item in list) {
      final change = _asMap(item);
      if (change == null) continue;
      changes.add(
        HistoricalOcrChange(
          kind: '${change['kind'] ?? 'character'}',
          before: '${change['before'] ?? ''}',
          after: '${change['after'] ?? ''}',
          reason: '${change['reason'] ?? ''}',
        ),
      );
    }
  }
  final notes = <String>[];
  if (review['notes'] case final List<Object?> list) {
    for (final note in list) {
      final text = '$note'.trim();
      if (text.isNotEmpty) notes.add(text);
    }
  }
  return HistoricalOcrReview(confidence: confidence, changes: changes, notes: notes);
}

List<String> _validateReview(HistoricalOcrReview review) =>
    const {'high', 'medium', 'low'}.contains(review.confidence)
    ? const []
    : const ['review object missing or confidence invalid'];

List<String> _validatePage(
  HistoricalOcrPage page, {
  String? expectedPrintedPage,
  bool fraktur = false,
}) {
  final errors = <String>[];
  if (expectedPrintedPage != null && page.printedPage != expectedPrintedPage) {
    errors.add('Expected printed page $expectedPrintedPage, received ${page.printedPage}');
  }
  if (fraktur) {
    final body = page.bodyText;
    if (body.length >= 500 && 's'.allMatches(body).length >= 10 && !body.contains('ſ')) {
      errors.add('No long ſ in a full Fraktur page. Check medial s against the scan.');
    }
  }
  if (page.printedPage == 'NNN') {
    errors.add('printed_page is still the prompt placeholder NNN');
  }
  if (page.blocks.isEmpty) {
    errors.add('page must contain at least one text block');
    return errors;
  }
  var total = 0;
  for (var i = 0; i < page.blocks.length; i++) {
    final block = page.blocks[i];
    if (!_blockTypes.contains(block.type)) {
      errors.add('block ${i + 1}: invalid type ${block.type}');
    }
    if (block.lines.isEmpty) {
      errors.add('block ${i + 1}: empty or missing lines');
    }
    for (var j = 0; j < block.lines.length; j++) {
      final line = block.lines[j];
      if (line.trim().isEmpty) errors.add('block ${i + 1} line ${j + 1}: empty line');
      if (line.contains('\n') || line.contains('\r')) {
        errors.add('block ${i + 1} line ${j + 1}: line contains a newline');
      }
      if (line.contains('```')) {
        errors.add('block ${i + 1} line ${j + 1}: markdown fence leaked into text');
      }
      if (RegExp(r'<\s*/?\s*(?:TEI|xml|alto)\b', caseSensitive: false).hasMatch(line)) {
        errors.add('block ${i + 1} line ${j + 1}: markup leaked into text');
      }
      total += line.length;
    }
  }
  if (total == 0) errors.add('page contains no text');
  return errors;
}

Map<String, Object?>? _tryJsonObject(String candidate) {
  try {
    final decoded = jsonDecode(candidate);
    if (decoded is Map) return decoded.cast<String, Object?>();
  } on FormatException {
    return null;
  }
  return null;
}

/// Extracts the first JSON object from a model reply, tolerating code fences.
Map<String, Object?> extractOcrJsonObject(String text) {
  final cleaned = text.replaceFirst('\ufeff', '').trim();
  if (cleaned.isEmpty) throw const FormatException('empty model response');
  final whole = _tryJsonObject(cleaned);
  if (whole != null) return whole;
  final candidates = <String>[
    for (final m in RegExp(
      r'```(?:json)?\s*([\s\S]*?)```',
      caseSensitive: false,
    ).allMatches(cleaned))
      m.group(1)!.trim(),
    cleaned,
  ];
  for (final candidate in candidates) {
    var depth = 0;
    var inString = false;
    var escaped = false;
    int? start;
    for (var i = 0; i < candidate.length; i++) {
      final code = candidate.codeUnitAt(i);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (code == 0x5c) {
          escaped = true;
        } else if (code == 0x22) {
          inString = false;
        }
        continue;
      }
      if (code == 0x22) {
        inString = true;
      } else if (code == 0x7b) {
        if (depth == 0) start = i;
        depth++;
      } else if (code == 0x7d) {
        depth--;
        if (depth == 0 && start != null) {
          final parsed = _tryJsonObject(candidate.substring(start, i + 1));
          if (parsed != null) return parsed;
          start = null;
        }
        if (depth < 0) break;
      }
    }
  }
  throw const FormatException('no valid JSON object found in model response');
}

String _ocrPrompt(String language, String title, String ref, String context, bool fraktur) {
  final where = [
    if (title.trim().isNotEmpty) title.trim(),
    if (ref.trim().isNotEmpty) 'passage ${ref.trim()}',
    'language $language',
  ].join(', ');
  return '''
You are transcribing one scanned document page for a diplomatic scholarly edition.
Transcribe the attached page image completely and exactly, in its original language and spelling ($where).
Page context: $context

Rules:
- Preserve the original orthography, capitalisation, punctuation, umlauts/ß, ligatures, and historical long s (ſ) exactly as printed. Never modernise or normalise.
${fraktur ? '- This book is set in Fraktur. Transcribe the printed medial long s as ſ, never as s or f. A Fraktur page with no ſ in its transcription is almost certainly wrong: words such as "dieſe", "Geſchichte", "Chriſtentum", "ſeiner", "ſind" and "ſich" use ſ where printed.' : '- Follow the script on this page. Never introduce long ſ or other historical forms unless visible.'}
- Preserve printed line breaks. Each item in a block's "lines" array must be one printed line; do not wrap or merge lines.
- Preserve printed line-end hyphens / break marks exactly as printed (⸗, =, or -) at the end of the line. Never drop a line-end hyphen and never carry letters across the line break.
- Read Fraktur/antiqua letterforms carefully, especially r vs e, f vs ſ, s vs ſ, c vs e, and ligatures. Do not split or merge printed words across lines.
- Do not translate, summarise, expand abbreviations, add commentary, or output markdown/code fences.
- Put the printed page number in "printed_page" (not the filename or a file leaf number). Never copy the placeholder "NNN" or any example value; read the number printed on this image. If no printed number is visible, use null.
- Put a running header in "running_header" if one is printed at the top; otherwise use null.
- Never drop a capital letter at the start of a line or paragraph, and never omit a printed letter or punctuation mark.
- In Fraktur/antiqua, check f (crossbar through the stem) versus long s ſ (no crossbar), and capital Z versus J, r versus e, and c versus e, especially at line starts.
- Classify each region: "heading" for chapter/section headings such as "I.", "Aeuſſere Geſchichte ...", "§. 180."; "paragraph" for body paragraphs; "footnote" for text at the bottom of the page; "quote" for indented quotations; "other" only if none fits.
- For footnotes put the printed marker in "marker" (e.g. "*") and do NOT repeat the marker at the start of the first line. Keep footnote markers that occur in body lines exactly as printed.
- Follow reading order from top to bottom. Include footnotes after the body text. Never omit or silently repair text; if a glyph is unclear, transcribe the best reading rather than dropping it.

Return ONLY one valid JSON object matching this schema (no markdown, no code fences, no commentary):
{
  "schema_version": 1,
  "page": {
    "printed_page": "NNN",
    "running_header": null,
    "blocks": [
      {"type": "heading", "lines": ["I.", "Aeuſſere Geſchichte des Chriſtentums.", "§. 180."]},
      {"type": "paragraph", "lines": ["exact printed line one", "exact printed line two"]},
      {"type": "footnote", "marker": "*", "lines": ["exact footnote line one", "exact footnote line two"]}
    ]
  }
}
''';
}

String _reviewPrompt(String language, String title, String ref, HistoricalOcrPage draft) {
  final draftJson = const JsonEncoder.withIndent('  ').convert(draft.toJson());
  return '''
You are the final LLM reviewer for a diplomatic OCR transcription of one scanned historical page.
The attached image is authoritative. Compare the entire draft below against the image line by line and correct every error.
Language: $language${title.trim().isEmpty ? '' : '; work: ${title.trim()}'}${ref.trim().isEmpty ? '' : '; passage: ${ref.trim()}'}

Check especially:
- missed, duplicated, or altered characters and words;
- long s (ſ) versus s, and f versus ſ (f has a crossbar, ſ does not); umlauts and ß;
- punctuation and printed line-end hyphens (⸗, =, -); never drop a line-end hyphen or move letters across a line break; do not add or remove commas/periods;
- printed page number, running header, headings, paragraph boundaries, footnote markers and footnote text; never copy a placeholder page number from the prompt;
- line breaks and block order/classification; Fraktur/antiqua letters r vs e, s vs ſ, capital Z vs J, and capital letters at line starts.

Preserve the original historical spelling exactly. Never modernise or silently regularise. For example, keep printed forms such as "beyde", "Aeuſſere" / "Aeußere", "Conſtruction", "Litteratur", and "Schiefem" if that is what the image shows. Do not turn long s into s or f, and do not expand abbreviations. If the draft has no long ſ on a Fraktur page, restore every printed medial long s (ſ) throughout the page. Keep each printed line in its own "lines" item. Keep footnote markers in "marker" and do not repeat them at the start of the first line. Return the complete corrected page, not a diff.

Keep the response compact and valid JSON:
- Put the complete corrected page first.
- List at most 20 substantive changes in "review.changes" (group repeated fixes); never include no-op entries where before equals after.
- Do not repeat identical reason text or pad the list.

Return ONLY one valid JSON object matching this schema (no markdown, no code fences, no commentary):
{
  "schema_version": 1,
  "page": {
    "printed_page": "NNN",
    "running_header": null,
    "blocks": [
      {"type": "heading", "lines": ["..."]},
      {"type": "paragraph", "lines": ["..."]},
      {"type": "footnote", "marker": "*", "lines": ["..."]}
    ]
  },
  "review": {
    "confidence": "high",
    "changes": [
      {"kind": "long_s|character|word|line|structure|punctuation|orthography", "before": "...", "after": "...", "reason": "..."}
    ],
    "notes": []
  }
}

If there are no corrections, use an empty "changes" list and "notes" list. Use confidence "high", "medium", or "low".

DRAFT:
$draftJson
''';
}

String _repairPrompt(List<String> errors, Object? previous) {
  final prev = previous == null ? '' : const JsonEncoder.withIndent('  ').convert(previous);
  return '''
The previous review did not pass structural validation. Fix the output against the attached page image and return the same JSON schema only.
Validation errors:
${errors.map((e) => '- $e').join('\n')}

Previous review JSON:
$prev
''';
}

Future<(Map<String, Object?>, String)> _callJsonModel(
  TranslationService service, {
  required String model,
  required String prompt,
  required Uint8List imageBytes,
  required String mediaType,
  String? reasoningEffort,
  http.Client? client,
  int maxTokens = 12288,
}) async {
  Object? lastError;
  var attemptPrompt = prompt;
  for (var attempt = 0; attempt < 2; attempt++) {
    final text = await service.completeVisionPrompt(
      model: model,
      prompt: attemptPrompt,
      imageBytes: imageBytes,
      mediaType: mediaType,
      reasoningEffort: reasoningEffort,
      maxTokens: maxTokens,
      jsonMode: true,
      client: client,
    );
    try {
      return (extractOcrJsonObject(text), text);
    } on FormatException catch (e) {
      lastError = e;
      attemptPrompt =
          '$prompt\n\nIMPORTANT: Your previous response was not valid JSON. Return ONLY one valid JSON object as specified; no prose or code fences.';
    }
  }
  throw UserError('The LLM OCR model returned invalid JSON: $lastError');
}

/// Runs the two-pass historical OCR pipeline on [imageBytes]:
/// 1. Qwen3-VL-235B structured diplomatic page OCR.
/// 2. DeepSeek V4.1 Flash page-grounded LLM review (image + draft, with
///    reasoning disabled), plus a third repair pass only if validation fails.
///
/// [service] is the user's configured OpenAI-compatible translation service;
/// its address and key are used while [ocrModel] and [reviewModel] select the
/// two models. No human review is involved.
Future<HistoricalOcrResult> ocrWithLlmPipeline(
  TranslationService service,
  Uint8List imageBytes, {
  required String language,
  String title = '',
  String ref = '',
  String context = '',
  String ocrModel = defaultLlmOcrModel,
  String reviewModel = defaultLlmReviewModel,
  http.Client? client,
  int maxTokens = 12288,
  String? expectedPrintedPage,
  bool fraktur = false,
  void Function(int pass, String stage)? onProgress,
}) async {
  if (!service.supportsLlmOcr) {
    throw UserError(
      'Two-pass LLM OCR needs an OpenAI-compatible service such as OpenRouter, OpenAI or Ollama in Settings.',
    );
  }
  final mediaType = detectImageMediaType(imageBytes);
  onProgress?.call(1, 'ocr');
  final (draftRaw, _) = await _callJsonModel(
    service,
    model: ocrModel,
    prompt: _ocrPrompt(language, title, ref, context, fraktur),
    imageBytes: imageBytes,
    mediaType: mediaType,
    client: client,
    maxTokens: maxTokens,
  );
  final draftPage = _normalisePage(draftRaw);

  onProgress?.call(2, 'review');
  final (reviewedRaw, _) = await _callJsonModel(
    service,
    model: reviewModel,
    prompt: _reviewPrompt(language, title, ref, draftPage),
    imageBytes: imageBytes,
    mediaType: mediaType,
    reasoningEffort: 'none',
    client: client,
    maxTokens: maxTokens,
  );
  var finalPage = _normalisePage(reviewedRaw);
  var review = _normaliseReview(reviewedRaw);
  var errors = [
    ..._validatePage(finalPage, expectedPrintedPage: expectedPrintedPage, fraktur: fraktur),
    ..._validateReview(review),
  ];
  var passes = 2;

  if (errors.isNotEmpty) {
    onProgress?.call(3, 'repair');
    final (repairedRaw, _) = await _callJsonModel(
      service,
      model: reviewModel,
      prompt: _repairPrompt(errors, reviewedRaw),
      imageBytes: imageBytes,
      mediaType: mediaType,
      reasoningEffort: 'none',
      client: client,
      maxTokens: maxTokens,
    );
    finalPage = _normalisePage(repairedRaw);
    review = _normaliseReview(repairedRaw);
    errors = [
      ..._validatePage(finalPage, expectedPrintedPage: expectedPrintedPage, fraktur: fraktur),
      ..._validateReview(review),
    ];
    passes = 3;
  }
  if (errors.isNotEmpty) {
    throw UserError('Two-pass LLM OCR validation failed: ${errors.join('; ')}');
  }
  return HistoricalOcrResult(
    draft: draftPage,
    page: finalPage,
    review: review,
    ocrModel: ocrModel,
    reviewModel: reviewModel,
    passesUsed: passes,
  );
}

/// [HtrEngine] adapter for `folio transcribe --engine=llm` with resumable
/// caching and diplomatic `.folio` pack construction.
class LlmHtrEngine implements HtrEngine {
  LlmHtrEngine({
    required this.service,
    this.ocrModel = defaultLlmOcrModel,
    this.reviewModel = defaultLlmReviewModel,
    this.language = 'de',
    this.title = '',
    this.context = '',
    this.httpClient,
    this.onProgress,
  });

  final TranslationService service;
  final String ocrModel, reviewModel, language, title, context;
  final http.Client? httpClient;
  final void Function(int pass, String stage)? onProgress;

  /// Everything that changes the transcription text, for `transcribe` caching.
  String get cacheTag => 'llm|${service.address}|$ocrModel|$reviewModel|$language|$title|$context';

  @override
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    final result = await ocrWithLlmPipeline(
      service,
      imageBytes,
      language: language,
      title: title,
      context: context,
      ocrModel: ocrModel,
      reviewModel: reviewModel,
      client: httpClient,
      onProgress: onProgress,
    );
    return result.toHtrPageResult();
  }
}
