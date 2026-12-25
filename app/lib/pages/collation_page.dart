import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Special choice ID for collating a pack's diplomatic `text` layer against
/// its own `edition` layer.
const _selfEditionChoice = ':edition';

/// Whether [pack] can be collated either against its own `edition` layer or
/// against another installed literary text on [shelf].
bool canCollate(Shelf shelf, Pack pack) =>
    pack.layerNames.contains(editionLayer) ||
    shelf.packs.any(
      (p) =>
          p.id != pack.info.id &&
          p.references != 'lexicon' &&
          p.references != 'forms' &&
          !Shelf.isMachine(p.id),
    );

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
  Future<({CollationReport report, PackInfo witnessInfo})>? _report;

  List<({String id, String label})> _choices(Shelf shelf) {
    final baseLang = widget.pack.info.language.split('-').first;
    final peers =
        [
          for (final p in shelf.packs)
            if (p.id != widget.pack.info.id &&
                p.references != 'lexicon' &&
                p.references != 'forms' &&
                !Shelf.isMachine(p.id))
              p,
        ]..sort((a, b) {
          final aSame = a.language.split('-').first == baseLang;
          final bSame = b.language.split('-').first == baseLang;
          if (aSame != bSame) return aSame ? -1 : 1;
          return a.shownTitle.compareTo(b.shownTitle);
        });
    return [
      if (widget.pack.layerNames.contains(editionLayer))
        (id: _selfEditionChoice, label: tr('Diplomatic → Edition')),
      for (final p in peers) (id: p.id, label: p.shownTitle),
    ];
  }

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

  void _select(Shelf shelf, String choice) {
    _choice = choice;
    _kind = null;
    _report = _run(shelf, choice);
  }

  Future<({CollationReport report, PackInfo witnessInfo})> _run(Shelf shelf, String choice) async {
    if (choice == _selfEditionChoice) {
      return (
        report: collateWitnesses(
          widget.pack,
          widget.pack,
          baseLayer: 'text',
          witnessLayer: editionLayer,
          checkPunctuation: _checkPunctuation,
        ),
        witnessInfo: widget.pack.info,
      );
    }
    final witness = await shelf.open(choice);
    return (
      report: collateWitnesses(widget.pack, witness, checkPunctuation: _checkPunctuation),
      witnessInfo: witness.info,
    );
  }

  String _kindLabel(CollationKind kind) => switch (kind) {
    CollationKind.omission => tr('Omission'),
    CollationKind.insertion => tr('Insertion'),
    CollationKind.substitution => tr('Substitution'),
    CollationKind.spelling => tr('Spelling'),
    CollationKind.punctuation => tr('Punctuation'),
  };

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
          child: options.isEmpty || _report == null
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Message(tr('No other witness available to collate.')),
                )
              : Later<({CollationReport report, PackInfo witnessInfo})>(
                  _report!,
                  explain: explain,
                  (data) {
                    final report = data.report;
                    final isSelf = _choice == _selfEditionChoice;
                    final visible = [
                      for (final f in report.flags)
                        if ((_showSpelling || f.kind != CollationKind.spelling) &&
                            (_kind == null || f.kind == _kind))
                          f,
                    ];
                    final activeKinds = [
                      for (final k in CollationKind.values)
                        if ((report.counts[k] ?? 0) > 0 &&
                            (_showSpelling || k != CollationKind.spelling))
                          k,
                    ];
                    final agreement = (report.agreementRate * 100).toStringAsFixed(1);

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
                                Text(
                                  tr('{0} % agreement · {1} differences', [
                                    agreement,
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
                                        _report = _run(shelf, _choice!);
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
                                          label: Text('${_kindLabel(k)} (${report.counts[k]})'),
                                          selected: _kind == k,
                                          onSelected: (_) => setState(() => _kind = k),
                                        ),
                                    ],
                                  ),
                                ],
                                if (visible.isEmpty)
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
                          data.witnessInfo.references,
                        );
                        final refHeader = baseRefLabel == witnessRefLabel
                            ? baseRefLabel
                            : '$baseRefLabel · $witnessRefLabel';
                        final diffText = switch (flag.kind) {
                          CollationKind.omission => '− ${flag.baseText}',
                          CollationKind.insertion => '+ ${flag.witnessText}',
                          CollationKind.punctuation =>
                            flag.detail != null && flag.detail!.isNotEmpty
                                ? '${flag.baseText} (${flag.detail})'
                                : '${flag.baseText} → ${flag.witnessText}',
                          CollationKind.substitution ||
                          CollationKind.spelling => '${flag.baseText} → ${flag.witnessText}',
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
