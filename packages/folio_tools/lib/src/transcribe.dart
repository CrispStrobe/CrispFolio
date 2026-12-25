import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'folder.dart';
import 'library.dart';

/// Image extensions accepted by `folio transcribe`.
const _imageExtensions = {'.png', '.jpg', '.jpeg', '.bmp', '.gif', '.ppm', '.pgm', '.pnm', '.tga'};

/// One input folio scheduled for HTR transcription.
class FolioImageSource {
  const FolioImageSource({required this.folio, required this.imageRef, required this.loadBytes});

  /// Folio label (e.g. `1r`, `12v`, `001`).
  final String folio;

  /// Local path or IIIF image URL recorded in the `page` annotation.
  final String imageRef;

  /// Loads the encoded image bytes (PNG/JPEG/BMP/etc.) on demand.
  final Future<Uint8List> Function() loadBytes;
}

/// What [transcribeManuscript] re-runs when cached folio state already exists.
enum HtrRedoMode {
  /// Reuse cached folios unchanged; transcribe only missing folios.
  nothing,

  /// Re-recognize only doubtful (low-confidence or empty) lines on cached folios.
  doubtful,

  /// Re-segment and re-transcribe every folio from scratch.
  all,
}

/// Summary returned by [transcribeManuscript].
class TranscriptionSummary {
  const TranscriptionSummary({
    required this.id,
    required this.foliosTotal,
    required this.foliosTranscribed,
    required this.foliosCached,
    required this.passages,
    required this.words,
    required this.doubtfulLines,
    this.linesRedone = 0,
    required this.warnings,
    required this.stateDirectory,
  });

  final String id;
  final int foliosTotal;
  final int foliosTranscribed;
  final int foliosCached;
  final int passages;
  final int words;
  final int doubtfulLines;
  final int linesRedone;
  final Map<String, int> warnings;
  final String stateDirectory;

  Map<String, Object?> toJson() => {
    'id': id,
    'folios_total': foliosTotal,
    'folios_transcribed': foliosTranscribed,
    'folios_cached': foliosCached,
    'passages': passages,
    'words': words,
    'doubtful_lines': doubtfulLines,
    'lines_redone': linesRedone,
    'warnings': warnings,
    'state_directory': stateDirectory,
  };
}

/// Converts an [HtrPageResult] into a diplomatic [ManuscriptPage] compatible
/// with [importManuscriptPages].
ManuscriptPage htrPageToManuscriptPage(
  HtrPageResult page, {
  required String folio,
  String image = '',
}) {
  // Group reading-ordered lines by detected column index so multi-column
  // codices receive `12ra.1` / `12rb.1` refs automatically.
  final byColumn = <int, List<HtrLine>>{};
  for (final line in page.lines) {
    byColumn.putIfAbsent(line.column, () => []).add(line);
  }
  final regionTypes = {for (final r in page.regions) r.id: r.type};
  final sortedCols = byColumn.keys.toList()..sort();
  final regions = <ManuscriptRegion>[];

  for (final col in sortedCols) {
    final colLines = byColumn[col]!;
    var minX = 1 << 30, minY = 1 << 30, maxX = 0, maxY = 0;
    final msLines = <ManuscriptLine>[];
    String? colType;

    for (final l in colLines) {
      colType ??= regionTypes[l.regionId];
      final bl = [for (final p in l.baseline) (x: p.x.round(), y: p.y.round())];
      final poly = [for (final p in l.boundary) (x: p.x.round(), y: p.y.round())];
      Box? box;
      if (l.bbox.length >= 4) {
        final x0 = l.bbox[0].floor();
        final y0 = l.bbox[1].floor();
        final x1 = l.bbox[2].ceil();
        final y1 = l.bbox[3].ceil();
        if (x1 > x0 && y1 > y0) {
          box = (x: x0, y: y0, width: x1 - x0, height: y1 - y0);
          if (x0 < minX) minX = x0;
          if (y0 < minY) minY = y0;
          if (x1 > maxX) maxX = x1;
          if (y1 > maxY) maxY = y1;
        }
      }
      msLines.add(
        ManuscriptLine(
          id: l.id,
          text: l.text,
          baseline: bl,
          polygon: poly,
          box: box,
          confidence: l.confidence >= 0 ? l.confidence : null,
        ),
      );
    }
    if (msLines.isNotEmpty) {
      final regBox = maxX > minX && maxY > minY
          ? (x: minX, y: minY, width: maxX - minX, height: maxY - minY)
          : null;
      regions.add(
        ManuscriptRegion(id: 'col_$col', type: colType ?? 'MainZone', lines: msLines, box: regBox),
      );
    }
  }

  return ManuscriptPage(
    folio: folio,
    image: image,
    width: page.width > 0 ? page.width : null,
    height: page.height > 0 ? page.height : null,
    regions: regions,
    metadata: {
      'style': 'diplomatic',
      if (page.segmenter.isNotEmpty) 'segmenter': page.segmenter,
      if (page.recognizer.isNotEmpty) 'recognizer': page.recognizer,
    },
  );
}

