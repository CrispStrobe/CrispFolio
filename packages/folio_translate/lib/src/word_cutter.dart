import 'byte_pieces.dart';
import 'gguf.dart';
import 'tokenizer.dart';
import 'wordpiece.dart';

/// Cuts single words into the numbers of the pieces that RoBERTa or
/// XLM-RoBERTa knows, as if they stood within a sentence.
List<int> Function(String word) wordCutter(GgufFile file) {
  if (file.values['tokenizer.ggml.pre'] == 'bert') {
    final pieces = WordPieces(file);
    // Multilingual cased BERT retains accents and case.
    return (word) => [for (final unit in pieces.units(word)) ...pieces.pieces(unit[0]!)];
  }
  if (file.values['tokenizer.ggml.model'] == 'gpt2') {
    final pieces = BytePieces(file);
    return (word) => pieces.encode(' $word');
  }
  final tokens = (file.values['tokenizer.ggml.tokens'] as List).cast<String>();
  final unknown = file.values['tokenizer.ggml.unknown_token_id'] as int;
  final scores = file.values['tokenizer.ggml.scores'];
  var types = file.values['tokenizer.ggml.token_type'];
  // CrispEmbed exports SentencePiece Unigram (type 2) with scores and
  // explicit special IDs. Only the Ollama layout includes a type per token.
  if (types == null && file.values['tokenizer.ggml.type'] == 2) {
    final controls = {
      for (final name in ['bos', 'eos', 'padding'])
        if (file.values['tokenizer.ggml.${name}_token_id'] case final int id) id,
    };
    types = [
      for (final (i, token) in tokens.indexed)
        if (i == unknown) 2 else if (controls.contains(i) || token == '<mask>') 3 else 1,
    ];
  }
  if (scores is! List ||
      scores.length != tokens.length ||
      types is! List ||
      types.length != tokens.length) {
    throw const FormatException('Incomplete SentencePiece vocabulary');
  }
  final pieces = Pieces(tokens, scores, types);
  final ids = {for (final (i, t) in tokens.indexed) t: i};
  final normalise = Normaliser(file.values['tokenizer.ggml.precompiled_charsmap']);
  return (word) => [for (final p in pieces.divide(normalise(word))) ids[p] ?? unknown];
}
