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
      appBar: AppBar(title: Text('Possible parallels · ${widget.source.refs[widget.passage]}')),
      body: Column(
        children: [
          if (running) const LinearProgressIndicator(),
          ListTile(
            title: Text('$scanned passages · $skipped editions skipped'),
            subtitle: Text(
              running
                  ? current
                  : 'Up to 60 suggestions. Shared wording or ideas may be coincidental.',
            ),
            trailing: running
                ? TextButton(
                    onPressed: () => setState(() => running = false),
                    child: Text(tr('Stop')),
                  )
                : null,
          ),
          if (!running && hits.isEmpty) const Text('No matches in the passages scanned.'),
          Expanded(
            child: ListView.builder(
              itemCount: hits.length,
              itemBuilder: (_, i) {
                final hit = hits[i];
                final kind = switch (hit.kind) {
                  EchoKind.wording => 'Shared wording',
                  EchoKind.paraphrase => 'Possible paraphrase',
                  EchoKind.theme => 'Shared concepts',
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
