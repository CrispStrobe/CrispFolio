import 'dart:async';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show CancellationToken, CancelledException;

import 'dh_worker_io.dart' if (dart.library.js_interop) 'dh_worker_web.dart' as impl;

/// Streaming progress update emitted by a background DH workbench job (DH-40).
class DhTaskProgress {
  const DhTaskProgress({
    required this.fraction,
    required this.stage,
    this.done = 0,
    this.total = 0,
  });

  /// Completion fraction in `0.0..1.0`.
  final double fraction;

  /// Human-readable current stage label (e.g. `"Indexing shingles"`).
  final String stage;
  final int done;
  final int total;
}

/// Output of a background lexical reuse + clustering + citation-graph run.
class DhReuseTaskResult {
  const DhReuseTaskResult({
    required this.indexedShingles,
    required this.matches,
    required this.clusters,
    required this.citationGraph,
  });

  final int indexedShingles;
  final List<ReuseMatch> matches;
  final List<ReuseCluster> clusters;
  final IntertextualGraph citationGraph;
}

/// Output of a background incremental sidecar index build (`.folio-cidx` / `.folio-ridx`).
class DhSidecarBuildResult {
  const DhSidecarBuildResult({this.cidxBytes, this.cidxStats, this.ridxBytes, this.ridxStats});

  final Uint8List? cidxBytes;
  final SidecarUpdateStats? cidxStats;
  final Uint8List? ridxBytes;
  final SidecarUpdateStats? ridxStats;
}

/// Cancellable handle for a long-running DH workbench computation with streaming
/// [progress] updates (DH-40).
class DhBackgroundJob<T> {
  DhBackgroundJob({required this.progress, required this.result, required void Function() onCancel})
    : _onCancelCallback = onCancel;

  final Stream<DhTaskProgress> progress;
  final Future<T> result;
  final void Function() _onCancelCallback;
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  /// Immediately stops the background worker (killing the native isolate or
  /// triggering the cooperative [CancellationToken]) and completes [result]
  /// with [CancelledException].
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _onCancelCallback();
  }
}

/// Runs a text-reuse scan (`ReuseIndex`, clustering, and citation graph) off
/// the Flutter UI thread (native `Isolate.spawn`, or cooperative chunks on Web
/// and when [forceCooperative] is true).
DhBackgroundJob<DhReuseTaskResult> startReuseJob(
  List<Uint8List> packBytes,
  ReuseRecipe recipe, {
  Set<String> commonSourceIds = const {},
  bool forceCooperative = false,
}) => impl.startReuseJobImpl(
  packBytes,
  recipe,
  commonSourceIds: commonSourceIds,
  forceCooperative: forceCooperative,
);

/// Builds a [DocumentFeatureMatrix] off the Flutter UI thread with progress
/// updates and cancellation.
DhBackgroundJob<DocumentFeatureMatrix> startMatrixJob(
  List<Uint8List> packBytes, {
  FeatureUnit unit = FeatureUnit.auto,
  DfmWeighting weighting = DfmWeighting.raw,
  bool byPart = false,
  int maxFeatures = 250,
  bool forceCooperative = false,
}) => impl.startMatrixJobImpl(
  packBytes,
  unit: unit,
  weighting: weighting,
  byPart: byPart,
  maxFeatures: maxFeatures,
  forceCooperative: forceCooperative,
);

/// Incrementally builds/updates `.folio-cidx` and `.folio-ridx` sidecars off
/// the Flutter UI thread with per-pack streaming progress and cancellation.
DhBackgroundJob<DhSidecarBuildResult> startSidecarBuildJob(
  List<Uint8List> packBytes, {
  Uint8List? existingCidx,
  Uint8List? existingRidx,
  ReuseRecipe recipe = const ReuseRecipe(),
  bool buildCidx = true,
  bool buildRidx = true,
  bool forceCooperative = false,
}) => impl.startSidecarBuildJobImpl(
  packBytes,
  existingCidx: existingCidx,
  existingRidx: existingRidx,
  recipe: recipe,
  buildCidx: buildCidx,
  buildRidx: buildRidx,
  forceCooperative: forceCooperative,
);

/// Pure-Dart cooperative runner shared by Web and Flutter `FakeAsync` tests.
DhBackgroundJob<DhReuseTaskResult> runReuseCooperative(
  List<Uint8List> packBytes,
  ReuseRecipe recipe, {
  Set<String> commonSourceIds = const {},
}) {
  final controller = StreamController<DhTaskProgress>.broadcast();
  final token = CancellationToken();
  final completer = Completer<DhReuseTaskResult>();

  Future<void> work() async {
    try {
      token.throwIfCancelled();
      controller.add(
        DhTaskProgress(
          fraction: 0.1,
          stage: 'Opening ${packBytes.length} texts…',
          total: packBytes.length,
        ),
      );
      final packs = [for (final b in packBytes) Pack.open(b)];
      await Future<void>.delayed(Duration.zero);
      token.throwIfCancelled();

      var shingles = 0;
      var matches = <ReuseMatch>[];
      if (recipe.mode != ReuseMode.paraphrase) {
        controller.add(const DhTaskProgress(fraction: 0.35, stage: 'Indexing winnowing shingles…'));
        final index = ReuseIndex.build(packs, recipe: recipe);
        shingles = index.indexedShingles;
        await Future<void>.delayed(Duration.zero);
        token.throwIfCancelled();

        controller.add(const DhTaskProgress(fraction: 0.65, stage: 'Aligning candidate passages…'));
        matches = index.scanAll();
        await Future<void>.delayed(Duration.zero);
        token.throwIfCancelled();
      }
      if (commonSourceIds.isNotEmpty) {
        matches = annotateCommonSources(matches, commonSourceIds);
      }
      matches.sort((a, b) => b.score.compareTo(a.score));
      matches = matches.take(recipe.maxResults).toList();

      controller.add(const DhTaskProgress(fraction: 0.88, stage: 'Clustering & citation graph…'));
      final packYears = <String, int>{for (final p in packs) p.info.id: ?inferPackYear(p.info)};
      final clusters = clusterReuses(matches, packYears: packYears);
      final graph = buildCitationGraph(packs, reuseMatches: matches);
      token.throwIfCancelled();

      controller.add(const DhTaskProgress(fraction: 1.0, stage: 'Done'));
      completer.complete(
        DhReuseTaskResult(
          indexedShingles: shingles,
          matches: matches,
          clusters: clusters,
          citationGraph: graph,
        ),
      );
    } on CancelledException catch (e) {
      if (!completer.isCompleted) completer.completeError(e);
    } catch (e, st) {
      if (!completer.isCompleted) completer.completeError(e, st);
    } finally {
      await controller.close();
    }
  }

  unawaited(work());
  return DhBackgroundJob<DhReuseTaskResult>(
    progress: controller.stream,
    result: completer.future,
    onCancel: () {
      token.cancel();
      if (!completer.isCompleted) completer.completeError(const CancelledException());
    },
  );
}

