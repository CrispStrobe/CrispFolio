import 'package:folio_core/folio_core.dart'
    show isArabicWord, LatinHint, latinWordHints, latinStudyReadings;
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
  String _dictionary = 'DWB';
  late String _local = widget.dictionary ?? '';
  bool _prefilled = false;
  bool _byForm = false;
  String? _asked;
  Future<List<Json>>? _result;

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

  void _run() {
    ArabicTyping.finish(_field);
    final word = _field.text.trim();
    if (word.isEmpty) return;
    final shelf = ShelfScope.of(context);
    _asked = word;
    if (!_isOnline && !shelf.packs.any((p) => p.references == 'lexicon')) {
      setState(() => _result = null);
      return;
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
    }
    final arabic = !_isOnline && _local.isEmpty && _asked != null && isArabicWord(_asked!);
    final showLatin = !_isOnline && _local.isEmpty && !arabic;
    final hints = showLatin && _asked != null
        ? latinWordHints(_asked!, appLanguage, latinStudyReadings(_asked!))
        : const <LatinHint>[];
    final languages = <String>{for (final p in installed) p.language, if (_local.isEmpty) 'ar'};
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
          }),
        ),
        const SizedBox(height: 16),
        if (widget.dictionary == null)
          Visibility(
            visible: !_isOnline,
            maintainState: true,
            child: InspectText(arud: arabicVerseScanner),
          ),
        if (!_isOnline && installed.isNotEmpty)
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
              });
              _run();
            },
          ),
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
              labelText: tr('Word'),
              helperText: _isOnline
                  ? tr('Headword. Use * for any letters: vernunft*')
                  : tr('Headword or Strong number, with or without accents: λογος, G3056'),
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
        if (!_isOnline && !arabic)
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
        if (showLatin) LatinDictionaryDownloads(onInstalled: _run),
        for (final hint in hints) LatinHintLine(hint, standalone: true),
        if (!_isOnline && _local.isEmpty) const ArabicDictionaryDownloads(),
        if (arabic) ArabicDictionary(arabicStudyTerm(_asked!)),
        if (!_isOnline && installed.isEmpty && !arabic && _asked != null && hints.isEmpty)
          Message(
            tr(
              'No dictionary installed yet. You can download Greek, Hebrew and Bible dictionaries '
              'under Texts.',
            ),
          ),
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
                : Entries(entries, place: widget.place),
          ),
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
