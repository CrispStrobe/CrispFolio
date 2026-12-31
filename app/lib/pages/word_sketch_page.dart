import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';
import 'search_page.dart';

/// Interactive Sketch Engine-style Word Sketch and multi-metric collocation
/// explorer (DH-14).
class WordSketchPage extends StatefulWidget {
  const WordSketchPage({super.key, required this.pack, this.initialWord});

  final Pack pack;
  final String? initialWord;

  @override
  State<WordSketchPage> createState() => _WordSketchPageState();
}

class _WordSketchPageState extends State<WordSketchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialWord ?? '',
  );
  AssociationMetric _metric = AssociationMetric.logDice;
  int _window = 5;
  WordSketchResult? _sketch;
  List<CollocationScore> _collocations = const [];
  String? _queryError;

  @override
  void initState() {
    super.initState();
    if (_controller.text.trim().isNotEmpty) {
      _run();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _run() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _sketch = null;
        _collocations = const [];
        _queryError = null;
      });
      return;
    }
    try {
      final sketch = wordSketch([widget.pack], raw, limitPerRelation: 15);
      final qStr = WordStatistics.hasLemmas(widget.pack) && !raw.contains(':') ? 'lemma:$raw' : raw;
      final q = Query.parse(qStr);
      final collocs = collocationsFor(
        [widget.pack],
        q,
        window: _window,
        sortBy: _metric,
        minFreq: 1,
        limit: 30,
      );
      setState(() {
        _sketch = sketch;
        _collocations = collocs;
        _queryError = null;
      });
    } catch (e) {
      setState(() => _queryError = explain(e));
    }
  }

  String _metricLabel(AssociationMetric m) => switch (m) {
    AssociationMetric.logDice => 'LogDice',
    AssociationMetric.mi => 'MI',
    AssociationMetric.mi3 => 'MI³',
    AssociationMetric.tScore => 't-score',
    AssociationMetric.logLikelihood => 'G²',
  };

  double _metricValue(CollocationScore c, AssociationMetric m) => switch (m) {
    AssociationMetric.logDice => c.logDice,
    AssociationMetric.mi => c.mi,
    AssociationMetric.mi3 => c.mi3,
    AssociationMetric.tScore => c.tScore,
    AssociationMetric.logLikelihood => c.logLikelihood,
  };

  void _searchWord(String word) {
    final q = WordStatistics.hasLemmas(widget.pack) ? 'lemma:$word' : word;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SearchPage(pack: widget.pack, query: q),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = widget.pack.info;
    final sketch = _sketch;

    return Scaffold(
      appBar: AppBar(
        title: Text('Word Sketch · ${info.shownTitle}', overflow: TextOverflow.ellipsis),
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        labelText: 'Word or lemma',
                        hintText: 'Enter a word or lemma to sketch',
                        prefixIcon: Icon(Icons.hub_outlined),
                      ),
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _run(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _run, child: const Text('Sketch')),
                ],
              ),
              const SizedBox(height: 12),
              if (_queryError case final e?)
                Message(e, icon: Icons.error_outline)
              else if (sketch == null)
                const Message(
                  'Enter any word or lemma above to inspect its grammatical partners (Universal Dependencies) '
                  'and multi-metric collocations (LogDice, MI, MI³, t-score, G²).',
                )
              else ...[
                Text(
                  '${sketch.target} · ${sketch.totalOccurrences} occurrences · '
                  '${sketch.hasSyntax ? 'dependency syntax' : 'positional context (no syntax layer)'}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Text('Grammatical relations', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (sketch.relations.isEmpty)
                  const Message('No grammatical or positional partners found for this term.')
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final MapEntry(key: rel, value: partners) in sketch.relations.entries)
                        SizedBox(
                          width: 245,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    rel,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const Divider(height: 12),
                                  for (final p in partners)
                                    InkWell(
                                      onTap: () => p.sampleRef != null
                                          ? unawaited(
                                              openReader(context, info.id, ref: p.sampleRef),
                                            )
                                          : _searchWord(p.word),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                p.word,
                                                style: readingStyle(
                                                  context,
                                                  info.language,
                                                  16,
                                                ).copyWith(height: 1.25),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              '${p.count} · ${p.logDice.toStringAsFixed(1)}',
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
                Text('Collocations (±$_window words)', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final m in AssociationMetric.values)
                      ChoiceChip(
                        label: Text(_metricLabel(m)),
                        selected: _metric == m,
                        onSelected: (_) {
                          setState(() => _metric = m);
                          _run();
                        },
                      ),
                    DropdownMenu<int>(
                      initialSelection: _window,
                      label: const Text('Window'),
                      requestFocusOnTap: false,
                      dropdownMenuEntries: const [
                        DropdownMenuEntry(value: 3, label: '±3'),
                        DropdownMenuEntry(value: 5, label: '±5'),
                        DropdownMenuEntry(value: 10, label: '±10'),
                      ],
                      onSelected: (v) {
                        if (v != null) {
                          setState(() => _window = v);
                          _run();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_collocations.isEmpty)
                  const Message('No collocates found in this window.')
                else
                  for (final c in _collocations)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        c.word,
                        style: readingStyle(context, info.language, 17).copyWith(height: 1.25),
                      ),
                      subtitle: Text(
                        'f=${c.cooccurrence} (corpus ${c.corpusFreq}) · '
                        'LogDice ${c.logDice.toStringAsFixed(2)} · MI ${c.mi.toStringAsFixed(2)} · '
                        'G² ${c.logLikelihood.toStringAsFixed(1)}',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: Text(
                        _metricValue(c, _metric).toStringAsFixed(2),
                        style: theme.textTheme.titleSmall,
                      ),
                      onTap: () => _searchWord(c.word),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
