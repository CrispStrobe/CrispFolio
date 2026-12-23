import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:http/http.dart' as http;

import 'aids.dart';
import 'analysis.dart';
import 'lemmas.dart';
import 'meanings.dart';
import 'library.dart';
import 'machine.dart';
import 'meaning.dart';
import 'models.dart';
import 'parallels.dart';
import 'translation.dart';
import 'whole_texts.dart';

typedef Json = Map<String, Object?>;

/// One argument of a command.
class Param {
  const Param(
    this.name,
    this.help, {
    this.type = 'string',
    this.required = false,
    this.fallback,
    this.table = false,
  });

  final String name;
  final String help;

  /// `string` or `integer`.
  final String type;
  final bool required;
  final Object? fallback;

  /// Whether the command line reads the value from a file.
  final bool table;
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
    this.stores = false,
  });

  /// Name on the command line.
  final String name;

  /// Name as an MCP tool.
  final String tool;
  final String help;
  final List<Param> params;

  /// Whether it asks a server on the internet.
  final bool online;

  /// Whether it changes the library.
  final bool stores;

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
const _counted = Param(
  'numbering',
  'Whose verse numbers the reference uses: original (Hebrew and Greek), eng, lxx or vul',
  fallback: 'original',
);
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
      Param('order', 'text: as they stand; relevance: the most telling first', fallback: 'text'),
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
    'Gives lemma, morphology, Strong number and gloss of the words of a passage. Where the text '
        'has them, also the meaning at this place with its semantic domain, whom a pronoun '
        'refers to, and who does what to whom.',
    const [_text, _ref, Param('word', 'Only this word, by its form')],
    _word,
    (r) => [
      for (final w in _list(r, 'words'))
        '${w['text']}  ${w.entries.where((e) => e.key != 'text' && e.key != 'form').map((e) => '${e.key}: ${e.value}').join(', ')}',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'interlinear',
    'read_interlinear',
    'Shows a passage word by word: below each word its transliteration, its gloss and the words '
        'of a translation that render it. A question mark follows words that a program linked '
        'and was not sure of.',
    const [
      _text,
      _ref,
      Param('with', 'Id of the translation; without it, the first one that is linked'),
      Param('limit', 'Most passages to show', type: 'integer', fallback: 10),
    ],
    _interlinear,
    showInterlinear,
  ),
  Command(
    'translate',
    'machine_translate',
    'Translates passages of a text with a model that runs on this computer, and shows which '
        'words belong together. A machine translation can be wrong anywhere and still sound '
        'right: use printed translations where there are any, and never quote it as one.',
    const [
      _text,
      _ref,
      Param('to', 'Language code, such as de or en', fallback: 'en'),
      Param(
        'model',
        'Id of the model; without it, the best one that is installed. The name of a service that '
            'the user has set up sends the passages there',
      ),
      Param('limit', 'Most passages to translate', type: 'integer', fallback: 5),
      Param('save', 'Stores the translated passages as a text with this id'),
    ],
    _translate,
    (r) => [showInterlinear(r), 'Machine translation, not checked. ${r['credit']}'].join('\n'),
    stores: true,
  ),
  Command(
    'translate-text',
    'translate_whole_texts',
    'Translates whole texts, or what is missing of them, and stores the result as <text>-<to>-machine. '
        'This can take long: what is done is kept, and the next call goes on from there. Passages '
        'that look wrong are noted, by signs that need no knowledge of the languages; read them '
        'with the original. A machine translation can be wrong anywhere and still sound right.',
    const [
      Param('text', 'Id of the text, several with commas', required: true),
      Param('to', 'Language code, such as de or en', fallback: 'en'),
      Param(
        'model',
        'Id of a model, or the name of a service that the user has set up. Several with commas: '
            'the later ones translate what the first cannot. Without it, the best installed model',
      ),
      Param('ref', 'Only these places, separated with semicolons: "1-20; 35"'),
      Param(
        'redo',
        'nothing: only what is missing; doubtful: also try again what looks wrong, and keep '
            'the better one; all: everything anew',
        fallback: 'nothing',
      ),
      _glossary,
      Param('wishes', 'For language models: what else to observe, in a few words'),
      Param('minutes', 'How long to work at most', type: 'integer', fallback: 10),
      Param('parallel', 'How many requests to a service at the same time', type: 'integer'),
      Param('only_count', 'yes: only tell how much would be sent'),
    ],
    translateTexts,
    showTranslated,
    online: true,
    stores: true,
  ),
  Command(
    'check',
    'check_translation',
    'Looks for places where a translation may be wrong: missing numbers, repetitions, odd lengths, '
        'the wrong script, missing words of a glossary, and, with an installed model for the '
        'search by meaning, passages that seem to say something else. It cannot tell that a '
        'translation is right.',
    const [
      Param('text', 'Id of the source', required: true),
      Param('translation', 'Id of the translation', required: true),
      _glossary,
      Param('minutes', 'How long to work at most', type: 'integer', fallback: 10),
      Param('limit', 'Most places to show', type: 'integer', fallback: 20),
    ],
    checkTranslation,
    showChecked,
    stores: true,
  ),
  Command(
    'align',
    'align_translation',
    'Works out which words of a translation render which words of its source, and stores the '
        'links with the translation. If the two are divided differently, the sentences are matched '
        'first, and a copy of the translation is stored that is divided like the source. The '
        'order must be the same in both. A Bible takes about two minutes.',
    const [
      Param('text', 'Id of the source', required: true),
      Param('translation', 'Id of the translation', required: true),
    ],
    _align,
    (r) =>
        '${r['linked']} of ${r['words']} words of ${r['translation']} linked to ${r['text']}, '
        '${r['doubtful']} of them in doubt'
        '${r['matched_sentences'] == 'doubtful' ? '\nThe two texts do not fit each other well: many passages may be in the wrong place.' : ''}',
    stores: true,
  ),
  Command(
    'prepare',
    'prepare_meaning_search',
    'Prepares a text for the search by meaning. This can take long for a large text; what is done '
        'is kept, and the next call goes on from there.',
    const [
      _text,
      Param('minutes', 'How long to work at most', type: 'integer', fallback: 10),
      _meaningModel,
    ],
    _prepare,
    (r) => r['done'] == r['of']
        ? '${r['text']} is ready for the search by meaning'
        : '${r['done']} of ${r['of']} parts of ${r['text']} are ready. Call again to go on.',
    stores: true,
  ),
  Command(
    'meaning',
    'search_by_meaning',
    'Finds passages that mean something similar, also in other languages: a German sentence finds '
        'its counterpart in a Latin, Greek or Arabic text. Works best with a whole sentence, or '
        'with a passage of a text as the example (from and ref). The results are a guess of a '
        'model, not evidence. For words, use a search. The texts must have been prepared.',
    const [
      Param('text', 'Ids of the texts to search in, with commas', required: true),
      Param('query', 'A sentence in any language'),
      Param('from', 'Instead of a query: the text the example is in'),
      Param('ref', 'Instead of a query: the reference of the example'),
      Param('limit', 'Most passages to show for each text', type: 'integer', fallback: 10),
      _meaningModel,
    ],
    _meaning,
    (r) => [
      for (final t in _list(r, 'texts')) ...[
        [
          if (t['ready'] != null) '(only ${t['ready']} of the text is prepared)',
          for (final h in _list(t, 'hits')) '${h['closeness']}  ${h['ref']}  ${h['text']}',
          _credit(t),
        ].join('\n'),
      ],
    ].join('\n\n'),
  ),
  Command(
    'words',
    'word_statistics',
    'Counts words. With a query: how the matches are spread, in ten thousand words of each part, '
        'and which words stand near them more often than elsewhere. Without: the words that '
        'characterise the text, or a part of it, and the most frequent ones. Dictionary forms are '
        'counted where the text has them. The weight says how surprising a number is: above 10.8 '
        'it comes about by chance once in a thousand cases.',
    const [
      _text,
      Param('query', 'What to look for, as in a search'),
      Param('within', 'Only this part, compared with the rest of the text'),
      Param('against', 'Ids of texts in the same language to compare with, with commas'),
      Param('limit', 'Most words to show', type: 'integer', fallback: 25),
    ],
    _wordStatistics,
    (r) {
      String table(String heading, String key) => [
        if (_list(r, key).isNotEmpty) heading,
        for (final w in _list(r, key))
          '  ${'${w['count']}'.padLeft(6)}  ${w['word']}${w['weight'] == null ? '' : '  (${w['expected']} expected, weight ${w['weight']})'}',
      ].join('\n');
      return [
        if (r['matches'] != null) '${r['matches']} matches',
        [
          for (final p in _list(r, 'spread'))
            '  ${'${p['matches']}'.padLeft(6)}  ${p['part']}  (${p['per_10000']} in 10,000 words)',
        ].join('\n'),
        table('Near them:', 'near'),
        table('Characteristic:', 'characteristic'),
        table('Most frequent:', 'frequent'),
        _credit(r),
      ].where((s) => s.isNotEmpty).join('\n\n');
    },
  ),
  Command(
    'lemmas',
    'assign_lemmas',
    'Finds the dictionary form of every word of a text and stores them with it, so that lemma: '
        'searches, dictionaries, parallel passages and word links work with all forms of a word. '
        'It learns from lists of word forms and analysed texts of the same language. About nine '
        'words of ten come out right.',
    const [_text],
    _lemmas,
    (r) =>
        '${r['known']} of ${r['words']} words of ${r['text']} have a dictionary form now, '
        'learnt from ${(r['learnt_from'] as List).join(', ')}',
    stores: true,
  ),
  Command(
    'analyse',
    'analyse_words',
    'Finds for every word of a text its class, its form, its dictionary form and what it depends '
        'on in the sentence, with a model that runs on this computer, and stores that with the '
        'text. Then pos:, morph:, lemma: and relation: can be searched, such as pos:verb, '
        'morph:case=abl or relation:nsubj. What people have checked is not replaced.',
    const [_text, Param('model', 'Id of the model; without it, the best one that is installed')],
    _analyse,
    (r) => '${r['words']} words of ${r['text']} analysed by a program, not checked. ${r['credit']}',
    stores: true,
  ),
  Command(
    'meanings',
    'add_meanings',
    'Adds to a Greek New Testament or Hebrew Bible what each word means at its place, and its '
        'semantic domain, from the installed UBS dictionary. Then sense: and domain: can be '
        'searched, such as domain:trust or domain:speak,_talk.',
    const [_text],
    _meanings,
    (r) =>
        '${r['known']} of ${r['words']} words of ${r['text']} have a meaning now, from ${r['from']}',
    stores: true,
  ),
  Command(
    'parallels',
    'find_parallel_passages',
    'Finds unmarked quotations, borrowed phrases and parallel accounts: places that share uncommon '
        'words close together, in any form and order. Compares a passage, a chapter or a whole text '
        'with itself and the other installed texts of its language. A shared phrase may also be '
        'chance or common usage: judge each place in its context.',
    const [
      _text,
      Param('ref', 'Only this passage or chapter; without it, the whole text'),
      Param('with', 'Ids of the texts to compare with, with commas'),
      Param('limit', 'Most places to show', type: 'integer', fallback: 20),
    ],
    _parallels,
    (r) => [
      for (final p in _list(r, 'places'))
        '${p['ref']}  ${p['text']}\n  = ${p['in']} ${p['other_ref']}  ${p['other_text']}\n    ${p['score']}: ${(p['shared'] as List).join(' ')}\n',
      if (_list(r, 'places').isEmpty) 'Nothing found',
      if (r['more'] case final n?) '… and $n more',
    ].join('\n').trimRight(),
  ),
  Command(
    'aids',
    'list_reading_aids',
    'Lists what there is to help with a text, by its language: dictionaries, dictionary forms, '
        'meanings, printed translations, models for translation and for the search by meaning. '
        'Says what is installed; `folio get <id>` downloads the others.',
    const [_text, Param('for', 'Languages the reader knows, the best first', fallback: 'de,en')],
    _aids,
    (r) => [
      for (final kind in {for (final a in _list(r, 'aids')) a['kind']}) ...[
        '$kind:',
        for (final a in _list(r, 'aids'))
          if (a['kind'] == kind)
            '  ${a['installed'] == true ? '✓' : ' '} ${'${a['id']}'.padRight(20)}  ${a['title']} (${a['megabytes']} MB, ${a['licence']})',
      ],
    ].join('\n'),
  ),
  Command(
    'define',
    'look_up_lexicon',
    'Looks a word up in the installed dictionaries, by headword or Strong number (G3056, H430).',
    const [
      Param('word', 'Headword or Strong number', required: true),
      Param('dictionary', 'Only this dictionary'),
      Param('language', 'Only dictionaries of this language, such as la or grc'),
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
    'Puts the same biblical passage from all installed editions side by side. Editions that '
        'count a verse differently show the verse with the same text.',
    const [_ref, _counted],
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
    const [_ref, _counted],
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
  switch (a['order']) {
    case 'relevance':
      hits = byRelevance(pack, hits);
    case 'text' || null:
      break;
    case final other:
      throw UserError('Unknown order "$other": use text or relevance');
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
    for (final e in values.entries)
      if (!wordLayers.contains(e.key)) e.key: e.value,
    'meaning': ?(morph == null
        ? null
        : explainMorphology(morph, values['lang'] ?? pack.info.language)),
    for (final how in {for (final w in namedBy(pack, token)) w.how})
      _hows[how] ?? 'also involved ($how)': [
        for (final w in namedBy(pack, token))
          if (w.how == how)
            '${pack.text(w.from, w.to).replaceAll(RegExp(r'[\s,.;·:]+$'), '')} (${pack.refs[pack.passageOf(w.from)]})',
      ].join(', '),
  };
}

const _hows = {
  'refers': 'refers to',
  'subject': 'subject',
  'head': 'depends on',
  'A0': 'who does it',
  'A1': 'to whom or what',
};

Future<Json> _interlinear(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final found = _find(pack, a['ref'] as String), limit = a['limit'] as int;
  Pack? translation;
  if (a['with'] case final String id) {
    translation = await library.open(id);
    if (!linked(pack, translation)) {
      throw UserError(
        'The words of "$id" are not linked to "${pack.info.id}" yet. '
        'Try: folio align ${pack.info.id} $id',
      );
    }
  } else {
    for (final p in library.packs) {
      if (p.references != pack.info.references || p.id == pack.info.id) continue;
      final other = await library.open(p.id);
      if (linkLayerBetween(pack, other) == null) continue;
      translation = other;
      break;
    }
  }
  return {
    ..._sideBySide(pack, found.take(limit), translation),
    if (found.length > limit) 'more': found.length - limit,
  };
}

Json _sideBySide(Pack pack, Iterable<int> passages, Pack? translation) => {
  'source': _source(pack.info),
  'direction': pack.info.rightToLeft ? 'rtl' : 'ltr',
  if (translation != null) 'translation': _source(translation.info),
  'passages': [
    for (final p in passages)
      {
        'ref': pack.refs[p],
        'words': [
          for (final u in interlinear(pack, p, translation))
            {
              'text': u.text(pack),
              'transliteration': ?u.transliteration(pack),
              'lemma': ?u.lemma(pack),
              'gloss': ?u.gloss(pack),
              if (translation != null) ...{
                'translation': u.translationText(translation),
                if (!u.sure) 'doubtful': true,
              },
            },
        ],
        if (translation != null)
          'translation': [
            for (final q in alongside(pack, p, translation)) translation.passageText(q),
          ].join(' '),
      },
  ],
};

/// Columns side by side, broken into lines like running text. Terminals differ
/// in how they turn right-to-left scripts, so those get one word on each line.
String showInterlinear(Json r) {
  final out = <String>[];
  const keys = ['text', 'transliteration', 'gloss', 'translation'];
  for (final p in _list(r, 'passages')) {
    out.add('${p['ref']}');
    final columns = [
      for (final w in _list(p, 'words'))
        [
          for (final k in keys)
            '${w[k] ?? ''}${k == 'translation' && w['doubtful'] == true ? '?' : ''}',
        ],
    ];
    final used = [
      for (var k = 0; k < keys.length; k++)
        if (columns.any((c) => c[k].isNotEmpty)) k,
    ];
    final turned = r['direction'] == 'rtl';
    final widths = [
      for (final c in columns)
        [for (final k in used) _width(c[k])].fold(0, (a, b) => a > b ? a : b),
    ];
    if (turned) {
      for (final c in columns) {
        out.add('  ${[for (final k in used) c[k].isEmpty ? '–' : c[k]].join('  |  ')}');
      }
    } else {
      for (var i = 0; i < columns.length;) {
        var j = i, length = 2;
        while (j < columns.length && (j == i || length + widths[j] + 2 <= 100)) {
          length += widths[j++] + 2;
        }
        for (final k in used) {
          out.add(
            '  ${[for (var c = i; c < j; c++) columns[c][k] + ' ' * (widths[c] - _width(columns[c][k]))].join('  ')}'
                .trimRight(),
          );
        }
        if (j < columns.length) out.add('');
        i = j;
      }
    }
    if (p['translation'] != null) out.add('  = ${p['translation']}');
    out.add('');
  }
  if (r['more'] != null) out.add('… ${r['more']} more');
  out.add(_credit(r));
  if (r['translation'] case final Json t) out.add('[${t['licence']}] ${t['attribution']}');
  return out.join('\n');
}

/// Letters that take up space: marks stand above or below others.
int _width(String s) => s.runes.where((r) => !isMark(r)).length;

Future<Json> _translate(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), target = a['to'] as String;
  final found = _find(pack, a['ref'] as String), limit = a['limit'] as int;
  final machine = (await machinesFor(library, pack.info, target, a['model'] as String?)).first;
  final done = await machine.translate(pack, found.take(limit).toList(), target).toList();
  final save = a['save'] as String?;
  final bytes = machinePack(pack, machine.credit, target, done, id: save);
  final translation = Pack.open(bytes);
  if (save != null) {
    if (library is! WritableLibrary) throw UserError('This library cannot be changed');
    if (library.packs.any((p) => p.id == save)) throw UserError('There is a text "$save" already');
    await library.store(bytes);
  }
  return {
    'machine': true,
    'credit': machine.credit,
    'saved': ?save,
    ..._sideBySide(pack, [for (final p in done) p.passage], translation),
    if (found.length > limit) 'more': found.length - limit,
  };
}

