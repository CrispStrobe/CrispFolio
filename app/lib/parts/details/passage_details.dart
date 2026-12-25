part of '../details.dart';

class _PassageDetails extends StatefulWidget {
  const _PassageDetails(this.detail, {required this.onWord});

  final Detail detail;
  final void Function(int token) onWord;

  @override
  State<_PassageDetails> createState() => _PassageDetailsState();
}

class _PassageDetailsState extends State<_PassageDetails> {
  late final Shelf _shelf = ShelfScope.of(context);
  late final Pack _pack = widget.detail.pack;
  late final String _ref = _pack.refs[widget.detail.passage];
  bool _words = false;

  /// Asked for only when the reader wants them, since it goes to the internet.
  Future<Json>? _manuscripts;

  late final bool _hasManuscripts =
      _bible &&
      _pack.info.language == 'grc' &&
      manuscriptBooks.containsKey(_ref.split('.').first) &&
      manuscriptsAddress(_ref) != null;

  bool get _bible => _pack.info.references == 'bible';

  /// Verse numbers depend on the edition.
  late final Json _counted = {'numbering': _pack.info.numbering ?? 'original'};

  late final Future<List<Json>> _notes = () async {
    if (!_bible || verseCode(_ref) == null) return const <Json>[];
    if (!_shelf.packs.any((p) => p.references == 'commentary')) return const <Json>[];
    return ((await runCommand(_shelf, 'notes', {'ref': _ref, ..._counted}))['notes'] as List)
        .cast<Json>();
  }();

  late final Future<List<Json>> _editions = () async {
    if (!_bible) return const <Json>[];
    final all =
        ((await runCommand(_shelf, 'compare', {'ref': _ref, ..._counted}))['editions'] as List)
            .cast<Json>();
    return [
      for (final e in all)
        // A machine translation has its own place on the page.
        if (e['id'] != _pack.info.id && !Shelf.isMachine(e['id'] as String)) e,
    ];
  }();

  /// What machines have made of the notes of this passage, by their number.
  late final Future<Map<int, List<String>>> _translated = () async {
    final out = <int, List<String>>{}, id = _pack.info.id;
    for (final p in _shelf.packs) {
      if (p.id != machineId(id, p.language)) continue;
      final machine = await _shelf.open(p.id);
      for (final at in machine.find(_ref)) {
        for (final a in machine.annotationsOf(at)) {
          final n = int.tryParse(a.data[noteOf] ?? '');
          if (n != null && a.type == 'note') (out[n] ??= []).add(a.data['text'] ?? '');
        }
      }
    }
    return out;
  }();

  String get _quotation =>
      '${_pack.passageText(widget.detail.passage)}\n'
      '(${shownRef(_ref, _pack.info.references)}, ${_pack.info.shownEdition ?? _pack.info.shownTitle})';

