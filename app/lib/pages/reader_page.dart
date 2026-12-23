import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/details.dart';
import '../parts/goto.dart';
import '../parts/passage_text.dart';
import '../theme.dart';
import 'search_page.dart';

/// Opens a text at [ref], or where the reader left it. [query] marks its
/// matches in the text.
Future<void> openReader(BuildContext context, String id, {String? ref, Query? query}) async {
  final shelf = context.getInheritedWidgetOfExactType<ShelfScope>()!.notifier!;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReaderPage(id: id, ref: ref, query: query),
    ),
  );
  // The library shows the place that was reached.
  await shelf.saveSettings();
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.id, this.ref, this.query});

  final String id;
  final String? ref;
  final Query? query;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late final Shelf _shelf = ShelfScope.of(context);
  late final Future<Pack> _pack = _shelf.open(widget.id);

  @override
  Widget build(BuildContext context) => FutureBuilder<Pack>(
    future: _pack,
    builder: (context, s) => s.hasData
        ? _Reader(pack: s.data!, ref: widget.ref, query: widget.query)
        : Scaffold(
            appBar: AppBar(),
            body: s.hasError
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Message(explain(s.error!), icon: Icons.error_outline),
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
  );
}

class _Reader extends StatefulWidget {
  const _Reader({required this.pack, this.ref, this.query});

  final Pack pack;
  final String? ref;
  final Query? query;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  Pack get _pack => widget.pack;
  PackInfo get _info => _pack.info;

  final _scroll = ScrollController();
  final _anchorKey = GlobalKey();
  final _listKey = GlobalKey();

  /// Rows on screen, to find out which passage is at the top.
  final _rows = <int, BuildContext>{};

  /// The list grows in both directions from this passage. Jumping means
  /// choosing another anchor, so no heights have to be known.
  int _anchor = 0;
  late final _current = ValueNotifier<int>(0);
  Detail? _detail;
  Pack? _beside;
  late Map<int, List<Span>> _marked;
  Shelf? _shelf;