Future<Json> _align(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final source = await library.open(a['text'] as String);
  final translation = await library.open(a['translation'] as String);
  final helpers = await alignmentHelpers(library, source, translation);
  final alignment = TranslationLinks(source, translation, helpers: helpers)..run().forEach((_) {});
  final bytes = alignment.pack;
  await library.store(bytes);
  final stored = Pack.open(bytes), layer = stored.layer(linkLayer(source.info.id))!;
  var linkedWords = 0, doubtful = 0;
  for (var t = 0; t < translation.tokenCount; t++) {
    final value = layer.value(t);
    if (value.isEmpty) continue;
    linkedWords++;
    if (value.split(' ').every((v) => v.endsWith('?'))) doubtful++;
  }
  return {
    'text': source.info.id,
    'translation': stored.info.id,
    'matched_sentences': ?switch (alignment.matchReliable) {
      null => null,
      true => 'reliable',
      false => 'doubtful',
    },
    'words': translation.tokenCount,
    'linked': linkedWords,
    'doubtful': doubtful,
    if (helpers.isNotEmpty)
      'learnt_from': [for (final h in helpers) '${h.source.info.id}, ${h.translation.info.id}'],
  };
}

const _glossary = Param(
  'glossary',
  'Words of the source and how to render them, one on each line: "deus = God". Alternatives '
      'with a slash',
  table: true,
);

