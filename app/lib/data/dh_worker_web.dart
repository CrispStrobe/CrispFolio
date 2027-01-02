import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'dh_worker.dart';

/// Web/Wasm background DH worker fallback using cooperative async yielding and
/// [CancellationToken] so the browser event loop stays responsive (DH-40).
DhBackgroundJob<DhReuseTaskResult> startReuseJobImpl(
  List<Uint8List> packBytes,
  ReuseRecipe recipe, {
  Set<String> commonSourceIds = const {},
  bool forceCooperative = false,
}) => runReuseCooperative(packBytes, recipe, commonSourceIds: commonSourceIds);

DhBackgroundJob<DocumentFeatureMatrix> startMatrixJobImpl(
  List<Uint8List> packBytes, {
  FeatureUnit unit = FeatureUnit.auto,
  DfmWeighting weighting = DfmWeighting.raw,
  bool byPart = false,
  int maxFeatures = 250,
  bool forceCooperative = false,
}) => runMatrixCooperative(
  packBytes,
  unit: unit,
  weighting: weighting,
  byPart: byPart,
  maxFeatures: maxFeatures,
);

DhBackgroundJob<DhSidecarBuildResult> startSidecarBuildJobImpl(
  List<Uint8List> packBytes, {
  Uint8List? existingCidx,
  Uint8List? existingRidx,
  ReuseRecipe recipe = const ReuseRecipe(),
  bool buildCidx = true,
  bool buildRidx = true,
  bool forceCooperative = false,
}) => runSidecarBuildCooperative(
  packBytes,
  existingCidx: existingCidx,
  existingRidx: existingRidx,
  recipe: recipe,
  buildCidx: buildCidx,
  buildRidx: buildRidx,
);
