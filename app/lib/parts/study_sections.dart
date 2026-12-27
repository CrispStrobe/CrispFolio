import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';

class StudySection {
  const StudySection(this.id, this.title, this.children, {this.collapsed = false});
  final String id, title;
  final List<Widget> children;
  final bool collapsed;
}

/// Stable section IDs keep preferences independent of language and edition.
/// Sections absent for a particular selection keep their previous settings.
class StudySections extends StatelessWidget {
  const StudySections(this.scope, this.sections, {super.key, this.focused = false});
  final String scope;
  final List<StudySection> sections;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final saved = shelf.studyLayouts[scope] ?? const <String, String>{};
    final available = {
      for (final section in sections)
        if (section.children.isNotEmpty) section.id: section,
    };
    final ids = {...saved.keys.where(available.containsKey), ...available.keys}.toList();
    String mode(String id) => saved[id] ?? (available[id]!.collapsed ? 'closed' : 'open');
    if (focused) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final s in sections) ...s.children],
      );
    }
    if (ids.isEmpty) return const SizedBox.shrink();

    Future<void> customize() async {
      final order = [...ids];
      final modes = {for (final id in ids) id: mode(id)};
      final result = await showDialog<String>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, refresh) {
            void move(int i, int delta) =>
                refresh(() => order.insert(i + delta, order.removeAt(i)));
            return AlertDialog(
              title: Text(tr('Customize study pane')),
              insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, id) in order.indexed)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              available[id]!.title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButton<String>(
                                    value: modes[id],
                                    isExpanded: true,
                                    items: [
                                      DropdownMenuItem(value: 'open', child: Text(tr('Expanded'))),
                                      DropdownMenuItem(
                                        value: 'closed',
                                        child: Text(tr('Collapsed')),
                                      ),
                                      DropdownMenuItem(value: 'hidden', child: Text(tr('Hidden'))),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) refresh(() => modes[id] = v);
                                    },
                                  ),
                                ),
                                IconButton(
                                  tooltip: tr('Move up'),
                                  icon: const Icon(Icons.arrow_upward),
                                  onPressed: i == 0 ? null : () => move(i, -1),
                                ),
                                IconButton(
                                  tooltip: tr('Move down'),
                                  icon: const Icon(Icons.arrow_downward),
                                  onPressed: i == order.length - 1 ? null : () => move(i, 1),
                                ),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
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
      if (result == 'reset') {
        shelf.studyLayouts.remove(scope);
      } else {
        final replacements = order.iterator;
        shelf.studyLayouts[scope] = {
          for (final key in {...saved.keys, ...ids})
            if (!available.containsKey(key))
              key: saved[key]!
            else if (replacements.moveNext())
              replacements.current: modes[replacements.current]!,
        };
      }
      await shelf.saveSettings();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: tr('Customize study pane'),
            icon: const Icon(Icons.tune, size: 18),
            onPressed: customize,
          ),
        ),
        for (final id in ids)
          if (mode(id) != 'hidden')
            KeyedSubtree(
              key: ValueKey((scope, id, mode(id))),
              child: mode(id) == 'closed'
                  ? ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(available[id]!.title),
                      children: available[id]!.children,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: available[id]!.children,
                    ),
            ),
      ],
    );
  }
}
