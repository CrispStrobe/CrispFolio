import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';

import 'link_models.dart';
import 'meaning.dart';
import 'models.dart';

/// The best of the [installed] models to tell which sentences of [source] and
/// [translation] mean the same. Null if none knows both languages, if it would
/// take many minutes, or if the texts are divided alike and need no matching.
MeaningSearchModel? alignmentModel(
  Set<String> installed,
  Pack source,
  Pack translation, {
  bool fast = false,
}) =>
    dividedAlike(source, translation) ||
        !isSoonLinked(source, translation, judged: true, fast: fast)
    ? null
    : meaningModels.where((m) => m.languages.isEmpty && installed.contains(m.id)).firstOrNull;

/// Lets a [TextMatcher] ask the [model] how close two sentences are. The model
/// reads every sentence once.
///
/// Texts in the same language all point much the same way. So each direction
/// loses the average of its text, and 0 is what any two sentences have in
/// common.
Future<double Function(int source, int translation)> alignmentSemantics(
  Encoder encoder,
  MeaningSearchModel model,
  TextMatcher matcher,
) async => similarityOf(await sentenceDirections(encoder, model, piecesOf(matcher)!));

/// The sentences of two texts that are to be matched.
typedef SentencePieces = ({List<String> source, List<String> translation});

/// The sentences for [sentenceDirections]. Null if both texts are divided alike
/// and there is no [matcher].
SentencePieces? piecesOf(TextMatcher? matcher) =>
    matcher == null ? null : (source: matcher.sourcePieces, translation: matcher.translationPieces);

/// What a model says of [SentencePieces]: [width] numbers for each, one after the
/// other, so that they can be sent to another isolate or worker.
typedef SentenceDirections = ({Float32List source, Float32List translation, int width});

/// The first part of [alignmentSemantics]. [onProgress] hears what share is done,
/// and ends the work by throwing.
Future<SentenceDirections> sentenceDirections(
  Encoder encoder,
  MeaningSearchModel model,
  SentencePieces pieces, {
  void Function(double done)? onProgress,
}) async {
  final all = pieces.source.length + pieces.translation.length;
  var done = 0, width = 0, dimension = 0;
  Future<Float32List> directions(List<String> pieces) async {
    final rows = <Float32List>[];
    if (pieces.isEmpty) return Float32List(0);
    await for (final row in encoder.encode([for (final p in pieces) forModel(model, p)])) {
      if (rows.length >= pieces.length ||
          row.isEmpty ||
          row.any((x) => !x.isFinite) ||
          (rows.isNotEmpty && row.length != rows.first.length)) {
        throw const FormatException('Invalid embedding batch');
      }
      rows.add(Float32List.fromList(row));
      onProgress?.call(++done / all);
    }
    if (rows.length != pieces.length) throw const FormatException('Invalid embedding batch');
    final average = Float32List(rows.first.length);
    for (final row in rows) {
      for (var i = 0; i < row.length; i++) {
        average[i] += row[i] / rows.length;
      }
    }
    final nextWidth = (average.length + 3) ~/ 4 * 4;
    if (dimension != 0 && dimension != average.length) {
      throw const FormatException('Invalid embedding batch');
    }
    dimension = average.length;
    width = nextWidth;
    final out = Float32List(rows.length * width);
    for (final (r, row) in rows.indexed) {
      final own = Float32List.sublistView(out, r * width, (r + 1) * width);
      for (var i = 0; i < row.length; i++) {
        own[i] = row[i] - average[i];
      }
      own.setAll(0, toLength1(own));
    }
    return out;
  }

  final source = await directions(pieces.source);
  return (source: source, translation: await directions(pieces.translation), width: width);
}

/// How close two sentences are, see [TextMatcher.similarity].
double Function(int source, int translation) similarityOf(SentenceDirections directions) {
  final width = directions.width ~/ 4;
  // Copies, since numbers from a browser may not lie where they can be read by fours.
  final source = Float32x4List.sublistView(Float32List.fromList(directions.source));
  final translation = Float32x4List.sublistView(Float32List.fromList(directions.translation));
  return (int s, int t) {
    final a = s * width, b = t * width;
    var sum = Float32x4.zero();
    for (var i = 0; i < width; i++) {
      sum += source[a + i] * translation[b + i];
    }
    return sum.x + sum.y + sum.z + sum.w;
  };
}
