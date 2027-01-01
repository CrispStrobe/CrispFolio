part of '../details.dart';

/// The sentence of a word as a tree: below each word those that depend on it.
class _Sentence extends StatelessWidget {
  const _Sentence(this.pack, this.token, {required this.onWord});

  final Pack pack;
  final int token;
  final void Function(int token) onWord;

  @override
  Widget build(BuildContext context) {
    final tree = sentenceTree(pack, token);
    if (tree == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final style = readingStyle(context, pack.info.language, 19).copyWith(height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final (depth, word) in tree.lines) _line(theme, style, depth, word)],
    );
  }

  Widget _line(ThemeData theme, TextStyle wordStyle, int depth, SyntaxWord word) {
    final here = token >= word.from && token < word.to;
    final name = relationName(word);
    final relation = name == null ? null : trGrammar(name);
    return Semantics(
      button: true,
      selected: here,
      child: InkWell(
        onTap: () => onWord(word.from),
        child: Container(
          color: here ? theme.colorScheme.primaryContainer : null,
          // Deep sentences would leave no room for the words.
          padding: EdgeInsetsDirectional.only(start: 16.0 * (depth > 9 ? 9 : depth), end: 4),
          child: Container(
            decoration: depth == 0
                ? null
                : BoxDecoration(
                    border: Border(left: BorderSide(color: theme.colorScheme.outlineVariant)),
                  ),
            padding: EdgeInsets.fromLTRB(depth == 0 ? 0 : 10, 5, 0, 5),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: word.text(pack), style: wordStyle),
                  if (relation != null)
                    TextSpan(text: '  $relation', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
