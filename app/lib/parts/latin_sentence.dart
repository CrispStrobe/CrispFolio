part of 'crisp_nlp.dart';

typedef _LatinSpan = ({int from, int to, String text, String lead, String tail});

// Unlike translation batches, keep clauses together across colons, semicolons
// and line breaks. Preserve quotes on their own side of a sentence boundary.
final _sentenceStop = RegExp(r'''[.!?…]+[”’»"')\]]*''');

// Keep a citation such as "Ioan. 14:6" or "cap. IV" with its clause.
// A bare abbreviation at the end of a sentence remains a possible stop.
const _citationWords = {
  'cap',
  'lib',
  'art',
  'q',
  'quaest',
  'ethic',
  'metaph',
  'ioan',
  'eccli',
  'sap',
  'rom',
  'cor',
  'matth',
  'marc',
  'luc',
  'gen',
  'ps',
  'exod',
};
final _citationNumber = RegExp(r'^(?:[0-9]|[ivxlcdm]+(?![a-z]))', caseSensitive: false);

List<_LatinSpan> _latinSentences(Pack pack, int passage) {
  final spans = <_LatinSpan>[];
  final words = pack.layer('text')!, after = pack.layer('after')!;
  final end = pack.end(passage);
  var from = pack.start(passage);
  var lead = pack.lead(passage);
  var text = StringBuffer(lead);
  for (var t = from; t < end; t++) {
    text.write(words.value(t));
    final gap = after.value(t);
    var stop = _sentenceStop.firstMatch(gap);
    if (t + 1 < end &&
        stop?.group(0) == '.' &&
        _citationWords.contains(fold(words.value(t), 'la'))) {
      final rest = gap.substring(stop!.end);
      if (_citationNumber.hasMatch((rest + words.value(t + 1)).trimLeft())) {
        // A second period in the same gap closes the sentence.
        stop = _sentenceStop.allMatches(gap, stop.end).firstOrNull;
      }
    }
    if (stop == null && t + 1 != end) {
      text.write(gap);
      continue;
    }
    final cut = t + 1 == end ? gap.length : stop!.end;
    text.write(gap.substring(0, cut));
    spans.add((
      from: from,
      to: t + 1,
      text: text.toString().trimRight(),
      lead: lead,
      tail: gap.substring(0, cut).trimRight(),
    ));
    lead = gap.substring(cut).trimLeft();
    text = StringBuffer(lead);
    from = t + 1;
  }
  return spans;
}

/// The offline readings need neither a native helper nor a model download.
/// Resolve them only after the reader opens this aid.
class _LatinSentence extends StatefulWidget {
  const _LatinSentence(this.source, this.model, {super.key});
  final PassageNlp source;
  final CrispNlpModel? model;

  @override
  State<_LatinSentence> createState() => _LatinSentenceState();
}

class _LatinSentenceState extends State<_LatinSentence> {
  Pack get _pack => widget.source.pack!;
  late final _spans = _latinSentences(_pack, widget.source.passage!);
  final _readings = <int, List<LatinReading>>{};
  final _expanded = <int>{};
  // This state belongs to one open passage. Never write a choice into the edition.
  final _chosen = <int, LatinReading>{};
  final _meanings = <int, LatinGloss>{};
  PackInfo? _source;
  final _local = <int, ({PackInfo source, String head, String text})>{};
  bool _open = false;
  bool _quantities = false;
  bool _predicted = false;
  bool _glosses = false;
  PackInfo? _dictionaryInfo;
  Future<Pack>? _dictionary;
  int? _page;

  int get _current {
    final token = widget.source.selectedToken;
    if (token == null) return 0;
    final at = _spans.indexWhere((s) => token >= s.from && token < s.to);
    return at < 0 ? 0 : at;
  }