/// Derives a clean folio label from an image filename (e.g. `cod_4135_012r.jpg` -> `12r`).
String folioLabelFromPath(String path, int fallbackIndex) {
  final slash = path.lastIndexOf(RegExp(r'[/\\]'));
  final base = slash < 0 ? path : path.substring(slash + 1);
  final dot = base.lastIndexOf('.');
  final stem = dot > 0 ? base.substring(0, dot) : base;
  final rv = RegExp(
    r'(?:^|[^0-9])0*([1-9]\d*[rv])(?:$|[^a-zA-Z0-9])',
    caseSensitive: false,
  ).firstMatch(stem);
  if (rv != null) return rv.group(1)!.toLowerCase();
  final trailingNum = RegExp(r'0*([1-9]\d*)$').firstMatch(stem);
  if (trailingNum != null) return trailingNum.group(1)!;
  return stem.isNotEmpty ? stem : '$fallbackIndex';
}

/// Resolves image files, folders, or an IIIF Presentation v2/v3 manifest into
/// an ordered list of [FolioImageSource]s.
Future<({List<FolioImageSource> sources, IiifManifest? manifest})> resolveFolioSources(
  List<String> inputs, {
  String? folioRange,
  int maxImageWidth = 2000,
  http.Client? client,
}) async {
  if (inputs.isEmpty) {
    throw UserError('Give at least one image file, folder, or IIIF manifest');
  }

  // Single IIIF manifest (HTTP/HTTPS URL or local .json file)
  if (inputs.length == 1) {
    final single = inputs.single;
    final isUrl = single.startsWith('http://') || single.startsWith('https://');
    final isJsonFile =
        !isUrl && single.toLowerCase().endsWith('.json') && File(single).existsSync();
    if (isUrl || isJsonFile) {
      final ownClient = client == null;
      final httpClient = client ?? http.Client();
      try {
        final String manifestJson;
        if (isUrl) {
          final uri = Uri.parse(single);
          final response = await httpClient.get(uri);
          if (response.statusCode != 200) {
            throw UserError('Cannot fetch IIIF manifest $single (HTTP ${response.statusCode})');
          }
          manifestJson = utf8.decode(response.bodyBytes);
        } else {
          manifestJson = await File(single).readAsString();
        }
        final manifest = parseIiifManifest(manifestJson, maxHeight: maxImageWidth);
        final canvases = (folioRange == null || folioRange.trim().isEmpty)
            ? manifest.canvases
            : selectIiifCanvases(manifest, folioRange);
        if (canvases.isEmpty) {
          throw UserError('No canvases matched${folioRange == null ? '' : ' "$folioRange"'}');
        }
        final sources = <FolioImageSource>[];
        for (var i = 0; i < canvases.length; i++) {
          final canvas = canvases[i];
          final imageUrl = canvas.imageUriForHeight(maxImageWidth).toString();
          if (imageUrl.isEmpty) continue;
          final folio = canvas.label.isNotEmpty ? canvas.label : '${canvas.index}';
          sources.add(
            FolioImageSource(
              folio: folio,
              imageRef: imageUrl,
              loadBytes: () async {
                final c = client ?? http.Client();
                try {
                  final r = await c.get(Uri.parse(imageUrl));
                  if (r.statusCode != 200) {
                    throw UserError('Cannot fetch folio $folio ($imageUrl, HTTP ${r.statusCode})');
                  }
                  return r.bodyBytes;
                } finally {
                  if (client == null) c.close();
                }
              },
            ),
          );
        }
        return (sources: sources, manifest: manifest);
      } finally {
        if (ownClient) httpClient.close();
      }
    }
  }

  // Local image files and/or folders
  final files = <File>[];
  for (final raw in inputs) {
    final type = FileSystemEntity.typeSync(raw);
    if (type == FileSystemEntityType.notFound) {
      throw UserError('There is no file or folder "$raw"');
    }
    if (type == FileSystemEntityType.directory) {
      final found =
          Directory(
              raw,
            ).listSync().whereType<File>().where((f) => _hasImageExtension(f.path)).toList()
            ..sort((a, b) => _naturalCompare(a.path, b.path));
      files.addAll(found);
    } else {
      files.add(File(raw));
    }
  }
  if (files.isEmpty) {
    throw UserError('No supported image files found');
  }

  final sources = <FolioImageSource>[];
  for (var i = 0; i < files.length; i++) {
    final file = files[i];
    final folio = folioLabelFromPath(file.path, i + 1);
    sources.add(
      FolioImageSource(folio: folio, imageRef: file.path, loadBytes: () => file.readAsBytes()),
    );
  }
  if (folioRange != null && folioRange.trim().isNotEmpty) {
    final selected = _filterSourcesByRange(sources, folioRange);
    return (sources: selected, manifest: null);
  }
  return (sources: sources, manifest: null);
}

