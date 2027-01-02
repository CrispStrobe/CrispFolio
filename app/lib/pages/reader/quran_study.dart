part of '../reader_page.dart';

/// Open at the selected ayah, even when the viewport starts elsewhere.
void openQuranStudy(BuildContext context, Pack source, String ref) {
  unawaited(
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _QuranStudy(source, ref))),
  );
}

enum _StudyIndex { roots, themes, parallels }

class _QuranStudy extends StatefulWidget {
  const _QuranStudy(this.source, this.ref);
  final Pack source;
  final String ref;
  @override
  State<_QuranStudy> createState() => _QuranStudyState();
}

class _QuranStudyState extends State<_QuranStudy> {
  late _StudyIndex section = widget.source.hasLayer('root')
      ? _StudyIndex.roots
      : _StudyIndex.themes;
  String filter = '';
  final _opened = <String, Future<Pack>>{};
  final _matches = <Pack, List<MutashabihaMatch>>{};

  Widget _search() => TextField(
    key: ValueKey(section),
    decoration: InputDecoration(labelText: tr('Search'), prefixIcon: const Icon(Icons.search)),
    onChanged: (v) => setState(() => filter = v.trim()),
  );

  Widget _themes() {
    final current = comparativeLociFor(widget.ref).toSet();
    final term = fold(quranDigits(filter), 'en');
    final items = [
      for (final l in [...current, ...comparativeLoci.where((l) => !current.contains(l))])
        if (term.isEmpty ||
            fold(
              '${l.quranSpan} ${l.quranSpan.replaceAll('.', ':')} ${l.theme} ${l.targetRef} ${l.tradition}',
              'en',
            ).contains(term))
          l,
    ];
    return Column(
      children: [
        _search(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            tr('Thematic and narrative pointers only; no textual dependence is implied.'),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Message(tr('Nothing found'))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final l = items[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      selected: current.contains(l),
                      title: Text(l.theme),
                      subtitle: Text('Q ${l.quranSpan} · ${l.targetRef}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        final keys = verseKeys(l.quranSpan);
                        if (keys.isEmpty) return;
                        unawaited(
                          openReader(
                            context,
                            widget.source.info.id,
                            ref: keys.first,
                            endRef: keys.length > 1 ? keys.last : null,
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _import() => TextButton.icon(
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ImportPage(format: 'qac', ayah: widget.ref, parallel: widget.source.info.id),
      ),
    ),
    icon: const Icon(Icons.file_open_outlined),
    label: Text(tr('Import Quran morphology')),
  );

  Widget _roots(Pack pack) {
    final layer = pack.layer('root');
    final p = pack.find(widget.ref).firstOrNull;
    if (p == null || layer == null || !layer.indexed) return Center(child: _import());
    final here = <int>{for (var t = pack.start(p); t < pack.end(p); t++) layer.id(t)};
    final term = fold(filter, 'ar').replaceAll(' ', '');
    final ids = <int>[
      for (final id in [
        ...here,
        for (var i = 0; i < layer.terms.length; i++)
          if (!here.contains(i)) i,
      ])
        if (layer.terms[id].isNotEmpty &&
            (term.isEmpty || fold(layer.terms[id], 'ar').replaceAll(' ', '').contains(term)))
          id,
    ];
    return Column(
      children: [
        _search(),
        if (isGuessed(pack.info)) Text(tr('~ estimated · – unavailable')),
        Expanded(
          child: ids.isEmpty
              ? Message(tr('Nothing found'))
              : ListView.builder(
                  itemCount: ids.length,
                  itemBuilder: (_, i) {
                    final id = ids[i];
                    final root = layer.terms[id];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      selected: here.contains(id),
                      title: Text(tr('Root concordance · {0}', [root])),
                      subtitle: here.contains(id) ? Text('Q ${widget.ref}') : null,
                      trailing: Text('${layer.count(id)}'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SearchPage(pack: pack, query: 'root:$root'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _parallels(Pack pack) {
    final matches = _matches.putIfAbsent(
      pack,
      () => findQuranMutashabihat(pack, widget.ref, limit: 50),
    );
    if (matches.isEmpty) return Message(tr('Nothing found'));
    return ListView.builder(
      itemCount: matches.length,
      itemBuilder: (_, i) {
        final m = matches[i];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Q ${m.ref} · ${trMessage(m.meccan ? 'Meccan' : 'Medinan')}'),
          subtitle: Text(m.text, textDirection: TextDirection.rtl),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openReader(
            context,
            widget.source.info.id,
            ref: m.ref,
            compared: [if (widget.source.info.id != pack.info.id) pack.info.id],
          ),
        );
      },
    );
  }

  Widget _arabic(Shelf shelf) {
    final roots = section == _StudyIndex.roots;
    final source = widget.source;
    final qac = shelf.packs.where((p) => p.edition == quranMorphologyEdition).firstOrNull;
    final arabic = shelf.packs
        .where(
          (p) =>
              p.language == 'ar' &&
              !Shelf.isMachine(p.id) &&
              (p.id == 'quran' || p.id.startsWith('quran-')) &&
              p.references == 'plain',
        )
        .firstOrNull;
    final info = source.info.language == 'ar' && (!roots || source.hasLayer('root'))
        ? source.info
        : roots
        ? qac ?? arabic
        : arabic ?? qac;
    if (info == null) {
      if (roots) return Center(child: _import());
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('Open an Arabic Quran edition to compare wording.')),
            TextButton.icon(
              icon: const Icon(Icons.library_books_outlined),
              label: Text(tr('Translations and other editions')),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ScriptureSources(type: 'quran')),
              ),
            ),
          ],
        ),
      );
    }
    Widget study(Pack pack) {
      if (!isQuran(pack) || pack.info.language != 'ar') return Message(tr('Nothing found'));
      return Column(
        children: [
          Text(
            pack.info.shownEdition ?? pack.info.shownTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Expanded(child: roots ? _roots(pack) : _parallels(pack)),
        ],
      );
    }

    if (info.id == source.info.id) return study(source);
    return FutureBuilder<Pack>(
      key: ValueKey(info.id),
      future: _opened.putIfAbsent(info.id, () => shelf.open(info.id)),
      builder: (_, result) {
        if (result.hasError) return Message(explain(result.error!));
        final pack = result.data;
        return pack == null ? const Center(child: CircularProgressIndicator()) : study(pack);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final passage = widget.source.find(widget.ref).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text('Q ${widget.ref} · ${widget.source.info.shownTitle}'),
        actions: [
          if (passage != null)
            IconButton(
              tooltip: tr('Across languages'),
              icon: const Icon(Icons.translate),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _AcrossLanguages(
                    shelf,
                    widget.source,
                    passage,
                    initialRanking: _Ranking.related,
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: tr('Reception workbench'),
            icon: const Icon(Icons.hub_outlined),
            onPressed: () => unawaited(
              pushDeferredPage<void>(
                context,
                load: reception_workbench_page.loadLibrary,
                builder: (_) => reception_workbench_page.ReceptionWorkbenchPage(
                  initialQuranRef: widget.ref.replaceAll('.', ':'),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: tr('Compare tafsīr'),
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => _TafsirPage([widget.ref], widget.source)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final (mode, label) in [
                        (_StudyIndex.roots, tr('Quran roots')),
                        (_StudyIndex.themes, tr('Themes')),
                        (_StudyIndex.parallels, tr('Parallel ayahs')),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: section == mode,
                          showCheckmark: false,
                          onSelected: (_) {
                            if (mode == section) return;
                            FocusScope.of(context).unfocus();
                            setState(() {
                              section = mode;
                              filter = '';
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(child: section == _StudyIndex.themes ? _themes() : _arabic(shelf)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
