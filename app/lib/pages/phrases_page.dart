import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'search_page.dart';

/// Recurrent phrases of one text, ranked like The Plato Reader's phrase index.
class PhrasesPage extends StatefulWidget {
  const PhrasesPage({super.key, required this.pack});

  final Pack pack;

  @override
  State<PhrasesPage> createState() => _PhrasesPageState();
}

class _PhrasesPageState extends State<PhrasesPage> {
  Pack get _pack => widget.pack;
  late final _index = PhraseStatistics(_pack);
  final _find = TextEditingController();

  int? _length;
  int _minCount = 2;
  String _sort = 'score';
  String _scope = 'text';
  String? _otherId;
  PhraseCorpus? _allCorpus;
  String? _error;
  Future<List<PhraseCount>>? _future;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _future = _load();
  }

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  Future<List<PhraseCount>> _load() async {
    final shelf = ShelfScope.of(context);
    final lengths = _length == null ? const {2, 3, 4, 5} : {_length!};
    final prefix = _find.text.trim().isEmpty ? null : fold(_find.text.trim(), _pack.info.language);
    List<PhraseCount> found;
    if (_scope == 'all') {
      if (_allCorpus == null) {
        final ids = <String>{
          _pack.info.id,
          for (final item in shelf.items)
            if (isText(item.info) &&
                item.info.language.split('-').first == _pack.info.language.split('-').first)
              item.info.id,
        };
        final packs = <Pack>[];
        for (final id in ids) {
          packs.add(await shelf.open(id));
        }
        _allCorpus = PhraseCorpus(packs);
      }
      return _allCorpus!.phrases(
        length: _length,
        minCount: _minCount,
        prefix: _find.text,
        sort: _sort,
        limit: 300,
      );
    }
    if (_otherId == null) {
      found = _index.phrases(
        length: _length,
        minCount: _minCount,
        prefix: _find.text,
        sort: _sort,
        limit: 300,
      );
    } else {
      final other = await shelf.open(_otherId!);
      found = PhraseStatistics.characteristic(
        _pack,
        other,
        lengths: lengths,
        limit: 400,
      ).where((p) => p.count >= _minCount && (prefix == null || p.key.startsWith(prefix))).toList();
      if (_sort == 'frequency') {
        found.sort((a, b) => b.count.compareTo(a.count));
      } else if (_sort == 'length') {
        found.sort(
          (a, b) =>
              a.length == b.length ? b.score.compareTo(a.score) : a.length.compareTo(b.length),
        );
      } else if (_sort == 'alphabetical') {
        found.sort((a, b) => a.phrase.toLowerCase().compareTo(b.phrase.toLowerCase()));
      } else {
        found.sort((a, b) => b.score.compareTo(a.score));
      }
      found = found.take(300).toList();
    }
    return found;
  }

  void _run() => setState(() {
    _error = null;
    _future = _load();
  });

  void _compare(String? id) {
    setState(() {
      _otherId = id;
      _error = null;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final info = _pack.info;
    final others = [
      for (final item in ShelfScope.of(context).items)
        if (item.info.id != info.id &&
            isText(item.info) &&
            item.info.language.split('-').first == info.language.split('-').first)
          item.info,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(tr('Phrases'), overflow: TextOverflow.ellipsis)),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              TextField(
                controller: _find,
                onChanged: (_) => _run(),
                decoration: InputDecoration(
                  labelText: tr('Find a phrase'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownMenu<String>(
                    label: Text(tr('Phrases from')),
                    initialSelection: _scope,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: 'text', label: tr('This text')),
                      DropdownMenuEntry(value: 'all', label: tr('All installed texts')),
                    ],
                    onSelected: (value) {
                      if (value == null) return;
                      _scope = value;
                      _run();
                    },
                  ),
                  DropdownMenu<int?>(
                    label: Text(tr('Length')),
                    initialSelection: _length,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: null, label: tr('All lengths')),
                      for (final n in const [2, 3, 4, 5])
                        DropdownMenuEntry(value: n, label: tr('{0} words', [n])),
                    ],
                    onSelected: (n) {
                      _length = n;
                      _run();
                    },
                  ),
                  DropdownMenu<int>(
                    label: Text(tr('Minimum count')),
                    initialSelection: _minCount,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      for (final n in const [2, 3, 4, 5]) DropdownMenuEntry(value: n, label: '$n'),
                    ],
                    onSelected: (n) {
                      if (n == null) return;
                      _minCount = n;
                      _run();
                    },
                  ),
                  DropdownMenu<String>(
                    label: Text(tr('Sort by')),
                    initialSelection: _sort,
                    requestFocusOnTap: false,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: 'score', label: tr('Distinctiveness')),
                      DropdownMenuEntry(value: 'frequency', label: tr('Frequency')),
                      DropdownMenuEntry(value: 'length', label: tr('Length')),
                      DropdownMenuEntry(value: 'alphabetical', label: tr('Alphabetical')),
                    ],
                    onSelected: (s) {
                      if (s == null) return;
                      _sort = s;
                      _run();
                    },
                  ),
                  if (_scope == 'text' && others.isNotEmpty)
                    DropdownMenu<String?>(
                      label: Text(tr('Compare with')),
                      initialSelection: _otherId,
                      requestFocusOnTap: false,
                      dropdownMenuEntries: [
                        DropdownMenuEntry(value: null, label: tr('No other text')),
                        for (final o in others) DropdownMenuEntry(value: o.id, label: o.shownTitle),
                      ],
                      onSelected: _compare,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _scope == 'text' && _otherId != null
                    ? tr('More frequent here than in the other text.')
                    : tr('Recurrent phrases'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_error != null)
                Padding(padding: const EdgeInsets.only(top: 12), child: Text(explain(_error!))),
              FutureBuilder<List<PhraseCount>>(
                future: _future,
                builder: (context, snapshot) => switch (snapshot) {
                  AsyncSnapshot(:final error?) => Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(explain(error)),
                  ),
                  AsyncSnapshot(:final data?) =>
                    data.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(tr('No recurring phrase found.')),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [for (final item in data) _PhraseRow(_pack, item)],
                          ),
                  _ => const Padding(
                    padding: EdgeInsets.only(top: 28),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhraseRow extends StatelessWidget {
  const _PhraseRow(this.pack, this.item);

  final Pack pack;
  final PhraseCount item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SearchPage(pack: pack, query: '"${item.phrase}"'),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                item.phrase,
                style: readingStyle(context, pack.info.language, 19).copyWith(height: 1.35),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  grouped(item.count),
                  style: theme.bodyLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(decimal(item.score.toStringAsFixed(1)), style: theme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
