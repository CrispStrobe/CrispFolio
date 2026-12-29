import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Multilingual terminology concordance browser (`SCH-03`).
///
/// Lets readers browse scholarly philosophical concepts across Arabic,
/// Judaeo-Arabic, Hebrew, Greek, and Latin, inspect attributed passage
/// attestations extracted from installed editions, distinguish automatic
/// candidate suggestions from editorial/reviewed equivalents, and jump back
/// to the exact passage in the reader.
class TerminologyConcordancePage extends StatefulWidget {
  const TerminologyConcordancePage({
    super.key,
    this.concordance,
    this.initialQuery,
    this.initialConceptId,
  });

  final TerminologyConcordance? concordance;
  final String? initialQuery;
  final String? initialConceptId;

  @override
  State<TerminologyConcordancePage> createState() => _TerminologyConcordancePageState();
}

class _TerminologyConcordancePageState extends State<TerminologyConcordancePage> {
  late final TerminologyConcordance _concordance = widget.concordance ?? TerminologyConcordance();
  late final TextEditingController _query = TextEditingController(text: widget.initialQuery ?? '');
  final Map<String, List<TermAttestation>> _extracted = {};
  final Map<String, TermReviewStatus> _overrides = {};
  String? _selectedId;
  String? _languageFilter;
  TermReviewStatus? _statusFilter;
  bool _scanning = false;
  int _generation = 0, _done = 0, _total = 0;
  String? _error;

  static bool _isTextPack(PackInfo info) =>
      !const {'lexicon', 'forms', crossReferences}.contains(info.references);

  static bool _isRtl(String language, [String script = '']) {
    final base = language.toLowerCase().split(RegExp(r'[-_]')).first;
    return script == 'Hebr' ||
        script == 'Arab' ||
        const {'ar', 'arb', 'ara', 'he', 'hbo', 'heb', 'jrb', 'fa', 'syc', 'arc'}.contains(base);
  }