  @override
  void didUpdateWidget(_LatinSentence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source.selectedToken != widget.source.selectedToken) _page = null;
  }

  Widget _sourceMenu(Shelf shelf, {bool fallback = false}) {
    final sources = [
      for (final p in shelf.packs)
        if (p.references == 'lexicon' && p.id != 'whitaker-la' && familyOf(p.language) == 'latin')
          p,
    ];
    if (sources.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: PopupMenuButton<int>(
        tooltip: fallback ? tr('Choose a dictionary') : tr('Sentence dictionary'),
        onSelected: (i) => setState(() => _source = i < 0 ? null : sources[i]),
        itemBuilder: (_) => [
          CheckedPopupMenuItem(
            value: -1,
            checked: _source == null,
            child: Text(tr('Default glosses')),
          ),
          for (final (i, p) in sources.indexed)
            CheckedPopupMenuItem(value: i, checked: _source == p, child: Text(p.shownTitle)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_outlined, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  fallback
                      ? tr('Choose a dictionary')
                      : _source?.shownTitle ?? tr('Default glosses'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _lookup(
    int token,
    String word,
    Set<String> lemmas,
    Pack pack, {
    required bool canSelect,
  }) async {
    final source = _source;
    if (source == null) return;
    final articles = latinDictionaryArticles(pack, lemmas);
    final wordnet = pack.info.id == 'latin-wordnet';
    final selected = await showDialog<({String head, String text})>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('$word · ${source.shownTitle}'),
        content: SizedBox(
          width: 480,
          child: ListView(
            shrinkWrap: true,
            children: [
              if (articles.isEmpty) Text(tr('No dictionary article found for this form.')),
              for (final article in articles) ...[
                Text(article.head, style: Theme.of(dialog).textTheme.titleMedium),
                for (final line in article.lines)
                  if (line.definition && canSelect)
                    for (final sense in wordnet ? latinSynsets(line.text) : [line.text])
                      TextButton(
                        style: TextButton.styleFrom(alignment: AlignmentDirectional.centerStart),
                        onPressed: () => Navigator.pop(dialog, (head: article.head, text: sense)),
                        child: Text(sense),
                      )
                  else
                    SelectableText(line.text),
                const Divider(),
              ],
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(tr('Close')))],
      ),
    );
    if (!mounted || selected == null || _source != source) return;
    setState(() {
      _meanings.remove(token);
      _local[token] = (source: source, head: selected.head, text: selected.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    _local.removeWhere((_, v) => shelf.packById(v.source.id) != v.source);
    if (_source != null && shelf.packById(_source!.id) != _source) _source = null;
    final model = widget.model;
    final theme = Theme.of(context).textTheme;
    final index = _open ? _page ?? _current : 0;
    final span = _open ? _spans[index] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: Icon(_open ? Icons.expand_less : Icons.segment, size: 18),
            label: Text(_open ? tr('Hide the sentence') : tr('Study this sentence')),
            onPressed: () => setState(() => _open = !_open),
          ),
        ),
        if (span != null) ...[
          if (_spans.length > 1)
            Row(
              children: [
                IconButton(
                  tooltip: tr('Previous sentence'),
                  onPressed: index > 0 ? () => setState(() => _page = index - 1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    tr('Sentence {0} of {1}', [index + 1, _spans.length]),
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  tooltip: tr('Next sentence'),
                  onPressed: index + 1 < _spans.length
                      ? () => setState(() => _page = index + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          SelectableText(span.text, style: theme.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: Text(tr('Show long vowels')),
                selected: _quantities,
                onSelected: (value) => setState(() {
                  _quantities = value;
                  _predicted = false;
                }),
              ),
              if (_quantities)
                FilterChip(
                  label: Text(tr('Include predicted lengths')),
                  selected: _predicted,
                  onSelected: (value) => setState(() => _predicted = value),
                ),
              FilterChip(
                label: Text(tr('Glosses')),
                selected: _glosses,
                onSelected: (value) => setState(() => _glosses = value),
              ),
              analysisInfo(
                context,
                _predicted
                    ? tr(
                        'Optional macrons use your reading or the first ranked form. Scansion, word forms and four-letter endings supply additional lengths. Explicit short vowels in the scansion block those additions.',
                      )
                    : tr(
                        'Sentence boundaries use punctuation and citation abbreviations. Macrons mark vowels shared by all candidate readings. Glosses come from the selected reading and local dictionaries.',
                      ),
                title: _predicted ? tr('Show long vowels') : tr('Glosses'),
              ),
            ],
          ),
          if (_glosses) _sourceMenu(shelf),
          if (_glosses) const LatinDictionaryDownloads(),
          if (_quantities && !_predicted) SelectableText(_preview(span), style: theme.titleMedium),
          if (model != null) ...[
            _Prediction(
              PassageNlp.text(widget.source.language, () => span.text),
              model,
              sentenceWords: (tokens) => _words(context, span, tokens),
              key: ValueKey((model.id, index)),
            ),
          ] else
            ..._words(context, span, null),
        ] else if (model != null)
          _Prediction(widget.source, model, key: ValueKey(model.id)),
      ],
    );
  }

  List<LatinReading> _candidates(int token) =>
      _readings.putIfAbsent(token, () => latinStudyReadingsAt(_pack, token));

  // Keep the original sentence for prediction and byte offsets. Only the
  // preview uses quantity marks, including when a model reorders readings.
  String _preview(_LatinSpan span, [Map<int, List<LatinReading>>? ordered]) {
    final words = _pack.layer('text')!, after = _pack.layer('after')!;
    final preview = StringBuffer(span.lead);
    for (var t = span.from; t < span.to; t++) {
      final word = words.value(t);
      final candidates = ordered?[t] ?? _candidates(t);
      final annotated =
          !isGuessed(_pack.info) &&
          !isAnalysisTakenOver(_pack.info) &&
          (_pack.layer('guess')?.value(t) ?? '').isEmpty &&
          ['lemma', 'pos', 'morph'].any((layer) => (_pack.layer(layer)?.value(t) ?? '').isNotEmpty);
      preview
        ..write(
          ordered == null || annotated
              ? latinQuantityConsensus(word, candidates)
              : latinQuantityPrediction(word, candidates, choice: _chosen[t]),
        )
        ..write(t + 1 == span.to ? span.tail : after.value(t));
    }
    return preview.toString();
  }

  // Only open an installed dictionary on demand. A replacement gets a
  // fresh future even when the catalogue identifier remains unchanged.
  List<Widget> _words(BuildContext context, _LatinSpan span, List<Json>? tokens) {
    final shelf = ShelfScope.of(context);
    final info = _glosses ? _source ?? shelf.packById('whitaker-la') : null;
    if (info != _dictionaryInfo) {
      _dictionaryInfo = info;
      _dictionary = info == null ? null : shelf.openTransient(info.id);
    }
    if (_dictionary == null) return _rows(context, span, tokens, null);
    return [
      FutureBuilder<Pack>(
        key: ObjectKey(_dictionary),
        future: _dictionary,
        builder: (context, snapshot) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (snapshot.hasError)
              Text(
                tr(
                  _source == null
                      ? 'Could not open Whitaker’s WORDS. Built-in glosses are still available.'
                      : 'Could not open the selected dictionary.',
                ),
              ),
            ..._rows(context, span, tokens, snapshot.data),
          ],
        ),
      ),
    ];
  }

  static String _universalPos(String pos) =>
      const {
        'verb': 'VERB',
        'noun': 'NOUN',
        'subst': 'NOUN',
        'adj': 'ADJ',
        'adjective': 'ADJ',
        'adv': 'ADV',
        'adverb': 'ADV',
        'name': 'PROPN',
        'proper noun': 'PROPN',
        'prep': 'ADP',
        'preposition': 'ADP',
      }[pos.toLowerCase()] ??
      pos.toUpperCase();

  // The prediction has sentence-local UTF-8 offsets. Never attach a
  // neighbouring occurrence's prediction or reuse one for a split token.
  List<Widget> _rows(BuildContext context, _LatinSpan span, List<Json>? tokens, Pack? dictionary) {
    final byRange = {
      if (tokens != null)
        for (final (i, t) in tokens.indexed) (t['start'], t['end']): i,
    };
    final words = _pack.layer('text')!, after = _pack.layer('after')!;
    final modelIndex = <int, int>{};
    final packIndex = <int, int>{};
    if (tokens != null) {
      var byte = utf8.encode(span.lead).length;
      for (var token = span.from; token < span.to; token++) {
        final word = words.value(token);
        final end = byte + utf8.encode(word).length;
        final i = byRange[(byte, end)];
        if (i != null && tokens[i]['text'] == word) {
          modelIndex[token] = i;
          packIndex[i] = token;
        }
        byte = end + utf8.encode(after.value(token)).length;
      }
    }
    final rows = <Widget>[];
    final article = _glosses ? ShelfScope.of(context).packById('lewis-short') : null;
    if (_glosses) {
      var byte = utf8.encode(span.lead).length;
      final targets = <Json>[];
      for (var t = span.from; t < span.to; t++) {
        final word = words.value(t);
        final end = byte + utf8.encode(word).length;
        final supplied = _pack.layer('lemma')?.value(t) ?? '';
        final readings = _candidates(t);
        final editionPos = _pack.layer('pos')?.value(t) ?? '';
        final aligned = modelIndex[t];
        final predicted = aligned == null ? null : tokens![aligned]['pos'];
        final lemmas = readings.map((r) => r.lemma).toSet();
        final evidence = editionPos.isNotEmpty ? _universalPos(editionPos) : predicted;
        // Narrow an ambiguous dictionary request only when an aligned tag
        // selects exactly one lemma. Never guess between names and common words.
        final narrow =
            _chosen[t] == null &&
            supplied.isEmpty &&
            lemmas.length > 1 &&
            evidence != null &&
            evidence != 'PROPN' &&
            !readings.any((r) => _universalPos(r.pos) == 'PROPN');
        final candidates = narrow
            ? readings.where((r) => _universalPos(r.pos) == evidence)
            : readings;
        final pos =
            _chosen[t]?.pos ??
            (editionPos.isNotEmpty
                ? editionPos
                : candidates.map((r) => r.pos).toSet().singleOrNull);
        final upos = pos == null ? null : _universalPos(pos);
        final lemma =
            _chosen[t]?.lemma ??
            (supplied.isNotEmpty ? supplied : candidates.map((r) => r.lemma).toSet().singleOrNull);
        if (lemma != null &&
            upos != "PROPN" &&
            !_meanings.containsKey(t) &&
            !_local.containsKey(t) &&
            (_pack.layer('gloss')?.value(t) ?? '').isEmpty &&
            RegExp(r'^\p{L}+$', unicode: true).hasMatch(word) &&
            predicted != 'PROPN') {
          targets.add({
            'start': byte,
            'end': end,
            'text': word,
            'lemma': lemma,
            'position': t - span.from + 1,
            'pos': ?upos,
          });
        }
        byte = end + utf8.encode(after.value(t)).length;
      }
      if (targets.isNotEmpty) {
        rows.add(
          LatinBert(
            span.text,
            targets,
            selectedPosition: widget.source.selectedToken == null
                ? null
                : widget.source.selectedToken! - span.from + 1,
            dictionaryMenu: _sourceMenu(ShelfScope.of(context), fallback: true),
            key: ValueKey((
              article,
              ShelfScope.of(context).packById('latin-wordnet'),
              span.from,
              widget.source.selectedToken,
              span.text,
              jsonEncode(targets),
            )),
          ),
        );
      }
    }
    final previewReadings = <int, List<LatinReading>>{};
    for (var token = span.from; token < span.to; token++) {
      final i = modelIndex[token];
      final readings = _candidates(token);
      final ordered = i != null && tokens != null
          ? rankLatinReadings(readings, tokens, i)
          : readings;
      int? head;
      if (tokens != null) {
        head = -1;
        if (i != null && tokens[i]['dep'] == 'amod') {
          final h = tokens[i]['head'];
          if (h is int && packIndex.containsKey(h) && tokens[h]['pos'] == 'NOUN') {
            head = packIndex[h]!;
          }
        }
      }
      if (_predicted) previewReadings[token] = ordered;
      rows.add(
        _word(
          context,
          token,
          ordered,
          !identical(ordered, readings),
          dictionary,
          head,
          i != null && tokens != null && tokens[i]['pos'] == 'PROPN',
        ),
      );
    }
    if (_predicted) {
      rows.insert(
        0,
        SelectableText(
          _preview(span, previewReadings),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    }
    return rows;
  }

  Widget _word(
    BuildContext context,
    int token,
    List<LatinReading> readings,
    bool ranked,
    Pack? dictionary,
    int? head,
    bool possibleName,
  ) {
    final theme = Theme.of(context);
    final selected = token == widget.source.selectedToken;
    String layer(String name) => _pack.layer(name)?.value(token) ?? '';
    final word = layer('text');
    final lemma = layer('lemma'), pos = layer('pos'), morph = layer('morph');
    final supplied = [
      if (lemma.isNotEmpty) lemma,
      if (pos.isNotEmpty) trGrammar(explainWordClass(wordClassOf(pos))),
      if (morph.isNotEmpty) trGrammar(explainMorphology(morph, 'la') ?? morph),
    ];
    final guessed =
        layer('guess').isNotEmpty || isGuessed(_pack.info) || isAnalysisTakenOver(_pack.info);
    final suppliedGloss = layer('gloss');
    final canChoose = (guessed || supplied.isEmpty) && readings.length > 1;
    final choice = canChoose ? _chosen[token] : null;
    final ordered = choice == null ? readings : [choice, ...readings.where((r) => r != choice)];
    final meanings = _glosses && suppliedGloss.isEmpty
        ? latinSentenceGlosses(
            word,
            appLanguage,
            choice == null ? readings : [choice],
            dictionary: dictionary,
            lemma: !guessed && lemma.isNotEmpty ? lemma : null,
            pos: !guessed && pos.isNotEmpty ? wordClassOf(pos) : null,
            morphology: !guessed && morph.isNotEmpty ? morph : null,
          )
        : const <LatinGloss>[];
    final local = _glosses && suppliedGloss.isEmpty ? _local[token] : null;
    final lookup =
        _glosses && _source != null && dictionary != null && dictionary.info.id == _source!.id;
    final saved = _meanings[token];
    final selectedMeaning =
        saved != null &&
            (meanings.contains(saved) ||
                (_glosses &&
                    _source != null &&
                    saved.words &&
                    ShelfScope.of(context).has('whitaker-la')))
        ? saved
        : null;
    final needsChoice = latinNeedsMeaningChoice(
      word,
      ordered,
      meanings,
      identified: choice != null || (!guessed && supplied.isNotEmpty),
      possibleName: possibleName,
    );
    final gloss = selectedMeaning ?? (needsChoice ? null : meanings.firstOrNull);
    String describe(LatinReading reading, {bool menu = false}) => [
      if (_quantities || menu) latinQuantityForm(word, reading),
      reading.lemma,
      trGrammar(explainWordClass(reading.pos)),
      if (reading.features.isNotEmpty) trGrammar(explainFeatures(reading.features)),
      ?latinSenseForReading(word, reading, appLanguage),
    ].join(' · ');
    final lines = ordered.map(describe).toSet();
    final agreement = ordered.isNotEmpty && (guessed || supplied.isEmpty)
        ? latinGenderHint(_pack, token, ordered.first, head: head)
        : null;
    final showAgreement =
        agreement != null &&
        !_chosen.containsKey(agreement.noun) &&
        (isGuessed(_pack.info) ||
            isAnalysisTakenOver(_pack.info) ||
            (_pack.layer('guess')?.value(agreement.noun) ?? '').isNotEmpty ||
            [
              'lemma',
              'pos',
              'morph',
            ].every((name) => (_pack.layer(name)?.value(agreement.noun) ?? '').isEmpty));
    final onWord = widget.source.onWord;
    final all = _expanded.contains(token);
    final visible = choice == null ? 2 : 1;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onWord == null ? null : () => onWord(token),
        child: Container(
          color: selected ? theme.colorScheme.primaryContainer : null,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: Text(word, style: theme.textTheme.titleSmall)),
                  if (ranked && choice == null)
                    analysisInfo(
                      context,
                      tr(
                        'The reader matches the word and its UTF-8 byte range to a syntax token, then reorders local readings using the token’s word class and dependencies.',
                      ),
                      title: tr('Suggestions ranked by CrispNLP syntax'),
                    ),
                  if (lookup)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: tr('Look up {0} in {1}', [word, dictionary.info.shownTitle]),
                      icon: Icon(
                        local == null ? Icons.menu_book_outlined : Icons.bookmark_added_outlined,
                        size: 19,
                      ),
                      onPressed: () => _lookup(
                        token,
                        word,
                        {
                          if (choice != null)
                            choice.lemma
                          else if (!guessed && lemma.isNotEmpty)
                            lemma
                          else ...[
                            for (final reading in readings) reading.lemma,
                          ],
                          if (choice == null && (guessed || lemma.isEmpty)) word,
                        },
                        dictionary,
                        canSelect: suppliedGloss.isEmpty,
                      ),
                    )
                  else if (meanings.length > 1)
                    PopupMenuButton<int>(
                      tooltip: tr('Choose a meaning for {0}', [word]),
                      icon: Icon(
                        selectedMeaning == null
                            ? Icons.menu_book_outlined
                            : Icons.bookmark_added_outlined,
                        size: 19,
                        color: selectedMeaning == null ? null : theme.colorScheme.primary,
                      ),
                      onSelected: (index) => setState(() {
                        _local.remove(token);
                        if (index < 0) {
                          _meanings.remove(token);
                        } else {
                          _meanings[token] = meanings[index];
                        }
                      }),
                      itemBuilder: (_) => [
                        CheckedPopupMenuItem<int>(
                          value: -1,
                          checked: selectedMeaning == null,
                          child: Text(tr('Automatic suggestion')),
                        ),
                        const PopupMenuDivider(),
                        for (final (index, meaning) in meanings.indexed)
                          CheckedPopupMenuItem<int>(
                            value: index,
                            checked: selectedMeaning == meaning,
                            child: Text(meaning.text),
                          ),
                      ],
                    ),
                  if (canChoose)
                    PopupMenuButton<int>(
                      tooltip: tr('Choose a reading for {0}', [word]),
                      onSelected: (index) => setState(() {
                        _meanings.remove(token);
                        _local.remove(token);
                        if (index < 0) {
                          _chosen.remove(token);
                        } else {
                          _chosen[token] = readings[index];
                        }
                      }),
                      itemBuilder: (_) => [
                        CheckedPopupMenuItem<int>(
                          value: -1,
                          checked: choice == null,
                          child: Text(tr('Automatic suggestion')),
                        ),
                        const PopupMenuDivider(),
                        for (final (i, reading) in readings.indexed)
                          CheckedPopupMenuItem<int>(
                            value: i,
                            checked: choice == reading,
                            child: Text(describe(reading, menu: true)),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_glosses &&
                                choice == null &&
                                readings.map((r) => r.lemma).toSet().length > 1)
                              Text(tr('Reading'), style: theme.textTheme.labelSmall),
                            Icon(
                              choice == null ? Icons.arrow_drop_down : Icons.check_circle_outline,
                              size: 20,
                              color: choice == null ? null : theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (_glosses && suppliedGloss.isNotEmpty)
                Text(suppliedGloss, style: theme.textTheme.bodyMedium)
              else if (local != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${local.source.shownTitle} · ${local.head} · ${local.text}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Automatic suggestion'),
                      icon: const Icon(Icons.undo, size: 18),
                      onPressed: () => setState(() => _local.remove(token)),
                    ),
                  ],
                )
              else if (gloss != null && lines.firstOrNull?.endsWith(' · ${gloss.text}') != true)
                Text(
                  [if (gloss.words) 'WORDS (EN)', gloss.lemma, gloss.text].join(' · '),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
                ),
              if (supplied.isNotEmpty && (!guessed || lines.isEmpty))
                Text(
                  [if (!guessed) tr('Edition'), ...supplied].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              if (lines.isNotEmpty) ...[
                if (choice != null) Text(tr('Your reading'), style: theme.textTheme.labelSmall),
                if (showAgreement) ...[
                  Text(lines.first, style: theme.textTheme.bodyMedium),
                  Text(
                    tr('Possible agreement with {0} ({1})', [
                      _pack.layer('text')!.value(agreement.noun),
                      trGrammar(explainFeatures(agreement.gender)),
                    ]),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (lines.length > 1 && (all || visible > 1))
                    Text(
                      (all ? lines : lines.take(visible)).skip(1).join('\n'),
                      style: theme.textTheme.bodyMedium,
                    ),
                ] else
                  Text(
                    (all ? lines : lines.take(visible)).join('\n'),
                    style: theme.textTheme.bodyMedium,
                  ),
                if (lines.length > visible)
                  TextButton(
                    onPressed: () => setState(() {
                      if (all) {
                        _expanded.remove(token);
                      } else {
                        _expanded.add(token);
                      }
                    }),
                    child: Text(
                      all ? tr('Show less') : "${tr('More readings')} (${lines.length - visible})",
                    ),
                  ),
              ] else if (supplied.isEmpty)
                Text(
                  latinGuessText(word) ?? tr('No analysis available.'),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
