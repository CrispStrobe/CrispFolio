part of 'crisp_nlp.dart';

typedef _LatinSpan = ({int from, int to, String text});

// Unlike translation batches, keep clauses together across colons, semicolons
// and line breaks. Preserve quotes on their own side of a sentence boundary.
final _sentenceStop = RegExp(r'''[.!?…]+[”’»"')\]]*''');

List<_LatinSpan> _latinSentences(Pack pack, int passage) {
  final spans = <_LatinSpan>[];
  final words = pack.layer('text')!, after = pack.layer('after')!;
  final end = pack.end(passage);
  var from = pack.start(passage);
  var text = StringBuffer(pack.lead(passage));
  for (var t = from; t < end; t++) {
    text.write(words.value(t));
    final gap = after.value(t);
    final stop = _sentenceStop.firstMatch(gap);
    if (stop == null && t + 1 != end) {
      text.write(gap);
      continue;
    }
    final cut = t + 1 == end ? gap.length : stop!.end;
    text.write(gap.substring(0, cut));
    spans.add((from: from, to: t + 1, text: text.toString().trimRight()));
    text = StringBuffer(gap.substring(cut).trimLeft());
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
  final _readings = <String, List<LatinReading>>{};
  final _expanded = <int>{};
  bool _open = false;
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

  @override
  Widget build(BuildContext context) {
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
          const SizedBox(height: 8),
          Text(
            tr(
              'Offline suggestions use word forms alone. Several readings may fit. Sentence boundaries follow punctuation within this passage.',
            ),
            style: theme.bodySmall,
          ),
          if (model != null) ...[
            const SizedBox(height: 8),
            Text(
              tr(
                'CrispNLP predicts syntax from context. Arrows point to the governing word. These links can be wrong.',
              ),
              style: theme.bodySmall,
            ),
            _Prediction(
              PassageNlp.text(widget.source.language, () => span.text),
              model,
              sentence: true,
              key: ValueKey((model.id, index)),
            ),
          ],
          for (var token = span.from; token < span.to; token++) _word(context, token),
        ] else if (model != null)
          _Prediction(widget.source, model, key: ValueKey(model.id)),
      ],
    );
  }

  Widget _word(BuildContext context, int token) {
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
    final readings = _readings.putIfAbsent(word, () => latinReadings(word));
    final lines = <String>{
      for (final reading in readings)
        [
          reading.lemma,
          trGrammar(explainWordClass(reading.pos)),
          if (reading.features.isNotEmpty) trGrammar(explainFeatures(reading.features)),
        ].join(' · '),
    };
    final onWord = widget.source.onWord;
    final all = _expanded.contains(token);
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
              Text(word, style: theme.textTheme.titleSmall),
              if (supplied.isNotEmpty)
                Text(
                  [guessed ? tr('Prediction') : tr('Edition'), ...supplied].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              if (lines.isNotEmpty) ...[
                if (supplied.isNotEmpty)
                  Text(tr('Suggested analyses'), style: theme.textTheme.labelSmall),
                Text((all ? lines : lines.take(2)).join('\n'), style: theme.textTheme.bodyMedium),
                if (lines.length > 2)
                  TextButton(
                    onPressed: () => setState(() {
                      if (all) {
                        _expanded.remove(token);
                      } else {
                        _expanded.add(token);
                      }
                    }),
                    child: Text(
                      all ? tr('Show less') : "${tr('More readings')} (${lines.length - 2})",
                    ),
                  ),
              ] else if (supplied.isEmpty)
                Text(tr('No analysis available.'), style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
