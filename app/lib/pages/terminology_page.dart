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
  late final TerminologyConcordance _concordance = widget.concordance ?? TerminologyConcordance();
  late final TextEditingController _controller = TextEditingController(text: widget.initialQuery);
  final Map<String, TermReviewStatus> _overrides = {};
  String _query = '';
  String? _selectedId;
  TermReviewStatus? _statusFilter;
  bool _loading = false;
  List<TermAttestation> _extracted = const [];
  String? _loadedForId;

  static bool _isRtl(String language, [String script = '']) {
    final base = language.toLowerCase().split(RegExp(r'[-_]')).first;
    return script == 'Hebr' ||
        script == 'Arab' ||
        const {'ar', 'arb', 'ara', 'he', 'hbo', 'heb', 'jrb', 'fa', 'syc', 'arc'}.contains(base);
  }

  static String _attestationKey(TermAttestation a) =>
      '${a.conceptId}|${a.editionId}|${a.ref}|${a.matchedForm}';

  TermReviewStatus _effectiveStatus(TermAttestation a) =>
      _overrides[_attestationKey(a)] ?? a.status;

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
    _controller.dispose();
    super.dispose();
  }

  List<TermConcept> get _filtered {
    if (_query.isEmpty) return _concordance.concepts;
    final direct = _concordance.lookup(_query);
    if (direct.isNotEmpty) return direct;
    final lower = _query.toLowerCase();
    return [
      for (final c in _concordance.concepts)
        if (c.label.toLowerCase().contains(lower) ||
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

  Future<void> _scan(TermConcept concept) async {
    if (_loadedForId == concept.id) return;
    _loadedForId = concept.id;
    setState(() {
      _loading = true;
      _extracted = const [];
    });
    final shelf = ShelfScope.of(context);
    final langs = {for (final e in concept.expressions) e.language};
    final packs = <Pack>[];
    for (final info in shelf.packs) {
      if (const {'lexicon', 'forms', crossReferences}.contains(info.references)) continue;
      final matches =
          langs.any((l) => servesLanguage(info.language, l)) ||
          (info.language == 'jrb' && (langs.contains('ar') || langs.contains('he')));
      if (!matches) continue;
      try {
        packs.add(await shelf.openTransient(info.id));
      } catch (_) {
        // Ignore packs that fail to open locally.
      }
    }
    if (!mounted || _loadedForId != concept.id) return;
    setState(() {
      _extracted = _concordance.extractAttestations(packs, concept);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final concepts = _filtered;
    final selected = concepts.where((c) => c.id == _selectedId).firstOrNull ?? concepts.firstOrNull;
    if (selected != null && _loadedForId != selected.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_scan(selected));
      });
    }
    final recorded = selected == null
        ? const <TermAttestation>[]
        : _concordance.attestationsFor(selected.id);
    final allAttestations = <TermAttestation>[
      ...recorded,
      for (final cand in _extracted)
        if (!recorded.any((r) => r.editionId == cand.editionId && r.ref == cand.ref)) cand,
    ];
    final attestations = _statusFilter == null
        ? allAttestations
        : [
            for (final a in allAttestations)
              if (_effectiveStatus(a) == _statusFilter) a,
          ];

    return Scaffold(
      appBar: AppBar(title: Text(tr('Terminology concordance'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: tr('Search Arabic, Hebrew, Greek or Latin term…'),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('Clear'),
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        setState(() {
                          _query = '';
                          _loadedForId = null;
                        });
                      },
                    ),
            ),
            onChanged: (value) => setState(() {
              _query = value.trim();
              _loadedForId = null;
            }),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (idx, c) in concepts.indexed) ...[
                  if (idx > 0) const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(c.label),
                    selected: selected?.id == c.id,
                    onSelected: (_) => setState(() {
                      _selectedId = c.id;
                      _statusFilter = null;
                      _loadedForId = null;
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
            const SizedBox(height: 16),
            Text(selected.label, style: theme.textTheme.titleLarge),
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
            const SizedBox(height: 12),
            Text(tr('Cross-language expressions'), style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in selected.expressions)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Chip(
                      label: Text(
                        [
                          '${trLanguage(e.language)}${e.script.isNotEmpty ? ' (${e.script})' : ''}: ${e.form}',
                          if (e.transliteration.isNotEmpty) e.transliteration,
                        ].join(' · '),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(tr('Attested passages'), style: theme.textTheme.titleSmall),
            if (allAttestations.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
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
            ],
            const SizedBox(height: 6),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (attestations.isEmpty)
              Text(
                tr('No installed edition attests this term yet.'),
                style: theme.textTheme.bodyMedium,
              )
            else
              for (final a in attestations)
                Builder(
                  builder: (context) {
                    final status = _effectiveStatus(a);
                    final key = _attestationKey(a);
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
                              textDirection: _isRtl(a.language)
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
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
                                onPressed: () =>
                                    setState(() => _overrides[key] = TermReviewStatus.reviewed),
                              )
                            else if (_overrides.containsKey(key))
                              TextButton.icon(
                                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                                icon: const Icon(Icons.undo, size: 16),
                                label: Text(tr('Reset to suggestion')),
                                onPressed: () => setState(() => _overrides.remove(key)),
                              ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => unawaited(openReader(context, a.editionId, ref: a.ref)),
                      ),
                    );
                  },
                ),
          ],
        ],
      ),
    );
  }
}
