part of '../reader_page.dart';

/// Explicitly started: never run a full shelf scan while scrolling.
class _EchoSearch extends StatefulWidget {
  const _EchoSearch(this.shelf, this.source, this.passage);
  final Shelf shelf;
  final Pack source;
  final int passage;
  @override
  State<_EchoSearch> createState() => _EchoSearchState();
}

class _EchoSearchState extends State<_EchoSearch> {
  final hits = <PassageEcho>[];
  int scanned = 0, skipped = 0;
  bool running = true;
  String current = '';

  @override
  void initState() {
    super.initState();
    unawaited(_scan());
  }

  Future<void> _scan() async {
    if (!terminologyLoaded) await ensureTerminologyLoaded();
    if (!mounted || !running) return;
    final query = PassageEchoQuery(widget.source, widget.passage);
    final timer = Stopwatch()..start();
    for (final info in widget.shelf.packs.toList()) {
      if (!mounted || !running) return;
      if (Shelf.isMachine(info.id) || info.references == 'forms') continue;
      current = info.shownTitle;
      try {
        final pack = info.id == widget.source.info.id
            ? widget.source
            : await widget.shelf.openTransient(info.id);
        for (var p = 0; p < pack.passageCount; p++) {
          if (!mounted || !running) return;
          final hit = query.match(pack, p);
          scanned++;
          if (hit != null) {
            hits.add(hit);
            hits.sort((a, b) {
              final kind = a.kind.index.compareTo(b.kind.index);
              if (kind != 0) return kind;
              final score = b.strength.compareTo(a.strength);
              if (score != 0) return score;
              final edition = a.edition.compareTo(b.edition);
              return edition == 0 ? a.ref.compareTo(b.ref) : edition;
            });
            if (hits.length > 60) hits.removeLast();
          }
          if (timer.elapsedMilliseconds >= 12) {
            setState(() {});
            await Future<void>.delayed(const Duration(milliseconds: 4));
            timer.reset();
          }
        }
      } catch (_) {
        skipped++;
      }
    }
    if (mounted) setState(() => running = false);
  }

