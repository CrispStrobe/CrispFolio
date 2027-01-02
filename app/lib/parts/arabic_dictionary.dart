import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/arabic_study.dart';
import '../data/catalogue_cache.dart';
import '../data/shelf.dart';
import '../pages/reader_page.dart' show openReader;
import '../theme.dart' show readingStyle;
import '../words/words.dart';
import 'common.dart';
import 'offers.dart' show OfferTile;

String _title(CompactLexicalAsset a) =>
    a.id == chainBankId ? 'Arabic ChainBank 1.3 · Camel Morph 1.0' : 'Arabic WordNet 4.1';

void _notices(BuildContext context, ArabicStudy study, CompactLexicalAsset a) {
  final future = study.store.notices(a);
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(_title(a)),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Later<String>(future, (text) => SelectableText(text), explain: explain),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    ),
  );
}

/// Compact lexica have their own storage and receipts. Linked sentences are
/// ordinary reading packs, managed by the regular download controls.
class ArabicDictionaryDownloads extends StatelessWidget {
  const ArabicDictionaryDownloads({super.key, this.expanded = false, this.title});
  final String? title;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final study = shelf.arabicStudy..load();
    return ListenableBuilder(
      listenable: study,
      builder: (context, _) => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        initiallyExpanded: expanded,
        title: Text(title ?? tr('Arabic dictionaries and examples')),
        leading: const Icon(Icons.menu_book_outlined),
        children: [
          if (!study.loaded && study.error == null) const LinearProgressIndicator(),
          if (study.error case final problem?) ...[
            Message(explain(problem), icon: Icons.error_outline),
            if (!study.loaded) TextButton(onPressed: study.load, child: Text(tr('Retry'))),
          ],
          for (final a in arabicStudyAssets) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_title(a)),
              subtitle: Text(
                [
                  a.id == chainBankId
                      ? tr('Roots, glosses and generated forms')
                      : tr('AI-assisted definitions, unreviewed'),
                  'CC BY 4.0 · ${(a.files.values.fold<int>(0, (n, f) => n + f.bytes) / 1000000).toStringAsFixed(1)} MB',
                ].join('\n'),
              ),
              trailing: study.busy == a && !study.has(a)
                  ? IconButton(
                      onPressed: study.cancel,
                      tooltip: tr('Cancel'),
                      icon: const Icon(Icons.close),
                    )
                  : IconButton(
                      tooltip: study.has(a) ? tr('Remove') : tr('Download'),
                      icon: Icon(study.has(a) ? Icons.delete_outline : Icons.download),
                      onPressed: !study.loaded || study.busy != null
                          ? null
                          : () => study.change(a, install: !study.has(a)),
                    ),
            ),
            if (study.busy == a) LinearProgressIndicator(value: study.progress),
            if (study.has(a))
              ShortCredit('CC BY 4.0 · ${_title(a)}', onMore: () => _notices(context, study, a)),
          ],
          for (final id in const ['tatoeba-ar-en', 'tatoeba-ar-de'])
            if (catalogueLookup()[id] case final item?) OfferTile(item.entry),
        ],
      ),
    );
  }
}

/// One local query across two distinct dictionaries and installed citations.
/// The revision of the installed library is independent of download progress.
class ArabicDictionary extends StatefulWidget {
  const ArabicDictionary(
    this.word, {
    super.key,
    this.preferredId,
    this.lemmas = const [],
    this.camelLemma,
  });
  final String? camelLemma;
  final String word;
  final String? preferredId;
  final List<String> lemmas;
  @override
  State<ArabicDictionary> createState() => _ArabicDictionaryState();
}

class _ArabicDictionaryState extends State<ArabicDictionary> {
  String? _root;
  bool _exact = false;

