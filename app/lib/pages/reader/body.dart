part of '../reader_page.dart';

final _readingVersionPattern = RegExp(r'-reading-v[12]-');

class _Reader extends StatefulWidget {
  const _Reader({
    required this.pack,
    this.compared = const [],
    this.ref,
    this.endRef,
    this.query,
    this.word,
    this.workspace,
  });

  final Pack pack;
  final List<String> compared;
  final String? ref;
  final String? endRef;
  final Query? query;
  final PassageTokenAnchor? word;
  final ReadingWorkspace? workspace;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  Pack get _pack => _controller!.pack;
  PackInfo get _info => _pack.info;
  bool _recitation = false;
  bool get _scripture => _info.references == 'bible' || isQuran(_pack);

  Daf? get _currentDaf => Daf.parse(
    _info.id.substring('sefaria.bavli.'.length),
    _pack.refs[_controller!.current.value].split('.').first,
  );

  void _studyDaf() {
    final daf = _currentDaf;
    if (daf == null) return;
    unawaited(openDaf(context, daf, [for (final i in _pack.find(daf.page)) _pack.passageText(i)]));
  }

  void _study() {
    final controller = _controller!;
    if (_wide) {
      controller.followStudy();
    } else {
      _show(controller.currentStudy);
    }
  }

  final _scroll = ScrollController();
  final _anchorKey = GlobalKey();
  final _listKey = GlobalKey();
  TokenReveal? _tokenReveal;
  PassageTokenAnchor? _wordAnchor;

  void _clearTokenReveal() {
    _tokenReveal?.cancel();
    _tokenReveal = null;
    _wordAnchor = null;
  }

  // Switching the layout may put the selected word outside the viewport.
  // Only rearm while still in its passage, not after navigating elsewhere.
  void _rearmWordReveal() {
    final token = _wordAnchor?.resolve(_pack);
    if (!mounted || token == null || _pack.passageOf(token) != _controller!.current.value) return;
    setState(() {
      _tokenReveal?.cancel();
      _tokenReveal = TokenReveal(token);
    });
  }

  /// Rows on screen, to find out which passage is at the top.
  final _rows = <int, BuildContext>{};
  final _layoutCache = _RowLayoutCache();
  late final _selectionDelegate = _ReaderSelectionDelegate(
    () => _listKey.currentContext?.findRenderObject(),
  );

  ReaderController? _controller;
  Shelf? _shelf;
  late List<FolioPage> _folios = folioPagesOf(widget.pack);
  bool? _showScan;
  bool _scanOnly = false;
  final _folioImages = <String, Uint8List>{};
  static const _citationsCacheMax = 512;
  final _citationsCache = <int, List<ResolvedCitation>>{};
  final _citationsPending = <int>{};
  bool _citationsNotifyScheduled = false;
  List<PackInfo>? _citationsPacks;
  bool _hasCitationPeers = false;
  bool _canCollate = false;
  String _citationsLibraryKey = '';

