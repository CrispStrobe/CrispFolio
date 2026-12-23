import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../pages/meaning_page.dart';
import '../pages/lookup_page.dart';
import '../pages/reader_page.dart';
import '../theme.dart';
import 'common.dart';
import 'entries.dart';
import 'offers.dart';
import 'passage_text.dart';
import 'quick_translation.dart';

/// What the reader selected: a word or a whole passage.
class Detail {
  Detail.word(this.pack, int this.token) : passage = pack.passageOf(token);
  Detail.passage(this.pack, this.passage) : token = null;

  final Pack pack;
  final int passage;
  final int? token;

  /// The written word with its text, if a word was selected.
  late final (Pack, int, int)? word = () {
    if (token == null) return null;
    final (from, to) = pack.writtenWord(token!);
    return (pack, from, to);
  }();
}

class DetailView extends StatefulWidget {
  const DetailView({
    super.key,
    required this.detail,
    required this.onSearch,
    this.controller,
    this.onWord,
  });

  final Detail detail;
  final void Function(String query) onSearch;
  final ScrollController? controller;

  /// Called to explain another word. Without it, this view changes itself.
  final void Function(int token)? onWord;

  @override
  State<DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<DetailView> {
  late Detail _detail = widget.detail;

  void _word(int token) => widget.onWord != null
      ? widget.onWord!(token)
      : setState(() => _detail = Detail.word(_detail.pack, token));

  @override
  Widget build(BuildContext context) => ListView(
    key: ValueKey((_detail.passage, _detail.token)),
    controller: widget.controller,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
    children: [
      if (_detail.token == null)
        _PassageDetails(_detail, onWord: _word)
      else
        _WordDetails(_detail, onSearch: widget.onSearch),
    ],
  );
}

/// A query for every form of a word, or null if it cannot be written.
String? _formsQuery(Map<String, String> token) {
  final strong = token['strong'], lemma = token['lemma'];
  if (strong != null && RegExp(r'^[GH]\d+[a-z]?$').hasMatch(strong)) return 'strong:$strong';
  if (lemma != null && !RegExp(r'[\s"|&*?]').hasMatch(lemma)) return 'lemma=$lemma';
  return null;
}

class _WordDetails extends StatefulWidget {
  const _WordDetails(this.detail, {required this.onSearch});

  final Detail detail;
  final void Function(String query) onSearch;

  @override
  State<_WordDetails> createState() => _WordDetailsState();
}

class _WordDetailsState extends State<_WordDetails> {
  late final Shelf _shelf = ShelfScope.of(context);
  late final Pack _pack = widget.detail.pack;
  late final List<Map<String, String>> _parts = [
    for (var t = widget.detail.word!.$2; t < widget.detail.word!.$3; t++) _pack.token(t),
  ];
  late Future<List<Json>> _entries = _lookUp();
  late int _dictionaries = _shelf.packs.length;

  /// Whether a dictionary for this language is installed.
  bool get _served => _shelf.packs.any(
    (p) => p.references == 'lexicon' && servesLanguage(p.language, _pack.info.language),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = ShelfScope.of(context).packs.length;
    if (now != _dictionaries) _entries = _lookUp();
    _dictionaries = now;
  }

