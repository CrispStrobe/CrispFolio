import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/script_keys.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'names_page.dart';
import 'phrases_page.dart';
import 'search_all_page.dart';
import 'statistics_page.dart';
import '../parts/typed.dart';

/// Searches one text.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.pack, this.query});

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

  @override
  void initState() {
    super.initState();
    if (widget.query != null) _run();
  }

  /// Whose words the text has, if it says so.
  late final _speakers = speakersIn(widget.pack);

  /// The other books of the work, if there are any here.
  ({String title, List<String> ids})? _books;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _books = booksHere(ShelfScope.of(context), widget.pack.info);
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

  void _search() {
    _within = null;
    _error = null;
    _hits = _ranked = null;
    if (_field.text.trim().isEmpty) return;
    try {
      _query = Query.parse(_field.text)..checkLayers(widget.pack);
      _hits = _query!.run(widget.pack);
    } on FormatException catch (e) {
      _error = e.message;
    }
  }

  void _showStatistics() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StatisticsPage(pack: widget.pack, query: _field.text, hits: _hits),
    ),
  );

  String _part(int passage) => widget.pack.partOf(passage);

  @override
  Widget build(BuildContext context) {
    final info = widget.pack.info;
    final hits = _hits;
    final wider = hits == null ? null : withOtherSpellings(_field.text);
    final parts = <String, int>{};
    for (final h in hits ?? const <Hit>[]) {
      parts.update(_part(h.passage), (n) => n + 1, ifAbsent: () => 1);
    }
    final ordered = hits != null && _byRelevance
        ? _ranked ??= byRelevance(widget.pack, hits)
        : hits;
    final shown = _within == null
        ? ordered
        : [
            for (final h in ordered!)
              if (_part(h.passage) == _within) h,
          ];
    return Scaffold(
      appBar: AppBar(title: Text(info.shownTitle, overflow: TextOverflow.ellipsis)),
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
                                  hits.isEmpty
                                      ? tr('Nothing found')
                                      : tr(
                                          hits.length == 1
                                              ? 'Found in 1 passage, {1} times in all'
                                              : 'Found in {0} passages, {1} times in all',
                                          [
                                            grouped(hits.length),
                                            grouped(
                                              hits.fold<int>(0, (n, h) => n + h.spans.length),
                                            ),
                                          ],
                                        ),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                              if (hits.length > 1)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      if (parts.length > 1)
                                        ChoiceMenu<String?>(
                                          label: tr('Parts of the text'),
                                          icon: Icons.filter_list,
                                          value: _within,
                                          onChanged: (part) => setState(() => _within = part),
                                          options: [
                                            (null, tr('The whole text')),
                                            for (final MapEntry(key: part, value: n)
                                                in parts.entries)
                                              (part, '${shownRef(part, info.references)} ($n)'),
                                          ],
                                        ),
                                      FilterChip(
                                        label: Text(tr('Most telling first')),
                                        selected: _byRelevance,
                                        onSelected: (on) => setState(() => _byRelevance = on),
                                      ),
                                      TextButton(
                                        onPressed: _showStatistics,
                                        child: Text(tr('Statistics')),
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
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.format_list_numbered),
          title: Text(tr('Word statistics')),
          subtitle: Text(tr('Frequent and characteristic words of this text.')),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => StatisticsPage(pack: pack))),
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
