import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'search_page.dart';

enum _ScreenTab { issues, variants, doubts }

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
  late final bool _hasEdition = widget.pack.layerNames.contains(editionLayer);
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
      _reports.putIfAbsent(layer, () => screenPack(widget.pack, layer: layer));

  List<SpellingCandidate> _variantsFor(String layer) =>
      _variants.putIfAbsent(layer, () => spellingCandidates(widget.pack, layer: layer));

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
        builder: (_) => SearchPage(pack: widget.pack, query: '"$form"'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = widget.pack.info;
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

    final itemCount =
        switch (_tab) {
          _ScreenTab.issues => shownFindings.length,
          _ScreenTab.variants => variants.length,
          _ScreenTab.doubts => _doubts.length,
        } +
        1;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Check text'))),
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
                      if (_hasEdition && _tab != _ScreenTab.doubts) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(tr('Diplomatic text')),
                              selected: _layer == 'text',
                              onSelected: (_) => setState(() {
                                _layer = 'text';
                                _kind = null;
                              }),
                            ),
                            ChoiceChip(
                              label: Text(tr('Edition text')),
                              selected: _layer == editionLayer,
                              onSelected: (_) => setState(() {
                                _layer = editionLayer;
                                _kind = null;
                              }),
                            ),
                          ],
                        ),
                      ],
                      if (_tab == _ScreenTab.issues && activeKinds.length > 1) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(tr('All')),
                              selected: activeKind == null,
                              onSelected: (_) => setState(() => _kind = null),
                            ),
                            for (final k in activeKinds)
                              ChoiceChip(
                                label: Text('${_kindLabel(k)} (${report.counts[k]})'),
                                selected: activeKind == k,
                                onSelected: (_) => setState(() => _kind = k),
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
                  if (d.reason.isNotEmpty) d.reason,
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
