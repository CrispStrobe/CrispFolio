part of '../details.dart';

/// Verified outgoing citations and incoming backlinks ("cited by") for a
/// single passage in the reader's detail panel.
class _PassageCitations extends StatefulWidget {
  const _PassageCitations(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_PassageCitations> createState() => _PassageCitationsState();
}

class _PassageCitationsState extends State<_PassageCitations> {
  /// Those that lead elsewhere are there at once; those that lead here wait for
  /// the other texts of the library to be read once.
  Future<List<ResolvedCitation>>? _outgoing;
  Future<List<CitationEdge>>? _incoming;
  int? _packCount;
  bool _showAllIncoming = false;

  void _refresh(Shelf shelf) {
    _packCount = shelf.packs.length;
    if (!hasCitationPeers(shelf, widget.pack.info)) {
      _outgoing = null;
      _incoming = null;
      return;
    }
    _outgoing = resolvePassageCitations(shelf, widget.pack, widget.passage);
    _incoming = incomingCitationsForPassage(shelf, widget.pack, widget.passage);
  }

  @override
  void didUpdateWidget(_PassageCitations oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.passage != widget.passage) {
      _showAllIncoming = false;
      _refresh(ShelfScope.read(context));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    if (shelf.packs.length != _packCount) _refresh(shelf);
  }

  @override
  Widget build(BuildContext context) {
    if (!hasCitationPeers(ShelfScope.of(context), widget.pack.info)) return const SizedBox.shrink();
    const limit = 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder(
          future: _outgoing,
          builder: (context, snapshot) => _section(tr('Citations'), [
            for (final r in snapshot.data ?? const <ResolvedCitation>[])
              _CitationTile(
                packId: r.targetPackId,
                ref: r.targetRef,
                display: r.citation.display,
                kind: r.citation.kind,
              ),
          ]),
        ),
        FutureBuilder(
          future: _incoming,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <CitationEdge>[];
            return _section(tr('Cited by'), [
              for (final e in _showAllIncoming ? all : all.take(limit))
                _CitationTile(packId: e.fromPack, ref: e.fromRef, display: e.display, kind: e.kind),
              if (!_showAllIncoming && all.length > limit)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => setState(() => _showAllIncoming = true),
                    child: Text(tr('{0} more', [all.length - limit])),
                  ),
                ),
            ]);
          },
        ),
      ],
    );
  }

  static Widget _section(String title, List<Widget> tiles) => tiles.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SectionTitle(title), ...tiles],
        );
}

class _CitationTile extends StatefulWidget {
  const _CitationTile({
    required this.packId,
    required this.ref,
    required this.display,
    required this.kind,
  });

  final String packId, ref, display;
  final CitationKind kind;

  @override
  State<_CitationTile> createState() => _CitationTileState();
}

