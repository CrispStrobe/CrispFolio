import 'package:flutter/gestures.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show Json, readerCommands;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'cited_place.dart';
import 'command_catalogue_vm.dart' if (dart.library.js_interop) 'command_catalogue_web.dart';
import 'offers.dart';
import 'lexical_article.dart';
import 'model_offer.dart' show ModelSource;
import 'quick_translation.dart';

/// Runs one of the commands that the command line and assistants use too.
/// Common reader commands stay eager; CLI/DH commands load on demand so the
/// web reader bundle does not eagerly include the full command table.
Future<Json> runCommand(Shelf shelf, String name, Json arguments) async {
  for (final command in readerCommands) {
    if (command.name == name) return command(shelf, arguments);
  }
  return runCatalogueCommand(shelf, name, arguments);
}

/// A place in the text of an article: the id of the dictionary, the article, and
/// where the citation begins.
typedef ArticlePlace = ({String dictionary, String ref, int start});

/// Dictionary articles; long ones open on request.
class Entries extends StatelessWidget {
  const Entries(
    this.entries, {
    super.key,
    this.foldSources = false,
    this.place,
    this.highlightSenseId,
  });

  final List<Json> entries;
  final bool foldSources;

  /// The citation to begin at. Its article is shown as a whole.
  final ArticlePlace? place;

  /// Optional sense ID jumped to from reverse sense search.
  final String? highlightSenseId;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Json>>{};
    for (final entry in entries) {
      (groups[entry['dictionary'] as String] ??= []).add(entry);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 640.0;
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final minimum = scale > 1 ? 320 * scale : 320.0;
        final paired = groups.length > 1 && width >= 2 * minimum + 20;
        return Wrap(
          spacing: 20,
          children: [
            for (final group in groups.values)
              SizedBox(
                width: paired ? (width - 20) / 2 : width,
                child: _group(context, group, group == groups.values.first, [
                  for (final e in group)
                    _Entry(
                      e,
                      key: ObjectKey(e),
                      grouped: foldSources,
                      at: e['dictionary'] == place?.dictionary && e['ref'] == place?.ref
                          ? place?.start
                          : null,
                      highlightSenseId: highlightSenseId,
                    ),
                ]),
              ),
          ],
        );
      },
    );
  }

  Widget _group(BuildContext context, List<Json> group, bool first, List<Widget> articles) {
    if (!foldSources) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: articles);
    }
    final id = group.first['dictionary'] as String;
    final info = ShelfScope.of(context).packById(id)!;
    return ExpansionTile(
      key: ValueKey(id),
      dense: true,
      // Show a corroborated root article alongside the headword on first click.
      initiallyExpanded:
          first || group.any((e) => e['rootArticle'] == true && e['possibleMatch'] != true),
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: SourceCredit(
        info,
        name: group.first['possibleMatch'] == true
            ? tr('Possible match · {0}', [info.dictionaryCredit])
            : info.dictionaryCredit,
      ),
      children: articles,
    );
  }
}

class _Entry extends StatefulWidget {
  const _Entry(this.entry, {super.key, required this.grouped, this.at, this.highlightSenseId});

  final Json entry;
  final bool grouped;

  /// Where the citation begins that this article was opened for.
  final int? at;

