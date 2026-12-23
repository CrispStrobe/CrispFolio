import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/details.dart';
import '../parts/goto.dart';
import '../parts/interlinear_text.dart';
import '../parts/offers.dart';
import '../parts/passage_text.dart';
import '../parts/reader_bar.dart';
import '../theme.dart';
import 'search_page.dart';
import 'statistics_page.dart';
import 'translate_page.dart';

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
  late Future<Pack> _pack;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shelf holds another pack once something was added to the text.
    _pack = ShelfScope.of(context).open(widget.id);
  }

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

/// The entry of the menu that opens the page for translating.
const _machine = ' ';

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

  /// Something was added to the words of the text. Places stay the same.
  @override
  void didUpdateWidget(_Reader old) {
    super.didUpdateWidget(old);
    final detail = _detail;
    if (identical(old.pack, _pack) || detail == null) return;
    _detail = detail.token == null || !identical(detail.pack, old.pack)
        ? null
        : Detail.word(_pack, detail.token!);
  }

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
    if (Shelf.isMachine(_info.id)) _warn();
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

  /// Places left by a jump, for the way back and forward again.
  final _earlier = <int>[], _later = <int>[];

  void _jump(int passage) {
    if (passage == _current.value) return;
    _earlier.add(_current.value);
    _later.clear();
    _moveTo(passage);
  }

  void _return(List<int> from, List<int> to) {
    if (from.isEmpty) return;
    to.add(_current.value);
    _moveTo(from.removeLast());
  }

  void _moveTo(int passage) {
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
    if (pack != null && !dividedAlike(_pack, pack)) {
      shelf.beside.remove(_info.id);
      if (_info.references != 'bible') return _offerMatching(pack.info);
      shelf.notices.say('${pack.info.title} contains none of these passages');
      return;
    }
    if (pack != null && Shelf.isMachine(pack.info.id)) _warn();
    // Rows change height, so hold on to the passage being read.
    setState(() {
      _anchor = _current.value;
      _beside = pack;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Words of the other text that belong to the selected one.
  (Pack, Set<int>)? get _counterparts {
    final word = _detail?.word, beside = _beside;
    if (word == null || beside == null || !linked(_pack, beside)) return null;
    final (pack, from, to) = word;
    bool chosen(int token) => token >= from && token < to;
    if (identical(pack, _pack)) {
      final links = linksOf(_pack, _pack.passageOf(from), beside);
      return (
        beside,
        {
          for (final l in links)
            if (chosen(l.source)) l.word,
        },
      );
    }
    return (
      _pack,
      {
        for (final p in alongside(beside, beside.passageOf(from), _pack))
          for (final l in linksOf(_pack, p, beside))
            if (chosen(l.word)) l.source,
      },
    );
  }

  void _toggleInterlinear() {
    final shelf = _shelf!;
    if (!shelf.interlinear.remove(_info.id)) shelf.interlinear.add(_info.id);
    // Rows change height, so hold on to the passage being read.
    setState(() => _anchor = _current.value);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    shelf.saveSettings();
  }

  /// Two editions of one work can be divided in different ways.
  Future<void> _offerMatching(PackInfo other) async {
    final shelf = _shelf!, id = matchedId(_info.id, other.id);
    if (shelf.has(id)) return _showBeside(id);
    final match = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${other.title} is divided differently'),
        content: Text(
          'Its passages do not correspond to those of ${_info.title}. If one is a translation of the '
          'other, the app can match the sentences and link the words. This takes some minutes for a '
          'long text.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Match the sentences'),
          ),
        ],
      ),
    );
    if (match != true || !mounted) return;
    try {
      final made = await shelf.notices.during(
        'Matching ${other.title}. You can go on reading.',
        shelf.linkWords(_info.id, other.id),
        progress: () => shelf.linking[(_info.id, other.id)],
      );
      if (mounted) await _showBeside(made);
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _translate() async {
    final id = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        builder: (_) => TranslatePage(pack: _pack, passage: _current.value),
      ),
    );
    if (id != null && mounted) await _showBeside(id);
  }

  Future<void> _linkWords() async {
    final shelf = _shelf!, other = _beside!.info;
    try {
      await shelf.linkWords(_info.id, other.id);
      if (mounted && _beside?.info.id == other.id) await _showBeside(other.id, save: false);
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  /// Keeps readers from taking a machine translation for a printed one.
  void _warn() => WidgetsBinding.instance.addPostFrameCallback(
    (_) => _shelf!.notices.say(
      'Translated by a machine, not checked by anyone. Do not quote it.',
      kind: NoticeKind.warning,
    ),
  );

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
    final interlinear = shelf.interlinear.contains(_info.id);
    final beside = _beside;
    final counterparts = _counterparts;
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
            SliverList.builder(
              itemCount: _anchor,
              itemBuilder: (_, i) => _row(_anchor - 1 - i, counterparts),
            ),
            SliverList.builder(
              key: _anchorKey,
              itemCount: _pack.passageCount - _anchor,
              itemBuilder: (_, i) => _row(_anchor + i, counterparts),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
    final page = Column(
      children: [
        if (interlinear)
          _InterlinearBar(
            pack: _pack,
            beside: beside,
            progress: beside == null ? null : shelf.linking[(_info.id, beside.info.id)],
            onLink: _linkWords,
          ),
        Expanded(child: list),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_info.title, overflow: TextOverflow.ellipsis),
        titleSpacing: 0,
        actions: [
          IconButton(
            tooltip: 'Word by word',
            isSelected: interlinear,
            icon: const Icon(Icons.table_rows_outlined),
            selectedIcon: Icon(Icons.table_rows, color: Theme.of(context).colorScheme.primary),
            onPressed: _toggleInterlinear,
          ),
          PopupMenuButton<String>(
            tooltip: 'Show another text beside this one',
            icon: const Icon(Icons.vertical_split_outlined),
            onSelected: (id) => id == _machine ? _translate() : _showBeside(id.isEmpty ? null : id),
            itemBuilder: (_) => [
              // Flutter's CheckedPopupMenuItem cannot be activated by screen
              // readers on the web.
              for (final (id, title) in [
                ('', 'Only this text'),
                for (final p in others)
                  (p.id, Shelf.isMachine(p.id) ? '${p.title} (machine translation)' : p.title),
                (_machine, 'Translate by machine…'),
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
      bottomNavigationBar: ReaderBar(
        pack: _pack,
        current: _current,
        machine: Shelf.isMachine(_info.id) || beside != null && Shelf.isMachine(beside.info.id),
        onGoTo: _goTo,
        onJump: _jump,
        onBack: _earlier.isEmpty ? null : () => _return(_earlier, _later),
        onForward: _later.isEmpty ? null : () => _return(_later, _earlier),
        onWarn: _warn,
        onAids: _wide && _detail == null ? null : _showAids,
        onStatistics: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => StatisticsPage(pack: _pack))),
      ),
      body: _wide
          ? Row(
              children: [
                Expanded(child: page),
                const VerticalDivider(),
                SizedBox(
                  width: 400,
                  child: _detail == null
                      ? _aids()
                      : DetailView(
                          key: ValueKey((_detail!.passage, _detail!.token)),
                          detail: _detail!,
                          onSearch: _search,
                          onWord: (token) => _show(Detail.word(_pack, token)),
                        ),
                ),
              ],
            )
          : page,
    );
  }

  Widget _aids([ScrollController? controller]) => ListView(
    controller: controller,
    padding: const EdgeInsets.fromLTRB(20, 0, 16, 40),
    children: [
      if (_wide)
        const Message(
          'Select a word to see its form, meaning and dictionary articles. '
          'Select a verse number for notes, variants and other editions.',
          icon: Icons.touch_app_outlined,
        ),
      ReadingAids(_pack, onBeside: _showBeside, onTranslate: _translate),
    ],
  );

  /// Phones have no place for the aids beside the text.
  void _showAids() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      builder: (_, controller) => _aids(controller),
    ),
  );

  Widget _row(int passage, (Pack, Set<int>)? counterparts) => _Row(
    key: ValueKey(passage),
    rows: _rows,
    pack: _pack,
    passage: passage,
    beside: _beside,
    marked: _marked[passage] ?? const [],
    selected: _detail?.word,
    counterparts: counterparts,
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
    final reasons = [for (final d in Doubt.parse(why.data['why'] ?? '')) d.reason].join(', ');
    final theme = Theme.of(context);
    return Text(
      'Perhaps wrong: $reasons',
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

/// What stands below the words, and the way to link a translation to them.
class _InterlinearBar extends StatelessWidget {
  const _InterlinearBar({
    required this.pack,
    required this.beside,
    required this.progress,
    required this.onLink,
  });

  final Pack pack;
  final Pack? beside;

  /// Share of the linking that is done, while it runs.
  final double? progress;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final first = pack.start(0);
    final latin =
        pack.layerNames.contains('translit') ||
        (pack.tokenCount > 0 &&
            transliterate(pack.layer('text')!.value(first), pack.info.language) != null);
    final glosses = pack.layerNames.contains('gloss');
    final other = beside;
    final isLinked = other != null && linked(pack, other);
    final hint = switch (other) {
      null when !glosses =>
        'This text has no glosses. Choose a translation beside it to see it below the words.',
      final o? when !isLinked && progress == null =>
        'The words of ${o.info.title} are not linked to this text yet.',
      final o? when !isLinked =>
        'Linking the words of ${o.info.title}: ${(progress! * 100).floor()} %',
      _ => null,
    };
    if (!latin && !glosses && hint == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (latin)
            FilterChip(
              label: const Text('Transliteration'),
              selected: shelf.showTransliteration,
              onSelected: (v) {
                shelf.showTransliteration = v;
                shelf.saveSettings();
              },
            ),
          if (glosses)
            FilterChip(
              label: const Text('Glosses'),
              selected: shelf.showGlosses,
              onSelected: (v) {
                shelf.showGlosses = v;
                shelf.saveSettings();
              },
            ),
          if (hint != null) Text(hint, style: theme.textTheme.bodyMedium),
          if (other != null && !isLinked)
            progress == null
                ? FilledButton.tonal(onPressed: onLink, child: const Text('Link the words'))
                : SizedBox(width: 160, child: LinearProgressIndicator(value: progress)),
        ],
      ),
    );
  }
}
