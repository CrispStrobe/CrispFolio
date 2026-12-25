import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'folder.dart';
import 'library.dart';
import 'machine.dart' show repeatsItself;
import 'services.dart';

/// How [expandManuscript] derives an edition layer from a diplomatic pack.
enum ExpansionMode {
  /// Expand scribal abbreviations (nasal macrons/tildes, nomina sacra,
  /// Tironian notes, contraction signs) while preserving historical orthography.
  expand,

  /// Produce a normalised reading edition (expand abbreviations and regularise
  /// spelling/punctuation) while keeping the diplomatic pack immutable.
  normalize,
}

/// What [expandManuscript] re-runs when cached expansion state already exists.
enum ExpandRedoMode {
  /// Reuse cached passages unchanged; expand only missing passages.
  nothing,

  /// Re-run passages previously flagged as doubtful (plus missing passages).
  doubtful,

  /// Re-expand all selected passages from scratch.
  all,
}

/// Pluggable backend for deriving an expansion / normalisation layer from a
/// diplomatic manuscript pack.
abstract interface class ExpansionBackend {
  /// Provenance credit string recorded in the derived pack's metadata.
  String get credit;

  /// Expands or normalises the requested [passages] of [source], returning one
  /// derived text string per passage in matching order.
  Future<List<String>> expandPassages(Pack source, List<int> passages, ExpansionMode mode);
}

/// Summary returned by [expandManuscript].
class ExpansionSummary {
  const ExpansionSummary({
    required this.sourceId,
    required this.outputId,
    required this.mode,
    required this.passagesTotal,
    required this.passagesExpanded,
    required this.passagesCached,
    required this.doubtfulPassages,
    required this.words,
    required this.statePath,
  });

  final String sourceId;
  final String outputId;
  final ExpansionMode mode;
  final int passagesTotal;
  final int passagesExpanded;
  final int passagesCached;
  final int doubtfulPassages;
  final int words;
  final String statePath;

  Map<String, Object?> toJson() => {
    'source_id': sourceId,
    'output_id': outputId,
    'mode': mode.name,
    'passages_total': passagesTotal,
    'passages_expanded': passagesExpanded,
    'passages_cached': passagesCached,
    'doubtful_passages': doubtfulPassages,
    'words': words,
    'state_path': statePath,
  };
}

final _passageMark = RegExp(r'^[ \t]*\[\[(\d+)\]\]', multiLine: true);

List<String> _parseNumberedReply(String reply, int count) {
  final text = reply.trim();
  final marks = _passageMark.allMatches(text).toList();
  if (count == 1 && marks.length <= 1) {
    final body = text.substring(marks.firstOrNull?.end ?? 0).trim();
    return body.isEmpty ? const [] : [body];
  }
  if (marks.length != count) return const [];
  final out = <String>[];
  for (var i = 0; i < marks.length; i++) {
    if (marks[i].group(1) != '${i + 1}') return const [];
    final end = i + 1 < marks.length ? marks[i + 1].start : text.length;
    out.add(text.substring(marks[i].end, end).trim());
  }
  return out;
}

/// BYOK LLM expansion backend backed by CrispFolio's [TranslationService]
/// (OpenAI, Anthropic Claude, Gemini, Mistral, Ollama, etc.).
class ServiceExpansionBackend implements ExpansionBackend {
  ServiceExpansionBackend(
    this.service, {
    this.batchSize = 12,
    this.client,
  });

  final TranslationService service;
  final int batchSize;
  final http.Client? client;

  @override
  String get credit => service.credit;

