import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/offers.dart';
import '../parts/status_bar.dart';
import '../words/words.dart';
import 'medieval_sources_page.dart';

/// Collections whose files this platform can fetch.
final List<Collection> collectionsHere = [
  for (final c in collections)
    if (!kIsWeb || c.inBrowsers) c,
];

/// Shows full scholarly & technical provenance for a [Collection] behind `(i)`.
Future<void> showCollectionAbout(BuildContext context, Collection c, {int? workCount}) =>
    showDialog<void>(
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
          title: Text(trMessage(c.title)),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  line(tr('Identifier'), c.id),
                  if (workCount != null) line(tr('Size'), grouped(workCount)),
                  line(tr('Licence'), c.licence),
                  line(tr('Credit'), c.credit),
                  line(tr('Source'), c.source),
                  for (final n in c.notes) line(tr('Please note'), n),
                ],
              ),
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
        );
      },
    );

/// Leads from the library to the collections.
class CollectionsTile extends StatelessWidget {
  const CollectionsTile({super.key});

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.search),
      title: Text(tr('Find a work in the collections')),
      subtitle: Text(
        [
          tr('By source'),
          tr(
            'Perseus, GLAUx, church fathers, papyri, inscriptions and more: '
            'thousands of works, each to be downloaded alone',
          ),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const CollectionsPage(byAuthor: false))),
    );
  }
}

enum _LicenceFilter { all, permissive, ccBy, shareAlike, nonCommercial }

const _catalogueFilterId = ':catalogue';

/// Scholarly source browser and search across the catalogue and all collections,
/// supporting both the canonical `Author → Work → Language → Source → Variant`
/// hierarchy and technical corpus/collection browsing, with 1-row dropdown filters.
class CollectionsPage extends StatefulWidget {
  const CollectionsPage({super.key, this.collection, this.initialQuery, this.byAuthor = true});

  /// Null for all sources (catalogue + collections).
  final Collection? collection;

  /// Optional search query pre-filled from the library quick-search bar.
  final String? initialQuery;

  /// Whether to start in `Author → Work → Language → Source → Variant` grouping instead of the
  /// technical per-collection list.
  final bool byAuthor;

  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

typedef _Offer = (CatalogueEntry, String?, String?, String?);
typedef _Listed = List<(Collection, List<Work>)>;

class _CollectionsPageState extends State<CollectionsPage> {
  List<MedievalReading> _scans = const [];
  late Future<_Listed> _all;
  bool? _restricted;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final restricted = storeBuild || ShelfScope.of(context).forStore;
    if (_restricted != restricted) {
      _restricted = restricted;
      _all = _load(restricted);
    }
  }

  late final _field = TextEditingController(text: widget.initialQuery ?? '');
  Timer? _pause;
  late String _query = widget.initialQuery ?? '';
  late bool _byAuthor = widget.byAuthor;
  String? _collectionId;
  String? _language;
  _LicenceFilter _licence = _LicenceFilter.all;

  /// Each index is a file of its own on the web, so they come side by side.
  Future<_Listed> _load(bool restricted) async {
    if (widget.collection == null) _scans = await medievalReadings();
    final loaded = await Future.wait([
      for (final c in widget.collection == null ? collectionsHere : [widget.collection!])
        worksOf(c).then(
          (works) => (
            c,
            restricted
                ? [
                    for (final w in works)
                      if (c.entry(w).info().licence.storeSafe) w,
                  ]
                : works,
          ),
        ),
    ]);
    return [
      for (final item in loaded)
        if (item.$2.isNotEmpty) item,
    ];
  }

  @override
  void dispose() {
    _pause?.cancel();
    _field.dispose();
    super.dispose();
  }

