import 'dart:math';

import 'package:folio_core/folio_core.dart' show decompose;

import 'gguf.dart';

/// Cuts text into the pieces a BERT model knows. Follows the tokenizers of
/// Hugging Face: `BertNormalizer`, `BertPreTokenizer` and `WordPiece`, and for
/// models that bring rules of their own, `Replace` and `Split`.
class WordPieces {
  WordPieces(GgufFile file)
    : tokens = (file.values['tokenizer.ggml.tokens'] as List).cast(),
      start = file.values['tokenizer.ggml.cls_token_id'] as int,
      end =
          (file.values['tokenizer.ggml.separator_token_id'] ??
                  file.values['tokenizer.ggml.sep_token_id'])
              as int,
      unknown = file.values['tokenizer.ggml.unknown_token_id'] as int {
    for (final (i, t) in tokens.indexed) {
      _ids[t] = i;
      _longest = max(_longest, t.length);
    }
    if (file.values['tokenizer.folio.split'] case final String pattern) {
      _own = true;
      _unit = _regExp(pattern);
      final replace = file.values['tokenizer.folio.replace'] as List? ?? const [];
      for (var i = 0; i < replace.length; i += 2) {
        _replace.add((_regExp(replace[i] as String), replace[i + 1] as String));
      }
    }
  }

  final List<String> tokens;

  /// The numbers of the marks before and after a text, and of what is unknown.
  final int start, end, unknown;
  final _ids = <String, int>{};
  int _longest = 0;
  var _own = false;
  final _replace = <(RegExp, String)>[];

  /// A word or a punctuation mark.
  RegExp _unit = RegExp('[$_marks]|[^\\s$_marks]+', unicode: true);
  static const _marks = r'!-/:-@\[-`{-~\p{P}';

  /// Patterns are written for another library, which knows letters of all
  /// scripts by `\w`.
  static RegExp _regExp(String pattern) {
    const letters = r'\p{Alphabetic}\p{M}\p{Nd}\p{Pc}';
    final out = StringBuffer();
    var inside = false;
    for (var i = 0; i < pattern.length; i++) {
      final c = pattern[i];
      if (c == r'\' && i + 1 < pattern.length) {
        final next = pattern[++i];
        out.write(switch (next) {
          'w' => inside ? letters : '[$letters]',
          '"' || "'" => next,
          _ => '$c$next',
        });
        continue;
      }
      if (c == '[') inside = true;
      if (c == ']') inside = false;
      out.write(c);
    }
    return RegExp('$out', unicode: true);
  }

  static final _noSpacing = RegExp(r'\p{Mn}', unicode: true);
  static final _combining = RegExp(r'\p{M}', unicode: true);
  static final _control = RegExp(r'[\x00\uFFFD]|(?![\t\n\r])\p{C}', unicode: true);

  /// What the model reads: small letters without accents or points. A capital
  /// sigma becomes the same letter everywhere, also at the end of a word, which
  /// browsers would do differently.
  String normalise(String text) {
    if (!_own) {
      return String.fromCharCodes(
        decompose(text.replaceAll(_control, '')),
      ).replaceAll(_noSpacing, '').replaceAll('Σ', 'σ').toLowerCase();
    }
    var out = String.fromCharCodes(decompose(text)).toLowerCase().replaceAll(_combining, '');
    for (final (pattern, by) in _replace) {
      out = out.replaceAll(pattern, by);
    }
    return out;
  }

  /// The words and marks of [text], which has been normalised.
  Iterable<Match> units(String text) => _unit.allMatches(text);

  /// The numbers of the pieces of a unit.
  List<int> pieces(String unit) {
    if (unit.length > 100 && unit.runes.length > 100) return [unknown];
    final out = <int>[];
    for (var from = 0; from < unit.length;) {
      final before = from == 0 ? '' : '##';
      var to = min(unit.length, from + _longest);
      int? id;
      while (to > from && (id = _ids[before + unit.substring(from, to)]) == null) {
        to--;
      }
      if (id == null) return [unknown];
      out.add(id);
      from = to;
    }
    return out;
  }

  /// The numbers of [text] with the marks at both ends, at most [longest].
  List<int> encode(String text, {required int longest}) => [
    start,
    ...units(normalise(text)).expand((m) => pieces(m[0]!)).take(longest - 2),
    end,
  ];
}
