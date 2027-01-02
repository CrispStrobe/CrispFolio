import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show FolioScriptSession, ScriptStepResult;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import 'hypotheses_page.dart';
import 'reader_page.dart';

/// Interactive CrispFolio Workbench Scripting Console & Pipeline Notebook (DH-37).
///
/// Runs the exact same pure-Dart [FolioScriptSession] DSL as `folio run` and
/// `folio shell`, with persistent `$variables`, pipe operators, quick recipe
/// chips, reproducible script export, and clickable jump-to-reader links.
class ConsolePage extends StatefulWidget {
  const ConsolePage({super.key, this.pack, this.initialScript, this.autoRun = false});

  final Pack? pack;
  final String? initialScript;
  final bool autoRun;

  @override
  State<ConsolePage> createState() => _ConsolePageState();
}

class _ConsolePageState extends State<ConsolePage> {
  late final TextEditingController _input = TextEditingController(text: widget.initialScript ?? '');
  final TextEditingController _cellTitle = TextEditingController();
  final TextEditingController _cellBody = TextEditingController();
  FolioScriptSession? _session;
  bool _running = false;
  bool _didAutoRun = false;
  bool _notebookMode = false;
  late ResearchNotebook _notebook = ResearchNotebook(
    id: 'nb-${widget.pack?.info.id ?? 'corpus'}',
    title: '${widget.pack?.info.title ?? 'Corpus'} Research Notebook',
    cells: [
      const NotebookCell(
        id: 'c-1',
        kind: NotebookCellKind.narrative,
        title: 'Research Question',
        content: 'Document your corpus scope, inclusion/exclusion rules, and findings.',
      ),
      NotebookCell(
        id: 'c-2',
        kind: NotebookCellKind.command,
        title: 'Inspect installed corpus',
        command: (widget.initialScript?.trim().isNotEmpty ?? false)
            ? widget.initialScript!.trim()
            : 'texts',
      ),
    ],
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    _session ??= FolioScriptSession(shelf);
    if (widget.autoRun && !_didAutoRun && _input.text.trim().isNotEmpty) {
      _didAutoRun = true;
      unawaited(_run(_input.text));
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _cellTitle.dispose();
    _cellBody.dispose();
    super.dispose();
  }

  Future<void> _run(String script) async {
    final session = _session;
    final trimmed = script.trim();
    if (session == null || trimmed.isEmpty || _running) return;
    setState(() => _running = true);
    try {
      final steps = await session.run(trimmed);
      if (mounted) {
        _notebook = _notebook.recordCommand(
          trimmed,
          origin: 'console',
          ok: steps.every((s) => s.ok),
          elapsedMs: steps.fold<int>(0, (n, s) => n + s.elapsedMs),
        );
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _replayNotebookCells() async {
    final session = _session;
    if (session == null || _running) return;
    setState(() => _running = true);
    try {
      final updated = <NotebookCell>[];
      var nb = _notebook;
      for (final c in nb.cells) {
        if (c.kind == NotebookCellKind.command && c.command.trim().isNotEmpty) {
          final steps = await session.run(c.command);
          final out = [for (final s in steps) s.text].where((t) => t.isNotEmpty).join('\n');
          updated.add(c.copyWith(outputText: out));
          nb = nb.recordCommand(
            c.command,
            origin: 'replay',
            ok: steps.every((s) => s.ok),
            elapsedMs: steps.fold<int>(0, (n, s) => n + s.elapsedMs),
          );
        } else {
          updated.add(c);
        }
      }
      if (mounted) setState(() => _notebook = nb.copyWith(cells: updated));
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _addNotebookCell(NotebookCellKind kind) {
    final body = _cellBody.text.trim();
    final title = _cellTitle.text.trim();
    final text = body.isNotEmpty
        ? body
        : (kind == NotebookCellKind.command ? 'texts' : 'Notes and interpretation.');
    final id = 'c-${_notebook.cells.length + 1}';
    final cell = kind == NotebookCellKind.command
        ? NotebookCell(
            id: id,
            kind: NotebookCellKind.command,
            title: title.isEmpty ? 'Command cell' : title,
            command: text,
          )
        : NotebookCell(
            id: id,
            kind: kind,
            title: title.isEmpty
                ? (kind == NotebookCellKind.note ? 'Private note' : 'Narrative note')
                : title,
            content: text,
            isPrivate: kind == NotebookCellKind.note,
          );
    setState(() {
      _notebook = _notebook.addCell(cell);
      _cellTitle.clear();
      _cellBody.clear();
    });
  }

  Future<List<Pack>> _notebookPacks(Shelf shelf) async {
    final packs = <Pack>[];
    if (widget.pack != null) packs.add(widget.pack!);
    for (final item in shelf.items) {
      if (isText(item.info) && packs.length < 12 && packs.every((p) => p.info.id != item.info.id)) {
        packs.add(await shelf.openTransient(item.info.id));
      }
    }
    return packs;
  }

  Future<void> _exportNotebook(Shelf shelf, String kind) async {
    final packs = await _notebookPacks(shelf);
    final stamped = _notebook.withPackReceipts(packs);
    final priv = stamped.privacyRedactionSummary(includePrivate: false);
    final String payload;
    final String label;
    if (kind == 'folio') {
      payload = stamped.toFolioScript(includePrivate: false);
      label = '.folio script';
    } else if (kind == 'bundle') {
      payload = const JsonEncoder.withIndent('  ')
          .convert(stamped.toPublicBundle(includePrivate: false, packs: packs));
      label = 'public bundle JSON';
    } else {
      payload = stamped.toMarkdown(includePrivate: false, packs: packs);
      label = 'public Markdown notebook';
    }
    unawaited(Clipboard.setData(ClipboardData(text: payload)));
    shelf.notices.say(
      'Copied $label (withheld ${priv['stripped_private_cells']} private cell(s), '
      '${priv['redacted_restricted_passages']} restricted passage(s))',
    );
  }

  List<(String label, String script)> _recipes() {
    final id = widget.pack?.info.id ?? 'all';
    final sampleWord = () {
      final p = widget.pack;
      if (p == null || p.tokenCount == 0) return 'deus';
      final layer = p.layer('lemma~') ?? p.layer('word') ?? p.layer('form')!;
      for (var t = 0; t < p.tokenCount && t < 40; t++) {
        final w = layer.value(t).trim();
        if (w.length >= 4) return w;
      }
      return layer.value(0).trim().isEmpty ? 'deus' : layer.value(0).trim();
    }();
    return [
      ('Installed texts', 'texts'),
      (
        'Dispersion keyness',
        '\$kw = keyness $id reference=all sort=welcht limit=15\n\$kw | select term,target_count,log_likelihood,log_ratio,target_range_pct,gries_dp,welch_t',
      ),
      ('DFM CSV', 'matrix $id unit=auto weighting=per10k format=csv'),
      ('R (quanteda) script', 'matrix $id format=r'),
      (
        'Unattributed reuse',
        '\$r = reuse all mode=hybrid feature=char unattributed=yes limit=20\n\$r | count by=tier',
      ),
      ('Word Sketch', 'sketch $id $sampleWord limit=10'),
      ('Methods Appendix', 'appendix $id format=markdown'),
      ('R bridge client', 'appendix $id format=r-client'),
      ('Help', 'help'),
    ];
  }

  void _copyFullScript(Shelf shelf) {
    final session = _session;
    if (session == null || session.history.isEmpty) return;
    final text = [
      '# CrispFolio Workbench Script',
      for (final h in session.history)
        if (h.ok) h.source,
    ].join('\n');
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    shelf.notices.say('Copied reproducible .folio script');
  }

  Future<void> _copyMethodsAppendix(Shelf shelf) async {
    final session = _session;
    final script = session == null || session.history.isEmpty
        ? (_input.text.trim().isEmpty ? null : _input.text.trim())
        : [
            '# CrispFolio Workbench Script',
            for (final h in session.history)
              if (h.ok) h.source,
          ].join('\n');
    final packs = <Pack>[];
    if (widget.pack != null) {
      packs.add(widget.pack!);
    } else {
      for (final item in shelf.items) {
        if (isText(item.info) && packs.length < 12) {
          packs.add(await shelf.openTransient(item.info.id));
        }
      }
    }
    final appendix = buildMethodsAppendix(packs, script: script);
    unawaited(Clipboard.setData(ClipboardData(text: appendix.toMarkdown())));
    shelf.notices.say(
      'Copied Zenodo-ready Methods Appendix (${packs.length} pack${packs.length == 1 ? '' : 's'}, SHA-256 receipts)',
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final session = _session;
    final history = session?.history ?? const <ScriptStepResult>[];
    final vars = session?.variables ?? const <String, Object?>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _notebookMode ? 'Research notebook' : 'Workbench console',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.pack case final p?)
            IconButton(
              key: const ValueKey('console-hypotheses-btn'),
              tooltip: 'Suggest research hypotheses',
              icon: const Icon(Icons.lightbulb_outline),
              onPressed: () => unawaited(
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => HypothesesPage(pack: p))),
              ),
            ),
          IconButton(
            key: const ValueKey('console-notebook-toggle'),
            tooltip: _notebookMode ? 'Switch to Console mode' : 'Switch to Research Notebook mode',
            icon: Icon(_notebookMode ? Icons.terminal : Icons.menu_book_outlined),
            onPressed: () => setState(() => _notebookMode = !_notebookMode),
          ),
          IconButton(
            key: const ValueKey('export-methods-appendix'),
            tooltip: 'Copy Zenodo-ready Methods Appendix',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => unawaited(_copyMethodsAppendix(shelf)),
          ),
          if (history.isNotEmpty)
            IconButton(
              tooltip: 'Copy reproducible .folio script',
              icon: const Icon(Icons.copy_all_outlined),
              onPressed: () => _copyFullScript(shelf),
            ),
          if (history.isNotEmpty)
            IconButton(
              tooltip: 'Clear console output',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => setState(() => session?.history.clear()),
            ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              if (_notebookMode) ...[
                Card(
                  key: const ValueKey('console-notebook-view'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${_notebook.title} (${_notebook.cells.length} cell(s) · ${_notebook.commandHistory.length} recorded command(s))',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Combine narrative, executable commands, passages, and private notes in ordered cells. '
                          'Public exports strip private notes and redact restricted texts by default.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilledButton.icon(
                              key: const ValueKey('notebook-replay-btn'),
                              onPressed: _running ? null : _replayNotebookCells,
                              icon: const Icon(Icons.play_circle_outline, size: 16),
                              label: const Text('Replay All'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('notebook-export-md-btn'),
                              onPressed: () => unawaited(_exportNotebook(shelf, 'markdown')),
                              icon: const Icon(Icons.article_outlined, size: 16),
                              label: const Text('Copy Public Markdown'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('notebook-export-folio-btn'),
                              onPressed: () => unawaited(_exportNotebook(shelf, 'folio')),
                              icon: const Icon(Icons.code, size: 16),
                              label: const Text('Copy .folio Script'),
                            ),
                            OutlinedButton.icon(
                              key: const ValueKey('notebook-export-bundle-btn'),
                              onPressed: () => unawaited(_exportNotebook(shelf, 'bundle')),
                              icon: const Icon(Icons.inventory_2_outlined, size: 16),
                              label: const Text('Copy Public Bundle'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const ValueKey('notebook-cell-title'),
                          controller: _cellTitle,
                          decoration: const InputDecoration(
                            labelText: 'New cell title (optional)',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          key: const ValueKey('notebook-cell-body'),
                          controller: _cellBody,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Cell prose, command, or private note',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              key: const ValueKey('notebook-add-narrative-btn'),
                              avatar: const Icon(Icons.notes, size: 15),
                              label: const Text('Add Narrative'),
                              onPressed: () => _addNotebookCell(NotebookCellKind.narrative),
                            ),
                            ActionChip(
                              key: const ValueKey('notebook-add-command-btn'),
                              avatar: const Icon(Icons.terminal, size: 15),
                              label: const Text('Add Command'),
                              onPressed: () => _addNotebookCell(NotebookCellKind.command),
                            ),
                            ActionChip(
                              key: const ValueKey('notebook-add-private-btn'),
                              avatar: const Icon(Icons.lock_outline, size: 15),
                              label: const Text('Add Private Note'),
                              onPressed: () => _addNotebookCell(NotebookCellKind.note),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        for (final c in _notebook.cells)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: c.isPrivate
                                  ? colors.tertiaryContainer.withValues(alpha: 0.35)
                                  : colors.surfaceContainerLow,
                              borderRadius: const BorderRadius.all(Radius.circular(8)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  '[${c.kind.name}${c.isPrivate ? ' · private' : ''}] ${c.title}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: c.isPrivate ? colors.tertiary : colors.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  c.kind == NotebookCellKind.command ? c.command : c.content,
                                  style: c.kind == NotebookCellKind.command
                                      ? const TextStyle(fontFamily: 'monospace', fontSize: 12)
                                      : theme.textTheme.bodySmall,
                                ),
                                if (c.outputText.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    c.outputText,
                                    maxLines: 6,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                'Run any CrispFolio CLI/MCP command, bind \$variables, and chain pipes '
                '(| filter, | sort, | take, | count, | select, | csv, | tsv, | json) offline.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (label, script) in _recipes())
                    ActionChip(
                      avatar: const Icon(Icons.bolt_outlined, size: 16),
                      label: Text(label),
                      onPressed: () {
                        _input.text = script;
                        unawaited(_run(script));
                      },
                    ),
                ],
              ),
              if (vars.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Variables:', style: theme.textTheme.labelSmall),
                    for (final key in vars.keys)
                      ActionChip(
                        avatar: const Icon(Icons.data_object, size: 14),
                        label: Text('\$$key'),
                        onPressed: () {
                          final cmd = '\$$key';
                          _input.text = cmd;
                          unawaited(_run(cmd));
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _input,
                minLines: 2,
                maxLines: 7,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Folio script / command',
                  hintText: 'e.g. \$r = reuse all mode=verbatim | filter score>=6 | take 10',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: 'Run script',
                    icon: const Icon(Icons.play_arrow),
                    onPressed: _running ? null : () => unawaited(_run(_input.text)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    onPressed: _running ? null : () => unawaited(_run(_input.text)),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: Text(_running ? 'Running…' : 'Run'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _running
                        ? null
                        : () {
                            _input.clear();
                            setState(() {});
                          },
                    icon: const Icon(Icons.clear, size: 16),
                    label: const Text('Clear editor'),
                  ),
                ],
              ),
              if (_running) ...[const SizedBox(height: 10), const LinearProgressIndicator()],
              const SizedBox(height: 16),
              if (history.isEmpty)
                const Message(
                  'Tap a quick recipe chip above or type a command (try "texts" or "help").',
                  icon: Icons.terminal_outlined,
                )
              else
                for (final step in history.reversed)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Icon(
                                step.ok ? Icons.check_circle_outline : Icons.error_outline,
                                size: 16,
                                color: step.ok ? colors.primary : colors.error,
                              ),
                              Text(
                                step.source,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (step.assignedVar case final v?)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colors.primary.withValues(alpha: 0.14),
                                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                                  ),
                                  child: Text(
                                    '\$$v',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                              Text('${step.elapsedMs} ms', style: theme.textTheme.bodySmall),
                              IconButton(
                                tooltip: 'Copy text output',
                                icon: const Icon(Icons.copy, size: 16),
                                onPressed: () {
                                  unawaited(Clipboard.setData(ClipboardData(text: step.text)));
                                  shelf.notices.say('Copied console output');
                                },
                              ),
                              if (step.data != null)
                                IconButton(
                                  tooltip: 'Copy JSON',
                                  icon: const Icon(Icons.code, size: 16),
                                  onPressed: () {
                                    final jsonText = const JsonEncoder.withIndent('  ')
                                        .convert(step.data);
                                    unawaited(Clipboard.setData(ClipboardData(text: jsonText)));
                                    shelf.notices.say('Copied JSON result');
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: step.ok
                                  ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
                                  : colors.errorContainer.withValues(alpha: 0.35),
                              borderRadius: const BorderRadius.all(Radius.circular(6)),
                            ),
                            child: SelectableText(
                              step.text.isEmpty ? '(no output)' : step.text,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: step.ok ? colors.onSurface : colors.error,
                              ),
                            ),
                          ),
                          if (step.passageLinks.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final link in step.passageLinks.take(12))
                                  ActionChip(
                                    avatar: const Icon(Icons.open_in_new, size: 14),
                                    label: Text(link.label),
                                    onPressed: () =>
                                        unawaited(openReader(context, link.textId, ref: link.ref)),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
