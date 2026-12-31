import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Searches only word links already present in installed editions.
class LibraryConcordancePage extends StatefulWidget {
  const LibraryConcordancePage({
    super.key,
    this.sourceLanguage,
    this.targetLanguage,
    this.initialQuery,
    this.autoSearch = false,
  });
  final String? sourceLanguage, targetLanguage, initialQuery;
  final bool autoSearch;

  @override
  State<LibraryConcordancePage> createState() => _LibraryConcordancePageState();
}

class _LibraryConcordancePageState extends State<LibraryConcordancePage> {
  final _query = TextEditingController();
  String? _source, _target, _author;
  bool _doubtful = false, _busy = false, _initialized = false;
  int _generation = 0, _done = 0, _total = 0;
  LibraryConcordanceResult? _result;
  String? _error;
  (List<PackInfo>, String?, String, List<String>, String?, List<String>)? _filterCache;

  static bool _text(PackInfo info) => !const {'lexicon', 'forms'}.contains(info.references);

  ({List<String> languages, String? source, List<String> authors}) _filtersFor(
    List<PackInfo> packs,
  ) {
    final language = appLanguage;
    final cached = _filterCache;
    if (cached != null &&
        identical(cached.$1, packs) &&
        cached.$2 == _source &&
        cached.$3 == language) {
      return (languages: cached.$4, source: cached.$5, authors: cached.$6);
    }
    final texts = [
      for (final p in packs)
        if (_text(p)) p,
    ];
    final languages = {for (final i in texts) i.language}.toList()..sort();
    final source = languages.contains(_source) ? _source : null;
    final authors = {
      for (final i in texts)
        if (i.language == source && i.author != null) i.author!,
    }.toList()..sort();
    _filterCache = (packs, _source, language, languages, source, authors);
    return (languages: languages, source: source, authors: authors);
  }

