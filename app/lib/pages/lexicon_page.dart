import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'search_all_page.dart';

typedef _Lemma = ({String lemma, String gloss, String pos, int count, int works});

class LexiconPage extends StatefulWidget {
  const LexiconPage({super.key});

  @override
  State<LexiconPage> createState() => _LexiconPageState();
}

class _LexiconPageState extends State<LexiconPage> {
  final _find = TextEditingController();
  String? _language;
  Future<_Lexicon>? _future;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final shelf = ShelfScope.of(context);
    final languages = {
      for (final item in shelf.items)
        if (isText(item.info)) item.info.language.split('-').first,
    };
    final active = shelf.activeLanguage;
    _language = languages.contains(active) ? active : languages.firstOrNull;
    _future = _load();
  }

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  Future<_Lexicon> _load() async {
    final shelf = ShelfScope.of(context);
    final language = _language;
    if (language == null) return (items: <_Lemma>[], texts: 0, skipped: 0);
    final entries = <String, _Lemma>{};
    var texts = 0, skipped = 0;
    for (final info in shelf.items.map((i) => i.info)) {
      if (!isText(info) || info.language.split('-').first != language) continue;
      final pack = await shelf.open(info.id);
      final lemmas = pack.layer('lemma');
      if (lemmas == null) {
        skipped++;
        continue;
      }
      texts++;
      final glosses = pack.layer('gloss'), classes = pack.layer('pos');
      final seen = <String>{};
      for (var t = 0; t < pack.tokenCount; t++) {
        final lemma = lemmas.value(t).trim();
        if (lemma.isEmpty) continue;
        final key = fold(lemma, info.language);
        if (key.isEmpty) continue;
        seen.add(key);
        final old = entries[key];
        final gloss = glosses?.value(t).trim() ?? '';
        final pos = classes?.value(t).trim() ?? '';
        entries[key] = (
          lemma: old?.lemma ?? lemma,
          gloss: old != null && old.gloss.isNotEmpty ? old.gloss : gloss,
          pos: old != null && old.pos.isNotEmpty ? old.pos : pos,
          count: (old?.count ?? 0) + 1,
          works: old?.works ?? 0,
        );
      }
      // Count work coverage once for each lemma seen in this text.
      for (final key in seen) {
        final old = entries[key]!;
        entries[key] = (
          lemma: old.lemma,
          gloss: old.gloss,
          pos: old.pos,
          count: old.count,
          works: old.works + 1,
        );
      }
    }
    final items = entries.values.toList()..sort((a, b) => b.count.compareTo(a.count));
    return (items: items, texts: texts, skipped: skipped);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final languages = <String>{
      for (final item in shelf.items)
        if (isText(item.info)) item.info.language.split('-').first,
    }.toList()..sort();
    final filter = fold(_find.text.trim(), _language ?? 'en');
    return Scaffold(
      appBar: AppBar(title: Text(tr('Lexicon'), overflow: TextOverflow.ellipsis)),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr('Words by dictionary form across installed texts.'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _language,
                      decoration: InputDecoration(labelText: tr('Language')),
                      items: [
                        for (final l in languages)
                          DropdownMenuItem(value: l, child: Text(languageName(l))),
                      ],
                      onChanged: (language) {
                        if (language == null) return;
                        setState(() {
                          _language = language;
                          _future = _load();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _find,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: tr('Search'),
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<_Lexicon>(
                  future: _future,
                  builder: (context, snapshot) => switch (snapshot) {
                    AsyncSnapshot(:final error?) => Center(child: Text(explain(error))),
                    AsyncSnapshot(:final data?) => () {
                      final shown = [
                        for (final e in data.items)
                          if (filter.isEmpty || fold(e.lemma, _language ?? 'en').contains(filter))
                            e,
                      ];
                      if (shown.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              data.texts == 0
                                  ? tr(
                                      'No dictionary forms yet. Add a text with analysis, such as GLAUx or MACULA.',
                                    )
                                  : tr('Nothing found'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => _LemmaTile(shown[i], _language ?? 'grc'),
                      );
                    }(),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _Lexicon = ({List<_Lemma> items, int texts, int skipped});

class _LemmaTile extends StatelessWidget {
  const _LemmaTile(this.item, this.language);

  final _Lemma item;
  final String language;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SearchAllPage(initialQuery: 'lemma:${item.lemma}')),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.lemma, style: readingStyle(context, language, 21)),
                  if (item.gloss.isNotEmpty || item.pos.isNotEmpty)
                    Text(
                      [
                        if (item.pos.isNotEmpty) item.pos,
                        if (item.gloss.isNotEmpty) item.gloss,
                      ].join(' · '),
                      style: theme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${item.count}', style: theme.bodyLarge),
                Text('${item.works}', style: theme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