  @override
  Widget build(BuildContext context) {
    final labels = {for (final p in widget.shelf.packs) p.id: p.shownTitle};
    return Scaffold(
      appBar: AppBar(
        title: Text('${tr('Possible parallels')} · ${widget.source.refs[widget.passage]}'),
      ),
      body: Column(
        children: [
          if (running) const LinearProgressIndicator(),
          ListTile(
            title: Text(tr('{0} passages · {1} editions skipped', [scanned, skipped])),
            subtitle: Text(
              running
                  ? current
                  : tr('Up to 60 suggestions. Shared wording or ideas may be coincidental.'),
            ),
            trailing: running
                ? TextButton(
                    onPressed: () => setState(() => running = false),
                    child: Text(tr('Stop')),
                  )
                : null,
          ),
          if (!running && hits.isEmpty) Text(tr('No matches in the passages scanned.')),
          Expanded(
            child: ListView.builder(
              itemCount: hits.length,
              itemBuilder: (_, i) {
                final hit = hits[i];
                final kind = switch (hit.kind) {
                  EchoKind.wording => tr('Shared wording'),
                  EchoKind.paraphrase => tr('Possible paraphrase'),
                  EchoKind.theme => tr('Shared concepts'),
                };
                return ListTile(
                  title: Text('$kind · ${labels[hit.edition] ?? hit.edition} · ${hit.ref}'),
                  subtitle: Text('${hit.evidence}\n${hit.preview}'),
                  onTap: () {
                    setState(() => running = false);
                    unawaited(openReader(context, hit.edition, ref: hit.ref));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A separate ranked list so approximate neighbours cannot displace
/// wording matches. Only reads vectors already stored on this device.
class _AcrossLanguages extends StatefulWidget {
  const _AcrossLanguages(
    this.shelf,
    this.source,
    this.passage, {
    this.initialRanking = _Ranking.context,
  });
  final Shelf shelf;
  final Pack source;
  final int passage;
  final _Ranking initialRanking;
  @override
  State<_AcrossLanguages> createState() => _AcrossLanguagesState();
}

typedef _LanguageMatch = ({
  String id,
  String title,
  String ref,
  String preview,
  String model,
  int rank,
});

enum _Ranking { context, similarity, related }

class _AcrossLanguagesState extends State<_AcrossLanguages> {
  final byContext = <_LanguageMatch>[];
  final bySimilarity = <_LanguageMatch>[];
  final related = <_LanguageMatch>[];
  final counterparts = <String, String>{};
  late var ranking = widget.initialRanking;
  List<_LanguageMatch> get hits => switch (ranking) {
    _Ranking.context => byContext,
    _Ranking.similarity => bySimilarity,
    _Ranking.related => related,
  };
  bool running = true;
  int skipped = 0;
  String status = tr('Checking local meaning indexes…');

  @override
  void initState() {
    super.initState();
    unawaited(_search());
  }

  Future<bool> _valid(MeaningIndex index) async =>
      index.complete &&
      index.done > 0 &&
      (index.stated == null || index.stated == await index.digest());

  Future<void> _search() async {
    final shelf = widget.shelf;
    final source = widget.source;
    final sources = <MeaningIndex>[];
    for (final m in meaningModels.where((m) => m.languages.isEmpty)) {
      if (!mounted || !running) return;
      try {
        final bytes = await shelf.readDirections(source.info.id, m.id);
        if (bytes == null) continue;
        final index = MeaningIndex.read(source, m.id, bytes);
        if (await _valid(index) &&
            index.direction(source.start(widget.passage), source.end(widget.passage)) != null) {
          sources.add(index);
        }
      } catch (_) {
        skipped++;
      }
    }
    if (!mounted || !running) return;
    if (sources.isEmpty) {
      setState(() {
        running = false;
        status = tr(
          'No usable vector for this passage. Prepare this text for multilingual meaning search.',
        );
      });
      return;
    }
    for (final info in shelf.packs.toList()) {
      if (!mounted || !running) return;
      if (info.id == source.info.id ||
          info.language == source.info.language ||
          Shelf.isMachine(info.id) ||
          const {'forms', 'lexicon'}.contains(info.references)) {
        continue;
      }
      setState(() => status = info.shownTitle);
      for (final query in sources) {
        if (!mounted || !running) return;
        try {
          final bytes = await shelf.readDirections(info.id, query.model);
          if (bytes == null) continue;
          final target = await shelf.openTransient(info.id);
          final index = MeaningIndex.read(target, query.model, bytes);
          if (!await _valid(index)) {
            skipped++;
            continue;
          }
          if (!mounted || !running) return;
          final rankings = query.crossLanguageRankings(widget.passage, index);
          if (rankings.semantic.isEmpty) continue;
          if (rankings.counterpart case final p?) counterparts[info.id] = target.refs[p];
          for (final (matches, list) in [
            (rankings.related, related),
            (rankings.contextual, byContext),
            (rankings.semantic, bySimilarity),
          ]) {
            for (final (i, h) in matches.indexed) {
              list.add((
                id: info.id,
                title: info.shownTitle,
                ref: target.refs[h.passage],
                preview: String.fromCharCodes(target.text(h.start, h.end).runes.take(240)),
                model: query.model,
                rank: i + 1,
              ));
            }
          }
          setState(() {});
          break;
        } catch (_) {
          skipped++;
        }
      }
    }
    if (mounted && running) {
      setState(() {
        running = false;
        status = byContext.isEmpty
            ? tr('No matches. Prepare another language with the same multilingual model.')
            : tr('Search complete');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('${tr('Across languages')} · ${widget.source.refs[widget.passage]}'),
    ),
    body: Column(
      children: [
        if (running) const LinearProgressIndicator(),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(tr('Context and wording')),
              selected: ranking == _Ranking.context,
              onSelected: (_) => setState(() => ranking = _Ranking.context),
            ),
            ChoiceChip(
              label: Text(tr('Related passages')),
              selected: ranking == _Ranking.related,
              onSelected: (_) => setState(() => ranking = _Ranking.related),
            ),
            ChoiceChip(
              label: Text(tr('Similarity only')),
              selected: ranking == _Ranking.similarity,
              onSelected: (_) => setState(() => ranking = _Ranking.similarity),
            ),
          ],
        ),
        ListTile(
          title: Text(status),
          subtitle: Text(
            ranking == _Ranking.related
                ? tr('Each suggestion excludes the likely counterpart. Skipped indexes: {0}', [
                    skipped,
                  ])
                : tr(
                    'Up to five nearest passages per edition. Similarity alone does not establish a quotation. Skipped indexes: {0}',
                    [skipped],
                  ),
          ),
          trailing: running
              ? TextButton(
                  onPressed: () => setState(() {
                    running = false;
                    status = tr('Stopped');
                  }),
                  child: Text(tr('Stop')),
                )
              : null,
        ),
        if (!running && ranking == _Ranking.related && related.isEmpty && byContext.isNotEmpty)
          Text(tr('No additional passages found. Try Context and wording.')),
        Expanded(
          child: ListView.builder(
            itemCount: hits.length,
            itemBuilder: (_, i) {
              final h = hits[i];
              final basis = ranking == _Ranking.related && counterparts[h.id] != null
                  ? ' · ${tr('via {0}', [counterparts[h.id]!])}'
                  : '';
              return ListTile(
                title: Text('${h.title} · ${h.ref}'),
                subtitle: Text('#${h.rank} · ${h.model}$basis\n${h.preview}'),
                onTap: () => unawaited(openReader(context, h.id, ref: h.ref)),
              );
            },
          ),
        ),
      ],
    ),
  );
}
