import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show CancelledException;

import 'dh_worker.dart';

/// Native `Isolate.spawn` background runner with streaming `SendPort` progress
/// and immediate `Isolate.kill(priority: Isolate.immediate)` cancellation (DH-40).
DhBackgroundJob<T> _spawnJob<T>(
  void Function(List<Object?> message) entryPoint,
  List<Object?> args,
) {
  final progressCtrl = StreamController<DhTaskProgress>.broadcast();
  final completer = Completer<T>();
  final port = ReceivePort();
  Isolate? isolate;
  var stopped = false;

  void cleanup() {
    port.close();
    if (!progressCtrl.isClosed) unawaited(progressCtrl.close());
  }

  port.listen((msg) {
    if (stopped) return;
    if (msg is List<Object?> && msg.isNotEmpty) {
      switch (msg[0]) {
        case 'progress':
          if (!progressCtrl.isClosed) {
            progressCtrl.add(
              DhTaskProgress(
                fraction: (msg[1]! as num).toDouble(),
                stage: msg[2]! as String,
                done: msg[3]! as int,
                total: msg[4]! as int,
              ),
            );
          }
        case 'done':
          if (!completer.isCompleted) completer.complete(msg[1] as T);
          cleanup();
        case 'error':
          if (!completer.isCompleted) {
            completer.completeError(StateError(msg[1]! as String));
          }
          cleanup();
      }
    }
  });

  unawaited(
    Isolate.spawn<List<Object?>>(entryPoint, [port.sendPort, ...args]).then(
      (iso) {
        if (stopped) {
          iso.kill(priority: Isolate.immediate);
        } else {
          isolate = iso;
        }
      },
      onError: (Object e, StackTrace st) {
        if (!completer.isCompleted) completer.completeError(e, st);
        cleanup();
      },
    ),
  );

  return DhBackgroundJob<T>(
    progress: progressCtrl.stream,
    result: completer.future,
    onCancel: () {
      stopped = true;
      isolate?.kill(priority: Isolate.immediate);
      if (!completer.isCompleted) completer.completeError(const CancelledException());
      cleanup();
    },
  );
}

void _reuseIsolateEntry(List<Object?> msg) {
  final send = msg[0]! as SendPort;
  try {
    final packBytes = (msg[1]! as List<Object?>).cast<Uint8List>();
    final recipe = ReuseRecipe.fromJson((msg[2]! as Map<Object?, Object?>).cast<String, Object?>());
    final commonSourceIds = (msg[3]! as List<Object?>).cast<String>().toSet();

    send.send(['progress', 0.1, 'Opening ${packBytes.length} texts…', 0, packBytes.length]);
    final packs = [for (final b in packBytes) Pack.open(b)];

    var shingles = 0;
    var matches = <ReuseMatch>[];
    if (recipe.mode != ReuseMode.paraphrase) {
      send.send(['progress', 0.35, 'Indexing winnowing shingles…', 1, 3]);
      final index = ReuseIndex.build(packs, recipe: recipe);
      shingles = index.indexedShingles;

      send.send(['progress', 0.65, 'Aligning candidate passages…', 2, 3]);
      matches = index.scanAll();
    }
    if (commonSourceIds.isNotEmpty) {
      matches = annotateCommonSources(matches, commonSourceIds);
    }
    matches.sort((a, b) => b.score.compareTo(a.score));
    matches = matches.take(recipe.maxResults).toList();

    send.send(['progress', 0.88, 'Clustering & citation graph…', 3, 3]);
    final packYears = <String, int>{for (final p in packs) p.info.id: ?inferPackYear(p.info)};
    final clusters = clusterReuses(matches, packYears: packYears);
    final graph = buildCitationGraph(packs, reuseMatches: matches);

    send.send(['progress', 1.0, 'Done', 3, 3]);
    send.send([
      'done',
      DhReuseTaskResult(
        indexedShingles: shingles,
        matches: matches,
        clusters: clusters,
        citationGraph: graph,
      ),
    ]);
  } catch (e) {
    send.send(['error', '$e']);
  }
}

void _matrixIsolateEntry(List<Object?> msg) {
  final send = msg[0]! as SendPort;
  try {
    final packBytes = (msg[1]! as List<Object?>).cast<Uint8List>();
    final unit = FeatureUnit.values[msg[2]! as int];
    final weighting = DfmWeighting.values[msg[3]! as int];
    final byPart = msg[4]! as bool;
    final maxFeatures = msg[5]! as int;

    send.send(['progress', 0.25, 'Building document-feature matrix…', 0, packBytes.length]);
    final packs = [for (final b in packBytes) Pack.open(b)];
    final dfm = buildDocumentFeatureMatrix(
      packs,
      unit: unit,
      weighting: weighting,
      byPart: byPart,
      maxFeatures: maxFeatures,
    );
    send.send(['progress', 1.0, 'Done', packBytes.length, packBytes.length]);
    send.send(['done', dfm]);
  } catch (e) {
    send.send(['error', '$e']);
  }
}

