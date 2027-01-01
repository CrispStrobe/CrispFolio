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

/// Resolve once before opening so older packs can omit missing documents.
Future<int?> showCouncilGuide(BuildContext context, int? Function(String) resolve) {
  final entries = [
    for (final (date, name, document, ref) in _councils)
      if (resolve(ref) case final int passage) (date, name, document, passage),
  ];
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Seven ecumenical councils')),
      content: entries.isEmpty
          ? Text(tr('No matching passages in this edition.'))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (date, name, document, passage) in entries)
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
  );
}
