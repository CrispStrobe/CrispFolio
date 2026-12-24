part of '../reader_page.dart';

/// One passage with its number, and the same passage of the text beside it.
class _Row extends StatefulWidget {
  const _Row({
    super.key,
    required this.rows,
    required this.pack,
    required this.passage,
    required this.beside,
    required this.marked,
    required this.selected,
    required this.counterparts,
    required this.active,
    required this.onWord,
    required this.onPassage,
  });

  final Map<int, BuildContext> rows;
  final Pack pack;
  final int passage;
  final Pack? beside;
  final List<Span> marked;
  final (Pack, int, int)? selected;
  final (Pack, Set<int>)? counterparts;
  final bool active;
  final void Function(Pack pack, int token) onWord;
  final VoidCallback onPassage;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  @override
  void initState() {
    super.initState();
    widget.rows[widget.passage] = context;
  }

  @override
  void dispose() {
    if (widget.rows[widget.passage] == context) widget.rows.remove(widget.passage);
    super.dispose();
  }

  static String? _parent(String ref) {
    final dot = ref.lastIndexOf('.');
    return dot < 0 ? null : ref.substring(0, dot);
  }

  Set<int> _counterparts(Pack pack) =>
      identical(widget.counterparts?.$1, pack) ? widget.counterparts!.$2 : const {};

  (int, int)? _selected(Pack pack) => switch (widget.selected) {
    (final p, final from, final to) when identical(p, pack) => (from, to),
    _ => null,
  };

  Widget _text(BuildContext context, Pack pack, int passage, {bool main = false}) {
    final shelf = ShelfScope.of(context);
    final size = shelf.textSize;
    if (main && shelf.interlinear.contains(pack.info.id)) {
      final beside = widget.beside;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InterlinearText(
          pack: pack,
          passage: passage,
          size: size,
          translation: beside != null && linked(pack, beside) ? beside : null,
          transliteration: shelf.showTransliteration,
          glosses: shelf.showGlosses,
          marked: widget.marked,
          selected: _selected(pack),
          counterparts: _counterparts(pack),
          onWord: (token) => widget.onWord(pack, token),
        ),
      );
    }
    final (:from, :to) = (from: pack.start(passage), to: pack.end(passage));
    final heading = pack
        .annotationsOf(passage)
        .any((a) => a.type == 'head' && a.end == to && a.end > a.start);
    final style = readingStyle(context, pack.info.language, main ? size : size * 0.92);
    return PassageText(
      pack: pack,
      from: from,
      to: to,
      lead: pack.lead(passage),
      style: heading ? style.copyWith(fontSize: style.fontSize! * 1.2) : style,
      marked: main ? widget.marked : const [],
      selected: _selected(pack),
      counterparts: _counterparts(pack),
      onWord: (token) => widget.onWord(pack, token),
    );
  }

  /// Why a machine translation may be wrong here.
  static Widget? _doubt(BuildContext context, Pack beside, int passage) {
    final why = beside.annotationsOf(passage).where((a) => a.type == Doubt.mark).firstOrNull;
    if (why == null) return null;
    final reasons = [for (final d in Doubt.parse(why.data['why'] ?? '')) trMessage(d.reason)]
        .join(', ');
    final theme = Theme.of(context);
    return Text(
      tr('Perhaps wrong: {0}', [reasons]),
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack, beside = widget.beside;
    final theme = Theme.of(context);
    final ref = pack.refs[widget.passage];
    final parent = _parent(ref);
    final startsSection =
        parent != null && (widget.passage == 0 || _parent(pack.refs[widget.passage - 1]) != parent);
    final notes = pack.annotationsOf(widget.passage);
    final titles = [
      for (final a in notes)
        if (a.type == 'head' && a.end == a.start) a.data['text'] ?? '',
    ];
    final marks = notes.any((a) => a.type != 'head' && a.type != 'milestone');
    final other = beside == null ? const <int>[] : alongside(pack, widget.passage, beside);
    final interlinear = ShelfScope.of(context).interlinear.contains(pack.info.id);
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;

    // The number stands on the first line, however high the script makes it.
    final style = readingStyle(context, pack.info.language, ShelfScope.of(context).textSize);
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;

    final narrow = MediaQuery.sizeOf(context).width < 600;
    final gutter = narrow ? 46.0 : 60.0;

    final marked = ShelfScope.of(context).markAt(pack.info.id, ref);
    final number = Semantics(
      // Its own stop for screen readers, apart from the verse.
      container: true,
      button: true,
      label: marked == null
          ? tr('Details of {0}', [shownRef(ref, pack.info.references)])
          : tr('Details of {0}, marked', [shownRef(ref, pack.info.references)]),
      excludeSemantics: true,
      onTap: widget.onPassage,
      child: InkWell(
        onTap: widget.onPassage,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: gutter - 8,
          constraints: BoxConstraints(minHeight: line),
          padding: EdgeInsets.only(top: math.max(0, (line - 23) / 2)),
          alignment: Alignment.topCenter,
          decoration: widget.active
              ? BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(6),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${ref.split('.').last.replaceFirst(RegExp(r'^head\d*$'), '¶')}${marks ? ' †' : ''}',
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.tertiary),
              ),
              if (marked != null)
                Icon(
                  marked.note.isEmpty ? Icons.bookmark : Icons.sticky_note_2_outlined,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final columns = beside != null && !interlinear && box.maxWidth >= 640;
        final main = _text(context, pack, widget.passage, main: true);
        final second = [
          for (final p in other) ...[_text(context, beside!, p), ?_doubt(context, beside, p)],
        ];
        final Widget body;
        if (columns) {
          body = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: main),
              const SizedBox(width: 32),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: second),
              ),
            ],
          );
        } else {
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              main,
              for (final s in second) Padding(padding: const EdgeInsets.only(top: 4), child: s),
            ],
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: columns ? 1200 : 720),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: narrow ? 4 : 20, vertical: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (startsSection)
                    Padding(
                      padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 8),
                      child: Semantics(
                        header: true,
                        child: Text(
                          shownRef(parent, pack.info.references),
                          textAlign: !columns && pack.info.rightToLeft ? TextAlign.right : null,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ),
                  for (final t in titles)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 10),
                      child: Text(
                        t,
                        textDirection: direction,
                        style: readingStyle(
                          context,
                          pack.info.language,
                          ShelfScope.of(context).textSize,
                        ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  Row(
                    textDirection: columns ? TextDirection.ltr : direction,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      number,
                      const SizedBox(width: 8),
                      Expanded(child: body),
                      SizedBox(width: narrow ? 10 : 0),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
