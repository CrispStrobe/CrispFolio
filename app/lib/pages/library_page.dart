import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/catalogue_cache.dart';
import '../data/corpus.dart';
import '../data/notices.dart';
import '../data/parsha.dart';
import '../data/shelf.dart';
import '../parts/arabic_dictionary.dart';
import '../parts/arabic_filter.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/language_menu.dart';
import '../parts/offers.dart';
import '../theme.dart';
import '../words/words.dart';
import 'authors_page.dart';
import 'collections_page.dart';
import 'export_page.dart' if (dart.library.js_interop) 'export_web.dart';
import 'import_page.dart' if (dart.library.js_interop) 'import_web.dart';
import 'lookup_page.dart' if (dart.library.js_interop) 'lookup_web.dart';
import 'marks_page.dart';
import 'medieval_sources_page.dart';
import 'quran_home_page.dart' if (dart.library.js_interop) 'quran_home_web.dart';
import 'reader_page.dart';
import 'search_all_page.dart';
import 'sessions_page.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibrarySnapshot {
  const _LibrarySnapshot({
    required this.allTexts,
    required this.hasArabic,
    required this.texts,
    required this.recentItems,
    required this.authors,
    required this.otherTexts,
    required this.matchingGroups,
    required this.resourceGroups,
  });

  final List<ShelfItem> allTexts;
  final bool hasArabic;
  final List<ShelfItem> texts;
  final List<ShelfItem> recentItems;
  final List<AuthorGroup<ShelfItem>> authors;
  final List<CatalogueEntry> otherTexts;
  final List<(String, String)> matchingGroups;
  final List<({String title, List<ShelfItem> installed, List<CatalogueEntry> offered})>
  resourceGroups;
}

class _LibraryPageState extends State<LibraryPage> {
  static final _sign = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  final _field = TextEditingController();
  String _query = '';
  ArabicCoverageFilter? _coverage;
  Future<ReaderCatalogue>? _collectionPreview;
  bool? _previewForStore;

  Shelf? _cacheShelf;
  List<ShelfItem>? _cacheItems;
  int _cacheItemsLength = -1;
  List<String>? _cacheRecentTexts;
  List<String>? _cacheReaders;
  bool? _cacheForStore;
  String? _cacheLocale;
  String? _cacheActiveLanguage;
  String? _cacheQuery;
  ArabicCoverageFilter? _cacheCoverage;
  _LibrarySnapshot? _cached;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  static String _plain(String s) => ' ${fold(s, 'la').replaceAll(_sign, ' ')}';

  static List<String> _queryWords(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    return [
      for (final w in _plain(q).split(' '))
        if (w.isNotEmpty) ' $w',
    ];
  }

  static bool _containsQueryWords(String text, List<String> words) {
    if (words.isEmpty) return true;
    final hay = _plain(text);
    return words.every(hay.contains);
  }

  static bool _matchesWords(
    PackInfo info,
    List<String> words,
    Map<String, (String, List<String>)> groups, {
    String? category,
    bool hasCategory = false,
  }) {
    if (words.isEmpty) return true;
    final cat = hasCategory ? category : _category(info);
    return _containsQueryWords(
      [
        info.author,
        info.title,
        info.shownTitle,
        info.edition,
        translatorOfPack(info),
        info.shownEdition,
        info.id,
        info.language,
        trLanguage(info.language),
        cat,
        if (cat == 'hadith') _hadithLabel(info),
        if (cat case final type?) groups[type]?.$1,
      ].nonNulls.join(' '),
      words,
    );
  }

