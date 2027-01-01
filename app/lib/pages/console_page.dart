import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart'
    show
        FolioScriptSession,
        ScriptStepResult,
        folioVersion,
        generatePythonBridgeModule,
        generateRBridgeModule;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import 'reader_page.dart';

/// Interactive CrispFolio Workbench Scripting Console & Pipeline Notebook (DH-37, DH-43).
///
/// Runs the exact same pure-Dart [FolioScriptSession] DSL as `folio run` and
/// `folio shell`, with persistent `$variables`, pipe operators, quick recipe
/// chips, reproducible script export, Zenodo-ready Methods Appendix export,
/// and clickable jump-to-reader links.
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
  FolioScriptSession? _session;
  bool _running = false;
  bool _didAutoRun = false;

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
    super.dispose();
  }

  Future<void> _run(String script) async {
    final session = _session;
    final trimmed = script.trim();
    if (session == null || trimmed.isEmpty || _running) return;
    setState(() => _running = true);
    try {
      await session.run(trimmed);
    } finally {
      if (mounted) setState(() => _running = false);
    }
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
      ('Methods Appendix', 'methods-appendix $id format=markdown'),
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

  Future<void> _openMethodsAppendix(Shelf shelf) async {
    final packs = <Pack>[];
    if (widget.pack != null) {
      packs.add(widget.pack!);
    } else {
      for (final info in shelf.packs.take(25)) {
        try {
          packs.add(await shelf.open(info.id));
        } catch (_) {
          // Skip unreadable packs gracefully.
        }
      }
    }
    final session = _session;
    final scriptLines = [
      if (session != null)
        for (final h in session.history)
          if (h.ok) h.source,
      if ((session == null || session.history.isEmpty) && _input.text.trim().isNotEmpty)
        _input.text.trim(),
    ];
    final tables = <String, String>{};
    if (session != null) {
      for (var i = 0; i < session.history.length; i++) {
        final h = session.history[i];
        if (h.ok && (h.text.contains(',') || h.text.contains('\t')) && h.text.contains('\n')) {
          tables['step_${i + 1}_${h.commandName}.csv'] = h.text;
        }
      }
    }
    final appendix = buildMethodsAppendix(
      title: widget.pack != null
          ? 'Methods Appendix: ${widget.pack!.info.title}'
          : 'CrispFolio Reproducible Methods Appendix',
      packs: packs,
      folioVersion: folioVersion,
      script: scriptLines.join('\n'),
      tables: tables,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => _MethodsAppendixDialog(
        appendix: appendix,
        onCopy: (label, content) {
          unawaited(Clipboard.setData(ClipboardData(text: content)));
          shelf.notices.say('Copied $label');
        },
      ),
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
        title: const Text('Workbench console', overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const ValueKey('methods-appendix-button'),
            tooltip: 'Zenodo Methods Appendix & R/Python bridge',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () => unawaited(_openMethodsAppendix(shelf)),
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

class _MethodsAppendixDialog extends StatelessWidget {
  const _MethodsAppendixDialog({required this.appendix, required this.onCopy});

  final MethodsAppendix appendix;
  final void Function(String label, String content) onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bundle = appendix.toBundleFiles();
    return AlertDialog(
      title: Text(appendix.title, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Zenodo-ready reproducibility bundle · ${appendix.packs.length} texts · '
                '${bundle.length} files · licences: ${appendix.licences.isEmpty ? 'none' : appendix.licences.join(', ')}',
                style: theme.textTheme.bodySmall,
              ),
              if (appendix.provisionalOcrShare > 0) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.errorContainer.withValues(alpha: 0.45),
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                  ),
                  child: Text(
                    'OCR sensitivity notice: ${(appendix.provisionalOcrShare * 100).round()}% of included '
                    'packs carry provisional OCR provenance.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onErrorContainer),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Copy Markdown'),
                    onPressed: () => onCopy('METHODS_APPENDIX.md', appendix.toMarkdown()),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.format_quote, size: 16),
                    label: const Text('Copy CITATION.cff'),
                    onPressed: () => onCopy('CITATION.cff', appendix.toCitationCff()),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.data_object, size: 16),
                    label: const Text('Copy Manifest JSON'),
                    onPressed: () => onCopy('manifest.json', appendix.toManifestJson()),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text('Copy R bridge'),
                    onPressed: () => onCopy('folio_bridge.R', generateRBridgeModule()),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.code, size: 16),
                    label: const Text('Copy Python bridge'),
                    onPressed: () => onCopy('folio_bridge.py', generatePythonBridgeModule()),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                child: SelectableText(
                  appendix.toMarkdown(),
                  style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      ],
    );
  }
}
