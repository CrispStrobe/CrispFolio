import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/offers.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Edition-specific references. Never substitute a different numbering scheme.
class ThematicDossierPage extends StatelessWidget {
  const ThematicDossierPage({super.key});

  @override
  Widget build(BuildContext context) => PageFrame(
    title: tr('Comparative reading topics'),
    children: [
      Text(
        tr(
          'Editorial candidates for shared topics, not claims of historical influence or equivalence.',
        ),
      ),
      for (final topic in thematicDossiers)
        ExpansionTile(
          key: PageStorageKey(topic.id),
          title: Text(trMessage(topic.title)),
          children: [for (final anchor in topic.anchors) _TopicPassage(anchor)],
        ),
    ],
  );
}

class _TopicPassage extends StatelessWidget {
  const _TopicPassage(this.anchor);
  final ThemeAnchor anchor;

  Future<void> _open(BuildContext context, Shelf shelf, CatalogueEntry entry) async {
    final id = anchor.edition;
    try {
      if (!shelf.has(id)) {
        final accepted = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: Text(anchor.ref),
            content: SizedBox(
              width: 460,
              child: OfferTile(
                entry,
                language: true,
                onGet: () => Navigator.pop(dialog, true),
                onRead: () => Navigator.pop(dialog, true),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog), child: Text(tr('Cancel'))),
            ],
          ),
        );
        if (accepted != true || !context.mounted) return;
        if (!shelf.has(id) && !shelf.downloads.containsKey(id)) await getEntry(shelf, entry);
      }
      if (!context.mounted || !shelf.has(id) || ModalRoute.of(context)?.isCurrent == false) return;
      final pack = await shelf.open(id);
      if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
      if (!pack.find(anchor.ref).any((p) => pack.refs[p] == anchor.ref)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Reference not present in the installed edition'))),
        );
        return;
      }
      await openReader(context, id, ref: anchor.ref);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(trMessage(e.toString()))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final entry = entryOf(anchor.edition);
    final info = entry.info();
    final installed = shelf.has(anchor.edition);
    final busy = shelf.downloads.containsKey(anchor.edition);
    final available =
        installed || info.licence.availableInCorpus(forStore: shelf.forStore || storeBuild);
    return ListTile(
      title: Text('${trMessage(anchor.context)} · ${anchor.ref}'),
      subtitle: Text(
        [
          info.shownTitle,
          trMessage(anchor.rationale),
          if (!installed)
            busy ? tr('Downloading {0}', [info.shownTitle]) : tr('Edition not installed'),
        ].join('\n'),
      ),
      trailing: busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator())
          : !available
          ? null
          : Icon(installed ? Icons.chevron_right : Icons.download),
      onTap: busy || !available ? null : () => _open(context, shelf, entry),
    );
  }
}
