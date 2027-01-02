part of 'crisp_nlp.dart';

/// Leave the model and the edition's word boundaries independent. A passage
/// may have hundreds of words, so only decode readings for the open page.
class _ArabicSentence extends StatelessWidget {
  const _ArabicSentence(this.source, this.tokens);
  final PassageNlp source;
  final List<Json>? tokens;

  @override
  Widget build(BuildContext context) {
    final pack = source.pack!, passage = source.passage!;
    if (pack.start(passage) == pack.end(passage)) return const SizedBox.shrink();
    return ExpansionTile(
      key: ValueKey((pack, passage)),
      tilePadding: EdgeInsets.zero,
      title: Text(tr('Study this sentence')),
      children: [_ArabicWords(source, tokens)],
    );
  }
}

class _ArabicWords extends StatefulWidget {
  const _ArabicWords(this.source, this.tokens);
  final PassageNlp source;
  final List<Json>? tokens;
  @override
  State<_ArabicWords> createState() => _ArabicWordsState();
}

class _ArabicWordsState extends State<_ArabicWords> {
  static const _limit = 12;
  Pack get book => widget.source.pack!;
  late final _spans = editionWordSpans(book, widget.source.passage!).toList();
  late final _pages = _split();
  late int _page = _selectedPage();

  // Page long sentences without inventing additional sentence boundaries.
  List<({int from, int to, int sentence})> _split() {
    final after = book.layer('after')!;
    final pages = <({int from, int to, int sentence})>[];
    var start = 0, sentence = 1;
    for (var i = 0; i < _spans.length; i++) {
      final stop = ArabicNlpSentence.endsAt(after.value(_spans[i].to - 1));
      if (stop || i + 1 == _spans.length || i + 1 - start == _limit) {
        pages.add((from: start, to: i + 1, sentence: sentence));
        start = i + 1;
        if (stop) sentence++;
      }
    }
    return pages;
  }

  int _selectedPage() {
    final token = widget.source.selectedToken;
    if (token != null) {
      for (final (i, p) in _pages.indexed) {
        if (_spans[p.from].from <= token && token < _spans[p.to - 1].to) return i;
      }
    }
    return 0;
  }

  @override
  void didUpdateWidget(_ArabicWords oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source.selectedToken != oldWidget.source.selectedToken) _page = _selectedPage();
  }

  @override
  Widget build(BuildContext context) {
    if (_pages.isEmpty) return const SizedBox.shrink();
    final p = _pages[_page];
    final tokens = widget.tokens;
    final predictions = {
      if (tokens != null)
        for (final (i, t) in tokens.indexed) (t['start'], t['end']): i,
    };
    final onWord = widget.source.onWord;
    final selected = widget.source.selectedToken;
    final theme = Theme.of(context);
    final arabic = readingStyle(context, book.info.language, 19);
    final candidates = book.layer('camelCandidates');
    final shelf = ShelfScope.of(context);
    Widget row(int i) {
      final span = _spans[i];
      final active = selected != null && selected >= span.from && selected < span.to;
      final index = predictions[(span.start, span.end)];
      final raw = span.to == span.from + 1 ? candidates?.value(span.from) : null;
      final forms = raw == null || raw.isEmpty ? null : decodeArabicCandidates(raw);
      final source = book.layer('text')!.value(span.from);
      final evidence = forms == null ? null : arabicCandidateEvidence(source, forms);
      final live = index == null
          ? null
          : shelf.liveArabicReading(book, widget.source.passage!, span.from);
      final preview = forms == null
          ? null
          : arabicReadingPreview(book, span.from, forms, live: live);
      final split = preview?.split;
      final grammar = preview?.reading == null
          ? ''
          : camelFeatures(preview!.reading!, alternatives: forms);

      final shown = shownWholeWord(book, span.from);
      final details = <String>[
        if (evidence?.lemma case final lemma?) "${tr('Possible lemma (CAMeL Morph)')} · $lemma",
        if (evidence?.root case final root?) "${tr('Possible root')} · ${root.split('').join(' ')}",
      ];
      return Semantics(
        selected: active,
        child: InkWell(
          onTap: onWord == null ? null : () => onWord(span.from),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            color: active ? theme.colorScheme.primaryContainer : null,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}', style: theme.textTheme.labelSmall),
                      if (preview?.form case final form?
                          when form != shown || split != null || grammar.isNotEmpty) ...[
                        Text(
                          [tr('CAMeL Morph readings'), if (live != null) 'CrispNLP'].join(' · '),
                          style: theme.textTheme.labelSmall,
                        ),
                        if (split != null)
                          ArabicPronounDetails(split)
                        else if (form != shown)
                          Text(form, textDirection: TextDirection.rtl, style: arabic),
                        if (split == null && grammar.isNotEmpty)
                          Text(grammar, style: theme.textTheme.bodySmall),
                      ],
                      if (index != null && tokens != null)
                        Text(
                          split == null
                              ? _relation(tokens, index)
                              : 'CrispNLP · ${_relation(tokens, index)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      for (final line in details) Text(line, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(shown, textDirection: TextDirection.rtl, style: arabic),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_pages.length > 1)
          Row(
            children: [
              IconButton(
                tooltip: tr('Previous'),
                onPressed: _page == 0 ? null : () => setState(() => _page--),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  [
                    tr('Sentence {0} of {1}', [p.sentence, _pages.last.sentence]),
                    '${p.from + 1}–${p.to}',
                  ].join(' · '),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: tr('Next'),
                onPressed: _page + 1 == _pages.length ? null : () => setState(() => _page++),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        Text(
          book.text(_spans[p.from].from, _spans[p.to - 1].to),
          style: arabic,
          textDirection: TextDirection.rtl,
        ),
        for (var i = p.from; i < p.to; i++) row(i),
      ],
    );
  }

  String _relation(List<Json> tokens, int i) {
    final t = tokens[i], head = t['head']! as int;
    final dep = t['dep']! as String;
    final stem = arabicNlpMorphology(t)?.stemHint;
    return [
      if (stem != null) "${tr('Possible stem class')} · $stem" else t['pos'],
      dep == 'other' ? tr('Role unspecified') : trGrammar(explainRelation(dep)),
      if (head != i) '→ ${tokens[head]['text']}',
    ].join(' · ');
  }
}

/// Keep the morphemes in Arabic reading order in either UI direction.
class ArabicPronounDetails extends StatelessWidget {
  const ArabicPronounDetails(this.split, {super.key});
  final ArabicPronounAnalysis split;

  @override
  Widget build(BuildContext context) {
    final pronoun = [
      'personal pronoun',
      split.person,
      ?split.gender,
      split.number,
      split.pronounCase,
    ].map(trGrammar).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [?split.prefix, split.host, split.suffix].join(' + '),
          textDirection: TextDirection.rtl,
          style: readingStyle(context, 'ar', 19),
        ),
        Text(
          [
            if (split.prefix case final prefix?)
              trGrammar(prefix == 'بِ' || prefix == 'لِ' ? 'preposition' : 'conjunction'),
            trGrammar(split.hostClass),
            pronoun,
          ].join(' + '),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
