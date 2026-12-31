import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'folder.dart';
import 'historical_ocr.dart';
import 'iiif_fetch.dart';
import 'library.dart';

/// Image extensions accepted by `folio transcribe`.
const _imageExtensions = {'.png', '.jpg', '.jpeg', '.bmp', '.gif', '.ppm', '.pgm', '.pnm', '.tga'};

/// One input folio scheduled for HTR transcription.
class FolioImageSource {
  const FolioImageSource({
    required this.folio,
    required this.imageRef,
    required this.loadBytes,
    this.stamp = '',
  });

  /// Folio label (e.g. `1r`, `12v`, `001`).
  final String folio;

  /// Local path or IIIF image URL recorded in the `page` annotation.
  final String imageRef;

  /// Changes with the image if another one can take its place under the same
  /// [imageRef], as files can.
  final String stamp;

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
  // codices receive `12ra.1` / `12rb.1` refs automatically. What stands in the
  // margin or above the text does not belong to it, even in the same column.
  final regionTypes = {for (final r in page.regions) r.id: r.type};
  bool isMarginal(String? type) =>
      type != null && ManuscriptRegion(id: '', type: type, lines: const []).isMarginal;
  final groups = <int, Map<String, List<HtrLine>>>{};
  for (final line in page.lines) {
    final type = regionTypes[line.regionId];
    final column = groups.putIfAbsent(line.column, () => {'': []});
    (column[isMarginal(type) ? type! : ''] ??= []).add(line);
  }
  final regions = <ManuscriptRegion>[];

