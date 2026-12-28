import 'package:folio_core/folio_core.dart';
import 'report.dart';

/// Gives [result] the [speakerLayer] of [other], another edition of the same work that marks who speaks.
///
/// Its words are looked up by themselves and in their order, since the two may count their lines
/// differently. One that the other edition does not have gets the speaker who has the words around it,
/// and between two speakers the share of each tells whose it is.
/// Where less than [least] of the text is also in the other, it may be another recension: it gets a warning
/// and no speakers.
void carrySpeakers(ImportResult result, Pack other, {double least = 0.8}) {
  final names = other.layer(speakerLayer), written = other.layer('text')!;
  if (names == null) return;
  final language = result.pack.info.language;
  final same = sameWords(
    [for (final w in result.pack.words) fold(w, language)],
    [for (var t = 0; t < other.tokenCount; t++) fold(written.value(t), language)],
  );
  if (same.nonNulls.length < same.length * least) {
    result.warn('speakers of another edition that differs too much');
    return;
  }
  final layer = List.filled(same.length, '');
  // The end of what is known, here and in the other edition.
  var here = 0, there = 0;
  for (var t = 0; t <= same.length; t++) {
    final at = t < same.length ? same[t] : (other.tokenCount, 0);
    if (at == null) continue;
    final own = t - here, others = at.$1 - there;
    for (var i = 0; i < own; i++) {
      var from = others > 0
          ? there + (2 * i + 1) * others ~/ (2 * own)
          : 2 * i < own && there > 0
          ? there - 1
          : there;
      if (from >= other.tokenCount) from = other.tokenCount - 1;
      // The name of a speaker may be a word there, which nobody says.
      while (names.value(from).isEmpty && from < at.$1 && from + 1 < other.tokenCount) {
        from++;
      }
      layer[here + i] = names.value(from);
    }
    if (t < same.length) layer[t] = names.value(at.$1);
    (here, there) = (t + 1, at.$1 + at.$2);
  }
  result.pack.layer(speakerLayer, layer);
}