  @override
  void initState() {
    super.initState();
    _marked = {for (final h in widget.query?.run(_pack) ?? const <Hit>[]) h.passage: h.spans};
    _scroll.addListener(_trackSoon);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shelf != null) return;
    final shelf = _shelf = ShelfScope.of(context);
    final ref = widget.ref ?? shelf.places[_info.id];
    _anchor = ref == null ? 0 : _pack.find(ref).firstOrNull ?? 0;
    _current.value = _anchor;
    if (shelf.beside[_info.id] case final id?) _showBeside(id, save: false);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _current.dispose();
    super.dispose();
  }

  bool _tracking = false;

  /// While scrolling is announced, rows still stand where they were.
  void _trackSoon() {
    if (_tracking) return;
    _tracking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tracking = false;
      if (mounted) _track();
    });
  }

  void _track() {
    final list = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (list == null) return;
    int? top;
    for (final MapEntry(key: passage, value: row) in _rows.entries) {
      final box = row.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final bottom = box.localToGlobal(Offset(0, box.size.height), ancestor: list).dy;
      if (bottom > 24 && (top == null || passage < top)) top = passage;
    }
    if (top != null) _current.value = top;
  }

  void _jump(int passage) {
    setState(() => _anchor = passage);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _current.value = passage;
    _savePlace();
  }

  void _savePlace() {
    _shelf!.places[_info.id] = _pack.refs[_current.value];
    _shelf!.saveSettings(quiet: true);
  }

  Future<void> _showBeside(String? id, {bool save = true}) async {
    final shelf = _shelf!;
    if (save) {
      id == null ? shelf.beside.remove(_info.id) : shelf.beside[_info.id] = id;
      await shelf.saveSettings(quiet: true);
    }
    final pack = id == null || !shelf.has(id) ? null : await shelf.open(id);
    if (!mounted) return;
    // Compare books, or the main parts of other texts.
    final parts = {for (final s in _pack.outline) s.name};
    if (pack != null && !pack.outline.any((s) => parts.contains(s.name))) {
      shelf.beside.remove(_info.id);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${pack.info.title} contains none of these passages')));
      return;
    }
    // Rows change height, so hold on to the passage being read.
    setState(() {
      _anchor = _current.value;
      _beside = pack;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  bool get _wide => MediaQuery.sizeOf(context).width >= 1000;

  void _show(Detail detail) {
    setState(() => _detail = detail);
    if (_wide) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.45,
        minChildSize: 0.25,
        maxChildSize: 0.92,
        builder: (_, controller) =>
            DetailView(detail: detail, controller: controller, onSearch: _search),
      ),
    ).then((_) {
      if (mounted) setState(() => _detail = null);
    });
  }

  void _search([String? query]) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SearchPage(pack: _pack, query: query),
    ),
  );

  Future<void> _goTo() async {
    final passage = await showGoTo(context, _pack, _current.value);
    if (passage != null && mounted) _jump(passage);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final others = [
      for (final p in shelf.packs)
        if (p.id != _info.id && p.references == _info.references) p,
    ];
    final list = NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _track();
          _savePlace();
        });
        return false;
      },
      child: SelectionArea(
        child: CustomScrollView(
          key: _listKey,
          controller: _scroll,
          center: _anchorKey,
          slivers: [
            SliverList.builder(itemCount: _anchor, itemBuilder: (_, i) => _row(_anchor - 1 - i)),
            SliverList.builder(
              key: _anchorKey,
              itemCount: _pack.passageCount - _anchor,
              itemBuilder: (_, i) => _row(_anchor + i),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: ValueListenableBuilder<int>(
          valueListenable: _current,
          builder: (context, passage, _) => TextButton.icon(
            onPressed: _goTo,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.expand_more),
            label: Text(
              displayRef(_pack.refs[passage], _info.references),
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        titleSpacing: 0,
        actions: [
          if (others.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Show another text beside this one',
              icon: const Icon(Icons.vertical_split_outlined),
              onSelected: (id) => _showBeside(id.isEmpty ? null : id),
              itemBuilder: (_) => [
                // Flutter's CheckedPopupMenuItem cannot be activated by screen
                // readers on the web.
                for (final (id, title) in [
                  ('', 'Only this text'),
                  for (final p in others) (p.id, p.title),
                ])
                  PopupMenuItem(
                    value: id,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: id == (_beside?.info.id ?? '')
                              ? const Icon(Icons.check, size: 20, semanticLabel: 'Chosen')
                              : null,
                        ),
                        Expanded(child: Text(title)),
                      ],
                    ),
                  ),
              ],
            ),
          IconButton(
            tooltip: 'Search in ${_info.title}',
            icon: const Icon(Icons.search),
            onPressed: _search,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _wide
          ? Row(
              children: [
                Expanded(child: list),
                const VerticalDivider(),
                SizedBox(
                  width: 400,
                  child: _detail == null
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Message(
                              'Select a word to see its form, meaning and dictionary articles. '
                              'Select a verse number for notes, variants and other editions.',
                              icon: Icons.touch_app_outlined,
                            ),
                          ),
                        )
                      : DetailView(
                          key: ValueKey((_detail!.passage, _detail!.token)),
                          detail: _detail!,
                          onSearch: _search,
                          onWord: (token) => _show(Detail.word(_pack, token)),
                        ),
                ),
              ],
            )
          : list,
    );
  }

  Widget _row(int passage) => _Row(
    key: ValueKey(passage),
    rows: _rows,
    pack: _pack,
    passage: passage,
    beside: _beside,
    marked: _marked[passage] ?? const [],
    selected: _detail?.word,
    active: _detail?.passage == passage && _detail?.word == null,
    onWord: (pack, token) => _show(Detail.word(pack, token)),
    onPassage: () => _show(Detail.passage(_pack, passage)),
  );
}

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

  Widget _text(BuildContext context, Pack pack, int passage, {bool main = false}) {
    final size = ShelfScope.of(context).textSize;
    final (:from, :to) = (from: pack.start(passage), to: pack.end(passage));
    final heading = pack
        .annotationsOf(passage)
        .any((a) => a.type == 'head' && a.end == to && a.end > a.start);
    final style = readingStyle(context, pack.info.language, main ? size : size * 0.92);
    final selected = widget.selected;
    return PassageText(
      pack: pack,
      from: from,
      to: to,
      lead: pack.lead(passage),
      style: heading ? style.copyWith(fontSize: style.fontSize! * 1.2) : style,
      marked: main ? widget.marked : const [],
      selected: selected != null && identical(selected.$1, pack)
          ? (selected.$2, selected.$3)
          : null,
      onWord: (token) => widget.onWord(pack, token),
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
    final other = beside?.find(ref) ?? const <int>[];
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;

    // The number stands on the first line, however high the script makes it.
    final style = readingStyle(context, pack.info.language, ShelfScope.of(context).textSize);
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;

    final narrow = MediaQuery.sizeOf(context).width < 600;
    final gutter = narrow ? 46.0 : 60.0;

    final number = Semantics(
      // Its own stop for screen readers, apart from the verse.
      container: true,
      button: true,
      label: 'Details of ${displayRef(ref, pack.info.references)}',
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
          child: Text(
            '${ref.split('.').last.replaceFirst(RegExp(r'^head\d*$'), '¶')}${marks ? ' †' : ''}',
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.tertiary),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final columns = beside != null && box.maxWidth >= 640;
        final main = _text(context, pack, widget.passage, main: true);
        final second = [for (final p in other) _text(context, beside!, p)];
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
                          displayRef(parent, pack.info.references),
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
