import 'package:folio_core/folio_core.dart' show PackInfo;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../data/study_preset.dart';
import '../words/words.dart';
import 'common.dart' show SectionTitle;

String _name(StudyPreset preset) => switch (preset) {
  StudyPreset.automatic => tr('Follow the text'),
  StudyPreset.biblical => tr('Biblical studies'),
  StudyPreset.quranic => tr('Quranic studies'),
  StudyPreset.classical => tr('Classical philology'),
  StudyPreset.historical => tr('Historical texts'),
  StudyPreset.manuscript => tr('Manuscript research'),
};

class StudySection {
  const StudySection(
    this.id,
    this.title,
    this.children, {
    this.collapsed = false,
    this.disclosure = false,
    this.actions = const [],
  }) : _builder = null,
       _available = null;

  /// Defers constructing [children] until this section is visible or expanded,
  /// while keeping it registered in the customize dialog when [available].
  const StudySection.lazy(
    this.id,
    this.title, {
    required bool this._available,
    required List<Widget> Function() this._builder,
    this.collapsed = false,
    this.disclosure = false,
    this.actions = const [],
  }) : children = const [];

  final String id, title;
  final List<Widget> children;
  final List<Widget> Function()? _builder;
  final bool? _available;
  final bool collapsed;

  /// Keep an interactive heading even when expanded by default.
  final bool disclosure;
  final List<Widget> actions;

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
  late bool _expanded = !widget.collapsed;

