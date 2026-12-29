import 'dart:math' as math;

import 'pack.dart';

/// UTF-16 ranges for visible tokens in exactly [Pack.passageText]. Flutter
/// paragraph selections, including astral characters and combining marks,
/// use UTF-16 rather than code point offsets.
typedef PrintedToken = ({int token, int start, int end});

class PassageTextOffsets {
  PassageTextOffsets(Pack pack, int passage) : text = pack.passageText(passage) {
    final words = pack.layer('text')!, after = pack.layer('after')!;
    var offset = pack.lead(passage).length;
    final visible = <PrintedToken>[];
    for (var t = pack.start(passage); t < pack.end(passage); t++) {
      final word = words.value(t);
      final end = math.min(offset + word.length, text.length);
      if (end > offset && word.trim().isNotEmpty) {
        visible.add((token: t, start: offset, end: end));
      }
      offset += word.length + after.value(t).length;
    }
    tokens = List.unmodifiable(visible);
  }

  final String text;
  late final List<PrintedToken> tokens;

  /// Lead punctuation and gaps select the next printed token; at the end of
  /// the passage select the last printed token. Zero-width tokens are skipped.
  PrintedToken? atOffset(int offset) {
    if (tokens.isEmpty) return null;
    var low = 0, high = tokens.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (tokens[mid].end <= offset) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return tokens[math.min(low, tokens.length - 1)];
  }

  PrintedToken? forToken(int token) {
    var low = 0, high = tokens.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (tokens[mid].token < token) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low < tokens.length && tokens[low].token == token ? tokens[low] : null;
  }
}
