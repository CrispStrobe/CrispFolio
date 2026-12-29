import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../data/study_preset.dart';
import '../words/words.dart';

String _name(StudyPreset preset) => switch (preset) {
  StudyPreset.automatic => tr('Follow the text'),
  StudyPreset.biblical => tr('Biblical studies'),
  StudyPreset.quranic => tr('Quranic studies'),
  StudyPreset.classical => tr('Classical philology'),
  StudyPreset.historical => tr('Historical texts'),
  StudyPreset.manuscript => tr('Manuscript research'),
};

class StudySection {
  const StudySection(this.id, this.title, this.children, {this.collapsed = false})
    : _builder = null,
      _available = null;

  /// Defers constructing [children] until this section is visible or expanded,
  /// while keeping it registered in the customize dialog when [available].
  const StudySection.lazy(
    this.id,
    this.title, {
    required bool this._available,
    required List<Widget> Function() this._builder,
    this.collapsed = false,
  }) : children = const [];

  final String id, title;
  final List<Widget> children;
  final List<Widget> Function()? _builder;
  final bool? _available;
  final bool collapsed;

  bool get isAvailable => _available ?? children.isNotEmpty;

  List<Widget> buildChildren() => _builder != null ? _builder() : children;
}

class _SectionBody extends StatefulWidget {
  const _SectionBody(this.section, this.collapsed, {required super.key});

  final StudySection section;
  final bool collapsed;

  @override
  State<_SectionBody> createState() => _SectionBodyState();
}

class _SectionBodyState extends State<_SectionBody> {
  Key _tileKey = UniqueKey();
  bool _expanded = false;
  final _focus = FocusNode(skipTraversal: true);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void reveal() {
    if (widget.collapsed && !_expanded) {
      // Lay out the open tile before scrolling. An expansion animation would
      // clamp the scroll extent to the closed header at the end of the pane.
      setState(() {
        _tileKey = UniqueKey();
        _expanded = true;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focus.requestFocus();
      Scrollable.ensureVisible(
        context,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
      );
    });
  }

  Widget _body(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: widget.section.buildChildren(),
  );

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    child: widget.collapsed
        ? ExpansionTile(
            key: _tileKey,
            initiallyExpanded: _expanded,
            onExpansionChanged: (open) => _expanded = open,
            tilePadding: EdgeInsets.zero,
            title: Text(widget.section.title),
            // ExpansionTile mounts this builder only when the body opens.
            children: [Builder(builder: _body)],
          )
        : _body(context),
  );
}

/// Stable section IDs keep preferences independent of language and edition.
/// Sections absent for a particular selection keep their previous settings.
class StudySections extends StatefulWidget {
  const StudySections(this.scope, this.sections, {super.key, this.focused = false, this.first});
  final String scope;
  final List<StudySection> sections;
  final bool focused;
  final String? first;

  @override
  State<StudySections> createState() => _StudySectionsState();
}

typedef _Target = (StudyPreset, String, String, String);

class _StudySectionsState extends State<StudySections> {
  final _targets = <_Target, GlobalKey<_SectionBodyState>>{};

