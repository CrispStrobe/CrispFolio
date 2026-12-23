import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import 'statistics_page.dart';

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

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _run() => setState(() {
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
  });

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
      appBar: AppBar(title: Text(info.title, overflow: TextOverflow.ellipsis)),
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
                child: TextField(
                  controller: _field,
                  autofocus: widget.query == null,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _run(),
                  style: readingStyle(context, info.language, 19).copyWith(height: 1.3),
                  decoration: InputDecoration(
                    labelText: 'Search',
                    errorText: _error,
                    errorMaxLines: 3,
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      icon: const Icon(Icons.search),
                      onPressed: _run,
                    ),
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
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Text(
                    hits.isEmpty
                        ? 'Nothing found'
                        : 'Found in ${hits.length} ${hits.length == 1 ? 'passage' : 'passages'}, '
                              '${hits.fold<int>(0, (n, h) => n + h.spans.length)} times in all',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                if (hits.length > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        FilterChip(
                          label: const Text('Most telling first'),
                          selected: _byRelevance,
                          onSelected: (on) => setState(() => _byRelevance = on),
                        ),
                        TextButton(onPressed: _showStatistics, child: const Text('Statistics')),
                      ],
                    ),
                  ),
                if (wider != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: OtherSpellings(
                      onPressed: () {
                        _field.text = wider;
                        _run();
                      },
                    ),
                  ),
                if (parts.length > 1)
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        for (final MapEntry(key: part, value: n) in parts.entries)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(
                              label: Text('${displayRef(part, info.references)}  $n'),
                              selected: _within == part,
                              onSelected: (on) => setState(() => _within = on ? part : null),
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                    itemCount: shown!.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, i) => HitTile(widget.pack, shown[i], _query!),
                  ),
                ),
              ],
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
    final layers = pack.searchLayers;
    final (a, b) = _words();
    final lemma = layers.contains('lemma')
        ? pack.layer('lemma')!.value(pack.start(0)).split(' ').first
        : null;
    final examples = [
      (a, 'One word. Accents, vowel points and capitals do not matter.'),
      ('"$a $b"', 'Words in this order.'),
      ('$a NEAR/5 $b', 'At most five words apart, in any order.'),
      ('$a -$b', 'Passages with the first word but without the second.'),
      ('$a*', 'Words that begin like this.'),
      ('$a~', 'Other spellings of scribes and early printers too.'),
      ('$a~1', 'Also with one wrong letter, as in scanned texts.'),
      if (lemma != null && lemma.isNotEmpty) ('lemma:$lemma', 'All forms of a word.'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.format_list_numbered),
          title: const Text('Word statistics'),
          subtitle: const Text('Frequent and characteristic words of this text.'),
          onTap: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => StatisticsPage(pack: pack))),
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
              'You can also search ${layers.where((l) => l != 'text' && l != 'form').join(', ')}, '
              'and join conditions on one word with &.',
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
