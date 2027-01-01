part of '../details.dart';

enum _StudyTask { all, words, compare, notes, readings, related }

/// Show the first compatible contextual candidate. Opening the token gives
/// the alternatives. Supplied grammar and editorial lemmas take precedence.
String? _latinPreview(Pack pack, int token) {
  if (familyOf(pack.info.language) != 'latin') return null;
  final part = pack.token(token);
  if (part['morph'] != null) return null;
  final pos = part['pos'], lemma = part['lemma'];
  final estimated = part['guess'] != null || isGuessed(pack.info);
  for (final reading in latinStudyReadingsAt(pack, token)) {
    if (!estimated) {
      if (pos != null && reading.pos != wordClassOf(pos)) continue;
      if (lemma != null && fold(reading.lemma, 'la') != fold(lemma, 'la')) continue;
    }
    final features = explainFeatures(reading.features);
    return [
      if (lemma != reading.lemma) reading.lemma,
      trGrammar(explainWordClass(reading.pos)),
      if (features.isNotEmpty) trGrammar(features),
    ].join(' · ');
  }
  return null;
}

class _PassageDetails extends StatefulWidget {
  const _PassageDetails(
    this.detail, {
    required this.items,
    this.resumeWordPassage,
    required this.onWord,
    this.onCopyLink,
    required this.task,
    required this.onTask,
  });

  final Detail detail;
  final List<ShelfItem> items;
  final int? resumeWordPassage;
  final _StudyTask task;
  final ValueChanged<_StudyTask> onTask;
  final void Function(int token) onWord;
  final VoidCallback? onCopyLink;

  @override
  State<_PassageDetails> createState() => _PassageDetailsState();
}

class _PassageDetailsState extends State<_PassageDetails> {
  late final Shelf _shelf = ShelfScope.of(context);
  Pack get _pack => widget.detail.pack;
  bool get _isRange => widget.detail.isRange;
  String get _ref => _pack.refs[widget.detail.passage];
  String get _endRef => _pack.refs[widget.detail.lastPassage];
  String get _rangeRef => _isRange ? '$_ref-$_endRef' : _ref;
  bool _words = false;
  late int _wordPassage = widget.resumeWordPassage ?? widget.detail.passage;
  VariantKind? _variantFilter;
  bool _onlyOverlapping = false;
  bool _expandAbbreviations = false;

  /// Asked for only when the reader wants them, since it goes to the internet.
  Future<Json>? _manuscripts;

  bool _hasManuscripts = false;
  bool _initialized = false;
  Future<List<Json>> _notes = SynchronousFuture(const <Json>[]);
  Future<List<Json>> _editions = SynchronousFuture(const <Json>[]);
  Future<Map<int, List<String>>> _translated = SynchronousFuture(const <int, List<String>>{});
  bool? _cachedHasOrder;
  List<Json>? _cachedVersions;
  Map<Annotation, int>? _cachedNoteIndices;

  bool get _bible => _pack.info.references == 'bible';

  static bool _sameDetail(Detail a, Detail b) =>
      identical(a.pack, b.pack) &&
      a.passage == b.passage &&
      a.endPassage == b.endPassage &&
      listEquals(a.commentaryIds, b.commentaryIds);

  void _refreshAsync(Shelf shelf) {
    _notes = _studyNotes(
      shelf,
      _pack,
      widget.detail.passage,
      widget.detail.lastPassage,
      widget.detail.commentaryIds,
    );
    _editions = _loadEditions(shelf);
    _translated = _loadTranslated(shelf);
  }

  void _syncDetail(Shelf shelf) {
    _hasManuscripts =
        !_isRange &&
        _bible &&
        _pack.info.language == 'grc' &&
        manuscriptBooks.containsKey(_ref.split('.').first) &&
        manuscriptsAddress(_ref) != null;
    _cachedHasOrder = null;
    _cachedVersions = null;
    _cachedNoteIndices = null;
    _refreshAsync(shelf);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _syncDetail(ShelfScope.of(context));
  }