  String _systemPrompt(PackInfo info, ExpansionMode mode) {
    final lang = languageName(info.language);
    final task = switch (mode) {
      ExpansionMode.expand =>
        'Expand medieval scribal abbreviations (nasal macrons/tildes, nomina sacra such as '
            'dñs/xps, Tironian notes such as ⁊, contraction signs such as ꝑ/ꝓ/ꝗ, superscripts) '
            'in this $lang diplomatic manuscript transcription. Keep the original word order, '
            'historical orthography (do not modernise u/v or i/j unless clearly required by '
            'an abbreviation), and line boundaries. Do not invent missing words or add commentary.',
      ExpansionMode.normalize =>
        'Produce a clean normalised reading edition of this $lang diplomatic manuscript '
            'transcription: expand medieval scribal abbreviations and regularise historical '
            'spelling and punctuation while keeping the original meaning, word order, and line '
            'boundaries. Do not translate into another language or add commentary.',
    };
    return '$task\n'
        'Reply ONLY with the numbered lines using the exact markers [[1]], [[2]], ... '
        'matching the input order.';
  }

  Future<List<String>> _runChunk(
    http.Client httpClient,
    Pack source,
    List<int> chunk,
    ExpansionMode mode,
  ) async {
    final system = _systemPrompt(source.info, mode);
    final user = StringBuffer();
    for (var i = 0; i < chunk.length; i++) {
      final p = chunk[i];
      user.writeln('[[${i + 1}]] ${source.passageText(p)}');
    }
    final reply = await service.completePrompt(system, user.toString().trim(), client: httpClient);
    final parsed = _parseNumberedReply(reply, chunk.length);
    if (parsed.length == chunk.length && parsed.every((s) => s.isNotEmpty)) {
      return parsed;
    }
    if (chunk.length == 1) {
      return [reply.trim().isNotEmpty ? reply.trim() : source.passageText(chunk.single)];
    }
    final half = chunk.length ~/ 2;
    return [
      ...await _runChunk(httpClient, source, chunk.sublist(0, half), mode),
      ...await _runChunk(httpClient, source, chunk.sublist(half), mode),
    ];
  }

  @override
  Future<List<String>> expandPassages(Pack source, List<int> passages, ExpansionMode mode) async {
    if (passages.isEmpty) return const [];
    final ownClient = client == null;
    final httpClient = client ?? http.Client();
    try {
      final out = <String>[];
      for (var from = 0; from < passages.length; from += batchSize) {
        final end = from + batchSize < passages.length ? from + batchSize : passages.length;
        final chunk = passages.sublist(from, end);
        out.addAll(await _runChunk(httpClient, source, chunk, mode));
      }
      return out;
    } finally {
      if (ownClient) httpClient.close();
    }
  }
}

/// Local semi-diplomatic HTR expansion backend (e.g. `tridis_v2` TrOCR).
///
/// Re-recognizes line crops from the diplomatic pack's `page` and `line`
/// annotations using [recognizer] and writes them to a separate linked pack,
/// leaving the diplomatic base pack untouched.
class HtrExpansionBackend implements ExpansionBackend {
  HtrExpansionBackend(
    this.recognizer, {
    this.cropMode = HtrCropMode.band,
    this.httpClient,
  });

  final HtrLineRecognizer recognizer;
  final HtrCropMode cropMode;
  final http.Client? httpClient;

  @override
  String get credit => recognizer.recognizerName;

  Future<Uint8List> _loadImageBytes(String imageRef) async {
    if (imageRef.startsWith('http://') || imageRef.startsWith('https://')) {
      final own = httpClient == null;
      final c = httpClient ?? http.Client();
      try {
        final r = await c.get(Uri.parse(imageRef));
        if (r.statusCode != 200) {
          throw UserError('Cannot fetch folio image $imageRef (HTTP ${r.statusCode})');
        }
        return r.bodyBytes;
      } finally {
        if (own) c.close();
      }
    }
    final file = File(imageRef);
    if (!file.existsSync()) {
      throw UserError('Folio image not found for local expansion: $imageRef');
    }
    return file.readAsBytes();
  }

