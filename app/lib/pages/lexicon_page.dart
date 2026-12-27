import 'dart:async';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/hits.dart';
import '../parts/script_keys.dart';
import '../parts/status_bar.dart';
import '../parts/typed.dart';
import '../theme.dart';
import '../words/words.dart';
import 'search_all_page.dart';

/// The dictionary forms of all texts in one language, with how often they come.
/// Each leads to the places where it is.
class LexiconPage extends StatefulWidget {
  const LexiconPage({super.key});

  @override
  State<LexiconPage> createState() => _LexiconPageState();
}

class _LexiconPageState extends State<LexiconPage> {
  final _find = TextEditingController();
  String? _language;
  String? _author;
  bool _alphabetical = false;
  int _loadGeneration = 0;
  List<String> _scopeIds = const [];

  /// Null until all texts are read.
  Lexicon? _lexicon;
  Object? _error;
  var _read = 0, _toRead = 0;
  List<LexiconEntry> _shown = const [];
  var _asked = '';

  static String _short(PackInfo info) => info.language.split('-').first;

  @override
  void initState() {
    super.initState();
    _find.addListener(() {
      if (_find.text != _asked) setState(_choose);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_language != null) return;
    final shelf = ShelfScope.of(context);
    final languages = {
      for (final i in shelf.items)
        if (isText(i.info)) _short(i.info),
    };
    final active = shelf.activeLanguage;
    _language = languages.contains(active) ? active : languages.firstOrNull;
    if (_language != null) unawaited(_load());
  }

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  /// Reads one text after the other, so that not all are in memory at once and
  /// the page can show how far it is.
  Future<void> _load() async {
    final shelf = ShelfScope.of(context), language = _language, author = _author;
    final generation = ++_loadGeneration;
    final ids = [
      for (final i in shelf.items)
        if (isText(i.info) &&
            _short(i.info) == language &&
            (author == null || i.info.author == author))
          i.info.id,
    ];
    _scopeIds = ids;
    _lexicon = null;
    _error = null;
    _read = 0;
    _toRead = ids.length;
    final lexicon = Lexicon(const []);
    try {
      for (final id in ids) {
        final pack = await shelf.openTransient(id);
        if (!mounted || _loadGeneration != generation) return;
        lexicon.add(pack);
        setState(() => _read++);
        // Lets the page be drawn.
        await Future<void>.delayed(Duration.zero);
        if (!mounted || _loadGeneration != generation) return;
      }
      setState(() {
        _lexicon = lexicon;
        _choose();
      });
    } catch (e) {
      if (mounted && _loadGeneration == generation) setState(() => _error = e);
    }
  }

  void _choose() {
    _asked = _find.text;
    _shown = _lexicon?.find(_asked, _language!, alphabetical: _alphabetical).toList() ?? const [];
  }

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context);
    final languages = {
      for (final i in ShelfScope.of(context).items)
        if (isText(i.info)) _short(i.info),
    }.toList()..sort((a, b) => trLanguage(a).compareTo(trLanguage(b)));
    final authors = {
      for (final i in ShelfScope.of(context).items)
        if (isText(i.info) && _short(i.info) == _language && i.info.author != null) i.info.author!,
    }.toList()..sort();
    final lexicon = _lexicon;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Lexicon'), overflow: TextOverflow.ellipsis)),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                sliver: SliverList.list(
                  children: [
                    if (languages.length > 1) ...[
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _language,
                        decoration: InputDecoration(labelText: tr('Language')),
                        items: [
                          for (final l in languages)
                            DropdownMenuItem(value: l, child: Text(trLanguage(l))),
                        ],
                        onChanged: (language) {
                          if (language == null || language == _language) return;
                          setState(() {
                            _language = language;
                            _author = null;
                          });
                          unawaited(_load());
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (authors.length > 1) ...[
                      DropdownButtonFormField<String>(
                        key: ValueKey(_language),
                        isExpanded: true,
                        initialValue: _author ?? '',
                        decoration: InputDecoration(labelText: tr('Author')),
                        items: [
                          DropdownMenuItem(value: '', child: Text(tr('All authors'))),
                          for (final author in authors)
                            DropdownMenuItem(value: author, child: Text(author)),
                        ],
                        onChanged: (author) {
                          setState(() => _author = author == '' ? null : author);
                          unawaited(_load());
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<bool>(
                      isExpanded: true,
                      initialValue: _alphabetical,
                      decoration: InputDecoration(labelText: tr('Sort by')),
                      items: [
                        DropdownMenuItem(value: false, child: Text(tr('Frequency'))),
                        DropdownMenuItem(value: true, child: Text(tr('Alphabetical'))),
                      ],
                      onChanged: (value) => setState(() {
                        _alphabetical = value ?? false;
                        _choose();
                      }),
                    ),
                    const SizedBox(height: 12),
                    Typed(
                      _find,
                      languages: [?_language],
                      (direction) => TextField(
                        controller: _find,
                        textDirection: direction,
                        decoration: InputDecoration(
                          labelText: tr('Dictionary form or meaning'),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: ScriptKeysButton.forLanguages(_find, [?_language]),
                        ),
                      ),
                    ),
                    if (lexicon != null && lexicon.texts > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        [
                          words.plural(_shown.length, '1 word', '{0} words'),
                          words.plural(lexicon.texts, 'from 1 text', 'from {0} texts'),
                          if (lexicon.without > 0)
                            words.plural(
                              lexicon.without,
                              '1 text has no dictionary forms',
                              '{0} texts have no dictionary forms',
                            ),
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (_error case final error?)
                _middle(Text(explain(error), textAlign: TextAlign.center))
              else if (_language != null && lexicon == null)
                _middle(
                  CircularProgressIndicator(
                    value: _read == 0 || _toRead < 2 ? null : _read / _toRead,
                  ),
                )
              else if (_shown.isEmpty)
                _middle(
                  Text(
                    (lexicon?.texts ?? 0) == 0
                        ? tr(
                            'No dictionary forms yet. Add a text with analysis, such as GLAUx or MACULA.',
                          )
                        : tr('Nothing found'),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                  sliver: SliverList.separated(
                    itemCount: _shown.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) => _LemmaTile(
                      _shown[i],
                      _language!,
                      books: _author == null ? null : (title: _author!, ids: _scopeIds),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _middle(Widget child) => SliverFillRemaining(
    hasScrollBody: false,
    child: Center(
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    ),
  );
}

class _LemmaTile extends StatelessWidget {
  const _LemmaTile(this.entry, this.language, {this.books});

  final ({String title, List<String> ids})? books;

  final LexiconEntry entry;
  final String language;

  /// Finds this word only, and not others that differ in their accents. A blank
  /// would end the word of a query, so any letter may stand for it.
  String get _query => 'lemma=${entry.lemma.replaceAll(' ', '?')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final words = FolioWords.of(context);
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SearchAllPage(initialQuery: _query, books: books),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.lemma,
                    textDirection: directionOf(entry.lemma),
                    style: readingStyle(context, language, 21),
                  ),
                  if (entry.gloss.isNotEmpty || entry.pos.isNotEmpty)
                    Text(
                      [
                        if (entry.pos.isNotEmpty)
                          trGrammar(explainWordClass(wordClassOf(entry.pos))),
                        if (entry.gloss.isNotEmpty) entry.gloss,
                      ].join(' · '),
                      style: theme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(grouped(entry.count), style: theme.bodyLarge),
                Text(words.plural(entry.texts, '1 text', '{0} texts'), style: theme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
