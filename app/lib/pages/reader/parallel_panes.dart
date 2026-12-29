part of '../reader_page.dart';

/// Two independent, lazily built lists. Synchronization follows the last
/// pane the reader scrolled, on scroll end, without feeding programmatic
/// navigation back into the other pane.
class ParallelPanesPage extends StatefulWidget {
  const ParallelPanesPage({
    super.key,
    required this.source,
    required this.target,
    required this.sourcePassage,
    required this.targetPassage,
    this.refinement,
  });

  final Pack source, target;
  final int sourcePassage, targetPassage;
  final ParallelRefinement? refinement;

  @override
  State<ParallelPanesPage> createState() => _ParallelPanesPageState();
}

class _ParallelPanesPageState extends State<ParallelPanesPage> {
  late final _packs = [widget.source, widget.target];
  late final _indices = [
    ParallelIndex(widget.source, widget.target),
    ParallelIndex(widget.target, widget.source),
  ];
  late final _positions = [widget.sourcePassage, widget.targetPassage];
  late final _anchors = [..._positions];
  final _jumps = [0, 0];
  bool _locked = false;
  String? _notice;

  void _follow(int side, int passage) {
    final pack = _packs[side], target = _packs[1 - side];
    if (pack.end(passage) <= pack.start(passage)) return;
    final token = (pack.start(passage) + pack.end(passage)) ~/ 2;
    final refined = widget.refinement?.preview(target, token, reverse: side == 1);
    final suggestions = refined == null ? _indices[side].atToken(token) : null;
    final hit =
        refined ??
        (const {
              'reference',
              'chapter',
              'address',
              'sentence',
              'source-ref',
              'recension-ref',
              'lexical-ref',
              'review-candidate',
            }.contains(suggestions?.method)
            ? suggestions?.choices.firstOrNull
            : null);
    if (hit == null) {
      _notice = tr(
        isSourceRecensionPair(pack.info, target.info)
            ? 'No source-paired line in this recension.'
            : 'No supported counterpart at this position.',
      );
      return;
    }
    _notice = refined != null
        ? tr('Synchronized by proposed sentence match.')
        : switch (suggestions?.method) {
            'source-ref' => tr('Same source reference. The wording may differ.'),
            'recension-ref' => tr('Source-paired lines from different recensions.'),
            'lexical-ref' => tr(
              'Same reference and similar Hebrew wording. Please check the passage.',
            ),
            'review-candidate' => tr('Possible parallel passage from a limited review.'),
            _ => tr('Synchronized by editorial position.'),
          };
    if (_positions[1 - side] != hit.passage) {
      _positions[1 - side] = _anchors[1 - side] = hit.passage;
      _jumps[1 - side]++;
    }
  }

