import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// NPNF II.14, Schaff XML paragraph IDs. Other synods are interleaved
/// with these seven in the volume, so division numbers are not ordinals.
const _councils = [
  ('325', 'Nicaea I', 'Nicene Creed', 'vii.iii-p7'),
  ('381', 'Constantinople I', 'Creed', 'ix.iii-p6'),
  ('431', 'Ephesus', 'Decree against Nestorius', 'x.xi-p3'),
  ('451', 'Chalcedon', 'Definition of faith', 'xi.xiii-p3'),
  ('553', 'Constantinople II', 'Sentence of the synod', 'xii.vi-p3'),
  ('680–681', 'Constantinople III', 'Definition of faith', 'xiii.x-p3'),
  ('787', 'Nicaea II', 'Decree of the synod', 'xvi.xii-p3'),
];

String _site(String name) => name.replaceFirst(RegExp(r' I+$'), '');

/// Each name, document title and place filter is translated at display time.
Iterable<String> get councilTranslationKeys sync* {
  for (final (_, name, document, _) in _councils) {
    yield name;
    yield document;
    yield _site(name);
  }
}

/// Resolve once before opening so older packs can omit missing documents.
Future<int?> showCouncilGuide(BuildContext context, int? Function(String) resolve) {
  final entries = [
    for (final (date, name, document, ref) in _councils)
      if (resolve(ref) case final int passage) (date, name, document, passage),
  ];
  String period(String date) => '${date[0]}00–${date[0]}99';
  final sites = {for (final entry in entries) _site(entry.$2)};
  final periods = {for (final entry in entries) period(entry.$1)};
  String? selected;
  return showDialog<int>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        title: Text(tr('Seven ecumenical councils')),
        content: entries.isEmpty
            ? Text(tr('No matching passages in this edition.'))
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (entries.length > 1)
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final key in [...sites, ...periods])
                            ChoiceChip(
                              label: Text(sites.contains(key) ? tr(key) : key),
                              selected: selected == key,
                              onSelected: (active) => refresh(() => selected = active ? key : null),
                            ),
                        ],
                      ),
                    for (final (date, name, document, passage) in entries)
                      if (selected == null || _site(name) == selected || period(date) == selected)
                        ListTile(
                          title: Text('$date · ${tr(name)}'),
                          subtitle: Text(tr(document)),
                          onTap: () => Navigator.pop(context, passage),
                        ),
                  ],
                ),
              ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      ),
    ),
  );
}