const _meaningModel = Param(
  'model',
  'A certain model, as list_reading_aids gives it: "meaning-hebrew" compares Hebrew texts only',
);

Future<(MeaningLibrary, MeaningIndex)> _meaningOf(Library library, Pack pack, Json a) async {
  if (library is! MeaningLibrary) throw UserError('Search by meaning is not available here');
  final model = a['model'] as String?, index = await openMeaning(library, pack, model: model);
  if (index != null) return (library, index);
  final small = meaningModel(model ?? 'meaning');
  throw UserError(
    'This needs a model. Try: folio get ${small.id} (${small.megabytes} MB, ${small.credit})',
  );
}

Future<Json> _prepare(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), minutes = a['minutes'] as int;
  final (models, index) = await _meaningOf(library, pack, a);
  if (!index.complete && !models.installedModels.contains(index.model)) {
    throw UserError('This needs the model again. Try: folio get ${index.model}');
  }
  final clock = Stopwatch()..start();
  await for (final _ in prepareMeaning(models, index)) {
    if (clock.elapsed.inMinutes >= minutes) break;
  }
  return {'text': pack.info.id, 'done': index.done, 'of': index.pieces.length};
}

Future<Json> _meaning(Library library, Json a) async {
  final limit = a['limit'] as int;
  final Meaning what;
  Pack? own;
  final around = <int>{};
  if (a['query'] case final String words when words.trim().isNotEmpty) {
    what = Meaning.words(words);
  } else if ((a['from'], a['ref']) case (final String from, final String ref)) {
    own = await library.open(from);
    around.addAll(_find(own, ref));
    what = Meaning.place(own, own.start(around.first), own.end(around.last));
  } else {
    throw UserError('Give a query, or the example passage with from and ref');
  }
  final texts = <Json>[];
  for (final id in (a['text'] as String).split(',')) {
    final pack = await library.open(id.trim());
    final (models, index) = await _meaningOf(library, pack, a);
    if (index.done == 0) throw UserError('First prepare this text: folio prepare ${pack.info.id}');
    final hits = index.nearest(
      await what.direction(models, index.model),
      limit: limit,
      where: identical(pack, own) ? (p) => !around.contains(p) : null,
    );
    texts.add({
      'source': _source(pack.info),
      if (!index.complete) 'ready': '${index.done * 100 ~/ index.pieces.length} %',
      'hits': [
        for (final h in hits)
          {
            'ref': pack.refs[h.passage],
            'closeness': double.parse(h.score.toStringAsFixed(2)),
            'text': pack.text(h.start, h.end).trim(),
          },
      ],
    });
  }
  return {'texts': texts};
}