  Future<List<Json>> _lookUp() async {
    final found = <Json>[];
    if (!_served) return found;
    for (final part in _parts) {
      Future<List<Json>> define(String word) async =>
          ((await runCommand(_shelf, 'define', {
                    'word': word,
                    'language': _pack.info.language,
                  }))['entries']
                  as List)
              .cast();
      final strong = part['strong'];
      final byNumber = strong != null && RegExp(r'^[GH]\d+[a-z]?$').hasMatch(strong)
          ? await define(strong)
          : const <Json>[];
      found.addAll(byNumber);
      final asked = {for (final e in byNumber) e['dictionary']};
      // Dictionaries that do not know the numbers know the word.
      for (final e in await define(part['lemma'] ?? part['text']!)) {
        if (!asked.contains(e['dictionary'])) found.add(e);
      }
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final word = widget.detail.word!;
    final direction = info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _pack.text(word.$2, word.$3).replaceAll(RegExp(r'[,.;·:]+$'), ''),
          textDirection: direction,
          style: readingStyle(context, info.language, 32).copyWith(height: 1.4),
        ),
        for (final (i, part) in _parts.indexed)
          _part(context, part, word.$2 + i, alone: _parts.length == 1),
        QuickTranslation(_pack, widget.detail.passage),
        Later<List<Json>>(
          _entries,
          explain: explain,
          (entries) => entries.isNotEmpty
              ? Entries(entries)
              : _served
              ? const Message('No dictionary article found for this form.')
              : const SizedBox.shrink(),
        ),
        if (!_served)
          ReadingAids(
            _pack,
            kinds: {
              AidKind.dictionary,
              if (!_parts.any((p) => p.containsKey('lemma'))) AidKind.words,
            },
          ),
        if (info.language.startsWith('de'))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.travel_explore),
              label: const Text('Look up in Grimm and other dictionaries'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LookupPage(word: _parts.first['text'], online: true),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          '${displayRef(_pack.refs[widget.detail.passage], info.references)} · ${info.title}',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  /// Whom a pronoun means, and who does what to whom.
  List<Widget> _named(BuildContext context, int token) {
    final info = _pack.info, passage = widget.detail.passage;
    final byHow = <String, List<NamedWord>>{};
    for (final w in namedBy(_pack, token)) {
      (byHow[w.how] ??= []).add(w);
    }
    final relation = _pack.layer('relation')?.value(token) ?? '';
    // The subject is mostly the one who acts, said twice.
    if (byHow.containsKey('A0')) byHow.remove('subject');
    String text(NamedWord w) {
      final at = _pack.passageOf(w.from);
      final word = _pack.text(w.from, w.to).replaceAll(RegExp(r'[\s,.;·:]+$'), '');
      return at == passage ? word : '$word (${displayRef(_pack.refs[at], info.references)})';
    }

    return [
      for (final MapEntry(key: how, value: words) in byHow.entries)
        Text(
          '${switch (how) {
            'refers' => 'Means',
            'subject' => 'Subject',
            'head' => 'Depends on',
            'A0' => 'Who',
            'A1' => 'Whom or what',
            _ => 'Also involved',
          }}: ${words.take(4).map(text).join(', ')}${words.length > 4 ? ' …' : ''}'
          '${how == 'head' && relation.isNotEmpty ? ' (${explainRelation(relation)})' : ''}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
    ];
  }

  Widget _part(BuildContext context, Map<String, String> part, int token, {required bool alone}) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final code = part['morph'];
    final meaning = code == null ? null : explainMorphology(code, part['lang'] ?? info.language);
    final query = _formsQuery(part);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                if (!alone)
                  TextSpan(
                    text: '${part['text']}  ',
                    style: readingStyle(context, info.language, 20),
                  ),
                if (part['lemma'] case final lemma?)
                  TextSpan(
                    text: alone ? 'from $lemma' : lemma,
                    style: readingStyle(
                      context,
                      info.language,
                      20,
                    ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (part['gloss'] case final gloss?)
            Text(gloss.replaceAll('.', ' '), style: theme.textTheme.bodyLarge),
          if (part['sense'] case final sense?)
            Text('Meaning here: $sense', style: theme.textTheme.bodyMedium),
          if (part['domain'] case final domain?)
            for (final d in domain.split('; '))
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                icon: const Icon(Icons.hub_outlined, size: 20),
                label: Text('Other words for "${d.split(' › ').last}"'),
                onPressed: () => widget.onSearch(
                  'domain:${fold(d.split(' › ').last, 'en').replaceAll(' ', '_')}',
                ),
              ),
          if (code != null)
            Text(
              [
                if (code.contains('=') && part['pos'] != null) explainWordClass(part['pos']!),
                if (meaning == null)
                  code
                else if (code.contains('='))
                  meaning
                else
                  '$meaning ($code)',
              ].join(', '),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else if (part['pos'] case final pos?)
            Text(explainWordClass(pos), style: theme.textTheme.bodyMedium),
          ..._named(context, token),
          if (part['guess'] != null || isGuessed(info))
            Text(
              part['morph'] != null || part['pos'] != null
                  ? 'Found by a program, not checked'
                  : 'Lemma guessed, not analysed',
              style: theme.textTheme.bodySmall,
            ),
          if (query != null)
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.search, size: 20),
              label: const Text('Find all forms in this text'),
              onPressed: () => widget.onSearch(query),
            ),
        ],
      ),
    );
  }
}

