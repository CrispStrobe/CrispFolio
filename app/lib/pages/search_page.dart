import 'dart:async';
import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/deferred_page.dart';
import '../parts/hits.dart';
import '../parts/save_file.dart';
import '../parts/script_keys.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'names_page.dart';
import 'phrases_page.dart';
import 'search_all_page.dart';
import 'statistics_page.dart' deferred as _statistics_page;
import '../parts/typed.dart';

/// Searches one text.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.pack, this.query, this.section});
  final String? section;

  final Pack pack;
  final String? query;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _field = TextEditingController(text: widget.query);
  Query? _query;
  List<Hit>? _hits;

  /// The hits with the most telling passages first.
  List<Hit>? _ranked;
  bool _byRelevance = false;
  String? _error;

  /// Part of the text to which the results are limited.
  String? _within;

  Map<String, int> _parts = const {};
  List<Hit>? _shown;
  int _totalSpans = 0;
  String? _wider;

  @override
  void initState() {
    super.initState();
    if (widget.query != null) {
      _run();
      if (_hits != null && widget.section != null) {
        _within = widget.section;
        _recomputeShown();
      }
    }
  }

  /// Whose words the text has, if it says so.
  late final _speakers = speakersIn(widget.pack);

  /// The other books of the work, if there are any here.
  ({String title, List<String> ids})? _books;
  List<PackInfo>? _booksPacks;
  String? _booksLanguage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context);
    final language = FolioWords.of(context).language;
    if (!identical(_booksPacks, shelf.packs) || _booksLanguage != language) {
      _booksPacks = shelf.packs;
      _booksLanguage = language;
      _books = booksHere(shelf, widget.pack.info);
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _run() {
    ArabicTyping.finish(_field);
    setState(_search);
  }

  void _recomputeShown() {
    final hits = _hits;
    if (hits == null) {
      _shown = null;
      _totalSpans = 0;
      return;
    }
    final ordered = _byRelevance ? (_ranked ??= byRelevance(widget.pack, hits)) : hits;
    final shown = _within == null
        ? ordered
        : [
            for (final h in ordered)
              if (_part(h.passage) == _within) h,
          ];
    _shown = shown;
    var spans = 0;
    for (final h in shown) {
      spans += h.spans.length;
    }
    _totalSpans = spans;
  }

  void _search() {
    _within = null;
    _error = null;
    _hits = _ranked = _shown = null;
    _parts = const {};
    _totalSpans = 0;
    _wider = null;
    if (_field.text.trim().isEmpty) return;
    try {
      _query = Query.parse(_field.text)..checkLayers(widget.pack);
      final hits = _hits = _query!.run(widget.pack);
      _wider = withOtherSpellings(_field.text);
      final parts = <String, int>{};
      for (final h in hits) {
        parts.update(_part(h.passage), (n) => n + 1, ifAbsent: () => 1);
      }
      _parts = parts;
      _recomputeShown();
    } on FormatException catch (e) {
      _error = e.message;
    }
  }

  void _showStatistics(List<Hit> shown) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DeferredPage(
        load: _statistics_page.loadLibrary,
        builder: (_) =>
            _statistics_page.StatisticsPage(pack: widget.pack, query: _field.text, hits: shown),
      ),
    ),
  );

  String _part(int passage) => widget.pack.partOf(passage);

  Future<void> _openQueryBuilder() async {
    final built = await showDialog<String>(
      context: context,
      builder: (_) => _GuidedQueryBuilderDialog(pack: widget.pack),
    );
    if (built == null || built.trim().isEmpty || !mounted) return;
    _field.text = built;
    _run();
  }

  Future<void> _exportResults(List<Hit> shown, {required bool xlsx}) async {
    final shelf = ShelfScope.read(context);
    final bundle = buildSearchResultExport(
      [(widget.pack, shown)],
      query: _field.text.trim(),
      maxRows: 500,
      scopeSummary: widget.pack.info.id,
    );
    final bytes = xlsx
        ? exportSearchResultsXlsx(bundle)
        : utf8.encode(exportSearchResultsTsv(bundle));
    final ext = xlsx ? 'xlsx' : 'tsv';
    final name = '${widget.pack.info.id}-search.$ext';
    final ok = await saveFile(name, bytes);
    if (!mounted) return;
    if (ok) {
      shelf.notices.say(
        tr('Exported {0} of {1} matches', [bundle.exportedRows, bundle.totalMatchingSpans]),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.pack.info;
    final hits = _hits;
    final wider = _wider;
    final parts = _parts;
    final shown = _shown;
    return Scaffold(
      appBar: AppBar(
        title: Text(info.shownTitle, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const ValueKey('open-query-builder'),
            tooltip: tr('Query builder'),
            icon: const Icon(Icons.tune),
            onPressed: () => unawaited(_openQueryBuilder()),
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Typed(
                  _field,
                  languages: [info.language],
                  (direction) => TextField(
                    controller: _field,
                    textDirection: direction,
                    autofocus: widget.query == null,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _run(),
                    style: readingStyle(
                      context,
                      info.language,
                      19,
                      typed: true,
                    ).copyWith(height: 1.3),
                    decoration: InputDecoration(
                      labelText: tr('Search'),
                      errorText: _error,
                      errorMaxLines: 3,
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ?ScriptKeysButton.forLanguages(_field, [info.language]),
                          IconButton(
                            tooltip: tr('Search'),
                            icon: const Icon(Icons.search),
                            onPressed: _run,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_books case final books?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextButton.icon(
                      icon: const Icon(Icons.library_books_outlined, size: 18),
                      label: Text(tr('Search in all books of {0}', [books.title])),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SearchAllPage(initialQuery: _field.text, books: books),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_speakers.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: ChoiceMenu<String?>(
                      label: tr('Whose words'),
                      icon: Icons.format_quote,
                      value: speakerIn(_field.text),
                      onChanged: (name) {
                        _field.text = withSpeaker(_field.text, name);
                        _run();
                      },
                      options: [
                        (null, tr('Words of anybody')),
                        for (final MapEntry(key: name, value: n) in _speakers.entries)
                          (name, '$name ($n)'),
                      ],
                    ),
                  ),
                ),
              if (hits == null)
                Expanded(
                  child: _Help(widget.pack, (q) {
                    _field.text = q;
                    _run();
                  }),
                )
              else
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                    // What stands above the passages scrolls with them: a phone has no room for both.
                    itemCount: shown!.length + 1,
                    separatorBuilder: (_, i) => i == 0 ? const SizedBox.shrink() : const Divider(),
                    itemBuilder: (context, i) => i > 0
                        ? HitTile(widget.pack, shown[i - 1], _query!)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Text(
                                  shown.isEmpty
                                      ? tr('Nothing found')
                                      : tr(
                                          shown.length == 1
                                              ? 'Found in 1 passage, {1} times in all'
                                              : 'Found in {0} passages, {1} times in all',
                                          [grouped(shown.length), grouped(_totalSpans)],
                                        ),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                              if (hits.length > 1 || _within != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      if (parts.length > 1 || _within != null)
                                        ChoiceMenu<String?>(
                                          label: tr('Parts of the text'),
                                          icon: Icons.filter_list,
                                          value: _within,
                                          onChanged: (part) => setState(() {
                                            _within = part;
                                            _recomputeShown();
                                          }),
                                          options: [
                                            (null, tr('The whole text')),
                                            if (_within != null && !parts.containsKey(_within))
                                              (
                                                _within,
                                                '${_sectionName(widget.pack, _within!)} (0)',
                                              ),
                                            for (final MapEntry(key: part, value: n)
                                                in parts.entries)
                                              (part, '${_sectionName(widget.pack, part)} ($n)'),
                                          ],
                                        ),
                                      FilterChip(
                                        label: Text(tr('Most telling first')),
                                        selected: _byRelevance,
                                        onSelected: (on) => setState(() {
                                          _byRelevance = on;
                                          _recomputeShown();
                                        }),
                                      ),
                                      TextButton(
                                        onPressed: shown.isEmpty
                                            ? null
                                            : () => _showStatistics(shown),
                                        child: Text(tr('Statistics')),
                                      ),
                                    ],
                                  ),
                                ),
                              if (shown.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      TextButton.icon(
                                        key: const ValueKey('export-search-tsv'),
                                        icon: const Icon(Icons.download_outlined, size: 16),
                                        label: Text(tr('Export TSV')),
                                        onPressed: () =>
                                            unawaited(_exportResults(shown, xlsx: false)),
                                      ),
                                      TextButton.icon(
                                        key: const ValueKey('export-search-xlsx'),
                                        icon: const Icon(Icons.table_chart_outlined, size: 16),
                                        label: Text(tr('Export XLSX')),
                                        onPressed: () =>
                                            unawaited(_exportResults(shown, xlsx: true)),
                                      ),
                                    ],
                                  ),
                                ),
                              if (wider != null)
                                OtherSpellings(
                                  onPressed: () {
                                    _field.text = wider;
                                    _run();
                                  },
                                ),
                            ],
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Help extends StatelessWidget {
  const _Help(this.pack, this.onTry);

  final Pack pack;
  final void Function(String query) onTry;

  @override
  Widget build(BuildContext context) {
    final layers = pack.queryLayers;
    final (a, b) = _words();
    final lemma = layers.contains('lemma')
        ? pack.layer('lemma')!.value(pack.start(0)).split(' ').first
        : null;
    final examples = [
      (a, tr('One word. Accents, vowel points and capitals do not matter.')),
      ('"$a $b"', tr('Words in this order.')),
      ('$a NEAR/5 $b', tr('At most five words apart, in any order.')),
      ('$a -$b', tr('Passages with the first word but without the second.')),
      ('$a*', tr('Words that begin like this.')),
      ('$a~', tr('Other spellings of scribes and early printers too.')),
      ('$a~1', tr('Also with one wrong letter, as in scanned texts.')),
      if (lemma != null && lemma.isNotEmpty) ('lemma:$lemma', tr('All forms of a word.')),
      if (layers.contains('pos'))
        (
          '([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]',
          tr('Token sequences with grouping and alternation.'),
        ),
      if (layers.contains('pos') && layers.contains('morph'))
        (
          'a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within s',
          tr('Labeled morphological agreement within a sentence.'),
        ),
      if (layers.contains('pos') && (pack.hasLayer('head') || pack.hasGraph))
        (
          'v:[pos="VERB"] []* n:[pos="NOUN"] :: dep(v, n, "obj")',
          tr('Syntactic dependency linked through the corpus graph.'),
        ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.format_list_numbered),
          title: Text(tr('Word statistics')),
          subtitle: Text(tr('Frequent and characteristic words of this text.')),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DeferredPage(
                load: _statistics_page.loadLibrary,
                builder: (_) => _statistics_page.StatisticsPage(pack: pack),
              ),
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.repeat),
          title: Text(tr('Recurrent phrases')),
          subtitle: Text(tr('Frequent word sequences, ranked by distinctiveness.')),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => PhrasesPage(pack: pack))),
        ),
        if (layers.contains(nameLayer))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.place_outlined),
            title: Text(tr('Names')),
            subtitle: Text(tr('Persons, places and peoples in this text.')),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => NamesPage(pack: pack))),
          ),
        const Divider(),
        for (final (query, meaning) in examples)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(query, style: readingStyle(context, pack.info.language, 19)),
            subtitle: Text(meaning),
            onTap: () => onTry(query),
          ),
        if (layers.contains('morph'))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              tr(
                'You can also search {0}, '
                'and join conditions on one word with &.',
                [layers.where((l) => l != 'text' && l != 'form').join(', ')],
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  /// Two neighbouring words of the text, as examples that find something.
  (String, String) _words() {
    String plain(String word) =>
        String.fromCharCodes(decompose(word).where((rune) => !isMark(rune)));
    final words = <String>[];
    for (var t = 0; t < pack.tokenCount && t < 200 && words.length < 2;) {
      final (from, to) = pack.writtenWord(t);
      final word = plain([for (var i = from; i < to; i++) pack.layer('text')!.value(i)].join());
      word.length > 1 ? words.add(word) : words.clear();
      t = to;
    }
    return words.length == 2 ? (words[0], words[1]) : ('a', 'b');
  }
}

