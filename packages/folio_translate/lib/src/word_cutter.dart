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
  final pieces = Pieces(
    tokens,
    file.values['tokenizer.ggml.scores'] as List,
    file.values['tokenizer.ggml.token_type'] as List,
  );
  final ids = {for (final (i, t) in tokens.indexed) t: i};
  final unknown = file.values['tokenizer.ggml.unknown_token_id'] as int;
  final normalise = Normaliser(file.values['tokenizer.ggml.precompiled_charsmap']);
  return (word) => [for (final p in pieces.divide(normalise(word))) ids[p] ?? unknown];
}
