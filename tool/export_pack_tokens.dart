// Export real CrispFolio catalogue packs as exact passage/token JSON, export
// the 300-concept 11-language philosophical terminology registry, and verify
// generated stand-off AlignmentExchangeDocument (.align.json[.gz]) packs
// against all four reader views (PAIR-04 / PAIR-05).
//
// Usage:
//   dart run tool/export_pack_tokens.dart export <workId> <out.json> [--cache-dir <dir>]
//   dart run tool/export_pack_tokens.dart export-terms <out.json>
//   dart run tool/export_pack_tokens.dart verify <sourceId> <targetId> <align.json.gz> [--cache-dir <dir>]
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<Uint8List> _fetchUrl(Uri uri, {(int, int)? range, Directory? cacheDir}) async {
  File? cacheFile;
  if (cacheDir != null && range == null) {
    final key = sha256.convert(utf8.encode(uri.toString())).toString();
    cacheFile = File('${cacheDir.path}/$key.bin');
    if (cacheFile.existsSync()) return cacheFile.readAsBytesSync();
  }
  final client = HttpClient()..userAgent = 'CrispFolio/1.0 (standoff-alignment-pipeline)';
  try {
    final req = await client.getUrl(uri);
    if (range != null) {
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=${range.$1}-${range.$2 - 1}');
    }
    final res = await req.close();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('HTTP ${res.statusCode} fetching $uri', uri: uri);
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in res) {
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    if (cacheFile != null) {
      cacheFile.parent.createSync(recursive: true);
      cacheFile.writeAsBytesSync(bytes);
    }
    return bytes;
  } finally {
    client.close(force: true);
  }
}

Future<Pack> _buildPack(String id, {Directory? cacheDir}) async {
  final entry = await findEntry(id);
  if (entry == null) {
    throw ArgumentError('Unknown CrispFolio work ID: $id');
  }
  final result = await entry.build(
    (uri, {range}) => _fetchUrl(uri, range: range, cacheDir: cacheDir),
  );
  return Pack.open(result.pack.build());
}

Future<void> _cmdExport(String workId, String outPath, Directory? cacheDir) async {
  final pack = await _buildPack(workId, cacheDir: cacheDir);
  final textLayer = pack.layer('text')!;
  final afterLayer = pack.layer('after')!;
  final passages = <Map<String, Object?>>[];
  for (var p = 0; p < pack.passageCount; p++) {
    final start = pack.start(p), end = pack.end(p);
    final tokens = <String>[for (var t = start; t < end; t++) textLayer.value(t)];
    final after = <String>[for (var t = start; t < end; t++) afterLayer.value(t)];
    passages.add({'index': p, 'ref': pack.refs[p], 'tokens': tokens, 'after': after});
  }
  final payload = {
    'info': {
      'id': pack.info.id,
      'title': pack.info.title,
      'author': pack.info.author ?? '',
      'language': pack.info.language,
      'edition': pack.info.edition ?? '',
      'revision': pack.info.revision ?? '',
      'licence': pack.info.licence.id,
      'references': pack.info.references,
      'passageCount': pack.passageCount,
      'tokenCount': pack.tokenCount,
    },
    'passages': passages,
  };
  final out = File(outPath);
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(jsonEncode(payload));
  stdout.writeln(
    'Exported ${pack.info.id} (${pack.info.language}): '
    '${pack.passageCount} passages, ${pack.tokenCount} tokens -> $outPath',
  );
}

void _cmdExportTerms(String outPath) {
  final terms = [
    for (final c in pilotPhilosophicalTerms)
      {
        'id': c.id,
        'label': c.label,
        'expressions': [
          for (final e in c.expressions)
            {'language': e.language, 'script': e.script, 'forms': e.allForms},
        ],
      },
  ];
  final out = File(outPath);
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(jsonEncode({'concepts': terms}));
  stdout.writeln('Exported ${terms.length} philosophical concepts -> $outPath');
}

