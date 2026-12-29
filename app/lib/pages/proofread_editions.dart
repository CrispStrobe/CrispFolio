part of 'proofread_page.dart';

/// Only the displayed leaf is downloaded. A paragraph crossing a page break
/// gets separate controls for each part, including changes of library copy.
class _ProofScan extends StatelessWidget {
  const _ProofScan({
    required this.proof,
    required this.spans,
    required this.selected,
    required this.onPage,
    required this.onAttach,
    required this.local,
  });

  final ScanProof proof;
  final List<ScanSpan> spans;
  final ScanSpan selected;
  final ValueChanged<ScanSpan> onPage;
  final VoidCallback onAttach;
  final Uint8List? local;

  @override
  Widget build(BuildContext context) {
    final n = selected.page;
    final page = proof.page(n);
    final index = spans.indexOf(selected);
    return Column(
      children: [
        Row(
          children: [
            if (spans.length > 1)
              IconButton(
                tooltip: tr('Previous scan'),
                icon: const Icon(Icons.chevron_left),
                onPressed: index == 0 ? null : () => onPage(spans[index - 1]),
              ),
            Expanded(
              child: Text(
                [n, page['witness'], ?page['leaf']].join(' · '),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (spans.length > 1)
              IconButton(
                tooltip: tr('Next scan'),
                icon: const Icon(Icons.chevron_right),
                onPressed: index + 1 == spans.length ? null : () => onPage(spans[index + 1]),
              ),
            IconButton(
              tooltip: tr('Choose scan image'),
              icon: const Icon(Icons.image_outlined),
              onPressed: onAttach,
            ),
            if (page['url'] != null)
              IconButton(
                tooltip: tr('Open library copy'),
                icon: const Icon(Icons.open_in_new),
                onPressed: () async {
                  final link = Uri.parse(page['url'] as String);
                  try {
                    if (await launchUrl(link, mode: LaunchMode.externalApplication)) return;
                  } catch (_) {
                    /* Show the address if there is no browser. */
                  }
                  if (context.mounted) ShelfScope.of(context).notices.say(link.toString());
                },
              ),
          ],
        ),
        Expanded(
          child: InteractiveViewer(
            key: ValueKey(n),
            minScale: 1,
            maxScale: 7,
            child: SizedBox.expand(
              child: local != null
                  ? Image.memory(local!, fit: BoxFit.contain)
                  : proof.localId != null
                  ? _StoredPage(key: ValueKey((proof.localId, n)), proof: proof, label: n)
                  : (ShelfScope.maybeOf(context)?.offlineOnly ?? false)
                  ? Center(
                      child: Text(tr('Offline-only mode is enabled'), textAlign: TextAlign.center),
                    )
                  : Image.network(
                      proof.image(n).toString(),
                      fit: BoxFit.contain,
                      frameBuilder: (_, child, frame, _) =>
                          frame == null ? const Center(child: CircularProgressIndicator()) : child,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          tr('Scan unavailable. Open the library copy or choose a local image.'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StoredPage extends StatefulWidget {
  const _StoredPage({super.key, this.viewer, required this.proof, required this.label});
  final ScanProof proof;
  final String label;
  final Widget Function(Uint8List)? viewer;
  @override
  State<_StoredPage> createState() => _StoredPageState();
}

class _StoredPageState extends State<_StoredPage> {
  Future<Uint8List?>? _read;
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _read ??= ShelfScope.of(context).scans.read(widget.proof, widget.label),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final bytes = snapshot.data;
      Widget missing() => Center(child: Text(tr('Choose scan image')));
      return bytes == null
          ? missing()
          : widget.viewer?.call(bytes) ??
                Image.memory(bytes, fit: BoxFit.contain, errorBuilder: (_, _, _) => missing());
    },
  );
}

class _RevisionList extends StatelessWidget {
  const _RevisionList(this.entries);
  final List<ProofreadRevision> entries;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Correction history')),
    content: SizedBox(
      width: 560,
      height: 420,
      child: ListView.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, index) {
          final entry = entries[entries.length - 1 - index];
          final status = switch (entry.status) {
            ProofreadStatus.problematic => tr('Problem'),
            ProofreadStatus.proofread => tr('Checked'),
            ProofreadStatus.validated => tr('Validated'),
            ProofreadStatus.unproofread => tr('Raw'),
          };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  status,
                  if (entry.reviewer.isNotEmpty) entry.reviewer,
                  entry.timestamp,
                ].join(' · '),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              if (entry.note.isNotEmpty) SelectableText(entry.note),
              if (entry.before != entry.after) ...[
                const SizedBox(height: 8),
                SelectableText(
                  entry.before,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const Icon(Icons.arrow_downward, size: 18),
                SelectableText(entry.after),
                TextButton(
                  onPressed: () => Navigator.pop(context, entry.before),
                  child: Text(tr('Restore previous text as draft')),
                ),
              ],
            ],
          );
        },
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
  );
}