  /// Something was added to the words of the text. Places stay the same.
  @override
  void didUpdateWidget(_Reader old) {
    super.didUpdateWidget(old);
    _controller?.updatePack(widget.pack);
    if (identical(old.pack, widget.pack)) return;
    if (_wordAnchor case final word?) {
      final token = word.resolve(widget.pack);
      final wasPending = _tokenReveal?.pending ?? false;
      _tokenReveal?.cancel();
      if (token == null) {
        _clearTokenReveal();
      } else {
        _tokenReveal = TokenReveal(token);
        if (!wasPending) _tokenReveal!.cancel();
      }
    }
    if (widget.workspace == null &&
        widget.compared.isNotEmpty &&
        _controller?.beside == null &&
        old.pack.layer('camelCandidates') == null &&
        widget.pack.layer('camelCandidates') != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openCompared(widget.compared));
      });
    }
    unawaited(_controller?.refreshStates());
    _folios = folioPagesOf(widget.pack);
    _citationsCache.clear();
    _citationsPending.clear();
    _citationsPacks = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updates.value++;
    });
  }

  Future<void> _attachFolioImage(String folio) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(extensions: ['jpg', 'jpeg', 'png', 'webp']),
      ],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _folioImages[folio] = bytes);
  }

  void _selectFromScan(int passage) {
    _jump(passage);
    if (_wide) _show(Detail.passage(_pack, passage));
  }

  /// For the aids on phones, which are not part of this page.
  final _updates = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackSoon);
  }

  /// Manuscripts of this work, to be looked at.
  List<MedievalReading> _facsimiles = const [];

  Future<void> _findFacsimiles() async {
    final shelf = ShelfScope.of(context);
    // Optional on a cold offline launch. Retry when the reader reopens.
    final readings = await medievalReadings().onError((_, _) => const <MedievalReading>[]);
    // Closing a reader disposes its widget while the registry may still be loading.
    if (!mounted) return;
    final found = [
      for (final r in readings)
        if (isSameWork(widget.pack.info, r.info) &&
            (!(storeBuild || shelf.forStore) || r.info.licence.storeSafe))
          r,
    ];
    if (found.isNotEmpty) setState(() => _facsimiles = found);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    // Private dictionaries work without a downloaded manuscript registry.
    if (widget.pack.info.references != 'lexicon') unawaited(_findFacsimiles());
    final shelf = _shelf = ShelfScope.of(context);
    final controller = _controller = ReaderController(
      pack: widget.pack,
      shelf: shelf,
      ref: widget.workspace == null ? widget.ref : null,
      endRef: widget.workspace == null ? widget.endRef : null,
      query: widget.query,
    );
    controller.layoutChanges.addListener(_onControllerChanged);
    if (widget.word case final word?) {
      final token = word.resolve(widget.pack);
      if (token != null && widget.pack.passageOf(token) == controller.anchor) {
        _wordAnchor = word;
        _tokenReveal = TokenReveal(token);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          shelf.notices.say(
            tr('The selected word no longer matches this edition.'),
            kind: NoticeKind.warning,
          );
        });
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) shelf.recordReading(controller.info.id);
    });
    if (controller.missingRef case final badRef?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        shelf.notices.say(tr('"{0}" is not in this text', [badRef]), kind: NoticeKind.warning);
      });
    }
    if (widget.workspace case final item?) {
      // Let the reader mount before applying the saved range, study preset
      // and alignment checks. Do not start automatic linking first.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_restoreWorkspace(item));
      });
    } else if (widget.compared.isNotEmpty) {
      unawaited(_openCompared(widget.compared));
    } else {
      if (shelf.beside[controller.info.id] case final id?) {
        unawaited(_showBeside(id, save: false));
      }
      _maybeOpenInitialDetail();
    }
  }

  void _maybeOpenInitialDetail() {
    final controller = _controller!;
    if (!_wide || controller.detail != null) return;
    final commentaries = [for (final c in controller.requestedCommentaries) c.id];
    if (controller.citedRange case final range?) {
      controller.selectDetail(
        Detail.range(
          _pack,
          range.start,
          range.end,
          commentaryIds: commentaries.isEmpty ? null : commentaries,
        ),
      );
    } else if (commentaries.isNotEmpty) {
      controller.selectDetail(
        Detail.passage(_pack, controller.current.value, commentaryIds: commentaries),
      );
    }
  }

  ReadingWorkspace? _restored;

  Future<void> _workspaces() async {
    final item = await showDialog<ReadingWorkspace>(
      context: context,
      builder: (_) => _Workspaces(_controller!, roomy: _roomy),
    );
    if (item != null && mounted) await _restoreWorkspace(item);
  }

  Future<void> _restoreWorkspace(ReadingWorkspace item) async {
    final controller = _controller!;
    try {
      final result = await controller.restoreWorkspace(item, roomy: _roomy);
      if (!mounted) return;
      if (result == null) {
        _shelf!.notices.say(
          tr('The saved passage no longer matches this edition.'),
          kind: NoticeKind.warning,
        );
        return;
      }
      // A reopened workspace is independent of the last session. Avoid
      // offering to overwrite an unrelated session from its reader menu.
      await _shelf!.sessions.setActiveSession(null);
      if (!mounted) return;
      setState(() => _restored = item);
      _clearTokenReveal();
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _maybeOpenInitialDetail();
      _syncRouteUrl();
      final changed = result.opened.where((p) => item.hasChanged(_pack, p)).toList();
      if (changed.isNotEmpty) {
        final target = await showDialog<Pack>(
          context: context,
          builder: (context) => _ChangedAlignments(item, _pack, changed),
        );
        if (mounted && target != null && controller.compared.contains(target)) {
          await _chooseAligner(target);
        }
      }
    } on Exception catch (e) {
      if (mounted) _shelf!.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  /// Fetches the texts that a link wants beside this one, and shows them all.
  Future<void> _downloadCompared(List<String> ids) async {
    final shelf = _shelf!;
    for (final id in ids) {
      final (_, text) = await knownText(shelf, id) ?? (null, null);
      if (text != null) {
        await getEntry(shelf, text.entry);
      } else {
        shelf.notices.say(
          tr('Nobody offers the text "{0}" for download.', [id]),
          kind: NoticeKind.warning,
        );
      }
      if (!mounted) return;
    }
    if (!ids.any(shelf.has)) return;
    if (_restored case final item?) {
      await _restoreWorkspace(item);
    } else {
      await _openCompared(widget.compared);
    }
  }

  Future<void> _openCompared(List<String> ids) async {
    final result = await _controller!.compareWith(ids, roomy: _roomy);
    if (!mounted) return;
    if (_controller!.beside case final other?) {
      await _handleBesideOutcome(BesideShown(other, isMachine: Shelf.isMachine(other.info.id)));
    }
    for (final missing in result.missing) {
      _shelf!.notices.say(
        tr('The text "{0}" is not installed', [missing]),
        kind: NoticeKind.warning,
      );
    }
    for (final other in result.incompatible) {
      _shelf!.notices.say(
        tr('{0} contains none of these passages', [other.shownTitle]),
        kind: NoticeKind.warning,
      );
    }
    _maybeOpenInitialDetail();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _saveTimer?.cancel();
    if (_placeDirty) unawaited(_shelf?.saveSettings(quiet: true));
    _layoutCache.clear();
    _selectionDelegate.dispose();
    _scroll.dispose();
    _updates.dispose();
    _controller?.layoutChanges.removeListener(_onControllerChanged);
    _controller?.dispose();
    super.dispose();
  }

  bool _tracking = false;
  final _trackWatch = Stopwatch();
  Timer? _settleTimer;
  Timer? _saveTimer;
  int _scrollUpdates = 0;
  bool _placeDirty = false;

  void _onListTapUp(TapUpDetails details) {
    final pos = details.globalPosition;
    for (final rowContext in _rows.values) {
      if (!rowContext.mounted) continue;
      final box = rowContext.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final local = box.globalToLocal(pos);
      if (!box.size.contains(local)) continue;
      final element = rowContext as Element;
      if (_dispatchVerseNumberTap(element, pos)) return;
      PassageText.dispatchTapAt(element, pos);
      return;
    }
  }

  static bool _dispatchVerseNumberTap(Element root, Offset globalPosition) {
    VoidCallback? action;
    void visit(Element e) {
      if (action != null) return;
      if (e.widget case final Semantics s when s.properties.onTap != null) {
        final box = e.renderObject as RenderBox?;
        if (box != null && box.attached && box.hasSize) {
          final local = box.globalToLocal(globalPosition);
          if (box.size.contains(local)) action = s.properties.onTap;
        }
        return;
      }
      e.visitChildren(visit);
    }

    visit(root);
    if (action != null) {
      action!();
      return true;
    }
    return false;
  }

  /// While scrolling is announced, rows still stand where they were.
  void _trackSoon() {
    if (_tracking) return;
    if (_trackWatch.isRunning && _trackWatch.elapsedMilliseconds < 100) return;
    _tracking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tracking = false;
      if (!mounted) return;
      _trackWatch
        ..reset()
        ..start();
      _track();
    });
  }

  void _track() {
    final list = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (list == null) return;
    int? top;
    for (final MapEntry(key: passage, value: row) in _rows.entries) {
      if (top != null && passage >= top) continue;
      final box = row.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final bottom = box.localToGlobal(Offset(0, box.size.height), ancestor: list).dy;
      if (bottom > 24) top = passage;
    }
    if (top != null) _controller!.trackPassage(top);
  }

  void _jump(int passage) {
    _clearTokenReveal();
    _saveTimer?.cancel();
    _placeDirty = false;
    if (!_controller!.jump(passage)) {
      if (mounted) setState(() {});
      return;
    }
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _syncRouteUrl();
  }

  /// Shows [passage] near the top, by scrolling if it is not far.
  void _reveal(int passage) {
    if (_rows[passage] case final row? when row.mounted) {
      Scrollable.ensureVisible(
        row,
        alignment: 0.1,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    } else {
      _jump(passage);
    }
  }

  void _goBack() {
    if (!_controller!.goBack()) return;
    _clearTokenReveal();
    _saveTimer?.cancel();
    _placeDirty = false;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _syncRouteUrl();
  }

  void _goForward() {
    if (!_controller!.goForward()) return;
    _clearTokenReveal();
    _saveTimer?.cancel();
    _placeDirty = false;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _syncRouteUrl();
  }

  void _savePlaceDebounced() {
    _controller!.savePlace(persist: false);
    _placeDirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), () {
      _placeDirty = false;
      if (!mounted) return;
      unawaited(_shelf!.saveSettings(quiet: true));
      _syncRouteUrl();
    });
  }

  List<String> _routeComparedIds() {
    final controller = _controller!;
    return [
      for (final p in controller.comparedIn(_view)) p.info.id,
      for (final c in controller.requestedCommentaries) c.id,
    ];
  }

  String _shareableRoute({int? passage, int? endPassage}) {
    final controller = _controller!;
    final String ref;
    final String? endRef;
    if (passage != null) {
      ref = _pack.refs[passage];
      endRef = endPassage != null && endPassage > passage ? _pack.refs[endPassage] : null;
    } else if (controller.citedRange case final range?
        when controller.isInCitedRange(controller.current.value)) {
      ref = _pack.refs[range.start];
      endRef = range.end > range.start ? _pack.refs[range.end] : null;
    } else {
      ref = _pack.refs[controller.current.value];
      endRef = null;
    }
    return readerRouteName(_info.id, compared: _routeComparedIds(), ref: ref, endRef: endRef);
  }

  Future<void> _copyStudyLink(Detail detail) async {
    if (detail.pack.info.id == _info.id) {
      return _copyShareLink(passage: detail.passage, endPassage: detail.endPassage);
    }
    final route = readerRouteName(
      detail.pack.info.id,
      ref: detail.pack.refs[detail.passage],
      endRef: detail.isRange ? detail.pack.refs[detail.lastPassage] : null,
    );
    await Clipboard.setData(ClipboardData(text: route));
    _shelf!.notices.say(tr('Link copied'));
  }

  Future<void> _copyShareLink({int? passage, int? endPassage}) async {
    final route = _shareableRoute(passage: passage, endPassage: endPassage);
    await Clipboard.setData(ClipboardData(text: route));
    _shelf!.notices.say(tr('Link copied'));
  }

  void _syncRouteUrl() {
    unawaited(
      SystemNavigator.routeInformationUpdated(uri: Uri.parse(_shareableRoute()), replace: true),
    );
  }

  Future<void> _showBeside(String? id, {bool save = true}) async {
    final outcome = await _controller!.setBeside(id, save: save, roomy: _roomy);
    if (!mounted) return;
    await _handleBesideOutcome(outcome);
  }

  Future<void> _toggleBibleColumn(String id) async {
    final outcome = await _controller!.toggleBibleColumn(id, roomy: _roomy);
    if (!mounted) return;
    await _handleBesideOutcome(outcome);
  }

  Future<void> _chooseColumn(String column, String choice) async {
    final shelf = _shelf!, controller = _controller!;
    var id = choice;
    if (choice.startsWith(_installPrefix)) {
      id = choice.substring(_installPrefix.length);
      final entry = controller.suggestedEditions.where((e) => e.info().id == id).firstOrNull;
      if (entry != null) await getScriptureEdition(context, shelf, entry);
    } else if (choice.startsWith(_downloadPrefix)) {
      id = choice.substring(_downloadPrefix.length);
      final found = await knownText(shelf, id);
      if (found?.$2 case final text? when mounted) await getEntry(shelf, text.entry);
    }
    if (!mounted || id == column || !shelf.has(id)) return;
    final next = await shelf.open(id);
    if (!mounted || _view == ReadingView.text || controller.beside == null) return;
    final view = _view;
    final columns = [_pack, ...controller.comparedIn(view)];
    final index = columns.indexWhere((p) => p.info.id == column);
    if (index < 0) return;
    final existing = columns.indexWhere((p) => p.info.id == id);
    if (existing >= 0) columns[existing] = columns[index];
    columns[index] = next;
    final base = columns.first;
    final others = columns.skip(1);
    if (!identical(base, _pack)) await shelf.prepareStandoff(_pack, base);
    for (final other in others) {
      await shelf.prepareStandoff(base, other);
    }
    if (!mounted || controller != _controller) return;
    final incompatible = others
        .where(
          (p) =>
              !standTogether(base, p) &&
              !explains(base.info, p.info) &&
              !explains(p.info, base.info),
        )
        .firstOrNull;
    if (incompatible != null) {
      if (_info.references != 'bible' && existing < 0) {
        await _offerMatching(next.info, column: column);
      } else {
        shelf.notices.say(
          tr('{0} contains none of these passages', [incompatible.info.shownTitle]),
        );
      }
      return;
    }
    if (view != ReadingView.columns && index > 0 && existing < 0) {
      // Keep any additional editions hidden by the current layout.
      await _showBeside(id);
      if (mounted && controller.detail?.pack.info.id == column) controller.clearDetail();
      return;
    }
    final ids = [
      for (final p in others) p.info.id,
      for (final c in controller.requestedCommentaries) c.id,
    ];
    if (base.info.id != _info.id) {
      // Use the same versification and section mappings as the visible rows.
      int? mapped(int passage) {
        final part = partBeside(_pack, passage, base).firstOrNull;
        return part == null
            ? alongside(_pack, passage, base).firstOrNull
            : base.passageOf(part.from);
      }

      final current = controller.current.value;
      final range = controller.isInCitedRange(current) ? controller.citedRange : null;
      final start = mapped(range?.start ?? current);
      final end = range == null ? null : mapped(range.end);
      if (start == null || range != null && (end == null || end < start)) {
        shelf.notices.say(tr('{0} contains none of these passages', [base.info.shownTitle]));
        return;
      }
      final ref = base.refs[start], endRef = end != null && end > start ? base.refs[end] : null;
      shelf.views[base.info.id] = view;
      shelf.beside[base.info.id] = ids.first;
      _saveTimer?.cancel();
      unawaited(shelf.saveSettings(quiet: true));
      unawaited(
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(
            settings: RouteSettings(
              name: readerRouteName(base.info.id, compared: ids, ref: ref, endRef: endRef),
            ),
            builder: (_) => ReaderPage(id: base.info.id, compared: ids, ref: ref, endRef: endRef),
          ),
        ),
      );
      return;
    }
    await controller.compareWith(ids, roomy: _roomy, replace: true);
    if (!mounted) return;
    if (controller.detail case final detail? when detail.pack.info.id == column && existing < 0) {
      controller.clearDetail();
    }
    shelf.beside[_info.id] = ids.first;
    await shelf.saveSettings(quiet: true);
    if (mounted) await _handleBesideOutcome(BesideShown(next, isMachine: Shelf.isMachine(id)));
  }

  Future<void> _installAndCompareEdition(CatalogueEntry entry) async {
    final shelf = _shelf!;
    await getScriptureEdition(context, shelf, entry);
    if (!mounted || !shelf.has(entry.info().id)) return;
    if (_view == ReadingView.words) {
      await _showBeside(entry.info().id);
    } else {
      await _toggleBibleColumn(entry.info().id);
    }
  }

  /// Fetches another text of the same work and shows it beside this one.
  Future<void> _downloadBeside(String id) async {
    final shelf = _shelf!;
    final (_, text) = await knownText(shelf, id) ?? (null, null);
    if (text == null || !mounted) return;
    await getEntry(shelf, text.entry);
    if (mounted && shelf.has(id)) await _showBeside(id);
  }

  Future<void> _handleBesideOutcome(BesideOutcome outcome) async {
    switch (outcome) {
      case BesideCleared():
        if (_scroll.hasClients) _scroll.jumpTo(0);
        _rearmWordReveal();
        _syncRouteUrl();
      case BesideShown(:final pack, :final isMachine):
        if (_scroll.hasClients) _scroll.jumpTo(0);
        _rearmWordReveal();
        _syncRouteUrl();
        // More may be translated into a machine's work at any time.
        if (!isMachine) unawaited(_linkAlone(pack));
      case BesideNeedsMatching(:final other):
        await _offerMatching(other);
      case BesideIncompatible(:final other):
        _shelf!.notices.say(tr('{0} contains none of these passages', [other.shownTitle]));
    }
  }

  ReadingView get _view => _controller!.viewFor(roomy: _roomy);

  Future<void> _showAs(ReadingView view) async {
    if (view.needsAnother && _controller!.beside == null) {
      if (await _translationHere() case final id?) {
        await _showBeside(id);
      } else if (mounted) {
        await _chooseBeside();
      }
      if (!mounted || _controller!.beside == null) return;
    }
    await _controller!.setView(view);
    if (mounted) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _rearmWordReveal();
      _syncRouteUrl();
    }
  }

  /// A translation that is installed and divided like this text, in the first
  /// language of the reader that has one. Nobody has to be asked for it then.
  Future<String?> _translationHere() async {
    final shelf = _shelf!, reads = [...shelf.readers, shelf.activeLanguage];
    String of(PackInfo p) => p.language.split('-').first;
    final fitting = [
      for (final language in reads)
        for (final p in _others)
          if (of(p) == language && of(_info) != language) p,
    ];
    for (final p in fitting) {
      if (standTogether(_pack, await shelf.open(p.id))) return p.id;
    }
    return null;
  }

  List<PackInfo> get _others => _controller!.others;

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
    if (id.startsWith(_installPrefix)) {
      final target = id.substring(_installPrefix.length);
      final entry = _controller!.suggestedEditions.where((e) => e.info().id == target).firstOrNull;
      if (entry != null) await _installAndCompareEdition(entry);
      return;
    }
    await (id == _machine
        ? _translate()
        : id.startsWith(_downloadPrefix)
        ? _downloadBeside(id.substring(_downloadPrefix.length))
        : _showBeside(id));
  }

  /// Puts the text of a manuscript or a stage beside this one, or takes it away again. Several can stand
  /// there in columns.
  Future<void> _chooseState() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (_, controller) => _StateChoice(
          pack: _pack,
          shown: {for (final p in _controller!.compared) p.info.id},
          controller: controller,
        ),
      ),
    );
    if (id == null || !mounted) return;
    if (id != _StateChoice.family) return _toggleBibleColumn(id);
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => FamilyPage(pack: _pack, onJump: _jump),
      ),
    );
  }

  (Pack, Pack) _independentPair(Pack other, String? column) {
    final beside = _controller!.beside;
    return column == _info.id && beside != null ? (other, beside) : (_pack, other);
  }

  Future<void> _openIndependent(
    Pack other, {
    String? column,
    ({MeaningSearchModel? model})? matching,
  }) async {
    if (!mounted || other.passageCount == 0) return;
    final here = _controller!.current.value;
    final (source, target) = _independentPair(other, column);
    int position(Pack pack) {
      if (identical(pack, _pack)) return here;
      final linked = partBeside(_pack, here, pack).firstOrNull;
      if (linked != null) return pack.passageOf(linked.from);
      final saved = _shelf!.places[pack.info.id];
      return saved == null ? 0 : pack.find(saved).firstOrNull ?? 0;
    }

    await openReader(
      context,
      source.info.id,
      compared: [target.info.id],
      ref: source.refs[position(source)],
      parallelRef: target.refs[position(target)],
      parallelMatch: matching,
    );
  }

  /// Two editions of one work can be divided in different ways.
  Future<void> _offerMatching(PackInfo other, {String? column}) async {
    final shelf = _shelf!;
    final candidate = await shelf.open(other.id);
    if (!mounted) return;
    final (source, target) = _independentPair(candidate, column);
    final choices = [
      for (final m in meaningModels)
        if (shelf.canHold(m) && m.fits(source.info.language) && m.fits(target.info.language)) m,
    ]..sort((a, b) => a.megabytes.compareTo(b.megabytes));
    final installed = alignmentModel(shelf.installedModels, source, target, fast: shelf.linksFast);
    var selected = installed ?? choices.firstOrNull;
    if (!mounted) return;
    var withModel = installed != null;
    final match = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('{0} is divided differently', [other.shownTitle])),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'Its passages do not correspond to those of {0}. If one is a translation of the '
                  'other, the app can match the sentences and link the words. This takes some minutes for a '
                  'long text.',
                  [identical(candidate, target) ? source.info.shownTitle : target.info.shownTitle],
                ),
              ),
              if (choices.isNotEmpty)
                StatefulBuilder(
                  builder: (context, refresh) {
                    final model = selected!;
                    return Column(
                      children: [
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: withModel,
                          onChanged: (v) => refresh(() => withModel = v!),
                          title: Text(tr('Compare the meaning too')),
                          subtitle: Text(
                            tr(
                              'This finds more where one of the texts has gaps, but takes longer.',
                            ),
                          ),
                        ),
                        if (withModel)
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceMenu<MeaningSearchModel>(
                                  label: tr('Model'),
                                  value: model,
                                  options: [
                                    for (final m in choices)
                                      (m, '${trMessage(m.title)} · ${m.megabytes} MB'),
                                  ],
                                  onChanged: (m) => refresh(() => selected = m),
                                ),
                              ),
                              IconButton(
                                tooltip: tr('Technical metadata'),
                                icon: const Icon(Icons.info_outline),
                                onPressed: () => showModelAbout(context, model),
                              ),
                            ],
                          ),
                        if (withModel && !shelf.installedModels.contains(model.id))
                          Text(
                            tr('The model is downloaded first, once for all texts: {0} MB, {1}.', [
                              model.megabytes,
                              model.credit,
                            ]),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, 'independent'),
            child: Text(tr('Independent parallel panes')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'match'),
            child: Text(tr('Match the sentences')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (match == 'independent') return _openIndependent(candidate, column: column);
    if (match == 'match') {
      await _openIndependent(
        candidate,
        column: column,
        matching: (model: withModel ? selected : null),
      );
    }
  }

  Future<void> _download(LocalModel model) => _shelf!.notices.during(
    tr('Downloading: {0}', [trMessage(model.title)]),
    _shelf!.getModel(model),
    progress: () => _shelf!.modelDownloads[model.id],
    onCancel: () => _shelf!.cancelModelDownload(model.id),
  );

  Future<void> _translate() async {
    final id = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        builder: (_) => TranslatePage(pack: _pack, passage: _controller!.current.value),
      ),
    );
    if (id != null && mounted) await _showBeside(id);
  }

  /// The texts whose words this page has linked, or tried to link, unasked.
  final _linkedAlone = <String>{};

  /// Links the words of the translation [other] without being asked, if that is
  /// soon done: with the best model that is here, or by what the texts teach.
  Future<void> _linkAlone(Pack other) async {
    final shelf = _shelf!, pack = _pack;
    if (!shelf.linkAlone ||
        linked(pack, other) ||
        FacingColumns.of(pack, other) != null ||
        registeredEditorialAlignment(pack, other) != null) {
      return;
    }
    final model = linkModelsFor(
      pack,
      other,
    ).where((m) => shelf.canHold(m) && shelf.installedModels.contains(m.id)).firstOrNull;
    final judged = model != null && isSoonLinked(pack, other, judged: true, fast: shelf.linksFast);
    if (!judged && !isSoonLinked(pack, other) || !_linkedAlone.add(other.info.id)) return;
    try {
      await shelf.linkWords(pack.info.id, other.info.id, model: judged ? model : null);
      if (mounted) await _controller!.renewBeside();
    } on Object {
      // Nobody asked for it. The button is still there, and says what is wrong.
      return;
    }
  }

  Future<void> _statisticalDetails(BuildContext context, Pack beside) {
    final pair = (_info.language, beside.info.language);
    final result = statisticalEvidence[pair];
    return showModelMetadata(
      context,
      title: tr('Statistical alignment'),
      details: result == null
          ? tr('No independent evaluation is available for this language direction.')
          : tr(
              'The aligner learned from {0} paired sentences. Human annotations were used only for scoring. These results cannot predict the accuracy of this passage.',
              [result.pairs],
            ),
      fields: [
        (tr('Language pairs'), '${pair.$1} → ${pair.$2}'),
        if (result != null) ...[
          (tr('Proposed links accepted by annotators'), '${result.accepted} / ${result.proposed}'),
          (tr('Definite reference links recovered'), '${result.found} / ${result.requiredLinks}'),
          (tr('Credit'), 'Palladino et al. · Ugarit · CC BY-SA 4.0'),
        ],
      ],
      links: [
        if (result != null) (tr('Source'), 'https://doi.org/10.5334/johd.131'),
        (
          tr('Evaluation report'),
          'https://github.com/CrispStrobe/CrispFolio/blob/e916aac6377cd90fdd8466bf289f15150bac8733/docs/ALIGNMENT_BENCHMARKS.md',
        ),
      ],
    );
  }

  Future<void> _alignmentModelDetails(
    BuildContext context,
    WordLinkModel model,
    Pack beside,
    WordMatching method,
  ) {
    final result = neuralEvidenceFor(model, _info, beside.info, method);
    return showModelAbout(
      context,
      model,
      details: result == null
          ? null
          : tr(
              'Raw softmax model scores at threshold 0.001 on {0} held-out XL-WA sentence pairs: {1}/{2} accepted links, {3}/{4} reference links recovered. Experimental modern-language evidence, not the accuracy of this passage or full reader links.',
              [result.pairs, result.accepted, result.proposed, result.found, result.requiredLinks],
            ),
      evaluationLink: result == null ? null : neuralEvidenceSource,
    );
  }

  Future<void> _chooseAligner([Pack? target]) async {
    final beside = target ?? _controller!.beside;
    if (beside == null) return;
    final shelf = _shelf!;
    await shelf.hydrateStandoff(_pack, beside);
    final RemoteStandoffAlignmentEntry? publishedStandoff = shelf.offlineOnly
        ? null
        : await shelf
              .findPublishedStandoffAlignment(_info.id, beside.info.id)
              .catchError((Object _) => null);
    if (!mounted) return;
    final shared = [_pack, beside].every((p) => p.layerNames.contains('strong'));
    final standoff = StandoffAlignment.of(_pack, beside);
    final active = ActiveAlignment.of(_pack, beside);
    var method = active.method ?? WordMatching.softmax;
    final current = _alignmentLabel(active);
    final support = {
      for (final m in linkModels)
        m: alignerSupport(m, _info, beside.info, canRun: shelf.canHold(m)),
    };
    final ordered = [
      for (final state in AlignerSupport.values)
        for (final m in linkModels)
          if (support[m] == state) m,
    ];
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(tr('Choose word aligner')),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${_info.shownTitle} → ${beside.info.shownTitle}'),
                  Credit(tr('Current alignment · {0}', [current])),
                  if (active.corrected) Credit(tr('Your corrections take precedence.')),
                  if (standoff != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      selected:
                          active.source == AlignmentSource.standoffEditorial ||
                          active.source == AlignmentSource.standoffAutomatic,
                      leading: Icon(
                        standoff.isEditorial ? Icons.verified_outlined : Icons.auto_awesome,
                        size: 20,
                      ),
                      title: Text(
                        standoff.isEditorial
                            ? tr('Stand-off editorial alignment')
                            : tr('Stand-off automatic alignment (unverified)'),
                      ),
                      subtitle: Text(
                        [
                          if (standoff.provenance.modelId.isNotEmpty) standoff.provenance.modelId,
                          if (standoff.hasParagraphUnits) tr('Passages'),
                          if (standoff.hasSentenceUnits) tr('Sentences'),
                          if (standoff.hasWordLinks) tr('Words'),
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: tr('Remove stand-off alignment'),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => Navigator.pop(context, 'standoff:remove'),
                      ),
                    ),
                  if (publishedStandoff != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.cloud_download_outlined, size: 20),
                      title: Text(
                        standoff == null
                            ? tr('Download published stand-off alignment')
                            : tr('Refresh published stand-off alignment'),
                      ),
                      subtitle: Text(
                        [
                          if (publishedStandoff.encoder.isNotEmpty) publishedStandoff.encoder,
                          '${publishedStandoff.paragraphUnitsAligned} ${tr('Passages')}',
                          '${publishedStandoff.sentenceUnitsAligned} ${tr('Sentences')}',
                          '${publishedStandoff.wordLinksTotal} ${tr('Words')}',
                          '${(publishedStandoff.bytes / 1024).ceil()} KB',
                        ].join(' · '),
                      ),
                      onTap: () => Navigator.pop(context, 'standoff:download'),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.upload_file_outlined, size: 20),
                    title: Text(tr('Import stand-off alignment')),
                    subtitle: Text(
                      tr('Load a .align.json or .align.json.gz file without changing editions.'),
                    ),
                    onTap: () => Navigator.pop(context, 'standoff:import'),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected:
                        active.source == AlignmentSource.statistical ||
                        active.source == AlignmentSource.strong,
                    title: Text(tr('Statistical (built-in, offline)')),
                    subtitle: Text(
                      shared
                          ? tr('Uses shared Strong’s numbers')
                          : isArabic(_info.language)
                          ? tr('Co-occurrence alignment with Arabic clitic stemming')
                          : tr('Co-occurrence alignment from the texts alone'),
                    ),
                    trailing: shared
                        ? null
                        : IconButton(
                            tooltip: tr('Statistical alignment details'),
                            icon: const Icon(Icons.info_outline, size: 18),
                            onPressed: () => _statisticalDetails(context, beside),
                          ),
                    onTap: () => Navigator.pop(context, 'statistical'),
                  ),
                  if (supportsMorphology(_info.language, beside.info.language))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      selected: active.source == AlignmentSource.morphology,
                      title: Text(tr('Latin–German morphology')),
                      subtitle: Text(
                        tr('Experimental · Groups Latin lemmas and German word forms offline.'),
                      ),
                      onTap: () => Navigator.pop(context, 'morphology'),
                    ),
                  ChoiceMenu<WordMatching>(
                    label: tr('Matching method'),
                    value: method,
                    options: [
                      for (final option in WordMatching.values)
                        (
                          option,
                          '${option.index < 2 ? "awesome-align" : "SimAlign"} · ${option.name}',
                        ),
                    ],
                    onChanged: (v) => refresh(() => method = v),
                  ),
                  Text(switch (method) {
                    WordMatching.softmax ||
                    WordMatching.entmax15 => tr('Keep links supported in both directions.'),
                    WordMatching.inter => tr('Mutual best matches'),
                    WordMatching.itermax => tr('Mutual best matches with a second pass'),
                    WordMatching.mwmf => tr('One-to-one assignment'),
                    WordMatching.fwd => tr('Best match for each source word'),
                    WordMatching.rev => tr('Best match for each translated word'),
                  }, style: Theme.of(context).textTheme.bodySmall),
                  for (final m in ordered)
                    ListTile(
                      selected: active.model == m,
                      contentPadding: EdgeInsets.zero,
                      title: Text(trMessage(m.title)),
                      subtitle: Text(
                        [
                          if (support[m] == AlignerSupport.unavailable)
                            tr('Models unavailable on this device')
                          else if (support[m] == AlignerSupport.unsupported)
                            tr('Unsupported language pair')
                          else if (support[m] == AlignerSupport.experimental)
                            tr('Experimental for this language pair'),
                          shelf.installedModels.contains(m.id)
                              ? tr('Installed')
                              : '${m.megabytes} MB',
                          m.licence,
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: tr('Technical metadata'),
                        icon: const Icon(Icons.info_outline, size: 18),
                        onPressed: () => _alignmentModelDetails(context, m, beside, method),
                      ),
                      onTap: switch (support[m]!) {
                        AlignerSupport.supported ||
                        AlignerSupport.experimental => () => Navigator.pop(context, m.id),
                        _ => null,
                      },
                    ),
                ],
              ),
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel')))],
        ),
      ),
    );
    if (choice == null || !mounted || !_controller!.compared.contains(beside)) return;
    if (choice == 'standoff:download') {
      await _downloadPublishedStandoffAlignment(beside);
      return;
    }
    if (choice == 'standoff:import') {
      await _importStandoffAlignment(beside);
      return;
    }
    if (choice == 'standoff:remove') {
      await shelf.removeStandoffAlignment(_info.id, beside.info.id);
      if (!mounted) return;
      _controller!.refreshStandoff();
      shelf.notices.say(tr('Stand-off alignment removed.'));
      return;
    }
    await _linkWords(
      choice == 'statistical' || choice == 'morphology'
          ? null
          : linkModels.firstWhere((m) => m.id == choice).withMatching(method),
      beside,
      choice == 'morphology',
    );
  }

  Future<void> _downloadPublishedStandoffAlignment(Pack beside) async {
    final shelf = _shelf!;
    try {
      final result = await shelf.downloadPublishedStandoffAlignment(_info.id, beside.info.id);
      if (!mounted) return;
      if (result == null) {
        shelf.notices.say(tr('No published stand-off alignment found for this pair.'));
        return;
      }
      if (result.hydrated) {
        _controller!.refreshStandoff();
        shelf.notices.say(tr('Published stand-off alignment downloaded and active.'));
      } else {
        shelf.notices.say(tr('Stand-off alignment saved, but edition revisions do not match.'));
      }
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _importStandoffAlignment(Pack beside) async {
    final shelf = _shelf!;
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(extensions: ['json', 'gz']),
      ],
    );
    if (file == null || !mounted) return;
    try {
      final bytes = await file.readAsBytes();
      final doc = decodeStandoffAlignmentBytes(bytes);
      final hydrated = await shelf.importStandoffAlignment(doc);
      if (!mounted) return;
      if (hydrated) {
        _controller!.refreshStandoff();
        shelf.notices.say(tr('Stand-off alignment imported and active.'));
      } else {
        final pairMatches =
            (doc.provenance.sourceEditionId == _info.id &&
                doc.provenance.targetEditionId == beside.info.id) ||
            (doc.provenance.sourceEditionId == beside.info.id &&
                doc.provenance.targetEditionId == _info.id);
        shelf.notices.say(
          pairMatches
              ? tr('Stand-off alignment saved, but edition revisions do not match.')
              : tr('Stand-off alignment saved for another edition pair.'),
        );
      }
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  /// Links the words of the translation beside, better with a [model].
  Future<void> _linkWords([WordLinkModel? model, Pack? target, bool morphology = false]) async {
    final column = target ?? _controller!.beside;
    if (column == null) return;
    final shelf = _shelf!, other = column.info;
    if (model != null && await _wantsBetterLinks(model, column) != true) return;
    if (!mounted || !_controller!.compared.contains(column)) return;
    try {
      if (model != null && !shelf.installedModels.contains(model.id)) await _download(model);
      final linkedId = await shelf.linkWords(
        _info.id,
        other.id,
        model: model,
        morphology: morphology,
      );
      if (!mounted || !_controller!.compared.contains(column)) return;
      if (linkedId != other.id && identical(column, _controller!.beside)) {
        await _showBeside(linkedId);
      } else {
        await _controller!.renewBeside(column: column, linkedId: linkedId);
      }
    } on CancelledException {
      return;
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<bool?> _wantsBetterLinks(WordLinkModel model, Pack column) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Link the words better')),
      content: Text(
        [
          tr('{0} compares words in context. Allow at least {1} min. You can keep reading.', [
            '${trMessage(model.title)} · ${model.matching.name}',
            minutesToLink(_pack, column, fast: _shelf!.linksFast),
          ]),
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

  void _translationDetails(List<Pack> translations) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Machine translation')),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final pack in translations) ...[
              SourceCredit(
                pack.info,
                name: '${pack.info.shownTitle} · ${trLanguage(pack.info.language)}',
              ),
              if (pack.info.attribution.contains('Translated by a machine: '))
                SelectableText(pack.info.attribution.split('Translated by a machine: ').last),
            ],
            const SizedBox(height: 8),
            Text(tr('Translated by a machine, not checked by anyone. Do not quote it.')),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      ),
    );
  }

  /// Adjustable width of the side/study pane beside the text in wide windows.
  double get _aside {
    final shelf = ShelfScope.of(context);
    return math.min(shelf.panelWidth.clamp(280.0, 620.0), MediaQuery.sizeOf(context).width * 0.52);
  }

  Widget _panelResizer(Shelf shelf) => Semantics(
    label: tr('Resize side panel'),
    child: Tooltip(
      message: tr('Resize side panel'),
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        child: GestureDetector(
          key: const ValueKey('reader-panel-resizer'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            final dir = Directionality.of(context) == TextDirection.rtl ? 1.0 : -1.0;
            shelf.previewPanelWidth(shelf.panelWidth + details.delta.dx * dir);
          },
          onHorizontalDragEnd: (_) => unawaited(shelf.saveSettings()),
          onDoubleTap: () {
            shelf.previewPanelWidth(400);
            unawaited(shelf.saveSettings());
          },
          child: const SizedBox(width: 10, child: VerticalDivider(width: 10)),
        ),
      ),
    ),
  );

  /// Whether the text has room for two columns and more.
  bool get _roomy => MediaQuery.sizeOf(context).width - (_wide ? _aside : 0) >= 640;

  bool get _wide => MediaQuery.sizeOf(context).width >= 1000;

  /// Whether the window has [room] for letters of the usual size. Larger ones
  /// need more.
  bool _wideFor(double room) =>
      MediaQuery.sizeOf(context).width >= MediaQuery.textScalerOf(context).scale(14) / 14 * room;

  /// Whether the choice of view and translation stands beside the title.
  /// Otherwise it has a row of its own.
  bool get _viewsInTitle => _wideFor(1000);

  void _show(Detail detail) {
    _controller!.selectDetail(detail);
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
        builder: (_, controller) => DetailView(
          rememberTask: _scripture,
          detail: detail,
          controller: controller,
          onSearch: _search,
          onCopyLink: _copyStudyLink,
          onVisit: _reveal,
          beside: _besideOf,
          onLinked: () => unawaited(_controller!.renewBeside()),
        ),
      ),
    ).then((_) {
      if (mounted) _controller!.clearDetail();
    });
  }

  /// The text that stands beside [pack], which is one of the two.
  Pack? _besideOf(Pack pack) {
    final other = _controller!.beside;
    return pack.info.id == _info.id
        ? other
        : pack.info.id == other?.info.id
        ? _pack
        : null;
  }

  void _search([String? query]) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SearchPage(pack: _pack, query: query),
    ),
  );

  bool _buildingReading = false;

  Future<void> _openContinuous() async {
    if (_buildingReading) return;
    final source = _pack;
    final shelf = _shelf!;
    final p = _controller!.current.value;
    final messenger = ScaffoldMessenger.of(context);
    _buildingReading = true;
    try {
      final copies = <Pack>[];
      if (duxPrints.containsKey(source.info.id)) {
        for (final other in duxPrints.keys) {
          if (other != source.info.id && shelf.has(other)) {
            copies.add(await shelf.openTransient(other));
          }
        }
      }
      if (!mounted || !identical(source, _pack)) return;
      final id = latinReadingId(source, copies: copies);
      if (!shelf.has(id)) {
        messenger.showSnackBar(SnackBar(content: Text(tr('Preparing continuous OCR…'))));
        final bytes = await compute(latinReadingWithCopies, [
          source.bytes,
          for (final p in copies) p.bytes,
        ]);
        if (!mounted || !identical(source, _pack)) return;
        if (!shelf.has(id)) await shelf.add(bytes);
      }
      final reading = await shelf.open(id);
      if (!mounted || !identical(source, _pack)) return;
      final link = reading.annotations
          .where((a) => a.type == 'source-line' && a.data['ref'] == source.refs[p])
          .firstOrNull;
      final ref = link == null ? null : reading.refs[reading.passageOf(link.start)];
      await openReader(context, id, ref: ref);
    } catch (e) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(explain(e))));
    } finally {
      _buildingReading = false;
    }
  }

  Future<void> _goTo() async {
    final target = await showGoToTarget(context, _pack, _controller!.current.value);
    if (target == null || !mounted) return;
    final controller = _controller!;
    if (target.end > target.start) {
      controller.setCitedRange(target.start, target.end);
      if (target.start != controller.current.value) {
        _jump(target.start);
      } else {
        _syncRouteUrl();
      }
      if (_wide) {
        final commentaries = [for (final c in controller.requestedCommentaries) c.id];
        _show(
          Detail.range(
            _pack,
            target.start,
            target.end,
            commentaryIds: commentaries.isEmpty ? null : commentaries,
          ),
        );
      }
    } else {
      controller.clearCitedRange();
      _jump(target.start);
      if (target.token case final token?) {
        final word = PassageTokenAnchor.capture(_pack, token);
        if (word != null) {
          setState(() {
            _wordAnchor = word;
            _tokenReveal = TokenReveal(token);
          });
        }
      }
    }
  }

  Future<void> _toggleBookmark() async {
    final shelf = _shelf!;
    final passage = _controller!.current.value;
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
    SingleActivator(LogicalKeyboardKey.bracketLeft, alt: true): _NarrowPanelIntent(),
    SingleActivator(LogicalKeyboardKey.bracketRight, alt: true): _WidenPanelIntent(),
    SingleActivator(LogicalKeyboardKey.escape): _CloseDetailIntent(),
  };

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final shelf = ShelfScope.of(context);
    final view = _view;
    final beside = view == ReadingView.text ? null : controller.beside;
    final translations = [
      for (final p in [_pack, ...controller.comparedIn(view)])
        if (Shelf.isMachine(p.info.id)) p,
    ];
    final extraColumns = view == ReadingView.columns ? controller.extraColumns : const <Pack>[];
    final anchor = controller.anchor;
    final packs = shelf.packs;
    if (!identical(packs, _citationsPacks)) {
      _citationsPacks = packs;
      _hasCitationPeers = hasCitationPeers(shelf, _info);
      _canCollate = canCollate(shelf, _pack);
      final libKey = _hasCitationPeers ? [for (final p in packs) p.id].join('\x00') : '';
      if (libKey != _citationsLibraryKey) {
        _citationsLibraryKey = libKey;
        _citationsCache.clear();
        _citationsPending.clear();
      }
    }
    final list = RepaintBoundary(
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth != 0) return false;
          if (notification is ScrollStartNotification) {
            _scrollUpdates = 0;
            _settleTimer?.cancel();
            _settleTimer = null;
            _selectionDelegate.setScrolling(true);
          } else if (notification is ScrollUpdateNotification) {
            _scrollUpdates++;
          } else if (notification is ScrollEndNotification) {
            _selectionDelegate.setScrolling(false);
            if (_scrollUpdates <= 1) {
              // Discrete mouse-wheel notch: debounce settle work so continuous
              // wheel scrolling stays single-frame without ReaderBar/study churn.
              _settleTimer?.cancel();
              _settleTimer = Timer(const Duration(milliseconds: 120), () {
                _settleTimer = null;
                if (!mounted) return;
                _track();
                controller.settleStudy();
                _savePlaceDebounced();
              });
            } else {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _track();
                controller.settleStudy();
                _savePlaceDebounced();
              });
            }
          }
          return false;
        },
        child: SelectionArea(
          child: SelectionContainer(
            delegate: _selectionDelegate,
            child: Builder(
              builder: (listContext) {
                final rowStyle = _RowStyle(
                  context: listContext,
                  shelf: shelf,
                  pack: _pack,
                  view: view,
                  beside: beside,
                  extraColumns: extraColumns,
                  selectionRegistrar: SelectionContainer.maybeOf(listContext),
                );
                return MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    onTapUp: _onListTapUp,
                    child: CustomScrollView(
                      key: _listKey,
                      controller: _scroll,
                      center: _anchorKey,
                      scrollCacheExtent: ScrollCacheExtent.pixels(
                        view == ReadingView.words ? 160 : 200,
                      ),
                      slivers: [
                        SliverList.builder(
                          addAutomaticKeepAlives: false,
                          addSemanticIndexes: false,
                          itemCount: anchor,
                          itemBuilder: (_, i) =>
                              _row(anchor - 1 - i, view, rowStyle, beside, extraColumns),
                        ),
                        SliverList.builder(
                          key: _anchorKey,
                          addAutomaticKeepAlives: false,
                          addSemanticIndexes: false,
                          itemCount: _pack.passageCount - anchor,
                          itemBuilder: (_, i) =>
                              _row(anchor + i, view, rowStyle, beside, extraColumns),
                        ),
                        // Made only when somebody comes near the end.
                        SliverList.builder(
                          addAutomaticKeepAlives: false,
                          addSemanticIndexes: false,
                          itemCount: 1,
                          itemBuilder: (_, _) => _NextBook(_info),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 80)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    final compared = controller.comparedIn(view);
    String? currentRef() {
      final p = controller.detail?.pack == _pack
          ? controller.detail!.passage
          : controller.current.value;
      return p >= 0 && p < _pack.refs.length ? _pack.refs[p] : null;
    }

    void openStatistics() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DeferredPage(
            load: _statistics_page.loadLibrary,
            builder: (_) => _statistics_page.StatisticsPage(pack: _pack),
          ),
        ),
      ),
    );
    void openCorpusGraph() {
      final navigator = Navigator.of(context);
      final forStore = storeBuild || shelf.forStore;
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => DeferredPage(
              load: _corpus_graph_page.loadLibrary,
              builder: (_) => _corpus_graph_page.CorpusGraphPage(
                forStore: forStore,
                pack: _pack,
                library: shelf.has(_pack.info.id) ? shelf : null,
                service: !shelf.offlineOnly && shelf.service?.missing == null
                    ? shelf.service
                    : null,
                initialRef: currentRef(),
                onOpenRef: (ref) {
                  navigator.pop();
                  final target = _pack.findExact(ref) ?? _pack.find(ref).firstOrNull;
                  if (target != null) _jump(target);
                },
              ),
            ),
          ),
        ),
      );
    }

    void openCitations() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => CitationsPage(pack: _pack, onJump: _jump),
        ),
      ),
    );
    void openCollate() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DeferredPage(
            load: _collation_page.loadLibrary,
            builder: (_) => _collation_page.CollationPage(
              pack: _pack,
              initialWitnessId: beside?.info.id,
              onJump: _jump,
            ),
          ),
        ),
      ),
    );
    void openScreen() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ScreenPage(pack: _pack, onJump: _jump),
        ),
      ),
    );
    void openExport() => unawaited(
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ExportPage(_info))),
    );
    void openProofread() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DeferredPage(
            load: _proofread_page.loadLibrary,
            builder: (_) => _proofread_page.ProofreadPage(
              pack: _pack,
              initialPassage: controller.current.value,
              onJump: _jump,
            ),
          ),
        ),
      ),
    );
    void openContribute() => unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ContributePage(pack: _pack, sourcePack: beside),
        ),
      ),
    );
    Future<void> saveSession() async {
      final activeCompared = [for (final p in controller.comparedIn(view)) p.info.id];
      final range = controller.citedRange;
      final startRef = range == null
          ? _pack.refs[controller.current.value]
          : _pack.refs[range.start];
      final endRef = range == null ? null : _pack.refs[range.end];
      final defaultName = [
        _info.shownTitle,
        for (final p in controller.comparedIn(view)) p.info.shownTitle,
        shownRef(startRef, _info.references),
      ].join(' · ');
      await showSaveSessionDialog(
        context,
        primaryId: _info.id,
        defaultName: defaultName,
        comparedIds: activeCompared,
        ref: startRef,
        endRef: endRef,
        view: view,
      );
    }

    Future<void> updateActiveSession(StudySession active) async {
      final activeCompared = [for (final p in controller.comparedIn(view)) p.info.id];
      final range = controller.citedRange;
      final startRef = range == null
          ? _pack.refs[controller.current.value]
          : _pack.refs[range.start];
      final endRef = range == null ? null : _pack.refs[range.end];
      await shelf.sessions.saveSession(
        active.copyWith(
          primaryId: _info.id,
          comparedIds: List.unmodifiable(activeCompared),
          ref: startRef,
          endRef: endRef,
          view: view,
        ),
      );
      shelf.notices.say(tr('Session "{0}" updated', [active.name]));
    }

    final activeSession = shelf.sessions.activeSessionId == null
        ? null
        : shelf.sessions.sessionById(shelf.sessions.activeSessionId!);

    final canCite = _hasCitationPeers;
    final canCol = _canCollate;
    final scanOpen =
        _folios.isNotEmpty && (_showScan ?? (_wide && !_folios.any((f) => f.imageUrl != null)));
    final linkingProgress = beside == null || view == ReadingView.text
        ? null
        : shelf.progress.linking(_info.id, beside.info.id);
    final initialLinkingProgress = beside == null || view == ReadingView.text
        ? null
        : shelf.linking[(_info.id, beside.info.id)];
    final views = _ViewBar(
      pack: _pack,
      view: view,
      compared: compared,
      others: _others,
      suggestedEditions: () => controller.suggestedEditions,
      progress: linkingProgress,
      initialProgress: initialLinkingProgress,
      onNextReview: () async {
        final start = controller.current.value;
        final limits = shelf.scoreLimits;
        bool active() =>
            mounted &&
            controller == _controller &&
            controller.current.value == start &&
            view == _view &&
            limits == shelf.scoreLimits &&
            compared.firstOrNull == controller.comparedIn(view).firstOrNull;
        final next = await nextReviewPassage(_pack, compared, start, limits, active);
        if (!active()) return;
        if (next == null) {
          shelf.notices.say(tr('No flagged words in this view.'));
        } else if (next == start) {
          shelf.notices.say(tr('Only this passage has flagged words.'));
        } else {
          _jump(next);
        }
      },
      onView: _showAs,
      onBeside: _showBeside,
      onToggleBible: _toggleBibleColumn,
      onInstall: _installAndCompareEdition,
      onDownload: (id) => unawaited(_downloadBeside(id)),
      onGoTo: _goTo,
      onTranslate: _translate,
      onMore: _chooseBeside,
      onStates: _chooseState,
      onLink: _linkWords,
      onChooseAligner: _chooseAligner,
      onCancelLink: beside == null ? null : () => shelf.cancelLinking(_info.id, beside.info.id),
      inTitle: _viewsInTitle,
    );
    final asideShown = _wide && (!scanOpen || MediaQuery.sizeOf(context).width >= 1200);
    void toggleScan() => setState(() => _showScan = !(_showScan ?? _wide));
    void recite() {
      if (shelf.offlineOnly) {
        shelf.notices.say(tr('Offline-only mode is enabled'));
        return;
      }
      setState(() => _recitation = !_recitation);
    }

    void listen() {
      if (_recitation) setState(() => _recitation = false);
      final here = controller.current.value;
      final columns = [(_pack, here)];
      for (final book in compared) {
        final part = partBeside(_pack, here, book).firstOrNull;
        if (part != null) columns.add((book, book.passageOf(part.from)));
      }
      showDialog<void>(context: context, builder: (_) => ReadAloud(columns));
    }

    final languageInBar = _wideFor(600);
    final menu = _ReaderMenu(
      () => [
        [
          if (isQuran(_pack) && !languageInBar) (Icons.headphones, tr('Quran recitation'), recite),
          if (supportsReading && !languageInBar)
            (Icons.volume_up_outlined, tr('Read aloud'), listen),
          if (_pack.passageCount > 0 && hasLatinLines(_pack))
            (
              Icons.menu_book,
              tr('Open continuous OCR (local copy)'),
              () => unawaited(_openContinuous()),
            ),
          if (_readingVersionPattern.hasMatch(_info.id) && _pack.annotations.isNotEmpty)
            if (_pack.annotations.first.data['source'] case final id? when shelf.has(id))
              (
                Icons.view_list,
                tr('Open original lines'),
                () => unawaited(openReader(context, id, ref: _pack.refs[controller.current.value])),
              ),
          (Icons.bookmarks_outlined, tr('Reading workspaces'), _workspaces),
          if (_pack.hasLayer('lemma')) ...[
            (
              Icons.school_outlined,
              tr('Learn vocabulary'),
              () => unawaited(
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => LearnPage(initialPack: _pack))),
              ),
            ),
            (
              Icons.color_lens_outlined,
              shelf.learningOverlay ? tr('Hide vocabulary mastery') : tr('Show vocabulary mastery'),
              () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await shelf.toggleLearningOverlay();
                  if (mounted && shelf.learningOverlay) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          tr(
                            'Vocabulary: green mastered, blue declared, amber learning, grey unknown, unmarked unanalysed. Tap for status.',
                          ),
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) messenger.showSnackBar(SnackBar(content: Text(explain(e))));
                }
              },
            ),
          ],
          if (_info.references == 'bible' && _pack.passageCount > 0)
            if (athanasiusLinks[_pack.refs[controller.current.value]] case final links?)
              (
                Icons.history_edu,
                'Athanasius · NPNF II.4 (${links.length})',
                () async {
                  final pack = _pack;
                  final verse = pack.refs[controller.current.value];
                  final ref = await showDialog<String>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('Athanasius · $verse'),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final (work, target, preview) in links)
                              ListTile(
                                title: Text('$work · $target'),
                                subtitle: Text(preview),
                                onTap: () => Navigator.pop(context, target),
                              ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(tr('Close')),
                        ),
                      ],
                    ),
                  );
                  if (!context.mounted || ref == null || !identical(pack, _pack)) return;
                  await openReader(context, 'church.npnf2-04', ref: ref);
                },
              ),
          if (_info.id == 'church.npnf2-14')
            (
              Icons.menu_book,
              tr('Seven ecumenical councils'),
              () async {
                final pack = _pack;
                final target = await showCouncilGuide(context, (ref) {
                  return pack.find(ref).where((p) => pack.refs[p] == ref).firstOrNull;
                });
                if (!mounted || target == null || !identical(pack, _pack)) return;
                _jump(target);
              },
            ),
          if (const {'bible', 'plain'}.contains(_info.references) && _pack.passageCount > 0)
            (
              Icons.calendar_today,
              tr('Reading plan'),
              () async {
                final pack = _pack;
                final ref = await showReadingPlan(context, shelf, pack);
                if (!mounted || ref == null || !identical(pack, _pack)) return;
                final target = pack.find(ref).where((p) => pack.refs[p] == ref).firstOrNull;
                if (target != null) _jump(target);
              },
            ),
          (
            Icons.topic_outlined,
            tr('Comparative reading topics'),
            () => unawaited(
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ThematicDossierPage())),
            ),
          ),
          (
            Icons.translate,
            tr('Terminology concordance'),
            () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DeferredPage(
                    load: _terminology_page.loadLibrary,
                    builder: (_) => _terminology_page.TerminologyPage(),
                  ),
                ),
              ),
            ),
          ),
          (
            Icons.analytics_outlined,
            tr('Concepts in this text'),
            () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DeferredPage(
                    load: _terminology_page.loadLibrary,
                    builder: (_) => _terminology_page.TerminologyPage(initialWorkId: _info.id),
                  ),
                ),
              ),
            ),
          ),
          if (_info.id.startsWith('sefaria.bavli.'))
            (
              Icons.link,
              tr('Copy daf link'),
              () {
                final daf = _currentDaf;
                if (daf != null) {
                  unawaited(copyDafLink(context, daf));
                }
              },
            ),
          if (_info.id == 'wlc')
            for (final israel in [false, true])
              (
                Icons.calendar_today,
                israel ? tr('Weekly portion · Israel') : tr('Weekly portion · Diaspora'),
                () {
                  final target = _pack
                      .find(weeklyPortion(DateTime.now(), israel: israel))
                      .firstOrNull;
                  if (target != null) _jump(target);
                },
              ),
          if (isQuran(_pack) || isTafsir(_pack))
            (
              Icons.history_edu,
              tr('Quran manuscript witnesses'),
              () {
                final keys = verseKeys(_pack.refs[controller.current.value]);
                if (keys.isEmpty) return;
                unawaited(
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => EiwWitnessPage(reference: keys.first)),
                  ),
                );
              },
            ),
          if (isTafsir(_pack) || isQuran(_pack))
            (
              Icons.menu_book,
              tr('Compare tafsīr'),
              () {
                final keys = verseKeys(_pack.refs[controller.current.value]);
                if (keys.isEmpty) return;
                unawaited(
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => _TafsirPage(keys, _pack)),
                  ),
                );
              },
            ),
          if (isQuran(_pack) || isTafsir(_pack) || _info.references == 'bible')
            (
              Icons.hub_outlined,
              tr('Reception workbench'),
              () {
                final keys = isQuran(_pack) || isTafsir(_pack)
                    ? verseKeys(_pack.refs[controller.current.value])
                    : const <String>[];
                unawaited(
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DeferredPage(
                        load: _reception_workbench_page.loadLibrary,
                        builder: (_) => _reception_workbench_page.ReceptionWorkbenchPage(
                          initialQuranRef: keys.isEmpty ? '' : keys.first.replaceAll('.', ':'),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (!Shelf.isMachine(_info.id))
            (Icons.translate, tr('Machine translation'), () => unawaited(_translate())),
          // Beside the text they are there already, unless something hides them.
          if (!asideShown || controller.detail != null)
            (
              Icons.auto_fix_high_outlined,
              tr('Reading aids & models…'),
              asideShown ? controller.clearDetail : _showAids,
            ),
          (
            Icons.library_books_outlined,
            tr('Translations and other editions'),
            () => unawaited(openWork(context, _info)),
          ),
          if (shelf.packs.any((p) => canSwitchEdition(_info, p)))
            (
              Icons.compare_arrows,
              tr('Switch edition at this passage'),
              () => unawaited(_switchEdition(context, shelf, _pack, controller.current.value)),
            ),
          for (final id in citedCounterpartEditions(_pack))
            if (shelf.has(id))
              (
                Icons.format_quote_outlined,
                tr('Cited passages · {0}', [
                  shelf.packs
                          .where((p) => p.id == id)
                          .map((p) => p.translator ?? p.shownTitle)
                          .firstOrNull ??
                      id,
                ]),
                () => unawaited(
                  _showCitedCounterpart(context, shelf, _pack, controller.current.value, id),
                ),
              ),
          if (counterpartEdition(_pack) case final id? when shelf.has(id))
            (
              Icons.compare_arrows,
              tr('Find a parallel passage'),
              () =>
                  unawaited(_showCounterpart(context, shelf, _pack, controller.current.value, id)),
            ),
          if (shelf.packs.any((p) => p.id != _info.id))
            (
              Icons.compare_outlined,
              tr('Compare with an installed text'),
              () => unawaited(_chooseParallelText(context, shelf, _pack, controller.current.value)),
            ),
          for (final f in _facsimiles)
            (
              Icons.photo_library_outlined,
              '${tr('Open facsimile')}: ${f.info.edition}',
              () => f.open(context),
            ),
        ],
        [
          (Icons.bar_chart_outlined, tr('Word & phrase statistics'), openStatistics),
          (Icons.hub_outlined, tr('Schema & graph'), openCorpusGraph),
          (Icons.fact_check_outlined, tr('Check text & expand edition'), openScreen),
          if (canCol) (Icons.compare_outlined, tr('Collate with witness'), openCollate),
          if (_pack.passageCount > 0)
            (
              Icons.compare_arrows,
              tr('Possible parallels'),
              () {
                final search = _EchoSearch(shelf, _pack, controller.current.value);
                unawaited(Navigator.push(context, MaterialPageRoute<void>(builder: (_) => search)));
              },
            ),
          if (_pack.passageCount > 0)
            (
              Icons.translate,
              tr('Across languages'),
              () {
                final search = _AcrossLanguages(shelf, _pack, controller.current.value);
                unawaited(Navigator.push(context, MaterialPageRoute<void>(builder: (_) => search)));
              },
            ),
          if (canCite && _pack.passageCount > 0 && canBeCited(_info))
            (
              Icons.history_edu,
              tr('Cited by'),
              () =>
                  unawaited(_showSharedCitations(context, shelf, _pack, controller.current.value)),
            ),
          if (canCite) (Icons.format_quote_outlined, tr('Inline citations'), openCitations),
        ],
        [
          (Icons.bookmark_add_outlined, tr('Save session'), () => unawaited(saveSession())),
          if (activeSession != null && activeSession.parallelRef == null)
            (
              Icons.sync,
              tr('Update active session'),
              () => unawaited(updateActiveSession(activeSession)),
            ),
          (
            Icons.layers_outlined,
            tr('Sessions and downloads'),
            () => unawaited(openSessionsPage(context)),
          ),
          (
            shelf.sessions.isFavoriteAsset(_info.id) ? Icons.star : Icons.star_border,
            shelf.sessions.isFavoriteAsset(_info.id)
                ? tr('Remove favorite')
                : tr('Mark as favorite'),
            () => unawaited(shelf.sessions.toggleFavoriteAsset(_info.id)),
          ),
        ],
        [
          (Icons.edit_document, tr('Proofread & OCR correction…'), openProofread),
          (Icons.cloud_upload_outlined, tr('Upload translation or OCR…'), openContribute),
          (Icons.save_alt, tr('Save as a file…'), openExport),
        ],
        [
          if (!languageInBar)
            (Icons.language, tr('Language of the app'), () => unawaited(chooseLanguage(context))),
          (
            Icons.settings_outlined,
            tr('Settings'),
            () => unawaited(
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              ),
            ),
          ),
        ],
      ],
    );
    final page = Column(
      children: [
        if (!_viewsInTitle) views,
        if (compared.isNotEmpty)
          _EditionSelectors(
            view: view,
            base: _info,
            compared: compared,
            others: [
              for (final other in _others)
                if (!(_info.references == 'bible' && other.references == 'commentary') &&
                    !(isQuran(_pack) && isTafsirInfo(other)))
                  other,
            ],
            downloads: () => controller.suggestedEditions,
            onChoose: _chooseColumn,
            onIndependent: (other) => unawaited(_openIndependent(other)),
            onRemove: (id) => unawaited(_toggleBibleColumn(id)),
          ),
        if (compared.any((other) => registeredEditorialAlignment(_pack, other) != null))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              tr('Shared book and chapter; estimated position within the chapter.'),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        if (controller.hasLinkNotices) _linkNoticesBanner(controller),
        if (controller.citedRange case final range?) _citedRangeBar(range),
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
              _goBack();
              return null;
            },
          ),
          _JumpForwardIntent: CallbackAction<_JumpForwardIntent>(
            onInvoke: (_) {
              _goForward();
              return null;
            },
          ),
          _NarrowPanelIntent: CallbackAction<_NarrowPanelIntent>(
            onInvoke: (_) {
              shelf.previewPanelWidth(shelf.panelWidth - 40);
              unawaited(shelf.saveSettings());
              return null;
            },
          ),
          _WidenPanelIntent: CallbackAction<_WidenPanelIntent>(
            onInvoke: (_) {
              shelf.previewPanelWidth(shelf.panelWidth + 40);
              unawaited(shelf.saveSettings());
              return null;
            },
          ),
          _CloseDetailIntent: _CloseDetailAction(
            isOpen: () => controller.detail != null,
            close: controller.clearDetail,
          ),
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Flexible(
                    flex: 2,
                    child: Tooltip(
                      message: _info.shownTitle,
                      excludeFromSemantics: true,
                      child: Text(_info.shownTitle, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Technical metadata'),
                    icon: const Icon(Icons.info_outline, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => showAbout(
                      context,
                      _info,
                      pack: _pack,
                      currentRef: currentRef(),
                      onOpenRef: (ref) {
                        final target = _pack.findExact(ref) ?? _pack.find(ref).firstOrNull;
                        if (target != null) _jump(target);
                      },
                    ),
                  ),
                  if (_viewsInTitle) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      // The controls keep their size, whatever the title has.
                      child: DefaultTextStyle.merge(
                        style: Theme.of(context).textTheme.bodyMedium,
                        child: views,
                      ),
                    ),
                  ],
                ],
              ),
              titleSpacing: 0,
              actions: [
                if (_info.id.startsWith('sefaria.bavli.'))
                  IconButton(
                    tooltip: tr('Study daf online · talmud.dev'),
                    icon: const Icon(Icons.account_tree_outlined),
                    onPressed: _studyDaf,
                  ),
                if (_scripture)
                  IconButton(
                    tooltip: tr('Study current passage'),
                    icon: const Icon(Icons.manage_search),
                    onPressed: _study,
                  ),
                if (_folios.isNotEmpty)
                  IconButton(
                    tooltip: tr('Folio scan'),
                    icon: Icon(scanOpen ? Icons.image : Icons.image_outlined),
                    onPressed: toggleScan,
                  ),
                IconButton(
                  tooltip: tr('Search in {0}', [_info.shownTitle]),
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
                if (isQuran(_pack) && languageInBar)
                  IconButton(
                    tooltip: tr('Quran recitation'),
                    icon: const Icon(Icons.headphones),
                    isSelected: _recitation,
                    onPressed: recite,
                  ),
                if (supportsReading && languageInBar)
                  IconButton(
                    tooltip: tr('Read aloud'),
                    icon: const Icon(Icons.volume_up_outlined),
                    onPressed: listen,
                  ),
                if (languageInBar) const LanguageMenu(),
                menu,
                const SizedBox(width: 4),
              ],
            ),
            bottomNavigationBar: RepaintBoundary(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_recitation && !shelf.offlineOnly && isQuran(_pack))
                    QuranAudio(
                      key: ObjectKey(controller),
                      pack: _pack,
                      current: controller.current,
                      onVerse: (at) {
                        _jump(at);
                        controller.followStudy();
                      },
                      close: () => setState(() => _recitation = false),
                    ),
                  ReaderBar(
                    pack: _pack,
                    current: controller.current,
                    machine: translations.isNotEmpty,
                    onGoTo: _goTo,
                    onJump: _jump,
                    onBack: controller.canGoBack ? _goBack : null,
                    onForward: controller.canGoForward ? _goForward : null,
                    onWarn: () => _translationDetails(translations),
                    onStatistics: openStatistics,
                  ),
                ],
              ),
            ),
            body: () {
              final scan = scanOpen
                  ? ListenableBuilder(
                      listenable: Listenable.merge([controller.current, controller.detailChanges]),
                      builder: (_, _) => FolioScanView(
                        pack: _pack,
                        pages: _folios,
                        currentPassage: controller.current.value,
                        selectedPassage: controller.detail?.passage,
                        localImages: _folioImages,
                        onAttachImage: _attachFolioImage,
                        onSelectPassage: _selectFromScan,
                        expanded: _scanOnly,
                        onExpand: () => setState(() => _scanOnly = !_scanOnly),
                        onClose: () => setState(() {
                          _showScan = false;
                          _scanOnly = false;
                        }),
                      ),
                    )
                  : null;
              if (scan != null && _scanOnly) return scan;
              if (_wide) {
                final alwaysRight = !scanOpen || MediaQuery.sizeOf(context).width >= 1200;
                Widget detailPane(Detail? currentDetail) => currentDetail == null
                    ? _aids()
                    : DetailView(
                        rememberTask: _scripture,
                        following: controller.following,
                        onFollow:
                            _scripture && currentDetail.token == null && !currentDetail.isRange
                            ? controller.following
                                  ? () => controller.selectDetail(currentDetail)
                                  : controller.followStudy
                            : null,
                        onClose: _scripture ? controller.clearDetail : null,
                        detail: currentDetail,
                        onSearch: _search,
                        onWord: (token) => _show(Detail.word(currentDetail.pack, token)),
                        onPassage: _show,
                        onCopyLink: _copyStudyLink,
                        onVisit: _reveal,
                        beside: _besideOf,
                        onLinked: () => unawaited(_controller!.renewBeside()),
                      );
                return Row(
                  children: [
                    if (scan != null) ...[Expanded(flex: 5, child: scan), const VerticalDivider()],
                    Expanded(flex: 5, child: page),
                    if (alwaysRight) ...[
                      _panelResizer(shelf),
                      RepaintBoundary(
                        child: SizedBox(
                          width: _aside,
                          child: ValueListenableBuilder<int>(
                            valueListenable: controller.detailChanges,
                            builder: (_, _, _) => detailPane(controller.detail),
                          ),
                        ),
                      ),
                    ] else
                      ValueListenableBuilder<int>(
                        valueListenable: controller.detailChanges,
                        builder: (_, _, _) {
                          final currentDetail = controller.detail;
                          if (currentDetail == null) return const SizedBox.shrink();
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _panelResizer(shelf),
                              RepaintBoundary(
                                child: SizedBox(width: _aside, child: detailPane(currentDetail)),
                              ),
                            ],
                          );
                        },
                      ),
                  ],
                );
              }
              if (scan == null) return page;
              return Column(
                children: [
                  SizedBox(height: 260, child: scan),
                  const Divider(height: 1),
                  Expanded(child: page),
                ],
              );
            }(),
          ),
        ),
      ),
    );
  }

  Widget _aids([ScrollController? controller]) => ListView(
    controller: controller,
    padding: const EdgeInsets.fromLTRB(20, 0, 16, 40),
    children: [
      if (_wide && _scripture)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.manage_search),
          title: ValueListenableBuilder<int>(
            valueListenable: _controller!.current,
            builder: (_, at, _) =>
                Text(tr('Study {0}', [shownRef(_pack.refs[at], _info.references)])),
          ),
          subtitle: Text(tr('Words, parallel editions and notes')),
          trailing: const Icon(Icons.chevron_right),
          onTap: _study,
        ),
      ReadingAids(
        _pack,
        header: !_wide
            ? null
            : Row(
                children: [
                  Icon(
                    Icons.touch_app_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Select a word or reference'),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Help'),
                    icon: const Icon(Icons.info_outline, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(tr('Reading pane')),
                        content: Text(
                          tr(
                            'Select a word for morphology, glosses and lexicons. '
                            'Select a reference for notes, variants, citations and parallel editions.',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(tr('Close')),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
        onBeside: _showBeside,
        onTranslate: _translate,
        chapterNotes: _scripture && ChapterNotes.available(_shelf!, _pack)
            ? _ChapterNotesWatcher(pack: _pack, current: _controller!.current)
            : null,
      ),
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
      builder: (_, controller) => ValueListenableBuilder(
        valueListenable: _updates,
        builder: (_, _, _) => _aids(controller),
      ),
    ),
  );

  static bool _hasCitationMarker(String s) {
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if ((c >= 0x30 && c <= 0x39) || (c >= 0x05d0 && c <= 0x05ea)) return true;
    }
    return false;
  }

  static bool _mayHaveCitation(Pack pack, int passage) {
    if (_hasCitationMarker(pack.lead(passage))) return true;
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final end = pack.end(passage);
    for (var t = pack.start(passage); t < end; t++) {
      if (_hasCitationMarker(text.value(t)) || _hasCitationMarker(after.value(t))) return true;
    }
    return false;
  }

  void _cacheCitations(int passage, List<ResolvedCitation> value) {
    if (_citationsCache.length >= _citationsCacheMax && !_citationsCache.containsKey(passage)) {
      _citationsCache.remove(_citationsCache.keys.first);
    }
    _citationsCache[passage] = value;
  }

  void _scheduleCitationsRebuild() {
    if (_citationsNotifyScheduled) return;
    _citationsNotifyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _citationsNotifyScheduled = false;
      if (mounted) setState(() {});
    });
  }

  List<ResolvedCitation> _citationsFor(int passage) {
    final shelf = _shelf;
    if (shelf == null || !_hasCitationPeers) return const [];
    final cached = _citationsCache[passage];
    if (cached != null) return cached;
    final pack = _pack;
    if (!_mayHaveCitation(pack, passage)) {
      _cacheCitations(passage, const []);
      return const [];
    }
    final found = findCitations(pack.passageText(passage));
    if (found.isEmpty) {
      _cacheCitations(passage, const []);
      return const [];
    }
    final libKey = _citationsLibraryKey;
    if (_citationsPending.add(passage)) {
      final ref = pack.refs[passage];
      final items = [for (final c in found) (passage: passage, ref: ref, citation: c)];
      unawaited(
        resolveFoundCitations(shelf, pack.info, items)
            .then((resolved) {
              if (!mounted || !identical(_pack, pack) || _citationsLibraryKey != libKey) return;
              _cacheCitations(passage, resolved);
              if (resolved.isNotEmpty) _scheduleCitationsRebuild();
            })
            .whenComplete(() => _citationsPending.remove(passage)),
      );
    }
    return const [];
  }

  String _formatRange(int start, int end) => shownRange(_pack, start, end);

  Widget _linkNoticesBanner(ReaderController controller) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final messages = <String>[
      for (final id in controller.missingCompared) tr('The text "{0}" is not installed', [id]),
      for (final other in controller.incompatibleCompared)
        tr('{0} contains none of these passages', [other.shownTitle]),
      if (controller.missingRef case final bad?) tr('"{0}" is not in this text', [bad]),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.errorContainer.withValues(alpha: 0.45),
        border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_outlined, size: 18, color: colors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              messages.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurface),
            ),
          ),
          if (controller.missingCompared.isNotEmpty)
            TextButton(
              onPressed: () => unawaited(_downloadCompared(controller.missingCompared)),
              child: Text(tr('Download')),
            ),
          IconButton(
            tooltip: tr('Close'),
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
            onPressed: controller.dismissLinkNotices,
          ),
        ],
      ),
    );
  }

  Widget _citedRangeBar(({int start, int end}) range) {
    final controller = _controller!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pack = controller.pack;
    final label = [
      _formatRange(range.start, range.end),
      ?citedPlace(pack, pack.start(range.start), pack.end(range.end)),
    ].join(' · ');
    final commentaries = [for (final c in controller.requestedCommentaries) c.id];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.35),
        border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
      ),
      child: Row(
        children: [
          Icon(Icons.format_quote_outlined, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${tr('Cited range')}: $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurface),
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.link, size: 16),
            label: Text(tr('Copy link')),
            onPressed: () => unawaited(_copyShareLink(passage: range.start, endPassage: range.end)),
          ),
          if (!_wide)
            IconButton(
              tooltip: tr('Study notes'),
              icon: const Icon(Icons.comment_outlined, size: 18),
              visualDensity: VisualDensity.compact,
              onPressed: () => _show(
                Detail.range(
                  _pack,
                  range.start,
                  range.end,
                  commentaryIds: commentaries.isEmpty ? null : commentaries,
                ),
              ),
            ),
          IconButton(
            tooltip: tr('Close'),
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
            onPressed: () {
              controller.clearCitedRange();
              if (controller.detail?.isRange ?? false) controller.clearDetail();
              _syncRouteUrl();
            },
          ),
        ],
      ),
    );
  }

  Widget _row(
    int passage,
    ReadingView view,
    _RowStyle rowStyle,
    Pack? beside,
    List<Pack> extraColumns,
  ) {
    final controller = _controller!;
    final baseMarked = controller.marked[passage];
    final reveal = _tokenReveal;
    final revealHere =
        reveal != null && reveal.token >= _pack.start(passage) && reveal.token < _pack.end(passage);
    final List<Span> marked = baseMarked == null && !revealHere
        ? const []
        : !revealHere
        ? baseMarked!
        : [...?baseMarked, (start: reveal.token, end: reveal.token + 1)];
    return _Row(
      key: ValueKey(passage),
      rows: _rows,
      layoutCache: _layoutCache,
      rowStyle: rowStyle,
      controller: controller,
      pack: _pack,
      passage: passage,
      view: view,
      beside: beside,
      extraColumns: extraColumns,
      marked: marked,
      reveal: reveal,
      inRange: controller.isInCitedRange(passage),
      citations: _citationsFor(passage),
      onCitation: (c) => unawaited(openReader(context, c.targetPackId, ref: c.targetRef)),
      onWord: (pack, token) => _show(Detail.word(pack, token)),
      onPassage: () => _show(Detail.passage(_pack, passage)),
    );
  }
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

