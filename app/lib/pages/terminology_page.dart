import 'dart:async';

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
  const TerminologyPage({super.key, this.concordance, this.initialQuery = ''});

  final TerminologyConcordance? concordance;
  final String initialQuery;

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
  TermReviewStatus? _statusFilter;
  bool _loading = false;
  List<TermAttestation> _extracted = const [];
  String? _loadedForId;
  int _scanGeneration = 0;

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
  }

  @override
  void dispose() {
    _scanGeneration++;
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

  Future<void> _scan(TermConcept concept, TerminologyConcordance concordance) async {
    if (_loadedForId == concept.id) return;
    final generation = ++_scanGeneration;
    _loadedForId = concept.id;
    setState(() {
      _loading = true;
      _extracted = const [];
    });
    final shelf = ShelfScope.of(context);
    final langs = {for (final e in concept.expressions) e.language};
    final found = <TermAttestation>[];
    for (final info in shelf.packs) {
      if (!mounted || _scanGeneration != generation) return;
      if (const {'lexicon', 'forms', crossReferences}.contains(info.references)) continue;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shelf = ShelfScope.maybeOf(context);
    final concordance = _activeConcordance(context);
    final concepts = _filtered(concordance);
    final selected = concepts.where((c) => c.id == _selectedId).firstOrNull ?? concepts.firstOrNull;
    if (selected != null && _loadedForId != selected.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_scan(selected, concordance));
      });
    }
    final recorded = selected == null
        ? const <TermAttestation>[]
        : concordance.attestationsFor(selected.id);
    final extracted = selected != null && _loadedForId == selected.id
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
    final loading = _loading || (selected != null && _loadedForId != selected.id);
    final showCards = selected != null && !loading && attestations.isNotEmpty;
    final domains = concordance.domains;
    final isCustom =
        selected != null && (shelf?.customTerms.any((c) => c.id == selected.id) ?? false);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Terminology concordance')),
        actions: [
          if (widget.concordance == null && shelf != null)
            IconButton(
              key: const ValueKey('add-custom-term'),
              tooltip: tr('Add term'),
              icon: const Icon(Icons.add),
              onPressed: () => unawaited(_openAddTermDialog(context)),
            ),
        ],
      ),
      body: ListView.builder(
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
                          onSelected: (on) => setState(() => _domainFilter = on ? domain : null),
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
                Text(tr('No matching terminology concept.'), style: theme.textTheme.bodyMedium),
              ] else ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text(selected.label, style: theme.textTheme.titleLarge)),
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
                if (selected.loci.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${tr('Canonical loci')}: ${selected.loci.join(' · ')}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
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
                const SizedBox(height: 12),
                Text(tr('Attested passages'), style: theme.textTheme.titleSmall),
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
                          onSelected: (on) => setState(() => _statusFilter = on ? status : null),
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