bool _hasImageExtension(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return false;
  return _imageExtensions.contains(path.substring(dot).toLowerCase());
}

int _naturalCompare(String a, String b) {
  final re = RegExp(r'\d+|\D+');
  final ma = re.allMatches(a).map((m) => m.group(0)!).toList();
  final mb = re.allMatches(b).map((m) => m.group(0)!).toList();
  final n = ma.length < mb.length ? ma.length : mb.length;
  for (var i = 0; i < n; i++) {
    final na = int.tryParse(ma[i]), nb = int.tryParse(mb[i]);
    final cmp = (na != null && nb != null) ? na.compareTo(nb) : ma[i].compareTo(mb[i]);
    if (cmp != 0) return cmp;
  }
  return ma.length.compareTo(mb.length);
}

List<FolioImageSource> _filterSourcesByRange(List<FolioImageSource> sources, String range) {
  // Reuse selectIiifCanvases semantics via a lightweight synthetic manifest.
  final manifest = IiifManifest(
    version: 2,
    id: 'local',
    title: 'local',
    canvases: [
      for (var i = 0; i < sources.length; i++)
        IiifCanvas(index: i + 1, id: '$i', label: sources[i].folio, imageUrl: sources[i].imageRef),
    ],
  );
  final chosen = selectIiifCanvases(manifest, range);
  return [for (final c in chosen) sources[int.parse(c.id)]];
}

String _safeFileKey(String folio, int index) {
  final clean = folio.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final pad = (index + 1).toString().padLeft(4, '0');
  return '${pad}_$clean.json';
}

