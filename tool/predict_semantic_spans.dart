/// Local, label-free predictions for semantic_span_gold_eval.py. No reader
/// defaults, network access, annotation labels, or publication.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';

import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_gap_path.dart';
import 'semantic_gap_window_support.dart';
import 'semantic_mutual_eval.dart' show localScaling;
import 'semantic_retrieval_eval.dart' show canonicalSentence;
import 'semantic_vector_cache.dart';
import 'semantic_window_retrieval.dart';

const spanPolicySha = 'c44c04a77746767c71c07c8e5beca2a5a427341c8763b2cbb40bcaf96acfc5a8';
const spanPrompt = 'query: ';
const _model = BenchmarkEncoder.e5Small;
const _maxBytes = 8388608;
const _maxUnits = 256;
const _maxPairs = 250000;
const _maxCacheBytes = 67108864;

typedef SpanUnit = ({String id, String text});
typedef SpanSide = ({List<List<String>> windows, String digest});

/// Length-framed exact UTF-8, no normalisation, unambiguous over newlines and
/// NULs. Shared with span_prediction_input.py. No matching IDs across sides
/// are needed and IDs are never supplied to the model.
String spanSegmentationDigest(List<SpanUnit> units) {
  final bytes = BytesBuilder()..add(utf8.encode('crispfolio-span-segmentation-v1\n'));
  for (final u in units) {
    for (final value in [u.id, u.text]) {
      final encoded = utf8.encode(value);
      if (utf8.decode(encoded) != value || encoded.length > _maxBytes) {
        throw ArgumentError('Invalid UTF-8 or field size');
      }
      bytes.add((ByteData(4)..setUint32(0, encoded.length)).buffer.asUint8List());
      bytes.add(encoded);
    }
  }
  return sha256.convert(bytes.takeBytes()).toString();
}

Map<String, dynamic> _object(Object? raw, Set<String> keys) {
  if (raw is! Map<String, dynamic> || raw.length != keys.length || !keys.every(raw.containsKey)) {
    throw ArgumentError('Unexpected input fields; only label-free span input is accepted');
  }
  return raw;
}

String _string(Object? raw) {
  if (raw is! String || raw.trim().isEmpty) throw ArgumentError('Empty or invalid field');
  return raw;
}

SpanSide _side(Object? raw) {
  final side = _object(raw, {'edition', 'language', 'licence', 'revision', 'units'});
  for (final key in ['edition', 'language', 'licence', 'revision']) {
    _string(side[key]);
  }
  final list = side['units'];
  if (list is! List || list.isEmpty || list.length > _maxUnits) {
    throw ArgumentError('Span unit budget exceeded or empty side');
  }
  final units = <SpanUnit>[];
  final ids = <String>{};
  final windows = <List<String>>[];
  var windowCount = 0;
  for (final rawUnit in list) {
    final unit = _object(rawUnit, {'id', 'text'});
    final id = _string(unit['id']), text = _string(unit['text']);
    if (!ids.add(id)) throw ArgumentError('Duplicate span unit ID');
    units.add((id: id, text: text));
    final words = canonicalSentence(text);
    final w = overlappingWordWindows(words);
    windowCount += w.length;
    if (windowCount > _maxPairs) throw ArgumentError('Span window budget exceeded');
    windows.add(w);
  }
  return (windows: windows, digest: spanSegmentationDigest(units));
}

class SpanPredictionInput {
  SpanPredictionInput._(this.source, this.target, this.inputSha);
  final SpanSide source, target;
  final String inputSha;

  factory SpanPredictionInput.parse(List<int> raw) {
    if (raw.length > _maxBytes) throw ArgumentError('Span input byte budget exceeded');
    final data = _object(jsonDecode(utf8.decode(raw)), {'schema', 'source', 'target'});
    if (data['schema'] != 'span-input-v1') throw ArgumentError('Invalid span input schema');
    final a = _side(data['source']), b = _side(data['target']);
    int count(SpanSide s) => s.windows.fold(0, (n, w) => n + w.length);
    if (count(a) * count(b) > _maxPairs) throw ArgumentError('Span window pair budget exceeded');
    final result = SpanPredictionInput._(a, b, sha256.convert(raw).toString());
    if (result.texts.length > 4096) throw ArgumentError('Unique window budget exceeded');
    return result;
  }

  List<String> get texts => {
    for (final u in [...source.windows, ...target.windows]) ...u,
  }.toList();
  Map<String, Object> get identity =>
      vectorIdentity(texts, inputSha: inputSha, modelSha: _model.sha, prompt: spanPrompt);