  @override
  void didUpdateWidget(_PassageDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameDetail(oldWidget.detail, widget.detail)) {
      _words = false;
      _wordPassage = widget.resumeWordPassage ?? widget.detail.passage;
      _variantFilter = null;
      _onlyOverlapping = false;
      _expandAbbreviations = false;
      _manuscripts = null;
      _syncDetail(ShelfScope.read(context));
    } else if (!identical(oldWidget.items, widget.items)) {
      _refreshAsync(ShelfScope.read(context));
    }
  }

  List<Json> _ordered(List<Json> rows) => _orderedSources(_shelf, _pack, rows);

  Future<List<Json>> _loadEditions(Shelf shelf) {
    final pack = _pack;
    final detail = widget.detail;
    if (isQuran(pack)) {
      final hasOther = shelf.packs.any(
        (info) =>
            info.id != pack.info.id &&
            !Shelf.isMachine(info.id) &&
            authorGroupOf(info) == quranAuthor,
      );
      if (!hasOther) return SynchronousFuture(const <Json>[]);
      final refs = [for (var p = detail.passage; p <= detail.lastPassage; p++) pack.refs[p]];
      return () async {
        final rows = <Json>[];
        for (final info in shelf.packs) {
          if (info.id == pack.info.id ||
              Shelf.isMachine(info.id) ||
              authorGroupOf(info) != quranAuthor) {
            continue;
          }
          final other = await shelf.open(info.id);
          final verses = matchingAyahs(other, refs);
          if (verses != null) {
            rows.add({
              'id': info.id,
              'title': info.shownTitle,
              'refs': refs,
              'text': verses.map(other.passageText).join('\n'),
            });
          }
        }
        return rows;
      }();
    }
    if (!_bible) return SynchronousFuture(const <Json>[]);
    final candidates = shelf.packs.where(
      (p) => p.references == 'bible' && p.id != pack.info.id && !Shelf.isMachine(p.id),
    );
    if (candidates.isEmpty) return SynchronousFuture(const <Json>[]);
    return () async {
      final rows = <Json>[];
      for (final info in candidates) {
        final other = await openOnce(shelf, info.id);
        // Use the reader's mapping, including split verses and psalm headings.
        final found = {
          for (var p = detail.passage; p <= detail.lastPassage; p++) ...alongside(pack, p, other),
        };
        if (found.isNotEmpty) rows.add(bibleComparisonRow(other, found));
      }
      return rows;
    }();
  }

  /// What machines have made of the notes of this passage, by their number.
  Future<Map<int, List<String>>> _loadTranslated(Shelf shelf) {
    final id = _pack.info.id;
    if (_isRange || !shelf.packs.any((p) => p.id == machineId(id, p.language))) {
      return SynchronousFuture(const <int, List<String>>{});
    }
    final ref = _ref;
    return () async {
      final out = <int, List<String>>{};
      for (final p in shelf.packs) {
        if (p.id != machineId(id, p.language)) continue;
        final machine = await shelf.open(p.id);
        for (final at in machine.find(ref)) {
          for (final a in machine.annotationsOf(at)) {
            final n = int.tryParse(a.data[noteOf] ?? '');
            if (n != null && a.type == 'note') (out[n] ??= []).add(a.data['text'] ?? '');
          }
        }
      }
      return out;
    }();
  }

  String get _shownRange => shownRange(_pack, widget.detail.passage, widget.detail.lastPassage);

  String get _quotation {
    if (hasBekkerColumns(_pack) || isWrootReading(_pack.info)) {
      return EditionCitation.passages(
        _pack,
        widget.detail.passage,
        widget.detail.lastPassage,
      ).quotation;
    }
    final text = [
      for (var p = widget.detail.passage; p <= widget.detail.lastPassage; p++) _pack.passageText(p),
    ].join('\n');
    return '$text\n(${[_shownRange, _pack.info.shownEdition ?? _pack.info.shownTitle, ?_place].join(', ')})';
  }

  /// The column or the leaf of the print or the manuscript.
  String? get _place =>
      citedPlace(_pack, _pack.start(widget.detail.passage), _pack.end(widget.detail.lastPassage));

  Future<void> _copy() async {
    final notices = ShelfScope.of(context).notices;
    await Clipboard.setData(ClipboardData(text: _quotation));
    notices.say(tr('Copied with its reference'));
  }

  Future<void> _showCitationDialog(BuildContext context, int first, int last) async {
    final citation = EditionCitation.passages(_pack, first, last);
    final evidence = citation.pageEvidence;
    final notices = ShelfScope.of(context).notices;
    final kindLabel = switch (evidence.kind) {
      CitationLocationKind.editionPrintPage => tr('Edition print page'),
      CitationLocationKind.scanImage => tr('Facsimile scan / image'),
      CitationLocationKind.canonicalPassage => tr('Canonical passage'),
      CitationLocationKind.syntheticSegment => tr('Synthetic segmentation'),
    };
    final rows = <(String key, String label, String value)>[
      ('chicago-note', tr('Chicago (note)'), citation.chicagoNote),
      ('chicago-bib', tr('Chicago (bibliography)'), citation.chicagoBibliography),
      ('mla-intext', tr('MLA (in-text)'), citation.mlaInText),
      ('mla-works', tr('MLA (works cited)'), citation.mlaWorksCited),
      (
        'citation-json',
        tr('Citation (JSON)'),
        const JsonEncoder.withIndent('  ').convert(citation.toJson()),
      ),
    ];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Text(tr('Cite passage')),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    key: const ValueKey('citation-page-evidence'),
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${tr('Page evidence')}: $kindLabel'
                          '${evidence.labels.isEmpty ? '' : ' · ${evidence.labels.join(', ')}'}',
                          style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (evidence.omissionReason case final String reason) ...[
                          const SizedBox(height: 4),
                          Text(reason, style: theme.textTheme.bodySmall),
                        ],
                      ],
                    ),
                  ),
                  for (final (key, label, value) in rows) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: ValueKey('copy-$key'),
                          icon: const Icon(Icons.copy_outlined, size: 16),
                          label: Text(tr('Copy')),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: value));
                            notices.say(tr('Copied with its reference'));
                          },
                        ),
                      ],
                    ),
                    SelectableText(value, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(tr('Close')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showVariantResearchDialog(BuildContext context, int first, int last) async {
    final chosen = await showDialog<VariantPassageCandidate>(
      context: context,
      builder: (_) =>
          _VariantPassageResearchDialog(shelf: _shelf, pack: _pack, first: first, last: last),
    );
    if (chosen == null || !context.mounted) return;
    await openReader(
      context,
      chosen.editionId,
      ref: chosen.ref,
      endRef: chosen.crossesPassages ? chosen.endRef : null,
    );
  }

  Widget _vnReaderButton(
    String id,
    String ref,
    String label, {
    String? endRef,
    String? collectionName,
  }) {
    final shelf = _shelf;
    final installed = shelf.packs.where((p) => p.id == id).firstOrNull;
    final status = installed?.shownEdition;
    return TextButton.icon(
      icon: Icon(installed != null ? Icons.menu_book_outlined : Icons.download_outlined, size: 18),
      label: Text(status == null ? label : '$label · $status'),
      onPressed: shelf.downloads.containsKey(id)
          ? null
          : () async {
              try {
                if (!shelf.has(id)) {
                  // A link already identifies its collection. Avoid loading the
                  // rest of the catalogue just to offer one edition.
                  final collectionId =
                      collectionName ??
                      (id.startsWith('vetera-') || id.startsWith('neoplatonic.')
                          ? id.split('.').first
                          : id.contains('.plato-')
                          ? 'plato'
                          : 'aristotle');
                  final collection = collections.firstWhere((c) => c.id == collectionId);
                  final work = (await worksOf(collection)).where((w) => w.id == id).firstOrNull;
                  if (!mounted || work == null) return;
                  final entry = collection.entry(work);
                  if (!entry.info().licence.availableInCorpus(
                    forStore: shelf.forStore || storeBuild,
                  )) {
                    return;
                  }
                  final accepted = await showDialog<bool>(
                    context: context,
                    builder: (dialog) => AlertDialog(
                      scrollable: true,
                      title: Text(label),
                      content: SizedBox(
                        width: 460,
                        child: OfferTile(
                          entry,
                          language: true,
                          onGet: () => Navigator.pop(dialog, true),
                          onRead: () => Navigator.pop(dialog, true),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialog),
                          child: Text(tr('Cancel')),
                        ),
                      ],
                    ),
                  );
                  if (!mounted || accepted != true) return;
                  if (!shelf.has(id)) await getEntry(shelf, entry);
                }
                if (!mounted || !shelf.has(id)) return;
                final pack = await shelf.open(id);
                if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
                bool exact(String r) => pack.find(r).any((i) => pack.refs[i] == r);
                if (!exact(ref) || endRef != null && !exact(endRef)) {
                  shelf.notices.say(tr('Reference not present in the installed edition'));
                  return;
                }
                await openReader(context, id, ref: ref, endRef: endRef);
              } catch (e) {
                if (mounted) shelf.notices.say(trMessage(e.toString()));
              }
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final passage = widget.detail.passage;
    final lastPassage = widget.detail.lastPassage;
    final from = _pack.start(passage), to = _pack.end(passage);
    final page = !_isRange && from < to ? _pack.page(from) : null;
    final shelf = ShelfScope.of(context);
    final mark = _isRange ? null : shelf.markAt(info.id, _ref);
    final personal = _isRange ? personalNotes(shelf, _pack, passage, lastPassage) : <Mark>[];
    final annotations = [
      for (var p = passage; p <= lastPassage; p++)
        for (final a in _pack.annotationsOf(p))
          if (_noteTypes.contains(a.type)) a,
    ];
    final bundled = annotations.where((a) => a.type == 'note').toList();
    final scripture = _bible || isQuran(_pack);
    final vnLinks = scripture
        ? const <VeteraCommentaryLink>[]
        : veteraCommentariesAt(info.id, _ref, _endRef);
    final vnPrimary = scripture
        ? const <VeteraCommentaryLink>[]
        : veteraPrimaryLinks(info.id, _isRange ? '' : _ref);
    final ethics = scripture
        ? const <EthicsLemmaLink>[]
        : ethicsLemmaLinks(info.id, _isRange ? '' : _ref, forStore: shelf.forStore || storeBuild);
    final historical = scripture
        ? const <NeoplatonicLink>[]
        : neoplatonicLinks(info.id, _isRange ? '' : _ref, forStore: shelf.forStore || storeBuild);
    final tasks = <_StudyTask, String>{
      _StudyTask.all: tr('All'),
      if (from < _pack.end(lastPassage)) _StudyTask.words: tr('Words'),
      _StudyTask.compare: tr('Compare'),
      _StudyTask.notes: tr('Notes'),
      if (_hasManuscripts || annotations.length > bundled.length)
        _StudyTask.readings: tr('Readings'),
      if (!_isRange || from < _pack.end(lastPassage)) _StudyTask.related: tr('Related passages'),
    };
    final task = scripture && tasks.containsKey(widget.task) ? widget.task : _StudyTask.all;
    bool show(_StudyTask kind) => task == _StudyTask.all || task == kind;
    final actions = <(String, IconData, VoidCallback)>[
      if (!_isRange) ...[
        (
          mark == null ? tr('Mark this place') : tr('Remove the bookmark'),
          mark == null ? Icons.bookmark_add_outlined : Icons.bookmark,
          () => mark == null ? _shelf.setMark(Mark.at(_pack, passage)) : removeMark(context, mark),
        ),
        (
          mark?.note.isEmpty ?? true ? tr('Write a note') : tr('Change the note'),
          Icons.edit_note,
          () => editNote(context, mark ?? Mark.at(_pack, passage)),
        ),
      ],
      (tr('Copy with reference'), Icons.copy_outlined, _copy),
      (
        tr('Cite passage'),
        Icons.format_quote_outlined,
        () => _showCitationDialog(context, passage, lastPassage),
      ),
      (
        tr('Research variants'),
        Icons.find_replace_outlined,
        () => _showVariantResearchDialog(context, passage, lastPassage),
      ),
      if (widget.onCopyLink case final copy?) (tr('Copy link'), Icons.link, copy),
      if (canShareText)
        (
          tr('Share with reference'),
          Icons.share_outlined,
          () {
            final box = context.findRenderObject()! as RenderBox;
            shareText(_quotation, from: box.localToGlobal(Offset.zero) & box.size);
          },
        ),
    ];
    final header = LayoutBuilder(
      builder: (context, room) {
        // Reserve room for the reference after the pane's own controls.
        const size = 36.0;
        final slots = ((room.maxWidth - 72) / size).floor() - (scripture ? 1 : 0);
        final direct = slots >= actions.length ? actions.length : math.max(0, slots - 1);
        final title = Semantics(
          header: true,
          child: Tooltip(
            message: _shownRange,
            child: Text(
              _shownRange,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
          ),
        );
        final buttons = [
          if (scripture)
            PopupMenuButton<_StudyTask>(
              key: const ValueKey('study-filter'),
              padding: EdgeInsets.zero,
              tooltip: '${tr('Study current passage')} · ${tasks[task]}',
              icon: Icon(
                task == _StudyTask.all ? Icons.filter_list : Icons.filter_list_alt,
                color: task == _StudyTask.all ? null : theme.colorScheme.primary,
                size: 20,
              ),
              onSelected: widget.onTask,
              itemBuilder: (_) => [
                for (final entry in tasks.entries)
                  CheckedPopupMenuItem(
                    value: entry.key,
                    checked: task == entry.key,
                    child: Text(entry.value),
                  ),
              ],
            ),
          for (final (label, icon, run) in actions.take(direct))
            IconButton(
              padding: EdgeInsets.zero,
              tooltip: label,
              icon: Icon(icon, size: 19),
              onPressed: run,
            ),
          if (direct < actions.length)
            PopupMenuButton<int>(
              tooltip: tr('Passage actions'),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (index) => actions[index].$3(),
              itemBuilder: (_) => [
                for (final (i, action) in actions.indexed.skip(direct))
                  PopupMenuItem(
                    value: i,
                    child: Row(
                      children: [
                        Icon(action.$2, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(action.$1)),
                      ],
                    ),
                  ),
              ],
            ),
        ];
        final tools = [
          for (final button in buttons) SizedBox.square(dimension: size, child: button),
        ];
        if (room.maxWidth < 52 + size * tools.length) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              Wrap(children: tools),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            ...tools,
          ],
        );
      },
    );
    final focused = task != _StudyTask.all;
    final intro = <Widget>[
      if (hasBekkerColumns(_pack) || isWrootReading(info))
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.data_object, size: 18),
            label: Text(tr('Copy edition citation (JSON)')),
            onPressed: () async {
              final citation = EditionCitation.passages(_pack, passage, lastPassage);
              await Clipboard.setData(
                ClipboardData(text: const JsonEncoder.withIndent('  ').convert(citation.toJson())),
              );
              shelf.notices.say(tr('Copied with its reference'));
            },
          ),
        ),
      if (page != null && _place == null)
        Text(tr('Page {0}', [page]), style: theme.textTheme.bodySmall),
      if (_place case final place?) SelectableText(place, style: theme.textTheme.bodySmall),
      if (!_isRange && task == _StudyTask.all)
        for (final name in speakersOf(_pack, passage))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.format_quote, size: 18),
              label: Text(tr('Words of {0}, as the edition says', [name])),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SearchPage(pack: _pack, query: withSpeaker('', name)),
                ),
              ),
            ),
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudySections(
          'passage',
          [
            StudySection('personal', tr('Personal notes'), [
              if (show(_StudyTask.notes) && mark != null && mark.note.isNotEmpty) ...[
                if (scripture) SectionTitle(tr('Personal note')),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SelectableText(mark.note, style: theme.textTheme.bodyLarge),
                ),
              ],
              if (show(_StudyTask.notes) && personal.isNotEmpty) ...[
                SectionTitle(tr('Personal notes')),
                for (final note in personal)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(note.place),
                    subtitle: SelectableText(note.note),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_note),
                      tooltip: tr('Change the note'),
                      onPressed: () => editNote(context, note),
                    ),
                  ),
              ],
            ]),
            StudySection('words', tr('Words'), [
              if (task == _StudyTask.words && _bible)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(tr('Bible dictionaries')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ScriptureSources(type: 'bible-dictionaries'),
                      ),
                    ),
                  ),
                ),
              if (task == _StudyTask.words) ReadingAids.analysis(_pack),
              if (task == _StudyTask.words && scripture)
                Later<List<Json>>(_editions, explain: explain, _wordSources),
              if (task == _StudyTask.words || (!_isRange && task == _StudyTask.all))
                PassageNlp(
                  _pack,
                  _wordPassage,
                  key: ValueKey(('crispnlp', _pack, _wordPassage)),
                  onWord: widget.onWord,
                ),
              if (task == _StudyTask.words || (!_isRange && task == _StudyTask.all))
                CompareVowels(_pack, _wordPassage),
              if (_isRange && task == _StudyTask.words) ...[
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('Previous passage'),
                      icon: const Icon(Icons.chevron_left),
                      onPressed: _wordPassage > passage
                          ? () => setState(() => _wordPassage--)
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        shownRef(_pack.refs[_wordPassage], info.references),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Next passage'),
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _wordPassage < lastPassage
                          ? () => setState(() => _wordPassage++)
                          : null,
                    ),
                  ],
                ),
                for (
                  var t = _pack.start(_wordPassage);
                  t < _pack.end(_wordPassage);
                  t = _pack.writtenWord(t).$2
                )
                  _parsedWord(context, _pack, t, widget.onWord),
              ],
              // The Bible has no hexameters, and a chance finding would mislead.
              if (!_isRange &&
                  !_bible &&
                  !isQuran(_pack) &&
                  from < to &&
                  _supportsMetre(info.language))
                VerseMetre(key: ValueKey((_pack, passage)), pack: _pack, passage: passage),
              if (!_isRange && task == _StudyTask.all) QuickTranslation(_pack, passage),
              if (!_isRange && from < to && show(_StudyTask.words)) ...[
                if (!scripture)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: () => setState(() => _words = !_words),
                      child: Text(_words ? tr('Hide the words') : tr('Word by word')),
                    ),
                  ),
                if (_words || task == _StudyTask.words)
                  for (var t = from; t < to; t = _pack.writtenWord(t).$2)
                    _parsedWord(context, _pack, t, widget.onWord),
              ],
            ]),
            if (!_isRange && info.id == wrootEvidenceId && !shelf.forStore && !storeBuild)
              StudySection('wroot-index-source', tr('Read the source chunk'), [
                for (final language in const ['la', 'en'])
                  if (WrootEvidence.of(_pack).source(_ref, language) case final source?)
                    TextButton(
                      onPressed: () => openReader(context, source.id, ref: source.ref),
                      child: Text(trLanguage(language)),
                    ),
              ]),
            if (!_isRange && isWrootReading(info))
              StudySection('wroot-source-index', tr('Source citation and authority index'), [
                _WrootSources(key: ValueKey(_ref), chunk: _ref, language: info.language),
              ]),
            StudySection.lazy(
              'readings',
              tr('Readings'),
              available:
                  show(_StudyTask.readings) &&
                  (annotations.any(
                        (a) =>
                            a.type != 'note' &&
                            (a.data[ownMark] == null || a.data['shown'] == null),
                      ) ||
                      _versions.length > 1 ||
                      _hasOrder ||
                      _hasManuscripts),
              builder: () {
                final visibleReadings = [
                  for (final a in annotations)
                    if (a.type != 'note' &&
                        a.data['kind'] != damaged &&
                        // What the text has at a reading that the reader added stands in the text.
                        (a.data[ownMark] == null || a.data['shown'] == null))
                      a,
                ];
                final apparatus = [
                  for (var p = widget.detail.passage; p <= widget.detail.lastPassage; p++)
                    ...extractApparatus(_pack, p),
                ];
                final overlappingEntries = overlappingApparatus(apparatus).toSet();
                final byExact = <(String, int, int, String), ApparatusEntry>{};
                final bySpan = <(String, int, int), ApparatusEntry>{};
                for (final e in apparatus) {
                  byExact.putIfAbsent((e.type, e.start, e.end, e.reading), () => e);
                  bySpan.putIfAbsent((e.type, e.start, e.end), () => e);
                }
                ApparatusEntry? entryOf(Annotation a) =>
                    byExact[(a.type, a.start, a.end, (a.data['text'] ?? '').trim())] ??
                    bySpan[(a.type, a.start, a.end)];

                final presentKinds = <VariantKind>{
                  for (final a in visibleReadings) ?entryOf(a)?.kind,
                };
                final hasOverlapping = overlappingEntries.isNotEmpty;
                final hasExpansions = apparatus.any((e) => e.kind == VariantKind.expansion);
                final activeFilter = _variantFilter != null && presentKinds.contains(_variantFilter)
                    ? _variantFilter
                    : null;
                final onlyOverlapping = _onlyOverlapping && hasOverlapping;
                final shownReadings = [
                  for (final a in visibleReadings)
                    if ((activeFilter == null || entryOf(a)?.kind == activeFilter) &&
                        (!onlyOverlapping || overlappingEntries.contains(entryOf(a))))
                      a,
                ];
                return [
                  if (show(_StudyTask.readings)) ...[
                    if (presentKinds.length > 1 || hasOverlapping || hasExpansions)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 4),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (presentKinds.length > 1) ...[
                              FilterChip(
                                label: Text(tr('All variants')),
                                selected: activeFilter == null,
                                onSelected: (_) => setState(() => _variantFilter = null),
                              ),
                              for (final kind in VariantKind.values)
                                if (presentKinds.contains(kind))
                                  FilterChip(
                                    label: Text(_variantKindLabel(kind)),
                                    selected: activeFilter == kind,
                                    onSelected: (selected) =>
                                        setState(() => _variantFilter = selected ? kind : null),
                                  ),
                            ],
                            if (hasOverlapping)
                              FilterChip(
                                label: Text(tr('Overlapping only')),
                                selected: onlyOverlapping,
                                onSelected: (selected) =>
                                    setState(() => _onlyOverlapping = selected),
                              ),
                            if (hasExpansions)
                              FilterChip(
                                label: Text(tr('Show expanded abbreviations')),
                                selected: _expandAbbreviations,
                                onSelected: (selected) =>
                                    setState(() => _expandAbbreviations = selected),
                              ),
                          ],
                        ),
                      ),
                    if (_expandAbbreviations && hasExpansions)
                      Container(
                        margin: const EdgeInsets.only(top: 4, bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Directionality(
                          textDirection: _pack.info.rightToLeft
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          child: SelectableText(
                            [
                              for (
                                var p = widget.detail.passage;
                                p <= widget.detail.lastPassage;
                                p++
                              )
                                renderDiplomaticView(_pack, p, expandAbbreviations: true),
                            ].join('\n'),
                            style: readingStyle(context, _pack.info.language, _shelf.textSize),
                          ),
                        ),
                      ),
                    for (final a in shownReadings) _annotation(context, a),
                    if (_versions case final versions when versions.length > 1)
                      _Versions(
                        versions,
                        _pack.info.language,
                        _shelf.textSize,
                        rightToLeft: _pack.info.rightToLeft,
                        edition: _pack.passageText(widget.detail.passage),
                      ),
                    if (_hasOrder)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          icon: const Icon(Icons.low_priority, size: 18),
                          label: Text(tr('Order of the readings…')),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  OrderPage(pack: _pack, passage: widget.detail.passage),
                            ),
                          ),
                        ),
                      ),
                    // There can be dozens of them, and few readers want to see them.
                    if (annotations.where((a) => a.data['kind'] == damaged).toList()
                        case final mended when mended.isNotEmpty)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(tr('{0} places mended', ['${mended.length}'])),
                        subtitle: Text(tr('What the digital text had there before')),
                        children: [for (final a in mended) _annotation(context, a)],
                      ),
                  ],
                  if (_hasManuscripts && show(_StudyTask.readings)) ..._variants(context),
                ];
              },
            ),
            StudySection.lazy(
              'compare',
              tr('Compare'),
              available: show(_StudyTask.compare) || task == _StudyTask.compare,
              builder: () {
                final lxxDivergences = _bible && show(_StudyTask.compare)
                    ? septuagintDivergencesForRef(
                        _ref,
                        isLxx: info.numbering?.startsWith('lxx') ?? false,
                      )
                    : const <SeptuagintDivergence>[];
                return [
                  if (lxxDivergences.isNotEmpty)
                    Container(
                      key: const ValueKey('lxx-divergence-banner'),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            tr('Septuagint / Masoretic structure'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          for (final d in lxxDivergences) ...[
                            Text(
                              'MT ${d.mtRange} ↔ LXX ${d.lxxRange}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(d.summary, style: theme.textTheme.bodySmall),
                          ],
                        ],
                      ),
                    ),
                  if (_bible && show(_StudyTask.compare))
                    if (bibleDownloads(shelf, info, _ref) case final entries
                        when entries.isNotEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: Text('${tr('Texts to download')} (${entries.length})'),
                          onPressed: () async {
                            final entry = await findBibleEdition(context, entries);
                            if (entry != null && mounted) await getEntry(shelf, entry);
                          },
                        ),
                      ),
                  if (show(_StudyTask.compare))
                    Later<List<Json>>(
                      _editions,
                      explain: explain,
                      (rows) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (rows.isEmpty && task == _StudyTask.compare)
                            Message(tr('No other installed edition covers this passage.')),
                          if (rows.isNotEmpty) SectionTitle(tr('Translations and other editions')),
                          for (final (index, e) in _ordered(rows).indexed)
                            if (index < 2) ...[
                              _editionTitle(context, e, task),
                              _edition(context, e),
                            ] else
                              ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                key: ValueKey(e['id']),
                                title: _editionTitle(context, e, task),
                                children: [_edition(context, e)],
                              ),
                        ],
                      ),
                    ),
                  if (task == _StudyTask.compare) _moreSources(context, notes: false),
                ];
              },
            ),
            StudySection.lazy(
              'notes',
              tr('Notes'),
              available: show(_StudyTask.notes) || task == _StudyTask.notes,
              builder: () => [
                PassagePlaces(_pack, passage, lastPassage),
                if (task == _StudyTask.notes)
                  Wrap(
                    children: [
                      _browseNotes(context, _pack, passage),
                      _moreSources(context, notes: true),
                    ],
                  ),
                if (show(_StudyTask.notes))
                  Later<List<Json>>(
                    _notes,
                    explain: explain,
                    (notes) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (task == _StudyTask.notes &&
                            notes.isEmpty &&
                            bundled.isEmpty &&
                            personal.isEmpty &&
                            (mark?.note.isEmpty ?? true))
                          Message(tr('No notes for this passage.')),
                        if (notes.isNotEmpty || bundled.isNotEmpty) SectionTitle(tr('Study notes')),
                        for (final id in {for (final n in _ordered(notes)) n['id'] as String})
                          if (_shelf.packs.where((p) => p.id == id).firstOrNull case final source?)
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              key: ValueKey(id),
                              leading: task == _StudyTask.notes ? _preference(_shelf, id) : null,
                              title: Text(source.shownTitle),
                              subtitle: Text(
                                [trLanguage(source.language), ?source.shownEdition].join(' · '),
                              ),
                              initiallyExpanded:
                                  !scripture || widget.detail.commentaryIds != null || _isRange,
                              children: [
                                for (final n in notes.where((n) => n['id'] == id)) ...[
                                  if (_isRange || notes.length > 1 || n['ref'] != _ref)
                                    Text(
                                      shownRef(
                                        (n['ref'] as String).split('~').first,
                                        source.references,
                                      ),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  SelectableText(
                                    n['text'] as String,
                                    textDirection: directionOf(n['text'] as String),
                                    style: readingStyle(
                                      context,
                                      n['language'] as String,
                                      _shelf.textSize * 0.88,
                                    ),
                                  ),
                                  QuickTranslation.note(source, n['text'] as String),
                                  const SizedBox(height: 14),
                                ],
                                SourceCredit(source),
                              ],
                            ),
                        if (bundled.isNotEmpty)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              noteSourceOf(info.id) ?? info.shownEdition ?? info.shownTitle,
                            ),
                            subtitle: Text(tr('Included with this edition')),
                            children: [
                              for (final a in bundled) _annotation(context, a),
                              SourceCredit(info, name: tr('Notes in the text')),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            if (historical.isNotEmpty && task == _StudyTask.all)
              StudySection.lazy(
                'neoplatonic-links',
                trMessage('Proclus and the Liber de causis'),
                available: true,
                builder: () => [
                  for (final relation in NeoplatonicRelation.values)
                    if (historical.any((link) => link.relation == relation)) ...[
                      Text(
                        trMessage(switch (relation) {
                          NeoplatonicRelation.proposition => 'Parallel proposition',
                          NeoplatonicRelation.primary => 'Source correspondence',
                          NeoplatonicRelation.compare => 'Compare passages',
                          NeoplatonicRelation.excerpt =>
                            'Historical extract · provisional correspondence',
                          NeoplatonicRelation.commentary => 'Source-declared references',
                        }),
                      ),
                      for (final link in historical.where((link) => link.relation == relation))
                        _vnReaderButton(
                          link.id,
                          link.ref,
                          [
                            link.title,
                            trLanguage(link.language),
                            link.endRef == null ? link.ref : '${link.ref}–${link.endRef}',
                          ].join(' · '),
                          endRef: link.endRef,
                        ),
                    ],
                ],
              ),
            if (ethics.isNotEmpty && task == _StudyTask.all)
              StudySection.lazy(
                'ethics-lemmas',
                trMessage('Michael of Ephesus · First1K'),
                available: true,
                collapsed: true,
                builder: () => [
                  Text(trMessage('Source-declared references')),
                  for (final link in ethics)
                    _vnReaderButton(
                      link.id,
                      link.ref,
                      [
                        trMessage(link.title),
                        trLanguage(link.language),
                        link.ref,
                        if (link.language == 'grc')
                          link.printed == link.line ? link.line : '${link.printed} → ${link.line}',
                      ].join(' · '),
                      collectionName: link.collection,
                    ),
                ],
              ),
            if (vnLinks.isNotEmpty && task == _StudyTask.all)
              StudySection.lazy(
                'vn-commentaries',
                trMessage('Commentaries and apparatus'),
                available: true,
                collapsed: true,
                builder: () => [
                  Text(
                    'Vetera Novis · ${vnLinks.length} · ${trMessage('Source-declared references')}',
                  ),
                  for (final link in vnLinks)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(link.author),
                          subtitle: Text('${link.locus} · ${link.section} · Vetera Novis'),
                          trailing: const Icon(Icons.open_in_new),
                          onTap: () async {
                            if (!await launchUrl(
                                  link.url,
                                  mode: LaunchMode.externalApplication,
                                ).catchError((_) => false) &&
                                mounted) {
                              _shelf.notices.say(tr('Could not open source index. Try again'));
                            }
                          },
                        ),
                        Wrap(
                          children: [
                            if (link.greekEdition case final id?
                                when !id.startsWith('vetera-commentaries-b.') ||
                                    !shelf.forStore && !storeBuild)
                              _vnReaderButton(id, link.localRef, trLanguage('grc')),
                            if (link.englishEdition case final id?)
                              _vnReaderButton(id, link.localRef, trLanguage('en')),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            if (vnPrimary.isNotEmpty && task == _StudyTask.all)
              StudySection('vn-primary', trMessage('Source-declared references'), [
                for (final link in vnPrimary)
                  _vnReaderButton(
                    link.targetId,
                    link.firstColumn,
                    link.locus,
                    endRef: link.lastColumn,
                  ),
              ]),
            StudySection.lazy(
              'related',
              tr('Related passages'),
              available: show(_StudyTask.related) && (!_isRange || from < _pack.end(lastPassage)),
              builder: () => [
                if (!_isRange && show(_StudyTask.related)) ...[
                  _CrossReferences(_pack, passage),
                  _PassageCitations(_pack, passage),
                  _QuotationCandidates(_pack, passage),
                  _TopicLinks(_pack, passage),
                  _PhilosophicalTerms(_pack, passage),
                  _CitingArticles(_pack, passage),
                ],
                if (show(_StudyTask.related) && from < _pack.end(lastPassage))
                  _Similar(_pack, passage, lastPassage),
              ],
            ),
          ],
          header: header,
          introduction: intro,
          focused: focused,
        ),
        if (scripture)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.save_alt, size: 18),
              onPressed: _exportStudy,
              label: Text(
                widget.task == _StudyTask.words
                    ? tr('Export study with word analysis (Markdown)')
                    : tr('Export passage study (Markdown)'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _moreSources(BuildContext context, {required bool notes}) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      icon: const Icon(Icons.library_add_outlined),
      label: Text(notes ? tr('Find commentaries') : tr('Find editions')),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScriptureSources(
            type: notes ? (_bible ? 'commentaries' : 'tafsir') : (_bible ? 'bible' : 'quran'),
            exclude: _pack.info.id,
          ),
        ),
      ),
    ),
  );

  /// Whether one can say of the readings here which arose from which.
  bool get _hasOrder => _cachedHasOrder ??= () {
    final Detail(:passage, :lastPassage) = widget.detail;
    return passage == lastPassage &&
        TextStates.hasPassageVariations(_pack, passage) &&
        TextStates.of(_pack).placesIn(_pack, passage).any(hasOrder);
  }();

  /// The texts that the passage has in the manuscripts, hands and stages of which the edition tells.
  List<Json> get _versions => _cachedVersions ??= () {
    final Detail(:passage, :lastPassage) = widget.detail;
    if (passage != lastPassage || !TextStates.hasPassageVariations(_pack, passage)) {
      return const <Json>[];
    }
    final all = TextStates.of(_pack);
    return versionsJson(all, all.versionsOf(_pack, passage));
  }();

  /// Indices of bundled notes in [widget.detail.passage] for O(1) lookup.
  Map<Annotation, int> get _noteIndices => _cachedNoteIndices ??= {
    for (final (i, note) in notesOf(_pack, widget.detail.passage).indexed) note: i,
  };

  List<Widget> _variants(BuildContext context) => [
    if (_manuscripts case final asked?) ...[
      SectionTitle(tr('Readings of the manuscripts')),
      Later<Json>(
        asked,
        explain: explain,
        (found) => _Manuscripts(found, _shelf, _ref, _shelf.textSize),
      ),
    ] else
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _shelf.offlineOnly
                ? null
                : () => setState(() {
                    _manuscripts = runCommand(_shelf, 'manuscripts', {
                      'ref': _ref,
                      'witnesses': 1000,
                      'whole': 'yes',
                    });
                  }),
            child: Text(
              _shelf.offlineOnly
                  ? tr('Offline-only mode is enabled')
                  : tr('Ask Münster for the readings of the manuscripts'),
            ),
          ),
        ),
      ),
  ];

  Widget _editionTitle(BuildContext context, Json e, _StudyTask task) {
    final info = _shelf.packs.firstWhere((p) => p.id == e['id']);
    final refs = (e['refs'] as List?)?.cast<String>() ?? const <String>[];
    final title = Semantics(
      header: true,
      child: Text(e['title'] as String, style: Theme.of(context).textTheme.titleSmall),
    );
    final tools = [
      if (refs.isNotEmpty)
        IconButton(
          tooltip: tr('Inspect words in {0}', [info.shownTitle]),
          icon: const Icon(Icons.manage_search, size: 20),
          onPressed: () => _inspect(info, refs),
        ),
      if (task == _StudyTask.compare) ...[
        IconButton(
          tooltip: tr('Search in {0}', [info.shownTitle]),
          icon: const Icon(Icons.search, size: 19),
          onPressed: () async {
            try {
              final pack = await _shelf.open(info.id);
              if (context.mounted) {
                await Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => SearchPage(pack: pack)));
              }
            } catch (error) {
              if (mounted) _shelf.notices.say(explain(error), kind: NoticeKind.warning);
            }
          },
        ),
        if (refs.isNotEmpty)
          IconButton(
            tooltip: tr('Side by side'),
            icon: const Icon(Icons.view_column_outlined, size: 19),
            onPressed: () => openReader(
              context,
              _pack.info.id,
              ref: _ref,
              endRef: _isRange ? _endRef : null,
              compared: [info.id, ...?widget.detail.commentaryIds],
            ),
          ),
        _preference(_shelf, info.id),
      ],
    ];
    return LayoutBuilder(
      builder: (context, room) {
        final buttons = [for (final tool in tools) SizedBox.square(dimension: 40, child: tool)];
        if (room.maxWidth < buttons.length * 40 + MediaQuery.textScalerOf(context).scale(96)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              Wrap(children: buttons),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: title),
            ...buttons,
          ],
        );
      },
    );
  }

  Widget _edition(BuildContext context, Json e) {
    final info = _shelf.packs.firstWhere((p) => p.id == e['id']);
    final refs = (e['refs'] as List?)?.cast<String>() ?? const <String>[];
    final otherRef = refs.isEmpty
        ? null
        : refs.length == 1
        ? refs.single
        : '${refs.first}-${refs.last}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (otherRef != null && otherRef != _rangeRef)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              shownRef(otherRef, info.references),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.tertiary),
            ),
          ),
        SelectableText(
          e['text'] as String,
          textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          style: readingStyle(context, info.language, _shelf.textSize * 0.95),
        ),
        if (e['apparatus'] case final List<Object?> rows) _apparatus(info.id, rows.cast<Json>()),
      ],
    );
  }

  final _support = <String, String>{};
  Widget _apparatus(String id, List<Json> rows) {
    Iterable<String> sigla(Json row) => readingSigla((row['data'] as Json)['wit'] as String?);
    final choices = rows.expand(sigla).toSet().toList()..sort();
    final selected = _support[id];
    final shown = selected == null
        ? rows
        : rows.where((row) => sigla(row).contains(selected)).toList();
    return ExpansionTile(
      title: Text(tr('Notes and readings ({0})', [shown.length])),
      subtitle: rows.any((row) => row['kind'] == 'note') && noteSourceOf(id) != null
          ? Text('${noteSourceOf(id)} · ${tr('Included with this edition')}')
          : null,
      children: [
        if (choices.length > 1)
          Wrap(
            spacing: 6,
            children: [
              for (final siglum in choices)
                ChoiceChip(
                  label: Text(siglum),
                  selected: siglum == selected,
                  onSelected: (on) => setState(() {
                    if (on) {
                      _support[id] = siglum;
                    } else {
                      _support.remove(id);
                    }
                  }),
                ),
            ],
          ),
        for (final row in shown)
          ListTile(
            title: SelectableText(_readingDetails(row['data'] as Json)),
            subtitle: Text(row['ref'] as String),
          ),
      ],
    );
  }

  Widget _annotation(BuildContext context, Annotation a) {
    final theme = Theme.of(context);
    final title = switch (a.type) {
      'reading' when a.data['shown'] != null => tr('Reading in the text'),
      'reading' => _readingKind(a.data['kind']) ?? _noteTitles['reading']!,
      'alternative' => switch (a.data['kind']) {
        'reg' => tr('Regular spelling'),
        'corr' => tr('Correction'),
        'expan' => tr('Expansion'),
        _ => tr('Editor'),
      },
      'note' when noteSourceOf(_pack.info.id) != null => noteSourceOf(
        _pack.info.id,
      )!.split(',').first,
      'deleted' when a.data['kind'] == surplus => tr('Struck out by the editor'),
      _ => _noteTitles[a.type]!,
    };
    final on = a.end > a.start && a.type != 'tatoeba' && a.type != 'wordnet'
        ? _pack.text(a.start, a.end)
        : null;
    final details = switch (a.type) {
      'tatoeba' => [
        if ((a.data['id'] ?? '').isNotEmpty) '#${a.data['id']}',
        if ((a.data['source_id'] ?? '').isNotEmpty)
          tr('translation of #{0}', [a.data['source_id']!]),
        if ((a.data['links'] ?? '').isNotEmpty) tr('links #{0}', [a.data['links']!]),
        if ((a.data['author'] ?? '').isNotEmpty) tr('by {0}', [a.data['author']!]),
        if ((a.data['licence'] ?? '').isNotEmpty) a.data['licence']!,
      ].join(' · '),
      'wordnet' => [
        if ((a.data['ili'] ?? '').isNotEmpty) 'ILI ${a.data['ili']}',
        if ((a.data['synset'] ?? '').isNotEmpty) a.data['synset']!,
        if ((a.data['sense'] ?? '').isNotEmpty) a.data['sense']!,
        if ((a.data['licence'] ?? '').isNotEmpty) a.data['licence']!,
        if (a.data['definition_status'] == 'unreviewed') tr('Unreviewed AI-assisted definition'),
      ].join(' · '),
      _ => [
        for (final d in a.data.entries)
          if (a.type == Doubt.mark && d.key == 'why')
            for (final doubt in Doubt.parse(d.value)) trMessage(doubt.reason)
          else if (a.type == Doubt.mark && d.key == 'reason')
            trMessage(d.value)
          else if (a.type == Doubt.mark && d.key == 'conf' && double.tryParse(d.value) != null)
            '${(double.parse(d.value) * 100).round()} %'
          else if (!const {
            'text',
            'kind',
            'shown',
            'n',
            'bbox',
            'folio',
            'id',
            'region',
            noteOf,
            ...placementKeys,
          }.contains(d.key))
            a.type == 'reading' && const {'wit', 'source'}.contains(d.key)
                ? signsOf(_pack, d.value)
                : d.value,
      ].join(', '),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              title,
              // The gloss is on the verse, although it hangs on its last word.
              if (on != null && (a.type != 'note' || noteSourceOf(_pack.info.id) == null))
                tr('on "{0}"', [on]),
              if (details.isNotEmpty) details,
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          if ((a.data['text'] ?? '').isNotEmpty)
            _LongText(
              a.data['text']!,
              style: readingStyle(context, _pack.info.language, _shelf.textSize * 0.92),
            )
          else if (a.type == 'reading' &&
              !const {NoReading.missing, NoReading.unclear}.contains(a.data['kind']))
            Text(tr('left out'), style: theme.textTheme.bodyMedium),
          if (a.type == 'reading' && a.data[ownMark] != null && canEditReadings(_shelf, _pack))
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(tr('Change this reading')),
              onPressed: () => editReading(context, _pack, reading: a),
            ),
          if (a.type == 'note' && a.data['text'] != null)
            QuickTranslation.note(_pack.info, a.data['text']!),
          if (a.type == 'note')
            FutureBuilder(
              future: _translated,
              builder: (context, all) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final text in all.data?[_noteIndices[a]] ?? const <String>[]) ...[
                    const SizedBox(height: 4),
                    Text(tr('Translated by a machine'), style: theme.textTheme.bodySmall),
                    SelectableText(text, style: theme.textTheme.bodyLarge),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _exportStudy() async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    try {
      final rows = await _editions;
      if (!mounted) return;
      final entries = await _notes;
      if (!mounted) return;
      final editions = _ordered(rows), notes = _ordered(entries);
      final links = !_bible || _isRange
          ? const <CrossReferencePlace>[]
          : await crossReferencesOf(_shelf, _pack, widget.detail.passage);
      if (!mounted) return;
      final words = studyMarkdown(
        detail: widget.detail,
        includeWords: widget.task == _StudyTask.words,
        packs: _shelf.packs,
        heading: _shownRange,
        quotation: _quotation,
        editions: editions,
        notes: notes,
        links: links,
      );
      await saveFile('crispfolio-study.md', utf8.encode(words), from: origin);
    } catch (e) {
      _shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  /// Keep the reader at the translation. Resolve against the comparison's
  /// actual references, including split verses and different numbering.
  Widget _wordSources(List<Json> editions) {
    final items = {for (final item in _shelf.items) item.info.id: item};
    final actions = <Widget>[];
    for (final row in _ordered(editions)) {
      final item = items[row['id']];
      final refs = (row['refs'] as List<Object?>?)?.cast<String>();
      if (item == null || refs == null || refs.isEmpty) continue;
      final info = item.info;
      final model = _shelf.passageModel(info.language);
      final latin = familyOf(info.language) == 'latin';
      if (!latin &&
          !item.lemmas &&
          model == null &&
          !isArabic(info.language) &&
          !analysisFor(info).any(_shelf.canHold)) {
        continue;
      }
      actions.add(
        Tooltip(
          message: tr('Inspect words in {0}', [info.shownTitle]),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(info.shownTitle),
            subtitle: Text(
              [
                trLanguage(info.language),
                if (!latin && !item.lemmas && model != null) trMessage(model.title),
              ].join(' · '),
            ),
            trailing: const Icon(Icons.manage_search, size: 20),
            onTap: () => _inspect(info, refs),
          ),
        ),
      );
    }
    if (actions.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(tr('Inspect words in another edition')),
      children: actions,
    );
  }

  Future<void> _inspect(PackInfo info, List<String> refs) async {
    try {
      final pack = await _shelf.open(info.id);
      if (!mounted) return;
      final places = {for (final ref in refs) ...pack.find(ref)}.toList();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(title: Text(info.shownTitle)),
            body: ListView.builder(
              itemCount: places.length,
              itemBuilder: (context, index) {
                final p = places[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextButton(
                        onPressed: () => openReader(context, info.id, ref: pack.refs[p]),
                        child: Text(shownRef(pack.refs[p], info.references)),
                      ),
                      SelectableText(
                        pack.passageText(p),
                        textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                        style: readingStyle(context, info.language, _shelf.textSize),
                      ),
                      PassageNlp(pack, p, key: ValueKey((pack, p))),
                      for (var t = pack.start(p); t < pack.end(p); t = pack.writtenWord(t).$2)
                        _parsedWord(
                          context,
                          pack,
                          t,
                          (token) => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => Scaffold(
                                appBar: AppBar(title: Text(info.shownTitle)),
                                body: DetailView(
                                  detail: Detail.word(pack, token),
                                  onSearch: (query) => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SearchPage(pack: pack, query: query),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      SourceCredit(info),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
    } catch (e) {
      _shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Widget _parsedWord(BuildContext context, Pack pack, int token, ValueChanged<int> visit) {
    final (from, to) = pack.writtenWord(token);
    final info = pack.info;
    final parts = [for (var t = from; t < to; t++) pack.token(t)];
    final form = parts.map((p) => p['text']).join();
    final latin = parts.length == 1 ? _latinPreview(pack, from) : null;
    final generated = isGuessed(info) || parts.any((part) => part['guess'] != null);
    final lines = <String>[if (_shelf.showTransliteration) ?transliterate(form, info.language)];
    for (final (i, part) in parts.indexed) {
      final lang = part['lang'] ?? info.language;
      final raw = part['camelCandidates'];
      final forms = raw == null ? null : decodeArabicCandidates(raw);
      final reading = forms == null || forms.isEmpty || part['morph'] != null
          ? null
          : arabicReadingPreview(pack, from + i, forms).reading;
      final grammar = latin != null
          ? ''
          : reading == null
          ? readingGrammar(lang, part['pos'], part['morph'], withCode: true)
          : camelFeatures(reading, alternatives: forms);
      final line = [
        if (part['segment'] != null)
          [part['text']!.isEmpty ? '∅' : part['text'], ?part['tag']].join(' · '),
        if (reading?['diac'] case final String spelling when spelling != part['text']) spelling,
        if (reading?['lex'] case final String lemma) lemma else ?part['lemma'],
        if ((camelRoot(reading?['root']) ?? part['root']) case final root?)
          tr('Root · {0}', [root]),
        ?part['strong'],
        if (grammar.isNotEmpty) grammar,
        ?latin,
        ?part['gloss']?.replaceAll('.', ' '),
      ].join(' · ');
      if (line.isNotEmpty) lines.add(line);
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => visit(token),
      dense: true,
      trailing: generated || latin != null
          ? analysisInfo(
              context,
              [
                if (latin != null) tr('Suggested analyses for this form'),
                tr('Found by a program, not checked'),
              ].join(' · '),
            )
          : null,
      title: Text(
        form,
        textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
        style: readingStyle(context, info.language, _shelf.textSize),
      ),
      subtitle: lines.isEmpty ? null : Text(lines.join('\n')),
    );
  }
}

/// The whole text of a passage in all its versions, and who has which. The one that most have comes first. Colour shows
/// what is not as in the edition.
class _Versions extends StatelessWidget {
  const _Versions(
    this.versions,
    this.language,
    this.textSize, {
    required this.edition,
    this.rightToLeft = false,
  });

  /// What [versionsJson] gives.
  final List<Json> versions;
  final String edition, language;
  final bool rightToLeft;
  final double textSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final witnesses = {for (final v in versions) ...(v['states'] as List).cast<String>()};
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(tr('{0} texts of the whole passage', ['${versions.length}'])),
      subtitle: Text(tr('Who has which: {0} witnesses', ['${witnesses.length}'])),
      children: [
        for (final v in versions)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText.rich(
                  TextSpan(children: _marked(theme.colorScheme, edition, v['text'] as String)),
                  textDirection: rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                  style: readingStyle(context, language, textSize * 0.92),
                ),
                const SizedBox(height: 2),
                SelectableText((v['states'] as List).join(' '), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
      ],
    );
  }

  static final _whitespace = RegExp(r'\s+');
  static final _edgePunct = RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}\p{M}]+$', unicode: true);

  /// [text] with the words coloured that [edition] does not have at that place, and in grey what is not known.
  static List<TextSpan> _marked(ColorScheme colors, String edition, String text) {
    final words = text.split(' '), others = edition.split(_whitespace);
    // Two long chapters would take too long.
    final own = words.length * others.length > 250000
        ? null
        : _inBoth([...others.map(_bare)], [...words.map(_bare)]);
    var unknown = false;
    return [
      for (final (i, word) in words.indexed)
        () {
          if (word.contains('⟨')) unknown = true;
          final style = unknown
              ? TextStyle(color: colors.onSurfaceVariant)
              : own == null || own.contains(i)
              ? null
              : TextStyle(backgroundColor: colors.tertiaryContainer);
          if (word.contains('⟩')) unknown = false;
          return TextSpan(
            style: style,
            children: [
              TextSpan(
                text: word.replaceAll('⟨?', '').replaceAll('⟨…⟩', '[…]').replaceAll('⟩', ''),
              ),
              if (i + 1 < words.length) const TextSpan(text: ' '),
            ],
          );
        }(),
    ];
  }

  /// The word without marks around it, which may stand at another one.
  static String _bare(String word) => word.replaceAll(_edgePunct, '');

  /// Which of [b] are in the longest row that it has in common with [a].
  static Set<int> _inBoth(List<String> a, List<String> b) {
    final length = [for (var i = 0; i <= a.length; i++) Uint16List(b.length + 1)];
    for (var i = a.length - 1; i >= 0; i--) {
      for (var j = b.length - 1; j >= 0; j--) {
        length[i][j] = a[i] == b[j]
            ? length[i + 1][j + 1] + 1
            : math.max(length[i + 1][j], length[i][j + 1]);
      }
    }
    final out = <int>{};
    for (var i = 0, j = 0; i < a.length && j < b.length;) {
      if (a[i] == b[j]) {
        out.add(j);
        i++;
        j++;
      } else {
        length[i + 1][j] >= length[i][j + 1] ? i++ : j++;
      }
    }
    return out;
  }
}

/// Where the manuscripts differ in a verse, and which has what.
class _Manuscripts extends StatefulWidget {
  const _Manuscripts(this.found, this.shelf, this.ref, this.textSize);

  /// What the command `manuscripts` gives.
  final Json found;
  final Shelf shelf;
  final String ref;
  final double textSize;

  @override
  State<_Manuscripts> createState() => _ManuscriptsState();
}

class _ManuscriptsState extends State<_Manuscripts> {
  /// The readings of which all witnesses are shown.
  final _open = <Json>{};
  String? _selectedWitness;
  Future<Json>? _transcript;

  static final _witnessSuffix = RegExp(r'[*CcVvSs]\w*$');

  static String _baseWitness(String raw) => raw.replaceFirst(_witnessSuffix, '');

  /// Lists visible Gregory-Aland witnesses for on-demand transcription,
  /// putting papyri and majuscules before minuscules.
  List<String> _selectableWitnesses(List<Json> places) {
    const most = 12;
    final seen = <String>{};
    final early = <String>[];
    final later = <String>[];
    for (final place in places) {
      for (final r in (place['readings'] as List).cast<Json>()) {
        final all = (r['witnesses'] as List).cast<String>();
        final shown = _open.contains(r) || all.length <= most ? all : all.take(most);
        for (final raw in shown) {
          final docId = manuscriptDocId(raw);
          if (docId == null) continue;
          final base = _baseWitness(raw);
          if (!seen.add(base)) continue;
          if (docId < 30000) {
            early.add(base);
          } else {
            later.add(base);
          }
        }
      }
    }
    return [...early, ...later].take(10).toList();
  }

  void _openWitness(String witness) {
    setState(() {
      if (_selectedWitness == witness) {
        _selectedWitness = null;
        _transcript = null;
      } else {
        _selectedWitness = witness;
        _transcript = runCommand(widget.shelf, 'manuscripts', {
          'ref': widget.ref,
          'witness': witness,
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    final places = (widget.found['places'] as List).cast<Json>();
    final witnesses = _selectableWitnesses(places);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (places.isEmpty) Text(tr('Münster has no readings for this verse yet'), style: small),
        for (final place in places) ...[
          const SizedBox(height: 12),
          Text(switch (place['after']) {
            null => tr('At the beginning'),
            final word => tr('After "{0}"', [word]),
          }, style: small),
          for (final r in (place['readings'] as List).cast<Json>()) _reading(context, r),
        ],
        if (((widget.found['versions'] as List?) ?? const []).cast<Json>() case final versions
            when versions.length > 1)
          _Versions(versions, 'grc', widget.textSize, edition: widget.found['edition'] as String),
        if (witnesses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(tr('Transcription of a manuscript'), style: small),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ChoiceMenu<String?>(
              label: tr('Witness'),
              icon: Icons.history_edu_outlined,
              value: _selectedWitness,
              hint: tr('Choose a manuscript'),
              onChanged: (w) => _openWitness(w!),
              options: [for (final w in witnesses) (w, w)],
            ),
          ),
          if (_transcript case final loading? when _selectedWitness != null) ...[
            const SizedBox(height: 10),
            Later<Json>(
              loading,
              explain: explain,
              (found) => _ManuscriptTranscription(_selectedWitness!, found, widget.textSize),
            ),
          ],
        ],
        Credit(widget.found['source'] as String),
      ],
    );
  }

  Widget _reading(BuildContext context, Json r) {
    final theme = Theme.of(context).textTheme;
    final text = r['text'] as String, all = (r['witnesses'] as List).cast<String>();
    const most = 12;
    final open = _open.contains(r) || all.length <= most;
    final said = switch (r['kind']) {
      'missing' => tr('not preserved'),
      'unclear' => tr('unclear: {0}', [text]),
      _ when text.isEmpty => tr('left out'),
      'spelling' => tr('spelling'),
      'slip' => tr('slip of the pen'),
      _ => null,
    };
    final shows = text.isNotEmpty && !const {'missing', 'unclear'}.contains(r['kind']);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shows)
            SelectableText(
              text,
              style: readingStyle(context, 'grc', widget.textSize * 0.92, typed: true),
            ),
          if (said != null) Text(said, style: theme.bodyMedium),
          SelectableText(
            (open ? all : all.take(most)).join(' ').replaceFirst('..', tr('all others,')),
            style: theme.bodySmall,
          ),
          if (!open)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => setState(() => _open.add(r)),
              child: Text(tr('{0} more', [all.length - most])),
            ),
        ],
      ),
    );
  }
}

/// Shows one single manuscript's diplomatic transcription for a verse.
class _ManuscriptTranscription extends StatelessWidget {
  const _ManuscriptTranscription(this.witness, this.found, this.textSize);

  final String witness;
  final Json found;
  final double textSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final verses = (found['verses'] as List).cast<Json>();
    if (verses.isEmpty) {
      return Text(
        tr('Münster has no transcription of {0} for this verse', [witness]),
        style: theme.bodySmall,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('Manuscript {0}', [witness]), style: theme.bodySmall),
        const SizedBox(height: 4),
        for (final v in verses) ...[
          SelectableText(
            v['text'] as String,
            style: readingStyle(context, 'grc', textSize * 0.95, typed: true),
          ),
          for (final c in ((v['corrections'] as List?) ?? const []).cast<Json>())
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                tr('Correction: {0}', [
                  [
                    if ((c['orig'] as String).isEmpty) tr('left out') else c['orig'] as String,
                    '→',
                    if ((c['corr'] as String).isEmpty) tr('left out') else c['corr'] as String,
                    if (c['hand'] case final String h when h.isNotEmpty) '($h)',
                  ].join(' '),
                ]),
                style: theme.bodySmall,
              ),
            ),
        ],
      ],
    );
  }
}