  void _settled(int side, int passage) {
    if (!mounted) return;
    setState(() {
      _positions[side] = passage;
      if (_locked) _follow(side, passage);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr('Independent parallel panes')),
      actions: [
        IconButton(
          tooltip: tr('Bilingual concordance'),
          icon: const Icon(Icons.search),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  _BilingualConcordancePage(source: widget.source, target: widget.target),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          SwitchListTile(
            title: Text(tr('Synchronize after scrolling')),
            subtitle: Text(_notice ?? tr('Each pane can scroll independently.')),
            value: _locked,
            onChanged: (value) => setState(() {
              _locked = value;
              _notice = null;
              if (value) _follow(0, _positions[0]);
            }),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final panes = [
                  for (var i = 0; i < 2; i++)
                    Expanded(
                      child: _ParallelPane(
                        key: ValueKey(i),
                        pack: _packs[i],
                        anchor: _anchors[i],
                        passage: _positions[i],
                        jump: _jumps[i],
                        onSettled: (passage) => _settled(i, passage),
                        onJump: (passage) => setState(() {
                          _positions[i] = _anchors[i] = passage;
                          _jumps[i]++;
                          if (_locked) _follow(i, passage);
                        }),
                        witness: _packs[1 - i],
                      ),
                    ),
                ];
                return constraints.maxWidth >= 700
                    ? Row(children: [panes.first, const VerticalDivider(width: 1), panes.last])
                    : Column(children: [panes.first, const Divider(height: 1), panes.last]);
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _ParallelPane extends StatefulWidget {
  const _ParallelPane({
    super.key,
    required this.pack,
    required this.anchor,
    required this.passage,
    required this.jump,
    required this.onSettled,
    required this.onJump,
    required this.witness,
  });

  final Pack pack, witness;
  final int anchor, passage, jump;
  final ValueChanged<int> onSettled, onJump;

  @override
  State<_ParallelPane> createState() => _ParallelPaneState();
}

class _ParallelPaneState extends State<_ParallelPane> {
  final _scroll = ScrollController();
  final _center = GlobalKey(), _viewport = GlobalKey();
  final _rows = <int, GlobalKey>{};
  bool _user = false;

  @override
  void didUpdateWidget(covariant _ParallelPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jump == widget.jump) return;
    _user = false;
    _rows.clear();
    final serial = widget.jump;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.jump == serial && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _report() {
    final viewport = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.attached || !viewport.hasSize) return;
    int? first;
    for (final entry in _rows.entries) {
      final row = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (row == null || !row.attached || !row.hasSize) continue;
      final top = row.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final bottom = top + row.size.height;
      if (bottom > 4 && top < viewport.size.height && (first == null || entry.key < first)) {
        first = entry.key;
      }
    }
    _rows.removeWhere((_, key) => key.currentContext == null);
    if (first != null) widget.onSettled(first);
  }

  Widget _row(int p) => Padding(
    key: _rows.putIfAbsent(p, () => GlobalKey()),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.pack.refs[p], style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        Text(
          widget.pack.passageText(p),
          textDirection: widget.pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListTile(
        dense: true,
        title: Text(widget.pack.info.shownTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(widget.pack.refs[widget.passage]),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              onSelected: (choice) => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => choice == 'citations'
                      ? CitationsPage(pack: widget.pack, onJump: widget.onJump)
                      : CollationPage(
                          pack: widget.pack,
                          initialWitnessId: widget.witness.info.id,
                          onJump: widget.onJump,
                        ),
                ),
              ),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'citations', child: Text(tr('Citations'))),
                if (widget.pack.info.language == widget.witness.info.language)
                  PopupMenuItem(value: 'variants', child: Text(tr('Collate with witness'))),
              ],
            ),
            IconButton(
              tooltip: tr('Open passage in reader'),
              icon: const Icon(Icons.open_in_new),
              onPressed: () => unawaited(
                openReader(context, widget.pack.info.id, ref: widget.pack.refs[widget.passage]),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: NotificationListener<ScrollNotification>(
          onNotification: (event) {
            if (event.depth != 0) return false;
            if (event is ScrollStartNotification && event.dragDetails != null ||
                event is UserScrollNotification && event.direction != ScrollDirection.idle) {
              _user = true;
            }
            if (event is ScrollEndNotification && _user) {
              _user = false;
              final serial = widget.jump;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && widget.jump == serial) _report();
              });
            }
            return false;
          },
          child: SelectionArea(
            child: CustomScrollView(
              key: _viewport,
              controller: _scroll,
              center: _center,
              slivers: [
                SliverList.builder(
                  itemCount: widget.anchor,
                  itemBuilder: (_, i) => _row(widget.anchor - 1 - i),
                ),
                SliverList.builder(
                  key: _center,
                  itemCount: widget.pack.passageCount - widget.anchor,
                  itemBuilder: (_, i) => _row(widget.anchor + i),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _BilingualConcordancePage extends StatefulWidget {
  const _BilingualConcordancePage({required this.source, required this.target});
  final Pack source, target;

  @override
  State<_BilingualConcordancePage> createState() => _BilingualConcordancePageState();
}

class _BilingualConcordancePageState extends State<_BilingualConcordancePage> {
  final _query = TextEditingController();
  bool _reverse = false, _doubtful = false;
  List<BilingualRendering>? _results;

  Pack get _source => _reverse ? widget.target : widget.source;
  Pack get _target => _reverse ? widget.source : widget.target;

  void _search() => setState(() {
    _results = bilingualConcordance([(_source, _target)], _query.text, includeDoubtful: _doubtful);
  });

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr('Bilingual concordance')),
      actions: [
        IconButton(
          tooltip: tr('Search stored word links across installed editions.'),
          icon: const Icon(Icons.library_books_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LibraryConcordancePage(
                sourceLanguage: _source.info.language,
                targetLanguage: _target.info.language,
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          ListTile(
            title: Text(_source.info.shownTitle),
            subtitle: Text(_target.info.shownTitle),
            trailing: IconButton(
              tooltip: tr('Reverse lookup direction'),
              icon: const Icon(Icons.swap_horiz),
              onPressed: () => setState(() {
                _reverse = !_reverse;
                _results = null;
                _query.clear();
              }),
            ),
          ),
          if (!hasLinks(_source, _target))
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(tr('No stored word links for these editions.')),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _query,
                decoration: InputDecoration(
                  labelText: tr('Search form or lemma'),
                  suffixIcon: IconButton(
                    tooltip: tr('Search'),
                    icon: const Icon(Icons.search),
                    onPressed: _search,
                  ),
                ),
                onSubmitted: (_) => _search(),
              ),
            ),
            SwitchListTile(
              title: Text(tr('Include doubtful links')),
              subtitle: Text(tr('Link confidence is not human verification.')),
              value: _doubtful,
              onChanged: (value) {
                _doubtful = value;
                _search();
              },
            ),
            if (_results case final results?)
              Expanded(
                child: results.isEmpty
                    ? Center(child: Text(tr('No linked renderings found.')))
                    : ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (_, i) {
                          final row = results[i];
                          return ExpansionTile(
                            title: Text('${row.lemma} → ${row.rendering}'),
                            subtitle: Text(
                              tr('Sure: {0}; doubtful: {1}', [row.sure, row.doubtful]),
                            ),
                            children: [
                              for (final example in row.examples)
                                ListTile(
                                  title: Text('${example.sourceForm} → ${example.targetForm}'),
                                  subtitle: Text('${example.sourceRef} / ${example.targetRef}'),
                                  leading: IconButton(
                                    tooltip: tr('Open source occurrence'),
                                    icon: const Icon(Icons.arrow_back),
                                    onPressed: () => unawaited(
                                      openReader(
                                        context,
                                        example.sourceId,
                                        ref: example.sourceRef,
                                        word: example.sourceAnchor,
                                      ),
                                    ),
                                  ),
                                  trailing: IconButton(
                                    tooltip: tr('Open target occurrence'),
                                    icon: const Icon(Icons.arrow_forward),
                                    onPressed: () => unawaited(
                                      openReader(
                                        context,
                                        example.targetId,
                                        ref: example.targetRef,
                                        word: example.targetAnchor,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ),
          ],
        ],
      ),
    ),
  );
}
