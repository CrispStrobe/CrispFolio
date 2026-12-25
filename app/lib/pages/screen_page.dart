import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'proofread_page.dart';
import 'search_page.dart';

enum _ScreenTab { issues, variants, doubts }

typedef _ExpandConfig = ({
  bool longS,
  bool ligatures,
  bool capitalV,
  List<AbbreviationRule> abbreviations,
  List<SpellingRule> spelling,
});

/// Mechanical orthography QA ([screenPack]), intra-text spelling-variant
/// discovery ([spellingCandidates]), and HTR/translation doubt inspection for
/// one text, offline in the app.
class ScreenPage extends StatefulWidget {
  const ScreenPage({super.key, required this.pack, this.onJump});

  final Pack pack;

  /// Jumps to a passage inside [pack] and closes this page, if given.
  final void Function(int passage)? onJump;

  @override
  State<ScreenPage> createState() => _ScreenPageState();
}

class _ScreenPageState extends State<ScreenPage> {
  late Pack _pack = widget.pack;
  bool get _hasEdition => _pack.layerNames.contains(editionLayer);
  late final List<({int passage, String ref, String reason, double? conf, String text})> _doubts = [
    for (final a in widget.pack.annotations)
      if (a.type == 'doubt' && a.start < widget.pack.tokenCount)
        () {
          final p = widget.pack.passageOf(a.start);
          return (
            passage: p,
            ref: widget.pack.refs[p],
            reason: a.data['reason'] ?? a.data['text'] ?? '',
            conf: double.tryParse(a.data['conf'] ?? ''),
            text: widget.pack.passageText(p),
          );
        }(),
  ]..sort((a, b) => a.passage.compareTo(b.passage));
  late String _layer = 'text';
  _ScreenTab _tab = _ScreenTab.issues;
  ScreenKind? _kind;

  /// The checks of a whole Bible take a second or more, so the page comes first.
  late bool _ready = widget.pack.tokenCount < 50000;
  Timer? _opening;

  @override
  void initState() {
    super.initState();
    if (_ready) return;
    _opening = Timer(const Duration(milliseconds: 400), () => setState(() => _ready = true));
  }

  @override
  void dispose() {
    _opening?.cancel();
    super.dispose();
  }

  final _reports = <String, ScreenReport>{};
  final _variants = <String, List<SpellingCandidate>>{};

  ScreenReport _reportFor(String layer) =>
      _reports.putIfAbsent(layer, () => screenPack(_pack, layer: layer));

  List<SpellingCandidate> _variantsFor(String layer) =>
      _variants.putIfAbsent(layer, () => spellingCandidates(_pack, layer: layer));

  String _kindLabel(ScreenKind kind) => switch (kind) {
    ScreenKind.abbrevMark => tr('Abbreviation marks'),
    ScreenKind.longS => tr('Long s'),
    ScreenKind.ligature => tr('Ligatures'),
    ScreenKind.strayScript => tr('Mixed scripts'),
    ScreenKind.hyphenSeam => tr('Broken hyphens'),
    ScreenKind.capitalV => tr('Vocalic V'),
  };

  Color _kindColor(BuildContext context, ScreenKind kind) {
    final colors = Theme.of(context).colorScheme;
    return switch (kind) {
      ScreenKind.strayScript || ScreenKind.hyphenSeam => colors.error,
      ScreenKind.abbrevMark || ScreenKind.capitalV => colors.tertiary,
      ScreenKind.longS || ScreenKind.ligature => colors.secondary,
    };
  }

  void _jumpTo(int passage) {
    final onJump = widget.onJump;
    if (onJump == null) return;
    Navigator.of(context).pop();
    onJump(passage);
  }