bool _supportsMetre(String language) => familyOf(language) == 'latin' || _epic(language);

bool _epic(String language) => language.toLowerCase().split('-').first == 'grc';

/// Read a stored annotation first. A suggested pattern is never written back.
class VerseMetre extends StatefulWidget {
  const VerseMetre({super.key, required this.pack, required this.passage});

  final Pack pack;
  final int passage;

  @override
  State<VerseMetre> createState() => _VerseMetreState();
}

class _VerseMetreState extends State<VerseMetre> {
  bool _mixedText = false;
  bool _show = false;

  // A passage can have at most two readings. Cache misses as well, so
  // rebuilding the panel or toggling back never repeats an unsuccessful scan.
  final _readings = <bool, HexameterLineScan?>{};

  @override
  void didUpdateWidget(VerseMetre oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.pack, oldWidget.pack) || widget.passage != oldWidget.passage) {
      _readings.clear();
      _mixedText = false;
      _show = false;
    }
  }

  HexameterLineScan? _read() =>
      scanPassageMetre(widget.pack, widget.passage, mixedText: _mixedText);

  @override
  Widget build(BuildContext context) {
    final label = _epic(widget.pack.info.language)
        ? tr('Experimental Greek hexameter')
        : tr('Latin hexameter');
    final scan = _show ? _readings.putIfAbsent(_mixedText, _read) : null;
    final cuts = scan?.caesuraCandidates ?? const <CaesuraPosition>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: () => setState(() => _show = !_show),
          child: Text(_show ? tr('Hide scansion') : label),
        ),
        if (_show &&
            !widget.pack.annotationsOf(widget.passage).any((a) => a.type == scansionAnnotationType))
          FilterChip(
            label: Text(tr('Stricter prose filter')),
            selected: _mixedText,
            onSelected: (value) => setState(() => _mixedText = value),
          ),
        if (_show)
          if (scan == null || !scan.resolved)
            Text(tr('No reliable scansion for this line'))
          else ...[
            Text(
              scan.provenance == ScanProvenance.manual
                  ? tr('Manual scansion')
                  : tr('Suggested scansion'),
            ),
            SelectableText(scan.patternWithCaesura, textDirection: TextDirection.ltr),
            if (scan.caesuraFoot case final foot?) Text(tr('Caesura in foot {0}', [foot])),
            if (cuts.isNotEmpty)
              SelectableText(scan.showCaesura(cuts.first), textDirection: TextDirection.ltr),
            if (cuts.length > 1)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(tr('Other possible breaks')),
                children: [
                  for (final cut in cuts.skip(1))
                    SelectableText(scan.showCaesura(cut), textDirection: TextDirection.ltr),
                ],
              ),
            for (final e in scan.elisions) Text('${e.elidedText} ‿ ${e.followingText}'),
          ],
      ],
    );
  }
}

