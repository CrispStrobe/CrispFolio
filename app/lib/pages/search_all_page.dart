import 'dart:async';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/routes.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/deferred_page.dart';
import '../parts/passage_text.dart';
import '../parts/script_keys.dart';
import '../parts/hits.dart';
import '../theme.dart';
import '../words/words.dart';
import 'lexicon_page.dart' if (dart.library.js_interop) 'lexicon_web.dart';
import 'bilingual_concordance_page.dart'
    if (dart.library.js_interop) 'bilingual_concordance_web.dart';
import 'meaning_page.dart' if (dart.library.js_interop) 'meaning_web.dart';
import 'reader_page.dart';
import 'search_page.dart';
import 'terminology_page.dart' deferred as terminology_page;
import '../parts/typed.dart';

/// What a search in all texts found.
typedef _Found = ({List<(Pack, List<Hit>)> texts, List<String> nothing, List<String> skipped});

/// Searches every text at once, a saved [SearchScope], or the [books] of one work.
class SearchAllPage extends StatefulWidget {
  const SearchAllPage({super.key, this.initialQuery, this.books, this.initialScopeId});

  final String? initialQuery;
  final ({String title, List<String> ids})? books;
  final String? initialScopeId;

  @override
  State<SearchAllPage> createState() => _SearchAllPageState();
}