  Future<void> _copy() async {
    final notices = ShelfScope.of(context).notices;
    await Clipboard.setData(ClipboardData(text: _quotation));
    notices.say(tr('Copied with its reference'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final passage = widget.detail.passage;
    final from = _pack.start(passage), to = _pack.end(passage);
    final page = from < to ? _pack.page(from) : null;
    final mark = ShelfScope.of(context).markAt(info.id, _ref);
    final annotations = [
      for (final a in _pack.annotationsOf(passage))
        if (_noteTitles.containsKey(a.type)) a,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(shownRef(_ref, info.references), style: theme.textTheme.titleLarge),
            ),
            IconButton(
              tooltip: mark == null ? tr('Mark this place') : tr('Remove the bookmark'),
              icon: Icon(mark == null ? Icons.bookmark_add_outlined : Icons.bookmark),
              onPressed: () => mark == null
                  ? _shelf.setMark(Mark.at(_pack, passage))
                  : removeMark(context, mark),
            ),
            IconButton(
              tooltip: mark?.note.isEmpty ?? true ? tr('Write a note') : tr('Change the note'),
              icon: const Icon(Icons.edit_note),
              onPressed: () => editNote(context, mark ?? Mark.at(_pack, passage)),
            ),
            if (canShareText)
              Builder(
                builder: (context) => IconButton(
                  tooltip: tr('Share with reference'),
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () {
                    final box = context.findRenderObject()! as RenderBox;
                    shareText(_quotation, from: box.localToGlobal(Offset.zero) & box.size);
                  },
                ),
              ),
            IconButton(
              tooltip: tr('Copy with reference'),
              icon: const Icon(Icons.copy_outlined),
              onPressed: _copy,
            ),
          ],
        ),
        if (page != null) Text(tr('Page {0}', [page]), style: theme.textTheme.bodySmall),
        if (mark != null && mark.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SelectableText(mark.note, style: theme.textTheme.bodyLarge),
          ),
        QuickTranslation(_pack, passage),
        for (final a in annotations) _annotation(context, a),
        Later<List<Json>>(
          _editions,
          explain: explain,
          (editions) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in editions) ...[
                SectionTitle(e['title'] as String),
                _edition(context, e),
              ],
            ],
          ),
        ),
        Later<List<Json>>(
          _notes,
          explain: explain,
          (notes) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (notes.isNotEmpty) SectionTitle(tr('Study notes')),
              for (final n in notes) ...[
                SelectableText(
                  n['text'] as String,
                  style: readingStyle(context, 'en', _shelf.textSize * 0.88),
                ),
                const SizedBox(height: 14),
              ],
              for (final credit in {for (final n in notes) n['attribution'] as String})
                Credit(credit),
            ],
          ),
        ),
        if (_hasManuscripts) ..._variants(context),
        _CrossReferences(_pack, passage),
        _PassageCitations(_pack, passage),
        _CitingArticles(_pack, passage),
        if (from < to) _Similar(_pack, passage),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _words = !_words),
            child: Text(_words ? tr('Hide the words') : tr('Word by word')),
          ),
        ),
        if (_words)
          for (var t = from; t < to; t = _pack.writtenWord(t).$2) _word(context, t),
      ],
    );
  }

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
            onPressed: () => setState(() {
              _manuscripts = runCommand(_shelf, 'manuscripts', {'ref': _ref, 'witnesses': 1000});
            }),
            child: Text(tr('Ask Münster for the readings of the manuscripts')),
          ),
        ),
      ),
  ];

  Widget _edition(BuildContext context, Json e) {
    final info = _shelf.packs.firstWhere((p) => p.id == e['id']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelectableText(
          e['text'] as String,
          textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          style: readingStyle(context, info.language, _shelf.textSize * 0.95),
        ),
      ],
    );
  }

  Widget _annotation(BuildContext context, Annotation a) {
    final theme = Theme.of(context);
    final title = switch (a.type) {
      'reading' when a.data['shown'] != null => tr('Reading in the text'),
      'alternative' => switch (a.data['kind']) {
        'reg' => tr('Regular spelling'),
        'corr' => tr('Correction'),
        'expan' => tr('Expansion'),
        _ => tr('Editor'),
      },
      _ => _noteTitles[a.type]!,
    };
    final on = a.end > a.start ? _pack.text(a.start, a.end) : null;
    final details = [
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
        }.contains(d.key))
          d.value,
    ].join(', ');
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              title,
              if (on != null) tr('on "{0}"', [on]),
              if (details.isNotEmpty) details,
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          if ((a.data['text'] ?? '').isNotEmpty)
            SelectableText(
              a.data['text']!,
              style: readingStyle(context, _pack.info.language, _shelf.textSize * 0.92),
            ),
          if (a.type == 'note')
            FutureBuilder(
              future: _translated,
              builder: (context, all) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final text
                      in all.data?[notesOf(_pack, widget.detail.passage).indexOf(a)] ??
                          const <String>[]) ...[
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

  Widget _word(BuildContext context, int token) {
    final (from, to) = _pack.writtenWord(token);
    final info = _pack.info;
    final parts = [for (var t = from; t < to; t++) _pack.token(t)];
    final glosses = [for (final p in parts) ?p['gloss']?.replaceAll('.', ' ')].join(' + ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => widget.onWord(token),
      title: Text(
        parts.map((p) => p['text']).join(),
        style: readingStyle(context, info.language, _shelf.textSize),
      ),
      subtitle: glosses.isEmpty ? null : Text(glosses),
    );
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

  static String _baseWitness(String raw) => raw.replaceFirst(RegExp(r'[*CcVvSs]\w*$'), '');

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
            SelectableText(text, style: readingStyle(context, 'grc', widget.textSize * 0.92)),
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
          SelectableText(v['text'] as String, style: readingStyle(context, 'grc', textSize * 0.95)),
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
