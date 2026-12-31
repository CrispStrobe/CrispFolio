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
List<String> latinBertHints(Pack dictionary, List<Json> tokens, Json response) {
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
    if (heading != null) hints.add('${token['text']} (#${token['position']}) · $heading');
  }
  return hints;
}

Future<List<String>> queryLatinBert(
  String text,
  List<Json> tokens,
  Future<Pack> Function() dictionary,
) async {
  final client = http.Client();
  try {
    final request = http.Request('POST', Uri.parse('http://127.0.0.1:8766/v1/latin-senses'))
      ..followRedirects = false
      ..headers['Content-Type'] = 'application/json'
      ..bodyBytes = utf8.encode(jsonEncode({'text': text, 'tokens': tokens}));
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) throw const FormatException();
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
    return latinBertHints(await dictionary(), tokens, data);
  } finally {
    client.close();
  }
}

class LatinBert extends StatefulWidget {
  const LatinBert(this.text, this.tokens, {super.key});
  final String text;
  final List<Json> tokens;
  @override
  State<LatinBert> createState() => _LatinBertState();
}

class _LatinBertState extends State<LatinBert> {
  Future<List<String>>? _future;
  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return FutureBuilder<List<String>>(
      future: _future,
      builder: (context, snapshot) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (snapshot.hasData) ...[
            Text(
              tr('Latin BERT suggestions · Lewis & Short'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            if (snapshot.data!.isEmpty) Text(tr('No clear section match.')),
            for (final line in snapshot.data!) SelectableText(line),
          ] else ...[
            TextButton(
              onPressed: () => setState(
                () => _future = queryLatinBert(
                  widget.text,
                  widget.tokens,
                  () => shelf.openTransient('lewis-short'),
                ),
              ),
              child: Text(tr('Send this sentence to local Latin BERT (127.0.0.1)')),
            ),
            if (snapshot.hasError) ...[
              Text(tr('Check the local Latin BERT helper and Lewis & Short dictionary.')),
              TextButton.icon(
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(tr('Documentation')),
                onPressed: () async {
                  final url = Uri.parse(
                    'https://github.com/CrispStrobe/CrispEmbed/blob/main/tools/nlp/LATIN_WSD.md',
                  );
                  if (!await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      ).catchError((_) => false) &&
                      context.mounted) {
                    shelf.notices.say(url.toString(), kind: NoticeKind.error);
                  }
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}
