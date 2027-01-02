import 'package:folio_core/folio_core.dart'
    show
        ensureLatinMorphologyLoaded,
        isArabicWord,
        LatinHint,
        latinMorphologyLoaded,
        latinWordHints,
        latinStudyReadings,
        matchesLexiconPos,
        PackInfo;
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/arabic_study.dart' show arabicStudyTerm;
import '../data/build.dart' show arabicVerseScanner;
import '../data/shelf.dart';
import '../parts/arabic_dictionary.dart';
import '../parts/common.dart';
import '../parts/crisp_nlp.dart';
import '../parts/entries.dart';
import '../parts/latin_dictionary.dart';
import '../parts/script_keys.dart';
import '../words/words.dart';
import '../parts/typed.dart';

/// A selection from the 48 dictionaries of Wörterbuchnetz.
const _online = {
  'DWB': 'Deutsches Wörterbuch (Grimm)',
  'DWB2': 'Deutsches Wörterbuch (Grimm), Neubearbeitung',
  'GWB': 'Goethe-Wörterbuch',
  'Adelung': 'Adelung, Wörterbuch der Hochdeutschen Mundart',
  'Campe': 'Campe, Wörterbuch der Deutschen Sprache',
  'Lexer': 'Lexer, Mittelhochdeutsches Handwörterbuch',
  'BMZ': 'Benecke, Müller, Zarncke, Mittelhochdeutsches Wörterbuch',
  'AWB': 'Althochdeutsches Wörterbuch',
  'FWB': 'Frühneuhochdeutsches Wörterbuch',
  'DRW': 'Deutsches Rechtswörterbuch',
  'Kruenitz': 'Krünitz, Oekonomische Encyklopädie',
  'Meyers': 'Meyers Großes Konversationslexikon',
  'Idiotikon': 'Schweizerisches Idiotikon',
};

enum _LocalLookupMode { entry, lemmata, senses }

class LookupPage extends StatefulWidget {
  const LookupPage({super.key, this.word, this.online = false, this.place, this.dictionary});

  final String? word;
  final String? dictionary;
  final bool online;

  /// The place in an article to begin at. Another word that is looked up has none.
  final ArticlePlace? place;

  @override
  State<LookupPage> createState() => _LookupPageState();
}