const _noteTitles = {
  'note': 'Note',
  'reading': 'Reading',
  'alternative': 'Editor',
  'deleted': 'Deleted in the source',
  'added': 'Added in the source',
  'supplied': 'Supplied by the editor',
  'unclear': 'Unclear in the source',
  'gap': 'Gap in the source',
  Doubt.mark: 'Perhaps wrong',
};

/// Looks for places that share words with a passage, when asked.
class _Similar extends StatefulWidget {
  const _Similar(this.pack, this.passage);

  final Pack pack;
  final int passage;

  @override
  State<_Similar> createState() => _SimilarState();
}

class _SimilarState extends State<_Similar> {
  Future<List<SimilarPlace>>? _found;

  @override
  Widget build(BuildContext context) {
    if (_found == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => setState(() {
                  _found = similarPlaces(
                    ShelfScope.of(context),
                    widget.pack,
                    from: widget.pack.start(widget.passage),
                    to: widget.pack.end(widget.passage),
                  );
                }),
                child: const Text('Find similar passages'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MeaningPage(pack: widget.pack, passage: widget.passage),
                  ),
                ),
                child: const Text('Search by meaning'),
              ),
            ],
          ),
        ),
      );
    }
    return FutureBuilder(
      future: _found,
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Similar passages'),
          if (state.hasError)
            Text(explain(state.error!))
          else if (!state.hasData)
            const LinearProgressIndicator()
          else if (state.data!.isEmpty)
            const Text('No other place in your texts of this language shares its uncommon words.')
          else
            for (final p in state.data!.take(30)) _SimilarTile(p),
        ],
      ),
    );
  }
}

class _SimilarTile extends StatelessWidget {
  const _SimilarTile(this.place);

  final SimilarPlace place;

  @override
  Widget build(BuildContext context) {
    final pack = place.pack, found = place.parallel, info = pack.info;
    final theme = Theme.of(context).textTheme;
    final ref = pack.refs[pack.passageOf(found.otherStart)];
    return InkWell(
      onTap: () => openReader(context, info.id, ref: ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${displayRef(ref, info.references)} · ${info.title}', style: theme.bodySmall),
            PassageText(
              pack: pack,
              from: pack.writtenWord(found.otherStart).$1,
              to: pack.writtenWord(found.otherEnd - 1).$2,
              lead: '',
              style: readingStyle(context, info.language, ShelfScope.of(context).textSize * 0.95),
              marked: [for (final t in found.otherShared) (start: t, end: t + 1)],
            ),
          ],
        ),
      ),
    );
  }
}

class _PassageDetails extends StatefulWidget {
  const _PassageDetails(this.detail, {required this.onWord});

  final Detail detail;
  final void Function(int token) onWord;

  @override
  State<_PassageDetails> createState() => _PassageDetailsState();
}

class _PassageDetailsState extends State<_PassageDetails> {
  late final Shelf _shelf = ShelfScope.of(context);
  late final Pack _pack = widget.detail.pack;
  late final String _ref = _pack.refs[widget.detail.passage];
  bool _words = false;

  bool get _bible => _pack.info.references == 'bible';

  /// Verse numbers depend on the edition.
  late final Json _counted = {'numbering': _pack.info.numbering ?? 'original'};

  late final Future<List<Json>> _notes = () async {
    if (!_bible || verseCode(_ref) == null) return const <Json>[];
    if (!_shelf.packs.any((p) => p.references == 'commentary')) return const <Json>[];
    return ((await runCommand(_shelf, 'notes', {'ref': _ref, ..._counted}))['notes'] as List)
        .cast<Json>();
  }();

  late final Future<List<Json>> _editions = () async {
    if (!_bible) return const <Json>[];
    final all =
        ((await runCommand(_shelf, 'compare', {'ref': _ref, ..._counted}))['editions'] as List)
            .cast<Json>();
    return [
      for (final e in all)
        // A machine translation has its own place on the page.
        if (e['id'] != _pack.info.id && !Shelf.isMachine(e['id'] as String)) e,
    ];
  }();

