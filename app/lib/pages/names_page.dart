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

/// The persons, places and peoples that a text names, the most frequent first.
class NamesPage extends StatefulWidget {
  const NamesPage({super.key, required this.pack});

  final Pack pack;

  @override
  State<NamesPage> createState() => _NamesPageState();
}

class _NamesPageState extends State<NamesPage> {
  late final _all = namesIn(widget.pack);
  String? _kind;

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
      appBar: AppBar(title: Text(tr('Names'))),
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
