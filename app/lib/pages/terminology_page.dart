import 'dart:async';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Evidence-backed multilingual terminology concordance browser (`SCH-03`).
///
/// Lets readers browse cross-language philosophical concepts across Arabic,
/// Judaeo-Arabic, Hebrew, Greek and Latin, inspect real attributed attestations
/// extracted from installed editions, distinguish automatic suggestions from
/// reviewed equivalents, and jump directly back to the cited passage.
class TerminologyPage extends StatefulWidget {
  const TerminologyPage({super.key, this.concordance, this.initialQuery = '', this.initialWorkId});

  final TerminologyConcordance? concordance;
  final String initialQuery;
  final String? initialWorkId;

  @override
  State<TerminologyPage> createState() => _TerminologyPageState();
}

class _TerminologyPageState extends State<TerminologyPage> {
  static final _langSep = RegExp(r'[-_]');

  late final TextEditingController _controller = TextEditingController(text: widget.initialQuery);
  final Map<String, TermReviewStatus> _localOverrides = {};
  String _query = '';
  String? _selectedId;
  String? _domainFilter;
  String? _languageFilter;
  String? _scopeId;
  TermReviewStatus? _statusFilter;
  bool _loading = false;
  List<TermAttestation> _extracted = const [];
  String? _loadedForId;
  int _scanGeneration = 0;

  bool _comparing = false;
  String? _compareSourceId;
  String? _compareTargetId;
  bool? _compareMatchedFilter;
  bool _compareLoading = false;
  List<TerminologyComparisonHit> _compareHits = const [];
  WorkTermProfileComparison? _compareProfile;
  String? _compareLoadedKey;
  int _compareGeneration = 0;

  static const _allCorpusIndexId = '__all__';

  bool _indexing = false;
  String? _indexWorkId;
  String? _indexDomainFilter;
  bool _indexLoading = false;
  WorkTermProfile? _workProfile;
  CorpusTermProfile? _corpusProfile;
  ConceptMatrix? _corpusMatrix;
  List<ConceptMatrixSimilarity> _corpusSimilarity = const [];
  ConceptProgression? _workProgression;
  String? _indexLoadedKey;
  int _indexGeneration = 0;

  bool _studying = false;
  String _studySourceLang = 'grc';
  String _studyTargetLang = 'ar';
  int _studyIndex = 0;
  bool _studyRevealed = false;
  static const _studyLanguages = [
    ('grc', ''),
    ('la', ''),
    ('ar', ''),
    ('ar-Hebr', 'Hebr'),
    ('he', ''),
    ('fa', ''),
    ('syc', ''),
    ('sa', ''),
    ('en', ''),
    ('de', ''),
    ('fr', ''),
  ];

  TerminologyConcordance _activeConcordance(BuildContext context) =>
      widget.concordance ?? ShelfScope.maybeOf(context)?.terminology ?? TerminologyConcordance();

  static bool _isRtl(String language, [String script = '']) {
    final base = language.toLowerCase().split(_langSep).first;
    return script == 'Hebr' ||
        script == 'Arab' ||
        const {'ar', 'arb', 'ara', 'he', 'hbo', 'heb', 'jrb', 'fa', 'syc', 'arc'}.contains(base);
  }

  static String _attestationKey(TermAttestation a) =>
      '${a.conceptId}|${a.editionId}|${a.ref}|${a.matchedForm}';

  TermReviewStatus? _savedOverride(BuildContext context, String key) =>
      ShelfScope.maybeOf(context)?.terminologyReviews[key] ?? _localOverrides[key];

  TermReviewStatus _effectiveStatus(BuildContext context, TermAttestation a) =>
      _savedOverride(context, _attestationKey(a)) ?? a.status;

  void _setReviewStatus(BuildContext context, String key, TermReviewStatus? status) {
    final shelf = ShelfScope.maybeOf(context);
    if (shelf != null) {
      unawaited(shelf.setTerminologyReview(key, status));
    }
    setState(() {
      if (status == null) {
        _localOverrides.remove(key);
      } else {
        _localOverrides[key] = status;
      }
    });
  }