Future<Json> _wordStatistics(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), limit = a['limit'] as int;
  final within = a['within'] as String?, against = a['against'] as String?;
  final passages = within == null ? null : _find(pack, within);
  final statistics = WordStatistics(pack);
  List<Json> words(List<WordCount> list, {bool compared = true}) => [
    for (final w in list)
      {
        'word': w.word,
        'count': w.count,
        if (compared) ...{
          'expected': double.parse(w.expected.toStringAsFixed(1)),
          'weight': w.weight.round(),
        },
      },
  ];
  final source = {'source': _source(pack.info)};
  if (a['query'] case final String text) {
    final List<Hit> hits;
    try {
      final query = Query.parse(text)..checkLayers(pack);
      final inside = passages?.toSet();
      hits = [
        for (final h in query.run(pack))
          if (inside?.contains(h.passage) ?? true) h,
      ];
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
    final parts = spread(pack, hits);
    return {
      ...source,
      'matches': hits.fold<int>(0, (n, h) => n + h.spans.length),
      // Every paragraph can be a part of its own; then the list says nothing.
      if (parts.length <= 100)
        'spread': [
          for (final p in parts)
            {
              'part': p.part,
              'matches': p.matches,
              'per_10000': double.parse(p.rate.toStringAsFixed(1)),
            },
        ],
      'near': words(statistics.near(hits, limit: limit)),
    };
  }
  final others = against?.split(',').map((t) => t.trim());
  return {
    ...source,
    'characteristic': passages != null
        ? words(statistics.characteristicOf(passages, limit: limit))
        : others == null
        ? const <Json>[]
        : words(
            WordStatistics.characteristic(pack, [
              for (final id in others) await library.open(id),
            ], limit: limit),
          ),
    'frequent': words(statistics.frequent(passages: passages, limit: limit), compared: false),
  };
}

