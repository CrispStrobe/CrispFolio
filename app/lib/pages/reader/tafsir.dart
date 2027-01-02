part of '../reader_page.dart';

class _TafsirPage extends StatefulWidget {
  const _TafsirPage(this.keys, this.source);
  final List<String> keys;
  final Pack source;
  @override
  State<_TafsirPage> createState() => _TafsirState();
}

class _TafsirState extends State<_TafsirPage> {
  // The web release leaves this face out of Flutter's eager font manifest.
  // Native builds and flutter run already register it with the regular face.
  static Future<void>? _italic;

  @override
  void initState() {
    super.initState();
    if (const bool.fromEnvironment('FOLIO_DEFER_ITALIC')) {
      _italic ??=
          (FontLoader('Gentium Plus')
                ..addFont(rootBundle.load('assets/fonts/GentiumPlus-Italic.ttf')))
              .load()
              .catchError((Object error) {
                // Keep the commentary readable with fallback styling and retry
                // on the next visit after a failed download.
                _italic = null;
              });
    }
  }

  late String verse = widget.keys.first;
  String filter = '';
  final selected = <String, Future<Pack>>{};

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final available = shelf.packs.where(
      (p) => p.licence.availableInCorpus(forStore: shelf.forStore || storeBuild),
    );
    // A privately imported commentary may only exist on this shelf.
    // Keep store restrictions and the corpus filter for Bible links.
    final books = (shelf.forStore || storeBuild ? available : shelf.packs).where(isTafsirInfo);
    final related = bibleParallels(verse);
    return Scaffold(
      appBar: AppBar(title: Text('${tr('Compare tafsīr')} · $verse')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.keys.length > 1)
            Wrap(
              children: [
                for (final k in widget.keys)
                  ChoiceChip(
                    label: Text(k),
                    selected: verse == k,
                    onSelected: (_) => setState(() => verse = k),
                  ),
              ],
            ),
          if (isQuran(widget.source))
            for (final i in widget.source.find(verse))
              SelectableText(
                widget.source.passageText(i),
                textDirection: widget.source.info.rightToLeft
                    ? TextDirection.rtl
                    : TextDirection.ltr,
              ),
          TextButton.icon(
            icon: const Icon(Icons.library_books),
            label: Text(tr('Browse tafsīr')),
            onPressed: () => unawaited(
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CollectionsPage(
                    collection: collectionsHere.firstWhere((c) => c.id == 'tafsir'),
                  ),
                ),
              ),
            ),
          ),
          if (books.isNotEmpty)
            TextField(
              decoration: InputDecoration(labelText: tr('Author, century or tradition')),
              onChanged: (s) => setState(() => filter = fold(s.trim(), 'en')),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final p in books)
                if (selected.containsKey(p.id) ||
                    fold('${p.author} ${p.title} ${p.edition}', 'en').contains(filter))
                  FilterChip(
                    label: Text(p.author == null ? p.title : '${p.author} · ${p.title}'),
                    selected: selected.containsKey(p.id),
                    onSelected: (on) => setState(() {
                      if (on) {
                        selected[p.id] = shelf.open(p.id);
                      } else {
                        selected.remove(p.id);
                      }
                    }),
                  ),
            ],
          ),
          if (related != null)
            for (final bible in available.where((p) => p.references == 'bible'))
              TextButton(
                onPressed: () => unawaited(openReader(context, bible.id, ref: related)),
                child: Text('${tr('Related passage')} · ${bible.title} · $related'),
              ),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final entry in selected.entries)
                  SizedBox(
                    key: ValueKey(entry.key),
                    width: box.maxWidth >= 760 && selected.length > 1
                        ? (box.maxWidth - 12) / 2
                        : box.maxWidth,
                    child: FutureBuilder<Pack>(
                      future: entry.value,
                      builder: (context, result) {
                        if (result.hasError) return Text(explain(result.error!));
                        final pack = result.data;
                        if (pack == null) return const LinearProgressIndicator();
                        final hits = pack.resolve(verse);
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  pack.info.title,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text('${pack.info.author ?? ''} · ${pack.info.edition ?? ''}'),
                                if (hits.isEmpty) Text(tr('No passage for this verse')),
                                for (final i in hits) ...[
                                  TextButton(
                                    onPressed: () => unawaited(
                                      openReader(context, entry.key, ref: pack.refs[i]),
                                    ),
                                    child: Text(pack.refs[i]),
                                  ),
                                  SelectableText.rich(
                                    TextSpan(
                                      children: [
                                        for (final part in tafsirSegments(pack.passageText(i)))
                                          TextSpan(
                                            text: part.$2,
                                            style: switch (part.$1) {
                                              'note' => const TextStyle(
                                                fontStyle: FontStyle.italic,
                                                fontSize: 13,
                                              ),
                                              'quote' => const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                              'report' => const TextStyle(
                                                decoration: TextDecoration.underline,
                                              ),
                                              _ => null,
                                            },
                                          ),
                                      ],
                                    ),
                                    textDirection: pack.info.rightToLeft
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                  ),
                                  QuickTranslation.note(
                                    pack.info,
                                    pack.passageText(i),
                                    key: ValueKey((pack.info.id, pack.refs[i], verse)),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