class _LookupPageState extends State<LookupPage> {
  late final _field = TextEditingController(text: widget.word);
  late bool _isOnline = widget.online;
  _LocalLookupMode _mode = _LocalLookupMode.entry;
  String _posFilter = '';
  String _dictionary = 'DWB';
  late String _local = widget.dictionary ?? '';
  bool _prefilled = false;
  bool _byForm = false;
  String? _asked;
  String? _highlightSenseId;
  int _searchLimit = 60;
  Future<List<Json>>? _result;
  Future<Json>? _searchResult;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.word != null && !_prefilled) {
      _prefilled = true;
      _run();
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _openHit(String headword, String dictionaryId, {String? senseId}) {
    _field.text = headword;
    setState(() {
      _mode = _LocalLookupMode.entry;
      _local = dictionaryId;
      _byForm = false;
      _highlightSenseId = senseId?.trim().isNotEmpty == true ? senseId!.trim() : null;
      _searchResult = null;
    });
    _run(keepHighlight: true);
  }

  void _run({bool keepHighlight = false, bool keepLimit = false}) {
    ArabicTyping.finish(_field);
    final word = _field.text.trim();
    if (word.isEmpty) return;
    final shelf = ShelfScope.of(context);
    _asked = word;
    if (!keepHighlight) _highlightSenseId = null;
    if (!keepLimit) _searchLimit = 60;
    if (!_isOnline && !shelf.packs.any((p) => p.references == 'lexicon')) {
      setState(() {
        _result = null;
        _searchResult = null;
      });
      return;
    }
    if (!_isOnline && _mode != _LocalLookupMode.entry) {
      final command = _mode == _LocalLookupMode.lemmata ? 'lexicon-search' : 'lexicon-senses';
      final answer = runCommand(shelf, command, {
        'query': word,
        if (_local.isNotEmpty) 'dictionary': _local,
        if (_posFilter.isNotEmpty) 'pos': _posFilter,
        'limit': _searchLimit,
      });
      setState(() {
        _result = null;
        _searchResult = answer;
      });
      return;
    }
    if (!latinMorphologyLoaded &&
        !_isOnline &&
        _mode == _LocalLookupMode.entry &&
        _local.isEmpty &&
        !isArabicWord(word)) {
      ensureLatinMorphologyLoaded().then((_) {
        if (mounted) setState(() {});
      }).ignore();
    }
    final answer = _isOnline
        ? runCommand(shelf, 'woerterbuch', {'word': word, 'dictionary': _dictionary})
        : runCommand(shelf, 'define', {
            'word': word,
            'places': 'yes',
            if (_local.isNotEmpty) 'dictionary': _local,
            if (_byForm) 'field': 'form',
          });
    setState(() {
      _searchResult = null;
      _result = answer.then((r) => (r['entries'] as List).cast<Json>());
    });
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final installed = shelf.packs.where((p) => p.references == 'lexicon').toList();
    if (_local.isNotEmpty && !installed.any((p) => p.id == _local)) {
      _local = '';
      _result = null;
      _searchResult = null;
    }
    final inEntryMode = _isOnline || _mode == _LocalLookupMode.entry;
    final arabic =
        !_isOnline && inEntryMode && _local.isEmpty && _asked != null && isArabicWord(_asked!);
    final showLatin = !_isOnline && inEntryMode && _local.isEmpty && !arabic;
    final hints = showLatin && _asked != null
        ? latinWordHints(_asked!, appLanguage, latinStudyReadings(_asked!))
        : const <LatinHint>[];
    final languages = <String>{for (final p in installed) p.language, if (_local.isEmpty) 'ar'};
    final helperText = _isOnline
        ? tr('Headword. Use * for any letters: vernunft*')
        : switch (_mode) {
            _LocalLookupMode.entry => tr(
              'Headword or Strong number, with or without accents: λογος, G3056',
            ),
            _LocalLookupMode.lemmata => tr('Headword or wildcard: cre*, ܡܠܟ*, ratio'),
            _LocalLookupMode.senses => tr('Search glosses and definitions: reason, king, justice'),
          };
    final labelText = _isOnline
        ? tr('Word')
        : switch (_mode) {
            _LocalLookupMode.entry => tr('Word'),
            _LocalLookupMode.lemmata => tr('Lemmata'),
            _LocalLookupMode.senses => tr('Senses'),
          };
    return PageFrame(
      title: tr('Dictionaries'),
      children: [
        ViewSwitch<bool>(
          label: tr('Dictionaries'),
          options: [(false, tr('On this device')), (true, tr('German, online'))],
          value: _isOnline,
          onChanged: (online) => setState(() {
            _isOnline = online;
            _asked = null;
            _result = null;
            _searchResult = null;
          }),
        ),
        const SizedBox(height: 16),
        if (widget.dictionary == null)
          Visibility(
            visible: !_isOnline,
            maintainState: true,
            child: InspectText(arud: arabicVerseScanner),
          ),
        if (!_isOnline && installed.isNotEmpty) ...[
          ViewSwitch<_LocalLookupMode>(
            key: const ValueKey('lookup-mode-switch'),
            label: tr('Lookup mode'),
            options: [
              (_LocalLookupMode.entry, tr('Entry')),
              (_LocalLookupMode.lemmata, tr('Lemmata')),
              (_LocalLookupMode.senses, tr('Senses')),
            ],
            value: _mode,
            onChanged: (mode) {
              setState(() {
                _mode = mode;
                _result = null;
                _searchResult = null;
              });
              if (_field.text.trim().isNotEmpty) _run();
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey(_local),
            initialValue: _local,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Dictionary')),
            items: [
              DropdownMenuItem(value: '', child: Text(tr('All dictionaries'))),
              for (final p in installed..sort((a, b) => a.shownTitle.compareTo(b.shownTitle)))
                DropdownMenuItem(
                  value: p.id,
                  child: Text(
                    '${p.shownTitle} · ${trLanguage(p.language)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              setState(() {
                _local = id!;
                _asked = null;
                _result = null;
                _searchResult = null;
              });
              _run();
            },
          ),
          if (_mode != _LocalLookupMode.entry) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (code, label) in [
                  ('', tr('All')),
                  ('verb', tr('Verb')),
                  ('noun', tr('Noun')),
                  ('adj', tr('Adjective')),
                ])
                  ChoiceChip(
                    key: ValueKey('lookup-pos-${code.isEmpty ? 'all' : code}'),
                    label: Text(label),
                    selected: _posFilter == code,
                    onSelected: (_) {
                      setState(() => _posFilter = code);
                      if (_field.text.trim().isNotEmpty) _run();
                    },
                  ),
              ],
            ),
          ],
        ],
        if (_isOnline) ...[
          DropdownButtonFormField<String>(
            initialValue: _dictionary,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Dictionary')),
            items: [
              for (final MapEntry(:key, :value) in _online.entries)
                DropdownMenuItem(
                  value: key,
                  child: Text(value, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (d) {
              _dictionary = d!;
              if (_result != null) _run();
            },
          ),
          const SizedBox(height: 12),
        ],
        Typed(
          _field,
          languages: _isOnline ? const [] : languages,
          (direction) => TextField(
            controller: _field,
            textDirection: direction,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _run(),
            decoration: InputDecoration(
              labelText: labelText,
              helperText: helperText,
              helperMaxLines: 2,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_isOnline) ?ScriptKeysButton.forLanguages(_field, languages),
                  IconButton(
                    tooltip: tr('Look up'),
                    icon: const Icon(Icons.search),
                    onPressed: _run,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!_isOnline && inEntryMode && !arabic)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterChip(
              label: Text(tr('Find dictionary forms')),
              selected: _byForm,
              onSelected: (value) {
                setState(() => _byForm = value);
                if (_asked != null) _run();
              },
            ),
          ),
        for (final hint in hints) LatinHintLine(hint, standalone: true),
        if (arabic) ArabicDictionary(arabicStudyTerm(_asked!)),
        if (!_isOnline && installed.isEmpty && !arabic && _asked != null && hints.isEmpty)
          Message(
            tr(
              'No dictionary installed yet. You can download Greek, Hebrew and Bible dictionaries '
              'under Texts.',
            ),
          ),
        if (_searchResult case final searchResult?)
          Later<Json>(key: ObjectKey(searchResult), searchResult, explain: explain, (data) {
            final hits = (data['hits'] as List? ?? const []).cast<Json>();
            final hasMore = data['hasMore'] == true;
            if (hits.isEmpty) {
              return Message(
                _mode == _LocalLookupMode.lemmata
                    ? tr('No matching lemmata.')
                    : tr('No matching senses.'),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final hit in hits)
                  _mode == _LocalLookupMode.lemmata
                      ? _LemmaHitTile(
                          hit: hit,
                          info: shelf.packById(hit['dictionary'] as String),
                          onOpen: () =>
                              _openHit(hit['headword'] as String, hit['dictionary'] as String),
                        )
                      : _SenseHitTile(
                          hit: hit,
                          info: shelf.packById(hit['dictionary'] as String),
                          onOpen: () {
                            final sense = hit['sense'];
                            final senseId = sense is Map ? (sense['id'] as String?) : null;
                            _openHit(
                              hit['headword'] as String,
                              hit['dictionary'] as String,
                              senseId: senseId,
                            );
                          },
                        ),
                if (hasMore)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey('lookup-show-more'),
                      onPressed: () {
                        _searchLimit += 60;
                        _run(keepLimit: true);
                      },
                      child: Text(tr('Show more')),
                    ),
                  ),
              ],
            );
          }),
        if (_result case final result?)
          Later<List<Json>>(
            key: ObjectKey(result),
            result,
            explain: explain,
            (entries) => entries.isEmpty
                ? arabic || hints.isNotEmpty
                      ? const SizedBox.shrink()
                      : Message(tr('Nothing found. Try the basic form of the word.'))
                : _isOnline
                ? Column(children: [for (final e in entries) _OnlineEntry(e)])
                : Entries(entries, place: widget.place, highlightSenseId: _highlightSenseId),
          ),
        // Keep installed entries and their citation links above optional downloads.
        if (showLatin) LatinDictionaryDownloads(onInstalled: _run),
        if (!_isOnline && inEntryMode && _local.isEmpty) const ArabicDictionaryDownloads(),
        if (_isOnline)
          Credit(
            tr(
              'Wörterbuchnetz, Trier Center for Digital Humanities. The word you look up is sent '
              'there. Articles open in the browser.',
            ),
          ),
      ],
    );
  }
}

