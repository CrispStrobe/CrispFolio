import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/language_menu.dart';
import '../parts/offers.dart';
import '../theme.dart';
import '../words/words.dart';
import 'authors_page.dart';
import 'collections_page.dart';
import 'export_page.dart';
import 'import_page.dart';
import 'marks_page.dart';
import 'medieval_sources_page.dart';
import 'reader_page.dart';
import 'search_all_page.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _field = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  static bool _matches(PackInfo info, String query) {
    final q = query.trim();
    if (q.isEmpty) return true;
    final sign = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
    String plain(String s) => ' ${fold(s, 'la').replaceAll(sign, ' ')}';
    final words = [
      for (final w in plain(q).split(' '))
        if (w.isNotEmpty) ' $w',
    ];
    final hay = plain(
      '${info.author ?? ''} ${info.title} ${info.shownTitle} '
      '${info.edition ?? ''} ${info.shownEdition ?? ''} '
      '${info.id} ${info.language} ${trLanguage(info.language)}',
    );
    return words.every(hay.contains);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final q = _query.trim();
    final allTexts = [
      for (final i in shelf.items)
        if (const {'bible', 'plain'}.contains(i.info.references)) i,
    ];
    final texts = [
      for (final i in allTexts)
        if (_matches(i.info, q)) i,
    ];
    final aids = [
      for (final i in shelf.items)
        if (!allTexts.contains(i) && _matches(i.info, q)) i,
    ];
    final offered = [
      for (final e in catalogue)
        if (!shelf.has(e.info().id) &&
            (!storeBuild || e.info().licence.storeSafe) &&
            {shelf.activeLanguage, 'de', 'en', ...shelf.readers}.contains(explainsIn(e.info())) &&
            _matches(e.info(), q))
          e,
    ];
    void openFiles() =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ImportPage()));
    return PageFrame(
      title: 'CrispFolio',
      actions: [
        if (MediaQuery.sizeOf(context).width >= 600) const LanguageMenu(),
        // In French the words leave no room for the title on a narrower phone.
        BarAction(
          label: tr('Open files'),
          icon: Icons.file_open_outlined,
          onPressed: openFiles,
          room: 360,
        ),
        const SizedBox(width: 8),
      ],
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: _field,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: tr('Filter library or search sources'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: q.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('Clear'),
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _field.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        if (q.isNotEmpty) ...[
          if (allTexts.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.manage_search),
              title: Text(tr('Search inside all texts for "{0}"', [q])),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final route = MaterialPageRoute<void>(
                  builder: (_) => SearchAllPage(initialQuery: q),
                );
                unawaited(Navigator.of(context).push(route));
              },
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.travel_explore),
            title: Text(tr('Search collections for "{0}"', [q])),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final route = MaterialPageRoute<void>(
                builder: (_) => CollectionsPage(initialQuery: q, byAuthor: true),
              );
              unawaited(Navigator.of(context).push(route));
            },
          ),
        ],
        if (allTexts.isEmpty && q.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(tr('No texts installed yet.'))),
                IconButton(
                  tooltip: tr('Help'),
                  icon: const Icon(Icons.info_outline, size: 20),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(tr('Library')),
                      content: Text(
                        tr(
                          'Download a text below or open a local TEI, TUSTEP or plain-text file. '
                          'All texts stay on this device for offline reading.',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(tr('Close')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final group in Corpus.of(texts, (i) => factsOf(i.info), once: true).authors) ...[
          if (group.author.isNotEmpty) SectionTitle(shownAuthor(group.author)),
          for (final work in group.works) _WorkTiles(work),
        ],
        if (q.isEmpty && shelf.marks.isNotEmpty) const MarksTile(),
        if (aids.isNotEmpty) SectionTitle(tr('Dictionaries and notes')),
        for (final i in aids) _AidTile(i.info),
        if (q.isEmpty) ...[
          SectionTitle(tr('Browse')),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_search_outlined),
            title: Text(tr('Browse by author and work')),
            subtitle: Text(tr('Editions and translations grouped by author, work, and language')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final route = MaterialPageRoute<void>(
                builder: (_) => const CollectionsPage(byAuthor: true),
              );
              unawaited(Navigator.of(context).push(route));
            },
          ),
          const CollectionsTile(),
          const MedievalSourcesTile(),
        ],
        for (final (title, aids) in [
          (tr('Texts to download'), false),
          (tr('Dictionaries and notes to download'), true),
        ])
          if ([
                for (final e in offered)
                  if (isText(e.info()) != aids) e,
              ]
              case final some when some.isNotEmpty) ...[
            SectionTitle(title),
            for (final e in some) OfferTile(e),
          ],
      ],
    );
  }
}

