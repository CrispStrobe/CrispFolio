part of '../reader_page.dart';

/// A link to an independent pair must resolve both original references.
/// Downloading the second text rebuilds this view through the shelf.
class _ReopenPanes extends StatelessWidget {
  const _ReopenPanes({
    required this.source,
    required this.targetId,
    required this.sourceRef,
    required this.targetRef,
    this.sessionId,
    this.matching,
  });

  final Pack source;
  final String targetId, sourceRef, targetRef;
  final String? sessionId;
  final ({MeaningSearchModel? model})? matching;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    if (!shelf.has(targetId)) {
      return _MissingText(targetId, ref: targetRef, compared: const []);
    }
    return FutureBuilder<Pack>(
      key: ValueKey(targetId),
      future: () async {
        final target = await shelf.open(targetId);
        await shelf.hydrateStandoff(source, target);
        return target;
      }(),
      builder: (context, snapshot) {
        final target = snapshot.data;
        if (target == null) {
          return Scaffold(
            appBar: AppBar(),
            body: snapshot.hasError
                ? Message(explain(snapshot.error!), icon: Icons.error_outline)
                : const Center(child: CircularProgressIndicator()),
          );
        }
        final left = source.find(sourceRef);
        final right = target.find(targetRef);
        if (left.length != 1 ||
            right.length != 1 ||
            source.refs[left.single] != sourceRef ||
            target.refs[right.single] != targetRef) {
          return Scaffold(
            appBar: AppBar(),
            body: Message(tr('The saved passage no longer matches this edition.')),
          );
        }
        return ParallelPanesPage(
          key: ValueKey((source, target, sourceRef, targetRef, sessionId)),
          source: source,
          target: target,
          sourcePassage: left.single,
          targetPassage: right.single,
          sessionId: sessionId,
          matching: matching,
        );
      },
    );
  }
}

/// Two independent, lazily built lists. Optional synchronized reading follows
/// the last user-driven pane, using the visible word at a fixed reading line.
/// Programmatic jumps never drive the other pane.
class ParallelPanesPage extends StatefulWidget {
  const ParallelPanesPage({
    super.key,
    required this.source,
    required this.target,
    required this.sourcePassage,
    required this.targetPassage,
    this.refinement,
    this.sessionId,
    this.matching,
  });

  final Pack source, target;
  final int sourcePassage, targetPassage;
  final ParallelRefinement? refinement;
  final String? sessionId;
  final ({MeaningSearchModel? model})? matching;

  @override
  State<ParallelPanesPage> createState() => _ParallelPanesPageState();
}