void _sidecarIsolateEntry(List<Object?> msg) {
  final send = msg[0]! as SendPort;
  try {
    final packBytes = (msg[1]! as List<Object?>).cast<Uint8List>();
    final existingCidx = msg[2] as Uint8List?;
    final existingRidx = msg[3] as Uint8List?;
    final recipe = ReuseRecipe.fromJson((msg[4]! as Map<Object?, Object?>).cast<String, Object?>());
    final buildCidx = msg[5]! as bool;
    final buildRidx = msg[6]! as bool;

    final packs = [for (final b in packBytes) Pack.open(b)];
    Uint8List? cidxBytes;
    SidecarUpdateStats? cidxStats;
    Uint8List? ridxBytes;
    SidecarUpdateStats? ridxStats;

    if (buildCidx) {
      final prev = existingCidx == null ? null : CorpusSidecarIndex.open(existingCidx);
      final res = CorpusSidecarIndex.update(
        packs,
        existing: prev,
        onProgress: (done, total, id) {
          final frac = (done / (total == 0 ? 1 : total)) * (buildRidx ? 0.5 : 1.0);
          send.send(['progress', frac, 'Indexing .folio-cidx ($id)', done, total]);
        },
      );
      cidxBytes = res.index.toBytes();
      cidxStats = res.stats;
    }

    if (buildRidx) {
      final prev = existingRidx == null ? null : ReuseSidecarIndex.open(existingRidx);
      final res = ReuseSidecarIndex.update(
        packs,
        existing: prev,
        recipe: recipe,
        onProgress: (done, total, id) {
          final frac =
              (buildCidx ? 0.5 : 0.0) + (done / (total == 0 ? 1 : total)) * (buildCidx ? 0.5 : 1.0);
          send.send(['progress', frac, 'Indexing .folio-ridx ($id)', done, total]);
        },
      );
      ridxBytes = res.index.toBytes();
      ridxStats = res.stats;
    }

    send.send(['progress', 1.0, 'Done', packs.length, packs.length]);
    send.send([
      'done',
      DhSidecarBuildResult(
        cidxBytes: cidxBytes,
        cidxStats: cidxStats,
        ridxBytes: ridxBytes,
        ridxStats: ridxStats,
      ),
    ]);
  } catch (e) {
    send.send(['error', '$e']);
  }
}

DhBackgroundJob<DhReuseTaskResult> startReuseJobImpl(
  List<Uint8List> packBytes,
  ReuseRecipe recipe, {
  Set<String> commonSourceIds = const {},
  bool forceCooperative = false,
}) {
  if (forceCooperative) {
    return runReuseCooperative(packBytes, recipe, commonSourceIds: commonSourceIds);
  }
  return _spawnJob<DhReuseTaskResult>(_reuseIsolateEntry, [
    packBytes,
    recipe.toJson(),
    commonSourceIds.toList(),
  ]);
}

DhBackgroundJob<DocumentFeatureMatrix> startMatrixJobImpl(
  List<Uint8List> packBytes, {
  FeatureUnit unit = FeatureUnit.auto,
  DfmWeighting weighting = DfmWeighting.raw,
  bool byPart = false,
  int maxFeatures = 250,
  bool forceCooperative = false,
}) {
  if (forceCooperative) {
    return runMatrixCooperative(
      packBytes,
      unit: unit,
      weighting: weighting,
      byPart: byPart,
      maxFeatures: maxFeatures,
    );
  }
  return _spawnJob<DocumentFeatureMatrix>(_matrixIsolateEntry, [
    packBytes,
    unit.index,
    weighting.index,
    byPart,
    maxFeatures,
  ]);
}

DhBackgroundJob<DhSidecarBuildResult> startSidecarBuildJobImpl(
  List<Uint8List> packBytes, {
  Uint8List? existingCidx,
  Uint8List? existingRidx,
  ReuseRecipe recipe = const ReuseRecipe(),
  bool buildCidx = true,
  bool buildRidx = true,
  bool forceCooperative = false,
}) {
  if (forceCooperative) {
    return runSidecarBuildCooperative(
      packBytes,
      existingCidx: existingCidx,
      existingRidx: existingRidx,
      recipe: recipe,
      buildCidx: buildCidx,
      buildRidx: buildRidx,
    );
  }
  return _spawnJob<DhSidecarBuildResult>(_sidecarIsolateEntry, [
    packBytes,
    existingCidx,
    existingRidx,
    recipe.toJson(),
    buildCidx,
    buildRidx,
  ]);
}
