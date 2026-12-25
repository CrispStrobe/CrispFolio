part of '../details.dart';

class _WordDetails extends StatefulWidget {
  const _WordDetails(this.detail, {required this.onSearch, required this.onWord});

  final Detail detail;
  final void Function(String query) onSearch;
  final void Function(int token) onWord;

  @override
  State<_WordDetails> createState() => _WordDetailsState();
}

class _WordDetailsState extends State<_WordDetails> {
  late final Shelf _shelf = ShelfScope.of(context);
  late final Pack _pack = widget.detail.pack;
  late final List<Map<String, String>> _parts = [
    for (var t = widget.detail.word!.$2; t < widget.detail.word!.$3; t++) _pack.token(t),
  ];
  late Future<List<Json>> _entries = _lookUp();
  late int _dictionaries = _shelf.packs.length;

  /// Whether a dictionary for this language is installed.
  bool get _served => _shelf.packs.any(
    (p) => p.references == 'lexicon' && servesLanguage(p.language, _pack.info.language),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = ShelfScope.of(context).packs.length;
    if (now != _dictionaries) _entries = _lookUp();
    _dictionaries = now;
  }

  Future<List<Json>> _lookUp() async {
    final found = <Json>[];
    if (!_served) return found;
    for (final part in _parts) {
      Future<List<Json>> define(String word) async =>
          ((await runCommand(_shelf, 'define', {
                    'word': word,
                    'language': _pack.info.language,
                    'places': 'yes',
                  }))['entries']
                  as List)
              .cast();
      final strong = part['strong'];
      final byNumber = strong != null && RegExp(r'^[GH]\d+[a-z]?$').hasMatch(strong)
          ? await define(strong)
          : const <Json>[];
      found.addAll(byNumber);
      final asked = {for (final e in byNumber) e['dictionary']};
      // Dictionaries that do not know the numbers know the word.
      for (final e in await define(part['lemma'] ?? part['text']!)) {
        if (!asked.contains(e['dictionary'])) found.add(e);
      }
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final word = widget.detail.word!;
    final direction = info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    final diplomatic = markedText(
      _pack,
      word.$2,
      word.$3,
      marks: _shelf.showPoints,
      caseEndings: _shelf.showCaseEndings,
    ).trim().replaceAll(RegExp(r'[,.;·:]+$'), '');
    final edLayer = _pack.layer(editionLayer);
    final editionText = edLayer == null
        ? null
        : [
            for (var t = word.$2; t < word.$3; t++)
              '${edLayer.value(t).isEmpty ? _pack.layer('text')!.value(t) : edLayer.value(t)}'
                  '${_pack.layer('after')!.value(t)}',
          ].join().trim().replaceAll(RegExp(r'[,.;·:]+$'), '');
    final hasDiff = editionText != null && editionText.isNotEmpty && editionText != diplomatic;
    final shownHeadline = hasDiff && _shelf.showEdition ? editionText : diplomatic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          shownHeadline,
          textDirection: direction,
          style: readingStyle(context, info.language, 32).copyWith(height: 1.4),
        ),
        if (hasDiff)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              _shelf.showEdition
                  ? tr('Diplomatic text: {0}', [diplomatic])
                  : tr('Edition text: {0}', [editionText]),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ?_points(context, word.$2),
        for (final (i, part) in _parts.indexed)
          _part(context, part, word.$2 + i, alone: _parts.length == 1),
        _Sentence(_pack, word.$2, onWord: widget.onWord),
        QuickTranslation(_pack, widget.detail.passage),
        Later<List<Json>>(
          _entries,
          explain: explain,
          (entries) => entries.isNotEmpty
              ? Entries(entries)
              : _served
              ? Message(tr('No dictionary article found for this form.'))
              : const SizedBox.shrink(),
        ),
        if (!_served)
          ReadingAids(
            _pack,
            kinds: {
              AidKind.dictionary,
              if (!_parts.any((p) => p.containsKey('lemma'))) AidKind.words,
            },
          ),
        if (info.language.startsWith('de'))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.travel_explore),
              label: Text(tr('Look up in Grimm and other dictionaries')),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LookupPage(word: _parts.first['text'], online: true),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          '${shownRef(_pack.refs[widget.detail.passage], info.references)} · ${info.shownTitle}',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  /// Where the points or accents come from that this text does not have itself.
  Widget? _points(BuildContext context, int token) {
    final added = AddedMarks.of(_pack, token, caseEndings: _shelf.showCaseEndings);
    if (added == null) return null;
    final theme = Theme.of(context).textTheme, info = _pack.info;
    String percent(double share) => '${(share * 100).round()} %';
    final told = switch (added) {
      AddedMarks(edition: final id?, :final ref?) => tr('Points and accents as in {0}, {1}', [
        _shelf.packs.where((p) => p.id == id).firstOrNull?.shownTitle ?? id,
        [for (final r in ref.split('-')) shownRef(r, info.references)].join('–'),
      ]),
      AddedMarks(unknown: true) => tr('This word was never seen with points or accents'),
      AddedMarks(:final share!) =>
        added.doubtful
            ? tr('Points and accents added by a program, doubtful ({0})', [percent(share)])
            : tr('Points and accents added by a program ({0})', [percent(share)]),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(told, style: theme.bodySmall),
          for (final (text, share) in added.others)
            // Two texts, so that a word from right to left does not turn the number.
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(text, style: readingStyle(context, info.language, 20)),
                Text(percent(share), style: theme.bodySmall),
              ],
            ),
        ],
      ),
    );
  }

  /// Whom a pronoun means, and who does what to whom.
  List<Widget> _named(BuildContext context, int token) {
    final info = _pack.info, passage = widget.detail.passage;
    final byHow = <String, List<NamedWord>>{};
    for (final w in namedBy(_pack, token)) {
      (byHow[w.how] ??= []).add(w);
    }
    final relation = _pack.layer('relation')?.value(token) ?? '';
    // The subject is mostly the one who acts, said twice.
    if (byHow.containsKey('A0')) byHow.remove('subject');
    String text(NamedWord w) {
      final at = _pack.passageOf(w.from);
      final word = _pack.text(w.from, w.to).replaceAll(RegExp(r'[\s,.;·:]+$'), '');
      return at == passage ? word : '$word (${shownRef(_pack.refs[at], info.references)})';
    }

    return [
      for (final MapEntry(key: how, value: words) in byHow.entries)
        Text(
          '${switch (how) {
            'refers' => tr('Means'),
            'subject' => tr('Subject'),
            'head' => tr('Depends on'),
            'A0' => tr('Who'),
            'A1' => tr('Whom or what'),
            _ => tr('Also involved'),
          }}: ${words.take(4).map(text).join(', ')}${words.length > 4 ? ' …' : ''}'
          '${how == 'head' && relation.isNotEmpty ? ' (${trGrammar(explainRelation(relation))})' : ''}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
    ];
  }

  Widget _part(BuildContext context, Map<String, String> part, int token, {required bool alone}) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final code = part['morph'];
    final meaning = code == null ? null : explainMorphology(code, part['lang'] ?? info.language);
    final query = _formsQuery(part);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                if (!alone)
                  TextSpan(
                    text: '${part['text']}  ',
                    style: readingStyle(context, info.language, 20),
                  ),
                if (part['lemma'] case final lemma?)
                  TextSpan(
                    text: alone ? tr('from {0}', [lemma]) : lemma,
                    style: readingStyle(
                      context,
                      info.language,
                      20,
                    ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (part['gloss'] case final gloss?)
            Text(gloss.replaceAll('.', ' '), style: theme.textTheme.bodyLarge),
          if (part['sense'] case final sense?)
            Text(tr('Meaning here: {0}', [sense]), style: theme.textTheme.bodyMedium),
          if (part['domain'] case final domain?)
            for (final d in domain.split('; '))
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                icon: const Icon(Icons.hub_outlined, size: 20),
                label: Text(tr('Other words for "{0}"', [d.split(' › ').last])),
                onPressed: () => widget.onSearch(
                  'domain:${fold(d.split(' › ').last, 'en').replaceAll(' ', '_')}',
                ),
              ),
          if (code != null)
            Text(
              [
                if (code.contains('=') && part['pos'] != null)
                  trGrammar(explainWordClass(part['pos']!)),
                if (meaning == null)
                  code
                else if (code.contains('='))
                  trGrammar(meaning)
                else
                  '${trGrammar(meaning)} ($code)',
              ].join(', '),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else if (part['pos'] case final pos?)
            Text(trGrammar(explainWordClass(pos)), style: theme.textTheme.bodyMedium),
          _Usage(key: ValueKey((_pack, token)), pack: _pack, token: token),
          ..._named(context, token),
          if (part[nameLayer] case final kind?) ...[
            Text(
              tr('{0}, as a program found, not checked', [nameKind(kind)]),
              style: theme.textTheme.bodyMedium,
            ),
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.search, size: 20),
              label: Text(tr('Find all names of this kind')),
              onPressed: () => widget.onSearch('$nameLayer:$kind'),
            ),
          ],
          if (part['guess'] != null || isGuessed(info))
            Text(
              part['morph'] != null || part['pos'] != null
                  ? tr('Found by a program, not checked')
                  : tr('Lemma guessed, not analysed'),
              style: theme.textTheme.bodySmall,
            ),
          if (part['supplied'] != null)
            Text(
              tr('Supplied by the editor, in whole or in part'),
              style: theme.textTheme.bodySmall,
            ),
          if (query != null)
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.search, size: 20),
              label: Text(tr('Find all forms in this text')),
              onPressed: () => widget.onSearch(query),
            ),
        ],
      ),
    );
  }
}

