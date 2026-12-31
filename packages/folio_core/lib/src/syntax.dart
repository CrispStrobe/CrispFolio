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
    return _letter.hasMatch(text) ? text.replaceAll(_trailingPunct, '') : text;
  }
}

final _letter = RegExp(r'\p{L}', unicode: true);
final _trailingPunct = RegExp(r'[\s,.;·:]+$');

/// No sentence reaches further than this from its main word.
const _reach = 400;

final _treeCache = Expando<Map<int, SyntaxWord?>>();
const _treeCacheMax = 16;

/// Whether [pack] has syntax connecting the word at [token] to another word,
/// without building the whole sentence tree.
bool hasSyntaxAt(Pack pack, int token) {
  final heads = pack.layer('head');
  if (heads == null || token < 0 || token >= pack.tokenCount) return false;
  if (heads.terms.length == 0 || (heads.terms.length == 1 && heads.terms[0].isEmpty)) {
    return false;
  }
  final (start, end) = pack.writtenWord(token);
  for (var t = start; t < end; t++) {
    final raw = heads.value(t);
    if (raw.isEmpty) continue;
    final head = int.tryParse(raw);
    if (head != null && head >= 0 && head < pack.tokenCount && (head < start || head >= end)) {
      return true;
    }
  }
  // The root of a sentence has no head of its own, so check if another word in
  // the same passage depends on it.
  final passage = pack.passageOf(start);
  final pStart = pack.start(passage), pEnd = pack.end(passage);
  for (var t = pStart; t < pEnd; t++) {
    if (t >= start && t < end) continue;
    final raw = heads.value(t);
    if (raw.isEmpty) continue;
    final head = int.tryParse(raw);
    if (head != null && head >= start && head < end) return true;
  }
  return false;
}

/// The tree of the sentence with the word at [token], or null if the text has
/// no syntax there. Words that nothing connects, such as punctuation, are left
/// out.
SyntaxWord? sentenceTree(Pack pack, int token) {
  final heads = pack.layer('head');
  if (heads == null) return null;
  if (heads.terms.length == 0 || (heads.terms.length == 1 && heads.terms[0].isEmpty)) {
    return null;
  }
  final after = pack.layer('after')!;
  // The parts of a written word stand together, as they do in the text.
  int? above(int from) {
    final (start, end) = pack.writtenWord(from);
    for (var t = start; t < end; t++) {
      final raw = heads.value(t);
      if (raw.isEmpty) continue;
      final head = int.tryParse(raw);
      if (head == null || head < 0 || head >= pack.tokenCount) continue;
      final word = (head == 0 || after.value(head - 1).isNotEmpty)
          ? head
          : pack.writtenWord(head).$1;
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

  final cache = _treeCache[pack] ??= <int, SyntaxWord?>{};
  if (cache.containsKey(root)) return cache[root];

  final relations = pack.layer('relation');
  SyntaxWord word(int from) {
    final (start, end) = pack.writtenWord(from);
    var relation = '';
    for (var t = start; t < end && relation.isEmpty; t++) {
      final raw = heads.value(t);
      if (raw.isEmpty) continue;
      final head = int.tryParse(raw);
      if (head == null || (head >= start && head < end)) continue;
      relation = relations?.value(t) ?? '';
    }
    return SyntaxWord._(start, end, relation);
  }

  final below = <int, List<int>>{};
  final last = root + _reach < pack.tokenCount ? root + _reach : pack.tokenCount;
  var t = root > _reach ? pack.writtenWord(root - _reach).$1 : 0;
  if (t < last) {
    final wordStart = <int, int>{};
    var passage = pack.passageOf(t);
    var passageEnd = pack.end(passage);
    while (t < last) {
      while (t >= passageEnd) {
        passage++;
        passageEnd = pack.end(passage);
      }
      var end = t + 1;
      while (end < passageEnd && after.value(end - 1).isEmpty) {
        end++;
      }
      for (var k = t; k < end; k++) {
        wordStart[k] = t;
      }
      if (t != root) {
        for (var k = t; k < end; k++) {
          final raw = heads.value(k);
          if (raw.isEmpty) continue;
          final head = int.tryParse(raw);
          if (head == null || head < 0 || head >= pack.tokenCount) continue;
          final int parent;
          if (wordStart[head] case final cached?) {
            parent = cached;
          } else if (after.value(head).isNotEmpty &&
              (head == 0 || after.value(head - 1).isNotEmpty)) {
            parent = wordStart[head] = head;
          } else {
            parent = wordStart[head] = pack.writtenWord(head).$1;
          }
          if (parent != t) {
            (below[parent] ??= []).add(t);
            break;
          }
        }
      }
      t = end;
    }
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
  final result = tree.children.isEmpty ? null : tree;
  if (cache.length >= _treeCacheMax) cache.remove(cache.keys.first);
  return cache[root] = result;
}

/// What [word] is to the one above it, in plain words, or null at the top.
String? relationName(SyntaxWord word) =>
    word.relation.isEmpty ? null : explainRelation(word.relation);