String _sectionName(Pack pack, String part) {
  final n = int.tryParse(part);
  if (isQuran(pack) && n != null && n > 0 && n <= suras.length) {
    return '$n ${suras[n - 1].name}';
  }
  return shownRef(part, pack.info.references);
}

final _wordSearchDisallowed = RegExp(r'[\s&|*"~?]');

/// A reproducible search built from the layers on a selected word or segment.
/// Conditions joined by & must describe one token, even in a mixed passage.
class WordSearchPage extends StatefulWidget {
  const WordSearchPage({super.key, required this.pack, required this.token});
  final Pack pack;
  final int token;
  @override
  State<WordSearchPage> createState() => _WordSearchPageState();
}

class _WordSearchPageState extends State<WordSearchPage> {
  late final pack = widget.pack;
  late final part = pack.token(widget.token);
  late final section = pack.partOf(pack.passageOf(widget.token));
  late final filters = _choices();
  late final selected = <String>{if (filters.isNotEmpty) filters.keys.first};
  bool same = true, local = false;
  Map<String, String> _choices() {
    final options = <String, String>{};
    void add(String layer, String title, {bool exact = false}) {
      final value = part[layer];
      if (value == null || value.isEmpty || !pack.queryLayers.contains(layer)) return;
      for (final v in layer == 'morph' ? value.split('|') : [value]) {
        if (v.isEmpty || v.contains(_wordSearchDisallowed)) continue;
        final described = layer == 'morph' ? explainMorphology(v, pack.info.language) : null;
        final display = described == null || described.isEmpty ? v : '${trGrammar(described)} ($v)';
        options['$layer${exact ? '=' : ':'}$v'] = '$title · $display';
      }
    }

    add('lemma', tr('Lemma'), exact: true);
    add('root', tr('Root'));
    add('strong', tr('Strong’s number'));
    add('text', tr('Exact spelling'), exact: true);
    add('pos', tr('Word class'));
    add('tag', tr('Source tag'));
    add('morph', tr('Parsing'));
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final query = filters.keys.where(selected.contains).join(same ? '&' : ' ');
    return PageFrame(
      title: tr('Build word search'),
      children: [
        SectionTitle(pack.info.shownTitle),
        Text(part['text']!, style: readingStyle(context, pack.info.language, 26)),
        Wrap(
          spacing: 6,
          children: [
            for (final e in filters.entries)
              FilterChip(
                label: Text(e.value),
                selected: selected.contains(e.key),
                onSelected: (on) => setState(() {
                  if (on) {
                    selected.add(e.key);
                  } else {
                    selected.remove(e.key);
                  }
                }),
              ),
          ],
        ),
        if (selected.length > 1)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Match on one token')),
            subtitle: Text(
              same
                  ? tr('One token must meet all conditions.')
                  : tr('Different words in the passage may match.'),
            ),
            value: same,
            onChanged: (v) => setState(() => same = v),
          ),
        if (pack.parts.length > 1)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Only in {0}', [_sectionName(pack, section)])),
            value: local,
            onChanged: (v) => setState(() => local = v),
          ),
        if (query.isNotEmpty) SelectableText(query, textDirection: TextDirection.ltr),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.search),
          label: Text(tr('Search')),
          onPressed: query.isEmpty
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        SearchPage(pack: pack, query: query, section: local ? section : null),
                  ),
                ),
        ),
      ],
    );
  }
}