/// A text that shows only its beginning if it is long, until somebody wants more.
class _LongText extends StatefulWidget {
  const _LongText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_LongText> createState() => _LongTextState();
}

class _LongTextState extends State<_LongText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.text, long = text.length > 700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          long && !_open ? '${text.substring(0, cutAt(text, 500))} …' : text,
          style: widget.style,
        ),
        if (long)
          TextButton(
            onPressed: () => setState(() => _open = !_open),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(_open ? tr('Show less') : tr('Show the whole note')),
          ),
      ],
    );
  }
}

String _variantKindLabel(VariantKind kind) => switch (kind) {
  VariantKind.omission => tr('Omission'),
  VariantKind.addition => tr('Addition'),
  VariantKind.substitution => tr('Substitution'),
  VariantKind.transposition => tr('Transposition'),
  VariantKind.orthography => tr('Orthography'),
  VariantKind.expansion => tr('Expansion'),
  VariantKind.correction => tr('Correction'),
  VariantKind.lacuna => tr('Lacuna'),
  VariantKind.unclear => tr('Uncertain'),
};

/// Keep gazetteer expansions out of the running text in both reader views.
class PassagePlaces extends StatelessWidget {
  const PassagePlaces(this.pack, this.first, this.last, {super.key});

  final Pack pack;
  final int first, last;