  String _statusLabel(TermReviewStatus status) => switch (status) {
    TermReviewStatus.reviewed => tr('Reviewed equivalent'),
    TermReviewStatus.editorial => tr('Editorial glossary'),
    TermReviewStatus.candidate => tr('Automatic suggestion'),
  };

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim();
    if (widget.initialWorkId != null && widget.initialWorkId!.isNotEmpty) {
      _indexing = true;
      _indexWorkId = widget.initialWorkId;
    }
    if (widget.concordance == null && !terminologyLoaded) {
      ensureTerminologyLoaded().then((_) {
        if (mounted) setState(() {});
      }).ignore();
    }
  }

  @override
  void dispose() {
    _scanGeneration++;
    _compareGeneration++;
    _indexGeneration++;
    _controller.dispose();
    super.dispose();
  }

  List<TermConcept> _filtered(TerminologyConcordance concordance) {
    Iterable<TermConcept> base = concordance.concepts;
    if (_domainFilter case final domain?) {
      base = base.where((c) => c.primaryDomain == domain);
    }
    if (_query.isEmpty) return base.toList();
    final direct = concordance.lookup(_query);
    if (direct.isNotEmpty) {
      return [
        for (final c in direct)
          if (_domainFilter == null || c.primaryDomain == _domainFilter) c,
      ];
    }
    final lower = _query.toLowerCase();
    return [
      for (final c in base)
        if (c.id.toLowerCase().contains(lower) ||
            c.label.toLowerCase().contains(lower) ||
            c.domain.toLowerCase().contains(lower) ||
            c.sense.toLowerCase().contains(lower) ||
            c.expressions.any(
              (e) =>
                  e.form.toLowerCase().contains(lower) ||
                  e.transliteration.toLowerCase().contains(lower),
            ))
          c,
    ];
  }

  Set<String>? _activeScopeEditionIds(Shelf? shelf) {
    if (_scopeId == null || shelf == null) return null;
    final scope = shelf.searchScopes.scopeById(_scopeId!);
    if (scope == null) return null;
    return scope.resolve(shelf.packs).matchedIds.toSet();
  }

  Future<void> _scan(TermConcept concept, TerminologyConcordance concordance) async {
    final scanKey = '${concept.id}|${_scopeId ?? ''}';
    if (_loadedForId == scanKey) return;
    final generation = ++_scanGeneration;
    _loadedForId = scanKey;
    setState(() {
      _loading = true;
      _extracted = const [];
    });
    final shelf = ShelfScope.of(context);
    final allowedIds = _activeScopeEditionIds(shelf);
    final langs = {for (final e in concept.expressions) e.language};
    final found = <TermAttestation>[];
    for (final info in shelf.packs) {
      if (!mounted || _scanGeneration != generation) return;
      if (const {'lexicon', 'forms', crossReferences}.contains(info.references)) continue;
      if (allowedIds != null && !allowedIds.contains(info.id)) continue;
      final matches =
          langs.any((l) => servesLanguage(info.language, l)) ||
          (info.language.startsWith('jrb') && (langs.contains('ar') || langs.contains('he')));
      if (!matches) continue;
      Pack pack;
      try {
        pack = await shelf.openTransient(info.id);
      } catch (_) {
        // Ignore packs that fail to open locally.
        continue;
      }
      if (!mounted || _scanGeneration != generation) return;
      found.addAll(concordance.extractAttestations([pack], concept));
      await Future<void>.delayed(Duration.zero);
    }
    if (!mounted || _scanGeneration != generation) return;
    setState(() {
      _extracted = found;
      _loading = false;
    });
  }

  Future<void> _openAddTermDialog(BuildContext context) async {
    final shelf = ShelfScope.maybeOf(context);
    if (shelf == null) return;
    final created = await showDialog<TermConcept>(
      context: context,
      builder: (_) => const _AddTermDialog(),
    );
    if (created == null || !mounted) return;
    await shelf.addCustomTerm(created);
    if (!mounted) return;
    setState(() {
      _domainFilter = null;
      _languageFilter = null;
      _statusFilter = null;
      _query = '';
      _controller.clear();
      _selectedId = created.id;
      _loadedForId = null;
    });
  }

  Widget _buildAttestationCard(BuildContext context, ThemeData theme, TermAttestation a) {
    final status = _effectiveStatus(context, a);
    final key = _attestationKey(a);
    final hasOverride = _savedOverride(context, key) != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text('${a.editionTitle} · ${a.ref}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              a.passageExcerpt,
              style: readingStyle(context, a.language, 15),
              textDirection: _isRtl(a.language) ? TextDirection.rtl : TextDirection.ltr,
            ),
            const SizedBox(height: 6),
            Text(
              [
                _statusLabel(status),
                '${(a.confidence * 100).round()} %',
                a.attribution,
                a.licence,
              ].where((s) => s.isNotEmpty).join(' · '),
              style: theme.textTheme.bodySmall,
            ),
            if (status == TermReviewStatus.candidate)
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: Text(tr('Mark reviewed')),
                onPressed: () => _setReviewStatus(context, key, TermReviewStatus.reviewed),
              )
            else if (hasOverride)
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const Icon(Icons.undo, size: 16),
                label: Text(tr('Reset to suggestion')),
                onPressed: () => _setReviewStatus(context, key, null),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => unawaited(openReader(context, a.editionId, ref: a.ref)),
      ),
    );
  }

  Future<void> _openExchangeDialog(BuildContext context, TerminologyConcordance concordance) async {
    final shelf = ShelfScope.maybeOf(context);
    final imported = await showDialog<List<TermConcept>>(
      context: context,
      builder: (_) => _GlossaryExchangeDialog(
        concepts: concordance.concepts,
        canImport: widget.concordance == null && shelf != null,
      ),
    );
    if (imported == null || imported.isEmpty || shelf == null || !mounted) return;
    for (final c in imported) {
      await shelf.addCustomTerm(c);
    }
    if (!mounted) return;
    setState(() {
      _domainFilter = null;
      _languageFilter = null;
      _statusFilter = null;
      _query = '';
      _controller.clear();
      _selectedId = imported.first.id;
      _loadedForId = null;
      _compareLoadedKey = null;
      _indexLoadedKey = null;
    });
  }

  List<PackInfo> _readablePacks(Shelf? shelf) => [
    for (final p in shelf?.packs ?? const <PackInfo>[])
      if (!const {'lexicon', 'forms', crossReferences}.contains(p.references)) p,
  ];

  Future<void> _runCompare(
    Shelf shelf,
    String sourceId,
    String targetId,
    TerminologyConcordance concordance,
  ) async {
    final key = '$sourceId|$targetId|${concordance.concepts.length}';
    if (_compareLoadedKey == key) return;
    final generation = ++_compareGeneration;
    _compareLoadedKey = key;
    setState(() {
      _compareLoading = true;
      _compareHits = const [];
      _compareProfile = null;
    });
    List<TerminologyComparisonHit> hits = const [];
    WorkTermProfileComparison? profileCmp;
    try {
      final src = await shelf.openTransient(sourceId);
      final tgt = await shelf.openTransient(targetId);
      if (!mounted || _compareGeneration != generation) return;
      hits = concordance.compareTerminology(src, tgt);
      profileCmp = compareWorkProfiles(concordance.profileWork(src), concordance.profileWork(tgt));
    } catch (_) {
      hits = const [];
      profileCmp = null;
    }
    if (!mounted || _compareGeneration != generation) return;
    setState(() {
      _compareHits = hits;
      _compareProfile = profileCmp;
      _compareLoading = false;
    });
  }

  Widget _buildCompareBody(
    BuildContext context,
    ThemeData theme,
    Shelf? shelf,
    TerminologyConcordance concordance,
  ) {
    final readable = _readablePacks(shelf);
    if (shelf == null || readable.length < 2) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          tr('Install at least two editions to compare terminology.'),
          style: theme.textTheme.bodyMedium,
        ),
      );
    }
    final ids = {for (final p in readable) p.id};
    final srcId = ids.contains(_compareSourceId) ? _compareSourceId! : readable[0].id;
    final tgtId = (ids.contains(_compareTargetId) && _compareTargetId != srcId)
        ? _compareTargetId!
        : readable.firstWhere((p) => p.id != srcId).id;
    final expectedKey = '$srcId|$tgtId|${concordance.concepts.length}';
    if (_compareLoadedKey != expectedKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_runCompare(shelf, srcId, tgtId, concordance));
      });
    }
    final matchedCount = _compareHits.where((h) => h.matched).length;
    final unmatchedCount = _compareHits.length - matchedCount;
    final visible = [
      for (final h in _compareHits)
        if (_compareMatchedFilter == null || h.matched == _compareMatchedFilter) h,
    ];
    final loading = _compareLoading || _compareLoadedKey != expectedKey;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 1 + (loading ? 0 : visible.length),
      itemBuilder: (context, index) {
        if (index > 0) {
          final h = visible[index - 1];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Icon(
                h.matched ? Icons.check_circle_outline : Icons.help_outline,
                color: h.matched ? theme.colorScheme.primary : theme.colorScheme.error,
              ),
              title: Text(
                h.matched
                    ? '${h.ref} · ${h.conceptLabel}: ${h.sourceForm} → ${h.targetForm}'
                    : '${h.ref} · ${h.conceptLabel}: ${h.sourceForm}',
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    h.sourceExcerpt,
                    style: readingStyle(context, h.sourceLanguage, 14),
                    textDirection: _isRtl(h.sourceLanguage) ? TextDirection.rtl : TextDirection.ltr,
                  ),
                  if (h.targetExcerpt.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      h.targetExcerpt,
                      style: readingStyle(context, h.targetLanguage, 14),
                      textDirection: _isRtl(h.targetLanguage)
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                    ),
                  ],
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => unawaited(openReader(context, srcId, ref: h.ref)),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('compare-source-$srcId'),
                    initialValue: srcId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: tr('Source')),
                    items: [
                      for (final p in readable)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(p.shownTitle, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _compareSourceId = v;
                        if (_compareTargetId == v) {
                          _compareTargetId = readable.firstWhere((p) => p.id != v).id;
                        }
                        _compareLoadedKey = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('compare-target-$tgtId'),
                    initialValue: tgtId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: tr('Target')),
                    items: [
                      for (final p in readable)
                        if (p.id != srcId)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(p.shownTitle, overflow: TextOverflow.ellipsis),
                          ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _compareTargetId = v;
                        _compareLoadedKey = null;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text('${tr('All')} (${_compareHits.length})'),
                  selected: _compareMatchedFilter == null,
                  onSelected: (_) => setState(() => _compareMatchedFilter = null),
                ),
                FilterChip(
                  key: const ValueKey('compare-filter-matched'),
                  visualDensity: VisualDensity.compact,
                  label: Text('${tr('Matched')} ($matchedCount)'),
                  selected: _compareMatchedFilter == true,
                  onSelected: (on) => setState(() => _compareMatchedFilter = on ? true : null),
                ),
                FilterChip(
                  key: const ValueKey('compare-filter-unmatched'),
                  visualDensity: VisualDensity.compact,
                  label: Text('${tr('Unmatched')} ($unmatchedCount)'),
                  selected: _compareMatchedFilter == false,
                  onSelected: (on) => setState(() => _compareMatchedFilter = on ? false : null),
                ),
                if (visible.isNotEmpty) ...[
                  ActionChip(
                    key: const ValueKey('compare-copy-tsv'),
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.copy, size: 14),
                    label: Text(tr('Copy TSV')),
                    onPressed: () => unawaited(
                      Clipboard.setData(ClipboardData(text: exportComparisonTsv(visible))),
                    ),
                  ),
                  ActionChip(
                    key: const ValueKey('compare-copy-markdown'),
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.article_outlined, size: 14),
                    label: const Text('Markdown'),
                    onPressed: () => unawaited(
                      Clipboard.setData(
                        ClipboardData(
                          text: exportComparisonMarkdown(
                            visible,
                            sourceLabel: _compareSourceId ?? '',
                            targetLabel: _compareTargetId ?? '',
                          ),
                        ),
                      ),
                    ),
                  ),
                ] else if (_compareProfile != null && _compareProfile!.shared.isNotEmpty) ...[
                  ActionChip(
                    key: const ValueKey('compare-profile-copy-tsv'),
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.copy, size: 14),
                    label: Text(tr('Copy TSV')),
                    onPressed: () => unawaited(
                      Clipboard.setData(
                        ClipboardData(text: exportWorkComparisonTsv(_compareProfile!)),
                      ),
                    ),
                  ),
                  ActionChip(
                    key: const ValueKey('compare-profile-copy-markdown'),
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.article_outlined, size: 14),
                    label: const Text('Markdown'),
                    onPressed: () => unawaited(
                      Clipboard.setData(
                        ClipboardData(text: exportWorkComparisonMarkdown(_compareProfile!)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (_compareProfile case final cmp? when cmp.shared.isNotEmpty) ...[
                Text(
                  '${cmp.shared.length} ↔ ${(cmp.jaccardSimilarity * 100).round()}% · '
                  '${cmp.firstLanguage} ↔ ${cmp.secondLanguage}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final s in cmp.shared.take(12))
                      ActionChip(
                        key: ValueKey('compare-shared-${s.conceptId}'),
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '${s.label} (${s.firstPassageCount}× / ${s.secondPassageCount}×)',
                        ),
                        onPressed: () => setState(() {
                          _comparing = false;
                          _selectedId = s.conceptId;
                          _loadedForId = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (visible.isEmpty && (_compareProfile == null || _compareProfile!.shared.isEmpty))
                Text(
                  tr('No comparable philosophical concepts found.'),
                  style: theme.textTheme.bodyMedium,
                ),
            ],
          ],
        );
      },
    );
  }

  static String _studyLangLabel(String spec, String script) {
    final base = spec.split('-').first;
    final name = trLanguage(base);
    return script.isEmpty ? name : '$name ($script)';
  }

  Widget _buildStudyBody(
    BuildContext context,
    ThemeData theme,
    TerminologyConcordance concordance,
  ) {
    final domains = concordance.domains;
    final cards = concordance.buildFlashcards(
      sourceLanguage: _studySourceLang,
      targetLanguage: _studyTargetLang,
      domain: _domainFilter,
    );
    final idx = cards.isEmpty ? 0 : _studyIndex.clamp(0, cards.length - 1);
    final card = cards.isEmpty ? null : cards[idx];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('study-source-$_studySourceLang'),
                initialValue: _studySourceLang,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Source')),
                items: [
                  for (final (code, script) in _studyLanguages)
                    DropdownMenuItem(
                      value: code,
                      child: Text(_studyLangLabel(code, script), overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _studySourceLang = v;
                    _studyIndex = 0;
                    _studyRevealed = false;
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('study-target-$_studyTargetLang'),
                initialValue: _studyTargetLang,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Target')),
                items: [
                  for (final (code, script) in _studyLanguages)
                    DropdownMenuItem(
                      value: code,
                      child: Text(_studyLangLabel(code, script), overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _studyTargetLang = v;
                    _studyIndex = 0;
                    _studyRevealed = false;
                  });
                },
              ),
            ),
          ],
        ),
        if (domains.length > 1) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(tr('All domains')),
                  selected: _domainFilter == null,
                  onSelected: (_) => setState(() {
                    _domainFilter = null;
                    _studyIndex = 0;
                    _studyRevealed = false;
                  }),
                ),
                for (final domain in domains) ...[
                  const SizedBox(width: 6),
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(domain),
                    selected: _domainFilter == domain,
                    onSelected: (on) => setState(() {
                      _domainFilter = on ? domain : null;
                      _studyIndex = 0;
                      _studyRevealed = false;
                    }),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (card == null)
          Text(tr('No matching terminology concept.'), style: theme.textTheme.bodyMedium)
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('${idx + 1} / ${cards.length}', style: theme.textTheme.labelMedium),
                      const Spacer(),
                      Text(card.domain, style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    card.sourceForm,
                    style: readingStyle(context, card.sourceLanguage, 26),
                    textDirection: _isRtl(card.sourceLanguage, card.sourceScript)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                  if (card.sourceTransliteration.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(card.sourceTransliteration, style: theme.textTheme.bodySmall),
                    ),
                  if (_studyRevealed) ...[
                    const Divider(height: 24),
                    Text(
                      card.targetForm,
                      key: const ValueKey('study-card-answer'),
                      style: readingStyle(context, card.targetLanguage, 24),
                      textDirection: _isRtl(card.targetLanguage, card.targetScript)
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                    ),
                    if (card.targetTransliteration.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(card.targetTransliteration, style: theme.textTheme.bodySmall),
                      ),
                    const SizedBox(height: 8),
                    Text(card.label, style: theme.textTheme.titleMedium),
                    if (card.sense.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(card.sense, style: theme.textTheme.bodyMedium),
                      ),
                    if (card.loci.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${tr('Canonical loci')}: ${card.loci.join(' · ')}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        key: const ValueKey('study-prev'),
                        onPressed: idx > 0
                            ? () => setState(() {
                                _studyIndex = idx - 1;
                                _studyRevealed = false;
                              })
                            : null,
                        child: Text(tr('Previous')),
                      ),
                      FilledButton(
                        key: const ValueKey('study-flip'),
                        onPressed: () => setState(() => _studyRevealed = !_studyRevealed),
                        child: Text(_studyRevealed ? tr('Hide answer') : tr('Show answer')),
                      ),
                      OutlinedButton(
                        key: const ValueKey('study-next'),
                        onPressed: idx + 1 < cards.length
                            ? () => setState(() {
                                _studyIndex = idx + 1;
                                _studyRevealed = false;
                              })
                            : null,
                        child: Text(tr('Next')),
                      ),
                      TextButton.icon(
                        key: const ValueKey('study-view-passages'),
                        icon: const Icon(Icons.menu_book_outlined, size: 16),
                        label: Text(tr('View passages')),
                        onPressed: () => setState(() {
                          _studying = false;
                          _selectedId = card.conceptId;
                          _loadedForId = null;
                        }),
                      ),
                      TextButton.icon(
                        key: const ValueKey('study-copy-anki'),
                        icon: const Icon(Icons.copy, size: 16),
                        label: Text(tr('Copy Anki TSV')),
                        onPressed: () => unawaited(
                          Clipboard.setData(ClipboardData(text: exportTerminologyAnkiTsv(cards))),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _runWorkIndex(Shelf shelf, String workId, TerminologyConcordance concordance) async {
    final key = '$workId|${concordance.concepts.length}';
    if (_indexLoadedKey == key) return;
    final generation = ++_indexGeneration;
    _indexLoadedKey = key;
    setState(() {
      _indexLoading = true;
      _workProfile = null;
      _corpusProfile = null;
      _corpusMatrix = null;
      _corpusSimilarity = const [];
      _workProgression = null;
    });
    final isCorpus = workId == _allCorpusIndexId || workId.startsWith('scope:');
    if (isCorpus) {
      final readable = _readablePacks(shelf);
      final readableIds = {for (final p in readable) p.id};
      final List<String> targetIds;
      if (workId == _allCorpusIndexId) {
        targetIds = [for (final p in readable) p.id];
      } else {
        final scope = shelf.searchScopes.scopeById(workId.substring('scope:'.length));
        targetIds = scope == null
            ? const []
            : [
                for (final id in scope.resolve(shelf.packs).matchedIds)
                  if (readableIds.contains(id)) id,
              ];
      }
      final packs = <Pack>[];
      for (final id in targetIds) {
        if (!mounted || _indexGeneration != generation) return;
        try {
          packs.add(await shelf.openTransient(id));
        } catch (_) {
          // Ignore packs that fail to open locally.
        }
      }
      if (!mounted || _indexGeneration != generation) return;
      final corpus = concordance.profileCorpus(packs);
      final matrix = concordance.conceptMatrix(packs);
      final similarity = compareConceptMatrixRows(matrix);
      setState(() {
        _corpusProfile = corpus;
        _corpusMatrix = matrix;
        _corpusSimilarity = similarity;
        _indexLoading = false;
      });
      return;
    }
    WorkTermProfile? profile;
    ConceptProgression? progression;
    try {
      final pack = await shelf.openTransient(workId);
      if (!mounted || _indexGeneration != generation) return;
      profile = concordance.profileWork(pack, maxRefsPerConcept: 8);
      if (pack.passageCount >= 3) {
        progression = concordance.conceptProgression(pack, bins: 6, maxConcepts: 5);
      }
    } catch (_) {
      profile = null;
      progression = null;
    }
    if (!mounted || _indexGeneration != generation) return;
    setState(() {
      _workProfile = profile;
      _workProgression = progression;
      _indexLoading = false;
    });
  }

  Widget _buildWorkIndexBody(
    BuildContext context,
    ThemeData theme,
    Shelf? shelf,
    TerminologyConcordance concordance,
  ) {
    final readable = _readablePacks(shelf);
    if (shelf == null || readable.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          tr('Install an edition to index philosophical concepts.'),
          style: theme.textTheme.bodyMedium,
        ),
      );
    }
    final scopes = shelf.searchScopes.scopes;
    final packTitleById = {for (final p in readable) p.id: p.shownTitle};
    final validIds = <String>{
      for (final p in readable) p.id,
      if (readable.length > 1) _allCorpusIndexId,
      for (final sc in scopes) 'scope:${sc.id}',
    };
    final workId = validIds.contains(_indexWorkId) ? _indexWorkId! : readable.first.id;
    final isCorpus = workId == _allCorpusIndexId || workId.startsWith('scope:');
    final expectedKey = '$workId|${concordance.concepts.length}';
    if (_indexLoadedKey != expectedKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_runWorkIndex(shelf, workId, concordance));
      });
    }
    final loading = _indexLoading || _indexLoadedKey != expectedKey;
    final profile = isCorpus ? null : _workProfile;
    final corpus = isCorpus ? _corpusProfile : null;
    final visibleWork = [
      for (final e in profile?.entries ?? const <WorkTermProfileEntry>[])
        if (_indexDomainFilter == null || e.domain == _indexDomainFilter) e,
    ];
    final visibleCorpus = [
      for (final e in corpus?.entries ?? const <CorpusTermProfileEntry>[])
        if (_indexDomainFilter == null || e.domain == _indexDomainFilter) e,
    ];
    final rawDomainMap = isCorpus
        ? (corpus?.domainCounts ?? const <String, int>{})
        : (profile?.domainCounts ?? const <String, int>{});
    final domainEntries = rawDomainMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final coOccurrences = isCorpus
        ? (corpus?.coOccurrences ?? const <ConceptCoOccurrence>[])
        : (profile?.coOccurrences ?? const <ConceptCoOccurrence>[]);
    final hasEntries = isCorpus
        ? (corpus != null && corpus.entries.isNotEmpty)
        : (profile != null && profile.entries.isNotEmpty);
    final visibleCount = isCorpus ? visibleCorpus.length : visibleWork.length;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 1 + (loading ? 0 : visibleCount),
      itemBuilder: (context, index) {
        if (index > 0) {
          if (isCorpus) {
            final entry = visibleCorpus[index - 1];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${entry.workCount}w · ${entry.totalPassageCount}×',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${entry.domain} · ${entry.languages.join(', ')}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          key: ValueKey('index-inspect-${entry.conceptId}'),
                          onPressed: () => setState(() {
                            _indexing = false;
                            _selectedId = entry.conceptId;
                            _loadedForId = null;
                          }),
                          child: Text(tr('Inspect term')),
                        ),
                      ],
                    ),
                    if (entry.formsByLanguage.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      for (final kv in entry.formsByLanguage.entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '${kv.key}: ${kv.value.join(' · ')}',
                            style: readingStyle(context, kv.key, 14),
                            textDirection: _isRtl(kv.key) ? TextDirection.rtl : TextDirection.ltr,
                          ),
                        ),
                    ],
                    if (entry.passageCountByEdition.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final kv in entry.passageCountByEdition.entries)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: ActionChip(
                                key: ValueKey('index-corpus-ed-${entry.conceptId}-${kv.key}'),
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(Icons.menu_book_outlined, size: 14),
                                label: Text(
                                  '${packTitleById[kv.key] ?? kv.key} (${kv.value})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () => setState(() {
                                  _indexWorkId = kv.key;
                                  _indexDomainFilter = null;
                                  _indexLoadedKey = null;
                                }),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          final entry = visibleWork[index - 1];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${entry.passageCount}×',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              entry.domain,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: ValueKey('index-inspect-${entry.conceptId}'),
                        onPressed: () => setState(() {
                          _indexing = false;
                          _selectedId = entry.conceptId;
                          _loadedForId = null;
                        }),
                        child: Text(tr('Inspect term')),
                      ),
                    ],
                  ),
                  if (entry.matchedForms.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      entry.matchedForms.join(' · '),
                      style: readingStyle(context, profile?.language ?? '', 14),
                      textDirection: _isRtl(profile?.language ?? '')
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                    ),
                  ],
                  if (entry.sampleRefs.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final ref in entry.sampleRefs)
                          ActionChip(
                            key: ValueKey('index-ref-${entry.conceptId}-$ref'),
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(Icons.menu_book_outlined, size: 14),
                            label: Text(ref),
                            onPressed: () => unawaited(openReader(context, workId, ref: ref)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              key: ValueKey('index-work-$workId'),
              initialValue: workId,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Edition')),
              items: [
                if (readable.length > 1)
                  DropdownMenuItem(
                    value: _allCorpusIndexId,
                    child: Text('${tr('All')} (${readable.length})'),
                  ),
                for (final sc in scopes)
                  DropdownMenuItem(
                    value: 'scope:${sc.id}',
                    child: Text('Scope: ${sc.name}', overflow: TextOverflow.ellipsis),
                  ),
                for (final p in readable)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(p.shownTitle, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _indexWorkId = v;
                  _indexDomainFilter = null;
                  _indexLoadedKey = null;
                });
              },
            ),
            const SizedBox(height: 12),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!hasEntries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  tr('No registered philosophical terms found in this edition.'),
                  style: theme.textTheme.bodyMedium,
                ),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    isCorpus
                        ? '${corpus!.entries.length} · ${corpus.editionIds.length} · '
                              '${corpus.passagesWithTerms}/${corpus.totalPassages}'
                              '${corpus.languages.isEmpty ? '' : ' · ${corpus.languages.join(', ')}'}'
                        : '${profile!.entries.length} · '
                              '${profile.passagesWithTerms}/${profile.totalPassages}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey('index-copy-tsv'),
                    icon: const Icon(Icons.copy, size: 16),
                    label: Text(tr('Copy TSV')),
                    onPressed: () => unawaited(
                      Clipboard.setData(
                        ClipboardData(
                          text: isCorpus
                              ? exportCorpusProfileTsv(corpus!)
                              : exportWorkProfileTsv(profile!),
                        ),
                      ),
                    ),
                  ),
                  if ((isCorpus && corpus != null) || (!isCorpus && profile != null))
                    TextButton.icon(
                      key: const ValueKey('index-copy-markdown'),
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text('Markdown'),
                      onPressed: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(
                            text: isCorpus
                                ? exportCorpusProfileMarkdown(corpus!, title: workId)
                                : exportWorkProfileMarkdown(profile!),
                          ),
                        ),
                      ),
                    ),
                  if (isCorpus && _corpusMatrix != null && _corpusMatrix!.conceptIds.isNotEmpty)
                    TextButton.icon(
                      key: const ValueKey('index-copy-matrix-csv'),
                      icon: const Icon(Icons.grid_on_outlined, size: 16),
                      label: const Text('Matrix CSV'),
                      onPressed: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(text: exportConceptMatrixCsv(_corpusMatrix!)),
                        ),
                      ),
                    ),
                  if (coOccurrences.isNotEmpty)
                    TextButton.icon(
                      key: const ValueKey('index-copy-graphml'),
                      icon: const Icon(Icons.hub_outlined, size: 16),
                      label: const Text('GraphML'),
                      onPressed: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(
                            text: exportConceptNetworkGraphMl(
                              coOccurrences,
                              title: isCorpus ? workId : profile!.editionTitle,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (domainEntries.length > 1) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        key: const ValueKey('index-domain-all'),
                        visualDensity: VisualDensity.compact,
                        label: Text(tr('All domains')),
                        selected: _indexDomainFilter == null,
                        onSelected: (_) => setState(() => _indexDomainFilter = null),
                      ),
                      for (final d in domainEntries) ...[
                        const SizedBox(width: 6),
                        FilterChip(
                          key: ValueKey('index-domain-${d.key}'),
                          visualDensity: VisualDensity.compact,
                          label: Text('${d.key} (${d.value})'),
                          selected: _indexDomainFilter == d.key,
                          onSelected: (on) =>
                              setState(() => _indexDomainFilter = on ? d.key : null),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (coOccurrences.isNotEmpty) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (ci, co) in coOccurrences.take(8).indexed) ...[
                        if (ci > 0) const SizedBox(width: 6),
                        ActionChip(
                          key: ValueKey('index-cooccur-${co.firstConceptId}-${co.secondConceptId}'),
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.hub_outlined, size: 14),
                          label: Text(
                            '${co.firstLabel} + ${co.secondLabel} (${co.sharedPassageCount})',
                          ),
                          onPressed: () => setState(() {
                            _indexing = false;
                            _selectedId = co.firstConceptId;
                            _loadedForId = null;
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (isCorpus && _corpusSimilarity.any((p) => p.sharedConceptCount > 0)) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (si, pair)
                          in _corpusSimilarity
                              .where((p) => p.sharedConceptCount > 0)
                              .take(6)
                              .indexed) ...[
                        if (si > 0) const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: ActionChip(
                            key: ValueKey(
                              'index-similar-${pair.firstEditionId}-${pair.secondEditionId}',
                            ),
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(Icons.compare_arrows, size: 14),
                            label: Text(
                              '${pair.firstTitle} ↔ ${pair.secondTitle} '
                              '(${(pair.cosineSimilarity * 100).round()}%)',
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () => setState(() {
                              _indexing = false;
                              _comparing = true;
                              _compareSourceId = pair.firstEditionId;
                              _compareTargetId = pair.secondEditionId;
                              _compareLoadedKey = null;
                            }),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (!isCorpus &&
                  _workProgression != null &&
                  _workProgression!.binLabels.length >= 2) ...[
                Builder(
                  builder: (context) {
                    final progSeries = [
                      for (final s in _workProgression!.series)
                        if (_indexDomainFilter == null || s.domain == _indexDomainFilter) s,
                    ];
                    if (progSeries.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Card(
                        key: const ValueKey('index-progression-card'),
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${_workProgression!.binLabels.first} → ${_workProgression!.binLabels.last}',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    key: const ValueKey('index-progression-copy-tsv'),
                                    visualDensity: VisualDensity.compact,
                                    tooltip: tr('Copy TSV'),
                                    icon: const Icon(Icons.copy, size: 15),
                                    onPressed: () => unawaited(
                                      Clipboard.setData(
                                        ClipboardData(
                                          text: exportConceptProgressionTsv(_workProgression!),
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    key: const ValueKey('index-progression-copy-markdown'),
                                    visualDensity: VisualDensity.compact,
                                    tooltip: tr('Copy Markdown'),
                                    icon: const Icon(Icons.article_outlined, size: 15),
                                    onPressed: () => unawaited(
                                      Clipboard.setData(
                                        ClipboardData(
                                          text: exportConceptProgressionMarkdown(_workProgression!),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              for (final s in progSeries) ...[
                                const SizedBox(height: 2),
                                InkWell(
                                  key: ValueKey('index-progression-row-${s.conceptId}'),
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => setState(() {
                                    _indexing = false;
                                    _selectedId = s.conceptId;
                                    _loadedForId = null;
                                  }),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 120,
                                          child: Text(
                                            s.label,
                                            style: theme.textTheme.bodySmall,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              for (final count in s.binCounts) ...[
                                                Expanded(
                                                  child: Padding(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 1,
                                                    ),
                                                    child: Builder(
                                                      builder: (context) {
                                                        final peak = s.binCounts.fold<int>(
                                                          1,
                                                          (a, b) => a > b ? a : b,
                                                        );
                                                        final h = count == 0
                                                            ? 2.0
                                                            : 4.0 + (12.0 * (count / peak));
                                                        return Container(
                                                          height: h,
                                                          decoration: BoxDecoration(
                                                            color: count == 0
                                                                ? theme
                                                                      .colorScheme
                                                                      .surfaceContainerHighest
                                                                : theme.colorScheme.primary,
                                                            borderRadius: BorderRadius.circular(2),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${s.totalPassages}×',
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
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
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shelf = ShelfScope.maybeOf(context);
    final concordance = _activeConcordance(context);
    final concepts = _filtered(concordance);
    final selected = concepts.where((c) => c.id == _selectedId).firstOrNull ?? concepts.firstOrNull;
    final scanKey = selected == null ? null : '${selected.id}|${_scopeId ?? ''}';
    final scopes = shelf?.searchScopes.scopes ?? const <SearchScope>[];
    final allowedIds = _activeScopeEditionIds(shelf);
    if (!_comparing && !_studying && !_indexing && selected != null && _loadedForId != scanKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_scan(selected, concordance));
      });
    }
    final recorded = selected == null
        ? const <TermAttestation>[]
        : [
            for (final r in concordance.attestationsFor(selected.id))
              if (allowedIds == null || allowedIds.contains(r.editionId)) r,
          ];
    final extracted = selected != null && _loadedForId == scanKey
        ? _extracted
        : const <TermAttestation>[];
    final recordedKeys = <(String, String)>{for (final r in recorded) (r.editionId, r.ref)};
    final allAttestations = <TermAttestation>[
      ...recorded,
      for (final cand in extracted)
        if (!recordedKeys.contains((cand.editionId, cand.ref))) cand,
    ];
    final attestations = [
      for (final a in allAttestations)
        if ((_statusFilter == null || _effectiveStatus(context, a) == _statusFilter) &&
            (_languageFilter == null ||
                servesLanguage(a.language, _languageFilter!) ||
                (a.language.startsWith('jrb') && _languageFilter == 'ar')))
          a,
    ];
    final loading = _loading || (selected != null && _loadedForId != scanKey);
    final showCards = selected != null && !loading && attestations.isNotEmpty;
    final domains = concordance.domains;
    final isCustom =
        selected != null && (shelf?.customTerms.any((c) => c.id == selected.id) ?? false);

    return Scaffold(
      appBar: AppBar(
        title: Text(_indexing ? tr('Concepts in this text') : tr('Terminology concordance')),
        actions: [
          if (shelf != null)
            IconButton(
              key: const ValueKey('toggle-work-index-mode'),
              tooltip: tr('Concepts in this text'),
              icon: Icon(_indexing ? Icons.menu_book_outlined : Icons.analytics_outlined),
              onPressed: () => setState(() {
                _indexing = !_indexing;
                if (_indexing) {
                  _comparing = false;
                  _studying = false;
                }
              }),
            ),
          IconButton(
            key: const ValueKey('toggle-study-mode'),
            tooltip: tr('Study terms'),
            icon: Icon(_studying ? Icons.menu_book_outlined : Icons.school_outlined),
            onPressed: () => setState(() {
              _studying = !_studying;
              if (_studying) {
                _comparing = false;
                _indexing = false;
              }
            }),
          ),
          if (shelf != null)
            IconButton(
              key: const ValueKey('toggle-compare-mode'),
              tooltip: tr('Compare editions'),
              icon: Icon(_comparing ? Icons.menu_book_outlined : Icons.compare_arrows),
              onPressed: () => setState(() {
                _comparing = !_comparing;
                if (_comparing) {
                  _studying = false;
                  _indexing = false;
                }
              }),
            ),
          IconButton(
            key: const ValueKey('glossary-exchange'),
            tooltip: tr('Import or export glossary'),
            icon: const Icon(Icons.import_export),
            onPressed: () => unawaited(_openExchangeDialog(context, concordance)),
          ),
          if (widget.concordance == null && shelf != null)
            IconButton(
              key: const ValueKey('add-custom-term'),
              tooltip: tr('Add term'),
              icon: const Icon(Icons.add),
              onPressed: () => unawaited(_openAddTermDialog(context)),
            ),
        ],
      ),
      body: _indexing
          ? _buildWorkIndexBody(context, theme, shelf, concordance)
          : _studying
          ? _buildStudyBody(context, theme, concordance)
          : _comparing
          ? _buildCompareBody(context, theme, shelf, concordance)
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 1 + (showCards ? attestations.length : 0),
              itemBuilder: (context, index) {
                if (index > 0) {
                  return _buildAttestationCard(context, theme, attestations[index - 1]);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: tr('Search philosophical term in any language…'),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: tr('Clear'),
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _controller.clear();
                                  setState(() => _query = '');
                                },
                              ),
                      ),
                      onChanged: (value) => setState(() => _query = value.trim()),
                    ),
                    if (domains.length > 1) ...[
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              key: const ValueKey('domain-filter-all'),
                              visualDensity: VisualDensity.compact,
                              label: Text(tr('All domains')),
                              selected: _domainFilter == null,
                              onSelected: (_) => setState(() => _domainFilter = null),
                            ),
                            for (final domain in domains) ...[
                              const SizedBox(width: 6),
                              FilterChip(
                                key: ValueKey('domain-filter-$domain'),
                                visualDensity: VisualDensity.compact,
                                label: Text(domain),
                                selected: _domainFilter == domain,
                                onSelected: (on) =>
                                    setState(() => _domainFilter = on ? domain : null),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (idx, c) in concepts.indexed) ...[
                            if (idx > 0) const SizedBox(width: 6),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(c.label),
                              selected: selected?.id == c.id,
                              onSelected: (_) => setState(() {
                                _selectedId = c.id;
                                _statusFilter = null;
                                _languageFilter = null;
                              }),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (selected == null) ...[
                      const SizedBox(height: 24),
                      Text(
                        tr('No matching terminology concept.'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: Text(selected.label, style: theme.textTheme.titleLarge)),
                          IconButton(
                            key: const ValueKey('concept-copy-tsv'),
                            tooltip: tr('Copy TSV'),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            icon: const Icon(Icons.copy, size: 18),
                            onPressed: () => unawaited(
                              Clipboard.setData(ClipboardData(text: exportTermsTsv([selected]))),
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('concept-copy-markdown'),
                            tooltip: 'Markdown',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            icon: const Icon(Icons.article_outlined, size: 18),
                            onPressed: () => unawaited(
                              Clipboard.setData(
                                ClipboardData(text: exportTermsMarkdown([selected])),
                              ),
                            ),
                          ),
                          if (isCustom && shelf != null)
                            IconButton(
                              key: const ValueKey('remove-custom-term'),
                              tooltip: tr('Remove custom term'),
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () {
                                unawaited(shelf.removeCustomTerm(selected.id));
                                setState(() {
                                  _selectedId = null;
                                  _loadedForId = null;
                                });
                              },
                            ),
                        ],
                      ),
                      if (selected.domain.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(selected.domain, style: theme.textTheme.bodySmall),
                        ),
                      if (selected.sense.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(selected.sense, style: theme.textTheme.bodyMedium),
                        ),
                      if (selected.loci.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(tr('Canonical loci'), style: theme.textTheme.labelMedium),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final (li, locus) in selected.loci.indexed)
                              Builder(
                                builder: (context) {
                                  final wid = resolveLocusWorkId(locus);
                                  final installedMatch = wid == null || shelf == null
                                      ? null
                                      : shelf.packs
                                            .where(
                                              (p) =>
                                                  ScholarlyIdentity.fromPackInfo(p).workId == wid,
                                            )
                                            .firstOrNull;
                                  if (installedMatch != null) {
                                    return ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 320),
                                      child: ActionChip(
                                        key: ValueKey('locus-open-${selected.id}-$li'),
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(Icons.menu_book_outlined, size: 14),
                                        label: Text(locus, overflow: TextOverflow.ellipsis),
                                        onPressed: () =>
                                            unawaited(openReader(context, installedMatch.id)),
                                      ),
                                    );
                                  }
                                  return ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 320),
                                    child: Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        locus,
                                        style: theme.textTheme.bodySmall,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(tr('Cross-language expressions'), style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final e in selected.expressions)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: FilterChip(
                                key: ValueKey('expr-${e.language}-${e.script}'),
                                visualDensity: VisualDensity.compact,
                                selected: _languageFilter == e.language,
                                label: Text(
                                  [
                                    '${trLanguage(e.language)}${e.script.isNotEmpty ? ' (${e.script})' : ''}: ${e.form}',
                                    if (e.transliteration.isNotEmpty) e.transliteration,
                                  ].join(' · '),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onSelected: (on) =>
                                    setState(() => _languageFilter = on ? e.language : null),
                              ),
                            ),
                        ],
                      ),
                      Builder(
                        builder: (context) {
                          final recLinks = ReceptionGraph().linksForConcept(selected, limit: 6);
                          if (recLinks.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr('Translation and reception'),
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    for (final link in recLinks)
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 320),
                                        child: Tooltip(
                                          message: '${link.evidence} (${link.citation})',
                                          child: Chip(
                                            key: ValueKey('concept-rec-${link.id}'),
                                            visualDensity: VisualDensity.compact,
                                            avatar: const Icon(Icons.alt_route, size: 14),
                                            label: Text(
                                              [
                                                '${link.sourceLanguage} → ${link.targetLanguage}',
                                                if (link.agent.isNotEmpty) link.agent,
                                                if (link.date.isNotEmpty) link.date,
                                              ].join(' · '),
                                              style: theme.textTheme.bodySmall,
                                              overflow: TextOverflow.ellipsis,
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
                      const SizedBox(height: 12),
                      Text(tr('Attested passages'), style: theme.textTheme.titleSmall),
                      if (scopes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            FilterChip(
                              key: const ValueKey('terminology-scope-all'),
                              visualDensity: VisualDensity.compact,
                              label: Text(tr('All')),
                              selected: _scopeId == null,
                              onSelected: (_) => setState(() {
                                _scopeId = null;
                                _loadedForId = null;
                              }),
                            ),
                            for (final sc in scopes)
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 320),
                                child: FilterChip(
                                  key: ValueKey('terminology-scope-${sc.id}'),
                                  visualDensity: VisualDensity.compact,
                                  label: Text('Scope: ${sc.name}', overflow: TextOverflow.ellipsis),
                                  selected: _scopeId == sc.id,
                                  onSelected: (on) => setState(() {
                                    _scopeId = on ? sc.id : null;
                                    _loadedForId = null;
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (allAttestations.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            FilterChip(
                              label: Text(tr('All')),
                              selected: _statusFilter == null && _languageFilter == null,
                              onSelected: (_) => setState(() {
                                _statusFilter = null;
                                _languageFilter = null;
                              }),
                            ),
                            for (final status in TermReviewStatus.values)
                              FilterChip(
                                label: Text(_statusLabel(status)),
                                selected: _statusFilter == status,
                                onSelected: (on) =>
                                    setState(() => _statusFilter = on ? status : null),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 6),
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (attestations.isEmpty)
                        Text(
                          tr('No installed edition attests this term yet.'),
                          style: theme.textTheme.bodyMedium,
                        ),
                    ],
                  ],
                );
              },
            ),
    );
  }
}

class _AddTermDialog extends StatefulWidget {
  const _AddTermDialog();

  @override
  State<_AddTermDialog> createState() => _AddTermDialogState();
}

class _AddTermDialogState extends State<_AddTermDialog> {
  final _labelCtrl = TextEditingController();
  final _domainCtrl = TextEditingController(text: 'Metaphysics');
  final _senseCtrl = TextEditingController();
  final _exprCtrl = TextEditingController();

  @override
  void dispose() {
    _labelCtrl.dispose();
    _domainCtrl.dispose();
    _senseCtrl.dispose();
    _exprCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final label = _labelCtrl.text.trim();
    final exprs = <TermExpression>[];
    for (final part in _exprCtrl.text.split(';')) {
      final idx = part.indexOf(':');
      if (idx <= 0) continue;
      final lang = part.substring(0, idx).trim();
      final form = part.substring(idx + 1).trim();
      if (lang.isNotEmpty && form.isNotEmpty) {
        exprs.add(TermExpression(language: lang, form: form));
      }
    }
    if (label.isEmpty || exprs.isEmpty) return;
    final slug = label
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final id = 'custom-${slug.isEmpty ? DateTime.now().millisecondsSinceEpoch : slug}';
    Navigator.of(context).pop(
      TermConcept(
        id: id,
        label: label,
        domain: _domainCtrl.text.trim().isEmpty ? 'Custom' : _domainCtrl.text.trim(),
        sense: _senseCtrl.text.trim(),
        expressions: exprs,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('Add term')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('custom-term-label'),
              controller: _labelCtrl,
              decoration: InputDecoration(labelText: tr('Concept label')),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('custom-term-domain'),
              controller: _domainCtrl,
              decoration: InputDecoration(labelText: tr('Domain')),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('custom-term-sense'),
              controller: _senseCtrl,
              decoration: InputDecoration(labelText: tr('Sense')),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('custom-term-expressions'),
              controller: _exprCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: tr('Expressions (e.g. la: ens; de: Sein; ar: وجود)'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancel'))),
        FilledButton(
          key: const ValueKey('custom-term-save'),
          onPressed: _submit,
          child: Text(tr('Save')),
        ),
      ],
    );
  }
}

class _GlossaryExchangeDialog extends StatefulWidget {
  const _GlossaryExchangeDialog({required this.concepts, required this.canImport});

  final List<TermConcept> concepts;
  final bool canImport;

  @override
  State<_GlossaryExchangeDialog> createState() => _GlossaryExchangeDialogState();
}

class _GlossaryExchangeDialogState extends State<_GlossaryExchangeDialog> {
  final _inputCtrl = TextEditingController();
  String? _status;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _copy(String data, String label) async {
    await Clipboard.setData(ClipboardData(text: data));
    if (!mounted) return;
    setState(() => _status = label);
  }

  void _import() {
    final raw = _inputCtrl.text.trim();
    if (raw.isEmpty) return;
    try {
      final parsed = parseTermsAuto(raw);
      if (parsed.isEmpty) return;
      Navigator.of(context).pop(parsed);
    } on FormatException catch (e) {
      setState(() => _status = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('Import or export glossary')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('glossary-copy-tsv'),
                  icon: const Icon(Icons.copy, size: 16),
                  label: Text(tr('Copy TSV')),
                  onPressed: () => unawaited(_copy(exportTermsTsv(widget.concepts), 'TSV')),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('glossary-copy-json'),
                  icon: const Icon(Icons.copy, size: 16),
                  label: Text(tr('Copy JSON')),
                  onPressed: () => unawaited(_copy(exportTermsJson(widget.concepts), 'JSON')),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('glossary-copy-markdown'),
                  icon: const Icon(Icons.description_outlined, size: 16),
                  label: Text(tr('Copy Markdown')),
                  onPressed: () =>
                      unawaited(_copy(exportTermsMarkdown(widget.concepts), 'Markdown')),
                ),
              ],
            ),
            if (widget.canImport) ...[
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('glossary-import-input'),
                controller: _inputCtrl,
                maxLines: 5,
                decoration: InputDecoration(labelText: tr('Paste TSV or JSON glossary')),
              ),
            ],
            if (_status != null) ...[
              const SizedBox(height: 8),
              Text(_status!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Close'))),
        if (widget.canImport)
          FilledButton(
            key: const ValueKey('glossary-import-submit'),
            onPressed: _import,
            child: Text(tr('Import')),
          ),
      ],
    );
  }
}
