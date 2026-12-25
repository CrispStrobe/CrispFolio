import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/citations.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../words/words.dart';
import 'reader_page.dart';

enum _Direction { outgoing, incoming }

/// Verified outgoing citations and incoming backlinks ("cited by") for one
/// text across the installed library.
class CitationsPage extends StatefulWidget {
  const CitationsPage({super.key, required this.pack, this.onJump});

  final Pack pack;

  /// Jumps to a passage inside [pack] and closes this page, if given.
  final void Function(int passage)? onJump;

  @override
  State<CitationsPage> createState() => _CitationsPageState();
}

class _CitationsPageState extends State<CitationsPage> {
  Future<CitationIndex>? _index;
  _Direction? _direction;
  CitationKind? _kind;
  String? _work;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _index ??= loadCitationIndex(ShelfScope.of(context), widget.pack);
  }

  void _jumpToRef(String ref) {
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
    final packsById = {for (final p in shelf.packs) p.id: p};

    return Scaffold(
      appBar: AppBar(title: Text(tr('Citations'))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Later<CitationIndex>(_index!, explain: explain, (index) {
            final direction =
                _direction ??
                (index.outgoing.isEmpty && index.incoming.isNotEmpty
                    ? _Direction.incoming
                    : _Direction.outgoing);
            final all = direction == _Direction.outgoing ? index.outgoing : index.incoming;
            final kinds = {for (final e in all) e.kind};
            final activeKind = _kind != null && kinds.contains(_kind) ? _kind : null;
            final byKind = [
              for (final e in all)
                if (activeKind == null || e.kind == activeKind) e,
            ];

            final workCounts = <String, int>{};
            for (final e in byKind) {
              final id = direction == _Direction.outgoing ? e.toPack : e.fromPack;
              workCounts[id] = (workCounts[id] ?? 0) + 1;
            }
            final works = workCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
            final activeWork = _work != null && workCounts.containsKey(_work) ? _work : null;
            final shown = [
              for (final e in byKind)
                if (activeWork == null ||
                    (direction == _Direction.outgoing ? e.toPack : e.fromPack) == activeWork)
                  e,
            ];

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              itemCount: shown.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(info.shownTitle, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 12),
                        SegmentedButton<_Direction>(
                          showSelectedIcon: false,
                          selected: {direction},
                          onSelectionChanged: (v) => setState(() {
                            _direction = v.single;
                            _kind = null;
                            _work = null;
                          }),
                          segments: [
                            ButtonSegment(
                              value: _Direction.outgoing,
                              label: Text('${tr('Cites')} (${index.outgoing.length})'),
                            ),
                            ButtonSegment(
                              value: _Direction.incoming,
                              label: Text('${tr('Cited by')} (${index.incoming.length})'),
                            ),
                          ],
                        ),
                        if (kinds.length > 1) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: Text(tr('All')),
                                selected: activeKind == null,
                                onSelected: (_) => setState(() => _kind = null),
                              ),
                              for (final kind in CitationKind.values)
                                if (kinds.contains(kind))
                                  ChoiceChip(
                                    label: Text(citationKindLabel(kind)),
                                    selected: activeKind == kind,
                                    onSelected: (_) => setState(() => _kind = kind),
                                  ),
                            ],
                          ),
                        ],
                        if (works.length > 1) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in works.take(12))
                                FilterChip(
                                  label: Text(
                                    '${packsById[entry.key]?.shownTitle ?? entry.key} (${entry.value})',
                                  ),
                                  selected: activeWork == entry.key,
                                  onSelected: (_) => setState(
                                    () => _work = activeWork == entry.key ? null : entry.key,
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (shown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Text(
                              tr(
                                'No citations found between this text and the other texts in your library.',
                              ),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                      ],
                    ),
                  );
                }

                final edge = shown[i - 1];
                final outgoing = direction == _Direction.outgoing;
                final otherId = outgoing ? edge.toPack : edge.fromPack;
                final otherInfo = packsById[otherId];
                final otherRef = outgoing ? edge.toRef : edge.fromRef;
                final localRef = outgoing ? edge.fromRef : edge.toRef;
                final otherLabel = otherInfo == null
                    ? '$otherRef · $otherId'
                    : '${shownRef(otherRef, otherInfo.references)} · ${otherInfo.shownTitle}';
                final localLabel = shownRef(localRef, info.references);
                final accent = citationColor(context, edge.kind);

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => openReader(context, otherId, ref: otherRef),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(otherLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        citationKindLabel(edge.kind),
                        style: theme.textTheme.labelSmall?.copyWith(color: accent),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    outgoing ? '$localLabel · ${edge.display}' : '${edge.display} → $localLabel',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: widget.onJump == null
                      ? null
                      : IconButton(
                          tooltip: tr('Show in this text'),
                          icon: const Icon(Icons.my_location_outlined, size: 18),
                          onPressed: () => _jumpToRef(localRef),
                        ),
                );
              },
            );
          }),
        ),
      ),
    );
  }
}
