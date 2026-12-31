part of '../details.dart';

/// The sentence of a word as a tree: below each word those that depend on it.
class _Sentence extends StatefulWidget {
  const _Sentence(this.pack, this.token, {required this.onWord});

  final Pack pack;
  final int token;
  final void Function(int token) onWord;

  @override
  State<_Sentence> createState() => _SentenceState();
}

class _SentenceState extends State<_Sentence> {
  bool? _hasSyntax;
  SyntaxWord? _tree;
  bool _treeComputed = false;

  @override
  void didUpdateWidget(_Sentence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.token != widget.token) {
      _hasSyntax = null;
      _tree = null;
      _treeComputed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final has = _hasSyntax ??= hasSyntaxAt(widget.pack, widget.token);
    if (!has) return const SizedBox.shrink();
    final shelf = ShelfScope.of(context);
    SyntaxWord? tree;
    if (shelf.showSentence) {
      if (!_treeComputed) {
        _treeComputed = true;
        _tree = sentenceTree(widget.pack, widget.token);
      }
      tree = _tree;
      if (tree == null) return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final wordStyle = shelf.showSentence
        ? readingStyle(context, widget.pack.info.language, 19).copyWith(height: 1.3)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const Icon(Icons.account_tree_outlined, size: 20),
            label: Text(
              shelf.showSentence ? tr('Hide the sentence') : tr('The sentence as a tree'),
            ),
            onPressed: () {
              shelf.showSentence = !shelf.showSentence;
              shelf.saveSettings();
            },
          ),
        ),
        if (shelf.showSentence)
          for (final (depth, word) in tree!.lines) _line(theme, wordStyle!, depth, word),
      ],
    );
  }

  Widget _line(ThemeData theme, TextStyle wordStyle, int depth, SyntaxWord word) {
    final here = widget.token >= word.from && widget.token < word.to;
    final name = relationName(word);
    final relation = name == null ? null : trGrammar(name);
    return Semantics(
      button: true,
      selected: here,
      child: InkWell(
        onTap: () => widget.onWord(word.from),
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
                  TextSpan(text: word.text(widget.pack), style: wordStyle),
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
