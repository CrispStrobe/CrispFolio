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
  });

  final Pack pack;
  final ValueListenable<int> current;

  /// Whether a machine translation is on the page.
  final bool machine;
  final VoidCallback onGoTo, onWarn, onStatistics;
  final void Function(int passage) onJump;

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

  // Granular leaf notifiers so scrolling updates only the text/slider leaves
  // instead of rebuilding the whole StatusBar and all navigation buttons.
  late final _place = ValueNotifier<String>('');
  late final _share = ValueNotifier<int>(0);
  late var _sectionIndex = ReadingSectionIndex(widget.pack);
  final _section = ValueNotifier<({double fraction, int minutes})>((fraction: 0, minutes: 0));
  late final _sliderValue = ValueNotifier<double>(0);
  late final _canBegin = ValueNotifier<bool>(false);
  late final _canEnd = ValueNotifier<bool>(false);
  late final _beforeTarget = ValueNotifier<int?>(null);
  late final _afterTarget = ValueNotifier<int?>(null);

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_syncFromCurrent);
    _syncFromCurrent();
  }

  @override
  void didUpdateWidget(ReaderBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack)) _sectionIndex = ReadingSectionIndex(widget.pack);
    if (oldWidget.current != widget.current) {
      oldWidget.current.removeListener(_syncFromCurrent);
      widget.current.addListener(_syncFromCurrent);
    }
    _syncFromCurrent();
  }

  @override
  void dispose() {
    widget.current.removeListener(_syncFromCurrent);
    _place.dispose();
    _share.dispose();
    _section.dispose();
    _sliderValue.dispose();
    _canBegin.dispose();
    _canEnd.dispose();
    _beforeTarget.dispose();
    _afterTarget.dispose();
    super.dispose();
  }

  void _syncFromCurrent() {
    final passage = widget.current.value;
    final info = widget.pack.info, last = widget.pack.passageCount - 1;
    final shown = _held?.round() ?? passage;
    final number = shownRef(widget.pack.refs[shown], info.references);
    _place.value = isQuran(widget.pack) ? '${suraOf(widget.pack, shown).name} $number' : number;
    _share.value = last == 0 ? 100 : (100 * shown / last).round();
    final section = _sectionIndex.at(shown);
    // Quantize to 1% steps (matching the tooltip percentage and 90px bar width)
    // so Tooltip + LinearProgressIndicator do not rebuild on every verse.
    final quantized = (section.fraction * 100).round() / 100.0;
    _section.value = (fraction: quantized, minutes: section.estimatedMinutesLeft);
    if (_held case final held?) {
      _sliderValue.value = held;
    } else if (last <= 500 || passage == 0 || passage == last) {
      _sliderValue.value = passage.toDouble();
    } else {
      // A 260px slider moves less than half a pixel per step beyond 500 steps;
      // avoid rebuilding Slider + FocusableActionDetector on every single verse.
      final step = last / 500;
      if ((passage - _sliderValue.value).abs() >= step) {
        _sliderValue.value = passage.toDouble();
      }
    }
    _canBegin.value = passage != 0;
    _canEnd.value = passage != last;
    _beforeTarget.value = _before(passage);
    _afterTarget.value = _after(passage);
  }

  int? _before(int passage) {
    var low = 0, high = _starts.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      _starts[mid] < passage ? low = mid + 1 : high = mid;
    }
    return low == 0 ? null : _starts[low - 1];
  }

  int? _after(int passage) {
    var low = 0, high = _starts.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      _starts[mid] <= passage ? low = mid + 1 : high = mid;
    }
    return low == _starts.length ? null : _starts[low];
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Large letters and the warning need room.
    final needed = 1000 + (widget.machine ? 80 : 0);
    final wide = width >= needed * MediaQuery.textScalerOf(context).scale(14) / 14;
    final theme = Theme.of(context);
    final info = widget.pack.info, last = widget.pack.passageCount - 1;
    final chapters = info.references == 'bible';
    // Keep place text in sync if the UI language changed.
    _syncFromCurrent();

    Widget step(String tooltip, IconData icon, VoidCallback? action) =>
        IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: action);

    final begin = ValueListenableBuilder<bool>(
      valueListenable: _canBegin,
      builder: (_, enabled, _) =>
          step(tr('To the beginning'), Icons.first_page, enabled ? () => widget.onJump(0) : null),
    );
    final end = ValueListenableBuilder<bool>(
      valueListenable: _canEnd,
      builder: (_, enabled, _) =>
          step(tr('To the end'), Icons.last_page, enabled ? () => widget.onJump(last) : null),
    );
    final previous = ValueListenableBuilder<int?>(
      valueListenable: _beforeTarget,
      builder: (_, target, _) => step(
        isQuran(widget.pack)
            ? tr('Previous sura')
            : chapters
            ? tr('Previous chapter')
            : tr('Previous part'),
        Icons.chevron_left,
        target == null ? null : () => widget.onJump(target),
      ),
    );
    final next = ValueListenableBuilder<int?>(
      valueListenable: _afterTarget,
      builder: (_, target, _) => step(
        isQuran(widget.pack)
            ? tr('Next sura')
            : chapters
            ? tr('Next chapter')
            : tr('Next part'),
        Icons.chevron_right,
        target == null ? null : () => widget.onJump(target),
      ),
    );
    final back = step(tr('Back to where you were'), Icons.undo, widget.onBack);
    final position = TextButton(
      onPressed: widget.onGoTo,
      child: Semantics(
        hint: tr('Go to another place'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<String>(
              valueListenable: _place,
              builder: (_, place, _) => Text(place, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            ValueListenableBuilder<({double fraction, int minutes})>(
              valueListenable: _section,
              builder: (_, section, _) => Tooltip(
                message: tr('Section position: {0}% · about {1} min left', [
                  (section.fraction * 100).round(),
                  section.minutes,
                ]),
                child: SizedBox(
                  width: 90,
                  child: LinearProgressIndicator(value: section.fraction, minHeight: 2),
                ),
              ),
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
          if (widget.machine) step(tr('Machine translation'), Icons.translate, widget.onWarn),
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
              PopupMenuItem(value: () => showNotices(context), child: Text(tr('Earlier messages'))),
              PopupMenuItem(
                enabled: false,
                child: Text(
                  tr('Section position: {0}% · about {1} min left', [
                    (_section.value.fraction * 100).round(),
                    _section.value.minutes,
                  ]),
                ),
              ),
              PopupMenuItem(
                enabled: false,
                child: Text(
                  tr('{0}% position in text, {1} words in all', [
                    _share.value,
                    grouped(widget.pack.tokenCount),
                  ]),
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
            icon: const Icon(Icons.info_outline, size: 18),
            label: Text(tr('Machine translation')),
          ),
      ],
      facts: [
        if (last > 0)
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: ValueListenableBuilder<double>(
                valueListenable: _sliderValue,
                builder: (_, sliderVal, _) => Slider(
                  value: sliderVal,
                  max: last.toDouble(),
                  inactiveColor: theme.colorScheme.outlineVariant,
                  semanticFormatterCallback: (v) =>
                      shownRef(widget.pack.refs[v.round()], info.references),
                  onChanged: (v) {
                    _held = v;
                    _syncFromCurrent();
                  },
                  onChangeEnd: (v) {
                    _held = null;
                    _syncFromCurrent();
                    widget.onJump(v.round());
                  },
                ),
              ),
            ),
          ),
        ValueListenableBuilder<int>(
          valueListenable: _share,
          builder: (_, share, _) => Text('$share %', style: theme.textTheme.bodySmall),
        ),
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
  }
}