class _LemmaHitTile extends StatelessWidget {
  const _LemmaHitTile({required this.hit, required this.info, required this.onOpen});

  final Json hit;
  final PackInfo? info;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final headword = hit['headword'] as String;
    final label = (hit['articleLabel'] as String? ?? '').trim();
    final title = label.isNotEmpty && label != headword ? '$headword · $label' : headword;
    final pos = (hit['pos'] as String? ?? '').trim();
    final senseCount = hit['senseCount'] as int? ?? 0;
    final gloss = (hit['gloss'] as String? ?? '').trim();
    final review = (hit['reviewStatus'] as String? ?? '').trim();
    final meta = [
      if (info != null) info!.shownTitle else hit['dictionary'] as String,
      if (pos.isNotEmpty) trGrammar(pos),
      if (senseCount > 0) tr('{0} senses', ['$senseCount']),
      if (review == 'needs_review') tr('OCR candidate · needs review'),
    ].join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, textDirection: info?.rightToLeft == true ? TextDirection.rtl : null),
      subtitle: Text(
        gloss.isEmpty ? meta : '$meta\n$gloss',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(Icons.chevron_right, semanticLabel: tr('Open entry')),
      onTap: onOpen,
    );
  }
}

class _SenseHitTile extends StatelessWidget {
  const _SenseHitTile({required this.hit, required this.info, required this.onOpen});

