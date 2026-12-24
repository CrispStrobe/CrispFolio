part of '../reader_page.dart';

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
    final ref = _pack.refs[_current.value];
    _shelf!.places[_info.id] = ref;
    unawaited(_shelf!.saveSettings(quiet: true));
    unawaited(
      SystemNavigator.routeInformationUpdated(
        uri: Uri.parse(readerRouteName(_info.id, ref: ref)),
        replace: true,
      ),
    );
  }

  Future<void> _showBeside(String? id, {bool save = true}) async {
    final shelf = _shelf!;
    if (save) {
      id == null ? shelf.beside.remove(_info.id) : shelf.beside[_info.id] = id;
      await shelf.saveSettings(quiet: true);
    }
    final pack = id == null || !shelf.has(id) ? null : await shelf.open(id);
    if (!mounted) return;
    // Whoever chooses a text wants to see it.
    if (save && pack != null && _view == ReadingView.text) shelf.views.remove(_info.id);
    if (pack != null && !dividedAlike(_pack, pack)) {
      shelf.beside.remove(_info.id);
      if (_info.references != 'bible') return _offerMatching(pack.info);
      shelf.notices.say(tr('{0} contains none of these passages', [pack.info.shownTitle]));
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

  /// How the text is shown. With another text beside it, there are two columns
  /// if the window has room for them.
  ReadingView get _view {
    final chosen = _shelf!.views[_info.id];
    if (_beside == null) {
      return chosen == ReadingView.words ? ReadingView.words : ReadingView.text;
    }
    return chosen ?? (_roomy ? ReadingView.columns : ReadingView.lines);
  }

  Future<void> _showAs(ReadingView view) async {
    final shelf = _shelf!;
    if (view.needsAnother && _beside == null) {
      await _chooseBeside();
      if (!mounted || _beside == null) return;
    }
    shelf.views[_info.id] = view;
    // Rows change height, so hold on to the passage being read.
    setState(() => _anchor = _current.value);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await shelf.saveSettings();
  }

  /// Texts with the same way of counting. Those made from this one come first.
  List<PackInfo> get _others {
    final others = [
      for (final p in _shelf!.packs)
        if (p.id != _info.id && p.references == _info.references) p,
    ];
    bool made(PackInfo p) => p.id.startsWith('${_info.id}-') || p.id.endsWith('-as-${_info.id}');
    return [...others.where(made), ...others.where((p) => !made(p))];
  }

  Future<void> _chooseBeside() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (_, controller) =>
            _BesideChoice(pack: _pack, others: () => _others, controller: controller),
      ),
    );
    if (id == null || !mounted) return;
    await (id == _machine ? _translate() : _showBeside(id));
  }

  /// Two editions of one work can be divided in different ways.
  Future<void> _offerMatching(PackInfo other) async {
    final shelf = _shelf!, id = matchedId(_info.id, other.id);
    if (shelf.has(id)) return _showBeside(id);
    final match = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('{0} is divided differently', [other.shownTitle])),
        content: Text(
          tr(
            'Its passages do not correspond to those of {0}. If one is a translation of the '
            'other, the app can match the sentences and link the words. This takes some minutes for a '
            'long text.',
            [_info.shownTitle],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Match the sentences')),
          ),
        ],
      ),
    );
    if (match != true || !mounted) return;
    try {
      final made = await shelf.notices.during(
        tr('Matching {0}. You can go on reading.', [other.shownTitle]),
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

  /// Links the words of the translation beside, better with a [model].
  Future<void> _linkWords([WordLinkModel? model]) async {
    final shelf = _shelf!, other = _beside!.info;
    if (model != null && await _wantsBetterLinks(model) != true || !mounted) return;
    try {
      if (model != null && !shelf.installedModels.contains(model.id)) {
        await shelf.notices.during(
          tr('Downloading: {0}', [trMessage(model.title)]),
          shelf.getModel(model),
          progress: () => shelf.modelDownloads[model.id],
        );
      }
      await shelf.linkWords(_info.id, other.id, model: model);
      if (mounted && _beside?.info.id == other.id) await _showBeside(other.id, save: false);
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<bool?> _wantsBetterLinks(WordLinkModel model) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Link the words better')),
      content: Text(
        [
          tr(
            'A language model compares each sentence with its translation and finds far more of the '
            'right words. Here this takes {0} min or more. You can go on reading.',
            [minutesToLink(_pack, _beside!)],
          ),
          if (!_shelf!.installedModels.contains(model.id))
            tr('The model is downloaded first, once for all texts: {0} MB, {1}.', [
              model.megabytes,
              model.credit,
            ]),
        ].join('\n\n'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Link'))),
      ],
    ),
  );

  /// Keeps readers from taking a machine translation for a printed one.
  void _warn() => WidgetsBinding.instance.addPostFrameCallback(
    (_) => _shelf!.notices.say(
      tr('Translated by a machine, not checked by anyone. Do not quote it.'),
      kind: NoticeKind.warning,
    ),
  );

  /// Width of the pane beside the text in wide windows.
  static const _aside = 400.0;

  /// Whether the text has room for two columns and more.
  bool get _roomy => MediaQuery.sizeOf(context).width - (_wide ? _aside : 0) >= 640;
  bool _options = false;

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

  Future<void> _toggleBookmark() async {
    final shelf = _shelf!;
    final passage = _current.value;
    final existing = shelf.markAt(_info.id, _pack.refs[passage]);
    if (existing != null) {
      await removeMark(context, existing);
    } else {
      await shelf.setMark(Mark.at(_pack, passage));
    }
  }

  static const _readerShortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.keyK, control: true): _GoToIntent(),
    SingleActivator(LogicalKeyboardKey.keyK, meta: true): _GoToIntent(),
    SingleActivator(LogicalKeyboardKey.keyF, control: true): _SearchTextIntent(),
    SingleActivator(LogicalKeyboardKey.keyF, meta: true): _SearchTextIntent(),
    SingleActivator(LogicalKeyboardKey.keyB, control: true): _BookmarkIntent(),
    SingleActivator(LogicalKeyboardKey.keyB, meta: true): _BookmarkIntent(),
    SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): _JumpBackIntent(),
    SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): _JumpForwardIntent(),
    SingleActivator(LogicalKeyboardKey.escape): _CloseDetailIntent(),
  };

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final view = _view;
    final beside = view == ReadingView.text ? null : _beside;
    final counterparts = beside == null ? null : _counterparts;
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
              itemBuilder: (_, i) => _row(_anchor - 1 - i, view, counterparts),
            ),
            SliverList.builder(
              key: _anchorKey,
              itemCount: _pack.passageCount - _anchor,
              itemBuilder: (_, i) => _row(_anchor + i, view, counterparts),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
    final page = Column(
      children: [
        _ViewBar(
          view: view,
          beside: beside?.info,
          others: _others,
          onView: _showAs,
          onBeside: _showBeside,
          onTranslate: _translate,
          onMore: _chooseBeside,
          onOptions: _roomy || view == ReadingView.text
              ? null
              : () => setState(() => _options = !_options),
        ),
        if (view != ReadingView.text)
          _OptionsBar(
            view: view,
            open: _roomy || _options,
            pack: _pack,
            beside: beside,
            progress: beside == null ? null : shelf.linking[(_info.id, beside.info.id)],
            onLink: _linkWords,
          ),
        Expanded(child: list),
      ],
    );
    return Shortcuts(
      shortcuts: _readerShortcuts,
      child: Actions(
        actions: {
          _GoToIntent: CallbackAction<_GoToIntent>(
            onInvoke: (_) {
              unawaited(_goTo());
              return null;
            },
          ),
          _SearchTextIntent: CallbackAction<_SearchTextIntent>(
            onInvoke: (_) {
              _search();
              return null;
            },
          ),
          _BookmarkIntent: CallbackAction<_BookmarkIntent>(
            onInvoke: (_) {
              unawaited(_toggleBookmark());
              return null;
            },
          ),
          _JumpBackIntent: CallbackAction<_JumpBackIntent>(
            onInvoke: (_) {
              _return(_earlier, _later);
              return null;
            },
          ),
          _JumpForwardIntent: CallbackAction<_JumpForwardIntent>(
            onInvoke: (_) {
              _return(_later, _earlier);
              return null;
            },
          ),
          _CloseDetailIntent: _CloseDetailAction(
            isOpen: () => _detail != null,
            close: () => setState(() => _detail = null),
          ),
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: Scaffold(
            appBar: AppBar(
              title: Text(_info.shownTitle, overflow: TextOverflow.ellipsis),
              titleSpacing: 0,
              actions: [
                IconButton(
                  tooltip: tr('Search in {0}', [_info.shownTitle]),
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
                const SizedBox(width: 8),
              ],
            ),
            bottomNavigationBar: ReaderBar(
              pack: _pack,
              current: _current,
              machine:
                  Shelf.isMachine(_info.id) || beside != null && Shelf.isMachine(beside.info.id),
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
                        width: _aside,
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
          ),
        ),
      ),
    );
  }

  Widget _aids([ScrollController? controller]) => ListView(
    controller: controller,
    padding: const EdgeInsets.fromLTRB(20, 0, 16, 40),
    children: [
      if (_wide)
        Message(
          tr(
            'Select a word to see its form, meaning and dictionary articles. '
            'Select a verse number for notes, variants and other editions.',
          ),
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

  Widget _row(int passage, ReadingView view, (Pack, Set<int>)? counterparts) => _Row(
    key: ValueKey(passage),
    rows: _rows,
    pack: _pack,
    passage: passage,
    view: view,
    beside: view == ReadingView.text ? null : _beside,
    marked: _marked[passage] ?? const [],
    selected: _detail?.word,
    counterparts: counterparts,
    active: _detail?.passage == passage && _detail?.word == null,
    onWord: (pack, token) => _show(Detail.word(pack, token)),
    onPassage: () => _show(Detail.passage(_pack, passage)),
  );
}

class _GoToIntent extends Intent {
  const _GoToIntent();
}

class _SearchTextIntent extends Intent {
  const _SearchTextIntent();
}

class _BookmarkIntent extends Intent {
  const _BookmarkIntent();
}

class _JumpBackIntent extends Intent {
  const _JumpBackIntent();
}

class _JumpForwardIntent extends Intent {
  const _JumpForwardIntent();
}

class _CloseDetailIntent extends Intent {
  const _CloseDetailIntent();
}

class _CloseDetailAction extends Action<_CloseDetailIntent> {
  _CloseDetailAction({required this.isOpen, required this.close});

  final bool Function() isOpen;
  final VoidCallback close;

  @override
  bool isEnabled(_CloseDetailIntent intent) => isOpen();

  @override
  Object? invoke(_CloseDetailIntent intent) {
    close();
    return null;
  }
}