  /// Optional sense ID highlighted when jumping from sense search.
  final String? highlightSenseId;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  late bool _open = widget.at != null || (widget.highlightSenseId?.trim().isNotEmpty ?? false);
  final _article = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.at case final at?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(at));
    }
  }

  /// An article may be longer than many screens. Its text is drawn like a field,
  /// which knows where each letter stands.
  void _scrollTo(int at) {
    void look(Element e) {
      if (e case StatefulElement(state: final EditableTextState field)) {
        final line = field.renderEditable.getLocalRectForCaret(
          TextPosition(offset: at + _prefix.length),
        );
        // The lines before it say what the citation is for.
        field.renderEditable.showOnScreen(rect: line.inflate(line.height * 4));
      } else {
        e.visitChildren(look);
      }
    }

    _article.currentContext?.visitChildElements(look);
  }

  /// One for each rendered citation in the article, allocated lazily so
  /// collapsed previews do not instantiate hundreds of recognizers.
  final _taps = <int, TapGestureRecognizer>{};

  TapGestureRecognizer _tapFor(int index, Json p) => _taps.putIfAbsent(
    index,
    () => TapGestureRecognizer()
      ..onTap = () => showCitedPlace(
        context,
        work: p['work'] as String,
        ref: p['ref'] as String,
        printed: _text.substring(p['start'] as int, p['end'] as int),
        language: ShelfScope.read(context).packById(widget.entry['dictionary'] as String)!.language,
      ),
  );

  // The importer stores the opening form separately. Keep citation offsets
  // relative to the body and isolate the Arabic form in Lane's English prose.
  String get _prefix {
    final head = widget.entry['headword'] as String;
    return widget.entry['dictionary'] == 'lane-ar' && !_text.startsWith(head)
        ? '\u2067$head\u2069 '
        : '';
  }

  String get _text => widget.entry['text'] as String;
  List<Json> get _places => (widget.entry['places'] as List? ?? const []).cast();

  @override
  void dispose() {
    for (final t in _taps.values) {
      t.dispose();
    }
    super.dispose();
  }

  /// The text up to [end], with links to the places that it cites.
  TextSpan _linked(int end, TextStyle style) {
    final color = Theme.of(context).colorScheme.primary;
    final spans = <TextSpan>[
      if (_prefix.isNotEmpty)
        TextSpan(
          text: _prefix,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
    ];
    var at = 0;
    for (final (i, p) in _places.indexed) {
      final from = p['start'] as int, to = p['end'] as int;
      if (to > end) break;
      spans
        ..add(TextSpan(text: _text.substring(at, from)))
        ..add(
          TextSpan(
            text: _text.substring(from, to),
            style: TextStyle(
              color: color,
              backgroundColor: from == widget.at
                  ? Theme.of(context).colorScheme.secondaryContainer
                  : null,
            ),
            recognizer: _tapFor(i, p),
          ),
        );
      at = to;
    }
    spans.add(TextSpan(text: '${_text.substring(at, end)}${end < _text.length ? ' …' : ''}'));
    return TextSpan(style: style, children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final e = widget.entry;
    final id = e['dictionary'] as String;
    final info = shelf.packById(id)!;
    final text = _text;
    final long = text.length > 420;
    final arabicBody = id == 'lisan-ar' || id == 'qamus-ar' || id == 'qamus-ilc-pilot';
    final rtlBody =
        arabicBody ||
        id == 'dehkhoda-fa' ||
        id == 'radak-shorashim' ||
        id == 'sefer-hearukh' ||
        (info.rightToLeft && id != 'lane-ar' && _startsRtl(text));
    final bodyDirection = rtlBody
        ? TextDirection.rtl
        : id == 'lane-ar'
        ? TextDirection.ltr
        : null;
    final style = readingStyle(context, rtlBody ? info.language : 'en', shelf.textSize * 0.88);
    final headword = e['headword'] as String;
    final articleLabel = (e['articleLabel'] as String? ?? '').trim();
    final headDisplay = articleLabel.isNotEmpty && articleLabel != headword
        ? '$headword · $articleLabel'
        : headword;
    final wordnetLinks = (e['wordnetLinks'] as List? ?? const []).cast<Json>();
    final reviewStatus = (e['reviewStatus'] as String? ?? '').trim();
    final raw = e['lexical'];
    final record = raw is Map ? LexicalEntryRecord.fromJson(raw.cast<String, Object?>()) : null;
    // Citation offsets refer to the original text. A plain sense preview
    // also loses Lane's isolated Arabic headword before the English prose.
    final preferSource = widget.at != null || _places.isNotEmpty || id == 'lane-ar';
    final highlight = widget.highlightSenseId?.trim().isNotEmpty ?? false;
    final structured =
        widget.at == null &&
        (!preferSource || highlight) &&
        record != null &&
        record.senses.isNotEmpty &&
        record.structure != 'fallback';
    final structuredSenses = _structuredSenses(e);
    final previewSenses = !preferSource && !structured && structuredSenses.length >= 2;
    return Padding(
      padding: EdgeInsets.only(top: widget.grouped ? 4 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            headDisplay,
            style: readingStyle(context, info.language, shelf.textSize * 1.15),
            textDirection: info.rightToLeft ? TextDirection.rtl : null,
          ),
          if (e['matchedForm'] case final String form)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '${tr('Form')}: $form',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          if (!widget.grouped)
            SourceCredit(
              info,
              name: e['possibleMatch'] == true
                  ? tr('Possible match · {0}', [info.dictionaryCredit])
                  : info.dictionaryCredit,
            ),
          if (wordnetLinks.isNotEmpty) _WordnetLinks(e, wordnetLinks),
          if (_historicalDictionaryProvenance(context, info, _places.length)
              case final histProvenance?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                histProvenance,
                key: ValueKey('historical-dict-provenance-${info.id}'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          if (_wordnetProvenance(e) case final provenance?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                provenance,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          if (e['unreviewed'] == true)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                tr('Unreviewed AI-assisted definition'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.tertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (reviewStatus == 'needs_review')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                tr('OCR candidate · needs review'),
                key: ValueKey('ocr-review-badge-${info.id}'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.tertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (previewSenses)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final s in _open ? structuredSenses : structuredSenses.take(4))
                    () {
                      final isMatch =
                          widget.highlightSenseId != null &&
                          widget.highlightSenseId!.isNotEmpty &&
                          s.id == widget.highlightSenseId;
                      final textWidget = Text(
                        '${s.id}. ${s.domain.isEmpty ? '' : '(${s.domain}) '}${s.summary}',
                        style: style.copyWith(fontWeight: FontWeight.w500),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: isMatch
                            ? Container(
                                key: ValueKey('highlighted-sense-${s.id}'),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.secondaryContainer
                                      .withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: textWidget,
                              )
                            : textWidget,
                      );
                    }(),
                  if (!_open && structuredSenses.length > 4)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        tr('{0} more', ['${structuredSenses.length - 4}']),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            )
          // A long article begins with forms and places. This says first what the word means.
          else if (!preferSource && !structured && long && e['gloss'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SelectionArea(
                child: Text(
                  e['gloss'] as String,
                  style: style.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          const SizedBox(height: 6),
          if (wordnetLinks.isNotEmpty &&
              widget.at == null &&
              text.trim() == 'Princeton WordNet 3.0 synset: ${e['pwn30']}')
            const SizedBox.shrink()
          else if (structured) ...[
            LexicalArticleView(
              record,
              expanded: _open,
              highlightSenseId: widget.highlightSenseId,
              hideWordnetIds: wordnetLinks.isNotEmpty || _wordnetProvenance(e) != null,
              firstSensePrefix: _prefix,
              textDirection: bodyDirection,
            ),
            if (_open) ...[
              const SizedBox(height: 4),
              SelectableText.rich(
                key: _article,
                _linked(text.length, style),
                textDirection: bodyDirection,
              ),
            ],
          ] else ...[
            if (widget.at == null && record != null && record.forms.isNotEmpty)
              LexicalArticleView(record, expanded: _open, formsOnly: true),
            widget.at != null || _places.isNotEmpty
                ? SelectableText.rich(
                    key: _article,
                    _linked(long && !_open ? cutAt(text, 380) : text.length, style),
                    textDirection: bodyDirection,
                  )
                : SelectionArea(
                    child: Text.rich(
                      _linked(long && !_open ? cutAt(text, 380) : text.length, style),
                      textDirection: bodyDirection,
                    ),
                  ),
          ],
          if (arabicBody)
            FutureBuilder(
              future: shelf.open(id),
              builder: (context, state) {
                final pack = state.data;
                final at = pack?.find(e['ref'] as String).firstOrNull;
                if (pack == null || at == null) return const SizedBox.shrink();
                return QuickTranslation(pack, at);
              },
            ),
          if (long ||
              (previewSenses && structuredSenses.length > 4) ||
              (structured &&
                  (record.senses.length > 4 ||
                      record.forms.length > 5 ||
                      record.notes.length > 2 ||
                      _places.isNotEmpty ||
                      record.senses.map((s) => s.definition).join('\n').trim() != text.trim())) ||
              (widget.at == null && (record?.forms.length ?? 0) > 5))
            TextButton(
              onPressed: () => setState(() => _open = !_open),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(_open ? tr('Show less') : tr('Show the whole article')),
            ),
        ],
      ),
    );
  }
}

class _WordnetLinks extends StatelessWidget {
  const _WordnetLinks(this.entry, this.links);

  final Json entry;
  final List<Json> links;

  Future<void> _source(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('WordNet sense')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entry['pwn30'] case final String pwn30 when pwn30.isNotEmpty)
              SelectableText('Princeton WordNet 3.0 · $pwn30 → ILI ${entry['ili']}')
            else if (entry['ili'] case final String ili when ili.isNotEmpty)
              SelectableText('ILI $ili'),
            if (entry['ciliCredit'] case final String credit when credit.isNotEmpty)
              SelectableText(credit),
            if (entry['ciliSource'] case final String source when source.isNotEmpty)
              ModelSource(source),
            for (final link in links) ...[
              const SizedBox(height: 8),
              SelectableText(
                '${link['dictionary']} · ${link['synset']}'
                '${link['ili'] != null ? ' · ${link['ili']}' : ''} · ${link['licence']}',
              ),
              SelectableText((link['lemmas'] as List).join(', ')),
              SelectableText(link['attribution'] as String),
              ModelSource(link['source'] as String),
            ],
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final link in links)
                Text(
                  '${(link['language'] as String).toUpperCase()} · ${(link['lemmas'] as List).join(', ')}',
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
            ],
          ),
        ),
      ),
      IconButton(
        tooltip: tr('WordNet sense'),
        icon: const Icon(Icons.info_outline, size: 18),
        onPressed: () => _source(context),
      ),
    ],
  );
}

