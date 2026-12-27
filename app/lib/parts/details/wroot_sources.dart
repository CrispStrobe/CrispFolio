part of '../details.dart';

/// The optional auxiliary pack comes from the already pinned source archive.
class _WrootSources extends StatefulWidget {
  const _WrootSources({super.key, required this.chunk, required this.language});

  final String chunk, language;

  @override
  State<_WrootSources> createState() => _WrootSourcesState();
}

class _WrootSourcesState extends State<_WrootSources> {
  Future<Pack>? _index;
  var _limit = 12;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    if (shelf.forStore || storeBuild) return const SizedBox.shrink();
    final entry = catalogue.where((e) => e.info().id == wrootEvidenceId).firstOrNull;
    if (entry == null) return const SizedBox.shrink();
    if (!shelf.has(wrootEvidenceId)) {
      _index = null;
      return TextButton.icon(
        icon: const Icon(Icons.download_outlined),
        label: Text(tr('Download source index ({0})', [entry.size])),
        onPressed: shelf.downloads.containsKey(wrootEvidenceId)
            ? null
            : () async {
                await getEntry(shelf, entry);
                if (mounted) setState(() {});
              },
      );
    }
    return FutureBuilder<Pack>(
      future: _index ??= shelf.open(wrootEvidenceId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() => _index = null),
            child: Text(tr('Could not open source index. Try again')),
          );
        }
        final pack = snapshot.data;
        if (pack == null) return const LinearProgressIndicator();
        final evidence = WrootEvidence.of(pack);
        final outgoing = evidence.outgoing(widget.chunk),
            incoming = evidence.incoming(widget.chunk);
        Widget row(Annotation a, {required bool destination}) {
          final data = a.data;
          final place = WrootEvidence.place(a, destination: destination, language: widget.language);
          return ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(data['raw_text'] ?? data['raw'] ?? ''),
            subtitle: Text(
              [
                ?data['class'],
                ?data['author'],
                ?data['work'],
                ?data['normalized_target'],
                ?data['locus'],
                ?data['resolution'],
                if (!destination) ?data['chunk_id'],
                if ((data['anchor_label'] ?? data['note']) case final label?) 'note $label',
              ].join(' · '),
            ),
            trailing: place == null ? null : const Icon(Icons.chevron_right),
            onTap: place == null ? null : () => openReader(context, place.id, ref: place.ref),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('Source index suggestions, not independently verified citations.')),
            TextButton(
              onPressed: () => openReader(context, wrootEvidenceId, ref: widget.chunk),
              child: Text(tr('Open searchable index')),
            ),
            if (outgoing.isNotEmpty)
              SectionTitle(tr('Outgoing references ({0})', [outgoing.length])),
            for (final a in outgoing.take(_limit)) row(a, destination: true),
            if (incoming.isNotEmpty) SectionTitle(tr('Source backlinks ({0})', [incoming.length])),
            for (final a in incoming.take(_limit)) row(a, destination: false),
            if (incoming.length > _limit || outgoing.length > _limit)
              TextButton(
                onPressed: () => setState(() => _limit += 24),
                child: Text(tr('Show more')),
              ),
            if (incoming.isEmpty && outgoing.isEmpty)
              Text(tr('No source index rows for this chunk.')),
          ],
        );
      },
    );
  }
}
