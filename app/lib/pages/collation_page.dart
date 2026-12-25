import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show UserError;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/slices.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Special choice ID for collating a pack's diplomatic `text` layer against
/// its own `edition` layer.
const _selfEditionChoice = ':edition';

/// The texts on [shelf] that can be another witness of the work in [pack]: those
/// in its language. A translation has other words everywhere.
List<PackInfo> _witnesses(Shelf shelf, PackInfo pack) {
  String language(PackInfo p) => p.language.split('-').first;
  // The likeliest first, since the first is compared at once.
  int distance(PackInfo p) =>
      (p.author == pack.author ? 0 : 2) + (p.references == pack.references ? 0 : 1);
  return [
    for (final p in shelf.packs)
      if (p.id != pack.id &&
          p.references != 'lexicon' &&
          p.references != 'forms' &&
          (p.references == 'commentary') == (pack.references == 'commentary') &&
          language(p) == language(pack) &&
          !Shelf.isMachine(p.id))
        p,
  ]..sort((a, b) {
    final d = distance(a) - distance(b);
    return d != 0 ? d : a.shownTitle.compareTo(b.shownTitle);
  });
}

/// Whether [pack] can be collated either against its own `edition` layer or
/// against another installed literary text on [shelf].
bool canCollate(Shelf shelf, Pack pack) =>
    pack.layerNames.contains(editionLayer) || _witnesses(shelf, pack.info).isNotEmpty;

/// Compares two witnesses or editions of a work (or a pack's diplomatic text
/// against its `edition` layer) word by word using [collateWitnesses].
class CollationPage extends StatefulWidget {
  const CollationPage({super.key, required this.pack, this.initialWitnessId, this.onJump});

  final Pack pack;

  /// Witness pack ID preselected when opened (for example the text currently
  /// shown beside [pack]).
  final String? initialWitnessId;

  /// Jumps to a passage inside [pack] and closes this page, if given.
  final void Function(int passage)? onJump;

  @override
  State<CollationPage> createState() => _CollationPageState();
}

class _CollationPageState extends State<CollationPage> {
  String? _choice;
  CollationKind? _kind;
  bool _checkPunctuation = true;
  bool _showSpelling = true;

  /// The result, once there is one, or why there is none.
  ({CollationReport report, PackInfo witnessInfo})? _result;
  Object? _error;

  /// How much of the comparison is done.
  double _done = 0;

  /// Counts the comparisons, so that one that was left stops.
  int _turn = 0;

