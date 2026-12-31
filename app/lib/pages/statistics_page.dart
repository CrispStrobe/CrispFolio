import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'phrases_page.dart';
import 'search_page.dart';

/// Counts the words of a text, or what stands near the matches of [hits].
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, required this.pack, this.query, this.hits});

  final Pack pack;

  /// What was searched for, with its [hits].
  final String? query;
  final List<Hit>? hits;

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  Pack get _pack => widget.pack;
  late final _statistics = WordStatistics(_pack);

  /// The main parts, if the text has a sensible number of them.
  late final List<String> _parts = () {
    final parts = _pack.parts;
    return parts.length > 1 && parts.length <= 200 ? parts : const <String>[];
  }();

  /// A part to look at, and the id of a text to compare with.
  String? _part, _other;
  Object? _error;
  late List<WordCount> _telling, _frequent;
  late final _spread = spread(_pack, widget.hits!);
  late final _dispersion = widget.hits == null
      ? null
      : computeDispersion(_pack, widget.hits!);
  late final _teiTags = StructureIndex.of(_pack).tags;
  String? _structureTag;
  late LexicalRichness _richness;
  (List<ShelfItem>, String, List<PackInfo>)? _othersCache;

  @override
  void initState() {
    super.initState();
    _count();
  }

  List<int> _passagesOf(String part) {
    final exact = _pack.findExact(part);
    final children = _pack.childrenOf(part);
    if (exact == null) return children;
    if (children.isEmpty) return [exact];
    // Rare: a pack has both an exact ref `part` and sub-refs `part.*`.
    final out = <int>[];
    var inserted = false;
    for (final p in children) {
      if (!inserted && exact < p) {
        out.add(exact);
        inserted = true;
      }
      out.add(p);
    }
    if (!inserted) out.add(exact);
    return out;
  }

  void _count() {
    _richness = lexicalRichness(
      Subcorpus('view', [
        SubcorpusSlice(_pack, part: _part, structureSelector: _structureTag),
      ]),
    );
    if (widget.hits case final hits?) {
      _telling = _statistics.near(hits);
      return;
    }
    final passages = _part == null ? null : _passagesOf(_part!);
    _telling = passages == null
        ? const []
        : _statistics.characteristicOf(passages, limit: 40);
    _frequent = _statistics.frequent(passages: passages, limit: 40);
  }

  List<PackInfo> _othersFor(List<ShelfItem> items) {
    final info = _pack.info;
    if (_othersCache case (
      final cachedItems,
      final cachedId,
      final others,
    ) when identical(cachedItems, items) && cachedId == info.id) {
      return others;
    }
    final lang = info.language.split('-').first;
    final others = [
      for (final i in items)
        if (i.info.id != info.id &&
            isText(i.info) &&
            i.info.language.split('-').first == lang)
          i.info,
    ];
    _othersCache = (items, info.id, others);
    return others;
  }

  Future<void> _compare(String? id) async {
    setState(() {
      _error = null;
      _other = id;
      _part = null;
      _count();
    });
    if (id == null) return;
    try {
      final other = await ShelfScope.of(context).open(id);
      if (!mounted || _other != id) return;
      setState(
        () =>
            _telling = WordStatistics.characteristic(_pack, [other], limit: 40),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  String _name(String part) => shownRef(part, _pack.info.references);

  @override
  Widget build(BuildContext context) {
    final info = _pack.info, hits = widget.hits;
    final others = _othersFor(ShelfScope.of(context).items);
    final matches = hits?.fold<int>(0, (n, h) => n + h.spans.length);
    final maxRate = hits != null && _spread.isNotEmpty
        ? _spread.map((p) => p.rate).reduce((a, b) => a > b ? a : b)
        : 0.0;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.query ?? info.shownTitle,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: tr('Phrases'),
            icon: const Icon(Icons.repeat),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => PhrasesPage(pack: _pack)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              if (hits != null) ...[
                _Words(
                  tr('Words that often stand near'),
                  tr(
                    'Up to five words away, more often than chance would have it.',
                  ),
                  _telling,
                  info: info,
                  onTap: _search,
                ),
                if (_spread.length > 1 && _parts.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  _Heading(
                    tr('Where it is found'),
                    '${tr('{0} times in all', [grouped(matches!)])}'
                    '${_dispersion == null ? '' : ' · Juilland D ${_dispersion.juillandD.toStringAsFixed(2)} · Gries DP ${_dispersion.griesDP.toStringAsFixed(2)}'}',
                  ),
                  for (final p in _spread)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Row(
                          Text(_name(p.part)),
                          p.matches,
                          tr('{0} in 10,000 words', [
                            decimal(p.rate.toStringAsFixed(1)),
                          ]),
                        ),
                        if (maxRate > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: LinearProgressIndicator(
                              value: (p.rate / maxRate).clamp(0.0, 1.0),
                              minHeight: 4,
                            ),
                          ),
                      ],
                    ),
                ],
              ] else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    '${grouped(_richness.tokens)} tokens · ${grouped(_richness.types)} types · '
                    '${grouped(_richness.hapax)} hapax · '
                    'TTR ${_richness.ttr.toStringAsFixed(3)} · '
                    'MATTR(${_richness.mattrWindow}) ${_richness.mattr.toStringAsFixed(3)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (_teiTags.isNotEmpty) ...[
                  DropdownMenu<String?>(
                    key: ValueKey('tei $_structureTag'),
                    label: const Text('TEI tag'),
                    initialSelection: _structureTag,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      const DropdownMenuEntry(value: null, label: 'All text'),
                      for (final t in _teiTags)
                        DropdownMenuEntry(value: t, label: '<$t>'),
                    ],
                    onSelected: (t) => setState(() {
                      _structureTag = t;
                      _count();
                    }),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_parts.isNotEmpty)
                  DropdownMenu<String?>(
                    key: ValueKey('part $_part'),
                    label: Text(tr('Part')),
                    initialSelection: _part,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(
                        value: null,
                        label: tr('The whole text'),
                      ),
                      for (final p in _parts)
                        DropdownMenuEntry(value: p, label: _name(p)),
                    ],
                    onSelected: (p) => setState(() {
                      _part = p;
                      _other = null;
                      _error = null;
                      _count();
                    }),
                  ),
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  DropdownMenu<String?>(
                    key: ValueKey('other $_other'),
                    label: Text(tr('Compare with')),
                    initialSelection: _other,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(
                        value: null,
                        label: tr('No other text'),
                      ),
                      for (final o in others)
                        DropdownMenuEntry(value: o.id, label: o.shownTitle),
                    ],
                    onSelected: _compare,
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(explain(_error!)),
                  ),
                const SizedBox(height: 28),
                if (_part != null || _other != null) ...[
                  _Words(
                    tr('Characteristic words'),
                    _part != null
                        ? tr('More frequent here than in the rest of the text.')
                        : tr('More frequent here than in the other text.'),
                    _telling,
                    info: info,
                    onTap: _search,
                  ),
                  const SizedBox(height: 28),
                ],
                _Words(
                  tr('Most frequent words'),
                  null,
                  _frequent,
                  info: info,
                  onTap: _search,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _search(String word) {
    final query = WordStatistics.hasLemmas(_pack) ? 'lemma:$word' : word;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchPage(pack: _pack, query: query),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.explanation);

  final String title;
  final String? explanation;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (explanation != null)
          Text(explanation!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words(
    this.title,
    this.explanation,
    this.words, {
    required this.info,
    required this.onTap,
  });

  final String title;
  final String? explanation;
  final List<WordCount> words;
  final PackInfo info;
  final void Function(String word) onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(title, explanation),
      if (words.isEmpty) Text(tr('No word stands out.')),
      for (final w in words)
        InkWell(
          onTap: () => onTap(w.word),
          child: _Row(
            Text(
              w.word,
              style: readingStyle(
                context,
                info.language,
                19,
              ).copyWith(height: 1.3),
            ),
            w.count,
            w.weight == 0
                ? null
                : tr('{0} expected', [decimal(w.expected.toStringAsFixed(1))]),
          ),
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row(this.name, this.count, this.note);

  final Widget name;
  final int count;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    const figures = [FontFeature.tabularFigures()];
    final number = Text(
      '$count',
      textAlign: TextAlign.end,
      style: theme.bodyLarge?.copyWith(fontFeatures: figures),
    );
    final remark = note == null
        ? null
        : Text(
            note!,
            textAlign: TextAlign.end,
            style: theme.bodySmall?.copyWith(fontFeatures: figures),
          );
    // Large letters on a phone leave no room for three columns.
    final below =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(340);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: name),
          if (below)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [number, ?remark],
              ),
            )
          else ...[
            SizedBox(width: 64, child: number),
            if (remark != null) SizedBox(width: 150, child: remark),
          ],
        ],
      ),
    );
  }
}
