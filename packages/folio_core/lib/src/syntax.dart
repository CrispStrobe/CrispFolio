import 'pack.dart';
import 'universal.dart';

/// A written word in the tree of its sentence, with what depends on it.
class SyntaxWord {
  SyntaxWord._(this.from, this.to, this.relation);

  /// The tokens of the word; [to] is exclusive.
  final int from, to;

  /// What the word is to the one above it, as the text names it. Empty at the
  /// top or where the text does not say.
  final String relation;

  /// The words that depend on this one, in the order of the text.
  final children = <SyntaxWord>[];

  /// This word and all below it, each with its depth.
  Iterable<(int, SyntaxWord)> get lines sync* {
    yield (0, this);
    for (final c in children) {
      for (final (depth, word) in c.lines) {
        yield (depth + 1, word);
      }
    }
  }

  String text(Pack pack) {
    final text = pack.text(from, to).trim();
    return _letter.hasMatch(text) ? text.replaceAll(RegExp(r'[\s,.;·:]+$'), '') : text;
  }
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// No sentence reaches further than this from its main word.
const _reach = 400;

/// The tree of the sentence with the word at [token], or null if the text has
/// no syntax there. Words that nothing connects, such as punctuation, are left
/// out.
SyntaxWord? sentenceTree(Pack pack, int token) {
  final heads = pack.layer('head');
  if (heads == null) return null;
  // The parts of a written word stand together, as they do in the text.
  int? above(int from) {
    final (start, end) = pack.writtenWord(from);
    for (var t = start; t < end; t++) {
      final head = int.tryParse(heads.value(t));
      if (head == null || head < 0 || head >= pack.tokenCount) continue;
      final (word, _) = pack.writtenWord(head);
      if (word != start) return word;
    }
    return null;
  }

  var root = pack.writtenWord(token).$1;
  // A few sentences go in circles.
  final seen = {root};
  for (var next = above(root); next != null && seen.add(next); next = above(root)) {
    root = next;
  }

  final relations = pack.layer('relation');
  SyntaxWord word(int from) {
    final (start, end) = pack.writtenWord(from);
    var relation = '';
    for (var t = start; t < end && relation.isEmpty; t++) {
      final head = int.tryParse(heads.value(t));
      if (head == null || (head >= start && head < end)) continue;
      relation = relations?.value(t) ?? '';
    }
    return SyntaxWord._(start, end, relation);
  }

  final below = <int, List<int>>{};
  final last = root + _reach < pack.tokenCount ? root + _reach : pack.tokenCount;
  for (var t = root > _reach ? pack.writtenWord(root - _reach).$1 : 0; t < last;) {
    final (_, end) = pack.writtenWord(t);
    if (above(t) case final head? when t != root) (below[head] ??= []).add(t);
    t = end;
  }
  final tree = SyntaxWord._(root, pack.writtenWord(root).$2, '');
  final placed = {root};
  void grow(SyntaxWord parent) {
    for (final t in below[parent.from] ?? const <int>[]) {
      if (!placed.add(t)) continue;
      final child = word(t);
      grow(child);
      // A comma can hold two parts together, but mostly it holds nothing.
      final letters = _letter.hasMatch(pack.text(child.from, child.to));
      if (letters || child.children.isNotEmpty) parent.children.add(child);
    }
  }

  grow(tree);
  return tree.children.isEmpty ? null : tree;
}

/// What [word] is to the one above it, in plain words, or null at the top.
String? relationName(SyntaxWord word) =>
    word.relation.isEmpty ? null : explainRelation(word.relation);
