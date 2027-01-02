import 'dart:async';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/catalogue_facets.dart';
import '../parts/catalogue_chronology.dart';
import '../parts/common.dart';
import '../parts/deferred_page.dart';
import '../parts/offers.dart';
import '../parts/status_bar.dart';
import '../parts/work_texts.dart';
import '../words/words.dart';
import 'search_all_page.dart';
import 'terminology_page.dart' deferred as _terminology_page;
import 'commentary_map_page.dart';

/// Opens the page of the work that [info] is a text of.
Future<void> openWork(BuildContext context, PackInfo info) async {
  final shelf = ShelfScope.read(context);
  final work = await workWith(shelf, info);
  if (!context.mounted) return;
  if (work == null) {
    shelf.notices.say(tr('No other texts of this work are known.'));
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkPage(work)));
}

/// An author in a list, with what there is of them.
class AuthorTile extends StatelessWidget {
  const AuthorTile(this.author, {super.key, this.matchingEditions});

  final AuthorGroup<CorpusText> author;
  final int? matchingEditions;

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context), works = author.works;
    final languages = {
      for (final w in works)
        for (final l in w.languages) l.language,
    }.toList()..sort((a, b) => variantLanguageRank(a) - variantLanguageRank(b));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(shownAuthor(author.author)),
      subtitle: Text(
        [
          works.length == 1
              ? works.single.shownTitle
              : words.plural(works.length, '1 work', '{0} works'),
          if (matchingEditions case final count?)
            words.plural(count, '1 matching edition', '{0} matching editions')
          else
            words.plural(author.variantCount, '1 text', '{0} texts'),
          _named(languages),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      // A list of one work would be a step for nothing.
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => works.length == 1 ? WorkPage(works.single) : AuthorPage(author),
        ),
      ),
    );
  }
}

String _named(List<String> languages) => [
  for (final l in languages.take(8)) trLanguage(l),
  if (languages.length > 8) '+${languages.length - 8}',
].join(', ');

/// A work in a list, with the languages it can be read in. If it has one text only, that
/// stands there itself: a page for it would be a step for nothing.
class WorkTile extends StatelessWidget {
  const WorkTile(this.work, {super.key, this.author = false, this.matchingEditions});

  final CorpusWork work;
  final int? matchingEditions;

  /// Whether to name the author, among works of many.
  final bool author;

  @override
  Widget build(BuildContext context) {
    // A volume opens where the work begins in it, which its page knows.
    if (work.variants case [final only] when !work.holdsMore(only.id) && work.relatedIds.isEmpty) {
      return only.isScan
          ? only.facsimile?.tile(alone: true) ?? const SizedBox.shrink()
          : OfferTile(only.entry, language: true, from: only.shownSource);
    }
    final words = FolioWords.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(work.shownTitle),
      subtitle: Text(
        [
          if (author && work.author.isNotEmpty) shownAuthor(work.author),
          _named([for (final l in work.languages) l.language]),
          if (matchingEditions case final count?)
            words.plural(count, '1 matching edition', '{0} matching editions')
          else
            words.plural(work.variants.length, '1 text', '{0} texts'),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkPage(work))),
    );
  }
}

/// The works of an author.
class AuthorPage extends StatefulWidget {
  const AuthorPage(this.author, {super.key});

  final AuthorGroup<CorpusText> author;

  @override
  State<AuthorPage> createState() => _AuthorPageState();
}

typedef _IndexedWork = ({CorpusWork work, List<String> names});

class _AuthorPageState extends State<AuthorPage> {
  String _query = '';
  final _queryField = TextEditingController();
  @override
  void dispose() {
    _queryField.dispose();
    super.dispose();
  }

  (AuthorGroup<CorpusText>, String, List<_IndexedWork>)? _indexCache;