  /// Waits for the end of a word, because there are many works to look through.
  void _changed(String text) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _query = text);
    });
  }

  bool get _hasFilters =>
      _query.trim().isNotEmpty ||
      _collectionId != null ||
      _language != null ||
      _licence != _LicenceFilter.all;

  static bool _matchesLicence(Licence lic, _LicenceFilter filter) => switch (filter) {
    _LicenceFilter.all => true,
    _LicenceFilter.permissive =>
      lic.distribution == Distribution.bundle || lic.id == 'LicenseRef-Public-Domain',
    _LicenceFilter.ccBy => !lic.shareAlike && !lic.nonCommercial && lic.id.startsWith('CC-BY'),
    _LicenceFilter.shareAlike => lic.shareAlike && !lic.nonCommercial,
    _LicenceFilter.nonCommercial => lic.nonCommercial,
  };

  static String _licenceLabel(_LicenceFilter f) => switch (f) {
    _LicenceFilter.all => tr('All licences'),
    _LicenceFilter.permissive => 'PD / CC0',
    _LicenceFilter.ccBy => 'CC BY',
    _LicenceFilter.shareAlike => 'CC BY-SA',
    _LicenceFilter.nonCommercial => 'CC BY-NC',
  };

  static bool Function(PackInfo) _matcher(String query) {
    final q = query.trim();
    if (q.isEmpty) return (_) => true;
    final sign = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
    String plain(String s) => ' ${fold(s, 'la').replaceAll(sign, ' ')}';
    final words = [
      for (final w in plain(q).split(' '))
        if (w.isNotEmpty) ' $w',
    ];
    return (info) {
      final hay = plain(
        '${info.author ?? ''} ${info.title} ${info.edition ?? ''} ${info.id} '
        '${authorGroupOf(info)} ${workTitleOf(info)}',
      );
      return words.every(hay.contains);
    };
  }

  Widget _filterChip(BuildContext context, {required String label, bool active = false}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      constraints: const BoxConstraints(maxWidth: 200, minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? colors.secondaryContainer : colors.surface,
        border: Border.all(color: active ? colors.secondaryContainer : colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: active ? colors.onSecondaryContainer : colors.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.arrow_drop_down,
            size: 16,
            color: active ? colors.onSecondaryContainer : colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.collection == null ? tr('Collections') : trMessage(widget.collection!.title),
        ),
        actions: [
          if (widget.collection case final c?)
            IconButton(
              tooltip: tr('Technical metadata'),
              icon: const Icon(Icons.info_outline),
              onPressed: () => showCollectionAbout(context, c),
            ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: TextField(
                  controller: _field,
                  onChanged: _changed,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: tr('Author, title or edition'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _field.text.isEmpty && _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('Clear'),
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _pause?.cancel();
                              _field.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              Expanded(
                child: FutureBuilder(
                  key: ValueKey(_restricted),
                  future: _all,
                  builder: (context, s) => switch (s) {
                    AsyncSnapshot(:final error?) => Message(
                      explain(error),
                      icon: Icons.error_outline,
                    ),
                    AsyncSnapshot(:final data?) => _body(context, data),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, _Listed all) {
    final catEntries = widget.collection != null
        ? const <CatalogueEntry>[]
        : [
            // The website has copies of those whose servers refuse web pages.
            for (final e in catalogue)
              if (_restricted == false || e.info().licence.storeSafe) e,
          ];

    // Collect language counts across the current scope for the Language dropdown.
    final langCounts = <String, int>{};
    for (final e in catEntries) {
      final code = e.info().language.split('-').first;
      langCounts[code] = (langCounts[code] ?? 0) + 1;
    }
    for (final (_, works) in all) {
      for (final w in works) {
        final code = w.language.split('-').first;
        langCounts[code] = (langCounts[code] ?? 0) + 1;
      }
    }
    if (_byAuthor && _collectionId == null) {
      for (final scan in _scans) {
        final code = scan.info.language;
        langCounts[code] = (langCounts[code] ?? 0) + 1;
      }
    }
    final languages = langCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final selectedCol = _collectionId == null || _collectionId == _catalogueFilterId
        ? null
        : all.where((e) => e.$1.id == _collectionId).firstOrNull?.$1;
    final colLabel = _collectionId == _catalogueFilterId
        ? tr('Catalogue')
        : selectedCol != null
        ? trMessage(selectedCol.title)
        : tr('All sources');
    final langLabel = _language == null
        ? tr('All languages')
        : '${trLanguage(_language!)} ($_language)';

    final filterBar = Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (widget.collection == null) ...[
            PopupMenuButton<bool>(
              tooltip: tr('Group by'),
              onSelected: (v) => setState(() => _byAuthor = v),
              itemBuilder: (_) => [
                PopupMenuItem(value: true, child: Text(tr('By author'))),
                PopupMenuItem(value: false, child: Text(tr('By source'))),
              ],
              child: _filterChip(
                context,
                label: _byAuthor ? tr('By author') : tr('By source'),
                active: _byAuthor,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: tr('Source'),
              onSelected: (v) => setState(() => _collectionId = v.isEmpty ? null : v),
              itemBuilder: (_) => [
                PopupMenuItem(value: '', child: Text(tr('All sources'))),
                if (catEntries.isNotEmpty)
                  PopupMenuItem(
                    value: _catalogueFilterId,
                    child: Text('${tr('Catalogue')} (${grouped(catEntries.length)})'),
                  ),
                const PopupMenuDivider(),
                for (final (c, works) in all)
                  PopupMenuItem(
                    value: c.id,
                    child: Text('${trMessage(c.title)} (${grouped(works.length)})'),
                  ),
              ],
              child: _filterChip(context, label: colLabel, active: _collectionId != null),
            ),
          ],
          PopupMenuButton<String>(
            tooltip: tr('Language'),
            onSelected: (v) => setState(() => _language = v.isEmpty ? null : v),
            itemBuilder: (_) => [
              PopupMenuItem(value: '', child: Text(tr('All languages'))),
              const PopupMenuDivider(),
              for (final e in languages)
                PopupMenuItem(
                  value: e.key,
                  child: Text('${trLanguage(e.key)} (${e.key}) · ${grouped(e.value)}'),
                ),
            ],
            child: _filterChip(context, label: langLabel, active: _language != null),
          ),
          PopupMenuButton<_LicenceFilter>(
            tooltip: tr('Licence'),
            onSelected: (v) => setState(() => _licence = v),
            itemBuilder: (_) => [
              for (final f in _LicenceFilter.values)
                PopupMenuItem(value: f, child: Text(_licenceLabel(f))),
            ],
            child: _filterChip(
              context,
              label: _licenceLabel(_licence),
              active: _licence != _LicenceFilter.all,
            ),
          ),
          if (_hasFilters)
            TextButton(
              onPressed: () {
                _pause?.cancel();
                _field.clear();
                setState(() {
                  _query = '';
                  _collectionId = null;
                  _language = null;
                  _licence = _LicenceFilter.all;
                });
              },
              child: Text(tr('Reset')),
            ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        filterBar,
        Expanded(child: _list(context, all, catEntries)),
      ],
    );
  }

  /// The only text of an author or a work, in place of the levels that would lead to it.
  static Widget _single(_Offer? offer, MedievalReading? scan) {
    if (offer == null) return scan!.tile(alone: true);
    final (entry, from, note, _) = offer;
    return OfferTile(entry, key: ValueKey(entry.info().id), language: true, note: note, from: from);
  }

  // Construct deeper groups only for the selected author. Never turn a
  // selection into a text query: e.g. Albert must not match his commentators.
  Widget _authors(List<_Offer> found, List<MedievalReading> scans) {
    final byName = <String, List<({PackInfo info, _Offer? offer, MedievalReading? scan})>>{};
    for (final item in found) {
      final info = item.$1.info();
      byName.putIfAbsent(authorGroupOf(info), () => []).add((info: info, offer: item, scan: null));
    }
    for (final scan in scans) {
      byName.putIfAbsent(authorGroupOf(scan.info), () => []).add((
        info: scan.info,
        offer: null,
        scan: scan,
      ));
    }
    final names = byName.keys.toList()
      ..sort((a, b) {
        int rank(String name) => switch (name) {
          'Bible' => 0,
          "Qur'an" => 1,
          '' => 3,
          _ => 2,
        };
        final order = rank(a).compareTo(rank(b));
        return order != 0 ? order : a.toLowerCase().compareTo(b.toLowerCase());
      });
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: names.length,
      itemBuilder: (context, index) {
        final author = names[index];
        final items = byName[author]!;
        if (items case [final only]) return _single(only.offer, only.scan);
        final label = author.isEmpty ? tr('Other') : author;
        return _branch(label, grouped(items.length), () {
          final works = groupByAuthorAndWork(items, (item) => item.info).single.works;
          return [
            for (final work in works)
              if (work.variants case [final only])
                _single(only.offer, only.scan)
              else
                _branch(
                  work.title,
                  label,
                  () => [
                    for (final language in work.languages((item) => item.info))
                      _branch(
                        '${trLanguage(language.language)} (${language.language})',
                        work.title,
                        () => [
                          for (final source in language.sources)
                            _branch(
                              source.variants.first.scan?.witness.shelfmark ??
                                  (source.source.startsWith('https://archive.org/details/')
                                      ? source.variants.first.info.edition ?? source.source
                                      : source.variants.first.offer?.$2 ?? tr('Source')),
                              source.source,
                              () => [
                                for (final variant in source.variants)
                                  if (variant.scan case final scan?)
                                    scan.tile()
                                  else if (variant.offer case (final entry, _, final note, _))
                                    OfferTile(
                                      entry,
                                      key: ValueKey(entry.info().id),
                                      language: true,
                                      note: note,
                                    ),
                              ],
                              heading: work.title,
                            ),
                        ],
                        heading: work.title,
                      ),
                  ],
                ),
          ];
        });
      },
    );
  }

  Widget _branch(
    String title,
    String subtitle,
    List<Widget> Function() children, {
    String? heading,
  }) => Builder(
    builder: (context) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PageFrame(title: heading ?? title, children: children()),
        ),
      ),
    ),
  );

  Widget _list(BuildContext context, _Listed all, List<CatalogueEntry> catEntries) {
    const sides = EdgeInsets.symmetric(horizontal: 20);
    if (widget.collection == null && !_hasFilters && !_byAuthor) {
      return ListView(
        padding: sides,
        children: [
          for (final (c, works) in all)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(trMessage(c.title)),
              subtitle: Text(tr('{0}. {1} works', [trMessage(c.about), grouped(works.length)])),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: tr('Technical metadata'),
                    icon: const Icon(Icons.info_outline, size: 20),
                    onPressed: () => showCollectionAbout(context, c, workCount: works.length),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => CollectionsPage(collection: c))),
            ),
        ],
      );
    }
    final found = <_Offer>[];
    final matches = _matcher(_query);
    if (_collectionId == null || _collectionId == _catalogueFilterId) {
      for (final e in catEntries) {
        final info = e.info();
        if (_language != null && info.language.split('-').first != _language) continue;
        if (!_matchesLicence(info.licence, _licence)) continue;
        if (_byAuthor && !_hasFilters && !isText(info)) continue;
        if (!matches(info)) continue;
        found.add((e, tr('Catalogue'), null, null));
      }
    }
    if (_collectionId != _catalogueFilterId) {
      for (final (c, works) in all) {
        if (_collectionId != null && c.id != _collectionId) continue;
        for (final w in works) {
          final entry = c.entry(w);
          if (_query.trim().isNotEmpty && !matches(entry.info())) continue;
          if (_language != null && w.language.split('-').first != _language) continue;
          final lic = Licence.parse(w.licence ?? c.licence);
          if (!_matchesLicence(lic, _licence)) continue;
          found.add((
            entry,
            widget.collection == null ? trMessage(c.title) : null,
            w.description,
            w.group,
          ));
        }
      }
    }

    if (widget.collection == null && _byAuthor) {
      final scans = [
        if (_collectionId == null)
          for (final scan in _scans)
            if ((_language == null || _language == scan.info.language) &&
                _matchesLicence(scan.info.licence, _licence) &&
                matches(scan.info))
              scan,
      ];
      if (found.isNotEmpty || scans.isNotEmpty) return _authors(found, scans);
    }
    if (widget.collection != null && !_hasFilters && found.any((item) => item.$4 != null)) {
      final groups = <String, List<(CatalogueEntry, String?)>>{};
      for (final (entry, _, note, group) in found) {
        groups.putIfAbsent(group ?? '', () => []).add((entry, note));
      }
      final theme = Theme.of(context).textTheme;
      final words = FolioWords.of(context);
      final c = widget.collection!;
      return ListView(
        padding: sides,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              [
                words.plural(found.length, '1 work', '{0} works'),
                words.message(c.about),
                c.credit,
              ].join(' · '),
              style: theme.bodySmall,
            ),
          ),
          for (final MapEntry(key: group, value: items) in groups.entries) ...[
            if (group.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 2),
                child: Text(group, style: theme.titleMedium),
              ),
            for (final (entry, note) in items)
              OfferTile(entry, key: ValueKey(entry.info().id), language: true, note: note),
          ],
        ],
      );
    }

    return ListView.builder(
      padding: sides,
      itemCount: found.length + 1,
      itemBuilder: (context, i) {
        if (i > 0) {
          final (entry, from, note, _) = found[i - 1];
          return OfferTile(
            entry,
            key: ValueKey(entry.info().id),
            language: true,
            note: note,
            from: from,
          );
        }
        if (found.isEmpty) return Message(tr('Nothing found'), icon: Icons.search_off);
        final words = FolioWords.of(context);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            [
              words.plural(found.length, '1 work', '{0} works'),
              if (widget.collection case final c?) ...[words.message(c.about), c.credit],
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }
}
