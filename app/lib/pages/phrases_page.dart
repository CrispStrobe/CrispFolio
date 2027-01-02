import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/deferred_page.dart';
import '../parts/script_keys.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import '../parts/typed.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reuse_page.dart' deferred as reuse_page;
import 'search_page.dart';

/// Words that stand together again and again in a text, or more often than in
/// another text.
class PhrasesPage extends StatefulWidget {
  const PhrasesPage({super.key, required this.pack});

  final Pack pack;

  @override
  State<PhrasesPage> createState() => _PhrasesPageState();
}

class _PhrasesPageState extends State<PhrasesPage> {
  Pack get _pack => widget.pack;
  final _find = TextEditingController();

  int? _length;
  var _least = 2;
  var _order = PhraseOrder.score;
  var _scope = 'text';

  /// The id of a text to compare with.
  String? _other;
  Object? _error;

  /// Null until they are counted.
  PhraseStatistics? _statistics;
  PhraseStatistics? _allCorpus;
  List<PhraseCount> _shown = const [];
  var _asked = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _find.addListener(() {
      if (_find.text != _asked) setState(_choose);
    });
    _scheduleCount(reset: false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _find.dispose();
    super.dispose();
  }

  /// Counting takes up to a second for a whole Bible, so the page comes first.
  void _scheduleCount({bool reset = true}) {
    final scope = _scope;
    final id = _other;
    _timer?.cancel();
    if (reset) {
      setState(() {
        if (scope == 'text') _statistics = null;
        _error = null;
      });
    }
    _timer = Timer(const Duration(milliseconds: 350), () => unawaited(_runCount(scope, id)));
  }

  Future<void> _runCount(String scope, String? id) async {
    if (!mounted || _scope != scope || _other != id) return;
    try {
      final shelf = ShelfScope.of(context);
      if (scope == 'all') {
        if (_allCorpus == null) {
          final ids = <String>{
            _pack.info.id,
            for (final item in shelf.items)
              if (isText(item.info) &&
                  item.info.language.split('-').first == _pack.info.language.split('-').first)
                item.info.id,
          };
          final packs = <Pack>[for (final pid in ids) await shelf.openTransient(pid)];
          if (!mounted || _scope != scope) return;
          _allCorpus = PhraseStatistics.of(packs);
        }
        setState(_choose);
        return;
      }
      final other = id == null ? null : await shelf.openTransient(id);
      if (!mounted || _scope != scope || _other != id) return;
      setState(() {
        _statistics = PhraseStatistics(_pack, other: other);
        _choose();
      });
    } catch (e) {
      if (mounted && _scope == scope && _other == id) setState(() => _error = e);
    }
  }

  void _choose() {
    _asked = _find.text;
    _shown = _scope == 'all'
        ? _allCorpus?.phrases(
                length: _length,
                minCount: _least,
                find: _asked,
                order: _order,
                limit: 300,
              ) ??
              const []
        : _statistics?.phrases(
                length: _length,
                minCount: _least,
                find: _asked,
                order: _order,
                limit: 300,
              ) ??
              const [];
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
      appBar: AppBar(
        title: Text(tr('Phrases'), overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Text reuse',
            icon: const Icon(Icons.compare_arrows),
            onPressed: () => unawaited(
              pushDeferredPage<void>(
                context,
                load: reuse_page.loadLibrary,
                builder: (_) => reuse_page.ReusePage(pack: _pack),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Typed(
                        _find,
                        languages: [info.language],
                        (direction) => TextField(
                          controller: _find,
                          textDirection: direction,
                          onSubmitted: (_) => ArabicTyping.finish(_find),
                          style: readingStyle(
                            context,
                            info.language,
                            19,
                            typed: true,
                          ).copyWith(height: 1.3),
                          decoration: InputDecoration(
                            labelText: tr('Find a phrase'),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: ScriptKeysButton.forLanguages(_find, [info.language]),
                          ),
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
                              if (value == null || value == _scope) return;
                              _scope = value;
                              _scheduleCount();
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
                            onSelected: (n) => setState(() {
                              _length = n;
                              _choose();
                            }),
                          ),
                          DropdownMenu<int>(
                            label: Text(tr('Minimum count')),
                            initialSelection: _least,
                            requestFocusOnTap: false,
                            dropdownMenuEntries: [
                              for (final n in const [2, 3, 5, 10, 20])
                                DropdownMenuEntry(value: n, label: '$n'),
                            ],
                            onSelected: (n) => setState(() {
                              _least = n!;
                              _choose();
                            }),
                          ),
                          DropdownMenu<PhraseOrder>(
                            label: Text(tr('Sort by')),
                            initialSelection: _order,
                            requestFocusOnTap: false,
                            dropdownMenuEntries: [
                              DropdownMenuEntry(
                                value: PhraseOrder.score,
                                label: tr('Distinctiveness'),
                              ),
                              DropdownMenuEntry(
                                value: PhraseOrder.frequency,
                                label: tr('Frequency'),
                              ),
                              DropdownMenuEntry(value: PhraseOrder.length, label: tr('Length')),
                              DropdownMenuEntry(
                                value: PhraseOrder.alphabet,
                                label: tr('Alphabetical'),
                              ),
                            ],
                            onSelected: (o) => setState(() {
                              _order = o!;
                              _choose();
                            }),
                          ),
                          if (_scope == 'text' && others.isNotEmpty)
                            DropdownMenu<String?>(
                              label: Text(tr('Compare with')),
                              initialSelection: _other,
                              requestFocusOnTap: false,
                              dropdownMenuEntries: [
                                DropdownMenuEntry(value: null, label: tr('No other text')),
                                for (final o in others)
                                  DropdownMenuEntry(value: o.id, label: o.shownTitle),
                              ],
                              onSelected: (id) {
                                if (id == _other) return;
                                _other = id;
                                _scheduleCount();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _scope == 'text' && _other != null
                            ? tr('More frequent here than in the other text.')
                            : tr('Recurrent phrases'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      if (_error case final error?)
                        Text(explain(error))
                      else if (_scope == 'all' ? _allCorpus == null : _statistics == null)
                        const Padding(
                          padding: EdgeInsets.only(top: 20),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_shown.isEmpty)
                        Text(tr('No recurring phrase found.')),
                    ],
                  ),
                ),
              ),
              if (_error == null &&
                  (_scope == 'all' ? _allCorpus != null : _statistics != null) &&
                  _shown.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                  sliver: SliverList.builder(
                    itemCount: _shown.length,
                    itemBuilder: (_, i) =>
                        _PhraseRow(_pack, _shown[i], compared: _scope == 'text' && _other != null),
                  ),
                )
              else
                const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhraseRow extends StatelessWidget {
  const _PhraseRow(this.pack, this.item, {required this.compared});

  final Pack pack;
  final PhraseCount item;
  final bool compared;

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
                if (compared)
                  Text(tr('{0} in the other', [grouped(item.there)]), style: theme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
