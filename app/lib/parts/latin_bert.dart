import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../words/words.dart';

/// The helper returns section identifiers only. Display text always comes from
/// the installed article. Never accept a shifted or duplicate occurrence.
List<String> latinBertHints(Pack dictionary, List<Json> tokens, Json response, {Pack? wordnet}) {
  if (response['model'] != 'latin-bert-ls-v1' ||
      response['source'] != 'lewis-short' ||
      response['results'] is! List) {
    return [];
  }
  final results = (response['results'] as List).whereType<Json>();
  final hints = <String>[];
  for (final token in tokens) {
    final matches = results
        .where((r) => r['start'] == token['start'] && r['end'] == token['end'])
        .toList();
    if (matches.length != 1) continue;
    final r = matches.single;
    final gap = r['gap'];
    if (r['text'] != token['text'] ||
        r['lemma'] != token['lemma'] ||
        gap is! num ||
        !gap.isFinite ||
        gap < 0.02 ||
        r['key'] is! String ||
        r['section'] is! String) {
      continue;
    }
    final heading = latinSectionHint(
      dictionary,
      token['lemma'] as String,
      r['key'] as String,
      r['section'] as String,
    );
    if (heading == null) continue;
    final word = '${token['text']} (#${token['position']})';
    hints.add('$word · $heading');
    if (wordnet != null && wordnet.info.id == 'latin-wordnet' && token['pos'] is String) {
      final entries = latinDictionaryArticles(wordnet, [token['lemma'] as String]);
      final related = relatedLatinSynset(
        token['pos'] as String,
        heading,
        entries.expand((a) => a.lines).where((l) => l.definition).map((l) => l.text),
      );
      if (related != null) hints.add('$word · ${tr('Possible WordNet sense')} · $related');
    }
  }
  return hints;
}

Future<List<String>> queryLatinBert(
  String text,
  List<Json> tokens,
  Future<Pack> Function() dictionary,
) async {
  final data = await _ask(text, tokens, 'latin-senses');
  return latinBertHints(await dictionary(), tokens, data);
}

Future<Json> _ask(String text, List<Json> tokens, String endpoint) async {
  final client = http.Client();
  try {
    final request = http.Request('POST', Uri.parse('http://127.0.0.1:8766/v1/$endpoint'))
      ..followRedirects = false
      ..headers['Content-Type'] = 'application/json'
      ..bodyBytes = utf8.encode(jsonEncode({'text': text, 'tokens': tokens}));
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) throw const FormatException();
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
    return data;
  } finally {
    client.close();
  }
}

typedef GeorgesExample = ({String text, double cosine});

List<GeorgesExample> _examples(Json result) {
  final raw = result['model_examples'];
  if (result['reviewed'] != true || raw is! List || raw.length != 2) return const [];
  final examples = <GeorgesExample>[];
  for (final item in raw) {
    if (item is! Json || item['id'] != result['id']) return const [];
    final text = item['text'], score = item['cosine'];
    if (text is! String ||
        text.trim().isEmpty ||
        text.length > 320 ||
        score is! num ||
        !score.isFinite ||
        score.abs() > 1 ||
        examples.any((e) => e.text == text.trim() || e.cosine < score)) {
      return const [];
    }
    examples.add((text: text.trim(), cosine: score.toDouble()));
  }
  return examples;
}

typedef GeorgesHint = ({
  List<GeorgesExample> examples,
  String word,
  String definition,
  List<String> alternatives,
  Uri source,
  double gap,
  bool reviewed,
});