class _ParallelPanesPageState extends State<ParallelPanesPage> {
  late final _packs = [widget.source, widget.target];
  late final _indices = [
    ParallelScrollIndex(widget.source, widget.target),
    ParallelScrollIndex(widget.target, widget.source),
  ];
  late final _positions = [widget.sourcePassage, widget.targetPassage];
  late final _canMatch = !standTogether(widget.source, widget.target);
  late final _anchors = [..._positions];
  late final _tokens = <int?>[
    for (var i = 0; i < 2; i++)
      if (_packs[i].start(_positions[i]) < _packs[i].end(_positions[i]))
        _packs[i].start(_positions[i])
      else
        null,
  ];
  final _jumps = [0, 0];
  final _paneKeys = [GlobalKey<_ParallelPaneState>(), GlobalKey<_ParallelPaneState>()];
  bool _locked = false, _tempIndependent = false, _continuous = false, _estimated = false;
  bool _matching = false;
  int _driver = 0;
  String? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ShelfScope.read(context).hydrateStandoff(widget.source, widget.target));
      if (widget.matching case (:final model)) unawaited(_matchSentences(model));
    });
  }

  Future<void> _matchSentences(MeaningSearchModel? model) async {
    final shelf = ShelfScope.read(context);
    final source = widget.source, target = widget.target;
    final pair = (source.info.id, target.info.id);
    if (_matching || shelf.linking.containsKey(pair)) return;
    setState(() => _matching = true);
    try {
      if (model != null && !shelf.installedModels.contains(model.id)) {
        await shelf.notices.during(
          tr('Downloading: {0}', [trMessage(model.title)]),
          shelf.getModel(model),
          progress: () => shelf.modelDownloads[model.id],
          onCancel: () => shelf.cancelModelDownload(model.id),
        );
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        if (!shelf.installedModels.contains(model.id)) return;
      }
      final id = await shelf.notices.during(
        tr('Matching {0}. You can go on reading.', [target.info.shownTitle]),
        shelf.linkWords(pair.$1, pair.$2, semantic: model, autoSemantic: false),
        progress: () => shelf.linking[pair],
        onCancel: () => shelf.cancelLinking(pair.$1, pair.$2),
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true || !shelf.has(id)) return;
      final matched = await shelf.open(id);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final at = _positions.first;
      if (!standTogether(source, matched) || partBeside(source, at, matched).isEmpty) {
        shelf.notices.say(
          tr('No unique corresponding passage in this edition.'),
          kind: NoticeKind.warning,
        );
        return;
      }
      if (matched.info.notes.any((n) => n.startsWith(matchDoubt))) {
        shelf.notices.say(
          tr('Not all sentences of {0} could be matched with certainty.', [target.info.shownTitle]),
          kind: NoticeKind.warning,
        );
      }
      final ref = source.refs[at], compared = [id];
      shelf.views[pair.$1] = ReadingView.columns;
      shelf.beside[pair.$1] = id;
      unawaited(
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(
            settings: RouteSettings(
              name: readerRouteName(pair.$1, compared: compared, ref: ref),
            ),
            builder: (_) => ReaderPage(id: pair.$1, compared: compared, ref: ref),
          ),
        ),
      );
    } on CancelledException {
      // These editions can continue to be read independently.
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _matching = false);
    }
  }

  bool get _syncActive => _locked && !_tempIndependent;

  Future<void> _replaceEdition(String column, String choice) async {
    final shelf = ShelfScope.read(context);
    final index = _packs.indexWhere((p) => p.info.id == column);
    if (index < 0) return;
    final id = choice.startsWith(_downloadPrefix)
        ? choice.substring(_downloadPrefix.length)
        : choice;
    if (id == column) return;
    if (!shelf.has(id)) {
      final offer = (await knownText(shelf, id))?.$2;
      if (offer == null || !mounted) return;
      await getEntry(shelf, offer.entry);
    }
    if (!mounted || !shelf.has(id)) return;
    final kept = _packs[1 - index];
    final next = await shelf.open(id);
    if (!mounted || next.passageCount == 0) return;
    var unchanged = _positions[1 - index];
    int replacement;
    if (id == kept.info.id) {
      replacement = unchanged;
      unchanged = _positions[index];
    } else {
      await shelf.prepareStandoff(kept, next);
      if (!mounted) return;
      final aligned = partBeside(kept, unchanged, next).firstOrNull;
      final saved = shelf.places[id];
      replacement = aligned != null
          ? next.passageOf(aligned.from)
          : saved == null
          ? 0
          : next.find(saved).firstOrNull ?? 0;
    }
    final remaining = id == kept.info.id ? _packs[index] : kept;
    final left = index == 0 ? next : remaining;
    final right = index == 0 ? remaining : next;
    final leftRef = left.refs[index == 0 ? replacement : unchanged];
    final rightRef = right.refs[index == 0 ? unchanged : replacement];
    await openReader(
      context,
      left.info.id,
      compared: [right.info.id],
      ref: leftRef,
      parallelRef: rightRef,
    );
  }

  void _setLocked(bool value) {
    setState(() {
      _locked = value;
      if (!value) _tempIndependent = false;
      _notice = null;
      if (_syncActive) {
        _follow(_driver);
        _paneKeys[_driver].currentState?.reportNow();
      } else {
        _paneKeys[1 - _driver].currentState?.cancelFollow();
      }
    });
  }

  void _setTempIndependent(bool value) {
    if (!_locked) return;
    setState(() {
      _tempIndependent = value;
      if (value) {
        _notice = null;
        _paneKeys[1 - _driver].currentState?.cancelFollow();
      } else {
        _follow(_driver);
        _paneKeys[_driver].currentState?.reportNow();
      }
    });
  }

  static const _parallelShortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.keyL, alt: true): _ToggleParallelSyncIntent(),
    SingleActivator(LogicalKeyboardKey.keyP, alt: true): _ToggleTempIndependentIntent(),
  };

  void _jump(int side, int passage, int? token) {
    _positions[side] = passage;
    _tokens[side] = token;
    if (!(_paneKeys[side].currentState?.canReveal(passage) ?? false)) {
      _anchors[side] = passage;
    }
    _jumps[side]++;
  }

  void _follow(int side) {
    final pack = _packs[side], target = _packs[1 - side];
    final passage = _positions[side];
    final shelf = ShelfScope.of(context);
    final hit = _indices[side].at(
      passage,
      _tokens[side],
      saved: shelf.parallelHistory.saved(pack, passage, target),
      refinement: widget.refinement,
      reverse: side == 1,
      allowEstimated: _estimated,
    );
    if (hit == null) {
      _notice = tr(
        isSourceRecensionPair(pack.info, target.info)
            ? 'No source-paired line in this recension.'
            : 'No supported counterpart at this position.',
      );
      return;
    }
    _notice = switch (hit.method) {
      'standoff-editorial' => tr('Synchronized by stand-off editorial alignment.'),
      'standoff-automatic' => tr(
        'Synchronized by automatic stand-off alignment. Not independently verified.',
      ),
      'word' => tr('Synchronized by stored word link. Not independently verified.'),
      'saved' => tr('Synchronized by saved passage link.'),
      'refined' || 'sentence' => tr('Synchronized by proposed sentence match.'),
      'chapter' => tr('Estimated position within corresponding chapter.'),
      'estimated' => tr('Estimated position from paragraph alignment. Not independently verified.'),
      'source-ref' => tr('Same source reference. The wording may differ.'),
      'recension-ref' => tr('Source-paired lines from different recensions.'),
      'lexical-ref' => tr('Same reference and similar Hebrew wording. Please check the passage.'),
      'review-candidate' => tr('Possible parallel passage from a limited review.'),
      _ => tr('Synchronized by editorial position.'),
    };
    final other = 1 - side;
    if (_positions[other] != hit.passage || _tokens[other] != hit.token) {
      _jump(other, hit.passage, hit.token);
    }
  }

  void _observed(int side, int passage, int? token) {
    if (!mounted || (_syncActive && _driver != side)) return;
    if (_positions[side] == passage && _tokens[side] == token) return;
    setState(() {
      _positions[side] = passage;
      _tokens[side] = token;
      if (_syncActive) _follow(side);
    });
  }

  late String? _savedId = widget.sessionId;

  StudySession? _savedPair() {
    final store = ShelfScope.read(context).sessions;
    final id = _savedId;
    if (id == null || id != store.activeSessionId) return null;
    final session = store.sessionById(id);
    return session != null &&
            session.parallelRef != null &&
            session.primaryId == _packs.first.info.id &&
            session.comparedIds.single == _packs.last.info.id
        ? session
        : null;
  }

  Future<void> _saveOrShare(String action) async {
    final shelf = ShelfScope.read(context);
    final first = _packs.first.info, second = _packs.last.info;
    final left = _packs.first.refs[_positions.first];
    final right = _packs.last.refs[_positions.last];
    final positions = {first.id: left, second.id: right};
    try {
      if (action == 'copy') {
        final route = readerRouteName(
          first.id,
          compared: [second.id],
          ref: left,
          parallelRef: right,
        );
        await Clipboard.setData(ClipboardData(text: route));
        if (mounted) shelf.notices.say(tr('Link copied'));
      } else if (action == 'update') {
        final session = _savedPair();
        if (session == null) return;
        await shelf.sessions.saveSession(session.copyWith(ref: left, paneRefs: positions));
        if (mounted) shelf.notices.say(tr('Session "{0}" updated', [session.name]));
      } else {
        final saved = await showSaveSessionDialog(
          context,
          primaryId: first.id,
          comparedIds: [second.id],
          ref: left,
          paneRefs: positions,
          defaultName: '${first.shownTitle} · ${second.shownTitle}',
        );
        if (mounted && saved != null) setState(() => _savedId = saved.id);
      }
    } on Exception catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: _parallelShortcuts,
    child: Actions(
      actions: {
        _ToggleParallelSyncIntent: CallbackAction<_ToggleParallelSyncIntent>(
          onInvoke: (_) {
            _setLocked(!_locked);
            return null;
          },
        ),
        _ToggleTempIndependentIntent: CallbackAction<_ToggleTempIndependentIntent>(
          onInvoke: (_) {
            _setTempIndependent(!_tempIndependent);
            return null;
          },
        ),
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
          bottomNavigationBar: const StatusBar(),
          appBar: AppBar(
            title: Text(tr('Independent parallel panes')),
            actions: [
              if (_canMatch)
                IconButton(
                  tooltip: tr('Match the sentences'),
                  icon: const Icon(Icons.compare_arrows),
                  onPressed: _matching
                      ? null
                      : () {
                          final shelf = ShelfScope.read(context);
                          final model = alignmentModel(
                            shelf.installedModels,
                            widget.source,
                            widget.target,
                            fast: shelf.linksFast,
                          );
                          unawaited(_matchSentences(model));
                        },
                ),
              PopupMenuButton<String>(
                tooltip: tr('Save or share both panes'),
                icon: const Icon(Icons.bookmark_add_outlined),
                onSelected: (action) => unawaited(_saveOrShare(action)),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'save', child: Text(tr('Save session'))),
                  if (_savedPair() != null)
                    PopupMenuItem(value: 'update', child: Text(tr('Update active session'))),
                  PopupMenuItem(value: 'copy', child: Text(tr('Copy link'))),
                ],
              ),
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
                _EditionSelectors(
                  view: ReadingView.columns,
                  base: widget.source.info,
                  compared: [widget.target],
                  others: [
                    for (final p in ShelfScope.of(context).packs)
                      if (isParallelCandidate(widget.source.info, p)) p,
                  ],
                  downloads: () => const [],
                  onChoose: (column, selection) => unawaited(_replaceEdition(column, selection)),
                ),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        key: const ValueKey('parallel-sync-switch'),
                        dense: true,
                        title: Text(
                          _continuous
                              ? tr('Follow visible words while scrolling')
                              : tr('Synchronize after scrolling'),
                        ),
                        subtitle: Text(
                          _tempIndependent
                              ? tr(
                                  'Linked scrolling paused temporarily — each pane scrolls independently.',
                                )
                              : _notice ?? tr('Each pane can scroll independently.'),
                        ),
                        value: _locked,
                        onChanged: _setLocked,
                      ),
                    ),
                    if (_locked) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: FilterChip(
                          key: const ValueKey('parallel-temp-independent'),
                          label: Text(tr('Independent scroll')),
                          selected: _tempIndependent,
                          onSelected: _setTempIndependent,
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: tr('Scroll options'),
                        icon: const Icon(Icons.tune),
                        onSelected: (choice) => setState(() {
                          if (choice == 'estimated') {
                            _estimated = !_estimated;
                          } else {
                            _continuous = choice == 'continuous';
                          }
                          if (_syncActive) {
                            _follow(_driver);
                            _paneKeys[_driver].currentState?.reportNow();
                          }
                        }),
                        itemBuilder: (_) => [
                          CheckedPopupMenuItem(
                            value: 'settled',
                            checked: !_continuous,
                            child: Text(tr('Synchronize after scrolling')),
                          ),
                          CheckedPopupMenuItem(
                            value: 'continuous',
                            checked: _continuous,
                            child: Text(tr('Follow visible words while scrolling')),
                          ),
                          const PopupMenuDivider(),
                          CheckedPopupMenuItem(
                            value: 'estimated',
                            checked: _estimated,
                            child: Text(tr('Allow estimated paragraph alignment')),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final panes = [
                        for (var i = 0; i < 2; i++)
                          Expanded(
                            child: _ParallelPane(
                              key: _paneKeys[i],
                              pack: _packs[i],
                              anchor: _anchors[i],
                              passage: _positions[i],
                              token: _tokens[i],
                              jump: _jumps[i],
                              continuous: _syncActive && _continuous,
                              onDrive: () {
                                if (_driver != i && _syncActive) {
                                  _paneKeys[_driver].currentState?.cancelFollow();
                                }
                                _driver = i;
                              },
                              onObserved: (passage, token) => _observed(i, passage, token),
                              onJump: (passage) => setState(() {
                                _driver = i;
                                final pack = _packs[i];
                                _jump(
                                  i,
                                  passage,
                                  pack.start(passage) < pack.end(passage)
                                      ? pack.start(passage)
                                      : null,
                                );
                                if (_syncActive) _follow(i);
                              }),
                              witness: _packs[1 - i],
                            ),
                          ),
                      ];
                      return constraints.maxWidth >= 700
                          ? Row(
                              children: [panes.first, const VerticalDivider(width: 1), panes.last],
                            )
                          : Column(children: [panes.first, const Divider(height: 1), panes.last]);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ToggleParallelSyncIntent extends Intent {
  const _ToggleParallelSyncIntent();
}

class _ToggleTempIndependentIntent extends Intent {
  const _ToggleTempIndependentIntent();
}

class _ParallelPane extends StatefulWidget {
  const _ParallelPane({
    super.key,
    required this.pack,
    required this.anchor,
    required this.passage,
    required this.jump,
    required this.token,
    required this.continuous,
    required this.onDrive,
    required this.onObserved,
    required this.onJump,
    required this.witness,
  });

  final Pack pack, witness;
  final int anchor, passage, jump;
  final int? token;
  final bool continuous;
  final VoidCallback onDrive;
  final void Function(int passage, int? token) onObserved;
  final ValueChanged<int> onJump;

  @override
  State<_ParallelPane> createState() => _ParallelPaneState();
}

class _ParallelPaneState extends State<_ParallelPane> {
  static const _readingLine = .14;
  static const _maxPassageTextCache = 256;
  final _scroll = ScrollController();
  final _center = GlobalKey(), _viewport = GlobalKey();
  final _rows = <int, GlobalKey>{}, _texts = <int, GlobalKey>{};
  final _offsets = <int, PassageTextOffsets>{};
  final _passageTexts = <int, String>{};
  bool _user = false, _programmatic = false;
  int _interaction = 0;
  Timer? _reportTimer;

  bool canReveal(int passage) {
    final row = _rows[passage]?.currentContext?.findRenderObject();
    return row is RenderBox && row.attached && row.hasSize;
  }

  void _afterFrame(VoidCallback callback) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) callback();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didUpdateWidget(covariant _ParallelPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pack, widget.pack)) {
      _rows.clear();
      _texts.clear();
      _offsets.clear();
      _passageTexts.clear();
    }
    if (oldWidget.continuous && !widget.continuous) {
      _reportTimer?.cancel();
      _reportTimer = null;
    }
    if (oldWidget.jump == widget.jump) return;
    _user = false;
    _reportTimer?.cancel();
    _reportTimer = null;
    final reset = oldWidget.anchor != widget.anchor || !canReveal(widget.passage);
    if (oldWidget.anchor != widget.anchor) {
      _rows.clear();
      _texts.clear();
      _offsets.clear();
      _passageTexts.clear();
    }
    final serial = widget.jump, interaction = ++_interaction;
    bool current() => widget.jump == serial && _interaction == interaction && _scroll.hasClients;
    _afterFrame(() {
      if (!current()) return;
      if (reset) {
        _jumpTo(0);
        // The centered sliver may need one layout after resetting the scroll
        // offset before its word has a render box.
        _afterFrame(() {
          if (current()) _reveal();
        });
      } else {
        _reveal();
      }
    });
  }

  @override
  void dispose() {
    _reportTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  PassageTextOffsets _textOf(int p) =>
      _offsets.putIfAbsent(p, () => PassageTextOffsets(widget.pack, p));

  RenderParagraph? _paragraph(int passage) {
    RenderParagraph? found;
    void visit(Element e) {
      if (found != null) return;
      final render = e.renderObject;
      if (render is RenderParagraph && render.attached && render.hasSize) {
        found = render;
        return;
      }
      e.visitChildren(visit);
    }

    if (_texts[passage]?.currentContext case final Element element) visit(element);
    return found;
  }

  String _passageText(int p) {
    if (_offsets[p] case final cached?) return cached.text;
    final existing = _passageTexts[p];
    if (existing != null) return existing;
    if (_passageTexts.length >= _maxPassageTextCache) _prune();
    if (_passageTexts.length >= _maxPassageTextCache) {
      _passageTexts.remove(_passageTexts.keys.first);
    }
    return _passageTexts[p] = widget.pack.passageText(p);
  }

  void _prune() {
    List<int>? stale;
    for (final entry in _rows.entries) {
      if (entry.value.currentContext == null) {
        (stale ??= <int>[]).add(entry.key);
      }
    }
    if (stale == null) return;
    for (final p in stale) {
      _rows.remove(p);
      _texts.remove(p);
      _offsets.remove(p);
      _passageTexts.remove(p);
    }
  }

  void reportNow() => _queueReport(immediately: true);

  void cancelFollow() {
    _interaction++;
    _reportTimer?.cancel();
    _reportTimer = null;
  }

  void _jumpTo(double offset) {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions || !offset.isFinite) return;
    final position = _scroll.position;
    final next = offset.clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    if ((position.pixels - next).abs() < .5) return;
    _programmatic = true;
    try {
      _scroll.jumpTo(next);
    } finally {
      _programmatic = false;
    }
  }

  void _reveal() {
    _prune();
    final p = widget.passage, token = widget.token;
    final paragraph = _paragraph(p);
    final span = token == null ? null : _textOf(p).forToken(token);
    if (paragraph != null && span != null) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: span.start, extentOffset: span.end),
      );
      final rects = [for (final box in boxes) box.toRect()]..sort((a, b) => a.top.compareTo(b.top));
      final viewport = RenderAbstractViewport.maybeOf(paragraph);
      if (rects.isNotEmpty && viewport != null) {
        _jumpTo(viewport.getOffsetToReveal(paragraph, _readingLine, rect: rects.first).offset);
        return;
      }
    }
    // A reference alone does not establish a word position.
    final row = _rows[p]?.currentContext?.findRenderObject();
    if (row is RenderBox && row.attached && row.hasSize) {
      final viewport = RenderAbstractViewport.maybeOf(row);
      if (viewport != null) {
        _jumpTo(
          viewport
              .getOffsetToReveal(row, _readingLine, rect: Rect.fromLTWH(0, 0, row.size.width, 1))
              .offset,
        );
      }
    }
  }

  void _report() {
    final viewport = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.attached || !viewport.hasSize) return;
    final line = viewport.size.height * _readingLine;
    int? first, lastVisible;
    for (final entry in _rows.entries) {
      final row = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (row == null || !row.attached || !row.hasSize) continue;
      final top = row.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final bottom = top + row.size.height;
      if (bottom > 0 &&
          top < viewport.size.height &&
          (lastVisible == null || entry.key > lastVisible)) {
        lastVisible = entry.key;
      }
      if (bottom > line && top < viewport.size.height && (first == null || entry.key < first)) {
        first = entry.key;
      }
    }
    _prune();
    first ??= lastVisible;
    if (first == null) return;
    int? token;
    final paragraph = _paragraph(first);
    final offsets = _textOf(first);
    if (paragraph != null && paragraph.size.height > 0) {
      final top = paragraph.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final y = (line - top).clamp(0, math.max(0, paragraph.size.height - .5)).toDouble();
      // Both edges support RTL and mixed-direction lines. The earlier logical
      // offset is the reading position, not a fraction of a paragraph.
      final left = paragraph.getPositionForOffset(Offset(0, y)).offset;
      final right = paragraph.getPositionForOffset(Offset(paragraph.size.width, y)).offset;
      token = offsets.atOffset(math.min(left, right))?.token;
    }
    widget.onObserved(first, token);
  }

  void _queueReport({bool immediately = false}) {
    if (immediately) {
      _reportTimer?.cancel();
      _reportTimer = null;
    } else if (_reportTimer != null) {
      return;
    }
    final serial = widget.jump, interaction = _interaction;
    void report() {
      _reportTimer = null;
      _afterFrame(() {
        if (widget.jump == serial && _interaction == interaction) _report();
      });
    }

    // Bound the work during fast drags, wheel scrolling and ballistic movement.
    if (immediately) {
      report();
    } else {
      _reportTimer = Timer(const Duration(milliseconds: 80), report);
    }
  }

  bool _onScroll(ScrollNotification event) {
    if (event.depth != 0 || _programmatic) return false;
    if (event is ScrollStartNotification && event.dragDetails != null ||
        event is ScrollUpdateNotification && event.dragDetails != null ||
        event is UserScrollNotification && event.direction != ScrollDirection.idle) {
      if (!_user) {
        _user = true;
        _interaction++;
        widget.onDrive();
      }
    }
    if (_user && event is ScrollUpdateNotification && widget.continuous) _queueReport();
    if (event is ScrollEndNotification && _user) {
      _user = false;
      _queueReport(immediately: true);
    }
    return false;
  }

  Widget _row(int p) => Padding(
    key: _rows.putIfAbsent(p, () => GlobalKey()),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          [
            widget.pack.refs[p],
            ...{
              for (final mark in widget.pack.pagesIn(widget.pack.start(p), widget.pack.end(p)))
                if (mark.data['printed_folio'] ?? mark.data['n'] case final label?
                    when label.isNotEmpty)
                  label,
            },
          ].join(' · '),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 4),
        Text(
          _passageText(p),
          key: _texts.putIfAbsent(p, () => GlobalKey()),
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
              onSelected: (choice) {
                if (choice == 'citations') {
                  unawaited(
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => CitationsPage(pack: widget.pack, onJump: widget.onJump),
                      ),
                    ),
                  );
                } else {
                  unawaited(
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => collation_page.CollationPage(
                          pack: widget.pack,
                          initialWitnessId: widget.witness.info.id,
                          onJump: widget.onJump,
                        ),
                      ),
                    ),
                  );
                }
              },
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
                openReader(
                  context,
                  widget.pack.info.id,
                  ref: widget.pack.refs[widget.passage],
                  word: widget.token == null
                      ? null
                      : PassageTokenAnchor.capture(widget.pack, widget.token!),
                ),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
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
