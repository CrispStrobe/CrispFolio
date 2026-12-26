part of '../reader_page.dart';

/// Everything that is not needed at every step of reading, behind one button:
/// translating by machine, tools for the text, its files, and the settings.
class _ReaderMenu extends StatelessWidget {
  const _ReaderMenu(this.groups);

  /// What there is for this text, with a line between the groups.
  final List<List<(IconData, String, VoidCallback)>> groups;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: tr('Menu'),
    icon: const Icon(Icons.menu),
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      for (final (i, group) in groups.indexed) ...[
        if (i > 0) const PopupMenuDivider(),
        for (final (icon, label, action) in group)
          PopupMenuItem(
            value: action,
            height: 40,
            child: Row(
              children: [
                SizedBox(width: 32, child: Icon(icon, size: 18)),
                Expanded(child: Text(label)),
              ],
            ),
          ),
      ],
    ],
  );
}
