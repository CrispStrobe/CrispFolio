import 'dart:async';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/routes.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/script_keys.dart';
import '../parts/hits.dart';
import '../theme.dart';
import '../words/words.dart';
import 'lexicon_page.dart';
import 'bilingual_concordance_page.dart';
import 'meaning_page.dart';
import 'search_page.dart';
import 'terminology_page.dart';
import '../parts/typed.dart';

/// What a search in all texts found.
typedef _Found = ({List<(Pack, List<Hit>)> texts, List<String> nothing, List<String> skipped});

/// Searches every text at once, or the [books] of one work.
class SearchAllPage extends StatefulWidget {
  const SearchAllPage({super.key, this.initialQuery, this.books});

  final String? initialQuery;
  final ({String title, List<String> ids})? books;

  @override
  State<SearchAllPage> createState() => _SearchAllPageState();
}

class _SearchAllPageState extends State<SearchAllPage> {
  late final _field = TextEditingController(text: widget.initialQuery ?? '');
  Query? _query;
  String? _error;
  Future<_Found>? _found;
  var _ranInitial = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ranInitial) return;
    _ranInitial = true;
    if (_field.text.trim().isNotEmpty) _run(updateUrl: false);
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _run({bool updateUrl = true}) {
    ArabicTyping.finish(_field);
    final shelf = ShelfScope.of(context);
    final trimmed = _field.text.trim();
    // The address of the search is that of all texts.
    if (updateUrl && widget.books == null) {
      unawaited(
        SystemNavigator.routeInformationUpdated(
          uri: Uri.parse(tabRouteName(1, query: trimmed)),
          replace: true,
        ),
      );
    }
    setState(() {
      _error = null;
      _found = null;
      if (trimmed.isEmpty) return;
      try {
        final query = _query = Query.parse(_field.text);
        _found = _search(shelf, query, _texts(shelf));
      } on FormatException catch (e) {
        _error = e.message;
      }
    });
  }

  List<PackInfo> _texts(Shelf shelf) => switch (widget.books) {
    null => shelf.packs.where(isText).toList(),
    final books => [for (final id in books.ids) ?shelf.packById(id)],
  };

  static Future<_Found> _search(Shelf shelf, Query query, List<PackInfo> from) async {
    final texts = <(Pack, List<Hit>)>[], nothing = <String>[], skipped = <String>[];
    for (var i = 0; i < from.length; i++) {
      if (i > 0) await Future<void>.delayed(Duration.zero);
      final info = from[i];
      final pack = await shelf.open(info.id);
      if (query.layers.any((l) => !pack.queryLayers.contains(l))) {
        skipped.add(info.shownTitle);
        continue;
      }
      final hits = query.run(pack);
      hits.isEmpty ? nothing.add(info.shownTitle) : texts.add((pack, hits));
    }
    return (texts: texts, nothing: nothing, skipped: skipped);
  }

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    if (!ShelfScope.of(context).packs.any(isText)) {
      return PageFrame(
        title: tr('Search'),
        children: [Message(tr('No texts installed yet. Download some under Texts.'))],
      );
    }
    final wider = _found == null ? null : withOtherSpellings(_field.text);
    final languages = [for (final p in _texts(ShelfScope.of(context))) p.language];
    return PageFrame(
      title: widget.books?.title ?? tr('Search'),
      children: [
        Typed(
          _field,
          languages: languages,
          (direction) => TextField(
            controller: _field,
            textDirection: direction,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _run(),
            style: readingStyle(context, 'grc', 19, typed: true).copyWith(height: 1.3),
            decoration: InputDecoration(
              labelText: widget.books == null ? tr('Search in all your texts') : tr('Search'),
              errorText: _error,
              errorMaxLines: 3,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?ScriptKeysButton.forLanguages(_field, languages),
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
        if (wider != null)
          OtherSpellings(
            onPressed: () {
              _field.text = wider;
              _run();
            },
          ),
        if (_found case final found?)
          Later<_Found>(
            key: ObjectKey(found),
            found,
            explain: explain,
            (f) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (f.texts.isEmpty) Message(tr('Nothing found'), icon: Icons.search_off),
                for (final (pack, hits) in f.texts) _InText(pack, hits, _query!, _field.text),
                if (f.texts.isNotEmpty && f.nothing.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(tr('Nothing in {0}', [f.nothing.join(', ')]), style: small),
                ],
                if (f.skipped.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Not searched, because the words are not analysed there: '
                      '{0}',
                      [f.skipped.join(', ')],
                    ),
                    style: small,
                  ),
                ],
              ],
            ),
          )
        else ...[
          const SizedBox(height: 16),
          Text(
            tr(
              'Accents, vowel points and capitals do not matter. "Two words" in quotation marks '
              'stand together, * stands for any letters, and ~ after a word finds other spellings: '
              'iustitia~ also finds iusticia.',
            ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lightbulb_outline),
            title: Text(tr('Search by meaning')),
            subtitle: Text(tr('Describe a thought, and find it in texts of any language.')),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const MeaningPage())),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.compare_arrows),
            title: Text(tr('Bilingual concordance')),
            subtitle: Text(tr('Search stored word links across installed editions.')),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const LibraryConcordancePage())),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.translate_outlined),
            title: Text(tr('Terminology concordance')),
            subtitle: Text(tr('Browse multilingual concepts and attributed passage matches.')),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const TerminologyPage())),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(tr('Lexicon')),
            subtitle: Text(tr('Words by dictionary form across installed texts.')),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const LexiconPage())),
          ),
        ],
      ],
    );
  }
}

/// The first passage found in one text, and the way to the others.
class _InText extends StatelessWidget {
  const _InText(this.pack, this.hits, this.query, this.source);

  final Pack pack;
  final List<Hit> hits;
  final Query query;
  final String source;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(pack.info.shownTitle),
      HitTile(pack, hits.first, query),
      if (hits.length > 1)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SearchPage(pack: pack, query: source),
              ),
            ),
            child: Text(tr('All {0} passages', [hits.length])),
          ),
        ),
      const Divider(),
    ],
  );
}