  _LibrarySnapshot _snapshot(Shelf shelf, String locale) {
    final activeLanguage = shelf.activeLanguage;
    if (_cached != null &&
        identical(_cacheShelf, shelf) &&
        identical(_cacheItems, shelf.items) &&
        _cacheItemsLength == shelf.items.length &&
        listEquals(_cacheRecentTexts, shelf.recentTexts) &&
        listEquals(_cacheReaders, shelf.readers) &&
        _cacheForStore == shelf.forStore &&
        _cacheLocale == locale &&
        _cacheActiveLanguage == activeLanguage &&
        _cacheQuery == _query &&
        _cacheCoverage == _coverage) {
      return _cached!;
    }
    final q = _query.trim();
    final queryWords = _queryWords(q);
    final groups = _groups;
    final allTexts = [
      for (final i in shelf.items)
        if (isText(i.info)) i,
    ];
    final hasArabic = allTexts.any((i) => i.info.language == 'ar');
    final texts = [
      for (final i in allTexts)
        if ((_coverage?.matches(i.info.language, basePackId(i.info.id)) ?? true) &&
            _matchesWords(i.info, queryWords, groups))
          i,
    ];
    final aids = [
      for (final i in shelf.items)
        if (_coverage == null && !isText(i.info) && _matchesWords(i.info, queryWords, groups)) i,
    ]..sort((a, b) => a.info.shownTitle.compareTo(b.info.shownTitle));
    final allowedLanguages = {activeLanguage, 'de', 'en', ...shelf.readers};
    final offered = <CatalogueEntry>[];
    for (final e in q.isEmpty ? catalogue : catalogue.followedBy(hadithEditions)) {
      final info = cachedEntryInfo(e);
      if (!(_coverage?.matches(info.language, info.id) ?? true)) continue;
      if (shelf.has(info.id)) continue;
      if ((storeBuild || shelf.forStore) && !info.licence.storeSafe) continue;
      if (q.isEmpty && !allowedLanguages.contains(explainsIn(info))) continue;
      if (!_matchesWords(info, queryWords, groups)) continue;
      offered.add(e);
    }
    final resourceMap = <String, ({List<ShelfItem> installed, List<CatalogueEntry> offered})>{};
    String frame(PackInfo info) => switch (info.references) {
      'lexicon' when _biblicalDictionary(info) =>
        "${tr('Bible dictionaries')} · ${trLanguage(info.language)}",
      'tafsir' => "${tr("Qur'an")} · ${tr('Tafsir')} · ${trLanguage(info.language)}",
      'commentary' => "${tr('Bible')} · ${tr('Study notes')} · ${trLanguage(info.language)}",
      crossReferences => "${tr('Bible')} · ${tr('Cross-references')}",
      _ =>
        '${trLanguage(info.language)} · ${info.references == 'forms' ? tr('Dictionary forms') : tr('Dictionaries')}',
    };
    for (final i in aids) {
      (resourceMap[frame(i.info)] ??= (installed: [], offered: [])).installed.add(i);
    }
    final availableAids = <CatalogueEntry>[];
    final otherTexts = <CatalogueEntry>[];
    for (final e in offered) {
      final info = cachedEntryInfo(e);
      if (!isText(info)) {
        availableAids.add(e);
      } else if (q.isNotEmpty || _category(info) == null) {
        otherTexts.add(e);
      }
    }
    availableAids.sort(_compareEntries);
    otherTexts.sort(_compareEntries);
    for (final e in availableAids) {
      (resourceMap[frame(cachedEntryInfo(e))] ??= (installed: [], offered: [])).offered.add(e);
    }
    final resourceKeys = resourceMap.keys.toList()..sort();
    final resourceGroups = [
      for (final key in resourceKeys)
        (title: key, installed: resourceMap[key]!.installed, offered: resourceMap[key]!.offered),
    ];
    final recent = q.isEmpty ? shelf.recentTexts : const <String>[];
    final recentSet = recent.toSet();
    final recentItems = [
      for (final id in recent)
        if (shelf.itemById(id) case final item?
            when isText(item.info) &&
                (_coverage?.matches(item.info.language, basePackId(item.info.id)) ?? true))
          item,
    ];
    final authors = Corpus.of(
      texts.where((i) => !recentSet.contains(i.info.id)),
      (i) => factsOf(i.info),
      once: true,
    ).authors;
    final matchingGroups = q.isEmpty
        ? const <(String, String)>[]
        : [
            for (final group in groups.entries)
              if (_containsQueryWords('${group.key} ${group.value.$1}', queryWords))
                (group.key, group.value.$1),
          ];
    _cacheShelf = shelf;
    _cacheItems = shelf.items;
    _cacheItemsLength = shelf.items.length;
    _cacheRecentTexts = List.of(shelf.recentTexts);
    _cacheReaders = List.of(shelf.readers);
    _cacheForStore = shelf.forStore;
    _cacheLocale = locale;
    _cacheActiveLanguage = activeLanguage;
    _cacheQuery = _query;
    _cacheCoverage = _coverage;
    return _cached = _LibrarySnapshot(
      allTexts: allTexts,
      hasArabic: hasArabic,
      texts: texts,
      recentItems: recentItems,
      authors: authors,
      otherTexts: otherTexts,
      matchingGroups: matchingGroups,
      resourceGroups: resourceGroups,
    );
  }