/// Defers registering scrolling rows with [SelectionArea] while scrolling with
/// no active selection, and caches per-flush bounding rects relative to the
/// scroll view so [compareOrder] avoids repeated root transform walks.
class _ReaderSelectionDelegate extends StaticSelectionContainerDelegate {
  _ReaderSelectionDelegate(this._ancestor);

  final RenderObject? Function() _ancestor;
  final _pendingAdd = <Selectable>{};
  final _rectCache = <Selectable, Rect>{};
  Timer? _flushTimer;
  bool _scrolling = false;

  void setScrolling(bool scrolling) {
    if (scrolling) {
      _flushTimer?.cancel();
      _flushTimer = null;
      _scrolling = true;
      return;
    }
    if (!_scrolling) return;
    // Mouse wheels fire ScrollStart/ScrollEnd on every notch; debounce the
    // flush so continuous wheel scrolling or back-to-back drags avoid repeated
    // sorting and remove churn.
    _flushTimer?.cancel();
    _flushTimer = Timer(const Duration(milliseconds: 350), () {
      _flushTimer = null;
      _scrolling = false;
      _flushPending();
    });
  }

  void _flushPending() {
    if (_pendingAdd.isEmpty) return;
    final pending = _pendingAdd.toList(growable: false);
    _pendingAdd.clear();
    for (final s in pending) {
      super.add(s);
    }
  }

