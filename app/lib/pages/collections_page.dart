import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/catalogue_cache.dart';
import '../data/corpus.dart';
import '../data/notices.dart';
import '../data/routes.dart';
import '../data/shelf.dart';
import '../parts/arabic_filter.dart';
import '../parts/common.dart';
import '../parts/catalogue_facets.dart';
import '../parts/catalogue_chronology.dart';
import '../parts/offers.dart';
import '../parts/save_file.dart';
import '../parts/status_bar.dart';
import '../words/words.dart';
import 'authors_page.dart';

enum _MetadataExportFormat { editionsTsv, editionsJsonl, workbookXlsx, authorsTsv, authorsJsonl }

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
                  line(
                    tr('Licence'),
                    const {'tafsir', 'quran-studies'}.contains(c.id)
                        ? 'Tafsir Center · CC-BY-4.0\nOpenITI · CC-BY-NC-SA-4.0'
                        : trMessage(c.licenceSummary ?? c.licence),
                  ),
                  line(tr('Credit'), trMessage(c.credit)),
                  line(tr('Source'), c.source),
                  for (final n in c.notes) line(tr('Please note'), trMessage(n)),
                ],
              ),
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
        );
      },
    );

enum _LicenceFilter { all, tierA, tierB, permissive, ccBy, shareAlike, nonCommercial }

enum _QualityFilter { all, readableOnly, poorOnly }

enum _CatalogueSort { defaultOrder, authorAsc, titleAsc, editionCountDesc }

enum _CatalogueGroup { source, author, work }

const _catalogueFilterId = ':catalogue';

/// Scholarly source browser and search across the catalogue and all collections,
/// supporting both the canonical `Author → Work → Language → Source / Variant`
/// hierarchy, with a page for each level, and technical corpus/collection browsing, with 1-row dropdown filters.
class CollectionsPage extends StatefulWidget {
  const CollectionsPage({
    super.key,
    this.collection,
    this.initialQuery,
    this.byAuthor = false,
    this.initialFilter,
  });

  /// Null for all sources (catalogue + collections).
  final Collection? collection;

  /// Optional search query pre-filled from the library quick-search bar.
  final String? initialQuery;

  /// Whether to start in `Author → Work → Variant` grouping instead of the
  /// technical per-collection list.
  final bool byAuthor;

  /// Optional shareable filter state decoded from a URI (`CAT-01` / `CAT-03`).
  final CatalogueFilterState? initialFilter;

  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

typedef _Listed = List<(Collection, List<Work>)>;
typedef _MetadataOffer = (CatalogueEntry, String?, String?, String?, String?, String, Licence);

class _CollectionsPageState extends State<CollectionsPage> {
  late Future<SourceIndexes> _all;
  bool? _restricted;
  bool _exportingMetadata = false;
  bool _openingFacets = false;
  CatalogueSelections _facets = {};
  late CataloguePilotIndex _facetIndex;
  late CatalogueAuthorChronology _chronology;
  CatalogueDateSelection _dates = CatalogueDateSelection();

  bool _matchesDates(PackInfo info) =>
      !_dates.filters || _dates.matches(_chronology, _chronology.authorIdFor(info));

  int _compareDates(PackInfo a, PackInfo b) =>
      _dates.compare(_chronology, _chronology.authorIdFor(a), _chronology.authorIdFor(b));

  final _claimCache = <String, List<CatalogueFacetClaim>>{};

  List<CatalogueFacetClaim> _claims(PackInfo info) =>
      _claimCache.putIfAbsent(info.id, () => _facetIndex.claimsFor(info));