Map<String, String> get _noteTitles => {
  'note': tr('Note'),
  'reading': tr('Reading'),
  'alternative': tr('Editor'),
  'deleted': tr('Deleted in the source'),
  'added': tr('Added in the source'),
  'supplied': tr('Supplied by the editor'),
  'unclear': tr('Unclear in the source'),
  'gap': tr('Gap in the source'),
  Doubt.mark: tr('Perhaps wrong'),
};

class _Usage extends StatefulWidget {
  const _Usage({super.key, required this.pack, required this.token});

  final Pack pack;
  final int token;

  @override
  State<_Usage> createState() => _UsageState();
}

class _UsageState extends State<_Usage> {
  bool _open = false;
  late final _usage = WordUsage(widget.pack, widget.token);
  int _run = 0;
  bool _busy = false;
  String? _summary;

  void _stop() {
    _run++;
    _busy = false;
    _summary = null;
  }

  Future<void> _countTexts() async {
    final shelf = ShelfScope.of(context);
    final pack = widget.pack;
    final language = pack.info.language.split('-').first;
    final byLemma = _usage.lemmaCount != null;
    final value = pack.layer(byLemma ? 'lemma' : 'text')!.value(widget.token);
    final ids = [
      for (final p in shelf.packs)
        if ((p.references == 'plain' || p.references == 'bible') &&
            p.language.split('-').first == language)
          p.id,
    ];
    final run = ++_run;
    setState(() {
      _busy = true;
      _summary = null;
    });
    var total = 0, covered = 0;
    try {
      for (final id in ids) {
        await Future<void>.delayed(Duration.zero);
        if (!mounted || run != _run) return;
        final book = id == pack.info.id ? pack : await shelf.openTransient(id);
        if (!mounted || run != _run) return;
        final n = WordUsage.occurrences(book, value, byLemma: byLemma);
        if (n == null) continue;
        total += n;
        covered++;
      }
      if (!mounted || run != _run) return;
      final label = byLemma ? tr('Dictionary form') : tr('This token form');
      final scope = tr('Texts counted');
      setState(() => _summary = '$label · $value × $total · $scope $covered/${ids.length}');
    } catch (error) {
      if (mounted && run == _run) setState(() => _summary = explain(error));
    } finally {
      if (mounted && run == _run) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final style = Theme.of(context).textTheme.bodySmall;
    Widget example(String text, int count, int token) {
      final ref = pack.refs[pack.passageOf(token)];
      return TextButton(
        onPressed: () => openReader(context, pack.info.id, ref: ref),
        child: Text('$text × $count · ${shownRef(ref, pack.info.references)}'),
      );
    }

    Widget neighbours(String title, List<UsageExample<String>> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: style),
        Wrap(
          children: [
            for (final item in items.take(5)) example(item.value, item.count, item.example),
          ],
        ),
      ],
    );