Future<Json> _lemmas(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  if (pack.layerNames.contains('lemma') && !info.notes.contains(lemmaNote)) {
    throw UserError('${info.id} has dictionary forms already');
  }
  final sources = await lemmaSources(library, info);
  if (sources.isEmpty) {
    final forms = formsFor(info);
    throw UserError(
      'Nothing to learn dictionary forms from. '
      '${forms == null ? 'There is no list for "${info.language}" yet' : 'Try: folio get ${forms.info().id} (${forms.megabytes} MB)'}',
    );
  }
  final bytes = withLemmas(PackBuilder.from(pack).build(), [
    for (final s in sources) PackBuilder.from(await library.open(s)).build(),
  ]);
  await library.store(bytes);
  final lemmas = Pack.open(bytes).layer('lemma')!;
  return {
    'text': info.id,
    'words': pack.tokenCount,
    'known': [
      for (var t = 0; t < pack.tokenCount; t++)
        if (lemmas.value(t).isNotEmpty) t,
    ].length,
    'learnt_from': sources,
  };
}

Future<Json> _analyse(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  final wanted = a['model'] as String?;
  final fitting = [
    for (final m in analysisFor(info))
      if (wanted == null || m.id == wanted) m,
  ];
  if (fitting.isEmpty) {
    throw UserError(
      'There is no such model for the language "${info.language}". Models: '
      '${analysisModels.map((m) => '${m.id} (${m.language})').join(', ')}',
    );
  }
  final models = library is ModelLibrary ? library as ModelLibrary : null;
  final model = fitting.where((m) => models?.installedModels.contains(m.id) ?? false).firstOrNull;
  if (models == null || model == null) {
    throw UserError('Try first: folio get ${fitting.first.id} (${fitting.first.megabytes} MB)');
  }
  if (pack.layerNames.contains('morph') && !isGuessed(info)) {
    throw UserError('People have analysed the words of "${info.id}" already');
  }
  await library.store(await models.analyse(PackBuilder.from(pack).build(), model));
  return {'text': info.id, 'words': pack.tokenCount, 'credit': model.credit};
}

