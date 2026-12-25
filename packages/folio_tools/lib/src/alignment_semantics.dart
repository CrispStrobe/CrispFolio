import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';

import 'meaning.dart';
import 'models.dart';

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
) async {
  Future<List<Float32x4List>> directions(List<String> pieces) async {
    final rows = await encoder.encode([for (final p in pieces) forModel(model, p)]).toList();
    if (rows.isEmpty) return const [];
    final average = Float32List(rows.first.length);
    for (final row in rows) {
      for (var i = 0; i < row.length; i++) {
        average[i] += row[i] / rows.length;
      }
    }
    return [
      for (final row in rows)
        () {
          final out = Float32List((row.length + 3) ~/ 4 * 4);
          for (var i = 0; i < row.length; i++) {
            out[i] = row[i] - average[i];
          }
          return Float32x4List.sublistView(toLength1(out));
        }(),
    ];
  }

  final source = await directions(matcher.sourcePieces);
  final translation = await directions(matcher.translationPieces);
  return (int s, int t) {
    final a = source[s], b = translation[t];
    var sum = Float32x4.zero();
    for (var i = 0; i < a.length; i++) {
      sum += a[i] * b[i];
    }
    return sum.x + sum.y + sum.z + sum.w;
  };
}