    String analysis(AttestedReading r) => [
      if (r.lemma.isNotEmpty) r.lemma,
      if (r.pos.isNotEmpty) trGrammar(explainWordClass(r.pos)),
      if (r.morph.isNotEmpty) trGrammar(explainMorphology(r.morph, pack.info.language) ?? r.morph),
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => setState(() {
            _open = !_open;
            if (!_open) _stop();
          }),
          icon: Icon(_open ? Icons.expand_less : Icons.expand_more),
          label: Text(tr('Usage in this edition')),
        ),
        if (_open) ...[
          Text('${tr('This token form')} × ${_usage.count}'),
          if (_usage.lemmaCount case final count?) Text('${tr('Dictionary form')} × $count'),
          TextButton(
            onPressed: _busy ? () => setState(_stop) : _countTexts,
            child: Text(_busy ? tr('Stop counting') : tr('Count in installed texts')),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_summary case final summary?) Text(summary, style: style),
          if (_usage.readings.isNotEmpty) ...[
            Text(tr('Analyses recorded for this form'), style: style),
            for (final r in _usage.readings) example(analysis(r.value), r.count, r.example),
          ],
          if (_usage.before.isNotEmpty) neighbours(tr('Most frequent before'), _usage.before),
          if (_usage.after.isNotEmpty) neighbours(tr('Most frequent after'), _usage.after),
        ],
      ],
    );
  }
}