/// Resumable, cancellable diplomatic manuscript transcription.
///
/// Transcribes each folio in [sources] with [engine], checkpoints per-folio
/// results atomically under `<library>/htr_state/<id>/`, assembles a strictly
/// diplomatic `.folio` pack with `line` and `doubt` annotations, and saves it
/// into [library].
///
/// With [redo] set to [HtrRedoMode.doubtful], cached folios keep their
/// high-confidence lines untouched and re-recognize only doubtful
/// (low-confidence or empty) lines using [engine] (via [HtrLineRecognizer]
/// when supported, avoiding re-segmentation).
Future<TranscriptionSummary> transcribeManuscript(
  FolderLibrary library, {
  required List<FolioImageSource> sources,
  required HtrEngine engine,
  required PackInfo info,
  double baselineThreshold = 0.30,
  double regionThreshold = 0.50,
  double doubtThreshold = 0.75,
  HtrCropMode cropMode = HtrCropMode.band,
  HtrRedoMode redo = HtrRedoMode.nothing,
  bool again = false,
  CancellationToken? cancel,
  void Function(int done, int total, String folio, bool cached)? onProgress,
}) async {
  if (sources.isEmpty) {
    throw UserError('No folios to transcribe');
  }
  final effectiveRedo = again ? HtrRedoMode.all : redo;

  final stateDir = Directory('${library.folder.path}/htr_state/${info.id}');
  stateDir.createSync(recursive: true);

  final pages = <ManuscriptPage>[];
  var transcribed = 0;
  var cached = 0;
  var linesRedone = 0;
  String? segName;
  String? recName;

  bool isDoubtful(HtrLine line) =>
      line.text.trim().isEmpty || (line.confidence >= 0 && line.confidence < doubtThreshold);

  for (var i = 0; i < sources.length; i++) {
    cancel?.throwIfCancelled();
    final source = sources[i];
    final cacheFile = File('${stateDir.path}/${_safeFileKey(source.folio, i)}');
    // Another image, model or setting gives another text.
    final made = [
      source.imageRef,
      if (engine case NativeHtrEngine(:final segmenterModel, :final recognizerModel)) ...[
        segmenterModel,
        recognizerModel,
      ],
      '$baselineThreshold $regionThreshold ${cropMode.name}',
    ].join('\n');
    HtrPageResult pageResult;
    var fromCache = false;
    final earlier = !again && cacheFile.existsSync()
        ? jsonDecode(await cacheFile.readAsString()) as Map<String, Object?>
        : null;

    final canUseCache =
        earlier != null &&
        (effectiveRedo == HtrRedoMode.doubtful || earlier['made'] == made);

    if (effectiveRedo != HtrRedoMode.all && canUseCache) {
      pageResult = HtrPageResult.fromJson(earlier);
      final doubtfulIdx = [
        for (var li = 0; li < pageResult.lines.length; li++)
          if (isDoubtful(pageResult.lines[li])) li,
      ];
      if (effectiveRedo == HtrRedoMode.doubtful && doubtfulIdx.isNotEmpty) {
        final bytes = await source.loadBytes();
        cancel?.throwIfCancelled();
        if (engine is HtrLineRecognizer) {
          final targets = [for (final idx in doubtfulIdx) pageResult.lines[idx]];
          final updated = await (engine as HtrLineRecognizer).recognizeLines(
            bytes,
            targets,
            cropMode: cropMode,
          );
          final mergedLines = List<HtrLine>.of(pageResult.lines);
          var changed = false;
          for (var k = 0; k < doubtfulIdx.length && k < updated.length; k++) {
            final idx = doubtfulIdx[k];
            final oldLine = mergedLines[idx];
            final newLine = updated[k];
            final newHasText = newLine.text.trim().isNotEmpty;
            final improved =
                newHasText &&
                (oldLine.text.trim().isEmpty ||
                    newLine.confidence > oldLine.confidence ||
                    newLine.confidence < 0);
            if (improved) {
              mergedLines[idx] = newLine;
              linesRedone++;
              changed = true;
            }
          }
          if (changed) {
            final redoRec = (engine as HtrLineRecognizer).recognizerName;
            final combinedRec = pageResult.recognizer.isEmpty
                ? redoRec
                : (redoRec.isEmpty || pageResult.recognizer.contains(redoRec)
                    ? pageResult.recognizer
                    : '${pageResult.recognizer} -> $redoRec');
            pageResult = HtrPageResult(
              width: pageResult.width,
              height: pageResult.height,
              regions: pageResult.regions,
              lines: mergedLines,
              segmenter: pageResult.segmenter,
              recognizer: combinedRec,
            );
            final part = File('${cacheFile.path}.part');
            await part.writeAsString(
              '${const JsonEncoder.withIndent('  ').convert({'made': earlier['made'] ?? made, ...pageResult.toJson()})}\n',
            );
            await part.rename(cacheFile.path);
          }
          transcribed++;
        } else {
          pageResult = await engine.transcribeImage(
            bytes,
            baselineThreshold: baselineThreshold,
            regionThreshold: regionThreshold,
            cropMode: cropMode,
          );
          linesRedone += doubtfulIdx.length;
          final part = File('${cacheFile.path}.part');
          await part.writeAsString(
            '${const JsonEncoder.withIndent('  ').convert({'made': made, ...pageResult.toJson()})}\n',
          );
          await part.rename(cacheFile.path);
          transcribed++;
        }
      } else {
        cached++;
        fromCache = true;
      }
    } else {
      final bytes = await source.loadBytes();
      cancel?.throwIfCancelled();
      pageResult = await engine.transcribeImage(
        bytes,
        baselineThreshold: baselineThreshold,
        regionThreshold: regionThreshold,
        cropMode: cropMode,
      );
      final part = File('${cacheFile.path}.part');
      await part.writeAsString(
        '${const JsonEncoder.withIndent('  ').convert({'made': made, ...pageResult.toJson()})}\n',
      );
      await part.rename(cacheFile.path);
      transcribed++;
    }

    if (pageResult.segmenter.isNotEmpty) segName ??= pageResult.segmenter;
    if (pageResult.recognizer.isNotEmpty) recName ??= pageResult.recognizer;
    pages.add(htrPageToManuscriptPage(pageResult, folio: source.folio, image: source.imageRef));
    onProgress?.call(i + 1, sources.length, source.folio, fromCache);
  }

  final modelTag = [?recName, ?segName].join(' + ');
  final edition =
      info.edition ?? (modelTag.isNotEmpty ? 'Diplomatic HTR ($modelTag)' : 'Diplomatic HTR');
  final enrichedInfo = PackInfo.fromJson({...info.toJson(), 'edition': edition});

  final imported = importManuscriptPages(pages, enrichedInfo, doubtThreshold: doubtThreshold);
  final packBytes = imported.pack.build();
  final built = Pack.open(packBytes);
  if (built.tokenCount == 0) {
    throw UserError('No text was transcribed from the supplied folios');
  }
  library.save(built.info.id, packBytes);

  final doubtCount = built.annotations.where((a) => a.type == 'doubt').length;
  return TranscriptionSummary(
    id: built.info.id,
    foliosTotal: sources.length,
    foliosTranscribed: transcribed,
    foliosCached: cached,
    passages: built.passageCount,
    words: built.tokenCount,
    doubtfulLines: doubtCount,
    linesRedone: linesRedone,
    warnings: imported.warnings,
    stateDirectory: stateDir.path,
  );
}