  List<({String id, String label})> _choices(Shelf shelf) => [
    if (widget.pack.layerNames.contains(editionLayer))
      (id: _selfEditionChoice, label: tr('Diplomatic → Edition')),
    for (final p in _witnesses(shelf, widget.pack.info)) (id: p.id, label: p.shownTitle),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_choice != null) return;
    final shelf = ShelfScope.of(context);
    final options = _choices(shelf);
    if (options.isEmpty) return;
    final initial = widget.initialWitnessId;
    final chosen = initial != null && options.any((o) => o.id == initial)
        ? initial
        : options.first.id;
    _select(shelf, chosen);
  }

  @override
  void dispose() {
    _turn++;
    super.dispose();
  }

  void _select(Shelf shelf, String choice) {
    _choice = choice;
    _kind = null;
    unawaited(_run(shelf, choice));
  }

  /// Compares chapter by chapter, and lets the app draw in between.
  Future<void> _run(Shelf shelf, String choice) async {
    final turn = ++_turn, base = widget.pack, self = choice == _selfEditionChoice;
    final punctuation = _checkPunctuation;
    _result = _error = null;
    _done = 0;
    // Not before the page has been built.
    await null;
    try {
      final witness = self ? base : await shelf.open(choice);
      if (turn != _turn) return;
      final parts = collationParts(base, witness);
      if (parts.length == 1 &&
          base.tokenCount + witness.tokenCount > 50000 &&
          !sharesText(base, witness)) {
        throw UserError(tr('These texts do not seem to be the same work.'));
      }
      final reports = <CollationReport>[], slices = Slices();
      for (final part in parts) {
        reports.add(
          collateWitnesses(
            base,
            witness,
            witnessLayer: self ? editionLayer : 'text',
            basePassages: part.base,
            witnessPassages: part.witness,
            checkPunctuation: punctuation,
          ),
        );
        if (slices.next() case final pause?) {
          await pause;
          if (turn != _turn) return;
          setState(() => _done = reports.length / parts.length);
        }
      }
      if (turn != _turn) return;
      final result = (report: CollationReport.of(reports), witnessInfo: witness.info);
      setState(() => _result = result);
    } catch (e) {
      if (turn == _turn) setState(() => _error = e);
    }
  }

  String _kindLabel(CollationKind kind) => switch (kind) {
    CollationKind.omission => tr('Omission'),
    CollationKind.insertion => tr('Insertion'),
    CollationKind.substitution => tr('Substitution'),
    CollationKind.spelling => tr('Spelling'),
    CollationKind.punctuation => tr('Punctuation'),
  };

  /// The beginning of a long difference, such as a chapter that one lacks.
  static String _short(String text) {
    const most = 400;
    if (text.length <= most) return text;
    final end = text.lastIndexOf(' ', most);
    return '${text.substring(0, end < 1 ? most : end)} …';
  }

  Color _kindColor(BuildContext context, CollationKind kind) {
    final colors = Theme.of(context).colorScheme;
    return switch (kind) {
      CollationKind.omission => colors.error,
      CollationKind.insertion => colors.primary,
      CollationKind.substitution => colors.tertiary,
      CollationKind.spelling => colors.secondary,
      CollationKind.punctuation => colors.onSurfaceVariant,
    };
  }

  void _jumpToBase(String ref) {
    final onJump = widget.onJump;
    if (onJump == null) return;
    final found = widget.pack.find(ref);
    final passage = found.isNotEmpty ? found.first : widget.pack.resolve(ref).firstOrNull;
    if (passage == null) return;
    Navigator.of(context).pop();
    onJump(passage);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = widget.pack.info;
    final theme = Theme.of(context);
    final options = _choices(shelf);

    return Scaffold(
      appBar: AppBar(title: Text(tr('Collate'))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: options.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Message(tr('No other witness available to collate.')),
                )
              : Builder(
                  builder: (context) {
                    final data = _result, report = data?.report;
                    final isSelf = _choice == _selfEditionChoice;
                    final visible = [
                      for (final f in report?.flags ?? const <CollationFlag>[])
                        if ((_showSpelling || f.kind != CollationKind.spelling) &&
                            (_kind == null || f.kind == _kind))
                          f,
                    ];
                    final activeKinds = [
                      for (final k in CollationKind.values)
                        if ((report?.counts[k] ?? 0) > 0 &&
                            (_showSpelling || k != CollationKind.spelling))
                          k,
                    ];

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      itemCount: visible.length + 1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(info.shownTitle, style: theme.textTheme.titleMedium),
                                const SizedBox(height: 10),
                                if (options.length > 1)
                                  DropdownMenu<String>(
                                    initialSelection: _choice,
                                    label: Text(tr('Witness')),
                                    expandedInsets: EdgeInsets.zero,
                                    dropdownMenuEntries: [
                                      for (final o in options)
                                        DropdownMenuEntry(value: o.id, label: o.label),
                                    ],
                                    onSelected: (v) {
                                      if (v != null && v != _choice) {
                                        setState(() => _select(shelf, v));
                                      }
                                    },
                                  )
                                else
                                  Text(options.single.label, style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 12),
                                if (_error case final e?)
                                  Message(explain(e), icon: Icons.error_outline)
                                else if (report == null)
                                  LinearProgressIndicator(value: _done == 0 ? null : _done)
                                else
                                  Text(
                                    tr('{0} % agreement · {1} differences', [
                                      (report.agreementRate * 100).toStringAsFixed(1),
                                      visible.length,
                                    ]),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilterChip(
                                      label: Text(tr('Spelling variants')),
                                      selected: _showSpelling,
                                      onSelected: (v) => setState(() {
                                        _showSpelling = v;
                                        if (!v && _kind == CollationKind.spelling) _kind = null;
                                      }),
                                    ),
                                    FilterChip(
                                      label: Text(tr('Quotation marks and brackets')),
                                      selected: _checkPunctuation,
                                      onSelected: (v) => setState(() {
                                        _checkPunctuation = v;
                                        unawaited(_run(shelf, _choice!));
                                      }),
                                    ),
                                  ],
                                ),
                                if (activeKinds.length > 1) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      ChoiceChip(
                                        label: Text(tr('All')),
                                        selected: _kind == null,
                                        onSelected: (_) => setState(() => _kind = null),
                                      ),
                                      for (final k in activeKinds)
                                        ChoiceChip(
                                          label: Text('${_kindLabel(k)} (${report!.counts[k]})'),
                                          selected: _kind == k,
                                          onSelected: (_) => setState(() => _kind = k),
                                        ),
                                    ],
                                  ),
                                ],
                                if (report != null && visible.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 24),
                                    child: Text(
                                      tr('No differences found between these two texts.'),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }

                        final flag = visible[i - 1];
                        final accent = _kindColor(context, flag.kind);
                        final baseRefLabel = shownRef(flag.baseRef, info.references);
                        final witnessRefLabel = shownRef(
                          flag.witnessRef,
                          data!.witnessInfo.references,
                        );
                        final refHeader = baseRefLabel == witnessRefLabel
                            ? baseRefLabel
                            : '$baseRefLabel · $witnessRefLabel';
                        final diffText = switch (flag.kind) {
                          CollationKind.omission => '− ${_short(flag.baseText)}',
                          CollationKind.insertion => '+ ${_short(flag.witnessText)}',
                          CollationKind.punctuation =>
                            flag.detail != null && flag.detail!.isNotEmpty
                                ? '${flag.baseText} (${flag.detail})'
                                : '${flag.baseText} → ${flag.witnessText}',
                          CollationKind.substitution || CollationKind.spelling =>
                            '${_short(flag.baseText)} → ${_short(flag.witnessText)}',
                        };

                        return InkWell(
                          onTap: widget.onJump == null ? null : () => _jumpToBase(flag.baseRef),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Text(refHeader, style: theme.textTheme.bodySmall),
                                          const SizedBox(width: 8),
                                          Text(
                                            _kindLabel(flag.kind),
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              color: accent,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        diffText,
                                        style: readingStyle(
                                          context,
                                          info.language,
                                          shelf.textSize * 0.92,
                                        ),
                                      ),
                                      if (flag.context.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Text(
                                            flag.context,
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (!isSelf)
                                  IconButton(
                                    tooltip: tr('Open witness'),
                                    icon: const Icon(Icons.open_in_new, size: 18),
                                    onPressed: () => openReader(
                                      context,
                                      data.witnessInfo.id,
                                      ref: flag.witnessRef,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}