  Future<ReaderCatalogue> _previewCorpus(Shelf shelf) {
    final restricted = storeBuild || shelf.forStore;
    if (_previewForStore != restricted || _collectionPreview == null) {
      _previewForStore = restricted;
      _collectionPreview = readerCatalogue(shelf);
    }
    return _collectionPreview!;
  }

  Widget _collectionAuthors(Shelf shelf, String query) => FutureBuilder<ReaderCatalogue>(
    future: _previewCorpus(shelf),
    builder: (context, snapshot) {
      Widget retry() => ListTile(
        title: Text(tr('Some editions could not be loaded.')),
        trailing: TextButton(
          onPressed: () => setState(() => _collectionPreview = null),
          child: Text(tr('Retry')),
        ),
      );
      if (snapshot.data case final result?) {
        final corpus = result.corpus;
        final authority = catalogueSearchAuthority(query);
        bool exact(AuthorGroup<CorpusText> a) => authority == null
            ? plainName(a.author) == plainName(query)
            : matchesCatalogueAuthority(a.author, authority);
        final authors = [
          for (final author in corpus.authors)
            if (author.author.isNotEmpty &&
                (exact(author) || author.matchesName(query, localized: shownAuthor(author.author))))
              if (_coverage == null)
                author
              else
                AuthorGroup<CorpusText>(
                  author: author.author,
                  spellings: author.spellings,
                  works: [
                    for (final work in author.works)
                      if (work.variants.any((t) => _coverage!.matches(t.language, t.id))) work,
                  ],
                ),
        ].where((a) => a.works.isNotEmpty).toList();
        final primary = authors.where(exact).toList();
        if (authors.isEmpty) return result.partial ? retry() : const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(tr('Matching collection authors')),
            for (final author in primary) AuthorTile(author),
            for (final author in authors.where((a) => !exact(a)).take(5)) AuthorTile(author),
            if (result.partial) retry(),
          ],
        );
      }
      return snapshot.hasError ? retry() : const LinearProgressIndicator();
    },
  );

  @override
  Widget build(BuildContext context) {
    final locale = FolioWords.of(context).language;
    final shelf = ShelfScope.of(context);
    final q = _query.trim();
    void searchCollections(String query) {
      if (query.trim().isEmpty) return;
      final route = MaterialPageRoute<void>(
        builder: (_) => CollectionsPage(initialQuery: query.trim(), byAuthor: true),
      );
      unawaited(Navigator.of(context).push(route));
    }

    final snap = _snapshot(shelf, locale);
    final allTexts = snap.allTexts;
    final texts = snap.texts;
    final showArabicDictionaries =
        q.isEmpty ||
        '${tr('Arabic dictionaries and examples')} Arabic ChainBank Camel Morph WordNet Tatoeba العربية'
            .toLowerCase()
            .contains(q.toLowerCase());
    final otherTexts = snap.otherTexts;
    final quranHome = TextButton.icon(
      icon: const Icon(Icons.format_list_numbered, size: 20),
      label: Text(tr('Quran by sura')),
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const QuranHomePage())),
    );
    final browse = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= MediaQuery.textScalerOf(context).scale(270) ? 2 : 1;
        return Wrap(
          children: [
            for (final (label, icon, page, hint) in [
              (
                tr('Religious scriptures and sources'),
                Icons.menu_book_outlined,
                const ScriptureSources(),
                null,
              ),
              (
                tr('Browse by author and work'),
                Icons.person_search_outlined,
                const CollectionsPage(byAuthor: true),
                null,
              ),
              (
                tr('Find a work in the collections'),
                Icons.search,
                const CollectionsPage(),
                tr(
                  'Perseus, GLAUx, church fathers, papyri, inscriptions and more: '
                  'thousands of works, each to be downloaded alone',
                ),
              ),
              (
                tr('Medieval manuscripts and early prints'),
                Icons.auto_stories_outlined,
                const MedievalSourcesPage(),
                tr('Sentences commentaries, Eckhart, Cusanus and mystical theology'),
              ),
            ])
              SizedBox(
                width: width / columns,
                child: Tooltip(
                  message: hint ?? label,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    ),
                    icon: width >= 600 ? Icon(icon, size: 20) : null,
                    label: Text(label),
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
                  ),
                ),
              ),
          ],
        );
      },
    );
    final offers = <Widget>[
      if (otherTexts.isNotEmpty)
        ExpansionTile(
          key: ValueKey(q.isNotEmpty),
          tilePadding: EdgeInsets.zero,
          title: Text(
            q.isEmpty ? tr('Texts to download') : tr('Individual downloads outside collections'),
          ),
          initiallyExpanded: q.isNotEmpty,
          children: [for (final e in otherTexts) OfferTile(e)],
        ),
    ];
    void openFiles() =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ImportPage()));
    return PageFrame(
      title: 'CrispFolio',
      actions: [
        if (MediaQuery.sizeOf(context).width >= 600) const LanguageMenu(),
        const SessionsBarAction(),
        // In French the words leave no room for the title on a narrower phone.
        BarAction(
          label: tr('Open files'),
          icon: Icons.file_open_outlined,
          onPressed: openFiles,
          room: 440,
        ),
        const SizedBox(width: 8),
      ],
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: _field,
            onChanged: (v) => setState(() => _query = v),
            onSubmitted: searchCollections,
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
        if (_coverage != null || snap.hasArabic)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ArabicFilterButton(_coverage, (v) => setState(() => _coverage = v)),
          ),
        if (q.isNotEmpty) ...[
          for (final (key, label) in snap.matchingGroups)
            ListTile(
              title: Text(label),
              leading: const Icon(Icons.menu_book_outlined),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      key == 'quran' ? const QuranHomePage() : ScriptureSources(type: key),
                ),
              ),
            ),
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
            onTap: () => searchCollections(q),
          ),
          if (q.length >= 2 && (kIsWeb || catalogueSearchAuthority(q) != null))
            _collectionAuthors(shelf, q),
        ],
        if (q.isEmpty &&
            (MediaQuery.sizeOf(context).height < 720 ||
                MediaQuery.textScalerOf(context).scale(16) >= 24))
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.explore_outlined),
            title: Text(tr('Browse')),
            subtitle: Text(tr('Religious scriptures and sources')),
            children: [quranHome, browse, ...offers],
          )
        else if (q.isEmpty) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: SectionTitle(tr('Browse'))),
              Flexible(flex: 2, child: quranHome),
            ],
          ),
          browse,
          ...offers,
        ],
        if (q.isEmpty) SectionTitle(tr('Downloaded and recent')),
        for (final item in snap.recentItems) _TextTile(item, _coverage),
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
                          'Download a text or open a local TEI, TUSTEP or plain-text file. '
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
        for (final group in snap.authors) ...[
          if (group.author.isNotEmpty && texts.length > 1) SectionTitle(shownAuthor(group.author)),
          for (final work in group.works) _WorkTiles(work, _coverage),
        ],
        // A broad language query can match hundreds of remote editions.
        // Keep local matches reachable before expanding the download results.
        if (q.isNotEmpty) ...offers,
        if (q.isEmpty && shelf.marks.isNotEmpty) const MarksTile(),
        if (q.isEmpty &&
            (shelf.sessions.sessions.isNotEmpty ||
                shelf.sessions.favoriteAssets.isNotEmpty ||
                shelf.sessions.downloadQueue.isNotEmpty))
          const SessionsTile(),
        if (snap.resourceGroups.isNotEmpty || showArabicDictionaries)
          SectionTitle(tr('Dictionaries and notes')),
        if (showArabicDictionaries)
          ArabicDictionaryDownloads(
            key: ValueKey(('arabic-dictionaries', q.isNotEmpty)),
            expanded: q.isNotEmpty,
          ),
        for (final group in snap.resourceGroups)
          ExpansionTile(
            key: ValueKey((group.title, q.isNotEmpty)),
            tilePadding: EdgeInsets.zero,
            initiallyExpanded: q.isNotEmpty,
            title: Text(group.title),
            leading: Text(grouped(group.installed.length + group.offered.length)),
            children: [
              for (final i in group.installed) _AidTile(i.info),
              for (final e in group.offered) OfferTile(e),
            ],
          ),
      ],
    );
  }
}

