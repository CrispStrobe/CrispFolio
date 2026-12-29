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
  String _query = '';
  String? _selectedId;
  bool _loading = false;
  List<TermAttestation> _extracted = const [];
  String? _loadedForId;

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
      if (info.references == 'lexicon') continue;
      final matches =
          langs.any((l) => servesLanguage(info.language, l)) ||
          (info.language == 'jrb' && (langs.contains('ar') || langs.contains('he')));
      if (!matches) continue;
      try {
        packs.add(await shelf.open(info.id));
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
    final attestations = <TermAttestation>[
      ...recorded,
      for (final cand in _extracted)
        if (!recorded.any((r) => r.editionId == cand.editionId && r.ref == cand.ref)) cand,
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in concepts)
                ChoiceChip(
                  label: Text(c.label),
                  selected: selected?.id == c.id,
                  onSelected: (_) => setState(() {
                    _selectedId = c.id;
                    _loadedForId = null;
                  }),
                ),
            ],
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
                  Chip(
                    label: Text(
                      [
                        '${trLanguage(e.language)}${e.script.isNotEmpty ? ' (${e.script})' : ''}: ${e.form}',
                        if (e.transliteration.isNotEmpty) e.transliteration,
                      ].join(' · '),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(tr('Attested passages'), style: theme.textTheme.titleSmall),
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
                Card(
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
                          textDirection:
                              a.language == 'ar' || a.language == 'he' || a.language == 'hbo'
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          [
                            switch (a.status) {
                              TermReviewStatus.reviewed => tr('Reviewed equivalent'),
                              TermReviewStatus.editorial => tr('Editorial glossary'),
                              TermReviewStatus.candidate => tr('Automatic suggestion'),
                            },
                            '${(a.confidence * 100).round()} %',
                            a.attribution,
                            a.licence,
                          ].where((s) => s.isNotEmpty).join(' · '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => unawaited(openReader(context, a.editionId, ref: a.ref)),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
