part of '../details.dart';

/// Looks for places that share words with a passage, when asked.
class _Similar extends StatefulWidget {
  const _Similar(this.pack, this.passage, this.last);

  final Pack pack;
  final int passage, last;

  @override
  State<_Similar> createState() => _SimilarState();
}

class _SimilarState extends State<_Similar> {
  Future<List<SimilarPlace>>? _found;

  ParallelMode _mode = ParallelMode.auto;

  @override
  void didUpdateWidget(_Similar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack) ||
        oldWidget.passage != widget.passage ||
        oldWidget.last != widget.last) {
      _found = null;
    }
  }

  void _search(ParallelMode mode) {
    final shelf = ShelfScope.of(context);
    setState(() {
      _mode = mode;
      _found = similarPlaces(
        shelf,
        widget.pack,
        from: widget.pack.start(widget.passage),
        to: widget.pack.end(widget.last),
        mode: mode,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_found == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _search(_mode),
                child: Text(tr('Find similar passages')),
              ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MeaningPage(
                      pack: widget.pack,
                      passage: widget.passage,
                      endPassage: widget.last,
                    ),
                  ),
                ),
                child: Text(tr('Search by meaning')),
              ),
            ],
          ),
        ),
      );
    }
    return FutureBuilder(
      key: ValueKey(_mode),
      future: _found,
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(tr('Similar passages')),
          Wrap(
            spacing: 6,
            children: [
              for (final mode in ParallelMode.values)
                if (mode != ParallelMode.lemma || widget.pack.layerNames.contains('lemma~'))
                  ChoiceChip(
                    label: Text(_modeName(mode)),
                    selected: mode == _mode,
                    onSelected: state.hasData || state.hasError
                        ? (selected) {
                            if (selected) _search(mode);
                          }
                        : null,
                  ),
            ],
          ),
          if (state.hasError)
            Text(explain(state.error!))
          else if (!state.hasData)
            const LinearProgressIndicator()
          else if (state.data!.isEmpty)
            Text(tr('No other place in your texts of this language shares its uncommon words.'))
          else
            for (final p in state.data!.take(30))
              ParallelWords(
                source: widget.pack,
                place: p,
                mode: _mode,
                size: ShelfScope.of(context).textSize * 0.95,
              ),
        ],
      ),
    );
  }
}

String _modeName(ParallelMode mode) => switch (mode) {
  ParallelMode.auto => tr('Automatic matching'),
  ParallelMode.exact => tr('Exact tokens'),
  ParallelMode.spelling => tr('Normalised spelling'),
  ParallelMode.lemma => tr('Match lemmas'),
};

/// The heading opens the edition. Tapping either text inspects a pair.
class ParallelWords extends StatefulWidget {
  const ParallelWords({
    super.key,
    required this.source,
    required this.place,
    required this.mode,
    required this.size,
  });

  final Pack source;
  final SimilarPlace place;
  final ParallelMode mode;
  final double size;

  @override
  State<ParallelWords> createState() => _ParallelWordsState();
}

class _ParallelWordsState extends State<ParallelWords> {
  ParallelMatch? _selected;

  @override
  void didUpdateWidget(ParallelWords oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source ||
        widget.place != oldWidget.place ||
        widget.mode != oldWidget.mode) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source, other = widget.place.pack, p = widget.place.parallel;
    final matches = parallelMatches(source, other, p, mode: widget.mode);
    final theme = Theme.of(context).textTheme;
    final selected = _selected;
    final basis = switch (selected?.basis) {
      'lemma' => tr('Dictionary form'),
      'exact' => tr('Exact tokens'),
      'ending' => tr('Possible Latin inflection'),
      _ => tr('Normalised spelling'),
    };

    Widget excerpt(Pack pack, int start, int end, bool second) {
      final info = pack.info;
      final ref = pack.refs[pack.passageOf(start)], last = pack.refs[pack.passageOf(end - 1)];
      String show(String r) => shownRef(r, info.references);
      final range = ref == last ? show(ref) : '${show(ref)}–${show(last)}';
      int index(ParallelMatch m) => second ? m.otherToken : m.token;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextButton(
            onPressed: () => openReader(context, info.id, ref: ref),
            child: Text('$range · ${info.shownTitle}'),
          ),
          PassageText(
            pack: pack,
            from: pack.writtenWord(start).$1,
            to: pack.writtenWord(end - 1).$2,
            style: readingStyle(context, info.language, widget.size),
            marked: [for (final m in matches) (start: index(m), end: index(m) + 1)],
            selected: selected == null ? null : pack.writtenWord(index(selected)),
            onWord: (token) {
              final word = pack.writtenWord(token);
              bool inside(ParallelMatch m) => index(m) >= word.$1 && index(m) < word.$2;
              final direct = matches.where((m) => index(m) == token).firstOrNull;
              final hit = direct ?? matches.where(inside).firstOrNull;
              setState(() => _selected = hit == selected ? null : hit);
            },
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        excerpt(source, p.start, p.end, false),
        excerpt(other, p.otherStart, p.otherEnd, true),
        const SizedBox(height: 8),
        if (selected == null)
          Text(tr('Tap a highlighted word to see its match'), style: theme.bodySmall)
        else
          Text(
            '${source.layer('text')!.value(selected.token)} ↔ '
            '${other.layer('text')!.value(selected.otherToken)} · '
            '$basis · ${tr('Matching key')} ${selected.key}',
            style: theme.bodyMedium,
          ),
      ],
    );
  }
}
