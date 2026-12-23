part of '../details.dart';

/// Looks for places that share words with a passage, when asked.
class _Similar extends StatefulWidget {
  const _Similar(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_Similar> createState() => _SimilarState();
}

class _SimilarState extends State<_Similar> {
  Future<List<SimilarPlace>>? _found;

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
                onPressed: () => setState(() {
                  _found = similarPlaces(
                    ShelfScope.of(context),
                    widget.pack,
                    from: widget.pack.start(widget.passage),
                    to: widget.pack.end(widget.passage),
                  );
                }),
                child: const Text('Find similar passages'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MeaningPage(pack: widget.pack, passage: widget.passage),
                  ),
                ),
                child: const Text('Search by meaning'),
              ),
            ],
          ),
        ),
      );
    }
    return FutureBuilder(
      future: _found,
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Similar passages'),
          if (state.hasError)
            Text(explain(state.error!))
          else if (!state.hasData)
            const LinearProgressIndicator()
          else if (state.data!.isEmpty)
            const Text('No other place in your texts of this language shares its uncommon words.')
          else
            for (final p in state.data!.take(30)) _SimilarTile(p),
        ],
      ),
    );
  }
}

class _SimilarTile extends StatelessWidget {
  const _SimilarTile(this.place);

  final SimilarPlace place;

  @override
  Widget build(BuildContext context) {
    final pack = place.pack, found = place.parallel, info = pack.info;
    final theme = Theme.of(context).textTheme;
    final ref = pack.refs[pack.passageOf(found.otherStart)];
    return InkWell(
      onTap: () => openReader(context, info.id, ref: ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${displayRef(ref, info.references)} · ${info.title}', style: theme.bodySmall),
            PassageText(
              pack: pack,
              from: pack.writtenWord(found.otherStart).$1,
              to: pack.writtenWord(found.otherEnd - 1).$2,
              lead: '',
              style: readingStyle(context, info.language, ShelfScope.of(context).textSize * 0.95),
              marked: [for (final t in found.otherShared) (start: t, end: t + 1)],
            ),
          ],
        ),
      ),
    );
  }
}