/// The installed texts of a work. Where there are several, its title stands once
/// above them, and leads to all that there are.
class _WorkTiles extends StatelessWidget {
  const _WorkTiles(this.work, this._coverage);
  final ArabicCoverageFilter? _coverage;

  final WorkGroup<ShelfItem> work;

  @override
  Widget build(BuildContext context) {
    final texts = work.variants;
    final tiles = [for (final item in texts) _TextTile(item, _coverage)];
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
  const _TextTile(this.item, this._coverage);
  final ArabicCoverageFilter? _coverage;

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
              onTap: () => openReader(
                context,
                info.id,
                ref: info.id == 'wlc' && place == null ? weeklyPortion(DateTime.now()) : null,
              ),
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
                    if (arabicMarkLabel(info.language, basePackId(info.id), _coverage)
                        case final coverage?)
                      Text(coverage, style: theme.textTheme.bodySmall),
                    if (describe(info).isNotEmpty)
                      Text(describe(info), style: theme.textTheme.bodySmall),
                    if (info.id == 'wlc')
                      TextButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text(tr('Weekly Torah portion')),
                        onPressed: () =>
                            openReader(context, info.id, ref: weeklyPortion(DateTime.now())),
                      ),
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
        ListenableBuilder(
          listenable: shelf.sessions,
          builder: (context, _) {
            final fav = shelf.sessions.isFavoriteAsset(info.id);
            return IconButton(
              tooltip: fav ? tr('Remove favorite') : tr('Mark as favorite'),
              icon: Icon(
                fav ? Icons.star : Icons.star_border,
                size: 20,
                color: fav ? theme.colorScheme.primary : null,
              ),
              onPressed: () => unawaited(shelf.sessions.toggleFavoriteAsset(info.id)),
            );
          },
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
    onTap: switch (info.references) {
      'commentary' || 'tafsir' => () => openReader(context, info.id),
      'lexicon' => () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => LookupPage(dictionary: info.id))),
      _ => null,
    },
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
      PopupMenuItem(
        value: () => unawaited(ShelfScope.read(context).sessions.toggleFavoriteAsset(info.id)),
        child: Text(
          ShelfScope.read(context).sessions.isFavoriteAsset(info.id)
              ? tr('Remove favorite')
              : tr('Mark as favorite'),
        ),
      ),
      if (_category(info) case 'bible' || 'quran' || 'commentaries' || 'tafsir')
        PopupMenuItem(
          value: () => ShelfScope.read(context).togglePreferred(info.id),
          child: Text(
            ShelfScope.read(context).preferredSources.contains(info.id)
                ? tr('Remove study preference')
                : tr('Prefer in study pane'),
          ),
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

int _compareEntries(CatalogueEntry a, CatalogueEntry b) {
  final x = cachedEntryInfo(a), y = cachedEntryInfo(b);
  final order = trLanguage(x.language).compareTo(trLanguage(y.language));
  return order != 0 ? order : x.shownTitle.compareTo(y.shownTitle);
}

bool _biblicalDictionary(PackInfo info) =>
    info.id.startsWith('bible-') || info.id.startsWith('aquifer-dictionary');

String? _category(PackInfo info) => switch (info.references) {
  'lexicon' when _biblicalDictionary(info) => 'bible-dictionaries',
  'commentary' => 'commentaries',
  'tafsir' => 'tafsir',
  _ => switch (authorGroupOf(info)) {
    bibleAuthor => 'bible',
    quranAuthor => 'quran',
    _ => switch (basePackId(info.id).split('.').first) {
      'ocp' => 'ocp',
      'tafsir' || 'quran-studies' => 'tafsir',
      'midrash' => 'midrash',
      'hadith' => 'hadith',
      'arabic-vocalized' when isVocalizedHadith(info.id) => 'hadith',
      'targums' => 'targums',
      'talmud-commentaries' ||
      'talmud-novellae' ||
      'talmud-acharonim' ||
      'yerushalmi-commentaries' => 'talmud-commentaries',
      'mishneh-torah' ||
      'mishneh-torah-commentaries' ||
      'mishnah' ||
      'mishnah-commentaries' ||
      'hebrew-law' ||
      'hebrew-responsa' ||
      'hebrew-wikisource' ||
      'tosefta' ||
      'minor-tractates' ||
      'sefaria' ||
      'sefaria-vocalized' ||
      'sefaria-classics' ||
      'sefaria-pointed' => 'mishnah',
      _ => null,
    },
  },
};

int _hadithOrder(PackInfo info) {
  final id = basePackId(info.id);
  if (id.startsWith('arabic-vocalized.al-saduq.uyun-akhbar-al-rida-vol-') ||
      id.startsWith('arabic-vocalized.al-kulayni.al-kafi-vol-2-book-2.') ||
      id.startsWith('arabic-vocalized.ibn-qulawayh.kamil-al-ziyarat.')) {
    return 1;
  }
  if (isVocalizedHadith(id)) return 0;
  if (id.startsWith('hadith.')) return 2;
  return 3;
}

String _hadithLabel(PackInfo info) => switch (_hadithOrder(info)) {
  0 => tr('Vocalized'),
  1 => tr('Partly vocalized'),
  2 => tr('Unvocalized'),
  _ => '',
};

Map<String, (String, List<String>)> get _groups => {
  'bible': (tr('Bible'), ['greek-nt-editions', 'byzantine-nt']),
  'quran': (tr("Qur'an"), []),
  'hadith': (tr('Hadith'), []),
  'midrash': (tr('Midrash'), ['midrash']),
  'ocp': (tr('Apocrypha and pseudepigrapha'), []),
  'mishnah': (
    tr('Mishnah and rabbinic literature'),
    [
      'mishnah-commentaries',
      'mishneh-torah',
      'mishneh-torah-commentaries',
      'hebrew-law',
      'hebrew-responsa',
      'hebrew-wikisource',
      'tosefta',
      'minor-tractates',
      'sefaria',
      'sefaria-classics',
      'sefaria-vocalized',
      'sefaria-pointed',
    ],
  ),
  'talmud-commentaries': (
    tr('Talmud commentaries'),
    ['talmud-commentaries', 'talmud-novellae', 'talmud-acharonim', 'yerushalmi-commentaries'],
  ),
  'bible-dictionaries': (tr('Bible dictionaries'), []),
  'targums': (tr('Targums'), ['targums']),
  'commentaries': (tr('Biblical commentaries'), ['bible-commentaries']),
  'tafsir': (tr('Tafsir'), ['tafsir', 'quran-studies']),
};

/// The reader can open one group directly and return after installing a source.
class ScriptureSources extends StatefulWidget {
  const ScriptureSources({super.key, this.type, this.exclude});
  final String? type, exclude;
  @override
  State<ScriptureSources> createState() => _ScriptureSourcesState();
}

class _ScriptureSourcesState extends State<ScriptureSources> {
  String _query = '';
  ArabicCoverageFilter? _coverage;
  bool _installed = false;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final q = _query.trim();
    final queryWords = _LibraryPageState._queryWords(q);
    final groupsMap = _groups;
    final entries = <String, CatalogueEntry>{};
    final sources = <String, PackInfo>{};
    for (final e in catalogue.followedBy(hadithEditions)) {
      final info = cachedEntryInfo(e);
      if ((storeBuild || shelf.forStore) && !info.licence.storeSafe) continue;
      entries[info.id] = e;
      if (!_installed) sources[info.id] = info;
    }
    for (final info in shelf.packs) {
      sources[info.id] = info;
    }
    sources.remove(widget.exclude);
    final grouped = <String, List<PackInfo>>{};
    for (final info in sources.values) {
      if (!(_coverage?.matches(info.language, basePackId(info.id)) ?? true)) continue;
      final type = _category(info);
      if (type == null ||
          !_LibraryPageState._matchesWords(
            info,
            queryWords,
            groupsMap,
            category: type,
            hasCategory: true,
          )) {
        continue;
      }
      (grouped[type] ??= []).add(info);
    }
    final groups = <Widget>[];
    for (final MapEntry(key: type, value: (title, collections)) in groupsMap.entries) {
      if (widget.type != null && widget.type != type) continue;
      final rows = <Widget>[];
      final matching = (grouped[type] ?? <PackInfo>[])
        ..sort((a, b) {
          final lang = trLanguage(a.language).compareTo(trLanguage(b.language));
          if (lang != 0) return lang;
          if (type == 'hadith') {
            final order = _hadithOrder(a).compareTo(_hadithOrder(b));
            if (order != 0) return order;
          }
          return a.shownTitle.compareTo(b.shownTitle);
        });
      String? last;
      for (final info in matching) {
        final section = [
          trLanguage(info.language),
          if (type == 'hadith' && _hadithLabel(info).isNotEmpty) _hadithLabel(info),
        ].join(' · ');
        if (section != last) rows.add(SectionTitle(section));
        last = section;
        final item = shelf.itemById(info.id);
        if (item != null) {
          rows.add(isText(info) ? _TextTile(item, _coverage) : _AidTile(info));
        } else {
          rows.add(
            OfferTile(
              entries[info.id]!,
              note: arabicMarkLabel(info.language, basePackId(info.id), _coverage),
            ),
          );
        }
      }
      if (!_installed && _coverage == null) {
        for (final id in collections) {
          final c = collectionsHere.where((c) => c.id == id).firstOrNull;
          if (c == null ||
              !_LibraryPageState._containsQueryWords(
                '$type $title ${trMessage(c.title)} ${trMessage(c.about)}',
                queryWords,
              )) {
            continue;
          }
          rows.add(
            ListTile(
              title: Text(trMessage(c.title)),
              subtitle: Text(trMessage(c.about)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => CollectionsPage(collection: c))),
            ),
          );
        }
        if (type == 'quran' &&
            _LibraryPageState._containsQueryWords(
              '$type $title ${tr('Import Quran morphology')} ${trLanguage('ar')}',
              queryWords,
            )) {
          rows.add(
            ListTile(
              leading: const Icon(Icons.file_open_outlined),
              title: Text(tr('Import Quran morphology')),
              subtitle: Text(trMessage(importFormats['qac']!)),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ImportPage(format: 'qac'))),
            ),
          );
        }
        if (type == 'tafsir' && _LibraryPageState._containsQueryWords('$type $title', queryWords)) {
          rows.add(
            ListTile(
              leading: const Icon(Icons.file_open_outlined),
              title: Text(tr('Import tafsir')),
              subtitle: const Text('*.tafsir.json'),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const ImportPage(format: 'tafsir'))),
            ),
          );
        }
      }
      if (rows.isEmpty) continue;
      if (type == 'quran' && widget.type == null) {
        rows.insert(
          0,
          ListTile(
            leading: const Icon(Icons.format_list_numbered),
            title: Text(tr('Quran by sura')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const QuranHomePage())),
          ),
        );
      }
      if (widget.type != null) {
        groups.addAll(rows);
      } else {
        groups.add(
          ExpansionTile(
            key: ValueKey((type, q.isNotEmpty, _installed)),
            initiallyExpanded: q.isNotEmpty || _installed,
            title: Text(title),
            tilePadding: EdgeInsets.zero,
            children: rows,
          ),
        );
      }
    }
    return PageFrame(
      title: groupsMap[widget.type]?.$1 ?? tr('Religious scriptures and sources'),
      children: [
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            labelText: tr('Filter by source or language'),
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            label: Text(tr('Downloaded only')),
            selected: _installed,
            onSelected: (v) => setState(() => _installed = v),
          ),
        ),
        if (widget.type == null || widget.type == 'hadith')
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ArabicFilterButton(_coverage, (v) => setState(() => _coverage = v)),
          ),
        if (groups.isEmpty) Message(tr('No matching sources.')),
        ...groups,
      ],
    );
  }
}