Future<Json> _meanings(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  final entry = meaningsFor(info);
  if (entry == null) {
    throw UserError('Meanings by place exist for the Greek New Testament and the Hebrew Bible');
  }
  final dictionary = entry.info();
  if (!library.packs.any((p) => p.id == dictionary.id)) {
    throw UserError('Try first: folio get ${dictionary.id} (${entry.megabytes} MB)');
  }
  final bytes = withMeanings(
    PackBuilder.from(pack).build(),
    PackBuilder.from(await library.open(dictionary.id)).build(),
  );
  await library.store(bytes);
  final senses = Pack.open(bytes).layer('sense')!;
  return {
    'text': info.id,
    'words': pack.tokenCount,
    'known': [
      for (var t = 0; t < pack.tokenCount; t++)
        if (senses.value(t).isNotEmpty) t,
    ].length,
    'from': dictionary.title,
  };
}

Future<Json> _parallels(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), limit = a['limit'] as int;
  final ref = a['ref'] as String?;
  final passages = ref == null ? null : _find(pack, ref);
  final found = await similarPlaces(
    library,
    pack,
    from: passages == null ? null : pack.start(passages.first),
    to: passages == null ? null : pack.end(passages.last),
    texts: (a['with'] as String?)?.split(',').map((t) => t.trim()).toList(),
  );
  String text(Pack p, int from, int to) => p.text(from, to).replaceAll(RegExp(r'\s+'), ' ').trim();
  return {
    'source': _source(pack.info),
    'places': [
      for (final (pack: other, parallel: p) in found.take(limit))
        {
          'ref': pack.refs[pack.passageOf(p.start)],
          'text': text(pack, p.start, p.end),
          'in': other.info.id,
          'other_ref': other.refs[other.passageOf(p.otherStart)],
          'other_text': text(other, p.otherStart, p.otherEnd),
          'shared': [for (final t in p.shared) pack.layer('text')!.value(t)],
          'score': p.score.round(),
        },
    ],
    if (found.length > limit) 'more': found.length - limit,
  };
}