  @override
  void didUpdateWidget(ArabicDictionary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.word != oldWidget.word) {
      _root = null;
      _exact = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final study = shelf.arabicStudy..load();
    return ListenableBuilder(
      listenable: study,
      builder: (context, _) {
        final sources = arabicStudyAssets.where(study.has);
        final primary = sources.firstOrNull;
        final roots = primary?.id == chainBankId;
        final root = roots ? _root : null;
        final word = root ?? widget.word;
        Widget results(CompactLexicalAsset a) => _SourceResults(
          key: ValueKey((
            study,
            a.id,
            word,
            root,
            _exact,
            widget.lemmas.join('|'),
            widget.camelLemma,
          )),
          study: study,
          asset: a,
          word: word,
          root: root != null,
          exact: _exact,
          lemmas: widget.lemmas,
          camelLemma: widget.camelLemma,
          onRoot: (root) => setState(() {
            _root = root;
            _exact = false;
          }),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (study.available) ...[
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(widget.word),
                    selected: root == null,
                    onSelected: (_) => setState(() => _root = null),
                  ),
                  if (roots)
                    ChoiceChip(
                      label: Text(root == null ? tr('Search as root') : tr('Root · {0}', [root])),
                      selected: root != null,
                      onSelected: (active) => setState(() {
                        _root = active ? widget.word : null;
                        _exact = false;
                      }),
                    ),
                  FilterChip(
                    label: Text(tr('Exact spelling')),
                    selected: _exact,
                    onSelected: (value) => setState(() => _exact = value),
                  ),
                ],
              ),
            ],
            if (root == null)
              _BundledVerbs(
                widget.word,
                _exact,
                !roots,
                key: ValueKey((widget.word, _exact, roots)),
              ),
            if (study.loaded && !study.available)
              Text(tr('Download ChainBank for roots and verb forms.')),
            // Keep the first occurrence next to the morphology. WordNet
            // has independent senses, sometimes dozens for one spelling.
            if (primary != null) results(primary),
            if (root == null)
              _Passages(
                key: ValueKey((shelf, widget.word, widget.preferredId, _exact)),
                exact: _exact,
                shelf: shelf,
                word: widget.word,
                preferred: widget.preferredId,
              ),
            if (root == null)
              for (final a in sources.skip(1)) results(a),
          ],
        );
      },
    );
  }
}

class _BundledVerbs extends StatefulWidget {
  const _BundledVerbs(this.word, this.exact, this.expand, {super.key});
  final String word;
  final bool exact, expand;

  @override
  State<_BundledVerbs> createState() => _BundledVerbsState();
}

class _BundledVerbsState extends State<_BundledVerbs> {
  late final _results = arabicVerbCandidates(widget.word, exact: widget.exact);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _results,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Message(explain(snapshot.error!));
      final hits = snapshot.data;
      if (hits == null || hits.isEmpty) return const SizedBox.shrink();
      return ExpansionTile(
        initiallyExpanded: widget.expand,
        tilePadding: EdgeInsets.zero,
        title: Text(tr('Possible lemma (CAMeL Morph)')),
        subtitle: Text(
          hits.map((h) => h.lemma).join('، '),
          textDirection: TextDirection.rtl,
          style: readingStyle(context, 'ar', 17, typed: true),
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final hit in hits) ...[
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SelectableText(hit.lemma, style: readingStyle(context, 'ar', 18, typed: true)),
                Text(tr('Root · {0}', [hit.root])),
              ],
            ),
            Wrap(
              spacing: 16,
              children: [
                if (hit.past.isNotEmpty) _Form(tr('Past'), hit.past),
                if (hit.present.isNotEmpty) _Form(tr('Present'), hit.present),
                if (hit.imperative.isNotEmpty) _Form(tr('Imperative'), hit.imperative),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(tr('Source evidence'), style: Theme.of(context).textTheme.labelMedium),
              children: [SelectableText(hit.evidence)],
            ),
          ],
          const Credit('CAMeL Morph MSA 1.0 © 2024 New York University Abu Dhabi · CC BY 4.0'),
        ],
      );
    },
  );
}

class _SourceResults extends StatefulWidget {
  const _SourceResults({
    super.key,
    required this.study,
    required this.asset,
    required this.word,
    required this.root,
    required this.exact,
    required this.lemmas,
    required this.camelLemma,
    required this.onRoot,
  });
  final ArabicStudy study;
  final CompactLexicalAsset asset;
  final String word;
  final bool root, exact;
  final String? camelLemma;
  final List<String> lemmas;
  final ValueChanged<String> onRoot;
  @override
  State<_SourceResults> createState() => _SourceResultsState();
}

