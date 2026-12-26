part of '../reader_page.dart';

/// Below the last passage of a book that is a text of its own: the way to the next one.
class _NextBook extends StatefulWidget {
  const _NextBook(this.info);

  final PackInfo info;

  @override
  State<_NextBook> createState() => _NextBookState();
}

class _NextBookState extends State<_NextBook> {
  Future<CorpusText?>? _next;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The corpus is large. Most titles tell at once that there is nothing to look for.
    if (workPartOf(widget.info.title) == null) return;
    _next ??= workWith(ShelfScope.of(context), widget.info)
        .then((work) => work?.after(widget.info.id))
        // Without the lists, for want of a connection, the text still ends here.
        .onError((_, _) => null);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _next,
    builder: (context, found) => switch (found.data) {
      null => const SizedBox.shrink(),
      final next => Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 32),
          child: FilledButton.tonalIcon(
            icon: Icon(
              ShelfScope.of(context).has(next.id) ? Icons.arrow_forward : Icons.download_outlined,
            ),
            label: Text(tr('Next: {0}', [next.info.shownTitle])),
            // A text that is not here yet offers itself on its page.
            onPressed: () => unawaited(
              Navigator.pushReplacement(
                context,
                MaterialPageRoute<void>(
                  settings: RouteSettings(name: readerRouteName(next.id)),
                  builder: (_) => ReaderPage(id: next.id),
                ),
              ),
            ),
          ),
        ),
      ),
    },
  );
}
