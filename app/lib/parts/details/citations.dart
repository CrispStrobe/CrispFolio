part of '../details.dart';

/// Verified outgoing citations and incoming backlinks ("cited by") for a
/// single passage in the reader's detail panel.
class _PassageCitations extends StatefulWidget {
  const _PassageCitations(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_PassageCitations> createState() => _PassageCitationsState();
}

class _PassageCitationsState extends State<_PassageCitations> {
  /// Those that lead elsewhere are there at once; those that lead here wait for
  /// the other texts of the library to be read once.
  Future<List<ResolvedCitation>>? _outgoing;
  Future<List<CitationEdge>>? _incoming;
  int? _packCount;
  bool _showAllIncoming = false;

  void _refresh(Shelf shelf) {
    _packCount = shelf.packs.length;
    if (!hasCitationPeers(shelf, widget.pack.info)) {
      _outgoing = null;
      _incoming = null;
      return;
    }
    _outgoing = resolvePassageCitations(shelf, widget.pack, widget.passage);
    _incoming = incomingCitationsForPassage(shelf, widget.pack, widget.passage);
  }

  @override
  void didUpdateWidget(_PassageCitations oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.passage != widget.passage) {
      _showAllIncoming = false;
      _refresh(ShelfScope.read(context));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    if (shelf.packs.length != _packCount) _refresh(shelf);
  }

  @override
  Widget build(BuildContext context) {
    if (!hasCitationPeers(ShelfScope.of(context), widget.pack.info)) return const SizedBox.shrink();
    const limit = 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder(
          future: _outgoing,
          builder: (context, snapshot) => _section(tr('Citations'), [
            for (final r in snapshot.data ?? const <ResolvedCitation>[])
              _CitationTile(
                packId: r.targetPackId,
                ref: r.targetRef,
                display: r.citation.display,
                kind: r.citation.kind,
              ),
          ]),
        ),
        FutureBuilder(
          future: _incoming,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <CitationEdge>[];
            return _section(tr('Cited by'), [
              for (final e in _showAllIncoming ? all : all.take(limit))
                _CitationTile(packId: e.fromPack, ref: e.fromRef, display: e.display, kind: e.kind),
              if (!_showAllIncoming && all.length > limit)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => setState(() => _showAllIncoming = true),
                    child: Text(tr('{0} more', [all.length - limit])),
                  ),
                ),
            ]);
          },
        ),
      ],
    );
  }

  static Widget _section(String title, List<Widget> tiles) => tiles.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SectionTitle(title), ...tiles],
        );
}

class _CitationTile extends StatefulWidget {
  const _CitationTile({
    required this.packId,
    required this.ref,
    required this.display,
    required this.kind,
  });

  final String packId, ref, display;
  final CitationKind kind;

  @override
  State<_CitationTile> createState() => _CitationTileState();
}

class _CitationTileState extends State<_CitationTile> {
  Future<({String text, PackInfo info})?>? _snippet;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _snippet ??= citationSnippet(ShelfScope.of(context), widget.packId, widget.ref);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = shelf.packs.where((p) => p.id == widget.packId).firstOrNull;
    final theme = Theme.of(context).textTheme;
    final accent = citationColor(context, widget.kind);
    final header = info == null
        ? '${widget.ref} · ${widget.packId}'
        : '${shownRef(widget.ref, info.references)} · ${info.shownTitle}';
    return InkWell(
      onTap: () => openReader(context, widget.packId, ref: widget.ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    header,
                    style: theme.bodySmall?.copyWith(color: accent),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  citationKindLabel(widget.kind),
                  style: theme.labelSmall?.copyWith(color: accent),
                ),
              ],
            ),
            Text(widget.display, style: theme.bodySmall),
            FutureBuilder(
              future: _snippet,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (data == null || data.text.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    data.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textDirection: data.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    style: readingStyle(context, data.info.language, shelf.textSize * 0.88),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
