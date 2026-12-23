import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/offers.dart';
import '../theme.dart';
import 'export_page.dart';
import 'import_page.dart';
import 'reader_page.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final texts = [
      for (final i in shelf.items)
        if (const {'bible', 'plain'}.contains(i.info.references)) i,
    ];
    final aids = [
      for (final i in shelf.items)
        if (!texts.contains(i)) i,
    ];
    final offered = [
      for (final e in catalogue)
        if (!shelf.has(e.info().id)) e,
    ];
    return PageFrame(
      title: 'CrispFolio',
      actions: [
        TextButton.icon(
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ImportPage())),
          icon: const Icon(Icons.file_open_outlined),
          label: const Text('Open files'),
        ),
        const SizedBox(width: 8),
      ],
      children: [
        if (texts.isEmpty)
          const Message(
            'No texts yet. Download one below, or open a TEI, TUSTEP or plain text file of your own. '
            'Texts stay on this device and can be read offline.',
            icon: Icons.menu_book_outlined,
          ),
        for (final i in texts) _TextTile(i),
        if (aids.isNotEmpty) const SectionTitle('Dictionaries and notes'),
        for (final i in aids) _AidTile(i.info),
        for (final (title, aids) in [
          ('Texts to download', false),
          ('Dictionaries and notes to download', true),
        ])
          if ([
                for (final e in offered)
                  if (isText(e.info()) != aids) e,
              ]
              case final some when some.isNotEmpty) ...[
            SectionTitle(title),
            for (final e in some) _OfferTile(e),
          ],
      ],
    );
  }
}

String _describe(PackInfo i) => [?i.author, ?i.edition].join(' · ');

class _TextTile extends StatelessWidget {
  const _TextTile(this.item);

  final ShelfItem item;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = item.info;
    final theme = Theme.of(context);
    final place = shelf.places[info.id];
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => openReader(context, info.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.incipit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                      style: readingStyle(context, info.language, 25),
                    ),
                    Text(info.title, style: theme.textTheme.titleMedium),
                    if (_describe(info).isNotEmpty)
                      Text(_describe(info), style: theme.textTheme.bodySmall),
                    if (place != null)
                      Text(
                        'Continue at ${displayRef(place, info.references)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _TextMenu(info, item: item),
      ],
    );
  }
}

class _AidTile extends StatelessWidget {
  const _AidTile(this.info);

  final PackInfo info;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(info.title),
    subtitle: _describe(info).isEmpty ? null : Text(_describe(info)),
    trailing: _TextMenu(info),
  );
}

class _TextMenu extends StatelessWidget {
  const _TextMenu(this.info, {this.item});

  final PackInfo info;

  /// Null for dictionaries.
  final ShelfItem? item;

  Future<void> _findLemmas(BuildContext context) async {
    final shelf = ShelfScope.of(context), notices = shelf.notices;
    try {
      await notices.during(
        'Finding the dictionary forms of ${info.title}',
        shelf.findLemmas(info.id),
      );
      notices.say('${info.title} can now be searched by dictionary form');
    } catch (e) {
      notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: 'More about ${info.title}',
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: () => showAbout(context, info, words: item?.words),
        child: const Text('Source and licence'),
      ),
      if (item != null && ShelfScope.of(context).canFindLemmas(item!))
        PopupMenuItem(
          value: () => _findLemmas(context),
          child: const Text('Find dictionary forms'),
        ),
      if (item != null)
        PopupMenuItem(
          value: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ExportPage(info))),
          child: const Text('Save as a file…'),
        ),
      PopupMenuItem(value: () => _remove(context), child: const Text('Remove')),
    ],
  );

  Future<void> _remove(BuildContext context) async {
    final shelf = ShelfScope.of(context);
    final offered = catalogue.any((e) => e.info().id == info.id);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${info.title}?'),
        content: Text(
          offered
              ? 'You can download it again at any time.'
              : 'It was made from your own file. To get it back you need that file.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );
    if (sure == true) await shelf.remove(info.id);
  }
}

/// Everything known about a text and the terms it comes with.
Future<void> showAbout(BuildContext context, PackInfo info, {int? words}) => showDialog<void>(
  context: context,
  builder: (context) {
    final theme = Theme.of(context).textTheme;
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.bodySmall),
          SelectableText(value, style: theme.bodyMedium),
        ],
      ),
    );
    return AlertDialog(
      title: Text(info.title),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (info.author case final a?) line('Author', a),
              if (info.edition case final e?) line('Edition', e),
              line('Licence', info.licence.name),
              line('Credit', info.attribution),
              line('Source', info.source),
              if (words != null) line('Words', '$words'),
              for (final n in info.notes) line('Please note', n),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  },
);

class _OfferTile extends StatelessWidget {
  const _OfferTile(this.entry);

  final CatalogueEntry entry;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = entry.info();
    final received = shelf.downloads[info.id];
    final loaded = (received ?? 0) / 1e6;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => showAbout(context, info),
      title: Text(info.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_describe(info).isNotEmpty) Text(_describe(info)),
          Text('${info.licence.name} · ${entry.megabytes} MB'),
          if (received != null) ...[
            const SizedBox(height: 8),
            // The size is approximate, so the end of it is left open.
            LinearProgressIndicator(
              value: loaded >= entry.megabytes * 0.98 ? null : loaded / entry.megabytes,
              semanticsLabel: 'Downloading ${info.title}',
            ),
            const SizedBox(height: 4),
            Text(
              loaded >= entry.megabytes * 0.98
                  ? 'Preparing for reading and search'
                  : '${loaded.round()} of ${entry.megabytes} MB',
            ),
          ],
        ],
      ),
      trailing: received != null
          ? null
          : IconButton.filledTonal(
              tooltip: 'Download ${info.title}',
              icon: const Icon(Icons.download),
              onPressed: () => getEntry(shelf, entry),
            ),
    );
  }
}