  @override
  void initState() {
    super.initState();
    _source = widget.sourceLanguage;
    _target = widget.targetLanguage;
    if (widget.initialQuery case final q? when q.trim().isNotEmpty) {
      _query.text = q.trim();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final shelf = ShelfScope.of(context);
    final (:languages, :source, authors: _) = _filtersFor(shelf.packs);
    if (source != null && (_target == null || _target == source || !languages.contains(_target))) {
      final others = [
        for (final l in languages)
          if (l != source) l,
      ];
      if (others.isNotEmpty) {
        _target = others.contains(appLanguage) ? appLanguage : others.first;
      }
    }
    if (widget.autoSearch &&
        source != null &&
        _target != null &&
        _target != source &&
        _query.text.trim().isNotEmpty) {
      unawaited(_search());
    }
  }

  @override
  void dispose() {
    _generation++;
    _query.dispose();
    super.dispose();
  }

  void _reset() {
    _generation++;
    _busy = false;
    _result = null;
    _error = null;
  }

  Future<void> _search() async {
    final shelf = ShelfScope.of(context);
    final source = _source, target = _target, query = _query.text.trim();
    if (source == null || target == null || source == target || query.isEmpty || _busy) return;
    final generation = ++_generation;
    bool stopped() => !mounted || generation != _generation;
    setState(() {
      _busy = true;
      _done = _total = 0;
      _result = null;
      _error = null;
    });
    try {
      final result = await searchLibraryConcordance(
        installed: List.of(shelf.packs),
        open: shelf.openTransient,
        sourceLanguage: source,
        targetLanguage: target,
        query: query,
        author: _author,
        includeDoubtful: _doubtful,
        cancelled: stopped,
        progress: (done, total) {
          if (!stopped()) {
            setState(() {
              _done = done;
              _total = total;
            });
          }
        },
      );
      if (!stopped()) {
        setState(() {
          _result = result;
          _busy = false;
        });
      }
    } catch (e) {
      if (!stopped()) {
        setState(() {
          _error = e.toString();
          _busy = false;
        });
      }
    }
  }

  String _edition(Shelf shelf, String id) {
    final info = shelf.packById(id);
    return [?info?.shownTitle, ?info?.shownEdition, id].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final (:languages, :source, :authors) = _filtersFor(shelf.packs);
    final target = languages.contains(_target) && _target != source ? _target : null;
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Bilingual concordance'))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList.list(
                    children: [
                      Text(tr('Search stored word links across installed editions.')),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey(('source', source)),
                              initialValue: source,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: tr('Source language')),
                              items: [
                                for (final l in languages)
                                  DropdownMenuItem(value: l, child: Text('${trLanguage(l)} ($l)')),
                              ],
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(() {
                                      _reset();
                                      _source = value;
                                      if (_target == value) _target = null;
                                      _author = null;
                                    }),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey(('target', target)),
                              initialValue: target,
                              isExpanded: true,
                              decoration: InputDecoration(labelText: tr('Target language')),
                              items: [
                                for (final l in languages)
                                  if (l != source)
                                    DropdownMenuItem(
                                      value: l,
                                      child: Text('${trLanguage(l)} ($l)'),
                                    ),
                              ],
                              onChanged: _busy
                                  ? null
                                  : (value) => setState(() {
                                      _reset();
                                      _target = value;
                                    }),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey(('author', source, _author)),
                        initialValue: authors.contains(_author) ? _author : '',
                        isExpanded: true,
                        decoration: InputDecoration(labelText: tr('Author')),
                        items: [
                          DropdownMenuItem(value: '', child: Text(tr('All authors'))),
                          for (final author in authors)
                            DropdownMenuItem(value: author, child: Text(author)),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => setState(() {
                                _reset();
                                _author = value == '' ? null : value;
                              }),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _query,
                        enabled: !_busy,
                        onChanged: (_) => setState(_reset),
                        onSubmitted: (_) => unawaited(_search()),
                        decoration: InputDecoration(labelText: tr('Search form or lemma')),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(tr('Include doubtful links')),
                        subtitle: Text(tr('Link confidence is not human verification.')),
                        value: _doubtful,
                        onChanged: _busy
                            ? null
                            : (value) => setState(() {
                                _reset();
                                _doubtful = value;
                              }),
                      ),
                      if (_busy) ...[
                        LinearProgressIndicator(value: _total > 0 ? _done / _total : null),
                        Text(tr('Editions examined: {0}/{1}', [_done, _total])),
                        TextButton(onPressed: () => setState(_reset), child: Text(tr('Cancel'))),
                      ] else
                        FilledButton(
                          onPressed: source == null || target == null || _query.text.trim().isEmpty
                              ? null
                              : () => unawaited(_search()),
                          child: Text(tr('Search')),
                        ),
                      if (_error case final error?) Text(error),
                      if (result != null) ...[
                        Text(tr('Linked edition pairs searched: {0}', [result.pairs])),
                        if (result.unreadable.isNotEmpty)
                          Text(tr('Could not read: {0}', [result.unreadable.join(', ')])),
                        if (result.rows.isEmpty) Text(tr('No linked renderings found.')),
                      ],
                    ],
                  ),
                ),
                if (result != null)
                  SliverList.builder(
                    itemCount: result.rows.length,
                    itemBuilder: (context, index) {
                      final row = result.rows[index];
                      return ExpansionTile(
                        title: Text('${row.lemma} → ${row.rendering}'),
                        subtitle: Text(tr('Sure: {0}; doubtful: {1}', [row.sure, row.doubtful])),
                        children: [
                          for (final evidence in row.examples)
                            ListTile(
                              title: Text('${evidence.sourceForm} → ${evidence.targetForm}'),
                              subtitle: Text(
                                '${_edition(shelf, evidence.sourceId)} ${evidence.sourceRef}\n'
                                '${_edition(shelf, evidence.targetId)} ${evidence.targetRef}'
                                '${evidence.sure ? '' : '\n${tr('Doubtful link')}'}',
                              ),
                              leading: IconButton(
                                tooltip: tr('Open source occurrence'),
                                icon: const Icon(Icons.arrow_back),
                                onPressed: () => unawaited(
                                  openReader(
                                    context,
                                    evidence.sourceId,
                                    ref: evidence.sourceRef,
                                    word: evidence.sourceAnchor,
                                  ),
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: tr('Open target occurrence'),
                                icon: const Icon(Icons.arrow_forward),
                                onPressed: () => unawaited(
                                  openReader(
                                    context,
                                    evidence.targetId,
                                    ref: evidence.targetRef,
                                    word: evidence.targetAnchor,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