Future<Json> _aids(Library library, Json a) async {
  final id = a['text'] as String;
  final info =
      library.packs.where((p) => p.id == id).firstOrNull ??
      (throw UserError('The text "$id" is not installed'));
  final pack = await library.open(id), packs = {for (final p in library.packs) p.id};
  // What people have analysed needs no program.
  final done = pack.layerNames.contains('morph') && !isGuessed(info);
  final models = library is ModelLibrary ? library.installedModels : const <String>{};
  final readers = [for (final l in (a['for'] as String).split(',')) l.trim()];
  return {
    'text': id,
    'language': info.language,
    'aids': [
      for (final aid in aidsFor(info, readers: readers))
        if (!done || aid.kind != AidKind.analysis)
          {
            'kind': aid.kind.title,
            'id': aid.id,
            'title': aid.title,
            if (aid.targets.isNotEmpty) 'into': aid.targets,
            'megabytes': aid.megabytes,
            'licence': aid.licence,
            'installed': aid.entry != null ? packs.contains(aid.id) : models.contains(aid.id),
          },
    ],
  };
}

Future<Json> _define(Library library, Json a) async {
  final word = (a['word'] as String).trim();
  final wanted = a['dictionary'] as String?, language = a['language'] as String?;
  final dictionaries = [
    for (final p in library.packs)
      if (p.references == 'lexicon' &&
          (wanted == null || p.id == wanted) &&
          (language == null || servesLanguage(p.language, language)))
        p,
  ];
  if (dictionaries.isEmpty) {
    throw UserError('No such dictionary installed. See: folio aids <text>');
  }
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

/// How the reference in the arguments [a] counts its verses.
String _numbering(Json a) {
  final numbering = a['numbering'] as String;
  try {
    Numbering.named(numbering);
  } on FormatException catch (e) {
    throw UserError('${e.message}: use original, eng, lxx or vul');
  }
  return numbering;
}

/// The passages of [pack] for a biblical reference counted as in [numbering].
List<int> _corresponding(Pack pack, String ref, String? numbering) {
  if (pack.info.numbering == numbering) return pack.resolve(ref);
  final whole = normaliseRef(ref, 'bible');
  if (whole.split('.').length == 3) {
    return {for (final r in _recount(whole, numbering, pack.info)) ...pack.find(r)}.toList();
  }
  return pack.resolve(ref);
}

List<String> _recount(String ref, String? numbering, PackInfo to) => correspondingRefs(
  ref,
  PackInfo(
    id: '',
    title: '',
    language: '',
    licence: Licence.known.first,
    attribution: '',
    source: '',
    references: 'bible',
    numbering: numbering,
  ),
  to,
);

Future<Json> _compare(Library library, Json a) async {
  final numbering = _numbering(a);
  final editions = <Json>[];
  for (final info in library.packs.where((p) => p.references == 'bible')) {
    final pack = await library.open(info.id);
    final found = _corresponding(pack, a['ref'] as String, numbering);
    if (found.isEmpty) continue;
    editions.add({
      ..._source(info),
      'text': [for (final p in found) pack.passageText(p)].join('\n'),
    });
  }
  if (editions.isEmpty) throw UserError('No installed edition has "${a['ref']}"');
  return {'editions': editions};
}

Future<Json> _notes(Library library, Json a) async {
  final numbering = _numbering(a), ref = normaliseRef(a['ref'] as String, 'bible');
  if (verseCode(ref) == null) throw UserError('"${a['ref']}" is not a verse such as "John 1:1"');
  final commentaries = library.packs.where((p) => p.references == 'commentary');
  if (commentaries.isEmpty) throw UserError('No commentary installed');
  final notes = <Json>[];
  for (final info in commentaries) {
    final pack = await library.open(info.id);
    final code = verseCode(_recount(ref, numbering, info).first)!;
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
