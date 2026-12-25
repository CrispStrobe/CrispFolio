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
  Future<({List<ResolvedCitation> outgoing, List<CitationEdge> incoming})>? _loaded;
  bool _showAllIncoming = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded != null) return;
    final shelf = ShelfScope.of(context);
    _loaded = () async {
      final results = await Future.wait<Object>([
        resolvePassageCitations(shelf, widget.pack, widget.passage),
        incomingCitationsForPassage(shelf, widget.pack, widget.passage),
      ]);
      return (
        outgoing: results[0] as List<ResolvedCitation>,
        incoming: results[1] as List<CitationEdge>,
      );
    }();
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    if (!hasCitationPeers(shelf, widget.pack.info)) return const SizedBox.shrink();
    return FutureBuilder(
      future: _loaded,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null || (data.outgoing.isEmpty && data.incoming.isEmpty)) {
          return const SizedBox.shrink();
        }
        const limit = 10;
        final shownIncoming = _showAllIncoming ? data.incoming : data.incoming.take(limit).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.outgoing.isNotEmpty) ...[
              SectionTitle(tr('Citations')),
              for (final r in data.outgoing)
                _CitationTile(
                  packId: r.targetPackId,
                  ref: r.targetRef,
                  display: r.citation.display,
                  kind: r.citation.kind,
                ),
            ],
            if (data.incoming.isNotEmpty) ...[
              SectionTitle(tr('Cited by')),
              for (final e in shownIncoming)
                _CitationTile(packId: e.fromPack, ref: e.fromRef, display: e.display, kind: e.kind),
              if (!_showAllIncoming && data.incoming.length > limit)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => setState(() => _showAllIncoming = true),
                    child: Text(tr('{0} more', [data.incoming.length - limit])),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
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