  /// This is a fixed diagnostic policy, not trained on the supplied data.
  /// Verify every vector's shape and norm, then reuse the existing gap path
  /// and window support implementations. No labels enter either stage.
  Map<String, Object> predict(Map<String, Float32List> vectors, {required String cacheSha}) {
    final ordered = texts;
    if (vectors.length != ordered.length || !ordered.every(vectors.containsKey)) {
      throw ArgumentError('Vector sequence mismatch');
    }
    for (final v in vectors.values) {
      final norm = v.fold(0.0, (n, x) => n + x * x);
      if (v.length != 384 || !norm.isFinite || (norm - 1).abs() > .001) {
        throw ArgumentError('Wrong vector dimension or norm');
      }
    }
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(cacheSha) || cacheSha.length != 64) {
      throw ArgumentError('Invalid cache digest');
    }
    final a = source.windows, b = target.windows;
    GapPath? path;
    if (a.length > 1 && b.length > 1) {
      final sims = <(String, String), double>{};
      double sim(String x, String y) => sims.putIfAbsent((x, y), () {
        final vx = vectors[x]!, vy = vectors[y]!;
        var sum = 0.0;
        for (var k = 0; k < vx.length; k++) {
          sum += vx[k] * vy[k];
        }
        return sum;
      });
      final scores = localScaling([
        for (final x in a)
          [
            for (final y in b)
              balancedWindowScore([
                for (final w in x) [for (final z in y) sim(w, z)],
              ]),
          ],
      ], 10);
      final evidence = gapOmissionEvidence(
        scores,
        minimumScore: .01,
        extraUnitPenalty: .0025,
        guarded: false,
      );
      final scorer = GapCandidateScorer(
        scores,
        maxGroup: 2,
        minimumScore: .01,
        extraUnitPenalty: .0025,
        guarded: false,
        outsideMargin: 0,
      );
      path = filterGapWindowSupport(
        evidence.filter(0),
        a,
        b,
        sim,
        scorer,
        floor: .72,
        coverage: .25,
        minimumContrast: .01,
      );
    }
    return {
      'schema': 'span-predictions-v1',
      'policySha256': spanPolicySha,
      'sourceSegmentationSha256': source.digest,
      'targetSegmentationSha256': target.digest,
      'inputSha256': inputSha,
      'vectorCacheSha256': cacheSha,
      'modelSha256': _model.sha,
      'diagnosticStatus': path == null
          ? 'insufficient-competitors'
          : path.budgetExceeded
          ? 'budget'
          : path.ambiguous
          ? 'ambiguous'
          : 'scored',
      'blocks': [
        if (path != null && !path.budgetExceeded && !path.ambiguous)
          for (final p in path.blocks) {'from': p.from, 'to': p.to, 'start': p.start, 'end': p.end},
      ],
    };
  }
}

void main(List<String> args) {
  if ((args.length != 4 || args[0] != 'encode') && (args.length != 3 || args[0] != 'predict')) {
    throw ArgumentError(
      'Usage: predict_semantic_spans.dart encode INPUT MODEL CACHE | predict INPUT CACHE',
    );
  }
  final policy = File.fromUri(Platform.script.resolve('span_prediction_policy.json'));
  if (sha256.convert(policy.readAsBytesSync()).toString() != spanPolicySha ||
      meaningModels.firstWhere((m) => m.id == 'meaning').prompt != spanPrompt) {
    throw StateError('Frozen diagnostic policy changed');
  }
  final file = File(args[1]);
  if (file.lengthSync() > _maxBytes) throw ArgumentError('Span input byte budget exceeded');
  final input = SpanPredictionInput.parse(file.readAsBytesSync());
  final cache = File(args.last);
  if (cache.existsSync() && cache.lengthSync() > _maxCacheBytes) {
    throw ArgumentError('Vector cache byte budget exceeded');
  }
  if (args.first == 'encode') {
    final model = MeaningModel(GgufFile(xlwa.checked(args[2], _model.bytes, _model.sha)));
    resumeDiagnosticVectors(cache, input.texts, input.identity, (text) {
      if (model.encode('$spanPrompt$text', longest: 257).length > 256) {
        throw StateError('Truncated local window; resegment without labels');
      }
      return (vector: model.vector('$spanPrompt$text'), truncated: false);
    }, requireUntruncated: (_) => true);
  } else {
    final data = readDiagnosticVectors(cache, input.texts, input.identity);
    if (data.truncated != 0) throw StateError('Truncated local vector cache');
    stdout.writeln(
      const JsonEncoder.withIndent(
        '  ',
      ).convert(input.predict(data.vectors, cacheSha: data.digest)),
    );
  }
}