  @override
  Widget build(BuildContext context) {
    final entries = <String>{};
    for (var p = first; p <= last; p++) {
      for (final a in pack.annotationsOf(p)) {
        if (a.type != 'place' || a.start >= a.end) continue;
        final label = a.data['text']?.trim();
        if (label == null || label.isEmpty) continue;
        final name = pack.text(a.start, a.end);
        entries.add('$name · $label');
      }
    }
    if (entries.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      leading: const Icon(Icons.place_outlined),
      title: Text(tr('Places')),
      tilePadding: EdgeInsets.zero,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: SelectableText(entry)),
      ],
    );
  }
}

class _VariantTermDraft {
  _VariantTermDraft({required String text, required this.requirement})
    : controller = TextEditingController(text: text);

  final TextEditingController controller;
  VariantTermRequirement requirement;
}

class _VariantPassageResearchDialog extends StatefulWidget {
  const _VariantPassageResearchDialog({
    required this.shelf,
    required this.pack,
    required this.first,
    required this.last,
  });

  final Shelf shelf;
  final Pack pack;
  final int first;
  final int last;

  @override
  State<_VariantPassageResearchDialog> createState() => _VariantPassageResearchDialogState();
}

class _VariantPassageResearchDialogState extends State<_VariantPassageResearchDialog> {
  final List<_VariantTermDraft> _drafts = [];
  VariantTermLayer _layer = VariantTermLayer.surface;
  VariantOrderConstraint _order = VariantOrderConstraint.unordered;
  double _minCoverage = 0.5;
  int _windowTokens = 25;
  bool _allowCrossPassage = false;
  bool _cliticAware = true;
  bool _searching = false;
  VariantSearchReport? _report;
  String? _error;

