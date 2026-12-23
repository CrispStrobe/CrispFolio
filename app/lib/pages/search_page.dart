import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/passage_text.dart';
import '../theme.dart';
import 'reader_page.dart';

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
    _hits = null;
    if (_field.text.trim().isEmpty) return;
    try {
      _query = Query.parse(_field.text)..checkLayers(widget.pack);
      _hits = _query!.run(widget.pack);
    } on FormatException catch (e) {
      _error = e.message;
    }
  });

  String _part(int passage) => widget.pack.refs[passage].split('.').first;

  @override
  Widget build(BuildContext context) {
    final info = widget.pack.info;
    final hits = _hits;
    final parts = <String, int>{};
    for (final h in hits ?? const <Hit>[]) {
      parts.update(_part(h.passage), (n) => n + 1, ifAbsent: () => 1);
    }
    final shown = _within == null
        ? hits
        : [
            for (final h in hits!)
              if (_part(h.passage) == _within) h,
          ];
    return Scaffold(
      appBar: AppBar(title: Text(info.title, overflow: TextOverflow.ellipsis)),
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
                    itemBuilder: (context, i) => _HitTile(widget.pack, shown[i], _query!),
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

class _HitTile extends StatelessWidget {
  const _HitTile(this.pack, this.hit, this.query);

  final Pack pack;
  final Hit hit;
  final Query query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = pack.info;
    final start = pack.start(hit.passage), end = pack.end(hit.passage);
    var from = start, to = end;
    if (end - start > 80) {
      final span = hit.spans.first;
      from = span.start - 20 < start ? start : pack.writtenWord(span.start - 20).$1;
      to = span.end + 20 > end ? end : pack.writtenWord(span.end + 19).$2;
    }
    return InkWell(
      onTap: () => openReader(context, info.id, ref: pack.refs[hit.passage], query: query),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              displayRef(pack.refs[hit.passage], info.references),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.tertiary),
            ),
            PassageText(
              pack: pack,
              from: from,
              to: to,
              lead: from > start ? '… ' : pack.lead(hit.passage),
              style: readingStyle(context, info.language, ShelfScope.of(context).textSize * 0.95),
              marked: hit.spans,
            ),
          ],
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
      if (lemma != null && lemma.isNotEmpty) ('lemma:$lemma', 'All forms of a word.'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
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