final _spacePattern = RegExp(r'\s');
final _firstLetter = RegExp(r'\p{L}', unicode: true);
final _rtlScript = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]');

bool _startsRtl(String text) => switch (_firstLetter.firstMatch(text)?[0]) {
  final first? => _rtlScript.hasMatch(first),
  null => false,
};

/// The end of the last whole word before [near].
int cutAt(String text, int near) {
  final space = text.lastIndexOf(_spacePattern, near);
  return space < near ~/ 2 ? near : space;
}

/// Concise source provenance line for WN-LMF dictionary entries carrying
/// `wordnet` annotations (`sense`, `synset`, `ili`, lexicon licence/cross-link).
String? _wordnetProvenance(Json entry) {
  final raw = entry['senses'];
  if (raw is! List || raw.isEmpty) return null;
  final senses = <String>[], synsets = <String>[], ilis = <String>[];
  String? lexicon, licence, otherLang;
  for (final item in raw) {
    if (item is! Map) continue;
    final sense = item['sense'] as String? ?? '';
    final synset = item['synset'] as String? ?? '';
    final ili = item['ili'] as String? ?? '';
    if (sense.isNotEmpty && !senses.contains(sense)) senses.add(sense);
    if (synset.isNotEmpty && !synsets.contains(synset)) synsets.add(synset);
    if (ili.isNotEmpty && !ilis.contains(ili)) ilis.add(ili);
    lexicon ??= (item['lexicon'] as String?)?.isNotEmpty == true ? item['lexicon'] as String : null;
    licence ??= (item['licence'] as String?)?.isNotEmpty == true ? item['licence'] as String : null;
    otherLang ??= (item['other_language'] as String?)?.isNotEmpty == true
        ? item['other_language'] as String
        : null;
  }
  final parts = <String>[
    ?lexicon,
    if (ilis.isNotEmpty) 'ILI ${ilis.take(3).join(', ')}',
    if (synsets.isNotEmpty) synsets.take(3).join(', '),
    if (senses.isNotEmpty) senses.take(3).join(', '),
    if (otherLang != null) trLanguage(otherLang),
    ?licence,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Concise bibliographic edition, licence, and primary-citation line for
/// historical dictionaries registered in [historicalDictionaryRegister] (`SCH-08`).
String? _historicalDictionaryProvenance(BuildContext context, PackInfo info, int citationCount) {
  final registered = lookupHistoricalDictionary(info.id) ?? lookupHistoricalDictionary(info.title);
  if (registered == null) return null;
  final words = FolioWords.of(context);
  final licence = info.licence.id.isNotEmpty ? info.licence.name : registered.licence;
  final parts = <String>[
    if (registered.author.isNotEmpty) registered.author,
    registered.edition,
    if (licence.isNotEmpty) licence,
    if (citationCount > 0)
      words.plural(citationCount, '1 primary citation', '{0} primary citations'),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

List<({String id, String domain, String summary})> _structuredSenses(Json entry) {
  final raw = entry['senses'];
  if (raw is! List || raw.isEmpty) return const [];
  final out = <({String id, String domain, String summary})>[];
  for (final item in raw) {
    if (item is! Map) continue;
    // Skip WordNet synset rows (handled separately by _wordnetProvenance).
    if (item.containsKey('synset') || item.containsKey('ili')) continue;
    final id = (item['id'] as String? ?? '').trim();
    final gloss = (item['gloss'] as String? ?? '').trim();
    final def = (item['definition'] as String? ?? '').trim();
    final summary = gloss.isNotEmpty ? gloss : def;
    if (id.isEmpty || summary.isEmpty) continue;
    out.add((id: id, domain: (item['domain'] as String? ?? '').trim(), summary: summary));
  }
  return out;
}