class _SourceResultsState extends State<_SourceResults> {
  int _offset = 0, _selected = 0;
  late Future<ArabicPage> _page = _load();

  Future<ArabicPage> _load() => widget.study.lookup(
    widget.asset,
    widget.word,
    root: widget.root,
    exact: widget.exact,
    offset: _offset,
    lemmas: [
      ...widget.lemmas,
      if (!widget.root && !widget.exact && !widget.lemmas.contains(widget.camelLemma))
        ?widget.camelLemma,
    ],
  );
  String _label(ArabicReading reading, int number, int total) {
    final e = reading.entry;
    final gloss = (e['definitions'] as List<Object?>).cast<CompactLexicalJson>().firstOrNull;
    final sense = gloss?['text'] ?? trGrammar(explainWordClass(e['pos'] as String));
    return "$number / $total · ${arabicDisplayLemma(e)} · $sense";
  }

  void _move(int step) => setState(() {
    _selected = 0;
    _offset += step * ArabicStudy.pageSize;
    _page = _load();
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ShortCredit(
        '${_title(widget.asset)} · CC BY 4.0',
        onMore: () => _notices(context, widget.study, widget.asset),
      ),
      Later<ArabicPage>(_page, key: ObjectKey(_page), explain: explain, (page) {
        if (page.total == 0) return Text(tr('No matching entries.'));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (page.readings.first.entry['articleSuggestion'] == true)
              Text(tr('Possible match without the article · {0}', [page.term]))
            else if (page.term != widget.word &&
                page.term == widget.camelLemma &&
                !widget.lemmas.contains(page.term))
              Text('${tr('Possible lemma (CAMeL Morph)')} · ${page.term}')
            else if (page.term != widget.word)
              Text(tr('Edition lemma · {0}', [page.term])),
            Credit(
              widget.asset.id == chainBankId
                  ? tr('Unreviewed glosses. Generated forms and maṣdars are candidates.')
                  : tr('AI-assisted definitions, unreviewed'),
            ),
            if (widget.root)
              for (final r in page.readings) _Reading(r, widget.onRoot)
            else ...[
              if (page.readings.length > 1)
                Semantics(
                  label: tr('Readings'),
                  child: DropdownButton<int>(
                    value: _selected,
                    isExpanded: true,
                    itemHeight: null,
                    items: [
                      for (final (i, reading) in page.readings.indexed)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            _label(reading, _offset + i + 1, page.total),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (i) {
                      if (i != null) setState(() => _selected = i);
                    },
                  ),
                ),
              _Reading(page.readings[_selected], widget.onRoot, key: ValueKey(_selected)),
            ],
            if (page.total > ArabicStudy.pageSize)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: tr('Previous'),
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _offset > 0 ? () => _move(-1) : null,
                  ),
                  Flexible(
                    child: Text('${_offset + 1}–${_offset + page.readings.length} / ${page.total}'),
                  ),
                  IconButton(
                    tooltip: tr('Next'),
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _offset + page.readings.length < page.total ? () => _move(1) : null,
                  ),
                ],
              ),
          ],
        );
      }),
    ],
  );
}

class _Reading extends StatelessWidget {
  const _Reading(this.reading, this.onRoot, {super.key});
  final ArabicReading reading;
  final ValueChanged<String> onRoot;