  List<_IndexedWork> _indexedWorks() {
    final author = widget.author, language = appLanguage;
    if (_indexCache case (final cachedAuthor, final cachedLanguage, final indexed)
        when identical(cachedAuthor, author) && cachedLanguage == language) {
      return indexed;
    }
    final indexed = [
      for (final w in author.works)
        (
          work: w,
          names: [
            plainName(w.shownTitle),
            ...allWorkSearchVariants(author.author, w.title),
            ...allWorkSearchVariants(author.author, w.shownTitle),
            for (final t in w.translators) plainName(t),
            for (final l in w.languages) plainName(trLanguage(l.language)),
            for (final t in w.variants) plainName(t.facts.title),
          ],
        ),
    ];
    _indexCache = (author, language, indexed);
    return indexed;
  }

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context), works = widget.author.works;
    final trimmedQuery = _query.trim();
    final queryKeys = trimmedQuery.isEmpty
        ? const <String>[]
        : {
            plainName(trimmedQuery),
            fold(trimmedQuery, 'grc'),
            fold(trimmedQuery, 'ar'),
            fold(trimmedQuery, 'he'),
            ...judaeoArabicSearchKeys(trimmedQuery),
          }.where((k) => k.isNotEmpty).toList(growable: false);
    final found = queryKeys.isEmpty
        ? works
        : [
            for (final entry in _indexedWorks())
              if (entry.names.any((n) => queryKeys.any(n.contains))) entry.work,
          ];
    final authorRecord = lookupScholarlyAuthor(widget.author.author);
    final chronology = CatalogueAuthorChronology(
      forStore: storeBuild || (ShelfScope.maybeOf(context)?.forStore ?? false),
    );
    final dateClaims = chronology.claimsFor(chronology.authorIdForName(widget.author.author));
    return Scaffold(
      appBar: AppBar(title: Text(shownAuthor(widget.author.author))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
            itemCount: found.length + 1,
            itemBuilder: (context, i) => i > 0
                ? WorkTile(found[i - 1], key: ValueKey(found[i - 1].key))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (works.length > 12)
                        TextField(
                          controller: _queryField,
                          onChanged: (text) => setState(() => _query = text),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: tr('Title or translator'),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: tr('Clear'),
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _queryField.clear();
                                      setState(() => _query = '');
                                    },
                                  ),
                          ),
                        ),
                      // Keep the search and results together on narrow screens.
                      // Clearing the search restores the full author evidence.
                      if (trimmedQuery.isEmpty) ...[
                        if (authorRecord != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: _ScholarlyAuthorityStrip(
                              canonicalId: authorRecord.id,
                              floruit: dateClaims.isEmpty ? authorRecord.floruit : '',
                              variantsLabel: tr('Script variants'),
                              variants: authorRecord.scriptVariants,
                            ),
                          ),
                        CatalogueAuthorDateEvidence(dateClaims),
                        _AuthorDossierCard(
                          authorName: widget.author.author,
                          editions: [
                            for (final w in works)
                              for (final t in w.variants) t.info,
                          ],
                          forStore: storeBuild || (ShelfScope.maybeOf(context)?.forStore ?? false),
                        ),
                      ],
                      if (found.isEmpty)
                        Message(tr('Nothing found'), icon: Icons.search_off)
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            words.plural(found.length, '1 work', '{0} works'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A work in all its languages, editions and translations.
class WorkPage extends StatefulWidget {
  const WorkPage(this.work, {super.key});

  final CorpusWork work;

  @override
  State<WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends State<WorkPage> {
  Shelf? _shelf;
  CorpusWork? _work;
  Future<List<(CorpusWork, CorpusText?)?>>? _related;
  Future<Corpus<CorpusText>>? _corpus;

  void _syncFutures(Shelf shelf) {
    final work = widget.work;
    if (identical(_shelf, shelf) && identical(_work, work)) return;
    _shelf = shelf;
    _work = work;
    _related = work.relatedIds.isNotEmpty
        ? Future.wait<(CorpusWork, CorpusText?)?>([
            for (final id in work.relatedIds) knownText(shelf, id),
          ])
        : null;
    _corpus = work.book != null ? corpusFor(shelf) : null;
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final work = widget.work;
    _syncFutures(shelf);
    final workRecord = lookupScholarlyWork(work.title, author: work.author);
    final authorRecord = work.author.isEmpty ? null : lookupScholarlyAuthor(work.author);
    final chronology = CatalogueAuthorChronology(forStore: storeBuild || shelf.forStore);
    final dateClaims = chronology.claimsFor(chronology.authorIdForName(work.author));
    return PageFrame(
      title: work.shownTitle,
      children: [
        // The title of a Bible is its author already.
        if (work.author != work.title && work.author.isNotEmpty)
          Text(shownAuthor(work.author), style: Theme.of(context).textTheme.titleMedium),
        if (workRecord != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: _ScholarlyAuthorityStrip(
              canonicalId: workRecord.id,
              floruit: dateClaims.isEmpty ? authorRecord?.floruit ?? '' : '',
              variantsLabel: tr('Title variants'),
              variants: workRecord.titleVariants,
            ),
          ),
          if (ReceptionGraph().forWork(workRecord.id) case final links when links.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: _ReceptionLinksSection(workId: workRecord.id, links: links),
            ),
        ],
        FutureBuilder<List<CommentaryMapDocument>>(
          future: shelf.listCommentaryMaps(
            workId: workRecord?.id,
            packIds: [for (final v in work.variants) v.id],
          ),
          builder: (context, snap) {
            final maps = snap.data;
            if (maps == null || maps.isEmpty) return const SizedBox.shrink();
            final variantIds = [for (final v in work.variants) v.id];
            return Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final map in maps)
                    ActionChip(
                      key: ValueKey('work-commentary-map-${map.id}'),
                      avatar: const Icon(Icons.compare_arrows, size: 16),
                      label: Text('${map.title} (${map.units.length})'),
                      onPressed: () {
                        final initialKey = map.editionKeyForWork(
                          workId: workRecord?.id,
                          packIds: variantIds,
                        );
                        unawaited(
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CommentaryMapPage(document: map, initialFromKey: initialKey),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
        CatalogueAuthorDateEvidence(dateClaims),
        CatalogueFacetEvidence(
          catalogueEvidenceFor(
            work.variants
                .where((t) => t.licence.availableInCorpus(forStore: storeBuild || shelf.forStore))
                .map((t) => t.info),
            forStore: storeBuild || shelf.forStore,
          ),
        ),
        _EditionDossierCard(
          editions: [for (final t in work.variants) t.info],
          forStore: storeBuild || shelf.forStore,
        ),
        WorkTexts(work),
        if (_related case final related?)
          FutureBuilder<List<(CorpusWork, CorpusText?)?>>(
            future: related,
            builder: (context, snapshot) {
              final texts = snapshot.data?.map((row) => row?.$2).whereType<CorpusText>().toList();
              if (texts == null || texts.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(tr('Related works')),
                  for (final t in texts) OfferTile(t.entry, language: true, from: t.shownSource),
                ],
              );
            },
          ),
        // Whoever looks for a translation of Genesis finds it in a Bible.
        if (_corpus case final corpusFuture?)
          FutureBuilder<Corpus<CorpusText>>(
            future: corpusFuture,
            builder: (context, corpus) =>
                switch (corpus.data?.authors.firstOrNull?.works.firstOrNull) {
                  final bible? when bible.title == bibleAuthor => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(tr('Whole Bibles, which contain this book too')),
                      WorkTile(bible),
                    ],
                  ),
                  _ => const SizedBox.shrink(),
                },
          ),
      ],
    );
  }
}

/// Compact canonical authority metadata and multilingual script/title variants (`SCH-04`).
class _ScholarlyAuthorityStrip extends StatelessWidget {
  const _ScholarlyAuthorityStrip({
    required this.canonicalId,
    required this.variantsLabel,
    required this.variants,
    this.floruit = '',
  });

  final String canonicalId;
  final String floruit;
  final String variantsLabel;
  final Map<String, List<String>> variants;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${tr('Canonical ID')}: $canonicalId',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFamily: 'monospace',
                ),
              ),
              if (floruit.isNotEmpty)
                Text(floruit, style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
          if (variants.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              variantsLabel,
              style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final entry in variants.entries)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${entry.key}: ${entry.value.join(', ')}',
                      style: textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Reviewed, citable directional base-work ↔ derivative ↔ translation links
/// with one-tap CAT-07 search-scope creation (`SCH-10` / `CAT-06`).
class _ReceptionLinksSection extends StatelessWidget {
  const _ReceptionLinksSection({required this.workId, required this.links});

  final String workId;
  final List<ReceptionLink> links;

  String _relationLabel(ReceptionRelationKind relation) => switch (relation) {
    ReceptionRelationKind.translation => tr('Translation'),
    ReceptionRelationKind.commentary => tr('Commentary'),
    ReceptionRelationKind.gloss => tr('Gloss'),
    ReceptionRelationKind.abridgement => tr('Abridgement'),
    ReceptionRelationKind.verseAdaptation => tr('Verse adaptation'),
    ReceptionRelationKind.continuation => tr('Continuation'),
    ReceptionRelationKind.quotation => tr('Quotation'),
    ReceptionRelationKind.refutation => tr('Refutation'),
    ReceptionRelationKind.reception => tr('Reception'),
  };

  String _statusLabel(ReceptionReviewStatus status) => switch (status) {
    ReceptionReviewStatus.reviewed => tr('Reviewed'),
    ReceptionReviewStatus.editorial => tr('Editorial'),
    ReceptionReviewStatus.candidate => tr('Candidate'),
  };

  Future<void> _openRelated(BuildContext context, WorkRelationNode node) async {
    final shelf = ShelfScope.of(context);
    try {
      final corpus = await corpusFor(shelf);
      if (!context.mounted) return;
      final target = node.relatedWork;
      if (target == null) return;
      // Match the exact reviewed author AND work; never navigate to a
      // similarly named work or silently substitute an installed translation.
      final matches = catalogueWorksForAuthority(corpus, target);
      if (matches.isEmpty) {
        shelf.notices.say(tr('No catalogue edition of this related work was found.'));
        return;
      }
      final work = matches.length == 1
          ? matches.single
          : await showDialog<CorpusWork>(
              context: context,
              builder: (context) => SimpleDialog(
                title: Text(node.relatedTitle),
                children: [
                  for (final match in matches)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, match),
                      child: Text('${match.shownTitle} · ${match.variants.length}'),
                    ),
                ],
              ),
            );
      if (!context.mounted || work == null) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkPage(work)));
    } catch (e) {
      if (context.mounted) shelf.notices.say(explain(e));
    }
  }

  Widget _nodeTile(BuildContext context, WorkRelationNode node, {required bool showDivider}) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final link = node.link;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDivider) const Divider(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _relationLabel(link.relation),
                style: textTheme.labelSmall?.copyWith(color: scheme.onSecondaryContainer),
              ),
            ),
            Text(
              _statusLabel(link.status),
              style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (node.isExternalUnresolved)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tr('External / unresolved'),
                  style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            Text(
              '${link.sourceLanguage} → ${link.targetLanguage}',
              style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (link.agent.isNotEmpty)
              Text(
                link.date.isEmpty ? link.agent : '${link.agent} (${link.date})',
                style: textTheme.bodySmall,
              ),
          ],
        ),
        if (link.sourceWorkId != link.targetWorkId)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: node.relatedWork == null || ShelfScope.maybeOf(context) == null
                ? Text(
                    node.direction == WorkLinkDirection.baseWork
                        ? '← ${node.relatedTitle}'
                        : '→ ${node.relatedTitle}',
                    style: textTheme.bodyMedium,
                  )
                : Tooltip(
                    message: tr('Open related work'),
                    child: TextButton.icon(
                      key: ValueKey('related-work-${node.relatedWorkId}'),
                      onPressed: () => _openRelated(context, node),
                      icon: Icon(
                        node.direction == WorkLinkDirection.baseWork
                            ? Icons.arrow_back
                            : Icons.arrow_forward,
                        size: 16,
                      ),
                      label: Text(node.relatedTitle),
                      style: TextButton.styleFrom(alignment: AlignmentDirectional.centerStart),
                    ),
                  ),
          ),
        if (link.evidence.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(link.evidence, style: textTheme.bodySmall),
          ),
        if (link.citation.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              link.citation,
              style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }

  Widget _groupBlock(BuildContext context, String heading, List<WorkRelationNode> nodes) {
    if (nodes.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          for (final (idx, node) in nodes.indexed) _nodeTile(context, node, showDivider: idx > 0),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final shelf = ShelfScope.maybeOf(context);
    final graph = ReceptionGraph(links: links);
    final view = graph.relationsFor(workId, installed: shelf?.packs ?? const []);
    final relatedInstalled = view.installedIds();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr('Translation and reception'),
                style: textTheme.labelLarge?.copyWith(color: scheme.primary),
              ),
              if (shelf != null && relatedInstalled.isNotEmpty)
                ActionChip(
                  key: const ValueKey('search-related-scope'),
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.saved_search, size: 16),
                  label: Text(tr('Search related texts')),
                  onPressed: () async {
                    final scope = view.toSearchScope(installed: shelf.packs);
                    final persisted = await shelf.upsertSearchScope(scope);
                    if (!context.mounted) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SearchAllPage(initialScopeId: persisted.id),
                      ),
                    );
                  },
                ),
              ActionChip(
                key: const ValueKey('reception-copy-tsv'),
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.copy, size: 16),
                label: Text(tr('Copy TSV')),
                onPressed: () =>
                    unawaited(Clipboard.setData(ClipboardData(text: exportReceptionTsv(links)))),
              ),
              ActionChip(
                key: const ValueKey('reception-copy-markdown'),
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.article_outlined, size: 16),
                label: const Text('Markdown'),
                onPressed: () => unawaited(
                  Clipboard.setData(ClipboardData(text: exportReceptionMarkdown(links))),
                ),
              ),
              ActionChip(
                key: const ValueKey('reception-copy-graphml'),
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.hub_outlined, size: 16),
                label: const Text('GraphML'),
                onPressed: () => unawaited(
                  Clipboard.setData(ClipboardData(text: exportReceptionGraphMl(links))),
                ),
              ),
            ],
          ),
          if (shelf != null && relatedInstalled.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                tr('Search scope only — does not assert alignment, authorship, or dependence.'),
                style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          _groupBlock(context, tr('Base works'), view.baseWorks),
          _groupBlock(context, tr('Derivatives'), view.derivatives),
          _groupBlock(context, tr('Translations'), view.translations),
          Builder(
            builder: (context) {
              final concordance = shelf?.terminology ?? TerminologyConcordance();
              final bridge = ReceptionGraph().traceTerminology(workId, concordance, limit: 6);
              if (bridge.languages.length < 2 || bridge.concepts.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr('Philosophical terms')} · ${bridge.languages.join(' → ')}',
                      style: textTheme.labelMedium?.copyWith(color: scheme.primary),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final item in bridge.concepts)
                          ActionChip(
                            key: ValueKey('reception-term-${item.concept.id}'),
                            visualDensity: VisualDensity.compact,
                            label: Text(item.concept.label),
                            onPressed: () => unawaited(
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DeferredPage(
                                    load: _terminology_page.loadLibrary,
                                    builder: (_) => _terminology_page.TerminologyPage(
                                      initialQuery: item.concept.label,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

Future<Map<String, Pack>> _loadInstalledPacks(Shelf? shelf, Iterable<PackInfo> editions) async {
  if (shelf == null) return const {};
  final out = <String, Pack>{};
  for (final info in editions) {
    if (!shelf.has(info.id) || out.containsKey(info.id)) continue;
    try {
      out[info.id] = await shelf.open(info.id);
    } on Object {
      // Unreadable or partially installed pack stays unmeasured.
    }
  }
  return out;
}

/// Compact collapsible author scholarly dossier (`CAT-04`).
class _AuthorDossierCard extends StatefulWidget {
  const _AuthorDossierCard({
    required this.authorName,
    required this.editions,
    required this.forStore,
  });

  final String authorName;
  final List<PackInfo> editions;
  final bool forStore;

  @override
  State<_AuthorDossierCard> createState() => _AuthorDossierCardState();
}

class _AuthorDossierCardState extends State<_AuthorDossierCard> {
  bool _expanded = false;
  Future<Map<String, Pack>>? _packsFuture;
  Shelf? _shelf;

  void _ensureLoaded(Shelf? shelf) {
    if (!_expanded) return;
    if (_packsFuture != null && identical(_shelf, shelf)) return;
    _shelf = shelf;
    _packsFuture = _loadInstalledPacks(shelf, widget.editions);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.editions.isEmpty) return const SizedBox.shrink();
    final shelf = ShelfScope.maybeOf(context);
    _ensureLoaded(shelf);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        key: const ValueKey('author-dossier-card'),
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          dense: true,
          initiallyExpanded: _expanded,
          onExpansionChanged: (v) => setState(() {
            _expanded = v;
            if (v) _ensureLoaded(shelf);
          }),
          title: Text(
            tr('Author dossier'),
            style: textTheme.labelLarge?.copyWith(color: scheme.primary),
          ),
          children: [
            FutureBuilder<Map<String, Pack>>(
              future: _packsFuture,
              builder: (context, snap) {
                final dossier = buildAuthorDossier(
                  authorName: widget.authorName,
                  editions: widget.editions,
                  installedPacks: snap.data ?? const {},
                  forStore: widget.forStore,
                );
                final agg = dossier.aggregation;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${tr('Distinct works')}: ${agg.distinctWorkCount}',
                          style: textTheme.bodySmall,
                        ),
                        Text(
                          '${tr('Originals')}: ${agg.originalEditionCount}',
                          style: textTheme.bodySmall,
                        ),
                        Text(
                          '${tr('Translations')}: ${agg.translationEditionCount}',
                          style: textTheme.bodySmall,
                        ),
                        Text(
                          '${tr('Excerpts')}: ${agg.excerptEditionCount}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${tr('Installed')}: ${agg.installedEditionCount}/${agg.totalEditionCount}',
                          style: textTheme.bodySmall,
                        ),
                        if (agg.measuredTokenCount case final tokens?)
                          Text(
                            '${tr('Measured tokens')}: $tokens'
                            '${agg.tokenCountPartial ? ' (${tr('Partial')})' : ''}',
                            style: textTheme.bodySmall,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (dossier.verifiedSourceIds.isEmpty)
                      Text(
                        tr('No verified external source ID'),
                        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      )
                    else
                      Text(
                        '${tr('Verified source IDs')}: '
                        '${dossier.verifiedSourceIds.take(4).map((s) => s.display).join(' · ')}',
                        style: textTheme.bodySmall,
                      ),
                    const SizedBox(height: 6),
                    ActionChip(
                      key: const ValueKey('copy-author-deep-link'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.link, size: 16),
                      label: Text(tr('Copy deep link')),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: dossier.deepLink));
                        shelf?.notices.say(tr('Deep link copied'));
                      },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact collapsible edition technical dossier (`CAT-04`).
class _EditionDossierCard extends StatefulWidget {
  const _EditionDossierCard({required this.editions, required this.forStore});

  final List<PackInfo> editions;
  final bool forStore;

  @override
  State<_EditionDossierCard> createState() => _EditionDossierCardState();
}

class _EditionDossierCardState extends State<_EditionDossierCard> {
  bool _expanded = false;
  Future<Map<String, Pack>>? _packsFuture;
  Shelf? _shelf;

  void _ensureLoaded(Shelf? shelf) {
    if (!_expanded) return;
    if (_packsFuture != null && identical(_shelf, shelf)) return;
    _shelf = shelf;
    _packsFuture = _loadInstalledPacks(shelf, widget.editions);
  }

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final info in widget.editions)
        if (info.licence.availableInCorpus(forStore: widget.forStore)) info,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();
    final shelf = ShelfScope.maybeOf(context);
    _ensureLoaded(shelf);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Material(
        key: const ValueKey('edition-dossier-card'),
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          dense: true,
          initiallyExpanded: _expanded,
          onExpansionChanged: (v) => setState(() {
            _expanded = v;
            if (v) _ensureLoaded(shelf);
          }),
          title: Text(
            tr('Edition dossier'),
            style: textTheme.labelLarge?.copyWith(color: scheme.primary),
          ),
          children: [
            FutureBuilder<Map<String, Pack>>(
              future: _packsFuture,
              builder: (context, snap) {
                final opened = snap.data ?? const <String, Pack>{};
                final dossiers = [
                  for (final info in visible)
                    ?buildEditionDossier(info, pack: opened[info.id], forStore: widget.forStore),
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (idx, d) in dossiers.indexed) ...[
                      if (idx > 0) const Divider(height: 16),
                      Text(
                        '${d.title} (${d.packId} · ${d.language} · ${d.licence})',
                        style: textTheme.labelMedium,
                      ),
                      if (d.originalTitle case final orig?)
                        Text('${tr('Original title')}: $orig', style: textTheme.bodySmall),
                      if (d.sourceRelease case final rel?)
                        Text('${tr('Source release')}: $rel', style: textTheme.bodySmall),
                      Text(
                        d.verifiedSourceIds.isEmpty
                            ? tr('No verified external source ID')
                            : '${tr('Verified source IDs')}: '
                                  '${d.verifiedSourceIds.map((s) => s.display).join(' · ')}',
                        style: textTheme.bodySmall,
                      ),
                      if (d.imprint.editors.isNotEmpty)
                        Text(
                          '${tr('Editors')}: ${d.imprint.editors.join(', ')}',
                          style: textTheme.bodySmall,
                        ),
                      if (d.imprint.translators.isNotEmpty)
                        Text(
                          '${tr('Translators')}: ${d.imprint.translators.join(', ')}',
                          style: textTheme.bodySmall,
                        ),
                      if (d.imprint.editionLabel case final edLabel?)
                        Text('${tr('Imprint')}: $edLabel', style: textTheme.bodySmall),
                      if (d.metrics.installed)
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Text(
                              '${tr('Tokens')}: ${d.metrics.tokenCount}',
                              style: textTheme.bodySmall,
                            ),
                            Text(
                              '${tr('Passages')}: ${d.metrics.passageCount}',
                              style: textTheme.bodySmall,
                            ),
                            Text(
                              '${tr('Printed pages')}: '
                              '${d.metrics.printedPageCount?.toString() ?? tr('Unverified')}',
                              style: textTheme.bodySmall,
                            ),
                            Text(
                              '${tr('Indexed pages')}: ${d.metrics.indexedPageCount ?? 0}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        )
                      else
                        Text(
                          tr('Not installed'),
                          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      if (d.metrics.qualityFlags.isNotEmpty)
                        Text(
                          '${tr('Quality and verification notes')}: '
                          '${d.metrics.qualityFlags.join(' · ')}',
                          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      const SizedBox(height: 4),
                      ActionChip(
                        key: ValueKey('copy-deep-link-${d.packId}'),
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.link, size: 16),
                        label: Text(tr('Copy deep link')),
                        onPressed: () async {
                          final link = d.firstPassageDeepLink ?? d.deepLink;
                          await Clipboard.setData(ClipboardData(text: link));
                          shelf?.notices.say(tr('Deep link copied'));
                        },
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