  @override
  void initState() {
    super.initState();
    final seeded = VariantPassageQuery.fromSelection(
      widget.pack,
      widget.pack.start(widget.first),
      widget.pack.end(widget.last),
      maxTerms: 6,
      requiredCount: 2,
      minCoverage: _minCoverage,
      windowTokens: _windowTokens,
      cliticAware: _cliticAware,
    );
    if (seeded.terms.isEmpty) {
      _drafts.add(_VariantTermDraft(text: '', requirement: VariantTermRequirement.required));
    } else {
      for (final term in seeded.terms) {
        _drafts.add(
          _VariantTermDraft(text: term.alternatives.join(', '), requirement: term.requirement),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.controller.dispose();
    }
    super.dispose();
  }

  void _addTerm() {
    setState(() {
      _drafts.add(_VariantTermDraft(text: '', requirement: VariantTermRequirement.optional));
    });
  }

  void _removeTerm(int index) {
    if (_drafts.length <= 1) return;
    final removed = _drafts.removeAt(index);
    removed.controller.dispose();
    setState(() {});
  }

  Future<void> _runSearch() async {
    final terms = <VariantQueryTerm>[];
    for (final draft in _drafts) {
      final alts = draft.controller.text
          .split(RegExp(r'[,|;]'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (alts.isEmpty) continue;
      terms.add(
        VariantQueryTerm(
          alternatives: alts,
          layer: _layer,
          requirement: draft.requirement,
          cliticAware: _cliticAware && _layer == VariantTermLayer.surface,
        ),
      );
    }
    if (terms.isEmpty) return;

    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final packs = <Pack>[];
      for (final info in widget.shelf.packs) {
        try {
          final opened = info.id == widget.pack.info.id
              ? widget.pack
              : await widget.shelf.open(info.id);
          if (opened.layer('text') != null && opened.passageCount > 0) {
            packs.add(opened);
          }
        } catch (_) {
          // Skip unreadable or non-text packs without blocking research.
        }
      }
      final query = VariantPassageQuery(
        terms: terms,
        minCoverage: _minCoverage,
        windowTokens: _windowTokens,
        order: _order,
        allowCrossPassage: _allowCrossPassage,
        limit: 25,
      );
      final report = searchVariantPassages(packs, query);
      if (!mounted) return;
      setState(() {
        _report = report;
        _searching = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = explain(error);
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final report = _report;
    return AlertDialog(
      title: Text(tr('Variant passage researcher')),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < _drafts.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      FilterChip(
                        key: ValueKey('variant-term-req-$i'),
                        label: Text(
                          _drafts[i].requirement == VariantTermRequirement.required
                              ? tr('Required')
                              : tr('Optional'),
                        ),
                        selected: _drafts[i].requirement == VariantTermRequirement.required,
                        onSelected: (req) => setState(() {
                          _drafts[i].requirement = req
                              ? VariantTermRequirement.required
                              : VariantTermRequirement.optional;
                        }),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: ValueKey('variant-term-input-$i'),
                          controller: _drafts[i].controller,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: tr('Alternatives (comma-separated)'),
                          ),
                        ),
                      ),
                      if (_drafts.length > 1)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => _removeTerm(i),
                        ),
                    ],
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('variant-add-term'),
                  onPressed: _addTerm,
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(tr('Add term')),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (layer, label) in [
                    (VariantTermLayer.surface, tr('Surface')),
                    (VariantTermLayer.lemma, tr('Lemma')),
                    (VariantTermLayer.root, tr('Root')),
                  ])
                    ChoiceChip(
                      key: ValueKey('variant-layer-${layer.name}'),
                      label: Text(label),
                      selected: _layer == layer,
                      onSelected: (_) => setState(() => _layer = layer),
                    ),
                  for (final (order, label) in [
                    (VariantOrderConstraint.unordered, tr('Unordered')),
                    (VariantOrderConstraint.ordered, tr('Ordered')),
                  ])
                    ChoiceChip(
                      key: ValueKey('variant-order-${order.name}'),
                      label: Text(label),
                      selected: _order == order,
                      onSelected: (_) => setState(() => _order = order),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final cov in [0.5, 0.75, 1.0])
                    ChoiceChip(
                      key: ValueKey('variant-cov-${(cov * 100).round()}'),
                      label: Text('${tr('Min coverage')} ${(cov * 100).round()}%'),
                      selected: _minCoverage == cov,
                      onSelected: (_) => setState(() => _minCoverage = cov),
                    ),
                  for (final win in [10, 25, 50])
                    ChoiceChip(
                      key: ValueKey('variant-win-$win'),
                      label: Text('${tr('Window')} $win'),
                      selected: _windowTokens == win,
                      onSelected: (_) => setState(() => _windowTokens = win),
                    ),
                  FilterChip(
                    key: const ValueKey('variant-cross-passage'),
                    label: Text(tr('Cross-passage')),
                    selected: _allowCrossPassage,
                    onSelected: (v) => setState(() => _allowCrossPassage = v),
                  ),
                  FilterChip(
                    key: const ValueKey('variant-clitic-aware'),
                    label: Text(tr('Clitic-aware')),
                    selected: _cliticAware,
                    onSelected: (v) => setState(() => _cliticAware = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  key: const ValueKey('variant-run-search'),
                  onPressed: _searching ? null : _runSearch,
                  icon: _searching
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search, size: 18),
                  label: Text(tr('Search variants')),
                ),
              ),
              if (_error case final String err) ...[
                const SizedBox(height: 8),
                Text(err, style: TextStyle(color: theme.colorScheme.error)),
              ],
              if (report != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey('variant-candidate-notice'),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tr(
                      'Retrieval candidates (unreviewed) — not proven textual variants or dependence.',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                for (final warning in report.warnings)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      warning,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
                if (report.candidates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      tr('No matching candidate passages.'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  for (var i = 0; i < report.candidates.length; i++) ...[
                    const SizedBox(height: 10),
                    _buildCandidateCard(context, report.candidates[i], i),
                  ],
              ],
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Close')))],
    );
  }

  Widget _buildCandidateCard(BuildContext context, VariantPassageCandidate hit, int index) {
    final theme = Theme.of(context);
    final refLabel = hit.crossesPassages ? '${hit.ref}–${hit.endRef}' : hit.ref;
    return Card(
      key: ValueKey('variant-candidate-$index'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${hit.editionTitle} · $refLabel',
                    style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Chip(
                  label: Text('${tr('Candidate')} · ${(hit.score * 100).round()}%'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              hit.excerpt,
              textDirection: isArabic(hit.language) ? TextDirection.rtl : TextDirection.ltr,
              style: readingStyle(context, hit.language, widget.shelf.textSize * 0.9),
            ),
            const SizedBox(height: 4),
            Text(
              '${hit.explanation} · [${hit.startToken}..${hit.endToken})',
              style: theme.textTheme.bodySmall,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: ValueKey('variant-open-$index'),
                onPressed: () => Navigator.of(context).pop(hit),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(tr('Open passage')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