  static String _attestationKey(TermAttestation a) =>
      '${a.conceptId}|${a.editionId}|${a.ref}|${a.matchedForm}';

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialConceptId ?? _filteredConcepts().firstOrNull?.id;
  }

  bool _initialScanScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialScanScheduled) return;
    final selected = _selectedConcept;
    if (selected != null && !_extracted.containsKey(selected.id) && !_scanning) {
      _initialScanScheduled = true;
      unawaited(
        Future.microtask(() {
          if (mounted) return _scanConcept(selected);
        }),
      );
    }
  }

  @override
  void dispose() {
    _generation++;
    _query.dispose();
    super.dispose();
  }

  List<TermConcept> _filteredConcepts() {
    final q = _query.text.trim();
    if (q.isEmpty) return _concordance.concepts;
    final exact = _concordance.lookup(q);
    final seen = {for (final c in exact) c.id};
    final lower = q.toLowerCase();
    final out = [...exact];
    for (final c in _concordance.concepts) {
      if (seen.contains(c.id)) continue;
      final inMeta =
          c.label.toLowerCase().contains(lower) ||
          c.domain.toLowerCase().contains(lower) ||
          c.sense.toLowerCase().contains(lower) ||
          c.id.toLowerCase().contains(lower);
      final inExpr = c.expressions.any(
        (e) =>
            e.form.toLowerCase().contains(lower) ||
            e.transliteration.toLowerCase().contains(lower) ||
            e.variants.any((v) => v.toLowerCase().contains(lower)),
      );
      if (inMeta || inExpr) out.add(c);
    }
    return out;
  }

  TermConcept? get _selectedConcept {
    final visible = _filteredConcepts();
    if (visible.isEmpty) return null;
    for (final c in visible) {
      if (c.id == _selectedId) return c;
    }
    return visible.first;
  }

  Future<void> _scanConcept(TermConcept concept) async {
    final shelf = ShelfScope.of(context);
    final texts = shelf.packs.where(_isTextPack).toList();
    final generation = ++_generation;
    bool stopped() => !mounted || generation != _generation;
    setState(() {
      _scanning = true;
      _done = 0;
      _total = texts.length;
      _error = null;
    });
    final found = <TermAttestation>[];
    try {
      for (var i = 0; i < texts.length; i++) {
        if (stopped()) return;
        try {
          final pack = await shelf.openTransient(texts[i].id);
          if (stopped()) return;
          found.addAll(_concordance.extractAttestations([pack], concept));
        } catch (_) {
          // Skip unreadable packs without aborting the rest of the shelf scan.
        }
        if (!stopped()) {
          setState(() => _done = i + 1);
        }
      }
      if (!stopped()) {
        setState(() {
          _extracted[concept.id] = found;
          _scanning = false;
        });
      }
    } catch (e) {
      if (!stopped()) {
        setState(() {
          _error = e.toString();
          _scanning = false;
        });
      }
    }
  }

  List<TermAttestation> _attestationsFor(TermConcept concept) {
    final recorded = _concordance.attestationsFor(concept.id);
    final live = _extracted[concept.id] ?? const <TermAttestation>[];
    final seen = <String>{};
    final combined = <TermAttestation>[];
    for (final a in [...recorded, ...live]) {
      final key = _attestationKey(a);
      if (seen.add(key)) combined.add(a);
    }
    return combined;
  }

  TermReviewStatus _effectiveStatus(TermAttestation a) =>
      _overrides[_attestationKey(a)] ?? a.status;

  String _statusLabel(TermReviewStatus status) => switch (status) {
    TermReviewStatus.reviewed => tr('Reviewed equivalent'),
    TermReviewStatus.editorial => tr('Editorial equivalent'),
    TermReviewStatus.candidate => tr('Automatic suggestion'),
  };

  void _selectConcept(TermConcept concept) {
    setState(() {
      _selectedId = concept.id;
      _languageFilter = null;
      _statusFilter = null;
    });
    if (!_extracted.containsKey(concept.id)) {
      unawaited(_scanConcept(concept));
    }
  }

  Widget _statusBadge(BuildContext context, TermAttestation a, TermReviewStatus status) {
    final scheme = Theme.of(context).colorScheme;
    final reviewed = status != TermReviewStatus.candidate;
    final pct = (a.confidence * 100).round();
    final label = reviewed
        ? _statusLabel(status)
        : '${_statusLabel(status)} · ${tr('Confidence: {0}%', ['$pct'])}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: reviewed ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: reviewed ? scheme.primary : scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            reviewed ? Icons.verified_outlined : Icons.auto_awesome_outlined,
            size: 14,
            color: reviewed ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: reviewed ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final concepts = _filteredConcepts();
    final selected = _selectedConcept;
    final allAttestations = selected == null
        ? const <TermAttestation>[]
        : _attestationsFor(selected);
    final languages = {for (final a in allAttestations) a.language}.toList()..sort();
    final filteredAttestations = [
      for (final a in allAttestations)
        if ((_languageFilter == null || a.language == _languageFilter) &&
            (_statusFilter == null || _effectiveStatus(a) == _statusFilter))
          a,
    ];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(tr('Terminology concordance'))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  tr(
                    'Automatic suggestions are matched from installed editions and are not human verification.',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _query,
                  decoration: InputDecoration(
                    labelText: tr('Filter concepts or search in any script'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('Cancel'),
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _query.clear();
                              final next = _filteredConcepts().firstOrNull;
                              setState(() {
                                _selectedId = next?.id;
                                _languageFilter = null;
                                _statusFilter = null;
                              });
                              if (next != null && !_extracted.containsKey(next.id)) {
                                unawaited(_scanConcept(next));
                              }
                            },
                          ),
                  ),
                  onChanged: (_) {
                    final next = _filteredConcepts().firstOrNull;
                    final changed = next != null && next.id != _selectedConcept?.id;
                    setState(() {
                      if (next != null && !_filteredConcepts().any((c) => c.id == _selectedId)) {
                        _selectedId = next.id;
                        _languageFilter = null;
                        _statusFilter = null;
                      }
                    });
                    if (changed && !_extracted.containsKey(next.id)) {
                      unawaited(_scanConcept(next));
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (concepts.isEmpty)
                  Text(tr('No matching concepts.'))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in concepts)
                        ChoiceChip(
                          label: Text(c.label),
                          selected: selected?.id == c.id,
                          onSelected: (_) => _selectConcept(c),
                        ),
                    ],
                  ),
                if (selected != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(selected.label, style: theme.textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(selected.domain, style: theme.textTheme.labelMedium),
                          if (selected.sense.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(selected.sense, style: theme.textTheme.bodyMedium),
                          ],
                          const SizedBox(height: 10),
                          Text(
                            tr('Reviewed concept equivalents'),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          for (final expr in selected.expressions)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  SizedBox(
                                    width: 78,
                                    child: Text(
                                      expr.script.isEmpty
                                          ? expr.language
                                          : '${expr.language} (${expr.script})',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Directionality(
                                          textDirection: _isRtl(expr.language, expr.script)
                                              ? TextDirection.rtl
                                              : TextDirection.ltr,
                                          child: SelectableText(
                                            expr.form,
                                            style: readingStyle(context, expr.language, 16),
                                          ),
                                        ),
                                        if (expr.transliteration.isNotEmpty ||
                                            expr.variants.isNotEmpty)
                                          Text(
                                            [
                                              if (expr.transliteration.isNotEmpty)
                                                expr.transliteration,
                                              if (expr.variants.isNotEmpty)
                                                expr.variants.join(' · '),
                                            ].join(' — '),
                                            style: theme.textTheme.bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${tr('Attested passages')} (${filteredAttestations.length})',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (_scanning)
                        TextButton(
                          onPressed: () {
                            _generation++;
                            setState(() => _scanning = false);
                          },
                          child: Text(tr('Cancel')),
                        ),
                    ],
                  ),
                  if (_scanning) ...[
                    LinearProgressIndicator(value: _total > 0 ? _done / _total : null),
                    const SizedBox(height: 4),
                    Text(tr('Editions examined: {0}/{1}', [_done, _total])),
                  ],
                  if (_error case final error?) Text(error),
                  if (allAttestations.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilterChip(
                          label: Text(tr('All')),
                          selected: _statusFilter == null,
                          onSelected: (_) => setState(() => _statusFilter = null),
                        ),
                        for (final status in TermReviewStatus.values)
                          FilterChip(
                            label: Text(_statusLabel(status)),
                            selected: _statusFilter == status,
                            onSelected: (on) => setState(() => _statusFilter = on ? status : null),
                          ),
                      ],
                    ),
                    if (languages.length > 1) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FilterChip(
                            label: Text(tr('All languages')),
                            selected: _languageFilter == null,
                            onSelected: (_) => setState(() => _languageFilter = null),
                          ),
                          for (final lang in languages)
                            FilterChip(
                              label: Text('${trLanguage(lang)} ($lang)'),
                              selected: _languageFilter == lang,
                              onSelected: (on) =>
                                  setState(() => _languageFilter = on ? lang : null),
                            ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  if (!_scanning && filteredAttestations.isEmpty)
                    Text(tr('No matching passages in installed texts.'))
                  else
                    for (final a in filteredAttestations)
                      Builder(
                        builder: (context) {
                          final status = _effectiveStatus(a);
                          final rtl = _isRtl(a.language);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Directionality(
                                        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                                        child: Text(
                                          a.matchedForm,
                                          style: readingStyle(context, a.language, 17),
                                        ),
                                      ),
                                      _statusBadge(context, a, status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Directionality(
                                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                                    child: SelectableText(
                                      a.passageExcerpt,
                                      style: readingStyle(context, a.language, 15),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${a.editionTitle} · ${a.ref} · ${trLanguage(a.language)} (${a.language})',
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  if (a.attribution.isNotEmpty)
                                    Text(a.attribution, style: theme.textTheme.bodySmall),
                                  Text(
                                    '${tr('Licence')}: ${a.licence}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  if (a.note.isNotEmpty)
                                    Text(
                                      a.note == 'Matched via reversible Judaeo-Arabic script key'
                                          ? tr('Matched via reversible Judaeo-Arabic script key')
                                          : a.note,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      TextButton.icon(
                                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                                        label: Text(tr('Open passage in reader')),
                                        onPressed: () =>
                                            unawaited(openReader(context, a.editionId, ref: a.ref)),
                                      ),
                                      if (status == TermReviewStatus.candidate)
                                        TextButton.icon(
                                          icon: const Icon(Icons.check_circle_outline, size: 18),
                                          label: Text(tr('Mark reviewed')),
                                          onPressed: () => setState(() {
                                            _overrides[_attestationKey(a)] =
                                                TermReviewStatus.reviewed;
                                          }),
                                        )
                                      else if (_overrides.containsKey(_attestationKey(a)))
                                        TextButton.icon(
                                          icon: const Icon(Icons.undo, size: 18),
                                          label: Text(tr('Reset to suggestion')),
                                          onPressed: () => setState(() {
                                            _overrides.remove(_attestationKey(a));
                                          }),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
