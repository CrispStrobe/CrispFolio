part of '../details.dart';

/// The other places of the Bible that belong to a verse, with their text.
class _CrossReferences extends StatefulWidget {
  const _CrossReferences(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_CrossReferences> createState() => _CrossReferencesState();
}

class _CrossReferencesState extends State<_CrossReferences> {
  Future<List<CrossReferencePlace>>? _places;
  int? _texts;
  bool _all = false;

  void _refresh(Shelf shelf) {
    _texts = shelf.packs.length;
    _places = shelf.packs.any((p) => p.references == crossReferences)
        ? crossReferencesOf(shelf, widget.pack, widget.passage)
        : SynchronousFuture(const <CrossReferencePlace>[]);
  }

  @override
  void didUpdateWidget(_CrossReferences oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.passage != widget.passage) {
      _all = false;
      _refresh(ShelfScope.read(context));
    }
  }

  /// Looks again when a Bible or the cross-references were downloaded.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    if (shelf.packs.length != _texts) _refresh(shelf);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _places,
    builder: (context, snapshot) {
      // Readers have voted, and the first are the best of often dozens.
      const most = 6;
      final all = snapshot.data ?? const <CrossReferencePlace>[];
      if (all.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(tr('Cross-references')),
          for (final p in _all ? all : all.take(most)) _place(context, p),
          if (!_all && all.length > most)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _all = true),
                child: Text(tr('{0} more', [all.length - most])),
              ),
            ),
          for (final p in ShelfScope.of(context).packs)
            if (p.references == crossReferences) SourceCredit(p),
        ],
      );
    },
  );

  Widget _place(BuildContext context, CrossReferencePlace p) {
    final theme = Theme.of(context), info = p.info;
    return InkWell(
      onTap: info == null ? null : () => openReader(context, info.id, ref: p.ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                p.name,
                if (info != null && info.id != widget.pack.info.id) info.shownTitle,
              ].join(' · '),
              // Without a Bible that has it, there is nothing to open.
              style: theme.textTheme.bodySmall?.copyWith(
                color: info == null
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.primary,
              ),
            ),
            if (info != null)
              Text(
                p.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                style: readingStyle(context, info.language, ShelfScope.of(context).textSize * 0.88),
              ),
          ],
        ),
      ),
    );
  }
}