  void _searchForm(String form) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchPage(pack: _pack, query: '"$form"'),
      ),
    );
  }

  Future<void> _expandEdition() async {
    final shelf = ShelfScope.of(context);
    final config = await showDialog<_ExpandConfig>(
      context: context,
      builder: (_) => const _ExpandDialog(),
    );
    if (config == null || !mounted) return;
    try {
      final result = expandDiplomatic(
        _pack,
        abbreviations: config.abbreviations,
        spelling: config.spelling,
        normaliseLongS: config.longS,
        expandLigatures: config.ligatures,
        normaliseCapitalV: config.capitalV,
      );
      await shelf.add(result.bytes);
      final updated = await shelf.open(_pack.info.id);
      if (!mounted) return;
      setState(() {
        _pack = updated;
        _reports.clear();
        _variants.clear();
        _layer = editionLayer;
        _kind = null;
      });
      shelf.notices.say(tr('{0} words expanded into edition layer', [result.changes.length]));
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = _pack.info;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (!_ready) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Check text'))),
        bottomNavigationBar: const StatusBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final report = _reportFor(_layer);
    final variants = _variantsFor(_layer);

    final activeKind = _kind != null && (report.counts[_kind] ?? 0) > 0 ? _kind : null;
    final shownFindings = [
      for (final f in report.findings)
        if (activeKind == null || f.kind == activeKind) f,
    ];
    final activeKinds = [
      for (final k in ScreenKind.values)
        if ((report.counts[k] ?? 0) > 0) k,
    ];

    final hasLayers = _hasEdition && _tab != _ScreenTab.doubts;
    final hasKinds = _tab == _ScreenTab.issues && activeKinds.length > 1;

    final itemCount =
        switch (_tab) {
          _ScreenTab.issues => shownFindings.length,
          _ScreenTab.variants => variants.length,
          _ScreenTab.doubts => _doubts.length,
        } +
        1;

    final narrow = MediaQuery.sizeOf(context).width < 600;
    void openProofread() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ProofreadPage(pack: _pack, onJump: widget.onJump),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Check text')),
        actions: [
          if (narrow)
            IconButton(
              tooltip: tr('Proofread'),
              icon: const Icon(Icons.edit_document, size: 18),
              onPressed: openProofread,
            )
          else
            TextButton.icon(
              onPressed: openProofread,
              icon: const Icon(Icons.edit_document, size: 18),
              label: Text(tr('Proofread')),
            ),
          if (narrow)
            IconButton(
              tooltip: tr('Expand edition'),
              icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
              onPressed: _expandEdition,
            )
          else
            TextButton.icon(
              onPressed: _expandEdition,
              icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
              label: Text(tr('Expand edition')),
            ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            itemCount: itemCount,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(info.shownTitle, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      SegmentedButton<_ScreenTab>(
                        showSelectedIcon: false,
                        selected: {_tab},
                        onSelectionChanged: (v) => setState(() => _tab = v.single),
                        segments: [
                          ButtonSegment(
                            value: _ScreenTab.issues,
                            label: Text('${tr('Orthography checks')} (${report.findings.length})'),
                          ),
                          ButtonSegment(
                            value: _ScreenTab.variants,
                            label: Text('${tr('Spelling variants')} (${variants.length})'),
                          ),
                          if (_doubts.isNotEmpty)
                            ButtonSegment(
                              value: _ScreenTab.doubts,
                              label: Text(tr('Doubts ({0})', [_doubts.length])),
                            ),
                        ],
                      ),
                      if (hasLayers || hasKinds) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (hasLayers)
                              ChoiceMenu<String>(
                                label: tr('Layers'),
                                icon: Icons.layers_outlined,
                                value: _layer,
                                onChanged: (layer) => setState(() {
                                  _layer = layer;
                                  _kind = null;
                                }),
                                options: [
                                  ('text', tr('Diplomatic text')),
                                  (editionLayer, tr('Edition text')),
                                ],
                              ),
                            if (hasKinds)
                              ChoiceMenu(
                                label: tr('Kinds of findings'),
                                icon: Icons.filter_list,
                                value: activeKind,
                                onChanged: (kind) => setState(() => _kind = kind),
                                options: [
                                  (null, tr('All')),
                                  for (final k in activeKinds)
                                    (k, '${_kindLabel(k)} (${report.counts[k]})'),
                                ],
                              ),
                          ],
                        ),
                      ],
                      if (_tab == _ScreenTab.issues && shownFindings.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Text(tr('No mechanical orthography issues found.')),
                        ),
                      if (_tab == _ScreenTab.variants && variants.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Text(tr('No recurring spelling variants found.')),
                        ),
                    ],
                  ),
                );
              }

              if (_tab == _ScreenTab.issues) {
                final f = shownFindings[i - 1];
                final accent = _kindColor(context, f.kind);
                return InkWell(
                  onTap: widget.onJump == null ? null : () => _jumpTo(f.passage),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              shownRef(f.ref, info.references),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _kindLabel(f.kind),
                              style: theme.textTheme.labelSmall?.copyWith(color: accent),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          f.word,
                          textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                          style: readingStyle(context, info.language, shelf.textSize * 0.94),
                        ),
                        Text(trMessage(f.detail), style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                );
              }

              if (_tab == _ScreenTab.doubts) {
                final d = _doubts[i - 1];
                final meta = [
                  if (d.conf case final c?) '${(c * 100).round()} %',
                  if (d.reason.isNotEmpty) trMessage(d.reason),
                ].join(' · ');
                return InkWell(
                  onTap: widget.onJump == null ? null : () => _jumpTo(d.passage),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              shownRef(d.ref, info.references),
                              style: theme.textTheme.bodySmall,
                            ),
                            if (meta.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  meta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(color: colors.error),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          d.text,
                          textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                          style: readingStyle(context, info.language, shelf.textSize * 0.94),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final candidate = variants[i - 1];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (form, count) in candidate.forms)
                      ActionChip(label: Text('$form ($count)'), onPressed: () => _searchForm(form)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Asks what to write out in the edition of a text. It has a state of its own,
/// since its fields are still needed while it fades away.
class _ExpandDialog extends StatefulWidget {
  const _ExpandDialog();

  @override
  State<_ExpandDialog> createState() => _ExpandDialogState();
}

class _ExpandDialogState extends State<_ExpandDialog> {
  var _longS = true, _ligatures = true, _capitalV = false;
  final _abbreviations = TextEditingController(), _spelling = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _abbreviations.dispose();
    _spelling.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Expand edition')),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                'Derives a separate edition layer deterministically while keeping the '
                'diplomatic text unchanged.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _longS,
              onChanged: (v) => setState(() => _longS = v ?? true),
              title: Text('${tr('Long s')} (ſ → s)'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _ligatures,
              onChanged: (v) => setState(() => _ligatures = v ?? true),
              title: Text('${tr('Ligatures')} (æ, œ, ﬁ, ﬂ)'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _capitalV,
              onChanged: (v) => setState(() => _capitalV = v ?? false),
              title: Text('${tr('Vocalic V')} (V → U)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _abbreviations,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: tr('Abbreviations (TSV)'),
                hintText: 'ꝑ\tper\tliteral\tbarred p',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _spelling,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: tr('Spelling map (TSV)'),
                hintText: 'coelum\tcaelum',
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Message(trMessage(_error!), icon: Icons.error_outline),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      FilledButton(
        onPressed: () {
          try {
            final abbrevs = _abbreviations.text.trim().isEmpty
                ? const <AbbreviationRule>[]
                : parseAbbreviationTable(_abbreviations.text);
            final spelling = _spelling.text.trim().isEmpty
                ? const <SpellingRule>[]
                : parseSpellingMap(_spelling.text);
            Navigator.pop(context, (
              longS: _longS,
              ligatures: _ligatures,
              capitalV: _capitalV,
              abbreviations: abbrevs,
              spelling: spelling,
            ));
          } on FormatException catch (e) {
            setState(() => _error = e.message);
          }
        },
        child: Text(tr('Expand')),
      ),
    ],
  );
}