  bool _matchesFacets(PackInfo info) =>
      _facets.isEmpty || matchesCatalogueFacets(_claims(info), _facets.values);

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    if (f != null) {
      _query = f.query.isNotEmpty ? f.query : (widget.initialQuery ?? '');
      _field.text = _query;
      _collectionId = f.collectionId;
      _language = f.language;
      if (f.arabicCoverage case final arabic?) {
        _coverage = ArabicCoverageFilter(
          metric: ArabicMetric.values.firstWhere(
            (v) => v.name == arabic.metric,
            orElse: () => ArabicMetric.words,
          ),
          min: arabic.min,
          max: arabic.max,
          unknown: arabic.unknown,
          tierA: arabic.tierA,
          excludeOcr: arabic.excludeOcr,
        );
      }
      _licence = _LicenceFilter.values.firstWhere(
        (v) => v.name == f.licence,
        orElse: () => _LicenceFilter.all,
      );
      _sort = _CatalogueSort.values.firstWhere(
        (v) => v.name == f.sort,
        orElse: () => _CatalogueSort.defaultOrder,
      );
      _group = _CatalogueGroup.values.firstWhere(
        (v) => v.name == f.groupBy,
        orElse: () => widget.byAuthor ? _CatalogueGroup.author : _CatalogueGroup.source,
      );
      _letter = f.letter;
      _facets = Map.of(f.facets);
      final order = CatalogueDateOrder.values.firstWhere(
        (v) => v.name == f.dateOrder,
        orElse: () => CatalogueDateOrder.source,
      );
      _dates = CatalogueDateSelection(
        kind: f.dateKind,
        coverage: f.dateCoverage,
        from: f.dateFrom,
        through: f.dateThrough,
        order: order,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final restricted = storeBuild || ShelfScope.of(context).forStore;
    if (_restricted != restricted) {
      _restricted = restricted;
      _facetIndex = CataloguePilotIndex(forStore: restricted);
      _chronology = CatalogueAuthorChronology(forStore: restricted);
      _claimCache.clear();
      _all = SourceIndexes.load(
        widget.collection == null ? collectionsHere : [widget.collection!],
        forStore: restricted,
      );
    }
  }

  late final _field = TextEditingController(text: widget.initialQuery ?? '');
  Timer? _pause;
  late String _query = widget.initialQuery ?? '';
  late _CatalogueGroup _group = widget.byAuthor ? _CatalogueGroup.author : _CatalogueGroup.source;
  bool get _byAuthor => _group != _CatalogueGroup.source;
  String? _collectionId;
  String? _language;
  ArabicCoverageFilter? _coverage;
  _LicenceFilter _licence = _LicenceFilter.all;
  _QualityFilter _quality = _QualityFilter.all;
  _CatalogueSort _sort = _CatalogueSort.defaultOrder;

  /// The first letter of the authors to show.
  String? _letter;

  CatalogueFilterState _currentFilterState() => CatalogueFilterState(
    query: _query,
    collectionId: widget.collection?.id ?? _collectionId,
    language: _language,
    arabicCoverage: _coverage == null
        ? null
        : CatalogueArabicCoverage(
            metric: _coverage!.metric.name,
            min: _coverage!.min,
            max: _coverage!.max,
            unknown: _coverage!.unknown,
            tierA: _coverage!.tierA,
            excludeOcr: _coverage!.excludeOcr,
          ),
    licence: _licence.name,
    sort: _sort.name,
    groupBy: _group.name,
    letter: _letter,
    facets: _facets,
    dateKind: _dates.kind,
    dateFrom: _dates.from,
    dateThrough: _dates.through,
    dateCoverage: _dates.coverage,
    dateOrder: _dates.order.name,
  );

  @override
  void dispose() {
    _pause?.cancel();
    _field.dispose();
    super.dispose();
  }

  /// Waits for the end of a word, because there are many works to look through.
  void _changed(String text) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 100), () {
      if (mounted) setState(() => _query = text);
    });
  }

  bool get _hasFilters =>
      _query.trim().isNotEmpty ||
      _collectionId != null ||
      _language != null ||
      _coverage != null ||
      _letter != null ||
      _licence != _LicenceFilter.all ||
      _quality != _QualityFilter.all ||
      _sort != _CatalogueSort.defaultOrder ||
      _facets.isNotEmpty ||
      _dates.active;

  static bool _matchesLicence(Licence lic, _LicenceFilter filter) => switch (filter) {
    _LicenceFilter.all => lic.openCorpus,
    _LicenceFilter.tierA => lic.corpusTier == CorpusTier.a,
    _LicenceFilter.tierB => lic.corpusTier == CorpusTier.b,
    _LicenceFilter.permissive =>
      lic.distribution == Distribution.bundle || lic.id == 'LicenseRef-Public-Domain',
    _LicenceFilter.ccBy => !lic.shareAlike && !lic.nonCommercial && lic.id.startsWith('CC-BY'),
    _LicenceFilter.shareAlike => lic.shareAlike && !lic.nonCommercial,
    _LicenceFilter.nonCommercial => lic.nonCommercial,
  };

  static String _licenceLabel(_LicenceFilter f) => switch (f) {
    _LicenceFilter.all => tr('All licences'),
    _LicenceFilter.tierA => tr('Tier A · permissive'),
    _LicenceFilter.tierB => tr('Tier B · extended open'),
    _LicenceFilter.permissive => 'PD / CC0',
    _LicenceFilter.ccBy => 'CC BY',
    _LicenceFilter.shareAlike => 'CC BY-SA',
    _LicenceFilter.nonCommercial => 'CC BY-NC',
  };

  static String _qualityLabel(_QualityFilter f) => switch (f) {
    _QualityFilter.all => tr('All text qualities'),
    _QualityFilter.readableOnly => tr('Readable texts only'),
    _QualityFilter.poorOnly => tr('Poor OCR only'),
  };

  bool _matchesQuality(bool poor) => switch (_quality) {
    _QualityFilter.all => true,
    _QualityFilter.readableOnly => !poor,
    _QualityFilter.poorOnly => poor,
  };

  static String _sortLabel(_CatalogueSort s) => switch (s) {
    _CatalogueSort.defaultOrder => tr('Default order'),
    _CatalogueSort.authorAsc => tr('Author A–Z'),
    _CatalogueSort.titleAsc => tr('Title A–Z'),
    _CatalogueSort.editionCountDesc => tr('Most editions'),
  };

  static bool _matchesQueryInfo(PackInfo info, String query) {
    final q = query.trim();
    if (q.isEmpty) return true;
    if (catalogueSearchAuthority(q) case final authority?) {
      return matchesCatalogueAuthority(info.author ?? '', authority);
    }
    final sign = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
    String plain(String s) => ' ${fold(s, 'la').replaceAll(sign, ' ')}';
    final words = [
      for (final w in plain(q).split(' '))
        if (w.isNotEmpty) ' $w',
    ];
    final hay = plain(
      '${info.author ?? ''} ${info.title} ${info.edition ?? ''} ${info.translator ?? ''} ${info.id}',
    );
    return words.every(hay.contains);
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

  // Leave room for the first result and its Read button when the
  // download notice appears at the bottom of a narrow screen.
  Widget _qualityMenu(
    BuildContext context, {
    bool compact = false,
  }) => PopupMenuButton<_QualityFilter>(
    tooltip: tr('Text quality'),
    onSelected: (v) => setState(() => _quality = v),
    itemBuilder: (_) => [
      for (final f in _QualityFilter.values) PopupMenuItem(value: f, child: Text(_qualityLabel(f))),
    ],
    icon: compact
        ? Icon(
            Icons.fact_check_outlined,
            color: _quality == _QualityFilter.all ? null : Theme.of(context).colorScheme.primary,
          )
        : null,
    child: compact
        ? null
        : _filterChip(
            context,
            label: _quality == _QualityFilter.all ? tr('Text quality') : _qualityLabel(_quality),
            active: _quality != _QualityFilter.all,
          ),
  );

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (widget.collection) {
          final c? => trMessage(c.title),
          null when _byAuthor => tr('Browse by author and work'),
          null => tr('Collections'),
        }),
        actions: [
          if (MediaQuery.sizeOf(context).width < 600) _qualityMenu(context, compact: true),
          if (kIsWeb &&
              widget.collection == null &&
              const String.fromEnvironment('DATASET_REVISION').isNotEmpty)
            IconButton(
              tooltip: tr('Dataset catalogue'),
              icon: const Icon(Icons.storage),
              onPressed: () => launchUrl(Uri.base.resolve('dataset-index/index.html')),
            ),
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
                    AsyncSnapshot(:final data?) => _body(
                      context,
                      data,
                      s.connectionState != ConnectionState.done,
                    ),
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

  bool? _cachedRestricted;
  _Listed? _cachedAll;
  List<CatalogueEntry> _cachedCatEntries = const [];
  List<MapEntry<String, int>> _cachedLanguages = const [];
  Map<String, int> _cachedLangCounts = const {};

  (List<CatalogueEntry>, List<MapEntry<String, int>>, Map<String, int>) _scopeData(_Listed all) {
    if (_cachedRestricted == _restricted && identical(_cachedAll, all)) {
      return (_cachedCatEntries, _cachedLanguages, _cachedLangCounts);
    }
    final catEntries = widget.collection != null
        ? const <CatalogueEntry>[]
        : [
            // The website has copies of those whose servers refuse web pages.
            for (final e in catalogue)
              if (cachedEntryInfo(e).licence.availableInCorpus(forStore: _restricted != false)) e,
          ];

    // Collect language counts across the current scope for the Language dropdown.
    final langCounts = <String, int>{};
    for (final e in catEntries) {
      final lang = cachedEntryInfo(e).language;
      final dash = lang.indexOf('-');
      final code = dash < 0 ? lang : lang.substring(0, dash);
      langCounts[code] = (langCounts[code] ?? 0) + 1;
    }
    for (final (_, works) in all) {
      for (final w in works) {
        final lang = w.language;
        final dash = lang.indexOf('-');
        final code = dash < 0 ? lang : lang.substring(0, dash);
        langCounts[code] = (langCounts[code] ?? 0) + 1;
      }
    }
    final languages = langCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    _cachedRestricted = _restricted;
    _cachedAll = all;
    _cachedCatEntries = catEntries;
    _cachedLanguages = languages;
    _cachedLangCounts = langCounts;
    return (catEntries, languages, langCounts);
  }

  Widget _body(BuildContext context, SourceIndexes indexes, bool loading) {
    final all = indexes.available;
    final incomplete = indexes.missing.isNotEmpty;
    final warning = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(tr('Unavailable source lists: {0}', [grouped(indexes.missing.length)])),
          ),
          TextButton(
            onPressed: loading ? null : () => setState(() => _all = indexes.retry()),
            child: Text(tr('Retry')),
          ),
        ],
      ),
    );
    if (incomplete && widget.collection != null) return Center(child: warning);
    final (catEntries, languages, langCounts) = _scopeData(all);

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
            PopupMenuButton<_CatalogueGroup>(
              tooltip: tr('Group by'),
              onSelected: (v) => setState(() {
                _group = v;
                _letter = null;
              }),
              itemBuilder: (_) => [
                PopupMenuItem(value: _CatalogueGroup.author, child: Text(tr('By author'))),
                PopupMenuItem(value: _CatalogueGroup.work, child: Text(tr('By work'))),
                PopupMenuItem(value: _CatalogueGroup.source, child: Text(tr('By source'))),
              ],
              child: _filterChip(
                context,
                label: switch (_group) {
                  _CatalogueGroup.author => tr('By author'),
                  _CatalogueGroup.work => tr('By work'),
                  _CatalogueGroup.source => tr('By source'),
                },
                active: _group != _CatalogueGroup.source,
              ),
            ),
            if (_byAuthor)
              PopupMenuButton<String>(
                tooltip: tr('First letter'),
                onSelected: (v) => setState(() => _letter = v.isEmpty ? null : v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: '', height: 36, child: Text(tr('All authors'))),
                  for (var c = 0x41; c <= 0x5A; c++)
                    PopupMenuItem(
                      value: String.fromCharCode(c),
                      height: 36,
                      child: Text(String.fromCharCode(c)),
                    ),
                ],
                child: _filterChip(context, label: _letter ?? 'A–Z', active: _letter != null),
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
          if (MediaQuery.sizeOf(context).width >= 600) _qualityMenu(context),
          if (langCounts.containsKey('ar') || _coverage != null)
            ArabicFilterButton(_coverage, (v) => setState(() => _coverage = v)),
          TextButton.icon(
            onPressed: _openingFacets ? null : () => _openFacets(indexes, catEntries),
            icon: const Icon(Icons.filter_list, size: 18),
            label: Text(
              _facets.isEmpty
                  ? tr('Catalogue facets')
                  : '${tr('Catalogue facets')} (${_facets.length})',
            ),
          ),
          TextButton.icon(
            onPressed: _openDates,
            icon: const Icon(Icons.date_range, size: 18),
            label: Text(
              _dates.active
                  ? '${tr('Historical dates')} · ${historicalDateKindLabel(_dates.kind)}'
                  : tr('Historical dates'),
            ),
          ),
          PopupMenuButton<_CatalogueSort>(
            tooltip: tr('Sort'),
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => [
              for (final s in _CatalogueSort.values)
                PopupMenuItem(value: s, child: Text(_sortLabel(s))),
            ],
            child: _filterChip(
              context,
              label: _sort == _CatalogueSort.defaultOrder ? tr('Sort') : _sortLabel(_sort),
              active: _sort != _CatalogueSort.defaultOrder,
            ),
          ),
          if (_hasFilters || _group != _CatalogueGroup.source || widget.collection != null)
            IconButton(
              key: const ValueKey('copy-catalogue-filter-link'),
              tooltip: tr('Copy filter link'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.link, size: 18),
              onPressed: () async {
                final base = kIsWeb
                    ? Uri.base
                    : Uri.parse('https://crispstrobe.github.io/CrispFolio/');
                final uri = catalogueShareUrl(base, _currentFilterState());
                await Clipboard.setData(ClipboardData(text: uri.toString()));
                if (!context.mounted) return;
                ShelfScope.maybeOf(context)?.notices.say(tr('Filter link copied'));
              },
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
                  _coverage = null;
                  _letter = null;
                  _licence = _LicenceFilter.all;
                  _quality = _QualityFilter.all;
                  _sort = _CatalogueSort.defaultOrder;
                  _facets.clear();
                  _dates = CatalogueDateSelection();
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
        if (incomplete) warning,
        filterBar,
        if (_dates.active)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            child: Text(_dates.summary, style: Theme.of(context).textTheme.bodySmall),
          ),
        Expanded(child: _list(context, indexes, catEntries)),
      ],
    );
  }

  /// Whether a text passes the filters for source, language and licence.
  bool _passes(CorpusText t) => _passesBasic(t) && (_facets.isEmpty || _matchesFacets(t.info));

  bool _passesBasic(CorpusText t) =>
      (_collectionId == null ||
          !t.isScan && _collectionId == (t.collection?.id ?? _catalogueFilterId)) &&
      (_language == null || t.language.split('-').first == _language) &&
      (_coverage?.matches(t.language, t.id) ?? true) &&
      _matchesLicence(t.licence, _licence) &&
      _matchesQuality(t.work?.poorOcr ?? isPoorOcrInfo(t.info)) &&
      (!_dates.filters || _matchesDates(t.info));

  /// Authors, and works if somebody looks for one: each leads one level down.
  Widget _authors(
    BuildContext context,
    Corpus<CorpusText> corpus,
    SourceIndexes indexes,
    List<CatalogueEntry> catEntries,
  ) {
    final query = [
      for (final w in plainName(_query).split(' '))
        if (w.isNotEmpty) w,
    ];
    bool names(String name) {
      final hay = ' ${plainName(name)}';
      return query.every((w) => hay.contains(' $w'));
    }

    final authority = catalogueSearchAuthority(_query);
    // Editions and ids are known to the lists only. An exact reviewed author
    // query is an identity lookup, so title/translator substring hits do not apply.
    final ids = query.isEmpty || authority != null
        ? const <String>{}
        : {
            for (final e in catEntries)
              if (_matchesQueryInfo(e.info(), _query)) e.info().id,
            for (final (source, works) in indexes.available)
              for (final w in indexes.search(source, works, _query)) w.id,
          };
    final filtered =
        _coverage != null ||
        _collectionId != null ||
        _language != null ||
        _licence != _LicenceFilter.all ||
        _quality != _QualityFilter.all ||
        _facets.isNotEmpty ||
        _dates.filters;
    final authors = <AuthorGroup<CorpusText>>[], works = <CorpusWork>[];
    // Books and volumes that somebody looks for by their number: `Patrologia Latina, vol. 199`.
    final parts = <CorpusText>[];
    for (final a in corpus.authors) {
      final name = shownAuthor(a.author);
      if (authority != null && !matchesCatalogueAuthority(a.author, authority)) continue;
      if (_letter != null && !plainName(a.author).toUpperCase().startsWith(_letter!)) continue;
      // The work itself stays whole: its other languages are what readers want next.
      final fitting = filtered
          ? AuthorGroup(
              author: a.author,
              spellings: a.spellings,
              works: [
                for (final w in a.works)
                  if (w.variants.any(_passes)) w,
              ],
            )
          : a;
      if (fitting.works.isEmpty) continue;
      // Under any of the names that it has in our sources.
      final known = '${a.author} $name ${a.spellings.join(' ')}';
      if (_group == _CatalogueGroup.work) {
        for (final w in fitting.works) {
          if (query.isEmpty ||
              authority != null ||
              names('$known ${w.title} ${w.shownTitle}') ||
              w.translators.any(names) ||
              w.variants.any(
                (t) =>
                    ids.contains(t.id) ||
                    t.isScan &&
                        (_matchesQueryInfo(t.info, _query) ||
                            (t.facsimile?.witness.matches(_query) ?? false)),
              )) {
            works.add(w);
          }
        }
        continue;
      }
      final itself = query.isEmpty || authority != null || a.author.isNotEmpty && names(known);
      if (itself) authors.add(fitting);
      if (query.isEmpty || authority != null) continue;
      for (final w in fitting.works) {
        if (itself
            ? names(w.shownTitle)
            : names('$known ${w.title} ${w.shownTitle}') ||
                  w.translators.any(names) ||
                  w.variants.any(
                    (t) =>
                        ids.contains(t.id) ||
                        t.isScan &&
                            (_matchesQueryInfo(t.info, _query) ||
                                (t.facsimile?.witness.matches(_query) ?? false)),
                  )) {
          works.add(w);
          if (!names('$known ${w.title} ${w.shownTitle}')) {
            parts.addAll([
              for (final t in w.variants)
                if (w.partOf(t.id) != null &&
                    names('$known ${t.facts.title}') &&
                    (!filtered || _passes(t)))
                  t,
            ]);
          }
        }
      }
    }
    bool includesEdition(CorpusText t) =>
        !t.isScan &&
        (!filtered || _passes(t)) &&
        t.licence.availableInCorpus(forStore: _restricted != false);
    final workCounts = <CorpusWork, int>{};
    int workCount(CorpusWork w) => workCounts.putIfAbsent(
      w,
      () => {
        for (final t in w.variants)
          if (includesEdition(t)) t.id,
      }.length,
    );
    final authorCounts = <String, int>{};
    int authorCount(AuthorGroup<CorpusText> a) => authorCounts.putIfAbsent(
      a.author,
      () => {
        for (final w in a.works)
          for (final t in w.variants)
            if (includesEdition(t)) t.id,
      }.length,
    );
    if (_dates.sorts || _sort != _CatalogueSort.defaultOrder) {
      // Cache matching counts, not contextual editions or repeated volumes,
      // so sorting and tile labels agree with the snapshot.
      int compareNames(String a, String b) => _dates.sorts
          ? _dates.compare(
              _chronology,
              _chronology.authorIdForName(a),
              _chronology.authorIdForName(b),
            )
          : 0;
      authors.sort((a, b) {
        final date = compareNames(a.author, b.author);
        if (date != 0) return date;
        return switch (_sort) {
          _CatalogueSort.editionCountDesc =>
            authorCount(b).compareTo(authorCount(a)) != 0
                ? authorCount(b).compareTo(authorCount(a))
                : plainName(a.author).compareTo(plainName(b.author)),
          _CatalogueSort.titleAsc =>
            plainName(a.works.first.shownTitle).compareTo(plainName(b.works.first.shownTitle)) != 0
                ? plainName(a.works.first.shownTitle).compareTo(plainName(b.works.first.shownTitle))
                : plainName(a.author).compareTo(plainName(b.author)),
          _CatalogueSort.authorAsc ||
          _CatalogueSort.defaultOrder => plainName(a.author).compareTo(plainName(b.author)),
        };
      });
      works.sort((a, b) {
        final date = compareNames(a.author, b.author);
        if (date != 0) return date;
        return switch (_sort) {
          _CatalogueSort.editionCountDesc =>
            workCount(b).compareTo(workCount(a)) != 0
                ? workCount(b).compareTo(workCount(a))
                : plainName(a.shownTitle).compareTo(plainName(b.shownTitle)),
          _CatalogueSort.titleAsc => plainName(a.shownTitle).compareTo(plainName(b.shownTitle)),
          _CatalogueSort.authorAsc =>
            plainName(a.author).compareTo(plainName(b.author)) != 0
                ? plainName(a.author).compareTo(plainName(b.author))
                : plainName(a.shownTitle).compareTo(plainName(b.shownTitle)),
          _CatalogueSort.defaultOrder => a.key.compareTo(b.key),
        };
      });
      parts.sort((a, b) {
        final date = _dates.sorts ? _compareDates(a.info, b.info) : 0;
        if (date != 0) return date;
        return switch (_sort) {
          _CatalogueSort.titleAsc => plainName(a.facts.title).compareTo(plainName(b.facts.title)),
          _CatalogueSort.authorAsc => plainName(
            a.info.author ?? '',
          ).compareTo(plainName(b.info.author ?? '')),
          _ => a.id.compareTo(b.id),
        };
      });
    }
    if (authors.isEmpty && works.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Align(
          alignment: Alignment.topCenter,
          child: Message(tr('Nothing found'), icon: Icons.search_off),
        ),
      );
    }
    final selection = CatalogueSelectionSnapshot.fromOffers(
      [
        for (final work in [...authors.expand((a) => a.works), ...works])
          for (final t in work.variants)
            if (includesEdition(t))
              CatalogueSelectionOffer(
                t.id,
                t.licence,
                () => CatalogueMetadataRow(t.info, collectionId: t.collection?.id),
              ),
      ],
      forStore: _restricted != false,
      partial: indexes.missing.isNotEmpty,
    );
    final words = FolioWords.of(context);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 1 + authors.length + parts.length + works.length,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (authors.isNotEmpty) words.plural(authors.length, '1 author', '{0} authors'),
                    if (works.isNotEmpty) words.plural(works.length, '1 work', '{0} works'),
                    tr('Matching editions: {0}', [grouped(selection.editionCount)]),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                _metadataExportButton(selection),
              ],
            ),
          );
        }
        var at = i - 1;
        if (at < authors.length) {
          return AuthorTile(authors[at], matchingEditions: authorCount(authors[at]));
        }
        at -= authors.length;
        if (at < parts.length) {
          final part = parts[at];
          return OfferTile(part.entry, language: true, from: part.shownSource);
        }
        final work = works[at - parts.length];
        return WorkTile(work, author: true, matchingEditions: workCount(work));
      },
    );
  }

  Widget _metadataExportButton(CatalogueSelectionSnapshot selection) => Builder(
    builder: (context) {
      final disabled = selection.editionCount == 0 || _exportingMetadata;
      final partial = selection.partial;
      return Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton.icon(
            onPressed: disabled
                ? null
                : () =>
                      _saveMetadata(context, selection, format: _MetadataExportFormat.editionsTsv),
            icon: const Icon(Icons.download),
            label: Text('${tr('Export')} (TSV)'),
          ),
          PopupMenuButton<_MetadataExportFormat>(
            enabled: !disabled,
            tooltip: tr('More export formats'),
            onSelected: (format) => _saveMetadata(context, selection, format: format),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _MetadataExportFormat.workbookXlsx,
                child: Text(tr('Workbook (XLSX)')),
              ),
              PopupMenuItem(
                value: _MetadataExportFormat.editionsJsonl,
                child: Text(tr('Editions (JSONL)')),
              ),
              PopupMenuItem(
                value: _MetadataExportFormat.authorsTsv,
                child: Text(tr('Authors (TSV)')),
              ),
              PopupMenuItem(
                value: _MetadataExportFormat.authorsJsonl,
                child: Text(tr('Authors (JSONL)')),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      tr('More formats'),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: disabled
                            ? Theme.of(context).disabledColor
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 18,
                    color: disabled
                        ? Theme.of(context).disabledColor
                        : Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
          TextButton.icon(
            key: const ValueKey('save-catalogue-scope'),
            onPressed: disabled || partial ? null : () => _saveScope(selection),
            icon: const Icon(Icons.saved_search, size: 18),
            label: Text(tr('Save scope')),
          ),
          if (partial)
            Tooltip(
              message: tr('Some collection indexes are still loading; export may be incomplete.'),
              child: Text(
                tr('Partial index'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      );
    },
  );

  Future<void> _saveScope(CatalogueSelectionSnapshot selection) async {
    final shelf = ShelfScope.of(context);
    final installed = shelf.packs.map((p) => p.id).toSet();
    final missing = selection.editionIds.where((id) => !installed.contains(id)).length;
    var name = _query.trim();
    final savedName = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(tr('Save scope')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Matching editions: {0}', [grouped(selection.editionCount)])),
                if (missing > 0)
                  Text(
                    FolioWords.of(context).plural(
                      missing,
                      '1 edition needs downloading before searching.',
                      '{0} editions need downloading before searching.',
                    ),
                  ),
                TextFormField(
                  initialValue: name,
                  decoration: InputDecoration(labelText: tr('Scope name')),
                  onChanged: (value) => update(() => name = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
            TextButton(
              onPressed: name.trim().isEmpty ? null : () => Navigator.pop(context, name.trim()),
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (!mounted || savedName == null) return;
    try {
      final scope = await shelf.upsertSearchScope(selection.toSearchScope(savedName));
      if (mounted) shelf.notices.say(tr('Saved scope: {0}', [scope.name]));
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _saveMetadata(
    BuildContext buttonContext,
    CatalogueSelectionSnapshot selection, {
    required _MetadataExportFormat format,
  }) async {
    final shelf = ShelfScope.of(context);
    final box = buttonContext.findRenderObject() as RenderBox?;
    final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _exportingMetadata = true);
    try {
      final rows = selection.rows;
      final forStore = selection.forStore;
      final partial = selection.partial;
      final suffix = partial ? '-partial' : '';
      final (name, bytes) = switch (format) {
        _MetadataExportFormat.editionsTsv => (
          'corpus-metadata$suffix.tsv',
          utf8.encode(exportCatalogueMetadataTsv(rows, forStore: forStore)),
        ),
        _MetadataExportFormat.editionsJsonl => (
          'corpus-metadata$suffix.jsonl',
          utf8.encode(exportCatalogueMetadataJsonl(rows, forStore: forStore, partial: partial)),
        ),
        _MetadataExportFormat.workbookXlsx => (
          'corpus-metadata$suffix.xlsx',
          exportCatalogueMetadataXlsx(rows, forStore: forStore, partial: partial),
        ),
        _MetadataExportFormat.authorsTsv => (
          'corpus-authors$suffix.tsv',
          utf8.encode(exportCatalogueAuthorMetadataTsv(rows, forStore: forStore)),
        ),
        _MetadataExportFormat.authorsJsonl => (
          'corpus-authors$suffix.jsonl',
          utf8.encode(
            exportCatalogueAuthorMetadataJsonl(rows, forStore: forStore, partial: partial),
          ),
        ),
      };
      if (await saveFile(name, bytes, from: from)) {
        shelf.notices.say(
          partial ? tr('{0} is ready (partial index)', [name]) : tr('{0} is ready', [name]),
        );
      }
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _exportingMetadata = false);
    }
  }

  List<_MetadataOffer> _eligibleOffers(SourceIndexes indexes, List<CatalogueEntry> catEntries) {
    final found = <_MetadataOffer>[];
    if (_collectionId == null || _collectionId == _catalogueFilterId) {
      for (final e in catEntries) {
        final info = cachedEntryInfo(e);
        if (_language != null && info.language.split('-').first != _language) continue;
        if (!(_coverage?.matches(info.language, info.id) ?? true)) continue;
        if (!_matchesLicence(info.licence, _licence)) continue;
        if (!_matchesQuality(isPoorOcrInfo(info))) continue;
        if (!_matchesQueryInfo(info, _query)) continue;
        if (!_matchesDates(info)) continue;
        found.add((
          e,
          tr('Catalogue'),
          arabicMarkLabel(info.language, info.id, _coverage),
          null,
          null,
          info.id,
          info.licence,
        ));
      }
    }
    if (_collectionId != _catalogueFilterId) {
      for (final (c, works) in indexes.available) {
        if (_collectionId != null && c.id != _collectionId) continue;
        for (final w in indexes.search(c, works, _query)) {
          if (_language != null && w.language.split('-').first != _language) continue;
          if (!(_coverage?.matches(w.language, w.id) ?? true)) continue;
          if (!_matchesQuality(w.poorOcr)) continue;
          final lic = Licence.parse(w.licence ?? c.licence);
          if (!_matchesLicence(lic, _licence)) continue;
          final entry = c.entry(w);
          if (_dates.filters && !_matchesDates(cachedEntryInfo(entry))) continue;
          found.add((
            entry,
            widget.collection == null ? trMessage(c.title) : null,
            [?arabicMarkLabel(w.language, w.id, _coverage), ?w.description].join(' · '),
            w.group,
            c.id,
            w.id,
            lic,
          ));
        }
      }
    }

    return found;
  }

  /// Counts in author mode follow the same author/work search scope (a matched
  /// work contributes its eligible variants), including facsimile witnesses.
  Iterable<PackInfo> _authorFacetScope(
    Corpus<CorpusText> corpus,
    SourceIndexes indexes,
    List<CatalogueEntry> catEntries,
  ) sync* {
    final query = plainName(_query).split(' ').where((w) => w.isNotEmpty).toList();
    bool names(String name) {
      final hay = ' ${plainName(name)}';
      return query.every((w) => hay.contains(' $w'));
    }

    final authority = catalogueSearchAuthority(_query);
    final ids = query.isEmpty || authority != null
        ? const <String>{}
        : {
            for (final e in catEntries)
              if (_matchesQueryInfo(e.info(), _query)) e.info().id,
            for (final (c, works) in indexes.available)
              for (final w in indexes.search(c, works, _query)) w.id,
          };
    for (final a in corpus.authors) {
      if (authority != null && !matchesCatalogueAuthority(a.author, authority)) continue;
      if (_letter != null && !plainName(a.author).toUpperCase().startsWith(_letter!)) continue;
      final known = '${a.author} ${shownAuthor(a.author)} ${a.spellings.join(' ')}';
      final authorMatches =
          query.isEmpty || authority != null || a.author.isNotEmpty && names(known);
      for (final w in a.works) {
        final matches =
            authorMatches ||
            names('$known ${w.title} ${w.shownTitle}') ||
            w.translators.any(names) ||
            w.variants.any(
              (t) =>
                  ids.contains(t.id) ||
                  t.isScan &&
                      (_matchesQueryInfo(t.info, _query) ||
                          (t.facsimile?.witness.matches(_query) ?? false)),
            );
        if (matches) {
          for (final t in w.variants) {
            if (_passesBasic(t)) yield t.info;
          }
        }
      }
    }
  }

  Future<void> _openDates() async {
    final selection = await showDialog<CatalogueDateSelection>(
      context: context,
      builder: (_) => CatalogueChronologyDialog(_dates),
    );
    if (mounted && selection != null) setState(() => _dates = selection);
  }

  Future<void> _openFacets(SourceIndexes indexes, List<CatalogueEntry> catEntries) async {
    setState(() => _openingFacets = true);
    try {
      final Iterable<PackInfo> scope;
      if (widget.collection == null && _byAuthor) {
        final corpus = indexes.missing.isNotEmpty
            ? indexes.partialCorpus
            : await corpusFor(ShelfScope.of(context));
        if (!mounted) return;
        scope = _authorFacetScope(corpus, indexes, catEntries);
      } else {
        scope = _eligibleOffers(indexes, catEntries).map((row) => row.$1.info());
      }
      final seen = <String>{};
      final rows = [
        for (final info in scope)
          if (seen.add(info.id)) _claims(info),
      ];
      if (!mounted) return;
      final selection = await showDialog<CatalogueSelections>(
        context: context,
        builder: (_) => CatalogueFacetDialog(rows: rows, selections: _facets),
      );
      if (mounted && selection != null) setState(() => _facets = selection);
    } catch (e) {
      if (mounted) ShelfScope.of(context).notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _openingFacets = false);
    }
  }

  Widget _list(BuildContext context, SourceIndexes indexes, List<CatalogueEntry> catEntries) {
    final all = indexes.available;
    const sides = EdgeInsets.symmetric(horizontal: 20);
    if (widget.collection == null && _byAuthor) {
      if (indexes.missing.isNotEmpty) {
        return _authors(context, indexes.partialCorpus, indexes, catEntries);
      }
      return Later<Corpus<CorpusText>>(
        corpusFor(ShelfScope.of(context)),
        (corpus) => _authors(context, corpus, indexes, catEntries),
        explain: explain,
      );
    }
    if (widget.collection == null && !_hasFilters) {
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
    final base = _eligibleOffers(indexes, catEntries);
    final seen = <String>{};
    final found = [
      for (final row in base)
        if (row.$7.availableInCorpus(forStore: _restricted != false) &&
            (_facets.isEmpty || _matchesFacets(cachedEntryInfo(row.$1))) &&
            seen.add(row.$6))
          row,
    ];

    if (_dates.sorts || _sort != _CatalogueSort.defaultOrder) {
      final authorCounts = _sort == _CatalogueSort.editionCountDesc
          ? <String, int>{
              for (final row in found) plainName(authorGroupOf(cachedEntryInfo(row.$1))): 0,
            }
          : const <String, int>{};
      if (_sort == _CatalogueSort.editionCountDesc) {
        for (final row in found) {
          final key = plainName(authorGroupOf(cachedEntryInfo(row.$1)));
          authorCounts[key] = (authorCounts[key] ?? 0) + 1;
        }
      }
      found.sort((a, b) {
        final x = cachedEntryInfo(a.$1), y = cachedEntryInfo(b.$1);
        final date = _dates.sorts ? _compareDates(x, y) : 0;
        if (date != 0) return date;
        return switch (_sort) {
          _CatalogueSort.authorAsc =>
            plainName(authorGroupOf(x)).compareTo(plainName(authorGroupOf(y))) != 0
                ? plainName(authorGroupOf(x)).compareTo(plainName(authorGroupOf(y)))
                : plainName(x.shownTitle).compareTo(plainName(y.shownTitle)),
          _CatalogueSort.titleAsc =>
            plainName(x.shownTitle).compareTo(plainName(y.shownTitle)) != 0
                ? plainName(x.shownTitle).compareTo(plainName(y.shownTitle))
                : x.id.compareTo(y.id),
          _CatalogueSort.editionCountDesc =>
            (authorCounts[plainName(authorGroupOf(y))] ?? 0).compareTo(
                      authorCounts[plainName(authorGroupOf(x))] ?? 0,
                    ) !=
                    0
                ? (authorCounts[plainName(authorGroupOf(y))] ?? 0).compareTo(
                    authorCounts[plainName(authorGroupOf(x))] ?? 0,
                  )
                : plainName(authorGroupOf(x)).compareTo(plainName(authorGroupOf(y))),
          _CatalogueSort.defaultOrder => x.id.compareTo(y.id),
        };
      });
    }

    final selection = CatalogueSelectionSnapshot.fromOffers(
      [
        for (final row in found)
          CatalogueSelectionOffer(
            row.$6,
            row.$7,
            () => CatalogueMetadataRow(cachedEntryInfo(row.$1), collectionId: row.$5),
          ),
      ],
      forStore: _restricted != false,
      partial: indexes.missing.isNotEmpty,
    );

    if (widget.collection != null && !_hasFilters && found.any((item) => item.$4 != null)) {
      final groups = <String, List<(CatalogueEntry, String?, String)>>{};
      for (final (entry, _, note, group, _, id, _) in found) {
        groups.putIfAbsent(group ?? '', () => []).add((entry, note, id));
      }
      final flat = <Object>[
        for (final MapEntry(key: group, value: items) in groups.entries) ...[
          if (group.isNotEmpty) group,
          ...items,
        ],
      ];
      final theme = Theme.of(context).textTheme;
      final words = FolioWords.of(context);
      final c = widget.collection!;
      return ListView.builder(
        padding: sides,
        itemCount: flat.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    [
                      words.plural(selection.editionCount, '1 edition', '{0} editions'),
                      words.message(c.about),
                      c.credit,
                    ].join(' · '),
                    style: theme.bodySmall,
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _metadataExportButton(selection),
                ),
              ],
            );
          }
          final item = flat[i - 1];
          if (item is String) {
            return Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 2),
              child: Text(item, style: theme.titleMedium),
            );
          }
          final (entry, note, id) = item as (CatalogueEntry, String?, String);
          return OfferTile(entry, key: ValueKey(id), language: true, note: note);
        },
      );
    }

    return ListView.builder(
      padding: sides,
      itemCount: found.length + 1,
      itemBuilder: (context, i) {
        if (i > 0) {
          final (entry, from, note, _, _, id, _) = found[i - 1];
          return OfferTile(entry, key: ValueKey(id), language: true, note: note, from: from);
        }
        if (found.isEmpty) return Message(tr('Nothing found'), icon: Icons.search_off);
        final words = FolioWords.of(context);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  words.plural(selection.editionCount, '1 edition', '{0} editions'),
                  if (widget.collection case final c?) ...[words.message(c.about), c.credit],
                ].join(' · '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              _metadataExportButton(selection),
            ],
          ),
        );
      },
    );
  }
}