  Future<void> _copy() async {
    final info = _pack.info;
    final notices = ShelfScope.of(context).notices;
    await Clipboard.setData(
      ClipboardData(
        text:
            '${_pack.passageText(widget.detail.passage)}\n'
            '(${displayRef(_ref, info.references)}, ${info.edition ?? info.title})',
      ),
    );
    notices.say('Copied with its reference');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final passage = widget.detail.passage;
    final from = _pack.start(passage), to = _pack.end(passage);
    final page = from < to ? _pack.page(from) : null;
    final annotations = [
      for (final a in _pack.annotationsOf(passage))
        if (_noteTitles.containsKey(a.type)) a,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(displayRef(_ref, info.references), style: theme.textTheme.titleLarge),
            ),
            IconButton(
              tooltip: 'Copy with reference',
              icon: const Icon(Icons.copy_outlined),
              onPressed: _copy,
            ),
          ],
        ),
        if (page != null) Text('Page $page', style: theme.textTheme.bodySmall),
        QuickTranslation(_pack, passage),
        for (final a in annotations) _annotation(context, a),
        Later<List<Json>>(
          _editions,
          explain: explain,
          (editions) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in editions) ...[
                SectionTitle(e['title'] as String),
                _edition(context, e),
              ],
            ],
          ),
        ),
        Later<List<Json>>(
          _notes,
          explain: explain,
          (notes) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (notes.isNotEmpty) const SectionTitle('Study notes'),
              for (final n in notes) ...[
                SelectableText(
                  n['text'] as String,
                  style: readingStyle(context, 'en', _shelf.textSize * 0.88),
                ),
                const SizedBox(height: 14),
              ],
              if (notes.isNotEmpty) Credit(notes.first['attribution'] as String),
            ],
          ),
        ),
        if (from < to) _Similar(_pack, passage),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _words = !_words),
            child: Text(_words ? 'Hide the words' : 'Word by word'),
          ),
        ),
        if (_words)
          for (var t = from; t < to; t = _pack.writtenWord(t).$2) _word(context, t),
      ],
    );
  }

  Widget _edition(BuildContext context, Json e) {
    final info = _shelf.packs.firstWhere((p) => p.id == e['id']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelectableText(
          e['text'] as String,
          textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          style: readingStyle(context, info.language, _shelf.textSize * 0.95),
        ),
      ],
    );
  }

  Widget _annotation(BuildContext context, Annotation a) {
    final theme = Theme.of(context);
    final title = switch (a.type) {
      'reading' when a.data['shown'] != null => 'Reading in the text',
      'alternative' => switch (a.data['kind']) {
        'reg' => 'Regular spelling',
        'corr' => 'Correction',
        'expan' => 'Expansion',
        _ => 'Editor',
      },
      _ => _noteTitles[a.type]!,
    };
    final on = a.end > a.start ? _pack.text(a.start, a.end) : null;
    final details = [
      for (final d in a.data.entries)
        if (a.type == Doubt.mark && d.key == 'why')
          for (final doubt in Doubt.parse(d.value)) doubt.reason
        else if (!const {'text', 'kind', 'shown', 'n'}.contains(d.key))
          d.value,
    ].join(', ');
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [title, if (on != null) 'on "$on"', if (details.isNotEmpty) details].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          if ((a.data['text'] ?? '').isNotEmpty)
            SelectableText(
              a.data['text']!,
              style: readingStyle(context, _pack.info.language, _shelf.textSize * 0.92),
            ),
        ],
      ),
    );
  }

  Widget _word(BuildContext context, int token) {
    final (from, to) = _pack.writtenWord(token);
    final info = _pack.info;
    final parts = [for (var t = from; t < to; t++) _pack.token(t)];
    final glosses = [for (final p in parts) ?p['gloss']?.replaceAll('.', ' ')].join(' + ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => widget.onWord(token),
      title: Text(
        parts.map((p) => p['text']).join(),
        style: readingStyle(context, info.language, _shelf.textSize),
      ),
      subtitle: glosses.isEmpty ? null : Text(glosses),
    );
  }
}
