import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart'
    show IiifCanvas, IiifManifest, addPassage, selectIiifCanvases;
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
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
  /// Reuse what the same backend and mode made of the same text; expand the rest.
  nothing,

  /// Re-run passages previously flagged as doubtful (plus missing passages).
  /// Another backend may do so, and leaves the other passages as they are.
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
  ServiceExpansionBackend(this.service, {this.batchSize = 12, this.client});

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
  HtrExpansionBackend(this.recognizer, {this.cropMode = HtrCropMode.band, this.httpClient});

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
    final pages = _pagesOf(source);

    final byImage = <String, List<(int outIdx, int passage, HtrLine line)>>{};
    final out = [for (final p in passages) source.passageText(p)];

    for (var i = 0; i < passages.length; i++) {
      final p = passages[i];
      final img = _pageAt(pages, source.start(p))?.data['image'] ?? '';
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
      final recognized = await recognizer.recognizeLines(bytes, [
        for (final e in entries) e.$3,
      ], cropMode: cropMode);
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

/// What a backend once made of a passage, as the state file keeps it.
class _Expanded {
  _Expanded({
    required this.text,
    required this.by,
    required this.mode,
    this.made,
    this.source,
    this.doubts = const [],
  });

  /// [credit] and [mode] stand for the whole file in states of older versions,
  /// which do not say what each passage was made with, or from which text.
  static _Expanded? fromJson(Object? json, {required String credit, required String mode}) {
    if (json is! Map<String, Object?> || json['text'] is! String) return null;
    return _Expanded(
      text: json['text'] as String,
      by: json['by'] as String? ?? credit,
      mode: ExpansionMode.values.asNameMap()[json['mode'] ?? mode] ?? ExpansionMode.expand,
      made: json['made'] as String?,
      source: json['source'] as String?,
      doubts: (json['doubts'] as List<Object?>?)?.cast<String>() ?? const [],
    );
  }

  final String text, by;
  final ExpansionMode mode;

  /// The backend with its settings, and the text it had before it. Null if not known.
  final String? made, source;
  final List<String> doubts;

  Map<String, Object?> toJson() => {
    'text': text,
    'by': by,
    'mode': mode.name,
    'made': ?made,
    'source': ?source,
    if (doubts.isNotEmpty) 'doubts': doubts,
  };
}

/// All that a backend brings along that can change its text.
String _settingsOf(ExpansionBackend backend) => [
  backend.credit,
  if (backend case HtrExpansionBackend(:final recognizer, :final cropMode)) ...[
    cropMode.name,
    if (recognizer case NativeHtrEngine(
      :final recognizerModel,
      :final recognizerKind,
      :final recognizerPrompt,
    )) ...[
      recognizerModel,
      recognizerKind.name,
      recognizerPrompt,
    ],
  ],
].join('\n');

final _column = RegExp(r'(?<=\d[rv])[a-z]$');

/// The folio of [passage]: the page the source marks, or else what its
/// reference says, without the column (`12r` for `12ra.1`).
String _folioOf(Pack source, int passage) {
  if (source.page(source.start(passage)) case final page? when page.isNotEmpty) return page;
  final ref = source.refs[passage], dot = ref.lastIndexOf('.');
  return (dot < 0 ? ref : ref.substring(0, dot)).replaceFirst(_column, '');
}

/// Those of [passages] whose folio [folios] names, as `folio transcribe` reads it.
List<int> _onFolios(Pack source, List<int> passages, String folios) {
  final folioOf = {for (final p in passages) p: _folioOf(source, p)};
  final labels = folioOf.values.toSet().toList();
  final manifest = IiifManifest(
    version: 2,
    id: 'local',
    title: 'local',
    canvases: [
      for (final (i, label) in labels.indexed)
        IiifCanvas(index: i + 1, id: '$i', label: label, imageUrl: ''),
    ],
  );
  try {
    final chosen = {for (final c in selectIiifCanvases(manifest, folios)) c.label};
    return [
      for (final p in passages)
        if (chosen.contains(folioOf[p])) p,
    ];
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
}

List<Annotation> _pagesOf(Pack source) => [
  for (final a in source.annotations)
    if (a.type == 'page') a,
]..sort((a, b) => a.start.compareTo(b.start));

/// The page that [token] is on. A page is marked at its first token only.
Annotation? _pageAt(List<Annotation> pages, int token) =>
    pages.where((a) => a.start <= token).lastOrNull;

Future<Map<String, _Expanded>> _readState(File file, String sourceId) async {
  if (!file.existsSync()) return {};
  try {
    final json = jsonDecode(await file.readAsString()) as Map<String, Object?>;
    // Left behind by a pack that is gone: other texts have the same references.
    if (json['source_id'] != sourceId) return {};
    final credit = json['credit'] as String? ?? '', mode = json['mode'] as String? ?? '';
    return {
      for (final MapEntry(:key, :value) in (json['passages'] as Map<String, Object?>).entries)
        key: ?_Expanded.fromJson(value, credit: credit, mode: mode),
    };
  } on FormatException {
    throw UserError('Damaged file ${file.path}. Delete it to expand "$sourceId" afresh');
  }
}

String _labelOf(ExpansionMode mode) => switch (mode) {
  ExpansionMode.expand => 'Abbreviation expansion',
  ExpansionMode.normalize => 'Normalised reading',
};

/// The end of the edition name of every pack expanded from [sourceId].
String _derivedFrom(String sourceId) => '(derived from $sourceId, unverified)';

/// Derives an optional, provenance-tagged expansion or normalisation pack from
/// an existing diplomatic pack [sourceId].
///
/// The diplomatic source pack is never mutated. The derived pack is saved under
/// [outputId] (default `<sourceId>-expanded` or `<sourceId>-normalized`) with
/// matching manuscript references (`12ra.1`, etc.) and preserved `page`/`line`
/// coordinate annotations so readers and `folio export --with=` can display
/// diplomatic and expanded text side by side.
///
/// [folioFilter] narrows down what is expanded now (`1r-5v, 12r`). The derived
/// pack also keeps what earlier runs made of the other folios.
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

  if (File('${library.folder.path}/$outId.folio').existsSync()) {
    final there = (await library.openTransient(outId)).info;
    if (!(there.edition ?? '').endsWith(_derivedFrom(sourceId))) {
      throw UserError(
        '"$outId" is another text, not one expanded from "$sourceId". Choose another --id',
      );
    }
  }

  final withText = [
    for (var p = 0; p < source.passageCount; p++)
      if (source.end(p) > source.start(p)) p,
  ];
  final selected = _onFolios(source, withText, folioFilter ?? '');
  if (selected.isEmpty) {
    throw UserError('No passages selected in "$sourceId"');
  }

  final stateDir = Directory('${library.folder.path}/expand_state');
  stateDir.createSync(recursive: true);
  final stateFile = File('${stateDir.path}/$outId.json');
  final cache = await _readState(stateFile, sourceId);

  final settings = _settingsOf(backend), pages = _pagesOf(source);
  // A recogniser reads the image, so the place of the line counts as well.
  String madeOf(int p) => [
    settings,
    mode.name,
    if (backend is HtrExpansionBackend) ...[
      _pageAt(pages, source.start(p))?.data['image'] ?? '',
      for (final a in source.annotationsOf(p))
        if (a.type == 'line') a.data['bbox'] ?? '',
    ],
  ].join('\n');

  final toRun = <int>[];
  var reused = 0;
  for (final p in selected) {
    final earlier = cache[source.refs[p]];
    final sameText =
        earlier != null &&
        earlier.mode == mode &&
        (earlier.source == null || earlier.source == source.passageText(p));
    final sameMaker =
        earlier != null &&
        (earlier.made == null ? earlier.by == backend.credit : earlier.made == madeOf(p));
    final needRun = switch (redo) {
      ExpandRedoMode.all => true,
      ExpandRedoMode.nothing => !sameText || !sameMaker,
      ExpandRedoMode.doubtful => !sameText || earlier.doubts.isNotEmpty,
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
        throw UserError(
          'Expansion backend returned ${results.length} results for ${chunk.length} passages',
        );
      }
      for (var i = 0; i < chunk.length; i++) {
        final p = chunk[i];
        final ref = source.refs[p];
        final expanded = results[i].trim(), text = source.passageText(p);
        cache[ref] = _Expanded(
          text: expanded.isEmpty ? text : expanded,
          by: backend.credit,
          mode: mode,
          made: madeOf(p),
          source: text,
          doubts: checkExpansionDoubts(text, expanded),
        );
        expandedCount++;
      }
      // Atomic checkpoint after each chunk so interrupted runs resume cleanly.
      final part = File('${stateFile.path}.part');
      final payload = {
        'source_id': sourceId,
        'output_id': outId,
        'mode': mode.name,
        'credit': backend.credit,
        'passages': cache,
      };
      await part.writeAsString('${const JsonEncoder.withIndent('  ').convert(payload)}\n');
      await part.rename(stateFile.path);
      onProgress?.call(reused + expandedCount, selected.length);
    }
  } else {
    onProgress?.call(reused, selected.length);
  }

  // Earlier runs may have made some passages in another way.
  final parts = [
    for (final p in withText)
      if (cache[source.refs[p]] case final part?) (p, part),
  ];
  final srcInfo = source.info;
  final makers = {
    for (final (_, part) in parts)
      if (part.by.isNotEmpty) (part.mode, part.by),
  };
  final modeLabel = {for (final (_, part) in parts) _labelOf(part.mode)}.join(' / ');
  final edition = '$modeLabel ${_derivedFrom(sourceId)}';
  final attribution = [
    srcInfo.attribution,
    for (final (how, by) in makers) '${how.name}: $by',
  ].join('; ');
  final note =
      '$modeLabel derived from diplomatic pack "$sourceId" by '
      '${{for (final (_, by) in makers) by}.join(', ')}. '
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
    notes: [for (final n in srcInfo.notes) n, note],
  );

  final builder = PackBuilder(derivedInfo);

  // Preserve point-marker `page` annotations and per-line coordinate
  // annotations from the source diplomatic pack so FolioScanView aligns with
  // the expanded pack too.
  final emittedPages = <Annotation>{};

  for (final (p, part) in parts) {
    final tokStart = builder.tokenCount;
    final page = _pageAt(pages, source.start(p));
    if (page != null && emittedPages.add(page)) {
      builder.annotations.add(Annotation('page', tokStart, tokStart, page.data));
    }

    addPassage(builder, source.refs[p], part.text);
    final tokEnd = builder.tokenCount;

    if (tokEnd > tokStart) {
      // Carry forward `line` coordinates and provenance link to diplomatic source.
      for (final ann in source.annotationsOf(p)) {
        if (ann.type == 'line') {
          builder.annotations.add(
            Annotation('line', tokStart, tokEnd, {
              ...ann.data,
              'derived_from': sourceId,
              'derivation': part.mode.name,
              if (part.by.isNotEmpty) 'by': part.by,
            }),
          );
          break;
        }
      }
      final doubts = [
        ...part.doubts,
        if (part.source != null && part.source != source.passageText(p)) 'outdated',
      ];
      if (doubts.isNotEmpty) {
        builder.annotations.add(
          Annotation('doubt', tokStart, tokEnd, {
            'why': doubts.join(' '),
            if (doubts.contains('outdated'))
              'reason': 'the original has been changed since'
            else if (doubts.contains('empty'))
              'reason': 'nothing came back, so this is the original',
            'text': 'Check ${part.mode.name} against diplomatic "$sourceId": ${doubts.join(', ')}',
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