  @override
  void add(Selectable selectable) {
    if (_scrolling && value.status == SelectionStatus.none) {
      _pendingAdd.add(selectable);
      return;
    }
    super.add(selectable);
  }

  @override
  void remove(Selectable selectable) {
    if (_pendingAdd.remove(selectable)) return;
    _rectCache.remove(selectable);
    super.remove(selectable);
  }

  @override
  SelectionResult dispatchSelectionEvent(SelectionEvent event) {
    if (event is ClearSelectionEvent && value.status == SelectionStatus.none) {
      return SelectionResult.none;
    }
    _flushTimer?.cancel();
    _flushTimer = null;
    _scrolling = false;
    if (_pendingAdd.isNotEmpty) _flushPending();
    return super.dispatchSelectionEvent(event);
  }

  @override
  void didChangeSelectables() {
    _rectCache.clear();
    super.didChangeSelectables();
  }

  Rect _rectOf(Selectable s) => _rectCache.putIfAbsent(s, () {
    final boxes = s.boundingBoxes;
    var rect = boxes.first;
    for (var i = 1; i < boxes.length; i++) {
      rect = rect.expandToInclude(boxes[i]);
    }
    final root = _ancestor();
    final ancestor = root != null && root.attached ? root : null;
    return MatrixUtils.transformRect(s.getTransformTo(ancestor), rect);
  });

