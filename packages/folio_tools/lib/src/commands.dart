import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:http/http.dart' as http;

import 'library.dart';

typedef Json = Map<String, Object?>;

/// One argument of a command.
class Param {
  const Param(this.name, this.help, {this.type = 'string', this.required = false, this.fallback});

  final String name;
  final String help;

  /// `string` or `integer`.
  final String type;
  final bool required;
  final Object? fallback;
}

/// Something a reader can ask for. The command line, the MCP server and the
/// app all offer exactly these, so they cannot drift apart.
class Command {
  const Command(
    this.name,
    this.tool,
    this.help,
    this.params,
    this.run,
    this.show, {
    this.online = false,
  });

  /// Name on the command line.
  final String name;

  /// Name as an MCP tool.
  final String tool;
  final String help;
  final List<Param> params;

  /// Whether it asks a server on the internet.
  final bool online;

  final Future<Json> Function(Library library, Json arguments) run;

  /// Text form of a result, for people.
  final String Function(Json result) show;

  /// Checks [arguments], fills in defaults and runs the command.
  Future<Json> call(Library library, Json arguments) {
    final checked = <String, Object?>{};
    for (final name in arguments.keys) {
      if (!params.any((p) => p.name == name)) throw UserError('Unknown argument "$name"');
    }
    for (final p in params) {
      var value = arguments[p.name] ?? p.fallback;
      if (value == null) {
        if (p.required) throw UserError('Missing argument "${p.name}": ${p.help}');
        continue;
      }
      if (p.type == 'integer' && value is String) value = int.tryParse(value);
      if (p.type == 'integer' ? value is! int || value < 0 : value is! String) {
        throw UserError('"${p.name}" must be ${p.type == 'integer' ? 'a whole number' : 'text'}');
      }
      checked[p.name] = value;
    }
    return run(library, checked);
  }

  Json get inputSchema => {
    'type': 'object',
    'properties': {
      for (final p in params)
        p.name: {'type': p.type, 'description': p.help, 'default': ?p.fallback},
    },
    'required': [
      for (final p in params)
        if (p.required) p.name,
    ],
    'additionalProperties': false,
  };
}

const _text = Param('text', 'Id of the text, from the list of texts', required: true);
const _ref = Param(
  'ref',
  'Place in the text: "Mk 1,1-8", "Mark 1" or "MRK.1.1" in the Bible, "1.35" in numbered texts',
  required: true,
);