  for (final col in groups.keys.toList()..sort()) {
    for (final MapEntry(key: margin, value: lines) in groups[col]!.entries) {
      if (lines.isEmpty) continue;
      var minX = 1 << 30, minY = 1 << 30, maxX = 0, maxY = 0;
      final msLines = <ManuscriptLine>[];
      for (final l in lines) {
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
            baseline: [for (final p in l.baseline) (x: p.x.round(), y: p.y.round())],
            polygon: [for (final p in l.boundary) (x: p.x.round(), y: p.y.round())],
            box: box,
            confidence: l.confidence >= 0 ? l.confidence : null,
          ),
        );
      }
      final type = margin.isNotEmpty
          ? margin
          : [for (final l in lines) ?regionTypes[l.regionId]].firstOrNull ?? 'MainZone';
      regions.add(
        ManuscriptRegion(
          id: margin.isEmpty ? 'col_$col' : 'col_${col}_$margin',
          type: type,
          lines: msLines,
          box: maxX > minX && maxY > minY
              ? (x: minX, y: minY, width: maxX - minX, height: maxY - minY)
              : null,
        ),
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
/// an ordered list of [FolioImageSource]s. `withoutImage` names the chosen
/// folios for which a manifest has no image.
Future<({List<FolioImageSource> sources, IiifManifest? manifest, List<String> withoutImage})>
resolveFolioSources(
  List<String> inputs, {
  String? folioRange,
  int maxImageWidth = 2000,
  http.Client? client,
  IiifHttpCache? manifestCache,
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
        final IiifManifest manifest;
        if (isUrl) {
          final fetched = await fetchIiifManifestConditional(
            Uri.parse(single),
            client: httpClient,
            cache: manifestCache,
            maxHeight: maxImageWidth,
          );
          manifest = fetched.manifest;
        } else {
          final manifestJson = await File(single).readAsString();
          manifest = parseIiifManifest(manifestJson, maxHeight: maxImageWidth);
        }
        final canvases = _chosen(manifest, folioRange);
        final sources = <FolioImageSource>[], withoutImage = <String>[];
        for (var i = 0; i < canvases.length; i++) {
          final canvas = canvases[i];
          final imageUrl = canvas.imageUriForHeight(maxImageWidth).toString();
          final folio = canvas.label.isNotEmpty ? canvas.label : '${canvas.index}';
          if (imageUrl.isEmpty) {
            withoutImage.add(folio);
            continue;
          }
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
        return (sources: sources, manifest: manifest, withoutImage: withoutImage);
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
    final now = file.statSync();
    sources.add(
      FolioImageSource(
        folio: folio,
        imageRef: file.path,
        loadBytes: () => file.readAsBytes(),
        stamp: '${now.size} ${now.modified.microsecondsSinceEpoch}',
      ),
    );
  }
  if (folioRange != null && folioRange.trim().isNotEmpty) {
    final selected = _filterSourcesByRange(sources, folioRange);
    return (sources: selected, manifest: null, withoutImage: const <String>[]);
  }
  return (sources: sources, manifest: null, withoutImage: const <String>[]);
}

List<IiifCanvas> _chosen(IiifManifest manifest, String? range) {
  try {
    return selectIiifCanvases(manifest, range ?? '');
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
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
  return [for (final c in _chosen(manifest, range)) sources[int.parse(c.id)]];
}

/// The file for a finished folio. It depends on the image, not on the place
/// among the folios, so that it is found again when others are chosen.
String _fileNameFor(FolioImageSource source) {
  final clean = source.folio.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final image = '${sha256.convert(utf8.encode(source.imageRef))}'.substring(0, 12);
  return '${clean.length > 60 ? clean.substring(0, 60) : clean}_$image.json';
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
      line.text.contains('�') ||
      line.text.trim().isEmpty ||
      (line.confidence >= 0 && line.confidence < doubtThreshold);

  for (var i = 0; i < sources.length; i++) {
    cancel?.throwIfCancelled();
    final source = sources[i];
    final cacheFile = File('${stateDir.path}/${_fileNameFor(source)}');
    // Another image, model or setting gives another text.
    final made = [
      source.imageRef,
      source.stamp,
      if (engine case LlmHtrEngine e) e.cacheTag,
      if (engine case NativeHtrEngine(
        :final segmenterModel,
        :final layoutModel,
        :final recognizerModel,
        :final recognizerKind,
        :final recognizerPrompt,
      )) ...[
        segmenterModel,
        if (layoutModel.isNotEmpty) 'layout-v2=$layoutModel',
        recognizerModel,
        recognizerKind.name,
        recognizerPrompt,
      ],
      '$baselineThreshold $regionThreshold ${cropMode.name}',
    ].join('\n');
    HtrPageResult pageResult;
    var fromCache = false;
    final earlier = effectiveRedo != HtrRedoMode.all && cacheFile.existsSync()
        ? jsonDecode(await cacheFile.readAsString()) as Map<String, Object?>
        : null;

    // Another model may improve doubtful lines, but only in the same image: the
    // places of the lines are counted in its pixels. No stamp says nothing.
    final canUseCache =
        earlier != null &&
        (effectiveRedo == HtrRedoMode.doubtful
            ? [source.stamp, ''].contains(earlier['stamp']) || source.stamp.isEmpty
            : earlier['made'] == made);

    Future<void> store(HtrPageResult page, {Object? as}) async {
      final part = File('${cacheFile.path}.part');
      final json = {'made': as ?? made, 'stamp': source.stamp, ...page.toJson()};
      await part.writeAsString('${const JsonEncoder.withIndent('  ').convert(json)}\n');
      await part.rename(cacheFile.path);
    }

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
                !newLine.text.contains('�') &&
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
            await store(pageResult, as: earlier['made']);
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
          await store(pageResult);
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
      await store(pageResult);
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

/// Accept explicit local paths as before. Verify named variants even when
/// the native resolver returns an existing cache entry.
Future<String> resolveRecognizerFile(
  String name, {
  String? libraryPath,
  bool download = false,
  HtrRecognizerKind kind = HtrRecognizerKind.auto,
  String prompt = '',
}) async {
  for (final model in knownOcrModels) {
    for (final variant in model.variants) {
      if (variant.alias != name) continue;
      if (kind != HtrRecognizerKind.auto && kind != model.kind) {
        throw UserError('Wrong engine for $name. Use --engine=auto.');
      }
      if (prompt.isNotEmpty) throw UserError('Lector requires its built-in prompt.');
      final gates = missingOcrGates(model.kind, Platform.environment, model: name);
      if (gates.isNotEmpty) {
        throw UserError("Set ${gates.map((gate) => '$gate=1').join(' ')} to use $name.");
      }
      final lib = libraryPath ?? nativeLibrary('crispembed');
      if (lib == null || lib.isEmpty) throw UserError('Missing native CrispEmbed library.');
      final String path;
      try {
        path = await NativeHtrEngine.resolveLector(lib, name, download: download);
      } on ArgumentError {
        throw UserError('Cannot open the native CrispEmbed library at $lib.');
      }
      if (path.isEmpty) {
        throw UserError(
          'Cannot resolve $name. Check the CrispEmbed build and cache'
          '${download ? ' or connection' : ' or request --download-recognizer'}.',
        );
      }
      final file = File(path);
      if (await file.length() != variant.bytes ||
          (await sha256.bind(file.openRead()).first).toString() != variant.sha256) {
        throw UserError('Size or SHA-256 mismatch for $name. Check $path.');
      }
      return path;
    }
  }
  if (download) throw UserError('--download-recognizer requires a registered Lector alias.');
  return name;
}

/// Opens a [NativeHtrEngine] using explicit model paths or environment defaults
/// (`$CRISPEMBED_LIBRARY`, `$FOLIO_HTR_SEGMENTER`, `$FOLIO_HTR_RECOGNIZER`).
NativeHtrEngine openNativeHtrEngine({
  String? libraryPath,
  String segmenterModel = '',
  String layoutModel = '',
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
  if (segmenterModel.isNotEmpty && !File(segmenterModel).existsSync()) {
    throw UserError('Segmenter model not found: $segmenterModel');
  }
  if (!File(recognizerModel).existsSync()) {
    throw UserError('Recognizer model not found: $recognizerModel');
  }
  final resolved = NativeHtrEngine.resolveKind(recognizerKind, recognizerModel);
  final needSeg = segmenterModel.isNotEmpty;
  final needLayout = layoutModel.isNotEmpty;
  if (needLayout && (!resolved.isFullPageVlm || needSeg)) {
    throw UserError('Heron requires a full-page recognizer without a line segmenter.');
  }
  if (needLayout && !File(layoutModel).existsSync()) {
    throw UserError('Layout model not found: $layoutModel');
  }
  if (!NativeHtrEngine.supports(
    lib,
    recognizer: resolved,
    needSegmenter: needSeg,
    needLayout: needLayout,
    segmenterModel: segmenterModel,
  )) {
    throw UserError(
      'This CrispEmbed does not export ${resolved.name}'
      '${needLayout ? ' + Heron' : ''}${needSeg ? ' + line segmenter' : ''} HTR symbols yet. Rebuild with native/build.sh: $lib',
    );
  }
  return NativeHtrEngine(
    lib,
    segmenterModel: segmenterModel,
    layoutModel: layoutModel,
    recognizerModel: recognizerModel,
    recognizerKind: resolved,
    recognizerPrompt: recognizerPrompt,
    threads: threads,
  );
}