/// The installed texts of a work. Where there are several, its title stands once
/// above them, and leads to all that there are.
class _WorkTiles extends StatelessWidget {
  const _WorkTiles(this.work);

  final WorkGroup<ShelfItem> work;

  @override
  Widget build(BuildContext context) {
    final texts = work.variants;
    final tiles = [for (final item in texts) _TextTile(item)];
    // Bibles are works of their own to their readers, and what was made of a
    // text belongs to it.
    final own = {for (final item in texts) basePackId(item.info.id)};
    if (own.length < 2 || work.title == work.author) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: tiles);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            work.book == null ? trTitle(work.title) : bookName(work.book!, language: appLanguage),
          ),
          subtitle: Text([for (final l in work.languages) trLanguage(l.language)].join(', ')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => unawaited(openWork(context, texts.first.info)),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: tiles),
        ),
      ],
    );
  }
}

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
                    Text(info.shownTitle, style: theme.textTheme.titleMedium),
                    if (describe(info).isNotEmpty)
                      Text(describe(info), style: theme.textTheme.bodySmall),
                    if (place != null)
                      Text(
                        tr('Continue at {0}', [shownRef(place, info.references)]),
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
        IconButton(
          tooltip: tr('Technical metadata'),
          icon: const Icon(Icons.info_outline, size: 20),
          onPressed: () => showAbout(context, info, words: item.words),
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
    title: Text(info.shownTitle),
    subtitle: describe(info).isEmpty ? null : Text(describe(info)),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: tr('Technical metadata'),
          icon: const Icon(Icons.info_outline, size: 20),
          onPressed: () => showAbout(context, info),
        ),
        _TextMenu(info),
      ],
    ),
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
        tr('Finding the dictionary forms of {0}', [info.shownTitle]),
        shelf.findLemmas(info.id),
      );
      notices.say(tr('{0} can now be searched by dictionary form', [info.shownTitle]));
    } catch (e) {
      notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _correct(BuildContext context) async {
    final shelf = ShelfScope.of(context), notices = shelf.notices;
    try {
      final words = await notices.during(
        tr('Correcting misread words in {0}', [info.shownTitle]),
        shelf.correct(info.id),
      );
      notices.say(
        tr('{0} words corrected. The corrected text stands beside the old one.', [grouped(words)]),
      );
    } catch (e) {
      notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _writeOut(BuildContext context) async {
    final shelf = ShelfScope.of(context), notices = shelf.notices;
    try {
      final words = await notices.during(
        tr('Writing out the abbreviations in {0}', [info.shownTitle]),
        shelf.writeOut(info.id),
      );
      notices.say(
        tr('{0} words written out. “Edition text” in the reader shows them or the print.', [
          grouped(words),
        ]),
      );
    } catch (e) {
      notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
    tooltip: tr('More about {0}', [info.shownTitle]),
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: () => showAbout(context, info, words: item?.words),
        child: Text(tr('Source and licence')),
      ),
      if (item != null)
        PopupMenuItem(
          value: () => unawaited(openWork(context, info)),
          child: Text(tr('Translations and other editions')),
        ),
      if (item != null && ShelfScope.of(context).canFindLemmas(item!))
        PopupMenuItem(value: () => _findLemmas(context), child: Text(tr('Find dictionary forms'))),
      if (item != null && ShelfScope.of(context).canCorrect(item!))
        PopupMenuItem(value: () => _correct(context), child: Text(tr('Correct misread words'))),
      if (item != null && ShelfScope.of(context).canWriteOut(item!))
        PopupMenuItem(value: () => _writeOut(context), child: Text(tr('Write out abbreviations'))),
      if (item != null)
        PopupMenuItem(
          value: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ExportPage(info))),
          child: Text(tr('Save as a file…')),
        ),
      PopupMenuItem(value: () => _remove(context), child: Text(tr('Remove'))),
    ],
  );

  Future<void> _remove(BuildContext context) async {
    final shelf = ShelfScope.of(context);
    final offered = await findEntry(info.id) != null;
    if (!context.mounted) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Remove {0}?', [info.shownTitle])),
        content: Text(
          offered
              ? tr('You can download it again at any time.')
              : tr('It was made from your own file. To get it back you need that file.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Keep'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Remove'))),
        ],
      ),
    );
    if (sure == true) await shelf.remove(info.id);
  }
}
