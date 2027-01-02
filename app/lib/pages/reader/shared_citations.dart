part of '../reader_page.dart';

/// The row already resolved the printed reference. Open the reverse index
/// only on demand, leaving the inline reference's direct jump unchanged.
Future<void> _showSharedCitations(
  BuildContext context,
  Shelf shelf,
  Pack source,
  int passage, [
  ResolvedCitation? citation,
]) async {
  final id = citation?.targetPackId ?? source.info.id;
  final ref = citation?.targetRef ?? source.refs[passage];
  final sourceRef = source.refs[passage];
  final labels = {for (final info in shelf.packs) info.id: info.shownTitle};
  const edition = 'church.npnf2-04';
  if (!patristic_links.patristicLinksLoaded) {
    await patristic_links.ensurePatristicLinksLoaded();
    if (!context.mounted) return;
  }
  final patristic = patristic_links.athanasiusLinksTable[ref] ?? const <(String, String, String)>[];
  final previews = {
    for (final (work, target, text) in patristic)
      if (source.info.id != edition || sourceRef != target) target: (work, text),
  };

  Future<List<CitationEdge>> lookup() async {
    final pack = citation == null ? source : await shelf.openTransient(id);
    final passages = citation?.targetPassages ?? [passage];
    if (passages.isEmpty || pack.refs[passages.first] != ref) return [];
    final edges = await sharedCitationSources(shelf, pack, passages, source.info.id, sourceRef);
    return [
      for (final edge in edges)
        if (edge.fromPack != edition || !previews.containsKey(edge.fromRef)) edge,
    ];
  }

  final results = lookup();
  final choice = await showDialog<(String, String)>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text('${tr('Cited by')} · ${citation?.citation.display ?? ref}'),
      content: SizedBox(
        width: 460,
        height: 420,
        child: FutureBuilder<List<CitationEdge>>(
          future: results,
          builder: (_, snapshot) {
            final edges = snapshot.data ?? const <CitationEdge>[];
            final fixed = [
              if (citation != null)
                ListTile(
                  title: Text(labels[id] ?? id),
                  subtitle: Text(ref),
                  onTap: () => Navigator.pop(dialog, (id, ref)),
                ),
              for (final entry in previews.entries)
                ListTile(
                  title: Text('Athanasius · ${entry.value.$1} · ${entry.key}'),
                  subtitle: Text(entry.value.$2),
                  onTap: () => Navigator.pop(dialog, (edition, entry.key)),
                ),
              if (snapshot.hasError)
                Text(explain(snapshot.error!))
              else if (!snapshot.hasData)
                const LinearProgressIndicator()
              else if (edges.isEmpty && previews.isEmpty)
                Text(
                  tr('No citations found between this text and the other texts in your library.'),
                ),
            ];
            return ListView.builder(
              itemCount: fixed.length + edges.length,
              itemBuilder: (_, i) {
                if (i < fixed.length) return fixed[i];
                final edge = edges[i - fixed.length];
                return ListTile(
                  title: Text(labels[edge.fromPack] ?? edge.fromPack),
                  subtitle: Text('${edge.fromRef} · ${edge.display}'),
                  onTap: () => Navigator.pop(dialog, (edge.fromPack, edge.fromRef)),
                );
              },
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(tr('Close')))],
    ),
  );
  if (choice != null && context.mounted) {
    await openReader(context, choice.$1, ref: choice.$2);
  }
}