class _CitationTileState extends State<_CitationTile> {
  Future<({String text, PackInfo info})?>? _snippet;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _snippet ??= citationSnippet(ShelfScope.of(context), widget.packId, widget.ref);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = shelf.packs.where((p) => p.id == widget.packId).firstOrNull;
    final theme = Theme.of(context).textTheme;
    final accent = citationColor(context, widget.kind);
    final header = info == null
        ? '${widget.ref} · ${widget.packId}'
        : '${shownRef(widget.ref, info.references)} · ${info.shownTitle}';
    return InkWell(
      onTap: () => openReader(context, widget.packId, ref: widget.ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    header,
                    style: theme.bodySmall?.copyWith(color: accent),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  citationKindLabel(widget.kind),
                  style: theme.labelSmall?.copyWith(color: accent),
                ),
              ],
            ),
            Text(widget.display, style: theme.bodySmall),
            FutureBuilder(
              future: _snippet,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (data == null || data.text.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    data.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textDirection: data.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    style: readingStyle(context, data.info.language, shelf.textSize * 0.88),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Surfaces reviewed, editorial, and automatically detected quotation
/// candidates for a passage in the reader detail panel (`SCH-05`), clearly
/// distinguishing reviewed citations from unreviewed lexical candidates.
class _QuotationCandidates extends StatefulWidget {
  const _QuotationCandidates(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_QuotationCandidates> createState() => _QuotationCandidatesState();
}

class _QuotationCandidatesState extends State<_QuotationCandidates> {
  Future<List<QuotationCandidate>>? _candidates;
  int? _packCount;

  void _refresh(Shelf shelf) {
    _packCount = shelf.packs.length;
    final explicit = explicitPassageQuotations(widget.pack, widget.passage);
    final peers = [
      for (final p in shelf.packs)
        if (p.id != widget.pack.info.id &&
            !Shelf.isMachine(p.id) &&
            p.references != 'lexicon' &&
            servesLanguage(p.language, widget.pack.info.language))
          p,
    ].take(6).toList();
    if (explicit.isEmpty && peers.isEmpty) {
      _candidates = SynchronousFuture(const <QuotationCandidate>[]);
      return;
    }
    _candidates = () async {
      final byKey = <String, QuotationCandidate>{for (final q in explicit) q.pairKey: q};
      for (final info in peers) {
        final peer = await openOnce(shelf, info.id);
        final hits = extractPassageQuotationCandidates(
          widget.pack,
          widget.passage,
          peer,
          minSharedTokens: 4,
          maxCandidates: 4,
        );
        for (final hit in hits) {
          final existing = byKey[hit.pairKey];
          if (existing == null ||
              (existing.status == QuotationReviewStatus.candidate &&
                  hit.status != QuotationReviewStatus.candidate)) {
            byKey[hit.pairKey] = hit;
          }
        }
      }
      final merged = byKey.values.toList()
        ..sort((a, b) {
          int rank(QuotationReviewStatus s) => switch (s) {
            QuotationReviewStatus.verified => 0,
            QuotationReviewStatus.editorial => 1,
            QuotationReviewStatus.candidate => 2,
            QuotationReviewStatus.rejected => 3,
          };
          final r = rank(a.status).compareTo(rank(b.status));
          return r != 0 ? r : b.sharedTokens.compareTo(a.sharedTokens);
        });
      return merged.take(8).toList();
    }();
  }

  @override
  void didUpdateWidget(_QuotationCandidates oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.passage != widget.passage) {
      _refresh(ShelfScope.read(context));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    if (shelf.packs.length != _packCount) _refresh(shelf);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<QuotationCandidate>>(
    future: _candidates,
    builder: (context, snapshot) {
      final items = snapshot.data ?? const <QuotationCandidate>[];
      if (items.isEmpty) return const SizedBox.shrink();
      final shelf = ShelfScope.of(context);
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(tr('Quotation candidates')),
          for (final item in items) _tile(context, shelf, theme, colors, item),
        ],
      );
    },
  );

  Widget _tile(
    BuildContext context,
    Shelf shelf,
    ThemeData theme,
    ColorScheme colors,
    QuotationCandidate item,
  ) {
    final info = shelf.packs.where((p) => p.id == item.sourceEditionId).firstOrNull;
    final header = info == null
        ? [if (item.sourceRef.isNotEmpty) item.sourceRef, item.sourceEditionId].join(' · ')
        : '${shownRef(item.sourceRef, info.references)} · ${info.shownTitle}';
    final (badgeLabel, badgeBg, badgeFg) = switch (item.status) {
      QuotationReviewStatus.verified => (
        tr('Reviewed'),
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      QuotationReviewStatus.editorial => (
        tr('Editorial'),
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      QuotationReviewStatus.candidate || QuotationReviewStatus.rejected => (
        tr('Candidate'),
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
    };
    final meta = [
      if (item.sourceAttribution.isNotEmpty) item.sourceAttribution,
      if (item.sourceLicence.isNotEmpty) item.sourceLicence,
    ].join(' · ');

    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  header,
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Text(
                    badgeLabel,
                    style: theme.textTheme.labelSmall?.copyWith(color: badgeFg),
                  ),
                ),
              ),
            ],
          ),
          if (item.citingExcerpt.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '“${item.citingExcerpt}”',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: widget.pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                style: readingStyle(context, widget.pack.info.language, shelf.textSize * 0.88),
              ),
            ),
          if (meta.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
    if (info == null || item.sourceRef.isEmpty) return body;
    return InkWell(
      onTap: () => openReader(context, item.sourceEditionId, ref: item.sourceRef),
      child: body,
    );
  }
}

/// Surfaces comparative topic links for a passage inside `Related passages`
/// (`PARITY-03`), explicitly distinguishing **Shared topic** from **Quotation**
/// and **Reception** and linking to sibling anchors or [ThematicDossierPage].
class _TopicLinks extends StatelessWidget {
  const _TopicLinks(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  Widget build(BuildContext context) {
    final matches = topicsForPassage(pack, passage);
    if (matches.isEmpty) return const SizedBox.shrink();
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(tr('Comparative reading topics')),
        for (final match in matches)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        trMessage(match.dossier.title),
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _badge(
                      theme,
                      switch (match.matchedAnchor.relation) {
                        ThemeRelationKind.sharedTopic => tr('Shared topic'),
                        ThemeRelationKind.quotation => tr('Quotation'),
                        ThemeRelationKind.reception => tr('Reception'),
                      },
                      colors.surfaceContainerHighest,
                      colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    _badge(
                      theme,
                      match.matchedAnchor.review == ThemeReviewStatus.reviewed
                          ? tr('Reviewed')
                          : tr('Candidate'),
                      match.matchedAnchor.review == ThemeReviewStatus.reviewed
                          ? colors.primaryContainer
                          : colors.tertiaryContainer,
                      match.matchedAnchor.review == ThemeReviewStatus.reviewed
                          ? colors.onPrimaryContainer
                          : colors.onTertiaryContainer,
                    ),
                  ],
                ),
                for (final anchor in match.relatedAnchors)
                  InkWell(
                    onTap: () {
                      if (shelf.has(anchor.edition)) {
                        openReader(context, anchor.edition, ref: anchor.ref);
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const ThematicDossierPage()),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${trMessage(anchor.context)} · ${anchor.ref}',
                            style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
                          ),
                          Text(
                            trMessage(anchor.rationale),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _badge(ThemeData theme, String label, Color bg, Color fg) => DecoratedBox(
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(label, style: theme.textTheme.labelSmall?.copyWith(color: fg)),
    ),
  );
}

TerminologyConcordance? _sharedTerminologyCache;
bool _sharedTerminologyHasBuiltins = false;

TerminologyConcordance _sharedTerminology() {
  if (_sharedTerminologyCache == null || (!_sharedTerminologyHasBuiltins && terminologyLoaded)) {
    _sharedTerminologyHasBuiltins = terminologyLoaded;
    _sharedTerminologyCache = TerminologyConcordance();
  }
  return _sharedTerminologyCache!;
}

String _crossLanguagePreview(TermConcept concept, String currentLanguage) {
  final cur = currentLanguage.toLowerCase().split(RegExp(r'[-_]')).first;
  final forms = <String>[];
  for (final e in concept.expressions) {
    if (e.language == cur) continue;
    if (forms.length >= 4) break;
    forms.add(e.form);
  }
  return forms.join(' · ');
}

/// Surfaces cross-language philosophical concepts detected in the current
/// passage (`SCH-03`), with one-tap jump into [TerminologyPage].
class _PhilosophicalTerms extends StatelessWidget {
  const _PhilosophicalTerms(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  Widget build(BuildContext context) {
    if (!terminologyLoaded) {
      return FutureBuilder<void>(
        future: ensureTerminologyLoaded(),
        builder: (context, snapshot) =>
            terminologyLoaded ? _buildHits(context) : const SizedBox.shrink(),
      );
    }
    return _buildHits(context);
  }

  Widget _buildHits(BuildContext context) {
    final concordance = ShelfScope.maybeOf(context)?.terminology ?? _sharedTerminology();
    final hits = concordance.conceptsInPassage(pack, passage);
    if (hits.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(tr('Philosophical terms')),
        for (final hit in hits)
          InkWell(
            key: ValueKey('passage-term-${hit.concept.id}'),
            onTap: () => pushDeferredPage<void>(
              context,
              load: terminology_page.loadLibrary,
              builder: (_) => terminology_page.TerminologyPage(initialQuery: hit.concept.id),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${hit.concept.label} · ${hit.matchedForm}',
                          style: theme.textTheme.titleSmall?.copyWith(color: colors.primary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        hit.concept.primaryDomain,
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  if (_crossLanguagePreview(hit.concept, pack.info.language) case final preview
                      when preview.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        preview,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Surfaces philosophical concepts matching a tapped word or lemma in
/// [_WordDetails] (`SCH-03`), with one-tap jump into [TerminologyPage].
class _WordPhilosophicalTerms extends StatelessWidget {
  const _WordPhilosophicalTerms(this.word, this.language, {this.lemma});

  final String word;
  final String language;
  final String? lemma;

  @override
  Widget build(BuildContext context) {
    if (!terminologyLoaded) {
      return FutureBuilder<void>(
        future: ensureTerminologyLoaded(),
        builder: (context, snapshot) =>
            terminologyLoaded ? _buildConcepts(context) : const SizedBox.shrink(),
      );
    }
    return _buildConcepts(context);
  }

  Widget _buildConcepts(BuildContext context) {
    final concordance = ShelfScope.maybeOf(context)?.terminology ?? _sharedTerminology();
    final concepts = concordance.conceptsForWord(word, language, lemma: lemma);
    if (concepts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(tr('Philosophical terms')),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final c in concepts)
                ActionChip(
                  key: ValueKey('word-term-${c.id}'),
                  avatar: const Icon(Icons.hub_outlined, size: 16),
                  label: Text(
                    [
                      c.label,
                      if (_crossLanguagePreview(c, language) case final p when p.isNotEmpty) p,
                    ].join(' · '),
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () => pushDeferredPage<void>(
                    context,
                    load: terminology_page.loadLibrary,
                    builder: (_) => terminology_page.TerminologyPage(initialQuery: c.id),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showCitationDialog(BuildContext context, Pack pack, int first, int last) async {
  final citation = EditionCitation.passages(pack, first, last);
  final evidence = citation.pageEvidence;
  final notices = ShelfScope.of(context).notices;
  final kindLabel = switch (evidence.kind) {
    CitationLocationKind.editionPrintPage => tr('Edition print page'),
    CitationLocationKind.scanImage => tr('Facsimile scan / image'),
    CitationLocationKind.canonicalPassage => tr('Canonical passage'),
    CitationLocationKind.syntheticSegment => tr('Synthetic segmentation'),
  };
  final rows = <(String key, String label, String value)>[
    ('chicago-note', tr('Chicago (note)'), citation.chicagoNote),
    ('chicago-bib', tr('Chicago (bibliography)'), citation.chicagoBibliography),
    ('mla-intext', tr('MLA (in-text)'), citation.mlaInText),
    ('mla-works', tr('MLA (works cited)'), citation.mlaWorksCited),
    (
      'citation-json',
      tr('Citation (JSON)'),
      const JsonEncoder.withIndent('  ').convert(citation.toJson()),
    ),
  ];
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        title: Text(tr('Cite passage')),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  key: const ValueKey('citation-page-evidence'),
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr('Page evidence')}: $kindLabel'
                        '${evidence.labels.isEmpty ? '' : ' · ${evidence.labels.join(', ')}'}',
                        style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (evidence.omissionReason case final String reason) ...[
                        const SizedBox(height: 4),
                        Text(reason, style: theme.textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
                for (final (key, label, value) in rows) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton.icon(
                        key: ValueKey('copy-$key'),
                        icon: const Icon(Icons.copy_outlined, size: 16),
                        label: Text(tr('Copy')),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: value));
                          notices.say(tr('Copied with its reference'));
                        },
                      ),
                    ],
                  ),
                  SelectableText(value, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(tr('Close'))),
        ],
      );
    },
  );
}