/// Opens a [NativeHtrEngine] using explicit model paths or environment defaults
/// (`$CRISPEMBED_LIBRARY`, `$FOLIO_HTR_SEGMENTER`, `$FOLIO_HTR_RECOGNIZER`).
NativeHtrEngine openNativeHtrEngine({
  String? libraryPath,
  String segmenterModel = '',
  required String recognizerModel,
  HtrRecognizerKind recognizerKind = HtrRecognizerKind.auto,
  String recognizerPrompt = '',
  int threads = 4,
}) {
  final lib = libraryPath ?? nativeLibrary('crispembed');
  if (lib == null || lib.isEmpty) {
    throw UserError(
      'Native CrispEmbed library not found. Build it with native/build.sh or set CRISPEMBED_LIBRARY.',
    );
  }
  if (!NativeHtrEngine.isIn(lib)) {
    throw UserError('This CrispEmbed cannot read manuscripts yet. It needs a newer one: $lib');
  }
  if (segmenterModel.isNotEmpty && !File(segmenterModel).existsSync()) {
    throw UserError('Segmenter model not found: $segmenterModel');
  }
  if (!File(recognizerModel).existsSync()) {
    throw UserError('Recognizer model not found: $recognizerModel');
  }
  return NativeHtrEngine(
    lib,
    segmenterModel: segmenterModel,
    recognizerModel: recognizerModel,
    recognizerKind: recognizerKind,
    recognizerPrompt: recognizerPrompt,
    threads: threads,
  );
}