final List<Command> commands = [
  Command(
    'texts',
    'list_texts',
    'Lists the installed texts and dictionaries with language, edition and licence.',
    const [],
    (library, _) async => {
      'texts': [for (final p in library.packs) p.toJson()],
    },
    (r) => [
      for (final t in _list(r, 'texts'))
        '${t['id']}  ${t['title']}${t['author'] == null ? '' : ', ${t['author']}'} '
            '(${t['language']}, ${t['licence']})',
    ].join('\n'),
  ),
  Command(
    'read',
    'read_passage',
    'Shows a passage, or a whole chapter, with notes, variant readings and page numbers.',
    const [_text, _ref, Param('limit', 'Most passages to show', type: 'integer', fallback: 50)],
    _read,
    (r) => [
      for (final p in _list(r, 'passages')) ...[
        '${p['ref']}  ${p['text']}',
        for (final a in _list(p, 'annotations'))
          '    [${a['type']}] ${a['on'] == null ? '' : '${a['on']}: '}'
              '${(a['data'] as Map).values.join(' · ')}',
      ],
      if (r['more'] != null) '… ${r['more']} more',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'search',
    'search_text',
    'Searches one text, several, or all. Words may omit accents, points and vowels. '
        '"a b" is a phrase, "a ..2 b" allows up to two words between, a NEAR/5 b is within five words, '
        '-a excludes, a|b is either, * and ? are wildcards. '
        'lemma:, morph:, pos:, strong: and gloss: search the analysis, & joins conditions on one word '
        '(lemma:λεγω&morph:V-A*, strong:G3056), text=λόγος is exact spelling, '
        'iustitia~ also finds medieval and early modern spellings (iusticia), '
        'iustitia~1 or ~2 also words with that many wrong letters, as in scanned texts. '
        'Long passages are shortened to the words around the first match.',
    const [
      Param('text', 'Id of the text, several with commas, or "all"', required: true),
      Param('query', 'What to look for', required: true),
      Param('within', 'Only below this place, such as a book or chapter'),
      Param('limit', 'Most passages to show; 20, or 3 of each text', type: 'integer'),
      Param('offset', 'Passages to skip', type: 'integer', fallback: 0),
    ],
    _search,
    (r) => [
      for (final t in r['texts'] == null ? [r] : _list(r, 'texts')) _showHits(t),
      if (r['nothing'] case final List<Object?> n when n.isNotEmpty) 'Nothing in ${n.join(', ')}',
      if (r['skipped'] case final Json s)
        'Not searched, because the query needs an analysis they lack: ${s.keys.join(', ')}',
    ].join('\n\n'),
  ),
  Command(
    'word',
    'analyse_word',
    'Gives lemma, morphology, Strong number and gloss of the words of a passage.',
    const [_text, _ref, Param('word', 'Only this word, by its form')],
    _word,
    (r) => [
      for (final w in _list(r, 'words'))
        '${w['text']}  ${w.entries.where((e) => e.key != 'text' && e.key != 'form').map((e) => '${e.key}: ${e.value}').join(', ')}',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'define',
    'look_up_lexicon',
    'Looks a word up in the installed dictionaries, by headword or Strong number (G3056, H430).',
    const [
      Param('word', 'Headword or Strong number', required: true),
      Param('dictionary', 'Only this dictionary'),
    ],
    _define,
    (r) => [
      for (final e in _list(r, 'entries'))
        '${e['headword']} (${e['dictionary']}, ${e['ref']})\n${e['text']}\n[${e['licence']}] ${e['attribution']}\n',
      if (_list(r, 'entries').isEmpty) 'Not found',
    ].join('\n').trimRight(),
  ),
  Command(
    'compare',
    'compare_editions',
    'Puts the same biblical passage from all installed editions side by side.',
    const [_ref],
    _compare,
    (r) => [
      for (final e in _list(r, 'editions')) '${e['id']}  ${e['text']}',
      if (r['note'] != null) 'Note: ${r['note']}',
    ].join('\n'),
  ),
  Command(
    'notes',
    'read_commentary',
    'Shows the study notes that cover a biblical verse.',
    const [_ref],
    _notes,
    (r) => [
      for (final n in _list(r, 'notes'))
        '${n['ref']}\n${n['text']}\n[${n['licence']}] ${n['attribution']}\n',
      if (_list(r, 'notes').isEmpty) 'No notes',
    ].join('\n').trimRight(),
  ),
  Command(
    'quote',
    'check_quotation',
    'Finds where a quotation comes from and lists every word that differs from the text. '
        'Use it to check quotations before relying on them.',
    const [
      Param('quote', 'The quotation', required: true),
      Param('text', 'Only look in this text'),
    ],
    _quote,
    (r) => r['found'] == false
        ? 'Not found in the installed texts'
        : [
            '${r['ref']}: ${const {'exact': 'word for word', 'spelling': 'same words, other spelling', 'different': 'words differ'}[r['fidelity']]}'
                ' (${r['same']} of ${r['words']} words)',
            '${r['passage']}',
            for (final d in _list(r, 'differences'))
              if (r['fidelity'] == 'spelling' || d['spelling'] != true)
                '  ${d['quoted'] == '' ? '(missing)' : d['quoted']} → ${d['text'] == '' ? '(not in the text)' : d['text']}',
            if (r['fidelity'] == 'different')
              if (_list(r, 'differences').where((d) => d['spelling'] == true).length case final n
                  when n > 0)
                '  $n more differ only in spelling',
            _credit(r),
          ].join('\n'),
  ),
  Command(
    'woerterbuch',
    'german_dictionary',
    'Looks a headword up in the 48 dictionaries of Wörterbuchnetz (Trier), such as '
        'DWB (Grimm), GWB (Goethe), Lexer or Adelung, and links to the articles. Needs the internet.',
    const [
      Param('word', 'Headword; * stands for any letters', required: true),
      Param('dictionary', 'Short name of the dictionary', fallback: 'DWB'),
    ],
    _woerterbuch,
    (r) => [
      for (final e in _list(r, 'entries'))
        '${e['headword']}${e['grammar'] == null ? '' : ' (${e['grammar']})'}, ${e['dictionary']} ${e['place'] ?? ''}\n  ${e['link']}',
      if (_list(r, 'entries').isEmpty) 'Not found',
    ].join('\n'),
    online: true,
  ),
];

List<Json> _list(Json j, String key) => ((j[key] as List<Object?>?) ?? const []).cast<Json>();

Json _source(PackInfo info) => {
  'id': info.id,
  'title': info.title,
  'edition': ?info.edition,
  'licence': info.licence.id,
  'attribution': info.attribution,
};

String _credit(Json result) {
  final s = result['source'] as Json;
  return '[${s['licence']}] ${s['attribution']}';
}

List<int> _find(Pack pack, String ref) {
  final found = pack.resolve(ref);
  if (found.isEmpty) throw UserError('${pack.info.id} has no passage "$ref"');
  return found;
}

Future<Json> _read(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final found = _find(pack, a['ref'] as String);
  final limit = a['limit'] as int;
  return {
    'source': _source(pack.info),
    'passages': [
      for (final p in found.take(limit))
        {
          'ref': pack.refs[p],
          'page': ?_page(pack, p),
          'text': pack.passageText(p),
          'annotations': [
            for (final n in pack.annotationsOf(p))
              {
                'type': n.type,
                if (n.end > n.start) 'on': pack.text(n.start, n.end),
                'data': n.data,
              },
          ],
        },
    ],
    if (found.length > limit) 'more': found.length - limit,
  };
}

String? _page(Pack pack, int passage) =>
    pack.start(passage) < pack.end(passage) ? pack.page(pack.start(passage)) : null;

String _showHits(Json r) => [
  if (r['heading'] != null) '${r['heading']}',
  'Passages: ${r['passages']}, matches: ${r['matches']}',
  (r['distribution'] as Map).entries.map((e) => '${e.key} ${e.value}').join(', '),
  if (r['forms'] case final Map<Object?, Object?> f when f.length > 1)
    'Found as: ${f.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
  for (final h in _list(r, 'hits')) '${h['ref']}  ${h['text']}',
  _credit(r),
].join('\n');

Future<Json> _search(Library library, Json a) async {
  final wanted = (a['text'] as String).split(',').map((t) => t.trim()).toList();
  final Query query;
  try {
    query = Query.parse(a['query'] as String);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  if (wanted.length == 1 && wanted.first != 'all') {
    return _searchOne(await library.open(wanted.first), query, a, 20);
  }
  final found = <Json>[], nothing = <String>[], skipped = <String, String>{};
  for (final id in wanted.contains('all') ? _readable(library) : wanted) {
    final pack = await library.open(id);
    try {
      final result = _searchOne(pack, query, a, 3);
      if (result['passages'] == 0) {
        nothing.add(id);
      } else {
        found.add({'heading': pack.info.title, ...result});
      }
    } on UserError catch (e) {
      skipped[id] = e.message;
    }
  }
  return {'texts': found, 'nothing': nothing, if (skipped.isNotEmpty) 'skipped': skipped};
}

/// Texts, without dictionaries and notes.
List<String> _readable(Library library) => [
  for (final p in library.packs)
    if (const {'bible', 'plain'}.contains(p.references)) p.id,
];

Json _searchOne(Pack pack, Query query, Json a, int limit) {
  try {
    query.checkLayers(pack);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  var hits = query.run(pack);
  if (a['within'] case final String within) {
    final inside = _find(pack, within).toSet();
    hits = [
      for (final h in hits)
        if (inside.contains(h.passage)) h,
    ];
  }
  final language = pack.info.language;
  final forms = <String, int>{};
  for (final h in hits) {
    for (final s in h.spans) {
      final form = [
        for (final w in wordsOf(pack.text(s.start, s.end), language)) fold(w, language),
      ].join(' ');
      forms.update(form, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final common = forms.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
  final distribution = <String, int>{};
  for (final h in hits) {
    distribution.update(pack.refs[h.passage].split('.').first, (n) => n + 1, ifAbsent: () => 1);
  }
  return {
    'source': _source(pack.info),
    'passages': hits.length,
    'matches': hits.fold<int>(0, (n, h) => n + h.spans.length),
    'distribution': distribution,
    'forms': Map.fromEntries(common.take(12)),
    'hits': [
      for (final h in hits.skip(a['offset'] as int).take(a['limit'] as int? ?? limit))
        {
          'ref': pack.refs[h.passage],
          ..._excerpt(pack, h),
          'matches': [for (final s in h.spans) pack.text(s.start, s.end)],
        },
    ],
  };
}

/// The passage, or the part around the first match if it is long.
Json _excerpt(Pack pack, Hit hit) {
  const around = 20;
  final start = pack.start(hit.passage), end = pack.end(hit.passage);
  if (end - start <= 80) return {'text': pack.passageText(hit.passage)};
  final span = hit.spans.first;
  final from = span.start - around <= start ? start : span.start - around;
  final to = span.end + around >= end ? end : span.end + around;
  return {
    'text': '${from > start ? '… ' : ''}${pack.text(from, to)}${to < end ? ' …' : ''}',
    'shortened': true,
  };
}

Future<Json> _word(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final only = a['word'] == null ? null : fold(a['word'] as String, pack.info.language);
  final words = [
    for (final p in _find(pack, a['ref'] as String).take(20))
      for (var t = pack.start(p); t < pack.end(p); t++)
        if (only == null || pack.layer('form')!.value(t) == only) _analysis(pack, t),
  ];
  return {'source': _source(pack.info), 'words': words};
}

Json _analysis(Pack pack, int token) {
  final values = pack.token(token);
  final morph = values['morph'];
  return {
    ...values,
    'meaning': ?(morph == null
        ? null
        : explainMorphology(morph, values['lang'] ?? pack.info.language)),
  };
}

Future<Json> _define(Library library, Json a) async {
  final word = (a['word'] as String).trim();
  final wanted = a['dictionary'] as String?;
  final dictionaries = [
    for (final p in library.packs)
      if (p.references == 'lexicon' && (wanted == null || p.id == wanted)) p,
  ];
  if (dictionaries.isEmpty) throw UserError('No such dictionary installed');
  final strong = RegExp(r'^([GH])0*(\d{1,4})([a-z]?)$', caseSensitive: false).firstMatch(word);
  final number = strong == null
      ? null
      : '${strong[1]!.toUpperCase()}${strong[2]!.padLeft(4, '0')}${strong[3]!.toLowerCase()}';
  final entries = <Json>[];
  for (final info in dictionaries) {
    final pack = await library.open(info.id);
    final found = <int>{};
    if (number != null) {
      // G2424 also finds its divisions G2424G, G2424H and so on.
      final layer = pack.layer('strong');
      for (var i = 0; i < pack.passageCount; i++) {
        final listed = layer?.value(pack.start(i)) ?? '';
        for (final n in listed.isEmpty ? [pack.refs[i]] : listed.split(' ')) {
          if (n.toLowerCase() == number.toLowerCase() ||
              (n.length == 6 && number.length == 5 && n.startsWith(number))) {
            found.add(i);
          }
        }
      }
    } else {
      final lemma = pack.layer('lemma~')!;
      final folded = fold(word, info.language);
      final at = lemma.terms.lowerBound(folded);
      if (folded.isNotEmpty && at < lemma.terms.length && lemma.terms[at] == folded) {
        found.addAll([
          for (var i = 0; i < pack.passageCount; i++)
            if (lemma.id(pack.start(i)) == at) i,
        ]);
      }
    }
    for (final p in found) {
      entries.add({
        'dictionary': info.id,
        'ref': pack.refs[p],
        'headword': pack.layer('lemma')!.value(pack.start(p)),
        'text': pack.text(pack.start(p) + 1, pack.end(p)),
        'licence': info.licence.id,
        'attribution': info.attribution,
      });
    }
  }
  return {'entries': entries};
}

Future<Json> _compare(Library library, Json a) async {
  final editions = <Json>[];
  for (final info in library.packs.where((p) => p.references == 'bible')) {
    final pack = await library.open(info.id);
    final found = pack.resolve(a['ref'] as String);
    if (found.isEmpty) continue;
    editions.add({
      ..._source(info),
      'text': [for (final p in found) pack.passageText(p)].join('\n'),
    });
  }
  if (editions.isEmpty) throw UserError('No installed edition has "${a['ref']}"');
  return {
    'editions': editions,
    if (editions.any((e) => (e['id'] as String).startsWith('lxx')))
      'note':
          'Verses are matched by number. The Septuagint counts differently in places, '
          'above all in Psalms and Jeremiah.',
  };
}

Future<Json> _notes(Library library, Json a) async {
  final code = verseCode(normaliseRef(a['ref'] as String, 'bible'));
  if (code == null) throw UserError('"${a['ref']}" is not a verse such as "John 1:1"');
  final commentaries = library.packs.where((p) => p.references == 'commentary');
  if (commentaries.isEmpty) throw UserError('No commentary installed');
  final notes = <Json>[];
  for (final info in commentaries) {
    final pack = await library.open(info.id);
    for (var i = 0; i < pack.passageCount; i++) {
      final range = pack.refs[i].split('~').first.split('-');
      final from = verseCode(range.first), to = verseCode(range.last);
      if (from == null || to == null || code < from || code > to) continue;
      notes.add({
        'ref': pack.refs[i],
        'text': pack.passageText(i),
        'licence': info.licence.id,
        'attribution': info.attribution,
      });
    }
  }
  return {'notes': notes};
}

Future<Json> _quote(Library library, Json a) async {
  final wanted = a['text'] as String?;
  Pack? where;
  QuoteMatch? best;
  final texts = wanted != null
      ? [wanted]
      : [
          for (final p in library.packs)
            if (p.references == 'bible' || p.references == 'plain') p.id,
        ];
  for (final id in texts) {
    final pack = await library.open(id);
    final match = checkQuote(pack, a['quote'] as String);
    if (match != null && (best == null || match.same > best.same)) {
      best = match;
      where = pack;
    }
  }
  if (best == null || where == null) return {'found': false, 'searched': texts};
  final first = where.passageOf(best.start), last = where.passageOf(best.end - 1);
  return {
    'found': true,
    'source': _source(where.info),
    'ref': first == last ? where.refs[first] : '${where.refs[first]}-${where.refs[last]}',
    'start': where.refs[first],
    'fidelity': best.fidelity.name,
    'same': best.same,
    'words': best.total,
    'passage': where.text(best.start, best.end),
    'differences': [
      for (final d in best.differences)
        {
          'quoted': d.quoted,
          'text': d.text,
          // The same word with other accents, capitals or letters.
          if (fold(d.quoted, where.info.language) == fold(d.text, where.info.language))
            'spelling': true,
        },
    ],
  };
}

Future<Json> _woerterbuch(Library _, Json a) async {
  final address = Uri.https(
    'api.woerterbuchnetz.de',
    [
      'open-api',
      'dictionaries',
      a['dictionary'] as String,
      'lemmata',
      a['word'] as String,
    ].join('/'),
  );
  final http.Response response;
  try {
    response = await http.get(address).timeout(const Duration(seconds: 20));
  } on Exception catch (e) {
    throw UserError('Wörterbuchnetz cannot be reached: $e');
  }
  if (response.statusCode != 200) {
    throw UserError('Wörterbuchnetz answered ${response.statusCode}');
  }
  final Object? body;
  try {
    body = jsonDecode(utf8.decode(response.bodyBytes));
  } on FormatException {
    throw UserError('Wörterbuchnetz sent an answer that is not JSON');
  }
  final entries = body is Json ? body['result_set'] : null;
  return {
    'source': 'Wörterbuchnetz, Trier Center for Digital Humanities, https://woerterbuchnetz.de',
    'entries': [
      if (entries is List<Object?>)
        for (final e in entries.whereType<Json>().take(100))
          {
            'headword': _plain(e['lemma']),
            'dictionary': e['sigle'],
            'grammar': ?_plain(e['gram']),
            'place': ?_plain(e['bookref']),
            'link': e['wbnetzlink'],
          },
    ],
  };
}

/// Wörterbuchnetz leaves character references in its JSON and writes unknown
/// parts of a page number as `[?]`.
String? _plain(Object? value) {
  if (value is! String) return null;
  final text = value
      .replaceAllMapped(
        RegExp(r'&#x([0-9a-fA-F]{1,6});'),
        (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
      )
      .trim();
  return text.isEmpty || text.contains('[?]') ? null : text;
}