  @override
  Widget build(BuildContext context) {
    final StudySections(:scope, :sections, :focused, :first) = widget;
    final shelf = ShelfScope.of(context);

    final available = {
      for (final section in sections)
        if (section.isAvailable) section.id: section,
    };
    Map<String, String> layout(StudyPreset preset) {
      final saved = shelf.studyLayouts[preset.key(scope)];
      return {
        for (final id in {
          ...?saved?.keys,
          if (preset == StudyPreset.automatic) ?first,
          ...preset.priority(scope),
          ...available.keys,
        })
          if (available[id] case final section?)
            id: saved?[id] ?? (section.collapsed || preset.compact(scope, id) ? 'closed' : 'open'),
      };
    }

    final active = layout(shelf.studyPreset);
    final ids = active.keys;
    if (focused) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in sections)
            if (s.isAvailable) ...s.buildChildren(),
        ],
      );
    }
    if (ids.isEmpty) return const SizedBox.shrink();

    Future<void> customize() async {
      var preset = shelf.studyPreset;
      var order = [...ids];
      var modes = {...active};
      // Switching presets previews the saved order without changing settings.
      final drafts = <StudyPreset, Map<String, String>>{};
      void remember() {
        drafts[preset] = {for (final id in order) id: modes[id]!};
      }

      final result = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) {
            void move(int i, int delta) => refresh(() {
              order.insert(i + delta, order.removeAt(i));
              remember();
            });
            final stacked =
                MediaQuery.sizeOf(context).width < 400 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;

            Widget controls(int i, String id) {
              final title = available[id]!.title;
              final display = Semantics(
                label: title,
                child: DropdownButton<String>(
                  value: modes[id],
                  isExpanded: true,
                  itemHeight: null,
                  items: [
                    DropdownMenuItem(value: 'open', child: Text(tr('Expanded'))),
                    DropdownMenuItem(value: 'closed', child: Text(tr('Collapsed'))),
                    DropdownMenuItem(value: 'hidden', child: Text(tr('Hidden'))),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    refresh(() {
                      modes[id] = v;
                      remember();
                    });
                  },
                ),
              );
              final arrows = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: title,
                    child: IconButton(
                      tooltip: tr('Move up'),
                      icon: const Icon(Icons.arrow_upward),
                      onPressed: i == 0 ? null : () => move(i, -1),
                    ),
                  ),
                  Semantics(
                    label: title,
                    child: IconButton(
                      tooltip: tr('Move down'),
                      icon: const Icon(Icons.arrow_downward),
                      onPressed: i == order.length - 1 ? null : () => move(i, 1),
                    ),
                  ),
                ],
              );
              return stacked
                  ? Column(crossAxisAlignment: CrossAxisAlignment.end, children: [display, arrows])
                  : Row(
                      children: [
                        Expanded(child: display),
                        arrows,
                      ],
                    );
            }

            return AlertDialog(
              scrollable: true,
              title: Text(tr('Customize study pane')),
              insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
              content: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<StudyPreset>(
                      decoration: InputDecoration(labelText: tr('Study preset')),
                      initialValue: preset,
                      isDense: false,
                      itemHeight: null,
                      isExpanded: true,
                      items: [
                        for (final p in StudyPreset.values)
                          DropdownMenuItem(value: p, child: Text(_name(p))),
                      ],
                      onChanged: (p) {
                        if (p == null || p == preset) return;
                        refresh(() {
                          preset = p;
                          modes = {...(drafts[p] ?? layout(p))};
                          order = modes.keys.toList();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    for (final (i, id) in order.indexed)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(available[id]!.title, style: Theme.of(context).textTheme.titleSmall),
                          controls(i, id),
                        ],
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, 'reset'),
                  child: Text(tr('Reset')),
                ),
                TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
                FilledButton(
                  onPressed: () => Navigator.pop(context, 'save'),
                  child: Text(tr('Save')),
                ),
              ],
            );
          },
        ),
      );
      if (result == null) return;
      shelf.studyPreset = preset;
      if (result == 'reset') {
        shelf.studyLayouts.remove(preset.key(scope));
      } else {
        for (final entry in drafts.entries) {
          final key = entry.key.key(scope);
          final saved = shelf.studyLayouts[key] ?? const <String, String>{};
          final replacements = entry.value.keys.iterator;
          shelf.studyLayouts[key] = {
            for (final key in {...saved.keys, ...ids})
              if (!available.containsKey(key))
                key: saved[key]!
              else if (replacements.moveNext())
                replacements.current: entry.value[replacements.current]!,
          };
        }
      }
      await shelf.saveSettings();
    }

    final visible = {
      for (final id in ids)
        if (active[id] != 'hidden') id: (shelf.studyPreset, scope, id, active[id]!),
    };
    _targets.removeWhere((key, _) => visible[key.$3] != key);
    for (final key in visible.values) {
      _targets.putIfAbsent(key, () => GlobalKey<_SectionBodyState>());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (visible.length > 1)
              PopupMenuButton<_Target>(
                tooltip: tr('Go to study section'),
                icon: const Icon(Icons.format_list_bulleted, size: 20),
                onSelected: (key) => _targets[key]?.currentState?.reveal(),
                itemBuilder: (_) => [
                  for (final entry in visible.entries)
                    PopupMenuItem(value: entry.value, child: Text(available[entry.key]!.title)),
                ],
              ),
            IconButton(
              tooltip: tr('Customize study pane'),
              icon: const Icon(Icons.tune, size: 20),
              onPressed: customize,
            ),
          ],
        ),
        for (final entry in visible.entries)
          _SectionBody(
            available[entry.key]!,
            active[entry.key] == 'closed',
            key: _targets[entry.value]!,
          ),
      ],
    );
  }
}
