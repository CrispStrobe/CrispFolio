import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart'
    show
        collections,
        manuscriptBooks,
        manuscriptCredit,
        manuscriptReadings,
        noteOf,
        manuscriptsAddress,
        worksOf,
        worksWith;
import 'package:http/http.dart' as http;

import 'aids.dart';
import 'analysis.dart';
import 'columns.dart';
import 'lemmas.dart';
import 'meanings.dart';
import 'library.dart';
import 'link_models.dart';
import 'machine.dart';
import 'marks.dart';
import 'mcp.dart' show isRequestCancelled, reportProgress;
import 'meaning.dart';
import 'models.dart';
import 'parallels.dart';
import 'translation.dart';
import 'whole_texts.dart';

part 'commands/reading.dart';
part 'commands/words.dart';
part 'commands/meaning.dart';
part 'commands/reference.dart';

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
    'works',
    'find_works',
    'Finds texts to download in the collections: Perseus, First1KGreek, GLAUx, papyri, '
        'inscriptions, church fathers, Syriac, Coptic, Talmud and more, thousands of works. '
        'Without a query, lists the collections. The user downloads a work with: folio get <id>.',
    const [
      Param('query', 'Words of author, title or edition, such as "galen usu"'),
      Param('collection', 'Id of a collection'),
      Param('language', 'Language code, such as grc, la, en, syc or cop'),
      Param('limit', 'Most works to show', type: 'integer', fallback: 30),
    ],
    _works,
    (r) => r['collections'] != null
        ? [
            for (final c in _list(r, 'collections'))
              '${'${c['id']}'.padRight(20)}${c['title']}, ${c['works']} works: ${c['about']}',
          ].join('\n')
        : [
            for (final w in _list(r, 'works'))
              '${w['id']}  ${[?w['author'], w['title']].join(', ')} '
                  '(${[w['language'], ?w['edition'], w['licence'], w['size']].join('; ')})',
            if (r['more'] != null) '… ${r['more']} more',
            if (r['works'] case final List<Object?> w when w.isEmpty) 'Nothing found',
          ].join('\n'),
  ),
  Command(
    'read',
    'read_passage',
    'Shows a passage, or a whole chapter, with notes, variant readings and page numbers. With '
        'another text, such as a translation, each sentence stands with the one that renders it.',
    const [
      _text,
      _ref,
      Param('with', 'Id of a text to show beside it, such as a translation'),
      Param('view', 'columns: side by side; lines: one below the other', fallback: 'columns'),
      Param(
        'marks',
        'yes: also with the vowel points or accents that add-marks stored. A program chose them.',
        fallback: 'no',
      ),
      Param('limit', 'Most passages to show', type: 'integer', fallback: 50),
    ],
    _read,
    (r) => [
      for (final p in _list(r, 'passages')) _showPassage(p, columns: r['view'] == 'columns'),
      if (r['more'] != null) '… ${r['more']} more',
      _credit(r),
      if (r['beside'] case final Json b) '[${b['licence']}] ${b['attribution']}',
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
    'marks',
    'add_marks',
    'Adds vowel points to Hebrew, vowel signs to Arabic, and accents and breathings to Greek '
        'that is written without them. It learns from the installed texts that have them, by the '
        'words before and after. Four words or more that stand in one of them with the same '
        'letters take their marks from there, and the answer names the place. The letters stay '
        'as they are, and so do marks that are there. Words it has never seen stay bare. Where '
        'no edition is named, it can choose the wrong reading: say which words are doubtful.',
    const [
      Param('words', 'The words to mark'),
      Param('text', 'Instead of words: id of an installed text, with ref'),
      Param('ref', 'Place in that text'),
      Param('language', 'hbo, he, ar or grc; without it, by the script'),
      Param('from', 'Ids of the texts to learn from, with commas; without it, all that fit'),
      Param(
        'accents',
        'yes: also the Hebrew accents (cantillation) or signs of recitation of the edition, for '
            'words that take their marks from one',
        fallback: 'no',
      ),
      Param('limit', 'Most passages of the text to mark', type: 'integer', fallback: 20),
    ],
    _marks,
    showMarks,
  ),
  Command(
    'add-marks',
    'store_marks',
    'Adds vowel points, vowel signs or accents to a whole text that is written without them, as '
        'add_marks does for a few words, and stores them beside it: the text itself stays as it '
        'is, and is searched as before. read_passage shows them with marks=yes.',
    const [
      _text,
      Param('from', 'Ids of the texts to learn from, with commas; without it, all that fit'),
    ],
    _addMarks,
    (r) =>
        '${r['words']} words of ${r['text']}: ${r['quoted']} have the marks of an edition, for '
        '${r['chosen']} a program chose them (${r['doubtful']} doubtful), ${r['unknown']} were '
        'never seen. Learnt from ${(r['learnt_from'] as List).join(', ')}. '
        'Try: folio read ${r['text']} <ref> --marks=yes',
    stores: true,
  ),
  Command(
    'syntax',
    'read_syntax',
    'Shows the sentences of a passage as trees: below each word stand the words that depend on '
        'it, with what they are to it, such as subject or object. Only for texts with syntax, '
        'such as those of the treebanks and GLAUx, or analysed ones.',
    const [_text, _ref, Param('limit', 'Most sentences to show', type: 'integer', fallback: 5)],
    _syntax,
    (r) => [
      for (final s in _list(r, 'sentences'))
        [
          '${s['ref']}',
          for (final w in _list(s, 'words'))
            '${'  ' * (w['depth'] as int)}${w['text']}'
                '${w['relation'] == null ? '' : '  (${w['relation']})'}'
                '${w['gloss'] == null ? '' : '  ${w['gloss']}'}',
        ].join('\n'),
      if (r['more'] != null) '${r['more']} more',
      _credit(r),
    ].join('\n\n'),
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
    online: true,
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
      Param(
        'notes',
        'yes: also translate the notes, which are taken to be in the language of the text',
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
        'order must be the same in both. A Bible takes about two minutes. Models make the links '
        'better, but take about a minute for 10000 words.',
    const [
      Param('text', 'Id of the source', required: true),
      Param('translation', 'Id of the translation', required: true),
      Param(
        'model',
        'Id of a model that helps, such as links or links-ugarit, or none. Else the best that is '
            'installed helps with texts of up to 50000 words, counted with the translation',
      ),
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
    'names',
    'list_names',
    'Lists the persons, places and peoples that a text names, the most frequent first, with '
        'places where each stands. Only for texts whose names have been found: the command '
        'analyse does it, for Latin, German, English and French along with everything else, and '
        'for Ancient Greek with the model names-grc. Then name: can be searched '
        'too, such as name:place or "lemma:Ἀθῆναι&name:place". A program found the names, so '
        'some are missing or of the wrong kind.',
    const [
      _text,
      Param('kind', 'Only these: person, place, people or other'),
      Param('within', 'Only in this part of the text'),
      Param('limit', 'Most names to show', type: 'integer', fallback: 50),
    ],
    _names,
    (r) => [
      for (final n in _list(r, 'names'))
        '${'${n['count']}'.padLeft(6)}  ${n['name']}  (${n['kind']})  '
            '${(n['places']! as List).join('; ')}${n['more_places'] == true ? ' …' : ''}',
      if (r['more'] != null) '… and ${r['more']} more names',
      ?r['advice'],
      _credit(r),
    ].join('\n'),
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
        'learnt from ${(r['learnt_from'] as List).join(', ')}'
        '${r['better_with'] == null ? '' : '. More come out right with: folio get ${r['better_with']}'}',
    stores: true,
  ),
  Command(
    'analyse',
    'analyse_words',
    'Finds for every word of a text its class, its form, its dictionary form and what it depends '
        'on in the sentence, with a model that runs on this computer, and stores that with the '
        'text. Then pos:, morph:, lemma: and relation: can be searched, such as pos:verb, '
        'morph:case=abl or relation:nsubj. What people have checked is not replaced. For Latin, '
        'German, English and French it finds the names of persons, places and peoples, too; for '
        'Ancient Greek the model names-grc does that instead. With `from`, '
        'the analysis of another edition of the same work is taken over instead, such as that of '
        'GLAUx for a text of Perseus.',
    const [
      _text,
      Param('model', 'Id of the model; without it, the best one that is installed'),
      Param('from', 'Id of an analysed edition of the same work'),
    ],
    _analyse,
    (r) => r['from'] != null
        ? '${r['same']} of ${r['words']} words of ${r['text']} have the analysis of ${r['from']} now'
        : [
            if (r['only_names'] != true)
              '${r['words']} words of ${r['text']} analysed by a program, not checked.',
            if (r['names'] != null)
              '${r['names']} words of ${r['text']} are names, as a program says; not checked. '
                  'See: folio names ${r['text']}.',
            ?r['note'],
            r['credit'],
          ].join(' '),
    stores: true,
  ),
  Command(
    'meanings',
    'add_meanings',
    'Adds to a Greek New Testament or Hebrew Bible what each word means at its place, and its '
        'semantic domain, from the installed UBS dictionary. Then sense: and domain: can be '
        'searched, such as domain:trust or domain:speak,_talk.',
    const [_text, Param('for', 'Language of the meanings: en, fr, es or pt', fallback: 'en')],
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
    'manuscripts',
    'manuscript_readings',
    'Shows for a verse of the New Testament where the manuscripts differ, and which has what, '
        'from the New Testament Virtual Manuscript Room in Münster. Covers '
        'Matthew, Mark, Acts and Revelation so far. Needs the internet.',
    const [
      Param('ref', 'One verse, such as "Mk 1,1" or "ACT.4.5"', required: true),
      Param('witnesses', 'Most witnesses to name for a reading', type: 'integer', fallback: 20),
    ],
    _manuscripts,
    (r) => [
      for (final p in _list(r, 'places')) ...[
        '${p['after'] == null ? 'At the beginning' : 'After ${p['after']}'}:',
        for (final e in _list(p, 'readings'))
          '  ${e['label']}  ${switch (e['kind']) {
            'missing' => '(not preserved)',
            'unclear' => '(unclear: ${e['text']})',
            _ when e['text'] == '' => '(left out)',
            'spelling' => '${e['text']} (spelling)',
            'slip' => '${e['text']} (slip)',
            _ => e['text'],
          }}\n      ${(e['witnesses'] as List).join(' ').replaceFirst('..', 'all others,')}${e['more'] == null ? '' : ' … and ${e['more']} more'}',
      ],
      if (_list(r, 'places').isEmpty) 'Nothing there. Covered so far: ${r['covered']}',
      '[${r['source']}]',
    ].join('\n'),
    online: true,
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

/// What a remark says. `shown` only tells that the text itself reads so.
String _remark(Map<Object?, Object?> data) => [
  for (final MapEntry(:key, :value) in data.entries)
    if (key != noteOf) key == 'shown' ? 'in the text' : value,
].join(' · ');
