import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/catalogue_facets.dart';
import '../parts/catalogue_chronology.dart';
import '../parts/common.dart';
import '../parts/offers.dart';
import '../parts/status_bar.dart';
import '../parts/work_texts.dart';
import '../words/words.dart';
import 'search_all_page.dart';
import 'terminology_page.dart';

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
  const AuthorTile(this.author, {super.key});

  final AuthorGroup<CorpusText> author;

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
  for (final l in languages.take(4)) trLanguage(l),
  if (languages.length > 4) '+${languages.length - 4}',
].join(', ');

/// A work in a list, with the languages it can be read in. If it has one text only, that
/// stands there itself: a page for it would be a step for nothing.
class WorkTile extends StatelessWidget {
  const WorkTile(this.work, {super.key, this.author = false});

  final CorpusWork work;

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
                      if (authorRecord != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ScholarlyAuthorityStrip(
                            canonicalId: authorRecord.id,
                            floruit: dateClaims.isEmpty ? authorRecord.floruit : '',
                            variantsLabel: tr('Script variants'),
                            variants: authorRecord.scriptVariants,
                          ),
                        ),
                      CatalogueAuthorDateEvidence(dateClaims),
                      if (works.length > 12)
                        TextField(
                          onChanged: (text) => setState(() => _query = text),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: tr('Title or translator'),
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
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
        CatalogueAuthorDateEvidence(dateClaims),
        CatalogueFacetEvidence(
          catalogueEvidenceFor(
            work.variants
                .where((t) => t.licence.availableInCorpus(forStore: storeBuild || shelf.forStore))
                .map((t) => t.info),
            forStore: storeBuild || shelf.forStore,
          ),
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
            child: Text(
              node.direction == WorkLinkDirection.baseWork
                  ? '← ${node.relatedTitle}'
                  : '→ ${node.relatedTitle}',
              style: textTheme.bodyMedium,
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
                                  builder: (_) => TerminologyPage(initialQuery: item.concept.label),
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
