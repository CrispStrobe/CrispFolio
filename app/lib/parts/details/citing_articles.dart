part of '../details.dart';

/// The dictionary articles that cite a passage: which of its words are explained
/// there, and how.
class _CitingArticles extends StatefulWidget {
  const _CitingArticles(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_CitingArticles> createState() => _CitingArticlesState();
}

class _CitingArticlesState extends State<_CitingArticles> {
  Future<List<CitingArticle>>? _articles;
  int? _texts;
  bool _all = false;

  void _refresh(Shelf shelf) {
    _texts = shelf.packs.length;
    _articles = shelf.packs.any((p) => p.references == 'lexicon')
        ? articlesCiting(shelf, widget.pack, widget.passage)
        : SynchronousFuture(const <CitingArticle>[]);
  }

  @override
  void didUpdateWidget(_CitingArticles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.passage != widget.passage) {
      _all = false;
      _refresh(ShelfScope.read(context));
    }
  }

  /// Looks again when a dictionary was downloaded.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    if (shelf.packs.length != _texts) _refresh(shelf);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _articles,
    builder: (context, snapshot) {
      // A column of Aristotle has dozens.
      const most = 8;
      final all = snapshot.data ?? const <CitingArticle>[];
      if (all.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(tr('Cited in dictionaries')),
          for (final a in _all ? all : all.take(most)) _article(context, a),
          if (!_all && all.length > most)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _all = true),
                child: Text(tr('{0} more', [all.length - most])),
              ),
            ),
        ],
      );
    },
  );

  Widget _article(BuildContext context, CitingArticle a) => InkWell(
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LookupPage(word: a.headword, place: a.place),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            a.headword,
            style: readingStyle(context, a.dictionary.language, ShelfScope.of(context).textSize),
          ),
          Text(a.said, style: Theme.of(context).textTheme.bodySmall),
          Text(
            a.dictionary.shownTitle,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    ),
  );
}
