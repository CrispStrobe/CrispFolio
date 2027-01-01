part of '../reader_page.dart';

Future<bool?> confirmRemoveWorkspace(BuildContext context, String name) => showDialog<bool>(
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
      final confirm = await confirmRemoveWorkspace(context, name);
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

String _alignmentLabel(ActiveAlignment active) => switch (active.source) {
  AlignmentSource.none => tr('No word links yet'),
  AlignmentSource.supplied => tr('Links supplied with the edition'),
  AlignmentSource.strong => tr('Uses shared Strong’s numbers'),
  AlignmentSource.morphology => tr('Latin–German morphology'),
  AlignmentSource.statistical => tr('Statistical alignment'),
  AlignmentSource.standoffEditorial => tr('Stand-off editorial alignment'),
  AlignmentSource.standoffAutomatic =>
    active.credit == null
        ? tr('Stand-off automatic alignment (unverified)')
        : tr('Stand-off automatic alignment ({0}, unverified)', [active.credit!]),
  AlignmentSource.other => tr('Method not recorded'),
  AlignmentSource.model =>
    active.model == null
        ? active.credit!
        : [trMessage(active.model!.title), ?active.method?.name].join(' · '),
};

class _ChangedAlignments extends StatelessWidget {
  const _ChangedAlignments(this.workspace, this.source, this.changed);

  final ReadingWorkspace workspace;
  final Pack source;
  final List<Pack> changed;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return AlertDialog(
      title: Text(workspace.name),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('The word alignment has changed since this workspace was saved.')),
              for (final edition in changed) ...[
                const SizedBox(height: 16),
                Text(edition.info.shownTitle, style: Theme.of(context).textTheme.titleSmall),
                Credit(
                  tr('Saved alignment · {0}', [
                    _alignmentLabel(
                      ActiveAlignment.fromSaved(workspace.alignments[edition.info.id]),
                    ),
                  ]),
                ),
                Credit(
                  tr('Current alignment · {0}', [
                    _alignmentLabel(ActiveAlignment.of(source, edition)),
                  ]),
                ),
                if (shelf.has(edition.info.id))
                  TextButton.icon(
                    icon: const Icon(Icons.tune),
                    label: Text(tr('Choose word aligner')),
                    onPressed: shelf.linking.containsKey((source.info.id, edition.info.id))
                        ? null
                        : () => Navigator.pop(context, edition),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Keep current links'))),
      ],
    );
  }
}