DhBackgroundJob<DocumentFeatureMatrix> runMatrixCooperative(
  List<Uint8List> packBytes, {
  FeatureUnit unit = FeatureUnit.auto,
  DfmWeighting weighting = DfmWeighting.raw,
  bool byPart = false,
  int maxFeatures = 250,
}) {
  final controller = StreamController<DhTaskProgress>.broadcast();
  final token = CancellationToken();
  final completer = Completer<DocumentFeatureMatrix>();

  Future<void> work() async {
    try {
      token.throwIfCancelled();
      controller.add(
        const DhTaskProgress(fraction: 0.25, stage: 'Building document-feature matrix…'),
      );
      final packs = [for (final b in packBytes) Pack.open(b)];
      await Future<void>.delayed(Duration.zero);
      token.throwIfCancelled();
      final dfm = buildDocumentFeatureMatrix(
        packs,
        unit: unit,
        weighting: weighting,
        byPart: byPart,
        maxFeatures: maxFeatures,
      );
      token.throwIfCancelled();
      controller.add(const DhTaskProgress(fraction: 1.0, stage: 'Done'));
      completer.complete(dfm);
    } on CancelledException catch (e) {
      if (!completer.isCompleted) completer.completeError(e);
    } catch (e, st) {
      if (!completer.isCompleted) completer.completeError(e, st);
    } finally {
      await controller.close();
    }
  }

  unawaited(work());
  return DhBackgroundJob<DocumentFeatureMatrix>(
    progress: controller.stream,
    result: completer.future,
    onCancel: () {
      token.cancel();
      if (!completer.isCompleted) completer.completeError(const CancelledException());
    },
  );
}

DhBackgroundJob<DhSidecarBuildResult> runSidecarBuildCooperative(
  List<Uint8List> packBytes, {
  Uint8List? existingCidx,
  Uint8List? existingRidx,
  ReuseRecipe recipe = const ReuseRecipe(),
  bool buildCidx = true,
  bool buildRidx = true,
}) {
  final controller = StreamController<DhTaskProgress>.broadcast();
  final token = CancellationToken();
  final completer = Completer<DhSidecarBuildResult>();

  Future<void> work() async {
    try {
      token.throwIfCancelled();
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
            token.throwIfCancelled();
            controller.add(
              DhTaskProgress(
                fraction: (done / (total == 0 ? 1 : total)) * (buildRidx ? 0.5 : 1.0),
                stage: 'Indexing .folio-cidx ($id)',
                done: done,
                total: total,
              ),
            );
          },
        );
        cidxBytes = res.index.toBytes();
        cidxStats = res.stats;
      }
      await Future<void>.delayed(Duration.zero);
      token.throwIfCancelled();

      if (buildRidx) {
        final prev = existingRidx == null ? null : ReuseSidecarIndex.open(existingRidx);
        final res = ReuseSidecarIndex.update(
          packs,
          existing: prev,
          recipe: recipe,
          onProgress: (done, total, id) {
            token.throwIfCancelled();
            controller.add(
              DhTaskProgress(
                fraction:
                    (buildCidx ? 0.5 : 0.0) +
                    (done / (total == 0 ? 1 : total)) * (buildCidx ? 0.5 : 1.0),
                stage: 'Indexing .folio-ridx ($id)',
                done: done,
                total: total,
              ),
            );
          },
        );
        ridxBytes = res.index.toBytes();
        ridxStats = res.stats;
      }

      token.throwIfCancelled();
      controller.add(const DhTaskProgress(fraction: 1.0, stage: 'Done'));
      completer.complete(
        DhSidecarBuildResult(
          cidxBytes: cidxBytes,
          cidxStats: cidxStats,
          ridxBytes: ridxBytes,
          ridxStats: ridxStats,
        ),
      );
    } on CancelledException catch (e) {
      if (!completer.isCompleted) completer.completeError(e);
    } catch (e, st) {
      if (!completer.isCompleted) completer.completeError(e, st);
    } finally {
      await controller.close();
    }
  }

  unawaited(work());
  return DhBackgroundJob<DhSidecarBuildResult>(
    progress: controller.stream,
    result: completer.future,
    onCancel: () {
      token.cancel();
      if (!completer.isCompleted) completer.completeError(const CancelledException());
    },
  );
}
