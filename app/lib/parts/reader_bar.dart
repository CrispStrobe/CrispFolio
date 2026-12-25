import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';
import 'status_bar.dart';

/// Where the reader is in a text, and the ways to other places.
class ReaderBar extends StatefulWidget {
  const ReaderBar({
    super.key,
    required this.pack,
    required this.current,
    required this.machine,
    required this.onGoTo,
    required this.onJump,
    required this.onBack,
    required this.onForward,
    required this.onWarn,
    required this.onStatistics,
    required this.onAids,
    this.onCitations,
    this.onCollate,
    this.onScreen,
  });

  final Pack pack;
  final ValueListenable<int> current;

  /// Whether a machine translation is on the page.
  final bool machine;
  final VoidCallback onGoTo, onWarn, onStatistics;
  final VoidCallback? onCitations, onCollate, onScreen;
  final void Function(int passage) onJump;

  /// Null if the aids for the text are on the page already.
  final VoidCallback? onAids;

  /// Null where there is no place to return to.
  final VoidCallback? onBack, onForward;

  @override
  State<ReaderBar> createState() => _ReaderBarState();
}

class _ReaderBarState extends State<ReaderBar> {
  /// Where the smallest parts begin, such as chapters.
  late final List<int> _starts = () {
    final starts = <int>[];
    void add(List<Section> sections) {
      for (final s in sections) {
        s.sections.isEmpty ? starts.add(s.first) : add(s.sections);
      }
    }

    add(widget.pack.outline);
    final count = widget.pack.passageCount;
    // Without larger parts, one step is a page or so.
    return starts.length > 1 && starts.length < count
        ? starts
        : [for (var p = 0; p < count; p += 20) p];
  }();

  /// While the slider is held.
  double? _held;

  int? _before(int passage) => _starts.where((s) => s < passage).lastOrNull;
  int? _after(int passage) => _starts.where((s) => s > passage).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Large letters, the warning, and what not every text offers need room.
    final needed =
        1000 +
        (widget.machine ? 80 : 0) +
        (widget.onCitations == null ? 0 : 80) +
        (widget.onCollate == null ? 0 : 110);
    final wide = width >= needed * MediaQuery.textScalerOf(context).scale(14) / 14;
    return ValueListenableBuilder<int>(
      valueListenable: widget.current,
      builder: (context, passage, _) {
        final theme = Theme.of(context);
        final info = widget.pack.info, last = widget.pack.passageCount - 1;
        final chapters = info.references == 'bible';
        final before = _before(passage), after = _after(passage);
        final shown = _held?.round() ?? passage;
        final number = shownRef(widget.pack.refs[shown], info.references);
        final place = isQuran(widget.pack) ? '${suraOf(widget.pack, shown).name} $number' : number;
        final share = last == 0 ? 100 : (100 * shown / last).round();
        Widget step(String tooltip, IconData icon, VoidCallback? action) =>
            IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: action);
        final begin = step(
          tr('To the beginning'),
          Icons.first_page,
          passage == 0 ? null : () => widget.onJump(0),
        );
        final end = step(
          tr('To the end'),
          Icons.last_page,
          passage == last ? null : () => widget.onJump(last),
        );
        final previous = step(
          chapters ? tr('Previous chapter') : tr('Previous part'),
          Icons.chevron_left,
          before == null ? null : () => widget.onJump(before),
        );
        final next = step(
          chapters ? tr('Next chapter') : tr('Next part'),
          Icons.chevron_right,
          after == null ? null : () => widget.onJump(after),
        );
        final back = step(tr('Back to where you were'), Icons.undo, widget.onBack);
        final position = TextButton(
          onPressed: widget.onGoTo,
          child: Semantics(
            hint: tr('Go to another place'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(place, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (!wide && widget.machine)
                  Text(
                    tr('Machine translation'),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary),
                  ),
              ],
            ),
          ),
        );
        if (!wide) {
          return StatusBar(
            compact: true,
            controls: [
              back,
              previous,
              Expanded(child: position),
              next,
              PopupMenuButton<VoidCallback>(
                tooltip: tr('More places and facts'),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(value: () => widget.onJump(0), child: Text(tr('To the beginning'))),
                  PopupMenuItem(value: () => widget.onJump(last), child: Text(tr('To the end'))),
                  if (widget.onForward case final forward?)
                    PopupMenuItem(value: forward, child: Text(tr('Forward again'))),
                  PopupMenuItem(value: widget.onStatistics, child: Text(tr('Statistics'))),
                  if (widget.onCitations case final citations?)
                    PopupMenuItem(value: citations, child: Text(tr('Citations'))),
                  if (widget.onCollate case final collate?)
                    PopupMenuItem(value: collate, child: Text(tr('Collate'))),
                  if (widget.onScreen case final screen?)
                    PopupMenuItem(value: screen, child: Text(tr('Check text'))),
                  if (widget.onAids case final aids?)
                    PopupMenuItem(value: aids, child: Text(tr('Dictionaries and other aids'))),
                  PopupMenuItem(
                    value: () => showNotices(context),
                    child: Text(tr('Earlier messages')),
                  ),
                  PopupMenuItem(
                    enabled: false,
                    child: Text(
                      tr('{0} % read, {1} words in all', [share, grouped(widget.pack.tokenCount)]),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return StatusBar(
          compact: false,
          controls: [
            back,
            step(tr('Forward again'), Icons.redo, widget.onForward),
            const SizedBox(height: 24, child: VerticalDivider(width: 17)),
            begin,
            previous,
            ConstrainedBox(constraints: const BoxConstraints(minWidth: 128), child: position),
            next,
            end,
            if (widget.machine)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.tertiary),
                onPressed: widget.onWarn,
                icon: const Icon(Icons.warning_amber, size: 18),
                label: Text(tr('Machine translation')),
              ),
          ],
          facts: [
            // Beside all the buttons it needs a wide page.
            if (width >= (widget.onCitations == null && widget.onCollate == null ? 1000 : 1300) &&
                last > 0)
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Slider(
                    value: _held ?? passage.toDouble(),
                    max: last.toDouble(),
                    inactiveColor: theme.colorScheme.outlineVariant,
                    semanticFormatterCallback: (v) =>
                        shownRef(widget.pack.refs[v.round()], info.references),
                    onChanged: (v) => setState(() => _held = v),
                    onChangeEnd: (v) {
                      setState(() => _held = null);
                      widget.onJump(v.round());
                    },
                  ),
                ),
              ),
            Text('$share %', style: theme.textTheme.bodySmall),
            if (widget.onCitations case final citations?)
              TextButton(onPressed: citations, child: Text(tr('Citations'))),
            if (widget.onCollate case final collate?)
              TextButton(onPressed: collate, child: Text(tr('Collate'))),
            if (widget.onScreen case final screen?)
              IconButton(
                tooltip: tr('Check text'),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                onPressed: screen,
              ),
            if (widget.onAids case final aids?)
              TextButton(onPressed: aids, child: Text(tr('Aids'))),
            if (width >= 1000)
              Flexible(
                child: TextButton(
                  onPressed: widget.onStatistics,
                  child: Text(
                    tr('{0} words', [grouped(widget.pack.tokenCount)]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            else
              TextButton(onPressed: widget.onStatistics, child: Text(tr('Statistics'))),
          ],
        );
      },
    );
  }
}