  @override
  void didUpdateWidget(_SectionBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.collapsed != oldWidget.collapsed ||
        widget.section.disclosure != oldWidget.section.disclosure) {
      _expanded = !widget.collapsed;
      _tileKey = UniqueKey();
    }
  }

  final _focus = FocusNode(skipTraversal: true);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void reveal() {
    if (!_expanded) {
      // Lay out the open tile before scrolling. An expansion animation would
      // clamp the scroll extent to the closed header at the end of the pane.
      setState(() {
        _tileKey = UniqueKey();
        _expanded = true;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => focusAndScroll());
  }

  void focusAndScroll() {
    if (!mounted) return;
    _focus.requestFocus();
    Scrollable.ensureVisible(
      context,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
    );
  }

  Widget _body(BuildContext context) {
    final children = widget.section.buildChildren();
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    // A tile already has a heading, and many aids start with their own.
    // Keep all buttons and source labels individually accessible.
    final first = children.firstOrNull;
    if (widget.collapsed ||
        widget.section.disclosure ||
        first is SectionTitle && first.text == widget.section.title) {
      return body;
    }
    return Semantics(
      container: true,
      header: true,
      label: widget.section.title,
      explicitChildNodes: true,
      child: body,
    );
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    child: widget.collapsed || widget.section.disclosure
        ? ExpansionTile(
            key: _tileKey,
            initiallyExpanded: _expanded,
            onExpansionChanged: (open) => setState(() => _expanded = open),
            tilePadding: EdgeInsets.zero,
            dense: widget.section.disclosure,
            title: Row(
              children: [
                Expanded(child: Semantics(header: true, child: Text(widget.section.title))),
                if (_expanded) ...widget.section.actions,
              ],
            ),
            // ExpansionTile mounts this builder only when the body opens.
            children: [Builder(builder: _body)],
          )
        : _body(context),
  );
}

/// Stable section IDs keep preferences independent of language and edition.
/// Sections absent for a particular selection keep their previous settings.
class StudySections extends StatefulWidget {
  const StudySections(
    this.scope,
    this.sections, {
    super.key,
    this.focused = false,
    this.first,
    this.header,
    this.sourceLanguage,
    this.dictionaries = const [],
    this.introduction = const [],
  });
  final String scope;
  final List<StudySection> sections;
  final bool focused;
  final String? first;
  final String? sourceLanguage;
  final List<PackInfo> dictionaries;

  /// Keep the selection and its tools together, even with no visible sections.
  final Widget? header;
  final List<Widget> introduction;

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
    if (focused || ids.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?widget.header,
          ...widget.introduction,
          for (final s in sections)
            if (s.isAvailable) ...s.buildChildren(),
        ],
      );
    }

    Future<void> customize() async {
      var preset = shelf.studyPreset;
      var order = [...ids];
      var modes = {...active};
      String? moved;
      final dictionaries = [...widget.dictionaries];
      final readers = [...shelf.readers];
      var changed = false;
      final source = widget.sourceLanguage;
      // Switching presets previews the saved order without changing settings.
      final drafts = <StudyPreset, Map<String, String>>{};
      void remember() {
        drafts[preset] = {for (final id in order) id: modes[id]!};
      }

      final result = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) {
            void move(BuildContext row, int i, int delta) {
              refresh(() {
                moved = order[i];
                order.insert(i + delta, order.removeAt(i));
                remember();
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (row.mounted) Scrollable.ensureVisible(row, alignment: 0.5);
              });
            }

            Widget priorities<T>(
              String title,
              List<T> values,
              String Function(T) label, {
              bool dictionary = false,
            }) => ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(title),
              children: [
                for (final (i, value) in values.indexed)
                  Row(
                    children: [
                      Expanded(child: Text(label(value))),
                      for (final delta in [-1, 1])
                        IconButton(
                          key: ValueKey((title, i, delta)),
                          tooltip: tr(delta < 0 ? 'Move up' : 'Move down'),
                          icon: Icon(
                            delta < 0 ? Icons.arrow_upward : Icons.arrow_downward,
                            size: 18,
                          ),
                          onPressed: i + delta < 0 || i + delta >= values.length
                              ? null
                              : () => refresh(() {
                                  values.insert(i + delta, values.removeAt(i));
                                  if (dictionary) changed = true;
                                }),
                        ),
                    ],
                  ),
              ],
            );
            final stacked =
                MediaQuery.sizeOf(context).width < 400 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;

            Widget controls(BuildContext row, int i, String id) {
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
                      onPressed: i == 0 ? null : () => move(row, i, -1),
                    ),
                  ),
                  Semantics(
                    label: title,
                    child: IconButton(
                      tooltip: tr('Move down'),
                      icon: const Icon(Icons.arrow_downward),
                      onPressed: i == order.length - 1 ? null : () => move(row, i, 1),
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
                          moved = null;
                          modes = {...(drafts[p] ?? layout(p))};
                          order = modes.keys.toList();
                        });
                      },
                    ),
                    if (source != null) ...[
                      if (dictionaries.length > 1)
                        priorities(
                          tr('Dictionary order'),
                          dictionaries,
                          (p) => p.dictionaryCredit,
                          dictionary: true,
                        ),
                      if (readers.length > 1)
                        priorities(
                          tr('Translation languages'),
                          readers,
                          (code) => readerLanguages[code] ?? trLanguage(code),
                        ),
                    ],
                    const SizedBox(height: 12),
                    for (final (i, id) in order.indexed)
                      Builder(
                        key: ValueKey((preset, id)),
                        builder: (row) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              liveRegion: moved == id,
                              value: tr('{0} of {1}', [i + 1, order.length]),
                              child: Text(
                                available[id]!.title,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            controls(row, i, id),
                          ],
                        ),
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
        if (source != null) shelf.dictionaryOrders.remove(source);
      } else {
        if (source != null) {
          if (changed) shelf.dictionaryOrders[source] = [for (final d in dictionaries) d.id];
          if (readers.isNotEmpty) shelf.readers = readers;
        }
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
    final hidden = [
      for (final id in ids)
        if (active[id] == 'hidden') id,
    ];
    final current = shelf.studyPreset;

    Future<void> restore(String id) async {
      if (!mounted || current != shelf.studyPreset || scope != widget.scope) return;
      if (!widget.sections.any((s) => s.id == id && s.isAvailable)) return;
      final key = current.key(scope);
      final saved = shelf.studyLayouts[key];
      if (saved == null || saved[id] != 'hidden') return;
      // Preserve the saved slot, including unavailable sections, and do not
      // instantiate other hidden bodies just to offer their names.
      shelf.studyLayouts[key] = {...saved, id: 'open'};
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _targets[(current, scope, id, 'open')]?.currentState?.focusAndScroll();
      });
      await shelf.saveSettings();
    }

    _targets.removeWhere((key, _) => visible[key.$3] != key);
    for (final key in visible.values) {
      _targets.putIfAbsent(key, () => GlobalKey<_SectionBodyState>());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.header != null) Expanded(child: widget.header!),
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
            if (hidden.isNotEmpty)
              Flexible(
                flex: visible.isEmpty ? 1 : 0,
                child: PopupMenuButton<String>(
                  tooltip: tr('Show hidden sections ({0})', [hidden.length]),
                  onSelected: restore,
                  itemBuilder: (_) => [
                    for (final id in hidden)
                      PopupMenuItem(value: id, child: Text(available[id]!.title)),
                  ],
                  icon: visible.isEmpty
                      ? null
                      : Badge.count(
                          count: hidden.length,
                          child: const Icon(Icons.visibility_off_outlined, size: 20),
                        ),
                  child: visible.isNotEmpty
                      ? null
                      : ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(tr('Show hidden sections ({0})', [hidden.length])),
                              ),
                              const Icon(Icons.arrow_drop_down),
                            ],
                          ),
                        ),
                ),
              ),
            IconButton(
              tooltip: tr('Customize study pane'),
              icon: const Icon(Icons.tune, size: 20),
              onPressed: customize,
            ),
          ],
        ),
        ...widget.introduction,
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
