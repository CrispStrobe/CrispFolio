import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// A small, independently authored reference index, with no imported text.
class ThematicDossierPage extends StatelessWidget {
  const ThematicDossierPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: tr('Comparative reading topics'),
      children: [
        Text(
          tr(
            'Editorial candidates for shared topics, not claims of historical influence or equivalence.',
          ),
        ),
        for (final topic in thematicDossiers)
          ExpansionTile(
            title: Text(trMessage(topic.title)),
            children: [
              for (final anchor in topic.anchors)
                ListTile(
                  title: Text('${trMessage(anchor.context)} · ${anchor.ref}'),
                  subtitle: Text(
                    '${anchor.edition} · ${trMessage(anchor.rationale)}'
                    '${shelf.has(anchor.edition) ? '' : '\n${tr('Edition not installed')}'}',
                  ),
                  trailing: shelf.has(anchor.edition) ? const Icon(Icons.chevron_right) : null,
                  onTap: !shelf.has(anchor.edition)
                      ? null
                      : () async {
                          try {
                            final pack = await shelf.open(anchor.edition);
                            if (!context.mounted) return;
                            if (!pack.find(anchor.ref).any((p) => pack.refs[p] == anchor.ref)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr('Reference not present in the installed edition'),
                                  ),
                                ),
                              );
                              return;
                            }
                            await openReader(context, anchor.edition, ref: anchor.ref);
                          } catch (e) {
                            if (context.mounted)
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                ),
            ],
          ),
      ],
    );
  }
}
