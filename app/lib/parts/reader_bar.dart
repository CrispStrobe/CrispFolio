import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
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
  });

  final Pack pack;
  final ValueListenable<int> current;

  /// Whether a machine translation is on the page.
  final bool machine;
  final VoidCallback onGoTo, onWarn, onStatistics;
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
    // Large letters and the warning need room.
    final wide =
        width >= (widget.machine ? 1080 : 1000) * MediaQuery.textScalerOf(context).scale(14) / 14;
    return ValueListenableBuilder<int>(
      valueListenable: widget.current,
      builder: (context, passage, _) {
        final theme = Theme.of(context);
        final info = widget.pack.info, last = widget.pack.passageCount - 1;
        final chapters = info.references == 'bible';
        final before = _before(passage), after = _after(passage);
        final shown = _held?.round() ?? passage;
        final place = displayRef(widget.pack.refs[shown], info.references);
        final share = last == 0 ? 100 : (100 * shown / last).round();
        Widget step(String tooltip, IconData icon, VoidCallback? action) =>
            IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: action);
        final begin = step(
          'To the beginning',
          Icons.first_page,
          passage == 0 ? null : () => widget.onJump(0),
        );
        final end = step(
          'To the end',
          Icons.last_page,
          passage == last ? null : () => widget.onJump(last),
        );
        final previous = step(
          chapters ? 'Previous chapter' : 'Previous part',
          Icons.chevron_left,
          before == null ? null : () => widget.onJump(before),
        );
        final next = step(
          chapters ? 'Next chapter' : 'Next part',
          Icons.chevron_right,
          after == null ? null : () => widget.onJump(after),
        );
        final back = step('Back to where you were', Icons.undo, widget.onBack);
        final position = TextButton(
          onPressed: widget.onGoTo,
          child: Semantics(
            hint: 'Go to another place',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(place, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (!wide && widget.machine)
                  Text(
                    'Machine translation',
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
                tooltip: 'More places and facts',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: () => widget.onJump(0),
                    child: const Text('To the beginning'),
                  ),
                  PopupMenuItem(value: () => widget.onJump(last), child: const Text('To the end')),
                  if (widget.onForward case final forward?)
                    PopupMenuItem(value: forward, child: const Text('Forward again')),
                  PopupMenuItem(value: widget.onStatistics, child: const Text('Statistics')),
                  if (widget.onAids case final aids?)
                    PopupMenuItem(value: aids, child: const Text('Dictionaries and other aids')),
                  PopupMenuItem(
                    value: () => showNotices(context),
                    child: const Text('Earlier messages'),
                  ),
                  PopupMenuItem(
                    enabled: false,
                    child: Text(
                      '$share % read, ${grouped(widget.pack.tokenCount)} words in all',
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
            step('Forward again', Icons.redo, widget.onForward),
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
                label: const Text('Machine translation'),
              ),
          ],
          facts: [
            if (width >= 1000 && last > 0)
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Slider(
                    value: _held ?? passage.toDouble(),
                    max: last.toDouble(),
                    inactiveColor: theme.colorScheme.outlineVariant,
                    semanticFormatterCallback: (v) =>
                        displayRef(widget.pack.refs[v.round()], info.references),
                    onChanged: (v) => setState(() => _held = v),
                    onChangeEnd: (v) {
                      setState(() => _held = null);
                      widget.onJump(v.round());
                    },
                  ),
                ),
              ),
            Text('$share %', style: theme.textTheme.bodySmall),
            if (widget.onAids case final aids?)
              TextButton(onPressed: aids, child: const Text('Aids')),
            if (width >= 1000)
              TextButton(
                onPressed: widget.onStatistics,
                child: Text('${grouped(widget.pack.tokenCount)} words'),
              )
            else
              TextButton(onPressed: widget.onStatistics, child: const Text('Statistics')),
          ],
        );
      },
    );
  }
}