  static HtrLine? _lineFromAnnotation(Annotation ann, int index) {
    final rawBox = ann.data['bbox'] ?? ann.data['box'];
    if (rawBox == null || rawBox.isEmpty) return null;
    final parts = rawBox.split(',');
    if (parts.length < 4) return null;
    final x = double.tryParse(parts[0]);
    final y = double.tryParse(parts[1]);
    final w = double.tryParse(parts[2]);
    final h = double.tryParse(parts[3]);
    if (x == null || y == null || w == null || h == null || w <= 0 || h <= 0) return null;

    List<HtrPoint> parsePoints(String? s) {
      if (s == null || s.isEmpty) return const [];
      final pts = <HtrPoint>[];
      for (final pair in s.split(' ')) {
        final xy = pair.split(',');
        if (xy.length != 2) continue;
        final px = double.tryParse(xy[0]);
        final py = double.tryParse(xy[1]);
        if (px != null && py != null) pts.add(HtrPoint(px, py));
      }
      return pts;
    }

    return HtrLine(
      id: ann.data['id'] ?? 'l$index',
      type: 'default',
      regionId: '',
      column: 0,
      baseline: parsePoints(ann.data['baseline']),
      boundary: parsePoints(ann.data['polygon']),
      bbox: [x, y, x + w, y + h],
      score: 1.0,
      text: '',
      confidence: -1.0,
    );
  }

  @override
  Future<List<String>> expandPassages(Pack source, List<int> passages, ExpansionMode mode) async {
    if (passages.isEmpty) return const [];
    // `page` annotations in manuscript packs are point markers (start == end)
    // placed at the first token of each folio.
    final pageAnns = [for (final a in source.annotations) if (a.type == 'page') a]
      ..sort((a, b) => a.start.compareTo(b.start));
    String imageFor(int passage) {
      final start = source.start(passage);
      String found = '';
      for (final pa in pageAnns) {
        if (pa.start <= start) {
          found = pa.data['image'] ?? '';
        } else {
          break;
        }
      }
      return found;
    }

    final byImage = <String, List<(int outIdx, int passage, HtrLine line)>>{};
    final out = [for (final p in passages) source.passageText(p)];

    for (var i = 0; i < passages.length; i++) {
      final p = passages[i];
      final img = imageFor(p);
      if (img.isEmpty) continue;
      Annotation? lineAnn;
      for (final a in source.annotationsOf(p)) {
        if (a.type == 'line') {
          lineAnn = a;
          break;
        }
      }
      if (lineAnn == null) continue;
      final line = _lineFromAnnotation(lineAnn, p);
      if (line == null) continue;
      byImage.putIfAbsent(img, () => []).add((i, p, line));
    }

    for (final MapEntry(key: imageRef, value: entries) in byImage.entries) {
      final bytes = await _loadImageBytes(imageRef);
      final recognized = await recognizer.recognizeLines(
        bytes,
        [for (final e in entries) e.$3],
        cropMode: cropMode,
      );
      for (var k = 0; k < entries.length && k < recognized.length; k++) {
        final text = recognized[k].text.trim();
        if (text.isNotEmpty) {
          out[entries[k].$1] = text;
        }
      }
    }
    return out;
  }
}

/// Checks a derived expansion against its diplomatic source line for obvious
/// failure modes (empty output, repetition loops, extreme length drift).
List<String> checkExpansionDoubts(String diplomatic, String expanded) {
  final reasons = <String>[];
  final src = diplomatic.trim();
  final dst = expanded.trim();
  if (dst.isEmpty) {
    reasons.add('empty');
    return reasons;
  }
  if (repeatsItself.hasMatch(dst)) {
    reasons.add('repeats');
  }
  if (src.length >= 8) {
    final ratio = dst.length / src.length;
    if (ratio < 0.5 || ratio > 3.5) {
      reasons.add('length');
    }
  }
  return reasons;
}