  @override
  Widget build(BuildContext context) {
    final e = reading.entry;
    final root = e['root'] as String;
    final verb = e['pos'] == 'verb';
    final generated = (e['match'] as String).startsWith('generated');
    final chain = (e['source'] as CompactLexicalJson)['id'] == chainBankId;
    final theme = Theme.of(context).textTheme;
    final definitions = (e['definitions'] as List<Object?>).cast<CompactLexicalJson>();
    final labels = <String, String>{
      if (verb) ...{
        'past': tr('Past'),
        'present': tr('Present'),
        'imperative': tr('Imperative'),
      } else if (e['pos'] == 'noun' || e['pos'] == 'adj')
        'plural': tr('Plural'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SelectableText(
                arabicDisplayLemma(e),
                style: theme.headlineSmall,
                textDirection: TextDirection.rtl,
              ),
              Text(trGrammar(explainWordClass(e['pos'] as String))),
              if (root.isNotEmpty)
                ActionChip(label: Text(tr('Root · {0}', [root])), onPressed: () => onRoot(root)),
            ],
          ),
          if (generated) Text(tr('Matched a generated form'), style: theme.labelMedium),
          if ((e['match'] as String).endsWith('folded'))
            Text(tr('Diacritics ignored'), style: theme.labelMedium),
          for (final d in definitions)
            SelectableText(
              d['text'] as String,
              textDirection: d['language'] == 'ar' ? TextDirection.rtl : null,
            ),
          if (chain && definitions.isEmpty) Text(tr('No gloss. This entry may be hypothetical.')),
          if (chain && definitions.isNotEmpty)
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final label in labels.entries)
                  _Form(label.value, reading.forms[label.key] ?? const []),
                if (verb) _Form(tr('Possible maṣdar'), arabicMasdarDisplay(e, reading.masdars)),
              ],
            ),
          if (arabicPluralEvidence(e) case final credit?) Credit(credit),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('Source evidence'), style: theme.labelMedium),
            children: [
              SelectableText(
                [
                  e['reference'],
                  if (arabicDisplayLemma(e) != e['lemma']) e['lemma'],
                  e['id'],
                  if (e['pattern'] != '') e['pattern'],
                  for (final m in reading.masdars)
                    "${m['targetLemma']} · ${m['kind']} · ${m['reference']} · ${m['target']}",
                ].join('\n'),
                style: theme.bodySmall,
              ),
              if (chain)
                Credit(
                  tr(
                    'Past and present use he, imperative uses you (masculine singular). Plurals are indefinite nominatives. A dash means no supported form.',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form(this.label, this.forms);
  final String label;
  final List<String> forms;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelMedium),
      SelectableText(
        forms.isEmpty ? '—' : forms.join('، '),
        textDirection: TextDirection.rtl,
        style: readingStyle(context, 'ar', 17, typed: true),
      ),
    ],
  );
}

class _Passages extends StatefulWidget {
  const _Passages({
    super.key,
    required this.shelf,
    required this.word,
    required this.exact,
    this.preferred,
  });
  final bool exact;
  final Shelf shelf;
  final String word;
  final String? preferred;
  @override
  State<_Passages> createState() => _PassagesState();
}

class _PassagesState extends State<_Passages> {
  CancellationToken? _cancel;
  late Future<List<CompactLexicalExample>> _examples;

  @override
  void initState() {
    super.initState();
    widget.shelf.library.addListener(_refresh);
    _load();
  }

  void _refresh() => setState(_load);
  void _load() {
    _cancel?.cancel();
    _examples = compactLexicalExamples(
      widget.shelf,
      widget.word,
      preferredId: widget.preferred,
      exact: widget.exact,
      cancel: _cancel = CancellationToken(),
    );
  }

  @override
  void dispose() {
    widget.shelf.library.removeListener(_refresh);
    _cancel?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Later<List<CompactLexicalExample>>(
    _examples,
    key: ObjectKey(_examples),
    explain: explain,
    (examples) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(tr('Example passages')),
        if (examples.isEmpty)
          Text(
            tr('No example found in the texts searched. Download Tatoeba for linked sentences.'),
          ),
        if (examples.isNotEmpty) ...[
          _passage(context, examples.first),
          if (examples.length > 1)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(tr('More examples')),
              children: [for (final x in examples.skip(1)) _passage(context, x)],
            ),
        ],
      ],
    ),
  );

  Widget _passage(BuildContext context, CompactLexicalExample x) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SelectableText(
        x.text,
        textDirection: TextDirection.rtl,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (x.translation case final t?) SelectableText(t),
      TextButton(
        onPressed: () => openReader(context, x.id, ref: x.ref),
        child: Text(x.citation),
      ),
      Credit([x.credit, ?x.translationCredit].join('\n')),
      const Divider(),
    ],
  );
}
