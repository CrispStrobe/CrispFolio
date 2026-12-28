part of '../reader_page.dart';

class _Workspaces extends StatefulWidget {
  const _Workspaces(this.reader, {required this.roomy});
  final ReaderController reader;
  final bool roomy;

  @override
  State<_Workspaces> createState() => _WorkspacesState();
}

class _WorkspacesState extends State<_Workspaces> {
  final _name = TextEditingController();
  bool _busy = false;
  Shelf get shelf => widget.reader.shelf;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _change({ReadingWorkspace? remove}) async {
    final name = remove?.name ?? _name.text.trim();
    if (_busy || name.isEmpty) return;
    if (remove != null) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Remove workspace “{0}”?', [name])),
          content: Text(tr('Your editions, notes and word links will be kept.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Remove'))),
          ],
        ),
      );
      if (!mounted || confirm != true) return;
    }
    setState(() => _busy = true);
    try {
      if (remove == null) {
        await shelf.saveWorkspace(widget.reader.snapshot(name, roomy: widget.roomy));
        if (mounted) Navigator.pop(context);
      } else {
        await shelf.deleteWorkspace(remove);
      }
    } on Exception catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reader = widget.reader;
    final items = shelf.workspaces.where((w) => w.source == reader.info.id);
    final titles = {for (final p in shelf.packs) p.id: p.shownTitle};
    String describe(ReadingWorkspace item) => [
      shownRef(item.ref, reader.info.references),
      for (final id in item.editions) titles[id] ?? id,
    ].join(' · ');
    final name = _name.text.trim();
    final exists = items.any((item) => item.name == name);
    return AlertDialog(
      title: Text(tr('Reading workspaces')),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(reader.info.shownTitle, style: Theme.of(context).textTheme.titleSmall),
              Text(describe(reader.snapshot(name, roomy: widget.roomy))),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                enabled: !_busy,
                decoration: InputDecoration(labelText: tr('Workspace name')),
                onChanged: (_) => setState(() {}),
              ),
              if (items.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(tr('Reopen a saved layout'), style: Theme.of(context).textTheme.titleSmall),
                for (final item in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.name),
                    subtitle: Text(describe(item)),
                    onTap: _busy ? null : () => Navigator.pop(context, item),
                    trailing: IconButton(
                      tooltip: tr('Remove workspace'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _busy ? null : () => _change(remove: item),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          onPressed: _busy || name.isEmpty ? null : () => _change(),
          child: Text(exists ? tr('Replace') : tr('Save')),
        ),
      ],
    );
  }
}