/// Derives an optional, provenance-tagged expansion or normalisation pack from
/// an existing diplomatic pack [sourceId].
///
/// The diplomatic source pack is never mutated. The derived pack is saved under
/// [outputId] (default `<sourceId>-expanded` or `<sourceId>-normalized`) with
/// matching manuscript references (`12ra.1`, etc.) and preserved `page`/`line`
/// coordinate annotations so readers and `folio export --with=` can display
/// diplomatic and expanded text side by side.
Future<ExpansionSummary> expandManuscript(
  FolderLibrary library, {
  required String sourceId,
  required ExpansionBackend backend,
  String? outputId,
  ExpansionMode mode = ExpansionMode.expand,
  ExpandRedoMode redo = ExpandRedoMode.nothing,
  String? folioFilter,
  CancellationToken? cancel,
  void Function(int done, int total)? onProgress,
}) async {
  final source = await library.open(sourceId);
  final outId = outputId ?? '$sourceId-${mode == ExpansionMode.expand ? 'expanded' : 'normalized'}';
  if (outId == sourceId) {
    throw UserError('Output id must differ from diplomatic source pack "$sourceId"');
  }

  final stateDir = Directory('${library.folder.path}/expand_state');
  stateDir.createSync(recursive: true);
  final stateFile = File('${stateDir.path}/$outId.json');

  final cachedText = <String, String>{};
  final cachedDoubts = <String, List<String>>{};
  if (redo != ExpandRedoMode.all && stateFile.existsSync()) {
    final raw = jsonDecode(await stateFile.readAsString()) as Map<String, Object?>;
    final entries = raw['passages'] as Map<String, Object?>? ?? const {};
    for (final MapEntry(:key, :value) in entries.entries) {
      if (value is Map<String, Object?>) {
        final txt = value['text'] as String?;
        if (txt != null) cachedText[key] = txt;
        final d = (value['doubts'] as List<Object?>?)?.cast<String>() ?? const [];
        if (d.isNotEmpty) cachedDoubts[key] = d;
      }
    }
  }

  // Select passages (optionally narrowed by folio prefix such as `1r` or `12r`).
  final selected = <int>[];
  final filterPrefix = folioFilter?.trim();
  for (var p = 0; p < source.passageCount; p++) {
    if (source.end(p) <= source.start(p)) continue;
    final ref = source.refs[p];
    if (filterPrefix != null && filterPrefix.isNotEmpty) {
      if (!ref.startsWith(filterPrefix)) continue;
    }
    selected.add(p);
  }
  if (selected.isEmpty) {
    throw UserError('No passages selected in "$sourceId"');
  }

  final toRun = <int>[];
  var reused = 0;
  for (final p in selected) {
    final ref = source.refs[p];
    final hasCached = cachedText.containsKey(ref);
    final isDoubtful = (cachedDoubts[ref]?.isNotEmpty ?? false);
    final needRun = switch (redo) {
      ExpandRedoMode.all => true,
      ExpandRedoMode.nothing => !hasCached,
      ExpandRedoMode.doubtful => !hasCached || isDoubtful,
    };
    if (needRun) {
      toRun.add(p);
    } else {
      reused++;
    }
  }

  var expandedCount = 0;
  if (toRun.isNotEmpty) {
    cancel?.throwIfCancelled();
    const chunkSize = 24;
    for (var from = 0; from < toRun.length; from += chunkSize) {
      cancel?.throwIfCancelled();
      final end = from + chunkSize < toRun.length ? from + chunkSize : toRun.length;
      final chunk = toRun.sublist(from, end);
      final results = await backend.expandPassages(source, chunk, mode);
      if (results.length != chunk.length) {
        throw UserError('Expansion backend returned ${results.length} results for ${chunk.length} passages');
      }
      for (var i = 0; i < chunk.length; i++) {
        final p = chunk[i];
        final ref = source.refs[p];
        final expanded = results[i].trim();
        final doubts = checkExpansionDoubts(source.passageText(p), expanded);
        cachedText[ref] = expanded.isEmpty ? source.passageText(p) : expanded;
        if (doubts.isEmpty) {
          cachedDoubts.remove(ref);
        } else {
          cachedDoubts[ref] = doubts;
        }
        expandedCount++;
      }
      // Atomic checkpoint after each chunk so interrupted runs resume cleanly.
      final part = File('${stateFile.path}.part');
      final payload = {
        'source_id': sourceId,
        'output_id': outId,
        'mode': mode.name,
        'credit': backend.credit,
        'passages': {
          for (final MapEntry(:key, :value) in cachedText.entries)
            key: {
              'text': value,
              if (cachedDoubts[key] case final d? when d.isNotEmpty) 'doubts': d,
            },
        },
      };
      await part.writeAsString('${const JsonEncoder.withIndent('  ').convert(payload)}\n');
      await part.rename(stateFile.path);
      onProgress?.call(reused + expandedCount, selected.length);
    }
  } else {
    onProgress?.call(reused, selected.length);
  }

  final srcInfo = source.info;
  final modeLabel = mode == ExpansionMode.expand
      ? 'Abbreviation expansion'
      : 'Normalised reading';
  final edition = '$modeLabel (derived from $sourceId, unverified)';
  final attribution = backend.credit.isEmpty
      ? srcInfo.attribution
      : '${srcInfo.attribution}; ${mode.name}: ${backend.credit}';
  final note =
      '$modeLabel derived from diplomatic pack "$sourceId" by ${backend.credit}. '
      'Unverified; compare against the immutable diplomatic base text.';

  final derivedInfo = PackInfo(
    id: outId,
    title: srcInfo.title,
    author: srcInfo.author,
    edition: edition,
    language: srcInfo.language,
    licence: srcInfo.licence,
    attribution: attribution,
    source: srcInfo.source,
    references: srcInfo.references,
    numbering: srcInfo.numbering,
    notes: [
      for (final n in srcInfo.notes) n,
      note,
    ],
  );

  final builder = PackBuilder(derivedInfo);

  // Preserve point-marker `page` annotations and per-line coordinate
  // annotations from the source diplomatic pack so FolioScanView aligns with
  // the expanded pack too.
  final srcPages = [for (final a in source.annotations) if (a.type == 'page') a]
    ..sort((a, b) => a.start.compareTo(b.start));
  final emittedPages = <int>{};

  for (final p in selected) {
    final ref = source.refs[p];
    final text = cachedText[ref] ?? source.passageText(p);
    final tokStart = builder.tokenCount;

    final srcTokStart = source.start(p);
    var pageIdx = -1;
    for (var pi = 0; pi < srcPages.length; pi++) {
      if (srcPages[pi].start <= srcTokStart) {
        pageIdx = pi;
      } else {
        break;
      }
    }
    if (pageIdx >= 0 && emittedPages.add(pageIdx)) {
      builder.annotations.add(Annotation('page', tokStart, tokStart, srcPages[pageIdx].data));
    }

    addPassage(builder, ref, text);
    final tokEnd = builder.tokenCount;

    if (tokEnd > tokStart) {
      // Carry forward `line` coordinates and provenance link to diplomatic source.
      for (final ann in source.annotationsOf(p)) {
        if (ann.type == 'line') {
          builder.annotations.add(
            Annotation('line', tokStart, tokEnd, {
              ...ann.data,
              'derived_from': sourceId,
              'derivation': mode.name,
              if (backend.credit.isNotEmpty) 'by': backend.credit,
            }),
          );
          break;
        }
      }
      if (cachedDoubts[ref] case final doubts? when doubts.isNotEmpty) {
        builder.annotations.add(
          Annotation('doubt', tokStart, tokEnd, {
            'why': doubts.join(' '),
            'text': 'Check ${mode.name} against diplomatic "$sourceId": ${doubts.join(', ')}',
          }),
        );
      }
    }
  }

  final packBytes = builder.build();
  final built = Pack.open(packBytes);
  library.save(outId, packBytes);

  final doubtCount = built.annotations.where((a) => a.type == 'doubt').length;
  return ExpansionSummary(
    sourceId: sourceId,
    outputId: outId,
    mode: mode,
    passagesTotal: selected.length,
    passagesExpanded: expandedCount,
    passagesCached: reused,
    doubtfulPassages: doubtCount,
    words: built.tokenCount,
    statePath: stateFile.path,
  );
}
