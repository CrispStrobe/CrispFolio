import 'package:folio_import/folio_import.dart' show CatalogueEntry, localQuranSource;
import 'package:material_ui/material_ui.dart';

import '../data/catalogue_cache.dart';
import '../words/words.dart';

/// Search metadata without fetching any text. Restricted editions open a file picker.
Future<CatalogueEntry?> findScriptureEdition(BuildContext context, List<CatalogueEntry> entries) {
  var query = '';
  return showDialog<CatalogueEntry>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final found = entries.where((entry) {
          final info = cachedEntryInfo(entry);
          return [
            info.id,
            ?info.author,
            info.shownTitle,
            ?info.shownEdition,
            info.language,
            trLanguage(info.language),
          ].join(' ').toLowerCase().contains(query);
        }).toList();
        return AlertDialog(
          title: Text(tr('Find editions')),
          content: SizedBox(
            width: 440,
            height: 480,
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: tr('Search'),
                  ),
                  onChanged: (text) => update(() => query = text.trim().toLowerCase()),
                ),
                if (found.isEmpty)
                  Expanded(child: Center(child: Text(tr('Nothing found'))))
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: found.length,
                      itemBuilder: (_, index) {
                        final entry = found[index], info = cachedEntryInfo(entry);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(info.shownTitle),
                          subtitle: Text(
                            [
                              trLanguage(info.language),
                              ?info.shownEdition,
                              if (info.shownEdition == null) ?info.author,
                              info.licence.name,
                            ].join(' · '),
                          ),
                          trailing: localQuranSource(info.id) != null
                              ? Icon(Icons.file_open_outlined, semanticLabel: tr('Open local file'))
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.download,
                                      semanticLabel: tr('Download {0}', [info.shownTitle]),
                                    ),
                                    Text(
                                      decimal(entry.size),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                          onTap: () => Navigator.pop(context, entry),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel')))],
        );
      },
    ),
  );
}
