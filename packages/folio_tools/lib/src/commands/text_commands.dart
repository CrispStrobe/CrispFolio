part of '../commands.dart';

final List<Command> _textCommands = [
  Command(
    'themes',
    'thematic_dossiers',
    'List comparative reading topics with edition-local editorial candidate references, not claims of influence.',
    const [Param('topic', 'Optional topic id')],
    (library, a) async => {
      'topics': [
        for (final topic in thematicDossiers)
          if (a['topic'] == null || a['topic'] == topic.id)
            {
              ...topic.toJson(),
              'anchors': [
                for (final anchor in topic.anchors)
                  {
                    ...anchor.toJson(),
                    'installed': library.packs.any((p) => p.id == anchor.edition),
                  },
              ],
            },
      ],
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'usage',
    'edition_usage',
    'Screen usage rights and edition-specific provider grant status from metadata, without sending or returning text.',
    const [
      _text,
      Param(
        'provider',
        'Optional provider ID to screen against reviewed edition-specific grants (default: local)',
      ),
    ],
    (library, a) async {
      final textId = a['text'] as String;
      final providerId = (a['provider'] as String? ?? 'local').trim();
      final provider = LocalPassageProvider(list: () => library.packs, open: library.open);
      if (!library.packs.any((p) => p.id == textId)) {
        throw UserError('No such installed edition');
      }
      final report = (await provider.usage(textId)).toJson();
      final now = DateTime.now().toUtc();
      final permission = providerId.isEmpty || providerId == 'local'
          ? ProviderPermissionDecision(
              provider: 'local',
              edition: textId,
              status: ProviderPermissionStatus.active,
              reason: 'Installed local edition requires no remote provider grant.',
              checkedAt: now,
            )
          : ProviderPermissionRegistry().evaluate(providerId, textId, now: now);
      return {...report, 'providerPermission': permission.toJson()};
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'plan',
    'reading_plan',
    'Generate a source-order reading plan from an installed edition, with exact local references.',
    const [_text, Param('days', 'Requested days (1–366)', type: 'integer', fallback: 30)],
    (library, a) async {
      final days = a['days'] as int;
      if (days < 1 || days > 366) throw UserError('Days must be between 1 and 366');
      final pack = await library.open(a['text'] as String);
      return ReadingPlan.forPack(pack, days, sha256.convert(pack.bytes).toString()).toJson();
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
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
    'corpus',
    'browse_corpus',
    'Leads from an author to the works, and from a work to every edition and translation of it, '
        'whatever collection has them: "plato" shows the works with their languages, '
        '"plato republic" the texts of one. Authors and works are found by any of their names. '
        'The user downloads a text with: folio get <id>.',
    const [
      Param(
        'query',
        'An author, a work, or both, such as "plato republic"; without it, all authors',
      ),
      Param('language', 'Only texts in this language, such as grc, la or en'),
      Param('limit', 'Most authors or works to show', type: 'integer', fallback: 60),
    ],
    _corpus,
    showCorpus,
  ),
  Command(
    'editions',
    'find_editions',
    'Lists editions and translations of a work or edition using the corpus grouping. '
        'An exact edition ID also returns its stored alignments. Corpus membership '
        'describes the work; alignment evidence describes corresponding passages.',
    const [
      _text,
      Param('language', 'Only editions in this language, such as la or he'),
      Param('installed', 'Only editions already installed', fallback: 'no'),
      Param('published', 'Include the published alignment catalogue', fallback: 'yes'),
    ],
    _findEditions,
    (r) => [
      showCorpus(r),
      for (final pair in _list(r, 'stored_alignments'))
        'Stored · ${pair['source_edition_id']} ↔ ${pair['target_edition_id']} · '
            '${pair['paragraph_units']} paragraph units, ${pair['sentence_units']} sentence units, '
            '${pair['word_units']} word units',
      for (final pair in _list(r, 'published_alignments'))
        'Published · ${pair['source_edition_id']} ↔ ${pair['target_edition_id']} · '
            '${pair['paragraph_units_aligned']} paragraph groups',
      if (r['published_alignments_unavailable'] == true)
        'Published alignment catalogue unavailable.',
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
      _withMarks,
      _withCaseEndings,
      Param('limit', 'Most passages to show', type: 'integer', fallback: 50),
    ],
    _read,
    (r) => [
      for (final p in _list(r, 'passages')) _showPassage(p, columns: r['view'] == 'columns'),
      if (r['notes_from'] case final String from) 'Notes: $from',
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
        '(lemma:λεγω&morph:V-A*, strong:G3056, gloss:"to kill"), text=λόγος is exact spelling, '
        'iustitia~ also finds medieval and early modern spellings (iusticia), '
        'iustitia~1 or ~2 also words with that many wrong letters, as in scanned texts. '
        'CQP sequences support /regex/ literals ([lemma=/^λογ.*/]), parenthesized alternation '
        'and unbounded NFA quantifiers (([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]), labeled '
        'agreement and CorpusGraph dependency constraints (a:[pos="ADJ"] b:[pos="NOUN"] :: '
        'a.Case == b.Case, dep(v, n, "obj")), and within s|clause|<tag> boundaries. '
        'Long passages are shortened to the words around the first match.',
    const [
      Param(
        'text',
        'Id of the text, several with commas, or "all"; or an author or a work, such as '
            '"varro lingua latina", for all installed texts of it',
        required: true,
      ),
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
    const [
      _text,
      _ref,
      Param('word', 'Only this word, by its form'),
      Param('readings', 'Show stored CAMeL candidates in classical or modern order'),
    ],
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
      _withMarks,
      _withCaseEndings,
      Param('limit', 'Most passages to show', type: 'integer', fallback: 10),
    ],
    _interlinear,
    showInterlinear,
  ),
  Command(
    'renderings',
    'word_renderings',
    'Tells how a translation renders a word throughout a text, and how often: whether logos is '
        'verbum, sermo or ratio. The forms of a word are counted together. It needs a '
        'translation whose words are linked, or the Greek and Latin of the same volume of Migne. '
        'A program made most links, so a rare rendering can be a mistake: read the places.',
    const [
      _text,
      Param('word', 'The word, in any form', required: true),
      Param('with', 'Id of the translation; without it, the first one that is linked'),
      Param('limit', 'Most renderings to show', type: 'integer', fallback: 12),
      Param('places', 'Most places of the word to look at', type: 'integer', fallback: 2000),
    ],
    _renderings,
    (r) => [
      '${r['word']}: ${r['places']} places, ${r['linked']} with a linked word',
      if (r['note'] case final String note) note,
      for (final w in _list(r, 'renderings'))
        '${'${w['count']}'.padLeft(5)}  ${w['text']}  (${(w['refs'] as List).join(', ')})',
      if (r['more'] case final int more) '$more more',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'marks',
    'add_marks',
    'Adds vowel points to Hebrew, vowel signs to Arabic, and accents and breathings to Greek '
        'that is written without them. It learns from the installed texts that have them, by the '
        'words before and after. Four words or more that stand in one of them with the same '
        'letters take their marks from there, and the answer names the place. The letters stay '
        'as they are, and so do marks that are there. If a model for the language is installed, it '
        'marks the words of which the texts give no sure reading; otherwise words that no text '
        'has stay bare. Where '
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
      _withCaseEndings,
      _markModelParam,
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
      _markModelParam,
    ],
    _addMarks,
    (r) =>
        '${r['words']} words of ${r['text']}: ${r['quoted']} have the marks of an edition, for '
        '${r['chosen']} a program chose them (${r['doubtful']} doubtful), ${r['unknown']} were '
        'never seen. Learnt from ${(r['learnt_from'] as List).join(', ')}. '
        '${r['by_model'] == null ? '' : 'A model chose ${r['by_model']}. '}'
        'Try: folio read ${r['text']} <ref> --marks=yes',
    stores: true,
  ),
  Command(
    'choose-reading',
    'choose_reading',
    'Corrects the points or accents that add-marks stored with a text, where the program chose '
        'the wrong one of several readings. Without a reading, lists the words of the passage that '
        'have others, and stores nothing. With one, that reading is shown from then on, and stays '
        'when marks are added again. Choose only what the user asked for or an edition confirms.',
    const [
      _text,
      _ref,
      Param('reading', 'One of the other readings that were listed, with its points or accents'),
      Param(
        'which',
        'Which word it is, if several in the passage can be read so: 1 for the first',
        type: 'integer',
      ),
      Param(
        'everywhere',
        'yes: also at the other doubtful places of the text where the word was read the same way',
        fallback: 'no',
      ),
    ],
    _chooseReading,
    _showChosen,
    stores: true,
  ),
  Command(
    'correct',
    'correct_misreadings',
    'Puts words right that a program misread in a scanned book, such as "dafs" for "daß" or '
        '"spracli" for "sprach". It takes a word for misread if no other text has it and it looks '
        'like one that they have; a word that is only rare or spelled in an old way stays. Learns '
        'which letters are confused from the text itself. The corrected text is stored as a new '
        'one, which says for each changed word what was read. It needs texts of the same time and '
        'spelling, with some 100,000 words, and cannot see a wrong word that also exists.',
    const [
      _text,
      Param(
        'from',
        'Ids of well-proofread texts in the same language and spelling, with commas; without it, '
            'all installed ones that no program read from pictures',
      ),
      Param('id', 'Id of the corrected text; without it, that of the text with -corrected'),
    ],
    _correct,
    (r) => [
      '${r['corrected']} of ${r['words']} words corrected, by the words of '
          '${(r['learnt_from'] as List).join(', ')}. Most often:',
      for (final c in _list(r, 'most_often')) '  ${c['read']} → ${c['printed']}  ${c['times']}×',
      'Stored as ${r['stored']}. Try: folio read ${r['stored']} <ref>',
    ].join('\n'),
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
];