List<GeorgesHint> georgesHints(List<Json> tokens, Json response) {
  if (response['model'] != 'georges-1843-v1' ||
      response['source'] != 'georges-1843' ||
      response['results'] is! List) {
    return [];
  }
  final results = (response['results'] as List).whereType<Json>();
  final hints = <GeorgesHint>[];
  final id = RegExp(r'^georges-1843\.(28179890|28180910)\.tl\d+-\d+\.\d+$');
  for (final token in tokens) {
    final r = results
        .where((v) => v['start'] == token['start'] && v['end'] == token['end'])
        .singleOrNull;
    if (r == null || r['text'] != token['text'] || r['lemma'] != token['lemma']) continue;
    final gap = r['gap'], url = r['url'], definition = r['definition'];
    if (gap is! num ||
        !gap.isFinite ||
        gap < 0.035 ||
        gap > 2 ||
        definition is! String ||
        definition.trim().isEmpty ||
        r['id'] is! String ||
        !id.hasMatch(r['id'] as String) ||
        url is! String ||
        !RegExp(r'^https://www\.e-rara\.ch/zut/content/pageview/\d+$').hasMatch(url) ||
        r['reviewed'] is! bool ||
        r['alternatives'] is! List) {
      continue;
    }
    final alternatives = <String>{};
    for (final a in (r['alternatives'] as List).whereType<Json>()) {
      final other = a['definition'];
      if (a['id'] is String &&
          a['id'] != r['id'] &&
          id.hasMatch(a['id'] as String) &&
          a['reviewed'] == r['reviewed'] &&
          other is String &&
          other.isNotEmpty &&
          other != definition) {
        alternatives.add(other);
      }
    }
    hints.add((
      examples: _examples(r),
      word: "${token['text']} (#${token['position']})",
      definition: definition,
      alternatives: alternatives.take(3).toList(),
      source: Uri.parse(url),
      gap: gap.toDouble(),
      reviewed: r['reviewed'] as bool,
    ));
  }
  return hints;
}

Future<List<GeorgesHint>> queryGeorges(String text, List<Json> tokens) async =>
    georgesHints(tokens, await _ask(text, tokens, 'georges'));

typedef _WordNetAlternatives = ({String label, List<String> readings});

enum _Source { georges, lewis, compare }

// Each index can abstain or be unavailable independently. Keep the two
// rankings distinct and never use a translation to manufacture agreement.
Future<List<Object>> _compare(Shelf shelf, String text, List<Json> tokens, int? position) async {
  final lines = <Object>[];
  try {
    final hints = await queryGeorges(text, tokens);
    lines.add(tr('Latin BERT suggestions · Georges 1843'));
    lines.addAll(hints);
    if (hints.isEmpty) lines.add(tr('No clear meaning found in Georges.'));
  } catch (_) {
    lines.add(tr('Check the local Georges citation index and Latin BERT helper.'));
  }
  Pack? wordnet;
  if (shelf.has('latin-wordnet')) {
    try {
      wordnet = await shelf.openTransient('latin-wordnet');
    } catch (_) {
      lines.add('Latin WordNet · ${tr('Could not open the selected dictionary.')}');
    }
  }
  try {
    final response = await _ask(text, tokens, 'latin-senses');
    final dictionary = await shelf.openTransient('lewis-short');
    final hints = latinBertHints(dictionary, tokens, response, wordnet: wordnet);
    lines.add(tr('Latin BERT suggestions · Lewis & Short'));
    lines.addAll(hints);
    if (hints.isEmpty) lines.add(tr('No clear section match.'));
  } catch (_) {
    lines.add(tr('Check the local Latin BERT helper and Lewis & Short dictionary.'));
  }
  // Keep the installed dictionary usable when either helper abstains.
  final selected = tokens.where((t) => t['position'] == position).singleOrNull;
  if (wordnet != null &&
      selected != null &&
      selected['lemma'] is String &&
      selected['pos'] is String) {
    final lemma = selected['lemma'] as String;
    final definitions = latinSynsetsForPos(
      selected['pos'] as String,
      latinDictionaryArticles(wordnet, [
        lemma,
      ]).expand((entry) => entry.lines).where((line) => line.definition).map((line) => line.text),
    ).toSet();
    if (definitions.isNotEmpty) {
      lines.add((
        label: 'WordNet · $lemma · ${definitions.length}',
        readings: definitions.toList(),
      ));
    }
  }
  return lines;
}

class LatinBert extends StatefulWidget {
  const LatinBert(this.text, this.tokens, {this.dictionaryMenu, this.selectedPosition, super.key});
  final Widget? dictionaryMenu;
  final int? selectedPosition;
  final String text;
  final List<Json> tokens;
  @override
  State<LatinBert> createState() => _LatinBertState();
}