class _TermRowState {
  _TermRowState() : controller = TextEditingController();
  final TextEditingController controller;
  QueryTermField field = QueryTermField.form;
  bool wildcardSuffix = false;
  bool cliticAware = false;
}

class _GuidedQueryBuilderDialog extends StatefulWidget {
  const _GuidedQueryBuilderDialog({required this.pack});

  final Pack pack;

  @override
  State<_GuidedQueryBuilderDialog> createState() => _GuidedQueryBuilderDialogState();
}

class _GuidedQueryBuilderDialogState extends State<_GuidedQueryBuilderDialog> {
  final List<_TermRowState> _rows = [_TermRowState()];
  QueryProximityMode _proximity = QueryProximityMode.samePassage;
  int _maxGap = 5;

  @override
  void dispose() {
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  GuidedQuerySpec _buildSpec() => GuidedQuerySpec(
    terms: [
      for (final r in _rows)
        GuidedQueryTerm(
          field: r.field,
          alternatives: [
            for (final a in r.controller.text.split(','))
              if (a.trim().isNotEmpty) a.trim(),
          ],
          wildcardSuffix: r.wildcardSuffix,
          cliticAware: r.cliticAware,
        ),
    ],
    proximity: _proximity,
    maxGap: _maxGap,
  );

  String _fieldLabel(QueryTermField f) => switch (f) {
    QueryTermField.form => tr('Form'),
    QueryTermField.exact => tr('Exact'),
    QueryTermField.lemma => tr('Lemma'),
    QueryTermField.root => tr('Root'),
  };

  @override
  Widget build(BuildContext context) {
    final spec = _buildSpec();
    final preview = spec.buildQueryString();
    final audit = spec.auditPack(widget.pack);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: Text(tr('Query builder')),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (idx, row) in _rows.indexed) ...[
                if (idx > 0) const SizedBox(height: 10),
                Row(
                  children: [
                    DropdownButton<QueryTermField>(
                      key: ValueKey('builder-field-$idx'),
                      value: row.field,
                      items: [
                        for (final f in QueryTermField.values)
                          DropdownMenuItem(value: f, child: Text(_fieldLabel(f))),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => row.field = v);
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: ValueKey('builder-term-$idx'),
                        controller: row.controller,
                        decoration: InputDecoration(
                          labelText: tr('Alternatives (comma-separated)'),
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (_rows.length > 1)
                      IconButton(
                        tooltip: tr('Delete'),
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => _rows.removeAt(idx).controller.dispose()),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (row.field != QueryTermField.exact)
                      FilterChip(
                        key: ValueKey('builder-wildcard-$idx'),
                        visualDensity: VisualDensity.compact,
                        label: Text(tr('Wildcard')),
                        selected: row.wildcardSuffix,
                        onSelected: (v) => setState(() => row.wildcardSuffix = v),
                      ),
                    if (row.field == QueryTermField.form)
                      FilterChip(
                        key: ValueKey('builder-clitic-$idx'),
                        visualDensity: VisualDensity.compact,
                        label: Text(tr('Clitic-aware')),
                        selected: row.cliticAware,
                        onSelected: (v) => setState(() => row.cliticAware = v),
                      ),
                  ],
                ),
              ],
              if (_rows.length < 4)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: const ValueKey('builder-add-term'),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(tr('Add term')),
                    onPressed: () => setState(() => _rows.add(_TermRowState())),
                  ),
                ),
              const Divider(),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    key: const ValueKey('builder-prox-passage'),
                    visualDensity: VisualDensity.compact,
                    label: Text(tr('Same passage')),
                    selected: _proximity == QueryProximityMode.samePassage,
                    onSelected: (_) => setState(() => _proximity = QueryProximityMode.samePassage),
                  ),
                  ChoiceChip(
                    key: const ValueKey('builder-prox-ordered'),
                    visualDensity: VisualDensity.compact,
                    label: Text(tr('Ordered proximity')),
                    selected: _proximity == QueryProximityMode.orderedProximity,
                    onSelected: (_) =>
                        setState(() => _proximity = QueryProximityMode.orderedProximity),
                  ),
                  ChoiceChip(
                    key: const ValueKey('builder-prox-unordered'),
                    visualDensity: VisualDensity.compact,
                    label: Text(tr('Unordered proximity')),
                    selected: _proximity == QueryProximityMode.unorderedProximity,
                    onSelected: (_) =>
                        setState(() => _proximity = QueryProximityMode.unorderedProximity),
                  ),
                ],
              ),
              if (_proximity != QueryProximityMode.samePassage) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${tr('Max gap')}:', style: textTheme.bodySmall),
                    for (final g in const [0, 2, 5, 10])
                      ChoiceChip(
                        key: ValueKey('builder-gap-$g'),
                        visualDensity: VisualDensity.compact,
                        label: Text('$g'),
                        selected: _maxGap == g,
                        onSelected: (_) => setState(() => _maxGap = g),
                      ),
                  ],
                ),
              ],
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('query-builder-preview'),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SelectableText(
                    preview,
                    style: textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                  ),
                ),
              ],
              if (!audit.supported) ...[
                const SizedBox(height: 8),
                Text(
                  audit.warnings.join(' '),
                  key: const ValueKey('query-builder-layer-warning'),
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancel'))),
        FilledButton(
          key: const ValueKey('query-builder-apply'),
          onPressed: preview.isEmpty ? null : () => Navigator.of(context).pop(preview),
          child: Text(tr('Apply query')),
        ),
      ],
    );
  }
}