Future<void> _cmdVerify(
  String sourceId,
  String targetId,
  String alignPath,
  Directory? cacheDir,
) async {
  final source = await _buildPack(sourceId, cacheDir: cacheDir);
  final target = await _buildPack(targetId, cacheDir: cacheDir);
  final rawBytes = File(alignPath).readAsBytesSync();
  final jsonBytes = alignPath.endsWith('.gz') ? gzip.decode(rawBytes) : rawBytes;
  final doc = AlignmentExchangeDocument.decodeJson(utf8.decode(jsonBytes));

  final ok = StandoffAlignment.register(source, target, doc);
  if (!ok) {
    stderr.writeln(
      'FAIL: StandoffAlignment.register rejected document '
      '(doc=${doc.provenance.sourceEditionId}->${doc.provenance.targetEditionId}, '
      'packs=${source.info.id}->${target.info.id})',
    );
    exitCode = 2;
    return;
  }

  var passagesWithBeside = 0;
  var sentenceRows = 0;
  var alignedSentenceRows = 0;
  var wordLinksTotal = 0;
  var sureWordLinks = 0;
  var interlinearColsWithGloss = 0;
  for (var p = 0; p < source.passageCount; p++) {
    if (partBeside(source, p, target).isNotEmpty) passagesWithBeside++;
    final lines = alignedLines(source, p, target);
    sentenceRows += lines.length;
    alignedSentenceRows += lines.where((l) => l.other.isNotEmpty).length;
    final wl = linksOf(source, p, target);
    wordLinksTotal += wl.length;
    sureWordLinks += wl.where((l) => l.sure).length;
    if (wl.isNotEmpty) {
      interlinearColsWithGloss += interlinear(
        source,
        p,
        target,
      ).where((u) => u.words.isNotEmpty).length;
    }
  }
  final reverseLinked = linked(target, source);
  StandoffAlignment.unregister(source, target);

  final summary = {
    'sourceId': source.info.id,
    'targetId': target.info.id,
    'sourcePassages': source.passageCount,
    'targetPassages': target.passageCount,
    'passagesWithBeside': passagesWithBeside,
    'sentenceRows': sentenceRows,
    'alignedSentenceRows': alignedSentenceRows,
    'wordLinksTotal': wordLinksTotal,
    'sureWordLinks': sureWordLinks,
    'interlinearColsWithGloss': interlinearColsWithGloss,
    'reverseLinked': reverseLinked,
  };
  stdout.writeln(jsonEncode(summary));
  if (passagesWithBeside == 0 ||
      alignedSentenceRows == 0 ||
      wordLinksTotal == 0 ||
      !reverseLinked) {
    stderr.writeln('FAIL: stand-off verification produced zero aligned coverage');
    exitCode = 3;
  }
}

void _loadDatasetIndex(File indexFile) {
  final works = <Work>[];
  for (final raw in const LineSplitter().convert(indexFile.readAsStringSync())) {
    if (raw.isEmpty) continue;
    final row = raw.startsWith('dataset-etext\t') ? raw.substring('dataset-etext\t'.length) : raw;
    if (row.startsWith('dataset-etext.')) {
      works.add(Work(row, collection: datasetEtextCollection.id));
    }
  }
  final frozen = List<Work>.unmodifiable(works);
  setReaderIndexLoader((id) async => id == datasetEtextCollection.id ? frozen : null);
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: export <workId> <out.json> | export-terms <out.json> | verify <src> <tgt> <align.json.gz> [--cache-dir <dir>] [--dataset-index <tsv>]',
    );
    exitCode = 64;
    return;
  }
  Directory? cacheDir;
  File? datasetIndex;
  final positional = <String>[];
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--cache-dir' && i + 1 < args.length) {
      cacheDir = Directory(args[++i]);
    } else if (args[i] == '--dataset-index' && i + 1 < args.length) {
      datasetIndex = File(args[++i]);
    } else {
      positional.add(args[i]);
    }
  }
  if (datasetIndex != null) {
    _loadDatasetIndex(datasetIndex);
  }
  switch (positional.first) {
    case 'export' when positional.length == 3:
      await _cmdExport(positional[1], positional[2], cacheDir);
    case 'export-terms' when positional.length == 2:
      _cmdExportTerms(positional[1]);
    case 'verify' when positional.length == 4:
      await _cmdVerify(positional[1], positional[2], positional[3], cacheDir);
    default:
      stderr.writeln('Invalid arguments: $args');
      exitCode = 64;
  }
}