class _SearchAllPageState extends State<SearchAllPage> {
  late final _field = TextEditingController(text: widget.initialQuery ?? '');
  Query? _query;
  String? _error;
  Future<_Found>? _found;
  var _ranInitial = false;
  late String? _activeScopeId = widget.initialScopeId;
  String? _deletedScopeNotice;
  var _keepBeside = true;
  ({Pack pack, int passage, Query query})? _dockedReading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ranInitial) return;
    _ranInitial = true;
    if (_field.text.trim().isNotEmpty) _run(updateUrl: false, deferRecord: true);
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  ResolvedSearchScope? _resolveActiveScope(Shelf shelf) {
    if (widget.books != null || _activeScopeId == null) return null;
    final scope = shelf.searchScopes.scopeById(_activeScopeId!);
    if (scope == null) return null;
    final lemmasById = {for (final item in shelf.items) item.info.id: item.lemmas};
    return scope.resolve(shelf.packs, lemmasById: lemmasById);
  }

  void _run({bool updateUrl = true, bool record = true, bool deferRecord = false}) {
    ArabicTyping.finish(_field);
    final shelf = ShelfScope.of(context);
    final trimmed = _field.text.trim();
    // The address of the search is that of all texts.
    if (updateUrl && widget.books == null) {
      unawaited(
        SystemNavigator.routeInformationUpdated(
          uri: Uri.parse(tabRouteName(1, query: trimmed)),
          replace: true,
        ),
      );
    }
    setState(() {
      _error = null;
      _found = null;
      if (trimmed.isEmpty) return;
      try {
        final query = _query = Query.parse(_field.text);
        final activeScope = _activeScopeId == null
            ? null
            : shelf.searchScopes.scopeById(_activeScopeId!);
        final targets = _texts(shelf);
        _found = _search(shelf, query, targets);
        if (record && widget.books == null) {
          void saveHistory() {
            if (!mounted) return;
            unawaited(
              shelf.recordSearchQuery(
                query: trimmed,
                scopeId: activeScope?.id,
                scopeName: activeScope?.name,
                layers: query.layers,
              ),
            );
          }

          if (deferRecord) {
            WidgetsBinding.instance.addPostFrameCallback((_) => saveHistory());
          } else {
            saveHistory();
          }
        }
      } on FormatException catch (e) {
        _error = e.message;
      }
    });
  }

  void _replayEntry(Shelf shelf, SearchQueryEntry entry) {
    final lemmasById = {for (final item in shelf.items) item.info.id: item.lemmas};
    final target = shelf.searchScopes.resolveQueryTarget(
      entry,
      shelf.packs,
      lemmasById: lemmasById,
    );
    setState(() {
      _field.text = entry.query;
      _activeScopeId = target.scopeDeleted ? null : entry.scopeId;
      _deletedScopeNotice = target.scopeDeleted ? target.deletedScopeName : null;
    });
    _run(record: false);
  }

  List<PackInfo> _texts(Shelf shelf) {
    if (widget.books case final books?) {
      return [for (final id in books.ids) ?shelf.packById(id)];
    }
    if (_resolveActiveScope(shelf) case final resolved?) {
      return resolved.matched;
    }
    return shelf.packs.where(isText).toList();
  }

  static Future<_Found> _search(Shelf shelf, Query query, List<PackInfo> from) async {
    final texts = <(Pack, List<Hit>)>[], nothing = <String>[], skipped = <String>[];
    for (var i = 0; i < from.length; i++) {
      if (i > 0) await Future<void>.delayed(Duration.zero);
      final info = from[i];
      final pack = await shelf.open(info.id);
      if (query.layers.any((l) => !pack.queryLayers.contains(l))) {
        skipped.add(info.shownTitle);
        continue;
      }
      final hits = query.run(pack);
      hits.isEmpty ? nothing.add(info.shownTitle) : texts.add((pack, hits));
    }
    return (texts: texts, nothing: nothing, skipped: skipped);
  }

  Future<void> _openScopeDialog(Shelf shelf) async {
    final saved = await showDialog<SearchScope>(
      context: context,
      builder: (_) => _ScopeEditorDialog(shelf: shelf),
    );
    if (saved == null || !mounted) return;
    final persisted = await shelf.upsertSearchScope(saved);
    if (!mounted) return;
    setState(() {
      _activeScopeId = persisted.id;
      _deletedScopeNotice = null;
    });
    if (_field.text.trim().isNotEmpty) _run();
  }

  Widget _buildScopeBar(BuildContext context, Shelf shelf, ResolvedSearchScope? resolved) {
    final scopes = shelf.searchScopes.scopes;
    final cs = Theme.of(context).colorScheme;
    final warnings = <String>[
      if (_deletedScopeNotice case final deleted?) tr('Scope deleted: {0}', [deleted]),
      if (resolved != null && resolved.missingIds.isNotEmpty)
        tr('Missing packs: {0}', [resolved.missingIds.join(', ')]),
      if (resolved != null && resolved.changedRevisions.isNotEmpty)
        tr('Changed editions: {0}', [
          [
            for (final c in resolved.changedRevisions)
              '${c.editionId} (${c.savedRevision}→${c.currentRevision})',
          ].join(', '),
        ]),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              key: const ValueKey('scope-chip-all'),
              label: Text(tr('All texts')),
              selected: _activeScopeId == null,
              onSelected: (_) {
                setState(() {
                  _activeScopeId = null;
                  _deletedScopeNotice = null;
                });
                if (_field.text.trim().isNotEmpty) _run();
              },
            ),
            for (final scope in scopes)
              InputChip(
                key: ValueKey('scope-chip-${scope.id}'),
                label: Text(scope.name),
                selected: _activeScopeId == scope.id,
                onSelected: (_) {
                  setState(() {
                    _activeScopeId = scope.id;
                    _deletedScopeNotice = null;
                  });
                  if (_field.text.trim().isNotEmpty) _run();
                },
                deleteButtonTooltipMessage: tr('Delete scope'),
                onDeleted: () {
                  if (_activeScopeId == scope.id) {
                    setState(() => _activeScopeId = null);
                  }
                  unawaited(shelf.deleteSearchScope(scope.id));
                },
              ),
            ActionChip(
              key: const ValueKey('save-scope-chip'),
              avatar: const Icon(Icons.add, size: 16),
              label: Text(tr('Save scope')),
              onPressed: () => unawaited(_openScopeDialog(shelf)),
            ),
          ],
        ),
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            key: const ValueKey('scope-warning-banner'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: cs.secondaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final w in warnings) Text(w, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHistorySection(BuildContext context, Shelf shelf) {
    final store = shelf.searchScopes;
    final saved = store.savedQueries;
    final recent = store.recentQueries;
    final enabled = store.historyEnabled;
    if (saved.isEmpty && recent.isEmpty && enabled) return const SizedBox.shrink();
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (saved.isNotEmpty) ...[
          Text(tr('Starred queries'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final entry in saved)
            ListTile(
              key: ValueKey('saved-query-${entry.id}'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: IconButton(
                tooltip: tr('Star query'),
                icon: const Icon(Icons.star, size: 20),
                onPressed: () => unawaited(shelf.deleteSavedSearchQuery(entry.id)),
              ),
              title: Text(entry.label ?? entry.query),
              subtitle: Text(
                [
                  if (entry.label != null) entry.query,
                  if (entry.scopeName != null) entry.scopeName!,
                ].join(' · '),
                style: small,
              ),
              onTap: () => _replayEntry(shelf, entry),
            ),
          const SizedBox(height: 8),
        ],
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              enabled ? tr('Recent queries') : tr('History paused'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            TextButton(
              key: const ValueKey('toggle-history-logging'),
              onPressed: () => unawaited(shelf.setSearchHistoryEnabled(!enabled)),
              child: Text(enabled ? tr('Pause history') : tr('Resume history')),
            ),
            if (recent.isNotEmpty)
              TextButton(
                key: const ValueKey('clear-recent-history'),
                onPressed: () => unawaited(shelf.clearRecentSearchQueries()),
                child: Text(tr('Clear history')),
              ),
          ],
        ),
        for (final entry in recent.take(8))
          ListTile(
            key: ValueKey('recent-query-${entry.id}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: IconButton(
              key: ValueKey('star-recent-${entry.id}'),
              tooltip: tr('Star query'),
              icon: Icon(entry.starred ? Icons.star : Icons.star_outline, size: 20),
              onPressed: () => unawaited(shelf.toggleStarredQuery(entry.id)),
            ),
            title: Text(entry.query),
            subtitle: entry.scopeName == null ? null : Text(entry.scopeName!, style: small),
            trailing: IconButton(
              key: ValueKey('dismiss-recent-${entry.id}'),
              tooltip: tr('Delete'),
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => unawaited(shelf.dismissRecentSearchQuery(entry.id)),
            ),
            onTap: () => _replayEntry(shelf, entry),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    if (!shelf.packs.any(isText)) {
      return PageFrame(
        title: tr('Search'),
        children: [Message(tr('No texts installed yet. Download some under Texts.'))],
      );
    }
    final resolvedScope = _resolveActiveScope(shelf);
    final wider = _found == null ? null : withOtherSpellings(_field.text);
    final languages = [for (final p in _texts(shelf)) p.language];
    final trimmed = _field.text.trim();
    final isCurrentStarred =
        trimmed.isNotEmpty &&
        shelf.searchScopes.savedQueries.any(
          (q) => q.query == trimmed && q.scopeId == _activeScopeId,
        );
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final docked = wide ? _dockedReading : null;
    void openHit(Pack pack, Hit hit) {
      if (wide && _keepBeside) {
        setState(() => _dockedReading = (pack: pack, passage: hit.passage, query: _query!));
      } else {
        unawaited(openReader(context, pack.info.id, ref: pack.refs[hit.passage], query: _query));
      }
    }

    final searchWidgets = <Widget>[
      Typed(
        _field,
        languages: languages,
        (direction) => TextField(
          controller: _field,
          textDirection: direction,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _run(),
          style: readingStyle(context, 'grc', 19, typed: true).copyWith(height: 1.3),
          decoration: InputDecoration(
            labelText: widget.books == null ? tr('Search in all your texts') : tr('Search'),
            errorText: _error,
            errorMaxLines: 3,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.books == null && trimmed.isNotEmpty)
                  IconButton(
                    key: const ValueKey('star-current-query'),
                    tooltip: tr('Star query'),
                    icon: Icon(isCurrentStarred ? Icons.star : Icons.star_outline),
                    onPressed: () {
                      if (isCurrentStarred) {
                        final match = shelf.searchScopes.savedQueries.firstWhere(
                          (q) => q.query == trimmed && q.scopeId == _activeScopeId,
                        );
                        unawaited(shelf.deleteSavedSearchQuery(match.id));
                      } else {
                        final scope = _activeScopeId == null
                            ? null
                            : shelf.searchScopes.scopeById(_activeScopeId!);
                        unawaited(
                          shelf.saveStarredSearchQuery(
                            query: trimmed,
                            scopeId: scope?.id,
                            scopeName: scope?.name,
                            layers: _query?.layers ?? const [],
                          ),
                        );
                      }
                    },
                  ),
                ?ScriptKeysButton.forLanguages(_field, languages),
                IconButton(tooltip: tr('Search'), icon: const Icon(Icons.search), onPressed: _run),
              ],
            ),
          ),
        ),
      ),
      if (widget.books == null) _buildScopeBar(context, shelf, resolvedScope),
      if (wide)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterChip(
              key: const ValueKey('search-keep-reader-beside'),
              avatar: const Icon(Icons.vertical_split_outlined, size: 16),
              label: Text(tr('Keep reader beside results')),
              selected: _keepBeside,
              onSelected: (v) => setState(() {
                _keepBeside = v;
                if (!v) _dockedReading = null;
              }),
            ),
          ),
        ),
      if (wider != null)
        OtherSpellings(
          onPressed: () {
            _field.text = wider;
            _run();
          },
        ),
      if (_found case final found?)
        Later<_Found>(
          key: ObjectKey(found),
          found,
          explain: explain,
          (f) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (f.texts.isEmpty) Message(tr('Nothing found'), icon: Icons.search_off),
              for (final (pack, hits) in f.texts)
                _InText(
                  pack,
                  hits,
                  _query!,
                  _field.text,
                  onOpenFirst: () => openHit(pack, hits.first),
                ),
              if (f.texts.isNotEmpty && f.nothing.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(tr('Nothing in {0}', [f.nothing.join(', ')]), style: small),
              ],
              if (f.skipped.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Not searched, because the words are not analysed there: '
                    '{0}',
                    [f.skipped.join(', ')],
                  ),
                  style: small,
                ),
              ],
            ],
          ),
        )
      else ...[
        if (widget.books == null) _buildHistorySection(context, shelf),
        const SizedBox(height: 16),
        Text(
          tr(
            'Accents, vowel points and capitals do not matter. "Two words" in quotation marks '
            'stand together, * stands for any letters, and ~ after a word finds other spellings: '
            'iustitia~ also finds iusticia.',
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lightbulb_outline),
          title: Text(tr('Search by meaning')),
          subtitle: Text(tr('Describe a thought, and find it in texts of any language.')),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const MeaningPage())),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.compare_arrows),
          title: Text(tr('Bilingual concordance')),
          subtitle: Text(tr('Search stored word links across installed editions.')),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const LibraryConcordancePage())),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.translate_outlined),
          title: Text(tr('Terminology concordance')),
          subtitle: Text(tr('Browse multilingual concepts and attributed passage matches.')),
          onTap: () => unawaited(
            pushDeferredPage<void>(
              context,
              load: terminology_page.loadLibrary,
              builder: (_) => terminology_page.TerminologyPage(),
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.menu_book_outlined),
          title: Text(tr('Lexicon')),
          subtitle: Text(tr('Words by dictionary form across installed texts.')),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const LexiconPage())),
        ),
      ],
    ];

    if (docked == null) {
      return PageFrame(title: widget.books?.title ?? tr('Search'), children: searchWidgets);
    }

    final dockedPack = docked.pack;
    final dockedPassage = docked.passage.clamp(0, dockedPack.passageCount - 1);
    final windowStart = (dockedPassage - 1).clamp(0, dockedPack.passageCount - 1);
    final windowEnd = (dockedPassage + 2).clamp(0, dockedPack.passageCount - 1);
    final dockedRtl = dockedPack.info.rightToLeft;

    return Scaffold(
      appBar: AppBar(title: Text(widget.books?.title ?? tr('Search'))),
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: searchWidgets,
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 5,
            child: Column(
              key: const ValueKey('search-docked-reader'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dockedPack.info.shownTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${tr('Side-by-side reader')} · '
                                '${shownRef(dockedPack.refs[dockedPassage], dockedPack.info.references)}',
                                style: small,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: tr('Previous'),
                          icon: const Icon(Icons.chevron_left),
                          onPressed: dockedPassage > 0
                              ? () => setState(
                                  () => _dockedReading = (
                                    pack: dockedPack,
                                    passage: dockedPassage - 1,
                                    query: docked.query,
                                  ),
                                )
                              : null,
                        ),
                        IconButton(
                          tooltip: tr('Next'),
                          icon: const Icon(Icons.chevron_right),
                          onPressed: dockedPassage + 1 < dockedPack.passageCount
                              ? () => setState(
                                  () => _dockedReading = (
                                    pack: dockedPack,
                                    passage: dockedPassage + 1,
                                    query: docked.query,
                                  ),
                                )
                              : null,
                        ),
                        TextButton.icon(
                          key: const ValueKey('search-docked-open-full'),
                          onPressed: () => openReader(
                            context,
                            dockedPack.info.id,
                            ref: dockedPack.refs[dockedPassage],
                            query: docked.query,
                          ),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(tr('Open in full reader')),
                        ),
                        IconButton(
                          key: const ValueKey('search-docked-close'),
                          tooltip: tr('Close'),
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _dockedReading = null),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      for (var p = windowStart; p <= windowEnd; p++) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: p == dockedPassage
                                ? BoxDecoration(
                                    color: Theme.of(context).colorScheme.primaryContainer
                                        .withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(8),
                                  )
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  shownRef(dockedPack.refs[p], dockedPack.info.references),
                                  textDirection: dockedRtl ? TextDirection.rtl : TextDirection.ltr,
                                  textAlign: dockedRtl ? TextAlign.right : TextAlign.left,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(color: Theme.of(context).colorScheme.tertiary),
                                ),
                                const SizedBox(height: 4),
                                PassageText(
                                  pack: dockedPack,
                                  from: dockedPack.start(p),
                                  to: dockedPack.end(p),
                                  lead: dockedPack.lead(p),
                                  passage: p,
                                  style: readingStyle(
                                    context,
                                    dockedPack.info.language,
                                    shelf.textSize,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The first passage found in one text, and the way to the others.
class _InText extends StatelessWidget {
  const _InText(this.pack, this.hits, this.query, this.source, {this.onOpenFirst});

  final Pack pack;
  final List<Hit> hits;
  final Query query;
  final String source;
  final VoidCallback? onOpenFirst;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(pack.info.shownTitle),
      HitTile(pack, hits.first, query, onTap: onOpenFirst),
      if (hits.length > 1)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SearchPage(pack: pack, query: source),
              ),
            ),
            child: Text(tr('All {0} passages', [hits.length])),
          ),
        ),
      const Divider(),
    ],
  );
}

