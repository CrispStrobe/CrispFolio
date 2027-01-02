import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'search_page.dart';

/// What a name stands for, in words.
String nameKind(String kind) => switch (kind) {
  'person' => tr('Name of a person'),
  'place' => tr('Name of a place'),
  'people' => tr('Name of a people or group'),
  _ => tr('Other name'),
};

/// The persons, places and peoples that a text names, the most frequent first,
/// plus structured Arabic personal-name component queries (`CAT-08`).
class NamesPage extends StatefulWidget {
  const NamesPage({super.key, required this.pack});

  final Pack pack;

  @override
  State<NamesPage> createState() => _NamesPageState();
}

class _NamesPageState extends State<NamesPage> {
  late final _all = namesIn(widget.pack);
  String? _kind;
  late bool _showArabicSearch = _isArabicLike(widget.pack.info.language);

  static bool _isArabicLike(String lang) {
    final primary = lang.split('-').first.toLowerCase();
    return primary == 'ar' || primary == 'jrb';
  }

  void _search(FoundName name) {
    final word = widget.pack.layerNames.contains('lemma') ? 'lemma:${name.name}' : name.name;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchPage(pack: widget.pack, query: '$word&$nameLayer:${name.kind}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.pack.info, theme = Theme.of(context).textTheme;
    final shown = [
      for (final n in _all)
        if (_kind == null || n.kind == _kind) n,
    ];
    final kinds = {for (final n in _all) n.kind};
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Names')),
        actions: [
          IconButton(
            key: const ValueKey('toggle-arabic-name-search'),
            tooltip: tr('Arabic personal names'),
            icon: Icon(_showArabicSearch ? Icons.person_search : Icons.person_search_outlined),
            onPressed: () => setState(() => _showArabicSearch = !_showArabicSearch),
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            itemCount: shown.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(info.shownTitle, style: theme.titleMedium),
                      if (_showArabicSearch) ...[
                        const SizedBox(height: 12),
                        _ArabicPersonalNamePanel(pack: widget.pack),
                        const SizedBox(height: 12),
                        const Divider(),
                      ],
                      Text(
                        tr('A program found these names. Some are missing or of the wrong kind.'),
                        style: theme.bodySmall,
                      ),
                      if (!widget.pack.layerNames.contains('lemma'))
                        Text(
                          tr(
                            'The forms of a name stand together once the words have their dictionary forms.',
                          ),
                          style: theme.bodySmall,
                        ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ChoiceMenu<String?>(
                          label: tr('Kinds of names'),
                          icon: Icons.filter_list,
                          value: _kind,
                          onChanged: (kind) => setState(() => _kind = kind),
                          options: [
                            for (final (kind, label) in [
                              (null, tr('All names')),
                              ('person', tr('Persons')),
                              ('place', tr('Places')),
                              ('people', tr('Peoples')),
                              ('other', tr('Others')),
                            ])
                              if (kind == null || kinds.contains(kind)) (kind, label),
                          ],
                        ),
                      ),
                      if (shown.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Text(tr('No names of this kind.')),
                        ),
                    ],
                  ),
                );
              }
              final n = shown[i - 1];
              return InkWell(
                onTap: () => _search(n),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.name,
                              style: readingStyle(context, info.language, 19).copyWith(height: 1.3),
                            ),
                            if (_kind == null) Text(nameKind(n.kind), style: theme.bodySmall),
                          ],
                        ),
                      ),
                      Text(
                        '${n.tokens.length}',
                        style: theme.bodyLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Structured Arabic personal-name query panel (`CAT-08`) with kunya, ism,
/// nasab, laqab, nisba fields, loose/strict toggle, and explicit match vs.
/// contradiction evidence cards.
class _ArabicPersonalNamePanel extends StatefulWidget {
  const _ArabicPersonalNamePanel({required this.pack});

  final Pack pack;

  @override
  State<_ArabicPersonalNamePanel> createState() => _ArabicPersonalNamePanelState();
}

class _ArabicPersonalNamePanelState extends State<_ArabicPersonalNamePanel> {
  final _kunya = TextEditingController();
  final _ism = TextEditingController();
  final _nasab = TextEditingController();
  final _laqab = TextEditingController();
  final _nisba = TextEditingController();
  ArabicNameMatchMode _mode = ArabicNameMatchMode.loose;
  late final ArabicNameDirectory _directory = ArabicNameDirectory(
    profiles: [
      ...buildPilotArabicNameProfiles(),
      ...ArabicNameDirectory.profilesFromPack(widget.pack),
    ],
  );

  @override
  void dispose() {
    _kunya.dispose();
    _ism.dispose();
    _nasab.dispose();
    _laqab.dispose();
    _nisba.dispose();
    super.dispose();
  }

  Widget _field(Key key, TextEditingController controller, String label) => SizedBox(
    width: 155,
    child: TextField(
      key: key,
      controller: controller,
      decoration: InputDecoration(labelText: label, isDense: true),
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final query = ArabicNameQuery(
      kunya: _kunya.text,
      ism: _ism.text,
      nasab: _nasab.text,
      laqab: _laqab.text,
      nisba: _nisba.text,
      mode: _mode,
    );
    final matches = query.isEmpty ? const <ArabicNameMatch>[] : _directory.search(query);

    return Container(
      key: const ValueKey('arabic-name-query-panel'),
      padding: const EdgeInsets.all(12),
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
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr('Arabic personal names'),
                style: textTheme.labelLarge?.copyWith(color: scheme.primary),
              ),
              ChoiceChip(
                key: const ValueKey('ar-name-mode-loose'),
                visualDensity: VisualDensity.compact,
                label: Text(tr('Loose')),
                selected: _mode == ArabicNameMatchMode.loose,
                onSelected: (_) => setState(() => _mode = ArabicNameMatchMode.loose),
              ),
              ChoiceChip(
                key: const ValueKey('ar-name-mode-strict'),
                visualDensity: VisualDensity.compact,
                label: Text(tr('Strict')),
                selected: _mode == ArabicNameMatchMode.strict,
                onSelected: (_) => setState(() => _mode = ArabicNameMatchMode.strict),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _field(const ValueKey('ar-name-kunya'), _kunya, tr('Kunya')),
              _field(const ValueKey('ar-name-ism'), _ism, tr('Ism')),
              _field(const ValueKey('ar-name-nasab'), _nasab, tr('Nasab')),
              _field(const ValueKey('ar-name-laqab'), _laqab, tr('Laqab')),
              _field(const ValueKey('ar-name-nisba'), _nisba, tr('Nisba')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr('Component evidence only — not an identity verdict.'),
            style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (!query.isEmpty) ...[
            const SizedBox(height: 8),
            if (matches.isEmpty)
              Text(tr('No matching Arabic personal names.'), style: textTheme.bodySmall)
            else
              for (final (idx, m) in matches.take(6).indexed) ...[
                if (idx > 0) const Divider(height: 12),
                Text(
                  m.reviewedDeathLabel == null
                      ? m.profile.displayName
                      : '${m.profile.displayName} (d. ${m.reviewedDeathLabel})',
                  style: textTheme.titleSmall,
                ),
                if (m.matchedEvidence.isNotEmpty) ...[
                  Text(
                    tr('Matched evidence'),
                    style: textTheme.labelSmall?.copyWith(color: scheme.primary),
                  ),
                  for (final ev in m.matchedEvidence)
                    Text('+ ${ev.explanation}', style: textTheme.bodySmall),
                ],
                if (m.incompatibleEvidence.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    tr('Incompatible components'),
                    style: textTheme.labelSmall?.copyWith(color: scheme.error),
                  ),
                  for (final ev in m.incompatibleEvidence)
                    Text(
                      '! ${ev.explanation}',
                      style: textTheme.bodySmall?.copyWith(color: scheme.error),
                    ),
                ],
              ],
          ],
        ],
      ),
    );
  }
}