class _LatinBertState extends State<LatinBert> {
  Future<List<Object>>? _future;
  _Source _source = _Source.georges;
  bool get _german => _source == _Source.georges;

  Future<void> _open(Uri url) async {
    if (!await launchUrl(url, mode: LaunchMode.externalApplication).catchError((_) => false) &&
        mounted) {
      ShelfScope.of(context).notices.say(url.toString(), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final english = shelf.has('lewis-short');
    void run(_Source source) => setState(() {
      _source = source;
      _future = switch (source) {
        _Source.compare => _compare(shelf, widget.text, widget.tokens, widget.selectedPosition),
        _Source.georges => queryGeorges(widget.text, widget.tokens),
        _Source.lewis => queryLatinBert(
          widget.text,
          widget.tokens,
          () => shelf.openTransient('lewis-short'),
        ),
      };
    });
    final prompt = tr('Send this sentence to local Latin BERT (127.0.0.1)');
    return FutureBuilder<List<Object>>(
      future: _future,
      builder: (context, snapshot) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else ...[
            if (english)
              PopupMenuButton<_Source>(
                tooltip: prompt,
                onSelected: run,
                itemBuilder: (_) => [
                  const PopupMenuItem(value: _Source.georges, child: Text('Georges 1843 (DE)')),
                  const PopupMenuItem(value: _Source.lewis, child: Text('Lewis & Short (EN)')),
                  PopupMenuItem(
                    value: _Source.compare,
                    child: Text(
                      shelf.has('latin-wordnet')
                          ? 'Georges · Lewis & Short · WordNet'
                          : 'Georges · Lewis & Short',
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    '$prompt ▾',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              )
            else
              TextButton(
                onPressed: () => run(_Source.georges),
                child: Text('$prompt · Georges 1843 (DE)'),
              ),
            if (snapshot.hasData) ...[
              if (_source == _Source.compare && widget.dictionaryMenu != null)
                widget.dictionaryMenu!,
              if (_source != _Source.compare)
                Text(
                  _german
                      ? tr('Latin BERT suggestions · Georges 1843')
                      : tr('Latin BERT suggestions · Lewis & Short'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              if (snapshot.data!.isEmpty && _german) ...[
                Text(tr('No clear meaning found in Georges.')),
                if (widget.dictionaryMenu != null) widget.dictionaryMenu!,
              ] else if (snapshot.data!.isEmpty)
                Text(tr('No clear section match.')),
              for (final line in snapshot.data!)
                if (line is _WordNetAlternatives)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(line.label),
                    children: [for (final reading in line.readings) SelectableText(reading)],
                  )
                else if (line is GeorgesHint) ...[
                  SelectableText('${line.word} · ${line.definition}'),
                  if (!line.reviewed) Text(tr('Unverified OCR')),
                  if (line.examples.isNotEmpty)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(tr('Why this meaning?')),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(
                            'Closest Latin examples for this sense. Model inputs may expand dictionary fragments. Similarity is not a probability.',
                          ),
                        ),
                        for (final example in line.examples)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: SelectableText(example.text),
                            subtitle: Text(
                              tr('Cosine similarity · {0}', [example.cosine.toStringAsFixed(3)]),
                            ),
                          ),
                      ],
                    ),
                  if (line.alternatives.isNotEmpty)
                    Text(tr('Other meanings · {0}', [line.alternatives.join(' · ')])),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        tr('Cosine margin · {0}', [line.gap.toStringAsFixed(3)]),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton.icon(
                        onPressed: () => _open(line.source),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('ETH Zürich'),
                      ),
                    ],
                  ),
                ] else
                  SelectableText(line as String),
            ],
            if (snapshot.hasError) ...[
              Text(
                _german
                    ? tr('Check the local Georges citation index and Latin BERT helper.')
                    : tr('Check the local Latin BERT helper and Lewis & Short dictionary.'),
              ),
              TextButton.icon(
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(tr('Documentation')),
                onPressed: () => _open(
                  Uri.parse(
                    'https://github.com/CrispStrobe/CrispEmbed/blob/main/tools/nlp/${_german ? 'GEORGES' : 'LATIN_WSD'}.md',
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