  static const _verticalThreshold = 0.01;

  @override
  Comparator<Selectable> get compareOrder => (a, b) {
    final ra = _rectOf(a), rb = _rectOf(b);
    if (!((ra.top - rb.top < _verticalThreshold && ra.bottom - rb.bottom > -_verticalThreshold) ||
        (rb.top - ra.top < _verticalThreshold && rb.bottom - ra.bottom > -_verticalThreshold))) {
      return ra.top < rb.top ? -1 : 1;
    }
    return ra.left < rb.left
        ? -1
        : ra.left > rb.left
        ? 1
        : 0;
  };

  @override
  void dispose() {
    _flushTimer?.cancel();
    _pendingAdd.clear();
    _rectCache.clear();
    super.dispose();
  }
}

/// Rebuilds [ChapterNotes] only when the active chapter changes rather than on
/// every single verse scrolled past the top of the viewport.
class _ChapterNotesWatcher extends StatefulWidget {
  const _ChapterNotesWatcher({required this.pack, required this.current});

  final Pack pack;
  final ValueListenable<int> current;

  @override
  State<_ChapterNotesWatcher> createState() => _ChapterNotesWatcherState();
}

class _ChapterNotesWatcherState extends State<_ChapterNotesWatcher> {
  late String _chapter = _chapterOf(widget.pack, widget.current.value);
  late int _passage = widget.current.value;

  static String _chapterOf(Pack pack, int passage) {
    final ref = pack.refs[passage];
    final dot = ref.lastIndexOf('.');
    return dot < 0 ? ref : ref.substring(0, dot);
  }

  void _onChanged() {
    final next = widget.current.value;
    final chapter = _chapterOf(widget.pack, next);
    if (chapter == _chapter) return;
    setState(() {
      _chapter = chapter;
      _passage = next;
    });
  }

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(_ChapterNotesWatcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current) {
      oldWidget.current.removeListener(_onChanged);
      widget.current.addListener(_onChanged);
    }
    if (!identical(oldWidget.pack, widget.pack) || oldWidget.current != widget.current) {
      _passage = widget.current.value;
      _chapter = _chapterOf(widget.pack, _passage);
    }
  }

  @override
  void dispose() {
    widget.current.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChapterNotes(widget.pack, _passage);
}

class _NarrowPanelIntent extends Intent {
  const _NarrowPanelIntent();
}

class _WidenPanelIntent extends Intent {
  const _WidenPanelIntent();
}