  final Json hit;
  final PackInfo? info;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final headword = hit['headword'] as String;
    final label = (hit['articleLabel'] as String? ?? '').trim();
    final title = label.isNotEmpty && label != headword ? '$headword · $label' : headword;
    final pos = (hit['pos'] as String? ?? '').trim();
    final review = (hit['reviewStatus'] as String? ?? '').trim();
    final sense = (hit['sense'] as Map).cast<String, Object?>();
    final senseId = (sense['id'] as String? ?? '').trim();
    final domain = (sense['domain'] as String? ?? '').trim();
    final gloss = (sense['gloss'] as String? ?? '').trim();
    final def = (sense['definition'] as String? ?? '').trim();
    final body = gloss.isNotEmpty ? gloss : def;
    final showDomain =
        domain.isNotEmpty &&
        (pos.isEmpty ||
            (domain.toLowerCase() != pos.toLowerCase() && !matchesLexiconPos(domain, pos)));
    final meta = [
      if (info != null) info!.shownTitle else hit['dictionary'] as String,
      if (senseId.isNotEmpty) tr('Sense {0}', [senseId]),
      if (pos.isNotEmpty) trGrammar(pos),
      if (showDomain) domain,
      if (review == 'needs_review') tr('OCR candidate · needs review'),
    ].join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, textDirection: info?.rightToLeft == true ? TextDirection.rtl : null),
      subtitle: Text(
        body.isEmpty ? meta : '$meta\n$body',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(Icons.chevron_right, semanticLabel: tr('Open entry')),
      onTap: onOpen,
    );
  }
}

class _OnlineEntry extends StatelessWidget {
  const _OnlineEntry(this.entry);

  final Json entry;

  @override
  Widget build(BuildContext context) {
    final details = [?entry['grammar'], ?entry['place']].join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${entry['headword']}'),
      subtitle: details.isEmpty ? null : Text(details),
      trailing: Icon(Icons.open_in_new, semanticLabel: tr('Opens in the browser')),
      onTap: () async {
        final link = Uri.tryParse('${entry['link']}');
        // The address comes from a server: open nothing but its own pages.
        if (link == null || link.scheme != 'https' || link.host != 'woerterbuchnetz.de') return;
        await launchUrl(link, mode: LaunchMode.externalApplication);
      },
    );
  }
}
