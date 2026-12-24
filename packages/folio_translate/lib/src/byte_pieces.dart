import 'dart:convert';

import 'gguf.dart';

/// Cuts words into the pieces that GPT-2, RoBERTa and their like know: letters
/// are taken as bytes, and pairs that are often together are joined, the most
/// frequent first (byte-pair encoding).
class BytePieces {
  BytePieces(GgufFile file) : unknown = file.values['tokenizer.ggml.unknown_token_id'] as int {
    final tokens = (file.values['tokenizer.ggml.tokens'] as List).cast<String>();
    for (final (i, t) in tokens.indexed) {
      _ids[t] = i;
    }
    final merges = (file.values['tokenizer.ggml.merges'] as List).cast<String>();
    for (final (i, m) in merges.indexed) {
      _ranks[m] = i;
    }
  }

  final int unknown;
  final _ids = <String, int>{}, _ranks = <String, int>{};
  final _seen = <String, List<int>>{};

  /// Letters, digits and other signs are never in one piece. A space belongs to
  /// what follows it.
  static final _unit = RegExp(
    r"'(?:s|t|re|ve|m|ll|d)| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)|\s+",
    unicode: true,
  );

  /// Each byte as a letter that can be seen.
  static final _letters = () {
    var next = 256;
    return [
      for (var b = 0; b < 256; b++)
        String.fromCharCode(
          b >= 0x21 && b <= 0x7E || b >= 0xA1 && b <= 0xAC || b >= 0xAE ? b : next++,
        ),
    ];
  }();

  /// The numbers of the pieces of [text].
  List<int> encode(String text) => [
    for (final m in _unit.allMatches(text)) ..._seen[m[0]!] ??= _join(m[0]!),
  ];

  List<int> _join(String unit) {
    final pieces = [for (final b in utf8.encode(unit)) _letters[b]];
    while (pieces.length > 1) {
      int? best;
      for (var i = 0; i + 1 < pieces.length; i++) {
        final rank = _ranks['${pieces[i]} ${pieces[i + 1]}'];
        if (rank != null && (best == null || rank < best)) best = rank;
      }
      if (best == null) break;
      for (var i = 0; i + 1 < pieces.length; i++) {
        if (_ranks['${pieces[i]} ${pieces[i + 1]}'] != best) continue;
        pieces[i] += pieces.removeAt(i + 1);
      }
    }
    return [for (final p in pieces) _ids[p] ?? unknown];
  }
}