class _ScopeEditorDialog extends StatefulWidget {
  const _ScopeEditorDialog({required this.shelf});

  final Shelf shelf;

  @override
  State<_ScopeEditorDialog> createState() => _ScopeEditorDialogState();
}

class _ScopeEditorDialogState extends State<_ScopeEditorDialog> {
  final _nameCtrl = TextEditingController();
  final _langCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _selectedIds = <String>{};
  var _requireLemmas = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _langCtrl.dispose();
    _authorCtrl.dispose();
    super.dispose();
  }

  SearchScope _buildDraft() {
    List<String> split(String s) => [
      for (final p in s.split(','))
        if (p.trim().isNotEmpty) p.trim(),
    ];
    final name = _nameCtrl.text.trim();
    return SearchScope(
      id: '',
      name: name.isEmpty ? 'preview' : name,
      editionIds: _selectedIds,
      facets: SearchScopeFacets(
        languages: split(_langCtrl.text),
        authors: split(_authorCtrl.text),
        requireLemmas: _requireLemmas,
      ),
      pinnedRevisions: SearchScope.snapshotRevisions(_selectedIds, widget.shelf.packs),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = widget.shelf;
    final readable = shelf.packs.where(isText).toList();
    final lemmasById = {for (final item in shelf.items) item.info.id: item.lemmas};
    final draft = _buildDraft();
    final hasCriteria = draft.editionIds.isNotEmpty || draft.facets != null;
    final matchedCount = hasCriteria
        ? draft.resolve(shelf.packs, lemmasById: lemmasById).matched.length
        : 0;
    return AlertDialog(
      title: Text(tr('Save scope')),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('scope-name-field'),
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: tr('Scope name')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('scope-languages-field'),
                controller: _langCtrl,
                decoration: InputDecoration(labelText: tr('Languages (comma-separated)')),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('scope-authors-field'),
                controller: _authorCtrl,
                decoration: InputDecoration(labelText: tr('Authors (comma-separated)')),
                onChanged: (_) => setState(() {}),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _requireLemmas,
                title: Text(tr('Require lemmas')),
                onChanged: (v) => setState(() => _requireLemmas = v ?? false),
              ),
              if (readable.isNotEmpty) ...[
                const Divider(),
                for (final p in readable)
                  CheckboxListTile(
                    key: ValueKey('scope-edition-${p.id}'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _selectedIds.contains(p.id),
                    title: Text(p.shownTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${p.language} · ${p.id}'),
                    onChanged: (checked) => setState(() {
                      checked == true ? _selectedIds.add(p.id) : _selectedIds.remove(p.id);
                    }),
                  ),
              ],
              const SizedBox(height: 8),
              Text(
                tr('Matches {0} installed texts', [matchedCount]),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancel'))),
        FilledButton(
          key: const ValueKey('scope-dialog-save'),
          onPressed: _nameCtrl.text.trim().isEmpty || !hasCriteria
              ? null
              : () => Navigator.of(context).pop(_buildDraft()),
          child: Text(tr('Save')),
        ),
      ],
    );
  }
}
