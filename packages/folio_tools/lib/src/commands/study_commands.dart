part of '../commands.dart';

final _defineCommand = Command(
  'define',
  'look_up_lexicon',
  'Looks up a headword, wildcard pattern (e.g. cre*, ܡܠܟ*), word form, Latin inflection or Strong number (G3056, H430) in installed dictionaries, distinguishing senses and homographs.',
  const [
    Param('word', 'Headword, wildcard pattern (*), or Strong number', required: true),
    Param('fallbacks', 'Other headwords, one per line, tried in order in each dictionary'),
    Param('dictionary', 'Only this dictionary'),
    Param('language', 'Only dictionaries of this language, such as la, grc, syc, fa, ar'),
    Param('field', 'Lookup field: auto, headword, form or strong', fallback: 'auto'),
    Param('places', 'Also list the places that the articles cite: yes or no', fallback: 'no'),
  ],
  _define,
  (r) => [
    for (final e in _list(r, 'entries'))
      () {
        final lexical = e['lexical'];
        final senses = lexical is Map
            ? (lexical['senses'] as List<Object?>? ?? const <Object?>[])
            : const <Object?>[];
        final structured =
            lexical is Map &&
            senses.length > 1 &&
            const {'explicit', 'teiSense', 'wordnet', 'numbered'}.contains(lexical['structure']);
        final headline =
            '${e['possibleMatch'] == true ? 'Possible match: ' : ''}${e['headword']}${e['articleLabel'] != null && e['articleLabel'] != e['headword'] ? ' [${e['articleLabel']}]' : ''} (${e['dictionary']}, ${e['ref']})${e['reviewStatus'] == null ? '' : ' [${e['reviewStatus']}]'}${e['gloss'] == null ? '' : ': ${e['gloss']}'}';
        final notes = lexical is Map
            ? ((lexical['notes'] as List<Object?>?) ?? const <Object?>[])
            : const <Object?>[];
        final forms = lexical is Map
            ? ((lexical['forms'] as List<Object?>?) ?? const <Object?>[])
            : const <Object?>[];
        final body = structured
            ? [
                for (final raw in senses)
                  if (raw is Map)
                    () {
                      final def = '${raw['definition'] ?? ''}';
                      final order = raw['order'];
                      final needsNum =
                          lexical['structure'] != 'numbered' && !hasLeadingSenseMarker(def);
                      final synsetPos = latinSynsetPos(def);
                      final labels = (raw['labels'] as List<Object?>? ?? const <Object?>[])
                          .map((l) => '$l'.trim())
                          .where(
                            (l) =>
                                l.isNotEmpty &&
                                l.toLowerCase() != 'needs_review' &&
                                (synsetPos == null || !matchesLexiconPos(l, synsetPos)) &&
                                l.toLowerCase() != 'sense $order' &&
                                l != '$order',
                          )
                          .toList();
                      final labelSuffix = labels.isEmpty ? '' : ' [${labels.join(', ')}]';
                      final examples =
                          raw['examples'] is List && (raw['examples'] as List).isNotEmpty
                          ? '\n   Examples: ${(raw['examples'] as List).join('; ')}'
                          : '';
                      return '${needsNum ? "$order. " : ''}$def$labelSuffix$examples';
                    }(),
                for (final note in notes) 'Note: $note',
              ].join('\n')
            : '${e['text']}';
        final formsLine = forms.isEmpty
            ? ''
            : 'Forms: ${[for (final f in forms.take(8))
                if (f is Map && f['form'] != null) f['form']].join(', ')}${forms.length > 8 ? ' (+${forms.length - 8})' : ''}\n';
        final match = e['matchedForm'] == null ? '' : 'matched form: ${e['matchedForm']}\n';
        return '$headline\n$match$body\n${_showWordnetLinks(e)}$formsLine'
            '${e['places'] is List && (e['places'] as List).isNotEmpty ? 'Places: ${_cited(e)}\n' : ''}'
            '[${e['licence']}] ${e['attribution']}\n';
      }(),
    if (_list(r, 'entries').isEmpty) 'Not found',
  ].join('\n').trimRight(),
);

final _lexiconSearchCommand = Command(
  'lexicon-search',
  'search_lexicon_lemmas',
  'Searches headwords and lemmata across installed lexica (exact, script-folded, prefix, substring, or * wildcard) with POS filter and distinct senses.',
  const [
    Param('query', 'Lemma query or wildcard pattern (e.g. cre*, ܡܠܟ*, جام*)', required: true),
    Param('dictionary', 'Only this dictionary'),
    Param('language', 'Only dictionaries of this language (e.g. la, grc, syc, fa, ar)'),
    Param('pos', 'Optional part-of-speech filter (e.g. verb, noun, adj)'),
    Param('offset', 'Skip this many hits', type: 'integer', fallback: 0),
    Param('limit', 'Maximum hits (1..500)', type: 'integer', fallback: 50),
  ],
  _lexiconSearch,
  (r) => [
    for (final h in _list(r, 'hits'))
      '${h['headword']}${h['articleLabel'] != null && h['articleLabel'] != h['headword'] ? ' [${h['articleLabel']}]' : ''} (${h['dictionary']}${h['pos'] == null ? '' : ', ${h['pos']}'}, ${h['senseCount']} senses)${h['reviewStatus'] == null ? '' : ' [${h['reviewStatus']}]'}${h['gloss'] == null ? '' : ': ${h['gloss']}'}',
    if (_list(r, 'hits').isEmpty) 'No matching lemmata',
  ].join('\n'),
);

final _lexiconSensesCommand = Command(
  'lexicon-senses',
  'search_lexicon_senses',
  'Searches individual senses and glosses inside installed lexica (reverse meaning lookup) with optional POS filter.',
  const [
    Param('query', 'Meaning, gloss, or domain word to search in senses', required: true),
    Param('dictionary', 'Only this dictionary'),
    Param('language', 'Only dictionaries of this language (e.g. la, grc, syc, fa, ar)'),
    Param('pos', 'Optional part-of-speech filter (e.g. verb, noun, adj)'),
    Param('offset', 'Skip this many hits', type: 'integer', fallback: 0),
    Param('limit', 'Maximum hits (1..500)', type: 'integer', fallback: 50),
  ],
  _lexiconSenses,
  (r) => [
    for (final h in _list(r, 'hits'))
      () {
        final s = (h['sense'] as Map).cast<String, Object?>();
        final text = (s['gloss'] as String? ?? '').isNotEmpty ? s['gloss'] : s['definition'];
        final label = h['articleLabel'] != null && h['articleLabel'] != h['headword']
            ? ' [${h['articleLabel']}]'
            : '';
        final review = h['reviewStatus'] == null ? '' : ' [${h['reviewStatus']}]';
        return '${h['headword']}$label (${h['dictionary']}, sense ${s['id']}${h['pos'] == null ? '' : ', ${h['pos']}'})$review: $text';
      }(),
    if (_list(r, 'hits').isEmpty) 'No matching senses',
  ].join('\n'),
);

final _notesCommand = Command(
  'notes',
  'read_commentary',
  'Shows the study notes that cover a biblical verse, or what the commentaries say on a line of '
      'the Talmud.',
  const [
    _ref,
    Param('text', 'Id of the text, if it is not the Bible, such as sefaria.bavli.berakhot'),
    _counted,
    Param('sources', 'Comma-separated commentary IDs to open'),
  ],
  _notes,
  (r) => [
    for (final n in _list(r, 'notes'))
      '${n['ref']}  ${n['title']}\n${n['text']}\n[${n['licence']}] ${n['attribution']}\n',
    if (_list(r, 'notes').isEmpty) 'No notes',
  ].join('\n').trimRight(),
);

final _quoteCommand = Command(
  'quote',
  'check_quotation',
  'Finds where a quotation comes from and lists every word that differs from the text. '
      'Use it to check quotations before relying on them.',
  const [Param('quote', 'The quotation', required: true), Param('text', 'Only look in this text')],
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
);

final _manuscriptsCommand = Command(
  'manuscripts',
  'manuscript_readings',
  'Shows for a verse of the New Testament where the manuscripts differ, and which has what, '
      'or with witness the transcription of a single manuscript, from the New Testament Virtual '
      'Manuscript Room in Münster. Apparatus covers Matthew, Mark, Acts and Revelation so far. '
      'Needs the internet.',
  const [
    Param(
      'ref',
      'One verse (or chapter/book with witness), such as "Mk 1,1" or "ACT.4.5"',
      required: true,
    ),
    Param('witness', 'Single Gregory-Aland manuscript, such as "01", "03" or "P66"'),
    Param('witnesses', 'Most witnesses to name for a reading', type: 'integer', fallback: 20),
    Param(
      'whole',
      'yes: also every text of the whole verse that results, and which manuscripts have it',
      fallback: 'no',
    ),
  ],
  _manuscripts,
  (r) => r['witness'] != null
      ? [
          for (final v in _list(r, 'verses')) ...[
            '${v['ref']}  ${v['text']}',
            for (final c in _list(v, 'corrections'))
              '  ${c['orig'] == '' ? '(om.)' : c['orig']} → ${c['corr'] == '' ? '(om.)' : c['corr']}${c['hand'] == null ? '' : ' (${c['hand']})'}',
          ],
          if (_list(r, 'verses').isEmpty) 'No transcription for ${r['witness']} at ${r['ref']}',
          '[${r['source']}]',
        ].join('\n')
      : [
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
          ..._versionLines(_list(r, 'versions')),
          '[${r['source']}]',
        ].join('\n'),
  online: true,
);

final _woerterbuchCommand = Command(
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
);

final List<Command> _studyCommands = [
  _kwicCommand,
  _aggregateCommand,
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
            'installed helps with texts of up to 50000 words, counted with the translation, '
            'or 200000 with the native library',
      ),
      Param(
        'semantic',
        'If the texts are divided differently: id of a model that tells which sentences mean the '
            'same, such as meaning, or none. Else the best that is installed helps with texts of '
            'the same lengths. It finds what is missing in one of them',
      ),
      Param(
        'morphology',
        'Use latin-german for experimental offline Latin–German alignment without models. '
            'The default uses folded forms and supplied source lemmas.',
      ),
      Param(
        'anchors',
        'If the texts are divided differently: known places, first that of the source, such as '
            '227a=12,230b=15, or auto to try numbers of passages printed in the translation, or '
            'none. Else such numbers are tried if no model tells what the sentences mean',
      ),
    ],
    _align,
    (r) =>
        '${r['linked']} of ${r['words']} words of ${r['translation']} linked to ${r['text']}, '
        '${r['doubtful']} of them in doubt'
        '${r['words_left_out'] == null ? '' : '\n${r['words_left_out']} words belong to something else, such as a preface or another work, and were left out.'}'
        '${(r['source_found'] as int? ?? 100) >= 90 ? '' : '\nA translation was found for only ${r['source_found']} % of ${r['text']}.'}'
        '${r['matched_sentences'] != 'doubtful' ? '' : '\nThe two texts do not fit each other well: many passages may be in the wrong place${r['doubtful_places'] == null ? '' : ', above all in ${(r['doubtful_places'] as List).join(', ')}'}.'}',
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
        'model, not evidence. One to three words also find passages by those that have them in an '
        'installed translation. The texts must have been prepared.',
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
        'chance or common usage: judge each place in its context. Matches give the key, '
        'lemma or form, and zero-based token positions in each text.',
    const [
      _text,
      Param('ref', 'Only this passage or chapter; without it, the whole text'),
      Param('with', 'Ids of the texts to compare with, with commas'),
      Param(
        'mode',
        'auto uses lemmas where available, exact compares printed tokens, spelling normalises '
            'variants, lemma requires both texts to be tagged and skips untagged words',
        fallback: 'auto',
      ),
      Param('limit', 'Most places to show', type: 'integer', fallback: 20),
    ],
    _parallels,
    (r) => [
      for (final p in _list(r, 'places')) _showParallel(p),
      if (_list(r, 'places').isEmpty) 'Nothing found',
      if (r['more'] case final n?) '… and $n more',
      ..._parallelCredits(r),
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
  _defineCommand,
  _lexiconSearchCommand,
  _lexiconSensesCommand,
  Command(
    'compact-define',
    'look_up_compact_lexicon',
    'Queries an installed, independently verified compact lexical source without network. '
        'Root results are derivational families, not equivalent senses. Definitions may be unreviewed.',
    const [
      Param('word', 'Written form, lemma, or root', required: true),
      Param('dictionary', 'Reviewed compact dictionary ID', required: true),
      Param('field', 'form, lemma or root', fallback: 'lemma'),
      Param('exact', 'Exact spelling only: yes or no', fallback: 'no'),
      Param('offset', 'Skip this many matches', type: 'integer', fallback: 0),
      Param('limit', 'Maximum matches (1..1000)', type: 'integer', fallback: 50),
    ],
    _compactDefine,
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'variants',
    'find_variant_readings',
    'Lists readings in a critical apparatus, including alternative words outside the base concordance. TAGNT sigla denote editions. Counts are of readings, not manuscripts.',
    const [
      _text,
      Param('within', 'Passage or range in this edition'),
      Param('witness', 'Exact support siglum, e.g. TR or Treg'),
      Param('kind', 'base, additional, meaning, spelling or alternative'),
      Param('strong', 'Strong number supplied for the reading, e.g. G5207'),
      Param('morph', 'Exact morphological code supplied for the reading'),
      Param('offset', 'Skip this many matches', type: 'integer', fallback: 0),
      Param('limit', 'Maximum readings to return', type: 'integer', fallback: 50),
    ],
    _variants,
    (r) => [
      for (final hit in _list(r, 'readings')) ...[
        '${hit['ref']}  ${hit['kind']}  ${_remark(hit['data'] as Json)}',
        if (hit['base'] case final Json base) '  Base  ${_remark(base)}',
      ],
      if (r['source'] case final Json source) ...[
        if (source['url'] case final String url when url.isNotEmpty) url,
        if (source['revision'] case final String revision) revision,
      ],
      'Readings: ${r['total']}',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'states',
    'read_text_state',
    'Lists the states of a text that an edition or a transcription tells of: manuscripts, their '
        'correctors, stages of a draft, and scholars who propose readings. With state and ref, '
        'gives the text as that one has it; with ref alone, every text of the passage and who has it. What the edition does not say is marked: ⟨?word⟩ is '
        'the word of the edition where states differ and nothing is said about this one, and '
        '⟨…⟩ a gap.',
    const [
      _text,
      Param('state', 'One of the listed names or signs, e.g. M, 01C1 or last'),
      Param('ref', 'Passage or range; without one, the states are listed'),
      Param('limit', 'Maximum passages to return', type: 'integer', fallback: 50),
    ],
    _states,
    (r) => [
      for (final s in _list(r, 'states'))
        '${s['sign']}  ${s['kind']}  ${s['places']} places'
            '${s['base'] == null ? '' : ', changes ${s['base']}'}'
            '${s['name'] == null ? '' : '  ${s['name']}'}',
      for (final p in _list(r, 'passages')) ...[
        '${p['ref']}  ${p['marked'] ?? p['edition']}',
        ..._versionLines(_list(p, 'versions')),
        for (final d in _list(p, 'differences'))
          '  ${(d['here'] as String).isEmpty ? '–' : d['here']}  ]  '
              '${(d['edition'] as String).isEmpty ? '–' : d['edition']}  (${d['basis']})',
      ],
      if (r['more_passages'] != null) '… ${r['more_passages']} more passages',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'arose',
    'set_reading_descent',
    'Writes down which reading of a place arose from which, in your judgement. It counts instead of what the '
        'edition says about this place, which stays in the text, and family follows it. With open=yes, '
        'nobody knows from which this one arose; with remove=yes, what the edition says about the place counts again.',
    const [
      _text,
      Param('ref', 'Passage of the place', required: true),
      Param('reading', 'The younger reading; empty if the words are left out', required: true),
      Param('from', 'The older reading from which it arose; empty if it is an omission'),
      Param(
        'words',
        'What the edition has there, if several places of the passage have these readings',
      ),
      Param('open', 'yes: it is unknown from which reading it arose', fallback: 'no'),
      Param('remove', 'yes: take back what you said about this place', fallback: 'no'),
    ],
    _arose,
    (r) => [
      '${r['ref']}  ${r['edition']}',
      for (final o in _list(r, 'order'))
        '  ${(o['from'] as String).isEmpty ? '–' : o['from']} → ${(o['reading'] as String).isEmpty ? '–' : o['reading']}',
      if (_list(r, 'order').isEmpty) '  The order of these readings is open.',
    ].join('\n'),
    stores: true,
  ),
  Command(
    'family',
    'witness_family',
    'How the witnesses of a text are related, after the Coherence-Based Genealogical Method: which older '
        'texts explain each of them, though scribes mixed their copies. "Older" is said of the texts, not of '
        'the manuscripts. With witness, how that one is related to all others; with ref, the readings of a '
        'passage and which witnesses do not have them from their nearest ancestors: if there are many, '
        'the same change was made several times. Needs an edition that says which reading arose from which, '
        'or original=yes.',
    const [
      _text,
      Param('witness', 'One of the names or signs that states lists; "text" is the edition itself'),
      Param('ref', 'Passage whose readings are followed through the family'),
      Param('within', 'Count only this part of the text, such as one book'),
      Param(
        'original',
        'yes: where the edition says nothing, all readings arose from the one in its text',
        fallback: 'no',
      ),
      Param('hands', 'yes: compare correctors too', fallback: 'no'),
      Param(
        'least',
        'Leave out witnesses that have words at fewer than so many percent of the places',
        type: 'integer',
        fallback: 33,
      ),
      Param('limit', 'Maximum number of relatives of a witness', type: 'integer', fallback: 20),
    ],
    _family,
    (r) => [
      '${r['places']} places. ${switch (r['order']) {
        'stated' => 'It is said for ${r['stated_places']} which readings arose from which.',
        'supposed' => 'All readings are supposed to have arisen from the text of the edition.',
        _ => 'The order of the readings is unknown.',
      }}',
      for (final b in _list(r, 'tree'))
        '${'  ' * (b['depth'] as int)}${b['witness']}'
            '${(b['from'] as List).isEmpty ? '' : '  ${b['changes']} changes'}'
            '${(b['from'] as List).length < 2 ? '' : ', also from ${(b['from'] as List).skip(1).join(', ')}'}',
      for (final k in _list(r, 'nearest')) '${k['witness']}  ${k['agreement']} %  ${k['to']}',
      if (r['witness'] != null) ...[
        if (r['from'] case final List<Object?> from)
          from.isEmpty
              ? '${r['witness']}: no other text is older'
              : '${r['witness']} from ${from.join(', ')} with ${r['changes']} changes',
        for (final k in _list(r, 'kin'))
          '  ${k['witness']}  ${k['agreement']} %  ${k['agreeing']} of ${k['shared']}'
              '${r['order'] == 'unknown' ? '' : '  older at ${k['older']}, younger at ${k['younger']}'}',
        if (r['more'] != null) '  … ${r['more']} more',
      ],
      for (final o in _list(r, 'readings')) ...[
        '${o['ref']}  ${(o['text'] as String).isEmpty ? '–' : o['text']}',
        '      ${(o['witnesses'] as List).join(' ')}',
        if ((o['first'] as List).isNotEmpty)
          '      not from an ancestor: ${(o['first'] as List).join(' ')}',
      ],
      if (_list(r, 'tree').isNotEmpty || _list(r, 'nearest').isNotEmpty)
        if ((r['left_out'] as List).isNotEmpty) 'Too short: ${(r['left_out'] as List).join(' ')}',
      if (r['note'] != null) 'Note: ${r['note']}',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'compare',
    'compare_editions',
    'Puts the same biblical passage from all installed editions side by side. Editions that '
        'count a verse differently show the verse with the same text.',
    const [_ref, _counted],
    _compare,
    (r) => [
      for (final e in _list(r, 'editions')) ...[
        '${e['id']}  ${e['text']}',
        for (final row in _list(e, 'apparatus'))
          '  ${row['ref']}  ${row['kind']}  ${(row['data'] as Json).entries.where((d) => !placementKeys.contains(d.key)).map((d) => '${d.key}=${d.value}').join(' · ')}',
      ],
      if (r['note'] != null) 'Note: ${r['note']}',
    ].join('\n'),
  ),
  Command(
    'attested',
    'find_articles_citing',
    'Shows which dictionary articles cite a passage, with what they say there. The complete '
        'Liddell-Scott-Jones and Lewis and Short cite most lines of the classics.',
    const [
      _text,
      _ref,
      Param('dictionary', 'Only this dictionary'),
      Param('limit', 'Most articles to show', type: 'integer', fallback: 50),
    ],
    _attested,
    (r) => [
      for (final a in _list(r, 'articles')) ...[
        '${a['ref']}  ${a['headword']}  [${a['dictionary']}]',
        '  ${a['said']}',
      ],
      if (_list(r, 'articles').isEmpty) 'No article cites this passage',
      if ((r['total'] as int) > _list(r, 'articles').length) 'Articles in all: ${r['total']}',
      for (final a in {for (final a in _list(r, 'articles')) '${a['attribution']}'}) a,
    ].join('\n'),
  ),
  Command(
    'crossrefs',
    'find_cross_references',
    'Lists other places of the Bible that belong to a verse, the best first, by the votes of '
        'readers. Needs the pack cross-references.',
    const [
      _text,
      _ref,
      Param('votes', 'Only places with at least so many votes', type: 'integer', fallback: 1),
      Param('limit', 'Most places to show', type: 'integer', fallback: 20),
    ],
    _crossReferences,
    (r) => [
      for (final p in _list(r, 'places')) ...[
        '${p['from']}  ${displayRef('${p['ref']}', 'bible')}  (${p['votes']})',
        if (p['text'] != '') '  ${p['text']}',
      ],
      if (_list(r, 'places').isEmpty) 'No cross-references',
      if ((r['total'] as int) > _list(r, 'places').length) 'Places in all: ${r['total']}',
      for (final a in {for (final p in _list(r, 'places')) '${p['attribution']}'}) a,
    ].join('\n'),
  ),
  _notesCommand,
  _quoteCommand,
  Command(
    'citations',
    'find_citations',
    'Finds explicit biblical, scholastic and classical citations inside a text and incoming '
        'backlinks ("cited by") from other installed texts. Only resolves links whose target work '
        'and passage exist in the library.',
    const [
      _text,
      Param('ref', 'Only this passage or chapter; without it, the whole text'),
      Param('direction', 'both, out (citations in this text), or in (cited by)', fallback: 'both'),
      Param('with', 'Ids of texts to resolve against, with commas; without it, all installed'),
      Param('limit', 'Most links to show per direction', type: 'integer', fallback: 50),
    ],
    _citations,
    (r) => [
      if (_list(r, 'outgoing').isNotEmpty) ...[
        'Cites (${r['outgoing_total']}):',
        for (final c in _list(r, 'outgoing'))
          '  ${c['from_ref']}  "${c['display']}" → ${c['to']} ${c['to_ref']} (${c['kind']})',
      ],
      if (_list(r, 'incoming').isNotEmpty) ...[
        'Cited by (${r['incoming_total']}):',
        for (final c in _list(r, 'incoming'))
          '  ${c['from']} ${c['from_ref']}  "${c['display']}" → ${c['to_ref']}',
      ],
      if (_list(r, 'outgoing').isEmpty && _list(r, 'incoming').isEmpty)
        'No verified citations found',
      if ((r['unresolved'] as int? ?? 0) > 0)
        '${r['unresolved']} citation(s) point to works or passages not installed in the library.',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'screen',
    'screen_text',
    'Runs mechanical orthography and transcription QA checks on a text (or its edition layer): '
        'unexpanded abbreviation marks, long s (ſ), typographic ligatures, mixed scripts inside a '
        'word, unjoined line/page-break hyphens, vocalic V in all-caps Latin words, and intra-text '
        'spelling variants for house-map review.',
    const [
      _text,
      Param('layer', 'Layer to check: text or edition', fallback: 'text'),
      Param(
        'kind',
        'Only these kinds, with commas: abbrev_mark, long_s, ligature, stray_script, '
            'hyphen_seam, capital_v',
      ),
      Param('allow', 'Allowed words or proper names, one per line', table: true),
      Param(
        'variants',
        'List intra-text spelling variants occurring at least this many times (0 to skip)',
        type: 'integer',
        fallback: 2,
      ),
      Param('limit', 'Most findings and variant groups to show', type: 'integer', fallback: 50),
    ],
    _screen,
    (r) => [
      '${r['total_findings']} finding(s) in ${r['layer']} (${r['words']} words)',
      for (final f in _list(r, 'findings'))
        '  ${f['ref']}  ${f['word']}  [${f['kind']}]  ${f['detail']}',
      if (r['more_findings'] case final n?) '… and $n more findings',
      if (_list(r, 'variants').isNotEmpty) ...[
        '',
        'Spelling variants (${r['variants_total']}):',
        for (final v in _list(r, 'variants'))
          '  ${[for (final f in (v['forms'] as List).cast<Json>()) '${f['form']} (${f['count']})'].join(' / ')}',
        if (r['more_variants'] case final n?) '… and $n more variant groups',
      ],
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'expand',
    'expand_diplomatic',
    'Deterministically derives a separate provenance-tagged "edition" layer from a diplomatic '
        'text, leaving the diplomatic text layer untouched. Applies optional long-s and ligature '
        'normalisation, an abbreviation table (pattern, expansion, kind, note), vocalic V in '
        'all-caps Latin words, and a reviewed house spelling map (form, edition, reason) with '
        'KEEP rows and a proper-name allowlist. Or, with `from`, writes out the abbreviations of an '
        'old Latin print (cōtractū, contractum) by what other Latin texts have between the same words.',
    const [
      _text,
      Param(
        'from',
        'Latin texts that tell what abbreviations stand for, separated by commas, or all',
      ),
      Param(
        'abbreviations',
        'TSV abbreviation table: pattern, expansion, kind (literal|token|regex), note',
        table: true,
      ),
      Param('spelling', 'TSV house spelling map: form, edition (or KEEP), reason', table: true),
      Param('allow', 'Protected proper names, one per line or comma-separated', table: true),
      Param('long_s', 'Normalise long s (ſ → s): yes or no', fallback: 'yes'),
      Param('ligatures', 'Expand typographic ligatures (æ, œ, ﬁ, ﬂ): yes or no', fallback: 'yes'),
      Param('capital_v', 'Normalise vocalic V in all-caps Latin words: yes or no', fallback: 'no'),
      Param('limit', 'Most sample changes to show', type: 'integer', fallback: 50),
    ],
    _expand,
    (r) => [
      '${r['changed']} of ${r['words']} words of ${r['text']} expanded into layer "${r['layer']}" '
          '(diplomatic text unchanged)',
      for (final c in _list(r, 'changes'))
        '  ${c['ref']}  ${c['before']} → ${c['after']}  (${c['reason']})',
      if (r['more'] case final n?) '… and $n more changes',
      _credit(r),
    ].join('\n'),
    stores: true,
  ),
  Command(
    'collate',
    'collate_witnesses',
    'Anchor-based two-witness word collation comparing any two transcriptions or editions of a '
        'work. Flags omissions, insertions, substantive substitutions, historical spelling '
        'variants, and opening quotation-mark or editorial bracket ([ ] vs ( )) mismatches.',
    const [
      _text,
      Param('witness', 'Id of the second witness or edition to compare against', required: true),
      Param('ref', 'Only this passage or chapter in both texts; without it, the whole texts'),
      Param('witness_ref', 'Reference of the corresponding passage in the second witness'),
      Param('layer', 'Layer to collate: text or edition', fallback: 'text'),
      Param('witness_layer', 'Layer of the witness if different from layer'),
      Param('spelling', 'Include spelling-only differences: yes or no', fallback: 'yes'),
      Param(
        'punctuation',
        'Flag opening-quote and square-bracket mismatches: yes or no',
        fallback: 'yes',
      ),
      Param('limit', 'Most discrepancies to show', type: 'integer', fallback: 50),
    ],
    _collate,
    (r) => [
      '${r['matched_words']} of ${r['base_words']} base words matched '
          '(${((r['agreement'] as num) * 100).toStringAsFixed(1)}% agreement, '
          '${r['total_flags']} flag(s))',
      for (final f in _list(r, 'flags'))
        '  [${f['kind']}] ${f['base_ref']}  '
            '${(f['base'] as String).isEmpty ? '(om.)' : f['base']} → '
            '${(f['witness'] as String).isEmpty ? '(om.)' : f['witness']}'
            '${f['detail'] == null ? '' : '  (${f['detail']})'}',
      if (r['more'] case final n?) '… and $n more flags',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'witness',
    'add_witness',
    'Makes a transcript that is installed as a text of its own a witness of an edition: compares them '
        'word by word, and writes into the edition where the transcript differs. Several transcripts '
        'one after the other make a critical apparatus, which export --format=tei writes out. What the '
        'edition says itself stays as it is. Passages before the first and after the last word of the '
        'transcript count as lost.',
    const [
      _text,
      Param('sign', 'Sign of the witness, without spaces, such as M or P66', required: true),
      Param('transcript', 'Id of the text that is the transcript'),
      Param('name', 'What the witness is; without it, the title of the transcript'),
      Param('spelling', 'Also differences that are only spelling: yes or no', fallback: 'yes'),
      Param('remove', 'yes: take out what was added about this witness', fallback: 'no'),
    ],
    _witness,
    (r) => r['removed'] == true
        ? 'Nothing is added about ${r['sign']} any more in ${r['stored']}'
        : [
            '${r['sign']} differs at ${r['readings']} places, ${r['spelling']} of them only in spelling. '
                'It leaves something out at ${r['left_out']}, and has ${r['gaps']} gaps.',
            'Try: folio states ${r['stored']} --ref=…, or folio export ${r['stored']} --format=tei',
          ].join('\n'),
    stores: true,
  ),
  Command(
    'reading',
    'set_reading',
    'Writes into an edition what witnesses have at one place: other words, more words, nothing, or a '
        'gap. A witness has one reading at a place, so a new one replaces what was added before. What '
        'the edition says itself stays, but the added reading counts.',
    const [
      _text,
      Param('ref', 'The passage', required: true),
      Param('witnesses', 'Signs of the witnesses, with spaces between them', required: true),
      Param('words', 'Words of the edition for which the reading stands'),
      Param('after', 'Instead: words of the edition after which it stands'),
      Param('before', 'Instead: words of the edition before which it stands'),
      Param('nth', 'Which of them, if the passage has these words more than once', type: 'integer'),
      Param('reading', 'What the witnesses have; empty if they leave the words out'),
      Param('lost', 'yes: the words are lost or illegible in them', fallback: 'no'),
      Param('kind', 'Kind of the reading, such as spelling or conjecture'),
      Param('note', 'Remark, such as the folio'),
      Param('by', 'Who says so'),
      Param('remove', 'yes: take the added reading out again', fallback: 'no'),
    ],
    _reading,
    (r) => [
      '${r['ref']}  ${r['edition']}',
      ..._versionLines(_list(r, 'versions')),
      'Stored in ${r['stored']}',
    ].join('\n'),
    stores: true,
  ),
  _manuscriptsCommand,
  _woerterbuchCommand,
  Command(
    'phrases',
    'find_phrases',
    'Finds recurrent phrases of 2 to 5 words in one text or across a comma-separated corpus of '
        'texts, ranked by distinctiveness above chance, or by log-likelihood against another text.',
    const [
      Param('text', 'Id(s) of the text(s), comma-separated for a corpus', required: true),
      Param('against', 'Id of another text to compare against (single text only)'),
      Param('length', 'Exact phrase length in words (2 to 5)', type: 'integer'),
      Param('min_count', 'Minimum number of occurrences', type: 'integer', fallback: 2),
      Param('find', 'Only phrases containing these words'),
      Param('sort', 'Order: score, frequency, length, or alphabet', fallback: 'score'),
      Param('limit', 'Most phrases to show', type: 'integer', fallback: 50),
    ],
    _phrases,
    (r) => [
      for (final p in _list(r, 'phrases'))
        '  ${'${p['count']}'.padLeft(5)}  ${p['phrase']}'
            '${p['there'] == null ? '' : '  (${p['there']} in other)'}'
            '  [score ${p['score']}]',
      if (_list(r, 'phrases').isEmpty) 'No recurring phrases found.',
      if (r['source'] != null) _credit(r),
    ].join('\n'),
  ),
  Command(
    'lexicon',
    'corpus_lexicon',
    'Lists dictionary forms (lemmas) across one or all installed analysed texts, with frequency, '
        'work coverage, part of speech, and glosses.',
    const [
      Param('text', 'Id(s) of texts, comma-separated; omit for all installed texts'),
      Param('language', 'Filter to texts of this language code (e.g. grc, la, hbo)'),
      Param(
        'query',
        'Only lemmas with these letters, whatever their accents, or with this meaning',
      ),
      Param('pos', 'Filter by part of speech (e.g. NOUN, VERB)'),
      Param('min_count', 'Minimum occurrences across texts', type: 'integer', fallback: 1),
      Param('limit', 'Most lemmas to show', type: 'integer', fallback: 50),
    ],
    _lexicon,
    (r) => [
      '${r['total_lemmas']} lemmas across ${r['texts']} analysed text(s)'
          '${(r['skipped'] as int) > 0 ? ' (${r['skipped']} unanalysed skipped)' : ''}',
      for (final e in _list(r, 'lemmas'))
        '  ${'${e['count']}'.padLeft(6)}  ${e['lemma']}'
            '${(e['pos'] as String).isEmpty ? '' : '  (${e['pos']})'}'
            '${(e['gloss'] as String).isEmpty ? '' : '  — ${e['gloss']}'}'
            '  [${e['works']}w]',
    ].join('\n'),
  ),
  Command(
    'study',
    'word_study',
    'Perseus / BibleWorks style grammatical word-study breakdown for a lemma or Strong’s number '
        '(e.g. "λόγος" or "G3056") across a text: surface forms, POS, morphological feature counts '
        '(case, tense, mood, voice, number), book/section spread, and sample references.',
    const [
      _text,
      Param(
        'word',
        'Lemma (diacritic-insensitive) or Strong’s number (G/H prefix)',
        required: true,
      ),
      Param('samples', 'Maximum sample occurrences to list', type: 'integer', fallback: 10),
      Param('offset', 'Skip this many matching occurrences', type: 'integer', fallback: 0),
      Param('section', 'Restrict examples to one book or section, e.g. JHN'),
      Param('form', 'Restrict examples to this exact written form'),
      Param('morph', 'Restrict examples to this exact morphology code'),
      Param(
        'anchor',
        'Rank by matching morphology, then form of this zero-based token',
        type: 'integer',
      ),
    ],
    _study,
    (r) {
      final features = r['features'] as Map<String, Object?>;
      final forms = r['forms'] as Map<String, Object?>;
      final sections = r['sections'] as Map<String, Object?>;
      return [
        '${r['target']}: ${r['total']} occurrence(s)',
        if (forms.isNotEmpty)
          'Forms: ${[for (final e in forms.entries.take(12)) '${e.key} (${e.value})'].join(', ')}',
        for (final f in features.entries)
          '  ${f.key}: ${[for (final v in (f.value as Map<String, Object?>).entries) '${v.key} ${v.value}'].join(', ')}',
        for (final hit in _list(r, 'samples'))
          "${hit['ref']} [${hit['token']}] ${hit['left']} ⟨${hit['form']}⟩ ${hit['right']}  ${hit['morph']}",
        if (sections.isNotEmpty)
          'Sections: ${[for (final e in sections.entries.take(12)) '${e.key} (${e.value})'].join(', ')}',
        _credit(r),
      ].join('\n');
    },
  ),
  Command(
    'paradigm',
    'word_paradigm',
    'The forms of a word that really occur in an analysed text, arranged as in a grammar: a table '
        'for each tense, voice and mood or for each gender, with cases or persons by number, how '
        'often each form occurs and where first',
    const [
      _text,
      Param(
        'word',
        'Dictionary form; with its accents it means only that word. Or a Strong’s number',
        required: true,
      ),
    ],
    _paradigm,
    (r) {
      final tables = _list(r, 'tables');
      return [
        if (tables.isEmpty) 'No inflected forms of ${r['word']} are described in this text.',
        for (final t in tables) ...[
          '${t['title']} (${t['count']})',
          for (final row in _list(t, 'rows'))
            '  ${[
              if (row['name'] != '') '${row['name']}:',
              for (final cell in _list(row, 'cells')) [
                  if (cell['number'] != '') '${cell['number']}',
                  [for (final f in _list(cell, 'forms')) '${f['form']} (${f['count']})'].join(', '),
                ].join(' '),
            ].join('  ')}',
          '',
        ],
        _credit(r),
      ].join('\n');
    },
  ),
  Command(
    'terms',
    'terminology_concordance',
    'Looks up cross-language philosophical concepts across Arabic, Judaeo-Arabic, Hebrew, '
        'Ancient Greek, Latin, Persian, Classical Syriac, Sanskrit, English, German, and French; '
        'can filter by domain or language, profile a single text or a multilingual subcorpus '
        '(`all`, comma-separated IDs, or `scope:<name|facet-expr>`), audit translation consistency '
        'against an aligned edition (`with`), compare whole-work profiles (`profile_with`), and '
        'extract attributed attestations from installed editions.',
    const [
      Param('query', 'Term, transliteration, concept label, or ID in any script'),
      Param('domain', 'Optional domain filter (e.g. Metaphysics, Logic, Ethics, Psychology)'),
      Param('language', 'Optional language filter (e.g. grc, la, ar, he, fa, syc, sa, en, de, fr)'),
      Param(
        'text',
        'Optional installed text ID, comma-separated IDs, all, or scope:<name|facet-expr> to profile or detect concepts in',
      ),
      Param('ref', 'Optional passage reference within text (when a single text ID is given)'),
      Param(
        'with',
        'Optional aligned target text ID to compare philosophical terminology rendering against text',
      ),
      Param(
        'profile_with',
        'Optional second edition ID (same or different language) to compare whole-work philosophical concept profiles',
      ),
      Param(
        'glossary',
        'Optional inline JSON or TSV custom philosophical glossary to merge with the built-in registry',
      ),
      Param('progression', 'yes: compute binned conceptual progression across text'),
      Param('bins', 'Number of progression bins (2–20, default 8)', type: 'integer', fallback: 8),
      Param(
        'matrix',
        'yes: build an edition × concept frequency matrix across text (all, comma-separated IDs, or scope:...)',
      ),
      Param(
        'per_thousand',
        'yes: normalize concept matrix values per 1,000 passages instead of raw counts',
        fallback: 'no',
      ),
      Param(
        'similar',
        'yes: rank edition pairs by cross-language conceptual cosine similarity across text (all, comma-separated IDs, or scope:...)',
        fallback: 'no',
      ),
      Param(
        'format',
        'Output format: text (default), tsv, csv, markdown, json, graphml, dot, or anki (flashcards; pass language=src,tgt e.g. grc,ar)',
        fallback: 'text',
      ),
    ],
    _terms,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['csv'] case final String csv) return csv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['json'] case final String rawJson) return rawJson.trimRight();
      if (r['graphml'] case final String gml) return gml.trimRight();
      if (r['dot'] case final String dot) return dot.trimRight();
      if (r['similarity'] case final List<Object?> rawPairs) {
        final pairs = rawPairs.cast<Map<Object?, Object?>>();
        if (pairs.isEmpty) {
          return 'Need at least two editions with detected concepts to compute similarity.';
        }
        return [
          'Cross-language conceptual similarity (${pairs.length} edition pair(s)):',
          for (final p in pairs.take(15))
            '  ${p['firstEditionId']} (${p['firstLanguage']}) ↔ ${p['secondEditionId']} (${p['secondLanguage']}): '
                '${(((p['cosineSimilarity'] as num) * 100)).toStringAsFixed(1)}% cosine '
                '(${p['sharedConceptCount']} shared: ${(p['topSharedLabels'] as List).join(', ')})',
        ].join('\n');
      }
      if (r['matrix'] case final Map<Object?, Object?> mat) {
        final cids = (mat['conceptIds'] as List? ?? const []).cast<String>();
        final rows = (mat['rows'] as List? ?? const []).cast<Map<Object?, Object?>>();
        return [
          'Concept matrix: ${rows.length} edition(s) × ${cids.length} concept(s)',
          if (cids.isEmpty)
            '  No registered philosophical concepts detected.'
          else ...[
            '  Columns: ${cids.take(8).join(', ')}${cids.length > 8 ? ' …' : ''}',
            for (final row in rows)
              '  ${row['editionId']} (${row['language']}, ${row['totalPassages']}p): '
                  '${row['totalConceptHits']} hit(s)  '
                  '[${(row['counts'] as List).take(8).join(', ')}${cids.length > 8 ? ', …' : ''}]',
          ],
        ].join('\n');
      }
      if (r['progression'] case final Map<Object?, Object?> prog) {
        final series = (prog['series'] as List? ?? const []).cast<Map<Object?, Object?>>();
        final labels = (prog['binLabels'] as List? ?? const []).cast<String>();
        const bars = ['▁', '▂', '▃', '▄', '▅', '▆', '▇', '█'];
        String spark(List<int> counts) {
          final hi = counts.fold<int>(0, (a, b) => a > b ? a : b);
          if (hi == 0) return List.filled(counts.length, '·').join();
          return [
            for (final c in counts)
              c == 0 ? '·' : bars[((c * (bars.length - 1)) / hi).round().clamp(0, bars.length - 1)],
          ].join();
        }

        return [
          'Concept progression: ${prog['editionTitle']} (${prog['totalPassages']} passages, '
              '${labels.length} bins: ${labels.isEmpty ? '' : '${labels.first} → ${labels.last}'})',
          if (series.isEmpty) '  No registered philosophical concepts detected.',
          for (final s in series)
            '  ${spark((s['binCounts'] as List).cast<int>())}  ${s['totalPassages']}× '
                '${s['label']} (${s['domain']})',
        ].join('\n');
      }
      if (r['profileComparison'] case final Map<Object?, Object?> cmp) {
        final shared = (cmp['shared'] as List? ?? const []).cast<Map<Object?, Object?>>();
        final pct = (((cmp['jaccardSimilarity'] as num? ?? 0) * 100)).toStringAsFixed(0);
        return [
          'Work concept comparison: ${cmp['firstTitle']} (${cmp['firstLanguage']}) ↔ '
              '${cmp['secondTitle']} (${cmp['secondLanguage']}) · '
              '${cmp['sharedCount']} shared, ${cmp['onlyInFirstCount']} only-first, '
              '${cmp['onlyInSecondCount']} only-second (Jaccard $pct%)',
          for (final s in shared.take(15))
            '  [↔] ${s['label']} (${s['domain']}): ${s['firstPassageCount']}× vs ${s['secondPassageCount']}×',
        ].join('\n');
      }
      if (r['comparison'] case final List<Object?> rawComp) {
        final hits = rawComp.cast<Map<String, Object?>>();
        if (hits.isEmpty) {
          return 'No comparable philosophical concepts found between ${r['source']} and ${r['target']}.';
        }
        return [
          'Terminology comparison: ${r['source']} → ${r['target']} '
              '(${r['matchedCount']} matched, ${r['unmatchedCount']} unmatched)',
          for (final h in hits)
            h['matched'] == true
                ? '  [✓] ${h['ref']}  ${h['conceptLabel']}: ${h['sourceForm']} → ${h['targetForm']}'
                : '  [?] ${h['ref']}  ${h['conceptLabel']}: ${h['sourceForm']} → (no registered ${h['targetLanguage']} equivalent)',
        ].join('\n');
      }
      final concepts = _list(r, 'concepts');
      final corpusProfile = r['corpusProfile'] as Map<Object?, Object?>?;
      if (concepts.isEmpty && corpusProfile == null) return 'No matching terminology concept.';
      return [
        if (corpusProfile != null) ...[
          'Corpus concept profile: ${corpusProfile['editionCount']} editions '
              '(${(corpusProfile['languages'] as List? ?? const []).join(', ')}) · '
              '${corpusProfile['passagesWithTerms']}/${corpusProfile['totalPassages']} passages',
          for (final e in (corpusProfile['entries'] as List? ?? const []).take(12))
            '  ${(e as Map)['workCount']}w / ${e['totalPassageCount']}× ${e['label']} '
                '(${e['domain']}) · ${(e['languages'] as List).join(', ')}',
          if ((corpusProfile['coOccurrences'] as List? ?? const []).isNotEmpty) ...[
            'Co-occurring concepts:',
            for (final co in (corpusProfile['coOccurrences'] as List).take(8))
              '  ${(co as Map)['sharedPassageCount']}× ${co['firstLabel']} + ${co['secondLabel']} · ${(co['sampleRefs'] as List).join(', ')}',
          ],
        ] else if (r['profile'] case final Map<Object?, Object?> profile) ...[
          'Concept profile: ${profile['editionTitle']} (${profile['passagesWithTerms']}/${profile['totalPassages']} passages)',
          for (final e in (profile['entries'] as List? ?? const []).take(10))
            '  ${(e as Map)['passageCount']}× ${e['label']} (${e['domain']}) · ${(e['sampleRefs'] as List).join(', ')}',
          if ((profile['coOccurrences'] as List? ?? const []).isNotEmpty) ...[
            'Co-occurring concepts:',
            for (final co in (profile['coOccurrences'] as List).take(8))
              '  ${(co as Map)['sharedPassageCount']}× ${co['firstLabel']} + ${co['secondLabel']} · ${(co['sampleRefs'] as List).join(', ')}',
          ],
        ],
        for (final c in concepts) ...[
          '${c['label']} (${c['id']}) · ${c['domain'] ?? ''}',
          if ((c['sense'] as String? ?? '').isNotEmpty) '  ${c['sense']}',
          if ((c['loci'] as List? ?? const []).isNotEmpty)
            '  Loci: ${(c['loci']! as List).join(' · ')}',
          '  ${[for (final e in _list(c, 'expressions')) '${e['language']}: ${e['form']}'].join(' · ')}',
          for (final a in _list(c, 'attestations'))
            '  [${a['status']}] ${a['editionId']} ${a['ref']}  ${a['passageExcerpt']}  (${a['attribution']}, ${a['licence']})',
        ],
      ].join('\n');
    },
  ),
  Command(
    'identity',
    'scholarly_identity',
    'Resolves stable four-level scholarly IDs (author, work, translation, edition) with '
        'multilingual script and title variants, and guards against merging bare shared short '
        'author names.',
    const [
      Param('text', 'Installed text ID to resolve four-level scholarly identity for'),
      Param('query', 'Author or work name in any script, or canonical author:/work: ID'),
      Param(
        'kind',
        'When exporting TSV/Markdown without a query: works (default) or authors',
        fallback: 'works',
      ),
      Param('format', 'Output format: text (default), tsv, markdown, or json', fallback: 'text'),
    ],
    _identity,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['jsonText'] case final String jt) return jt;
      final lines = <String>[];
      if (r['ambiguous'] == true) {
        lines.add(
          'Ambiguous bare short author name "${r['query']}": provide a qualifying epithet, '
          'toponym, or patronymic before linking.',
        );
      }
      if (r['edition'] case final Map<String, Object?> ed) {
        lines.add('Author: ${ed['authorId']} (${ed['canonicalAuthor']})');
        lines.add('Work: ${ed['workId']} (${ed['canonicalWork']})');
        lines.add('Translation: ${ed['translationId']}');
        lines.add('Edition: ${ed['editionId']}');
        if (ed['ambiguousAuthor'] == true) {
          lines.add('Warning: bare short author name kept unmerged.');
        }
      }
      if (r['author'] case final Map<String, Object?> a) {
        lines.add(
          '${a['preferredName']} (${a['id']}'
          '${(a['floruit'] as String? ?? '').isEmpty ? '' : ', ${a['floruit']}'})',
        );
        if (a['scriptVariants'] case final Map<String, Object?> variants) {
          lines.add(
            '  ${[for (final e in variants.entries) '${e.key}: ${(e.value as List).join(', ')}'].join(' · ')}',
          );
        }
      }
      if (r['work'] case final Map<String, Object?> w) {
        lines.add('${w['preferredTitle']} (${w['id']})');
        if (w['titleVariants'] case final Map<String, Object?> variants) {
          lines.add(
            '  ${[for (final e in variants.entries) '${e.key}: ${(e.value as List).join(', ')}'].join(' · ')}',
          );
        }
      }
      for (final w in _list(r, 'works')) {
        lines.add('  ${w['preferredTitle']} (${w['id']})');
      }
      for (final ed in _list(r, 'editions')) {
        lines.add('${ed['editionId']}  ${ed['authorId']}  ${ed['workId']}  ${ed['translationId']}');
      }
      if (lines.isEmpty) return 'No matching scholarly identity.';
      return lines.join('\n');
    },
  ),
  Command(
    'quotations',
    'find_quotation_candidates',
    'Detects candidate quotations from a source edition inside a citing edition with exact token '
        'spans, review status, attribution, and licence (SCH-05). Automatic matches stay tagged '
        'as candidates until reviewed.',
    const [
      _text,
      Param('source', 'Id of the source edition to search for quotations', required: true),
      Param('min_tokens', 'Minimum contiguous shared tokens', type: 'integer', fallback: 4),
      Param('limit', 'Maximum candidates to return', type: 'integer', fallback: 50),
      Param(
        'proclitics',
        'yes: strip attached Arabic, Hebrew/Judaeo-Arabic, and Syriac proclitics during matching',
        fallback: 'no',
      ),
      Param('format', 'Output format: text (default), tsv, markdown, or json', fallback: 'text'),
    ],
    _quotations,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['json'] case final String rawJson) return rawJson.trimRight();
      final items = _list(r, 'candidates');
      if (items.isEmpty) return 'No quotation candidates found.';
      return [
        for (final c in items) ...[
          '${c['citingEditionId']} ${c['citingRef']} [${c['citingStart']}..${c['citingEnd']}] '
              '→ ${c['sourceEditionId']} ${c['sourceRef']} [${c['sourceStart']}..${c['sourceEnd']}] '
              '(${c['status']}, ${c['sharedTokens']} tokens)',
          '  "${c['citingExcerpt']}"',
          '  [${c['sourceLicence']}] ${c['sourceAttribution']}',
        ],
      ].join('\n');
    },
  ),
  Command(
    'shelfmarks',
    'reconcile_shelfmarks',
    'Normalizes manuscript shelfmarks and early-print references (GW, ISTC, VD16, USTC, PL/PG) '
        'and reconciles claims across catalogues while preserving conflicting identifications '
        '(SCH-06). Pass one reference per line, or pipe-separated '
        'authority|reference|workId|author|folioRange|date claims.',
    const [
      Param(
        'references',
        'One shelfmark/print reference per line, or authority|reference|workId|author|folioRange|date',
        required: true,
        table: true,
      ),
      Param(
        'conflicts_only',
        'yes: show only witnesses with conflicting authority claims',
        fallback: 'no',
      ),
      Param('format', 'Output format: text (default), tsv, markdown, or json', fallback: 'text'),
    ],
    _shelfmarks,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['jsonText'] case final String jt) return jt;
      final witnesses = _list(r, 'witnesses');
      if (witnesses.isEmpty) return 'No shelfmarks to reconcile.';
      final summary = r['summary'] as Json?;
      return [
        if (summary != null)
          '${summary['totalClaims']} claims · ${summary['uniqueWitnesses']} witnesses · '
              '${summary['reconciledMultiAuthorityWitnesses']} multi-authority · '
              '${summary['conflictingWitnesses']} with conflicts',
        for (final w in witnesses) ...[
          '${(w['canonical'] as Json)['key']}  (${(w['canonical'] as Json)['kind']})${w['hasConflicts'] == true ? '  [CONFLICTS]' : ''}',
          '  variants: ${(w['referenceVariants'] as List).join(' · ')}',
          for (final c in _list(w, 'conflicts'))
            '  conflict ${c['field']}: ${(c['valuesByAuthority'] as Json).entries.map((e) => '${e.key}=${e.value}').join(' vs ')}',
        ],
      ].join('\n');
    },
  ),
  Command(
    'reception',
    'trace_reception',
    'Lists reviewed, citable translation, base-work, and derivative links aligned with canonical '
        'SCH-04 work identifiers, optionally tracing downstream chains or saving matched related '
        'editions as a reusable CAT-07 search scope (SCH-10 / CAT-06).',
    const [
      Param('query', 'Work title or canonical work: ID; without it, lists all reviewed links'),
      Param(
        'trace',
        'yes: trace downstream transmission chain from the matched work',
        fallback: 'no',
      ),
      Param('reviewed', 'yes: include only reviewed links', fallback: 'no'),
      Param('direction', 'all, base (base works), derivatives, or translations', fallback: 'all'),
      Param(
        'relation',
        'Optional relation filter: translation, commentary, gloss, abridgement, verseAdaptation, '
            'continuation, quotation, refutation, reception',
      ),
      Param(
        'save_scope',
        'Optional scope name to save matched installed related editions as a reusable search scope',
      ),
      Param(
        'terms',
        'Optional philosophical concept query (or "yes") to map SCH-03 terms across the chain’s languages',
      ),
      Param(
        'format',
        'Output format: text (default), tsv, markdown, graphml, dot, or json',
        fallback: 'text',
      ),
    ],
    _reception,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['graphml'] case final String gml) return gml.trimRight();
      if (r['dot'] case final String dot) return dot.trimRight();
      if (r['jsonText'] case final String jt) return jt;
      final items = _list(r, 'links');
      final bridge = r['terminologyBridge'] as Json?;
      final savedScope = r['savedScope'] as Json?;
      if (items.isEmpty && bridge == null && savedScope == null) {
        return 'No matching reception links.';
      }
      final lines = <String>[
        if (r['work'] case final Json w) '${w['preferredTitle']} (${w['id']})',
        for (final l in items) ...[
          '${l['sourceWorkId']} (${l['sourceLanguage']}) —[${l['relation']}, ${l['status']}]→ '
              '${l['targetWorkId']} (${l['targetLanguage']})'
              '${l['agent'] != null ? ' · ${l['agent']}' : ''}'
              '${l['date'] != null ? ' (${l['date']})' : ''}',
          '  ${l['evidence']}',
          if (l['citation'] != null) '  Citation: ${l['citation']}',
        ],
      ];
      if (savedScope case final Json ss) {
        final res = ss['resolved'] as Json? ?? const {};
        final matched = (res['matchedIds'] as List?)?.cast<String>() ?? const [];
        lines.add(
          'Saved related scope ${res['scopeName']} (${res['scopeId']}): '
          '${matched.length} matched edition(s)',
        );
      }
      if (bridge != null) {
        final langs = (bridge['languages'] as List? ?? const []).join(' → ');
        lines.add('Terminology bridge ($langs):');
        for (final c in _list(bridge, 'concepts')) {
          final forms = (c['formsByLanguage'] as Json? ?? const {}).entries
              .map((e) => '${e.key}: ${e.value}')
              .join(' | ');
          lines.add('  ${c['label']} [${c['domain']}]: $forms');
        }
      }
      return lines.join('\n');
    },
  ),
  Command(
    'diplomatic',
    'diplomatic_sync',
    'Returns page-synchronized diplomatic and normalized text with reversible character offsets '
        'to ALTO/PAGE or IIIF scan regions and explicit expansion provenance (SCH-07).',
    const [
      _text,
      Param('ref', 'Optional passage reference or folio name to synchronize'),
      Param('folio', 'Select a page by its manuscript label or verified printed folio'),
      Param('scan', 'Select a page by its recorded scan number', type: 'integer'),
      Param('limit', 'Maximum synchronized pages to return', type: 'integer', fallback: 5),
      Param('rules', 'Optional built-in reviewed expansion register: early-print or medieval'),
      Param('summary', 'yes: include offset verification and provenance summary', fallback: 'no'),
      Param('format', 'Output format: text (default), tsv, markdown, or json', fallback: 'text'),
    ],
    _diplomaticSync,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['jsonText'] case final String jt) return jt;
      final pages = _list(r, 'pages');
      if (pages.isEmpty) return 'No passages to synchronize.';
      final lines = <String>[
        if (r['summary'] case final Json s)
          'Summary: ${s['pageCount']} page(s), ${s['tokenCount']} tokens, '
              '${s['expandedCount']} expanded, offsetsVerified=${s['offsetsVerified']}, '
              'scanCoverage=${((s['scanGeometryCoverage'] as num) * 100).toStringAsFixed(0)}%',
      ];
      for (final p in pages) {
        final folio = p['printedFolio'] ?? p['folio'];
        final scan = p['scanNumber'];
        final location = [
          p['editionId'],
          if (folio != null && folio != '$scan') 'fol. $folio',
          if (scan != null) 'scan $scan',
        ].join(' · ');
        lines.addAll([
          '$location (${p['expandedCount']} expanded, ${p['reviewedExpansionCount']} reviewed)',
          '  diplomatic: ${p['diplomaticText']}',
          '  normalized: ${p['normalizedText']}',
        ]);
      }
      return lines.join('\n');
    },
  ),
  Command(
    'apparatus',
    'critical_apparatus',
    'Extracts, filters, summarizes, and exports structured TEI critical apparatus entries '
        '(substantive, omission, addition, transposition, orthographic, expansion, correction, '
        'unclear, lacuna) with folio/IIIF anchors and overlap detection, or computes a pairwise '
        'witness agreement matrix across comma-separated witness edition IDs (SCH-09).',
    const [
      Param(
        'text',
        'Installed edition ID (or comma-separated witness edition IDs when agreement=yes)',
        required: true,
      ),
      Param('ref', 'Optional passage reference within text'),
      Param(
        'kind',
        'Optional comma-separated variant kind filter: substantive, omission, addition, '
            'transposition, orthographic, expansion, correction, unclear, lacuna',
      ),
      Param('witness', 'Optional comma-separated witness sigla filter (e.g. A,B)'),
      Param(
        'overlapping',
        'yes: include only apparatus entries overlapping another entry span',
        fallback: 'no',
      ),
      Param(
        'uncertain',
        'How to handle uncertain/lacuna readings: include (default), only, or exclude',
        fallback: 'include',
      ),
      Param(
        'agreement',
        'yes: compute pairwise witness agreement matrix across comma-separated text IDs',
        fallback: 'no',
      ),
      Param('format', 'Output format: text (default), tsv, markdown, or json', fallback: 'text'),
    ],
    _apparatus,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['json'] case final String rawJson) return rawJson.trimRight();
      if (r['agreement'] case final List<Object?> rawPairs) {
        final pairs = rawPairs.cast<Json>();
        if (pairs.isEmpty) return 'Need at least two witness editions for pairwise agreement.';
        return [
          'Witness agreement matrix (${(r['witnesses'] as List).length} witnesses):',
          for (final p in pairs)
            '  ${p['witnessA']} ↔ ${p['witnessB']}: '
                '${(((p['substantiveAgreement'] as num) * 100)).toStringAsFixed(1)}% substantive '
                '(${p['exactMatches']} exact, ${p['orthographicOnlyMatches']} ortho, '
                '${p['substantiveDivergences']} diff / ${p['sharedPassages']} shared)',
        ].join('\n');
      }
      final s = r['summary'] as Json?;
      final passages = _list(r, 'passages');
      final lines = <String>[
        if (s != null)
          'Apparatus: ${r['editionId']} · ${s['totalEntries']} entry/entries across '
              '${s['passagesWithApparatus']}/${s['passageCount']} passages '
              '(${s['overlappingEntries']} overlapping, ${s['uncertainEntries']} uncertain'
              '${(s['witnessSigla'] as List).isEmpty ? '' : '; sigla: ${(s['witnessSigla'] as List).join(', ')}'})',
        for (final p in passages) ...[
          '${p['ref']}:',
          for (final e in _list(p, 'entries')) '  ${e['formatted']}',
        ],
        if (passages.isEmpty) 'No matching apparatus entries.',
      ];
      return lines.join('\n');
    },
  ),
  Command(
    'historical-dict',
    'historical_dictionary',
    'Queries historical dictionary metadata and installed lexicon entries carrying edition, lemma, '
        'sense, primary citation, attribution, and licence metadata (SCH-08).',
    const [
      Param('query', 'Lemma or dictionary name/ID; without it, lists the dictionary register'),
      Param('text', 'Optional installed lexicon pack ID to search'),
      Param('language', 'Optional source language filter (e.g. la, grc, ar, he, fa, syc, sa, de)'),
      Param('target_language', 'Optional gloss language filter (e.g. en, de, fr, la, ar)'),
      Param(
        'citations',
        'Optional dictionary article prose to extract inline primary-source citations and resolve SCH-04 work IDs',
      ),
      Param('limit', 'Maximum entries to return', type: 'integer', fallback: 20),
      Param('format', 'Output format: text (default), tsv, markdown, or json', fallback: 'text'),
    ],
    _historicalDict,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      if (r['markdown'] case final String md) return md.trimRight();
      if (r['json'] case final String rawJson) return rawJson.trimRight();
      final entries = _list(r, 'entries');
      final dicts = _list(r, 'dictionaries');
      final extracted = _list(r, 'extractedCitations');
      final lines = <String>[
        for (final c in extracted)
          '${c['work']} ${c['ref']}${c['canonicalWorkId'] != null ? ' → ${c['canonicalWorkId']}' : ''}',
        for (final e in entries) ...[
          '${e['lemma']} (${e['dictionaryId']} · ${e['edition']}) [${e['licence']}]',
          for (final s in _list(e, 'senses'))
            () {
              final def = '${s['definition'] ?? ''}';
              final id = '${s['id'] ?? ''}';
              final prefix =
                  (id.isEmpty || (RegExp(r'^\d+$').hasMatch(id) && hasLeadingSenseMarker(def)))
                  ? ''
                  : '$id. ';
              return '  $prefix$def${s['status'] != null ? ' (${s['status']})' : ''}';
            }(),
        ],
        if (entries.isEmpty && extracted.isEmpty)
          for (final d in dicts)
            '${d['id']} — ${d['title']} (${d['sourceLanguage']}→${d['targetLanguage']}, ${d['edition']}) [${d['licence']}]',
      ];
      return lines.isEmpty ? 'No matching historical dictionary entries.' : lines.join('\n');
    },
  ),
  Command(
    'topics',
    'list_topics',
    'Lists comparative reading topics and resolves shared-topic links for a passage while '
        'distinguishing shared topic from quotation and historical reception (PARITY-03).',
    const [
      Param('text', 'Optional installed edition ID to resolve topics for a passage'),
      Param('ref', 'Optional passage reference within text'),
      Param('query', 'Optional topic name/ID filter'),
    ],
    _topics,
    (r) {
      final matches = _list(r, 'matches');
      if (matches.isNotEmpty) {
        return [
          for (final m in matches) ...[
            '${m['topicTitle']} [${m['relation']}, ${m['review']}]',
            for (final a in _list(m, 'relatedAnchors'))
              '  ${a['context']} · ${a['edition']} ${a['ref']}: ${a['rationale']}',
          ],
        ].join('\n');
      }
      final topics = _list(r, 'topics');
      if (topics.isEmpty) return 'No matching topics.';
      return [
        for (final t in topics) ...[
          '${t['title']} (${t['id']})',
          for (final a in _list(t, 'anchors'))
            '  ${a['context']} · ${a['edition']} ${a['ref']} [${a['relation']}]',
        ],
      ].join('\n');
    },
  ),
  Command(
    'alignment-export',
    'export_alignment_exchange',
    'Exports portable many-to-many and unaligned-span word alignments between a source and target '
        'edition, preserving provenance and reader edits (EVD-02).',
    const [
      _text,
      Param('target', 'Id of the aligned target edition', required: true),
      Param('limit', 'Maximum target passages to export', type: 'integer', fallback: 50),
    ],
    _alignmentExport,
    (r) {
      final units = _list(r, 'units');
      final prov = (r['provenance'] as Json?) ?? const <String, Object?>{};
      return '${prov['sourceEditionId']} → ${prov['targetEditionId']}: '
          '${units.length} alignment units (${r['manyToManyCount']} many-to-many, '
          '${r['unalignedCount']} unaligned, ${r['readerEditedCount']} reader-edited)';
    },
  ),
  Command(
    'lxx',
    'septuagint_correspondences',
    'Inspects documented MT ↔ LXX structural divergences (Jeremiah, Exodus 35–40, Proverbs 24–31, '
        'Psalms, Job, Esther, Daniel) or extracts bidirectional Hebrew ↔ Greek Septuagint lexical '
        'correspondences across installed MT and LXX packs, separating editorial/Strong alignment '
        'from automatic links and verse co-occurrence (BIB-10).',
    const [
      Param('book', 'USFM book code or verse reference (e.g. JER, JER.46.1, PSA.10.1)'),
      Param('lxx_ref', 'yes: interpret book/ref using LXX chapter numbering', fallback: 'no'),
      Param('hebrew', 'Id of an installed Hebrew Bible (MT) pack'),
      Param('greek', 'Id of an installed Greek Septuagint (LXX) pack'),
      Param('query', 'Hebrew/Greek word, lemma, or Strong’s number (e.g. חֶסֶד, ἔλεος, H2617)'),
      Param('direction', 'he_to_grc or grc_to_he', fallback: 'he_to_grc'),
      Param(
        'cooccurrence',
        'yes: fall back to unaligned verse co-occurrence when no word links exist',
        fallback: 'yes',
      ),
      Param('limit', 'Maximum sample attestations per rendering', type: 'integer', fallback: 10),
    ],
    _lxx,
    (r) {
      if (r.containsKey('renderings')) {
        final renderings = _list(r, 'renderings');
        final header =
            '${r['query']} (${r['direction']}, ${r['hebrewEditionId']} ↔ ${r['greekEditionId']}): '
            '${r['alignedPassages']}/${r['totalMatchedPassages']} aligned passages, '
            '${r['unmatchedPassages']} unmatched, ${r['divergentPassages']} structurally divergent';
        if (renderings.isEmpty) return '$header\nNo correspondences found.';
        return [
          header,
          for (final g in renderings)
            '  ${'${g['count']}'.padLeft(4)}  ${g['targetLemma']}  '
                '(${((g['share'] as num) * 100).toStringAsFixed(1)}%, '
                'editorial:${g['editorialCount']} auto:${g['automaticCount']} cooc:${g['cooccurrenceCount']})',
        ].join('\n');
      }
      final divs = _list(r, 'divergences');
      if (divs.isEmpty) return 'No documented MT ↔ LXX structural divergences for this reference.';
      return [
        for (final d in divs)
          '${d['book']} [${d['kind']}] MT ${d['mtRange']} ↔ LXX ${d['lxxRange']}\n  ${d['summary']}',
      ].join('\n');
    },
  ),
  Command(
    'dependence',
    'search_dependence',
    'Combines cross-edition lemma concordances with contiguous verbatim quotation detection and '
        'IDF-weighted non-contiguous paraphrase candidate search across installed editions (MED-33).',
    const [
      Param('query', 'Lemma(s) or word(s) to search, comma-separated', required: true),
      Param('text', 'Citing edition id(s), comma-separated; omit for all installed editions'),
      Param('source', 'Source edition id(s), comma-separated; omit for all installed editions'),
      Param('match_all', 'yes: require every query lemma in the same passage', fallback: 'no'),
      Param('min_tokens', 'Minimum contiguous quotation tokens', type: 'integer', fallback: 4),
      Param(
        'min_lemmas',
        'Minimum shared content lemmas for paraphrases',
        type: 'integer',
        fallback: 3,
      ),
      Param('limit', 'Maximum hits/candidates per edition or pair', type: 'integer', fallback: 25),
    ],
    _dependence,
    (r) {
      final hits = _list(r, 'concordanceHits');
      final quotes = _list(r, 'quotations');
      final paras = _list(r, 'paraphrases');
      return [
        'Searched ${r['editionsSearched']} edition(s): ${hits.length} lemma hit(s), '
            '${quotes.length} verbatim quotation(s), ${paras.length} paraphrase candidate(s) (unreviewed)',
        if (quotes.isNotEmpty) 'Verbatim quotations:',
        for (final q in quotes.take(10))
          '  ${q['citingEditionId']} ${q['citingRef']} → ${q['sourceEditionId']} ${q['sourceRef']} '
              '(${q['sharedTokens']} tokens)',
        if (paras.isNotEmpty) 'Paraphrase candidates (unreviewed):',
        for (final p in paras.take(10))
          '  ${p['citingEditionId']} ${p['citingRef']} → ${p['sourceEditionId']} ${p['sourceRef']} '
              '(${p['sharedLemmaCount']} lemmas: ${(p['sharedLemmas'] as List).join(', ')})',
      ].join('\n');
    },
  ),
  Command(
    'marks-evidence',
    'diacritic_evidence',
    'Measures grammatical case endings separately from visible lexical final marks and editorial/'
        'generated/reviewed mark provenance on an edition, or filters the installed library by '
        'century, genre, author, transcription provenance, and language (EVD-03).',
    const [
      Param(
        'text',
        'Edition id to audit for diacritic/case-ending evidence; omit to filter library',
      ),
      Param('language', 'Filter catalogue by language code (e.g. ar, he, la, grc)'),
      Param('author', 'Filter catalogue by author substring'),
      Param(
        'genre',
        'Filter catalogue by inferred genre (scripture, philosophy, commentary, etc.)',
      ),
      Param('century_min', 'Minimum CE century (negative for BCE)', type: 'integer'),
      Param('century_max', 'Maximum CE century (negative for BCE)', type: 'integer'),
      Param(
        'transcription',
        'Filter by transcription provenance: ocr, diplomatic, critical, manual',
      ),
    ],
    _marksEvidence,
    (r) {
      if (r.containsKey('metrics')) {
        final m = r['metrics']! as Json;
        return '${r['editionId']} (${m['totalWords']} words): '
            'editorial=${m['editorialMarkedWords']}, generated=${m['generatedMarkedWords']}, '
            'reviewed=${m['reviewedMarkedWords']}, unmarked=${m['unmarkedWords']}; '
            'caseEndings=${m['grammaticalCaseEndingCount']}, '
            'visibleFinal=${m['visibleFinalMarkCount']} '
            '(lexicalFinal=${m['lexicalFinalMarkCount']}), internal=${m['internalMarkCount']}';
      }
      final editions = _list(r, 'editions');
      if (editions.isEmpty) return 'No installed editions matched the catalogue filter.';
      return [
        '${editions.length} matching edition(s):',
        for (final e in editions)
          '  ${e['id']} (${e['language']}, ${e['genre']}, ${e['transcription']}'
              '${e['century'] != null ? ', c. ${e['century']}' : ''}) — ${e['title']}',
      ].join('\n');
    },
  ),
  Command(
    'citation',
    'format_citation',
    'Formats a passage citation in Chicago (note & bibliography), MLA (in-text & works cited), '
        'and JSON with explicit page-evidence classification (print page vs. scan image vs. '
        'canonical passage vs. synthetic segmentation), omitting unverified printed pagination '
        'with an explicit explanation (CAT-05).',
    const [
      _text,
      Param('ref', 'Starting passage reference', required: true),
      Param('end_ref', 'Optional ending passage reference for a range'),
      Param(
        'style',
        'all, chicago_note, chicago_bibliography, mla_in_text, or mla_works_cited',
        fallback: 'all',
      ),
      Param('native_title', 'Optional reviewed native-script title to include'),
      Param('transliterated_title', 'Optional reviewed transliterated title to include'),
    ],
    _citation,
    (r) {
      final styles = r['styles']! as Json;
      final selected = r['selectedStyle'] as String?;
      final ev = r['pageEvidence']! as Json;
      final lines = <String>[
        if (selected != null && styles.containsKey(selected))
          styles[selected]! as String
        else ...[
          'Chicago (note): ${styles['chicagoNote']}',
          'Chicago (bibliography): ${styles['chicagoBibliography']}',
          'MLA (in-text): ${styles['mlaInText']}',
          'MLA (works cited): ${styles['mlaWorksCited']}',
        ],
        'Page evidence: ${ev['label']}'
            '${(ev['labels'] as List).isEmpty ? '' : ' (${(ev['labels'] as List).join(', ')})'}',
        if (ev['omissionReason'] case final String reason) 'Note: $reason',
      ];
      return lines.join('\n');
    },
  ),
  Command(
    'scopes',
    'search_scopes',
    'Manages reusable named search scopes (stable edition IDs and/or corpus facet expressions) '
        'and local query history (recent & starred queries, pause/resume logging, clear history) '
        '(CAT-07). Use text="scope:<name>" in search or kwic to query a saved scope.',
    const [
      Param(
        'action',
        'list, save, delete, preview, history, clear_history, pause_history, resume_history, or star',
        fallback: 'list',
      ),
      Param('name', 'Scope name or ID (required for save, delete, and named preview)'),
      Param('editions', 'Comma-separated stable edition/pack IDs for save or preview'),
      Param('excluded', 'Comma-separated edition IDs to exclude'),
      Param('languages', 'Comma-separated language codes (e.g. grc,ar,la)'),
      Param('authors', 'Comma-separated author substrings'),
      Param('licences', 'Comma-separated SPDX licence IDs'),
      Param('sources', 'Comma-separated source substrings'),
      Param('title_contains', 'Optional title substring filter'),
      Param('require_lemmas', 'yes: restrict to editions with lemmas', fallback: 'no'),
      Param('query', 'Query string for action=star'),
      Param('label', 'Optional label for a starred saved query'),
    ],
    _searchScopes,
    (r) {
      if (r['resolved'] case final Json res) {
        final matched = (res['matchedIds'] as List?)?.cast<String>() ?? const [];
        final missing = (res['missingIds'] as List?)?.cast<String>() ?? const [];
        final changed = _list(res, 'changedRevisions');
        return [
          'Scope ${res['scopeName']} (${res['scopeId']}): ${matched.length} matched edition(s)',
          if (matched.isNotEmpty) '  matched: ${matched.join(', ')}',
          if (missing.isNotEmpty) '  missing: ${missing.join(', ')}',
          for (final c in changed)
            '  revision changed: ${c['editionId']} (${c['savedRevision']} → ${c['currentRevision']})',
        ].join('\n');
      }
      if (r['recentQueries'] != null || r['savedQueries'] != null) {
        final saved = _list(r, 'savedQueries');
        final recent = _list(r, 'recentQueries');
        return [
          'History logging: ${r['historyEnabled'] == true ? 'enabled' : 'paused'}',
          'Starred queries (${saved.length}):',
          for (final q in saved)
            '  ★ ${q['query']}${q['scopeName'] != null ? ' [${q['scopeName']}]' : ''}',
          'Recent queries (${recent.length}):',
          for (final q in recent)
            '  · ${q['query']}${q['scopeName'] != null ? ' [${q['scopeName']}]' : ''}',
        ].join('\n');
      }
      final scopes = _list(r, 'scopes');
      if (scopes.isEmpty) return 'No saved search scopes.';
      return [
        for (final s in scopes)
          '${s['name']} (${s['id']}): ${(s['matchedIds'] as List?)?.length ?? 0} matched'
              '${((s['missingIds'] as List?)?.isNotEmpty ?? false) ? ', ${(s['missingIds'] as List).length} missing' : ''}',
      ].join('\n');
    },
  ),
  Command(
    'arabic-names',
    'search_arabic_names',
    'Structured Arabic personal-name search over kunya, ism, nasab, laqab, nisba, and known-name '
        'aliases with optional loose/strict mode, OCR/hamza tolerance, and death-date bounds '
        'applied only where reviewed death metadata exists. Reports matched and contradictory '
        'components strictly as evidence, never as identity verdicts (CAT-08).',
    const [
      Param('query', 'Optional free-text Arabic or transliterated personal name to parse'),
      Param('kunya', 'Teknonymic (e.g. "Abū al-Walīd", "أبو علي")'),
      Param('ism', 'Given name (e.g. "Muḥammad", "الحسين")'),
      Param('nasab', 'Patronymic (e.g. "ibn Rushd", "ابن سينا")'),
      Param('laqab', 'Honorific/epithet (e.g. "al-Ḥafīd", "الشيخ الرئيس")'),
      Param('nisba', 'Relational/geographic adjective (e.g. "al-Qurṭubī", "الغزالي")'),
      Param('alias', 'Known-name shuhra alias (e.g. "Averroes", "Avicenna")'),
      Param('mode', 'loose (default) or strict', fallback: 'loose'),
      Param('death_from', 'Optional earliest reviewed death year (integer)', type: 'integer'),
      Param('death_through', 'Optional latest reviewed death year (integer)', type: 'integer'),
      Param('era', 'Calendar era for death bounds: ce (default) or ah', fallback: 'ce'),
      Param(
        'text',
        'Optional installed pack ID to also include parsed person names from that pack',
      ),
    ],
    _arabicNames,
    (r) {
      final matches = _list(r, 'matches');
      if (matches.isEmpty) return 'No matching Arabic personal-name profiles.';
      return [
        for (final m in matches) ...[
          '${(m['profile'] as Json)['displayName']} (${(m['profile'] as Json)['id']})'
              '${m['reviewedDeathLabel'] != null ? ' · d. ${m['reviewedDeathLabel']}' : ''}',
          for (final ev in _list(m, 'matchedEvidence')) '  + ${ev['explanation']}',
          for (final ev in _list(m, 'incompatibleEvidence')) '  ! ${ev['explanation']}',
        ],
        ArabicNameMatch.nonVerdictNotice,
      ].join('\n');
    },
  ),
  Command(
    'search-export',
    'export_search_results',
    'Exports formula-safe TSV, JSON, or base64-encoded OOXML XLSX search results with matched '
        'span, context, stable edition/ref, evidenced original volume/page, cross-page boundary '
        'flag, query, metadata, source version, and explicit row-limit/truncation status without '
        'extra data transfer (CAT-09). Accepts edition IDs, all, or scope:<name|facet-expr>.',
    const [
      Param('text', 'Installed edition ID(s), all, or scope:<name|facet-expr>', required: true),
      Param('query', 'CrispFolio query string', required: true),
      Param('format', 'tsv (default), json, or xlsx_base64', fallback: 'tsv'),
      Param('limit', 'Maximum exported span rows (1–2000)', type: 'integer', fallback: 200),
      Param('context', 'Context tokens on each side (0–30)', type: 'integer', fallback: 8),
      Param(
        'clitic_aware',
        'yes: expand plain Arabic single-word query terms with common proclitics',
        fallback: 'no',
      ),
    ],
    _searchExport,
    (r) {
      if (r['tsv'] case final String tsv) {
        final trunc = r['truncated'] == true
            ? '\n[Truncated at ${r['exportedRows']} of ${r['totalMatchingSpans']} spans]'
            : '';
        return '$tsv$trunc'.trimRight();
      }
      return 'Exported ${r['exportedRows']} of ${r['totalMatchingSpans']} span(s) '
          '(${r['format']}${r['truncated'] == true ? ', truncated' : ''}).';
    },
  ),
  Command(
    'variant-passages',
    'research_variant_passages',
    'Variant passage researcher: retrieves ranked unreviewed passage candidates across installed '
        'editions or a CAT-07 scope:<name> using required/optional terms, pipe-separated synonyms, '
        'surface/lemma/root layers, minimum coverage, window width, and ordered/unordered matching '
        '(CAT-10). Every hit is labelled as an unreviewed retrieval candidate with exact source spans.',
    const [
      Param('text', 'Installed edition ID(s), all, or scope:<name|facet-expr>', required: true),
      Param(
        'required',
        'Semicolon-separated required term slots (use | for synonyms/alternatives)',
      ),
      Param(
        'optional',
        'Semicolon-separated optional term slots (use | for synonyms/alternatives)',
      ),
      Param('layer', 'surface (default), lemma, or root', fallback: 'surface'),
      Param('min_coverage', 'Minimum term coverage percent (0–100)', type: 'integer', fallback: 60),
      Param('window', 'Maximum candidate token window width', type: 'integer', fallback: 25),
      Param('order', 'unordered (default) or ordered', fallback: 'unordered'),
      Param('clitic_aware', 'yes: expand Arabic surface terms with proclitics', fallback: 'yes'),
      Param('cross_passage', 'yes: allow windows across consecutive passages', fallback: 'no'),
      Param('limit', 'Maximum ranked candidates to return', type: 'integer', fallback: 20),
    ],
    _variantPassages,
    (r) {
      final hits = _list(r, 'candidates');
      if (hits.isEmpty) return 'No variant passage retrieval candidates found.';
      return [
        for (final h in hits) ...[
          '${h['editionId']} ${h['ref']}${h['endRef'] != null ? '–${h['endRef']}' : ''} '
              '[${h['startToken']}..${h['endToken']}] (score ${h['score']}, ${h['status']})',
          '  "${h['excerpt']}"',
          '  ${h['explanation']}',
        ],
        VariantPassageCandidate.candidateNotice,
      ].join('\n');
    },
  ),
  Command(
    'dossier',
    'author_edition_dossier',
    'Returns an enriched author and/or edition scholarly dossier (CAT-04): verified external '
        'source IDs distinct from pack ID, source release, life dates, original title/script '
        'aliases, conservative imprint/calendar metadata, measured installed token/page counts '
        '(leaving uninstalled counts null), quality flags, stable deep links, and non-double-'
        'counting work aggregation.',
    const [
      Param('text', 'Optional installed edition pack ID to inspect'),
      Param('author', 'Optional author name (in any script) to build an aggregated author dossier'),
    ],
    _dossier,
    (r) {
      final lines = <String>[];
      if (r['authorDossier'] case final Json author) {
        final agg = author['aggregation']! as Json;
        lines.add(
          'Author: ${author['displayName']} (${author['authorId']}) · '
          '${agg['distinctWorkCount']} distinct work(s), '
          '${agg['totalEditionCount']} edition(s) '
          '(${agg['originalEditionCount']} orig, '
          '${agg['translationEditionCount']} tr, '
          '${agg['excerptEditionCount']} excerpt)',
        );
        if (agg['measuredTokenCount'] case final int tokens) {
          lines.add(
            '  Measured tokens: $tokens'
            '${agg['tokenCountPartial'] == true ? ' (partial)' : ''}',
          );
        }
        lines.add('  Deep link: ${author['deepLink']}');
      }
      if (r['editionDossier'] case final Json ed) {
        final m = ed['metrics']! as Json;
        lines.add(
          'Edition: ${ed['title']} (${ed['packId']} · ${ed['language']} · ${ed['licence']})',
        );
        if (ed['sourceRelease'] case final String rel) lines.add('  Release: $rel');
        final sids = (ed['verifiedSourceIds'] as List? ?? const []).cast<Json>();
        if (sids.isNotEmpty) {
          lines.add('  Source IDs: ${sids.map((s) => '${s['scheme']}:${s['value']}').join(', ')}');
        }
        if (m['installed'] == true) {
          lines.add(
            '  Measured: ${m['tokenCount']} tokens, ${m['passageCount']} passages, '
            'printed pages: ${m['printedPageCount'] ?? 'unverified'}, '
            'indexed pages: ${m['indexedPageCount']}',
          );
        } else {
          lines.add('  Not installed (counts unknown)');
        }
        lines.add('  Deep link: ${ed['deepLink']}');
      }
      return lines.isEmpty ? 'No matching dossier.' : lines.join('\n');
    },
  ),
  Command(
    'reconcile-corpus',
    'reconcile_arabic_corpus',
    'Reconciles an external corpus JSON manifest against installed packs with exact and '
        'normalized work overlap, independent text/annotation/metadata licence checks (marking '
        'CC-BY-SA annotations and CC-BY-NC-SA OpenITI texts as Tier B only), discovery-only '
        'reference blocking (never treating kashshaf.com or author death as an ingestion grant), '
        'and formula-safe TSV/JSON reporting (CAT-11).',
    const [
      Param(
        'manifest_json',
        'JSON array of external candidate objects (id, sourceName, sourceId, author, title, '
            'language, textLicence, annotationLicence, metadataLicence, attribution, sourceVersion, '
            'sha256, discoveryReferenceOnly, authorDeathYear)',
        required: true,
      ),
      Param('for_store', 'yes: enforce strict Tier A store-build eligibility', fallback: 'no'),
      Param('format', 'json (default) or tsv', fallback: 'json'),
    ],
    _reconcileCorpus,
    (r) {
      if (r['tsv'] case final String tsv) return tsv.trimRight();
      final s = r['summary']! as Json;
      return 'Reconciled ${s['totalCandidates']} candidate(s) against ${r['heldCount']} held pack(s): '
          '${s['exactOverlaps']} exact, ${s['normalizedOverlaps']} normalized work overlap, '
          '${s['newCandidates']} new, ${s['discoveryReferences']} discovery-only, '
          '${s['rightsBlocked']} rights-blocked '
          '(Tier A: ${s['tierAEligible']}, Tier B: ${s['tierBOnly']}).';
    },
  ),
];

Future<Json> _terms(Library library, Json a) async {
  if (!terminologyLoaded) await ensureTerminologyLoaded();
  final glossaryRaw = (a['glossary'] as String? ?? '').trim();
  final extraTerms = glossaryRaw.isEmpty ? const <TermConcept>[] : parseTermsAuto(glossaryRaw);
  final concordance = extraTerms.isEmpty
      ? TerminologyConcordance()
      : TerminologyConcordance(
          concepts: [
            for (final c in pilotPhilosophicalTerms)
              if (!extraTerms.any((e) => e.id == c.id)) c,
            ...extraTerms,
          ],
        );
  final query = (a['query'] as String? ?? '').trim();
  final domain = (a['domain'] as String? ?? '').trim().toLowerCase();
  final language = (a['language'] as String? ?? '').trim();
  final textId = (a['text'] as String? ?? '').trim();
  final ref = (a['ref'] as String? ?? '').trim();
  final withId = (a['with'] as String? ?? '').trim();
  final profileWithId = (a['profile_with'] as String? ?? '').trim();
  final progressionFlag = (a['progression'] as String? ?? '').trim().toLowerCase();
  final bins = ((a['bins'] as num?)?.toInt() ?? 8).clamp(2, 20);
  final matrixFlag = (a['matrix'] as String? ?? '').trim().toLowerCase();
  final similarFlag = (a['similar'] as String? ?? '').trim().toLowerCase();
  final wantsSimilar = similarFlag == 'yes' || similarFlag == 'true' || similarFlag == '1';
  final perThousandFlag = (a['per_thousand'] as String? ?? '').trim().toLowerCase();
  final perThousand =
      perThousandFlag == 'yes' || perThousandFlag == 'true' || perThousandFlag == '1';
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  if (wantsSimilar || matrixFlag == 'yes' || matrixFlag == 'true' || matrixFlag == '1') {
    final spec = textId.isEmpty ? 'all' : textId;
    ResolvedSearchScope? matScope;
    final List<String> matIds;
    if (spec.startsWith('scope:')) {
      matScope = _resolveScopeSpec(library, spec);
      final infoById = {for (final p in library.packs) p.id: p};
      matIds = [
        for (final id in matScope.matchedIds)
          if (!const {'lexicon', 'forms', crossReferences}.contains(infoById[id]?.references)) id,
      ];
    } else if (spec == 'all') {
      matIds = [
        for (final p in library.packs)
          if (!const {'lexicon', 'forms', crossReferences}.contains(p.references)) p.id,
      ];
    } else {
      matIds = [
        for (final id in spec.split(','))
          if (id.trim().isNotEmpty) id.trim(),
      ];
    }
    final opened = <Pack>[for (final id in matIds) await library.open(id)];
    final matrix = concordance.conceptMatrix(opened, domain: domain.isEmpty ? null : domain);
    if (wantsSimilar) {
      final pairs = compareConceptMatrixRows(matrix);
      final payload = <String, Object?>{
        if (matScope != null) 'scope': matScope.toJson(),
        'editionCount': matrix.rows.length,
        'conceptCount': matrix.conceptIds.length,
        'similarity': [for (final p in pairs) p.toJson()],
      };
      return {
        ...payload,
        if (format == 'tsv') 'tsv': exportConceptSimilarityTsv(pairs),
        if (format == 'markdown')
          'markdown': exportConceptSimilarityMarkdown(pairs, title: matScope?.scope.name ?? ''),
        if (format == 'json') 'json': const JsonEncoder.withIndent('  ').convert(payload),
      };
    }
    return {
      if (matScope != null) 'scope': matScope.toJson(),
      'perThousand': perThousand,
      'matrix': matrix.toJson(),
      if (format == 'tsv') 'tsv': exportConceptMatrixTsv(matrix, perThousand: perThousand),
      if (format == 'csv') 'csv': exportConceptMatrixCsv(matrix, perThousand: perThousand),
      if (format == 'json') 'json': const JsonEncoder.withIndent('  ').convert(matrix.toJson()),
    };
  }

  if (progressionFlag == 'yes' || progressionFlag == 'true' || progressionFlag == '1') {
    if (textId.isEmpty) {
      throw UserError(
        'Concept progression needs a text ID: folio terms --text=<id> --progression=yes',
      );
    }
    final pack = await library.open(textId);
    final conceptIds = query.isEmpty ? null : [for (final c in concordance.lookup(query)) c.id];
    final prog = concordance.conceptProgression(pack, bins: bins, conceptIds: conceptIds);
    return {
      'progression': prog.toJson(),
      if (format == 'tsv') 'tsv': exportConceptProgressionTsv(prog),
      if (format == 'markdown') 'markdown': exportConceptProgressionMarkdown(prog),
      if (format == 'json') 'json': const JsonEncoder.withIndent('  ').convert(prog.toJson()),
    };
  }

  if (profileWithId.isNotEmpty) {
    if (textId.isEmpty) {
      throw UserError(
        'Comparing concept profiles needs a source text: folio terms --text=<id> --profile_with=<id>',
      );
    }
    final firstPack = await library.open(textId);
    final secondPack = await library.open(profileWithId);
    final cmp = compareWorkProfiles(
      concordance.profileWork(firstPack),
      concordance.profileWork(secondPack),
    );
    return {
      'profileComparison': cmp.toJson(),
      if (format == 'tsv') 'tsv': exportWorkComparisonTsv(cmp),
      if (format == 'markdown') 'markdown': exportWorkComparisonMarkdown(cmp),
      if (format == 'json') 'json': const JsonEncoder.withIndent('  ').convert(cmp.toJson()),
    };
  }

  if (withId.isNotEmpty) {
    if (textId.isEmpty) {
      throw UserError(
        'Comparing terminology needs a source text: folio terms --text=<id> --with=<id>',
      );
    }
    final sourcePack = await library.open(textId);
    final targetPack = await library.open(withId);
    var hits = concordance.compareTerminology(
      sourcePack,
      targetPack,
      ref: ref.isEmpty ? null : ref,
    );
    if (query.isNotEmpty) {
      final qIds = {for (final c in concordance.lookup(query)) c.id};
      hits = [
        for (final h in hits)
          if (qIds.contains(h.conceptId)) h,
      ];
    }
    if (domain.isNotEmpty) {
      hits = [
        for (final h in hits)
          if (h.domain.toLowerCase().contains(domain)) h,
      ];
    }
    final matchedCount = hits.where((h) => h.matched).length;
    return {
      'source': textId,
      'target': withId,
      'matchedCount': matchedCount,
      'unmatchedCount': hits.length - matchedCount,
      'comparison': [for (final h in hits) h.toJson()],
      if (format == 'tsv') 'tsv': exportComparisonTsv(hits),
      if (format == 'markdown')
        'markdown': exportComparisonMarkdown(
          hits,
          sourceLabel: sourcePack.info.title.isNotEmpty ? sourcePack.info.title : textId,
          targetLabel: targetPack.info.title.isNotEmpty ? targetPack.info.title : withId,
        ),
      if (format == 'json')
        'json': const JsonEncoder.withIndent('  ').convert([for (final h in hits) h.toJson()]),
    };
  }

  if (format == 'anki') {
    final pair = [
      for (final p in language.split(RegExp(r'[,:/\s]+')))
        if (p.trim().isNotEmpty) p.trim(),
    ];
    final srcLang = pair.isNotEmpty ? pair[0] : 'grc';
    final tgtLang = pair.length >= 2 ? pair[1] : (srcLang == 'en' ? 'de' : 'en');
    final cards = concordance.buildFlashcards(
      sourceLanguage: srcLang,
      targetLanguage: tgtLang,
      domain: domain.isEmpty ? null : domain,
    );
    return {
      'sourceLanguage': srcLang,
      'targetLanguage': tgtLang,
      'count': cards.length,
      'cards': [for (final c in cards) c.toJson()],
      'tsv': exportTerminologyAnkiTsv(cards),
    };
  }

  List<TermConcept> matched;
  WorkTermProfile? profile;
  CorpusTermProfile? corpusProfile;
  ResolvedSearchScope? resolvedScope;
  List<Pack>? scopedPacks;
  if (textId.isNotEmpty) {
    final isScope = textId.startsWith('scope:');
    final isAll = textId == 'all';
    final List<String> targetIds;
    if (isScope) {
      resolvedScope = _resolveScopeSpec(library, textId);
      final infoById = {for (final p in library.packs) p.id: p};
      targetIds = [
        for (final id in resolvedScope.matchedIds)
          if (!const {'lexicon', 'forms', crossReferences}.contains(infoById[id]?.references)) id,
      ];
    } else if (isAll) {
      targetIds = [
        for (final p in library.packs)
          if (!const {'lexicon', 'forms', crossReferences}.contains(p.references)) p.id,
      ];
    } else {
      targetIds = [
        for (final id in textId.split(','))
          if (id.trim().isNotEmpty) id.trim(),
      ];
    }
    if (!isScope && !isAll && targetIds.length == 1) {
      final pack = await library.open(targetIds.first);
      if (ref.isEmpty) {
        profile = concordance.profileWork(pack);
      }
      final passages = ref.isEmpty
          ? [for (var i = 0; i < pack.passageCount; i++) i]
          : pack.resolve(ref);
      final found = <String, TermConcept>{};
      for (final p in passages) {
        for (final hit in concordance.conceptsInPassage(pack, p)) {
          found.putIfAbsent(hit.concept.id, () => hit.concept);
        }
      }
      matched = found.values.toList();
    } else {
      final opened = <Pack>[for (final id in targetIds) await library.open(id)];
      scopedPacks = opened;
      corpusProfile = concordance.profileCorpus(opened);
      if (opened.length == 1 && ref.isEmpty) {
        profile = concordance.profileWork(opened.first);
      }
      final byId = {for (final c in concordance.concepts) c.id: c};
      matched = [for (final e in corpusProfile.entries) ?byId[e.conceptId]];
    }
    if (query.isNotEmpty) {
      final qIds = {for (final c in concordance.lookup(query)) c.id};
      matched = [
        for (final c in matched)
          if (qIds.contains(c.id)) c,
      ];
    }
  } else {
    matched = query.isEmpty ? concordance.concepts : concordance.lookup(query);
  }
  if (domain.isNotEmpty) {
    matched = [
      for (final c in matched)
        if (c.domain.toLowerCase().contains(domain)) c,
    ];
  }
  if (language.isNotEmpty) {
    matched = [
      for (final c in matched)
        if (c.forLanguage(language).isNotEmpty) c,
    ];
  }

  final concepts = <Json>[];
  final filteredForExport = <TermConcept>[];
  for (final c in matched) {
    final langs = language.isNotEmpty ? {language} : {for (final e in c.expressions) e.language};
    final packs = <Pack>[];
    if (scopedPacks != null) {
      for (final pack in scopedPacks) {
        final matches =
            langs.any((l) => servesLanguage(pack.info.language, l)) ||
            (pack.info.language.startsWith('jrb') &&
                (langs.contains('ar') || langs.contains('he')));
        if (matches) packs.add(pack);
      }
    } else {
      for (final info in library.packs) {
        if (const {'lexicon', 'forms', crossReferences}.contains(info.references)) continue;
        final matches =
            langs.any((l) => servesLanguage(info.language, l)) ||
            (info.language.startsWith('jrb') && (langs.contains('ar') || langs.contains('he')));
        if (!matches) continue;
        packs.add(await library.open(info.id));
      }
    }
    final attestations = concordance.extractAttestations(packs, c);
    final exprs = language.isEmpty ? c.expressions : c.forLanguage(language);
    filteredForExport.add(
      language.isEmpty
          ? c
          : TermConcept(
              id: c.id,
              label: c.label,
              domain: c.domain,
              sense: c.sense,
              ili: c.ili,
              notes: c.notes,
              loci: c.loci,
              expressions: exprs,
            ),
    );
    concepts.add({
      ...c.toJson(),
      if (language.isNotEmpty) 'expressions': [for (final e in exprs) e.toJson()],
      'attestations': [for (final att in attestations) att.toJson()],
    });
  }
  final noSubFilter = query.isEmpty && domain.isEmpty && language.isEmpty && ref.isEmpty;
  final exportCorpusTsv = corpusProfile != null && noSubFilter;
  final exportProfileTsv = !exportCorpusTsv && profile != null && noSubFilter;
  if (format == 'graphml' || format == 'dot') {
    final co = corpusProfile?.coOccurrences ?? profile?.coOccurrences;
    if (co == null) {
      throw UserError(
        'Exporting a concept network requires a text or scope: folio terms --text=<id|all|scope:...> --format=$format',
      );
    }
    final title = corpusProfile != null
        ? (resolvedScope?.scope.name ?? textId)
        : profile!.editionTitle;
    return {
      if (resolvedScope != null) 'scope': resolvedScope.toJson(),
      if (corpusProfile != null) 'corpusProfile': corpusProfile.toJson(),
      if (profile != null) 'profile': profile.toJson(),
      if (format == 'graphml') 'graphml': exportConceptNetworkGraphMl(co, title: title),
      if (format == 'dot') 'dot': exportConceptNetworkDot(co, title: title),
    };
  }
  return {
    'concepts': concepts,
    'domains': concordance.domains,
    'languages': concordance.languages,
    if (resolvedScope != null) 'scope': resolvedScope.toJson(),
    if (corpusProfile != null) 'corpusProfile': corpusProfile.toJson(),
    if (profile != null) 'profile': profile.toJson(),
    if (format == 'tsv')
      'tsv': exportCorpusTsv
          ? exportCorpusProfileTsv(corpusProfile)
          : exportProfileTsv
          ? exportWorkProfileTsv(profile)
          : exportTermsTsv(filteredForExport),
    if (format == 'markdown')
      'markdown': corpusProfile != null
          ? exportCorpusProfileMarkdown(corpusProfile, title: resolvedScope?.scope.name ?? textId)
          : profile != null
          ? exportWorkProfileMarkdown(profile)
          : exportTermsMarkdown(filteredForExport),
    if (format == 'json') 'json': exportTermsJson(filteredForExport),
  };
}

Future<Json> _identity(Library library, Json a) async {
  final fmt = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'tsv', 'markdown', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "$fmt": use text, tsv, markdown, or json');
  }
  final kind = (a['kind'] as String? ?? 'works').trim().toLowerCase();
  if (!const {'works', 'authors'}.contains(kind)) {
    throw UserError('Unknown kind "$kind": use works or authors');
  }
  final textId = (a['text'] as String? ?? '').trim();
  final query = (a['query'] as String? ?? '').trim();
  if (textId.isNotEmpty) {
    final info = library.packs.where((p) => p.id == textId).firstOrNull;
    final resolved = info ?? (await library.open(textId)).info;
    final identity = ScholarlyIdentity.fromPackInfo(resolved);
    final out = <String, Object?>{
      'edition': identity.toJson(),
      if (identity.authorRecord != null) 'author': identity.authorRecord!.toJson(),
      if (identity.workRecord != null) 'work': identity.workRecord!.toJson(),
    };
    if (fmt == 'tsv') {
      out['tsv'] = kind == 'authors'
          ? exportScholarlyAuthorsTsv([if (identity.authorRecord != null) identity.authorRecord!])
          : exportScholarlyWorksTsv([if (identity.workRecord != null) identity.workRecord!]);
    } else if (fmt == 'markdown') {
      out['markdown'] = kind == 'authors'
          ? exportScholarlyAuthorsMarkdown([
              if (identity.authorRecord != null) identity.authorRecord!,
            ])
          : exportScholarlyWorksMarkdown([if (identity.workRecord != null) identity.workRecord!]);
    } else if (fmt == 'json') {
      out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
    }
    return out;
  }
  if (query.isNotEmpty) {
    final ambiguous = isAmbiguousShortAuthorName(query);
    if (ambiguous) {
      final out = <String, Object?>{'query': query, 'ambiguous': true};
      if (fmt == 'json') {
        out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
      }
      return out;
    }
    final author = lookupScholarlyAuthor(query);
    final work = lookupScholarlyWork(query, author: author?.preferredName);
    final authorWorks = author == null
        ? const <ScholarlyWorkRecord>[]
        : [
            for (final w in canonicalScholarlyWorks)
              if (w.authorId == author.id) w,
          ];
    final editions = <Json>[];
    for (final info in library.packs) {
      if (info.references == 'lexicon') continue;
      final id = ScholarlyIdentity.fromPackInfo(info);
      final matches =
          (author != null && id.authorId == author.id) || (work != null && id.workId == work.id);
      if (matches) editions.add(id.toJson());
    }
    final out = <String, Object?>{
      'query': query,
      'ambiguous': false,
      if (author != null) 'author': author.toJson(),
      if (work != null) 'work': work.toJson(),
      if (authorWorks.isNotEmpty) 'works': [for (final w in authorWorks) w.toJson()],
      if (editions.isNotEmpty) 'editions': editions,
    };
    if (fmt == 'tsv' || fmt == 'markdown') {
      final useAuthors =
          kind == 'authors' || (work == null && authorWorks.isEmpty && author != null);
      if (useAuthors) {
        final list = [?author];
        out[fmt] = fmt == 'tsv'
            ? exportScholarlyAuthorsTsv(list)
            : exportScholarlyAuthorsMarkdown(list);
      } else {
        final list = [
          ?work,
          for (final w in authorWorks)
            if (w.id != work?.id) w,
        ];
        out[fmt] = fmt == 'tsv'
            ? exportScholarlyWorksTsv(list)
            : exportScholarlyWorksMarkdown(list);
      }
    } else if (fmt == 'json') {
      out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
    }
    return out;
  }
  final out = <String, Object?>{
    'authors': [for (final author in canonicalScholarlyAuthors) author.toJson()],
    'works': [for (final work in canonicalScholarlyWorks) work.toJson()],
    'editions': [
      for (final info in library.packs)
        if (info.references != 'lexicon') ScholarlyIdentity.fromPackInfo(info).toJson(),
    ],
  };
  if (fmt == 'tsv') {
    out['tsv'] = kind == 'authors'
        ? exportScholarlyAuthorsTsv(canonicalScholarlyAuthors)
        : exportScholarlyWorksTsv(canonicalScholarlyWorks);
  } else if (fmt == 'markdown') {
    out['markdown'] = kind == 'authors'
        ? exportScholarlyAuthorsMarkdown(canonicalScholarlyAuthors)
        : exportScholarlyWorksMarkdown(canonicalScholarlyWorks);
  } else if (fmt == 'json') {
    out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
  }
  return out;
}

Future<Json> _quotations(Library library, Json a) async {
  final citing = await library.open(a['text']! as String);
  final source = await library.open(a['source']! as String);
  final minTokens = a['min_tokens'] as int? ?? 4;
  final limit = a['limit'] as int? ?? 50;
  final procFlag = (a['proclitics'] as String? ?? 'no').trim().toLowerCase();
  final stripProclitics = procFlag == 'yes' || procFlag == 'true' || procFlag == '1';
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'tsv', 'markdown', 'json'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, tsv, markdown, or json');
  }
  final found = extractQuotationCandidates(
    citing,
    source,
    minSharedTokens: minTokens,
    maxCandidates: limit,
    stripSemiticProclitics: stripProclitics,
  );
  final payload = <String, Object?>{
    'citing': citing.info.id,
    'source': source.info.id,
    'stripSemiticProclitics': stripProclitics,
    'summary': summarizeQuotationCandidates(found).toJson(),
    'candidates': [for (final c in found) c.toJson()],
  };
  if (format == 'tsv') {
    payload['tsv'] = exportQuotationCandidatesTsv(found);
  } else if (format == 'markdown') {
    payload['markdown'] = exportQuotationCandidatesMarkdown(found);
  } else if (format == 'json') {
    payload['json'] = const JsonEncoder.withIndent('  ').convert(payload);
  }
  return payload;
}

Future<Json> _shelfmarks(Library library, Json a) async {
  final raw = (a['references'] as String? ?? '').trim();
  final List<WitnessClaim> claims;
  if (raw.startsWith('[') || raw.startsWith('{')) {
    claims = parseCatalogueWitnessJson(raw);
  } else if (raw.contains('\t') && raw.contains('\n')) {
    claims = parseCatalogueWitnessTsv(raw);
  } else {
    claims = <WitnessClaim>[];
    var idx = 0;
    for (final line in raw.split(RegExp(r'[\r\n;]+'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      idx++;
      if (trimmed.contains('|')) {
        final parts = trimmed.split('|').map((s) => s.trim()).toList();
        claims.add(
          WitnessClaim(
            authority: parts[0].isEmpty ? 'input-$idx' : parts[0],
            reference: parts.length > 1 ? parts[1] : '',
            workId: parts.length > 2 ? parts[2] : '',
            author: parts.length > 3 ? parts[3] : '',
            folioRange: parts.length > 4 ? parts[4] : '',
            date: parts.length > 5 ? parts[5] : '',
          ),
        );
      } else {
        claims.add(WitnessClaim(authority: 'input-$idx', reference: trimmed));
      }
    }
  }
  final report = reconcileCatalogueExports(claims);
  final summary = summarizeReconciliation(report);
  final conflictsOnly = (a['conflicts_only'] as String? ?? 'no').trim().toLowerCase() == 'yes';
  final fmt = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'tsv', 'markdown', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "$fmt": use text, tsv, markdown, or json');
  }
  final filtered = conflictsOnly
      ? ShelfmarkReconciliationReport(
          witnesses: [
            for (final w in report.witnesses)
              if (w.hasConflicts) w,
          ],
          claimsByAuthority: report.claimsByAuthority,
          totalClaims: report.totalClaims,
        )
      : report;
  final out = <String, Object?>{...filtered.toJson(), 'summary': summary.toJson()};
  if (fmt == 'tsv') {
    out['tsv'] = exportReconciliationTsv(filtered);
  } else if (fmt == 'markdown') {
    out['markdown'] = exportReconciliationMarkdown(report, conflictsOnly: conflictsOnly);
  } else if (fmt == 'json') {
    out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
  }
  return out;
}

Future<Json> _reception(Library library, Json a) async {
  final graph = ReceptionGraph();
  final query = (a['query'] as String? ?? '').trim();
  final trace = a['trace'] == 'yes';
  final onlyReviewed = a['reviewed'] == 'yes';
  final direction = (a['direction'] as String? ?? 'all').trim().toLowerCase();
  if (!const {'all', 'base', 'derivatives', 'translations'}.contains(direction)) {
    throw UserError('Unknown direction "$direction": use all, base, derivatives, or translations');
  }
  final fmt = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'tsv', 'markdown', 'graphml', 'dot', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "$fmt": use text, tsv, markdown, graphml, dot, or json');
  }
  final relationRaw = (a['relation'] as String? ?? '').trim();
  Set<ReceptionRelationKind>? relationFilter;
  if (relationRaw.isNotEmpty) {
    final parsed = <ReceptionRelationKind>{};
    for (final raw in relationRaw.split(',')) {
      final token = raw.trim().toLowerCase();
      if (token.isEmpty) continue;
      final match = ReceptionRelationKind.values
          .where((k) => k.name.toLowerCase() == token)
          .firstOrNull;
      if (match == null) {
        throw UserError('Unknown relation "$raw"');
      }
      parsed.add(match);
    }
    if (parsed.isNotEmpty) relationFilter = parsed;
  }
  final saveScopeName = (a['save_scope'] as String? ?? '').trim();
  final termsRaw = (a['terms'] as String? ?? '').trim();
  if (query.isEmpty) {
    final links = [
      for (final l in graph.links)
        if ((!onlyReviewed || l.status == ReceptionReviewStatus.reviewed) &&
            (relationFilter == null || relationFilter.contains(l.relation)))
          l,
    ];
    final out = <String, Object?>{
      'links': [for (final l in links) l.toJson()],
    };
    if (fmt == 'tsv') {
      out['tsv'] = exportReceptionTsv(links);
    } else if (fmt == 'markdown') {
      out['markdown'] = exportReceptionMarkdown(links);
    } else if (fmt == 'graphml') {
      out['graphml'] = exportReceptionGraphMl(links);
    } else if (fmt == 'dot') {
      out['dot'] = exportReceptionDot(links);
    } else if (fmt == 'json') {
      out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
    }
    return out;
  }
  final found = graph.lookup(query, onlyReviewed: onlyReviewed);
  WorkRelationView? view;
  if (found.work != null) {
    view = graph.relationsFor(
      found.work!.id,
      installed: library.packs,
      onlyReviewed: onlyReviewed,
      relations: relationFilter,
    );
  }
  List<ReceptionLink> links;
  if (found.work != null && trace) {
    links = [
      for (final l in graph.traceFrom(found.work!.id, onlyReviewed: onlyReviewed))
        if (relationFilter == null || relationFilter.contains(l.relation)) l,
    ];
  } else if (view != null) {
    links = switch (direction) {
      'base' => [for (final n in view.baseWorks) n.link],
      'derivatives' => [for (final n in view.derivatives) n.link],
      'translations' => [for (final n in view.translations) n.link],
      _ => [
        for (final n in view.baseWorks) n.link,
        for (final n in view.derivatives) n.link,
        for (final n in view.translations) n.link,
      ],
    };
  } else {
    links = found.links;
  }
  Json? savedScopeJson;
  if (saveScopeName.isNotEmpty) {
    if (view == null) {
      throw UserError('Cannot save related scope: unknown canonical work "$query"');
    }
    final scope = view.toSearchScope(name: saveScopeName, installed: library.packs);
    if (library is SearchScopeLibrary) {
      final persisted = library.searchScopes.upsertScope(scope);
      await library.saveSearchScopes();
      savedScopeJson = {
        'scope': persisted.toJson(),
        'resolved': persisted.resolve(library.packs).toJson(),
      };
    } else {
      savedScopeJson = {'scope': scope.toJson(), 'resolved': scope.resolve(library.packs).toJson()};
    }
  }
  ReceptionTerminologyBridge? bridge;
  if (found.work != null && termsRaw.isNotEmpty) {
    if (!terminologyLoaded) await ensureTerminologyLoaded();
    final conceptQuery = termsRaw.toLowerCase() == 'yes' ? null : termsRaw;
    bridge = graph.traceTerminology(
      found.work!.id,
      TerminologyConcordance(),
      conceptQuery: conceptQuery,
      onlyReviewed: onlyReviewed,
    );
  }
  final out = <String, Object?>{
    'query': query,
    if (found.work != null) 'work': found.work!.toJson(),
    'links': [for (final l in links) l.toJson()],
    if (view != null) 'relations': view.toJson(),
    'savedScope': ?savedScopeJson,
    if (bridge != null) 'terminologyBridge': bridge.toJson(),
  };
  if (fmt == 'tsv') {
    out['tsv'] = exportReceptionTsv(links);
  } else if (fmt == 'markdown') {
    out['markdown'] = exportReceptionMarkdown(links, title: found.work?.preferredTitle ?? query);
  } else if (fmt == 'graphml') {
    out['graphml'] = exportReceptionGraphMl(links);
  } else if (fmt == 'dot') {
    out['dot'] = exportReceptionDot(links);
  } else if (fmt == 'json') {
    out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
  }
  return out;
}

Future<Json> _diplomaticSync(Library library, Json a) async {
  final fmt = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'tsv', 'markdown', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "$fmt": use text, tsv, markdown, or json');
  }
  final pack = await library.open(a['text'] as String);
  final ref = (a['ref'] as String? ?? '').trim();
  final folio = (a['folio'] as String? ?? '').trim();
  final scan = a['scan'] as int?;
  if (ref.isNotEmpty && (folio.isNotEmpty || scan != null)) {
    throw UserError('Set a passage reference or a physical page selector');
  }
  if (scan != null && scan < 1) throw UserError('The scan number must be positive');
  final limit = (a['limit'] as int? ?? 5).clamp(1, 50);
  final rulesSpec = (a['rules'] as String? ?? '').trim().toLowerCase();
  final includeSummary = a['summary'] == 'yes';
  final (reviewedRules, expansionSource) = switch (rulesSpec) {
    '' => (const <AbbreviationRule>[], ''),
    'early-print' => (
      reviewedEarlyPrintExpansionRules(),
      'CrispFolio reviewed early-print register',
    ),
    'medieval' => (reviewedMedievalExpansionRules(), 'CrispFolio reviewed medieval Latin register'),
    _ => throw UserError('Unknown rules "$rulesSpec": use early-print or medieval'),
  };
  final List<DiplomaticPageSync> pages;
  if (ref.isNotEmpty) {
    final resolved = pack.resolve(ref);
    if (resolved.isNotEmpty) {
      pages = [
        synchronizeDiplomaticPassages(
          pack,
          resolved.first,
          resolved.last,
          reviewedRules: reviewedRules,
          expansionSource: expansionSource,
        ),
      ];
    } else {
      pages = synchronizeDiplomaticPages(
        pack,
        reviewedRules: reviewedRules,
        expansionSource: expansionSource,
        folio: ref,
        limit: limit,
      );
    }
  } else {
    pages = synchronizeDiplomaticPages(
      pack,
      reviewedRules: reviewedRules,
      expansionSource: expansionSource,
      folio: folio.isEmpty ? null : folio,
      scanNumber: scan,
      limit: limit,
    );
  }
  final out = <String, Object?>{
    'editionId': pack.info.id,
    if (includeSummary) 'summary': summarizeDiplomaticSync(pages).toJson(),
    'pages': [for (final p in pages) p.toJson()],
  };
  if (fmt == 'tsv') {
    out['tsv'] = exportDiplomaticSyncTsv(pages);
  } else if (fmt == 'markdown') {
    out['markdown'] = exportDiplomaticSyncMarkdown(pages);
  } else if (fmt == 'json') {
    out['jsonText'] = const JsonEncoder.withIndent('  ').convert(out);
  }
  return out;
}

Future<Json> _apparatus(Library library, Json a) async {
  final textSpec = (a['text'] as String? ?? '').trim();
  final ref = (a['ref'] as String? ?? '').trim();
  final kindSpec = (a['kind'] as String? ?? '').trim().toLowerCase();
  final witnessSpec = (a['witness'] as String? ?? '').trim();
  final overlappingFlag = (a['overlapping'] as String? ?? 'no').trim().toLowerCase();
  final onlyOverlapping =
      overlappingFlag == 'yes' || overlappingFlag == 'true' || overlappingFlag == '1';
  final uncertainMode = (a['uncertain'] as String? ?? 'include').trim().toLowerCase();
  final agreementFlag = (a['agreement'] as String? ?? 'no').trim().toLowerCase();
  final agreementMode = agreementFlag == 'yes' || agreementFlag == 'true' || agreementFlag == '1';
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  if (agreementMode) {
    final ids = [
      for (final id in textSpec.split(','))
        if (id.trim().isNotEmpty) id.trim(),
    ];
    if (ids.length < 2) {
      throw UserError(
        'Witness agreement needs at least two comma-separated edition IDs: '
        'folio apparatus --text=id1,id2 --agreement=yes',
      );
    }
    final packs = <Pack>[for (final id in ids) await library.open(id)];
    final pairs = witnessAgreementMatrix(packs);
    final payload = {
      'witnesses': ids,
      'agreement': [for (final p in pairs) p.toJson()],
    };
    if (format == 'tsv') {
      return {...payload, 'tsv': exportWitnessAgreementTsv(pairs)};
    }
    if (format == 'markdown') {
      return {...payload, 'markdown': exportWitnessAgreementMarkdown(pairs)};
    }
    if (format == 'json') {
      return {...payload, 'json': const JsonEncoder.withIndent('  ').convert(payload)};
    }
    return payload;
  }

  final kindByName = {for (final k in VariantKind.values) k.name: k};
  final kinds = <VariantKind>{};
  if (kindSpec.isNotEmpty) {
    for (final raw in kindSpec.split(',')) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final k = kindByName[name];
      if (k == null) {
        throw UserError(
          'Unknown apparatus variant kind "$name" (expected: ${kindByName.keys.join(', ')})',
        );
      }
      kinds.add(k);
    }
  }
  final witnesses = <String>{
    for (final w in witnessSpec.split(','))
      if (w.trim().isNotEmpty) w.trim(),
  };
  final includeUncertain = uncertainMode != 'exclude';
  final onlyUncertain = uncertainMode == 'only';

  final pack = await library.open(textSpec);
  final summary = summarizeApparatus(pack);
  final passageIndices = ref.isEmpty
      ? [for (var p = 0; p < pack.passageCount; p++) p]
      : pack.resolve(ref);
  if (ref.isNotEmpty && passageIndices.isEmpty) {
    throw UserError('Passage reference "$ref" not found in ${pack.info.id}');
  }

  final passageRows = <Json>[];
  final singlePassage = passageIndices.length == 1 ? passageIndices.first : null;
  final canUseDirectExport =
      includeUncertain && !onlyUncertain && (ref.isEmpty || singlePassage != null);

  for (final p in passageIndices) {
    final entries = filterApparatus(
      extractApparatus(pack, p),
      kinds: kinds.isEmpty ? null : kinds,
      witnesses: witnesses.isEmpty ? null : witnesses,
      includeUncertain: includeUncertain,
      onlyUncertain: onlyUncertain,
      onlyOverlapping: onlyOverlapping,
    );
    if (entries.isEmpty) continue;
    passageRows.add({
      'ref': pack.refs[p],
      'entries': [
        for (final e in entries) {...e.toJson(), 'formatted': formatCriticalApparatusEntry(e)},
      ],
    });
  }

  final payload = <String, Object?>{
    'editionId': pack.info.id,
    'summary': summary.toJson(),
    'passages': passageRows,
  };

  if (format == 'tsv') {
    if (canUseDirectExport) {
      payload['tsv'] = exportApparatusTsv(
        pack,
        passage: ref.isEmpty ? null : singlePassage,
        kinds: kinds.isEmpty ? null : kinds,
        witnesses: witnesses.isEmpty ? null : witnesses,
        onlyOverlapping: onlyOverlapping,
      );
    } else {
      String cell(String s) => s.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
      final out = StringBuffer(
        'ref\tkind\tstart\tend\tlemma\treading\twitnesses\tcertainty\tfolio\tcanvas\tnote\n',
      );
      for (final p in passageRows) {
        final pRef = p['ref'] as String;
        for (final e in (p['entries'] as List).cast<Json>()) {
          final anchor = e['anchor'] as Json? ?? const {};
          out.writeln(
            [
              cell(pRef),
              cell(e['kind'] as String? ?? ''),
              '${e['start']}',
              '${e['end']}',
              cell(e['lemma'] as String? ?? ''),
              cell(e['reading'] as String? ?? ''),
              cell(((e['witnesses'] as List?) ?? const []).join(' ')),
              cell(e['certainty'] as String? ?? ''),
              cell(anchor['citation'] as String? ?? ''),
              cell(anchor['canvas'] as String? ?? ''),
              cell(e['note'] as String? ?? ''),
            ].join('\t'),
          );
        }
      }
      payload['tsv'] = out.toString();
    }
  } else if (format == 'markdown') {
    if (canUseDirectExport) {
      payload['markdown'] = exportApparatusMarkdown(
        pack,
        passage: ref.isEmpty ? null : singlePassage,
        kinds: kinds.isEmpty ? null : kinds,
        witnesses: witnesses.isEmpty ? null : witnesses,
        onlyOverlapping: onlyOverlapping,
      );
    } else {
      final out = StringBuffer();
      for (final p in passageRows) {
        out.writeln('### ${p['ref']}');
        for (final e in (p['entries'] as List).cast<Json>()) {
          out.writeln('- ${e['formatted']}');
        }
        out.writeln();
      }
      payload['markdown'] = out.toString();
    }
  } else if (format == 'json') {
    payload['json'] = const JsonEncoder.withIndent('  ').convert(payload);
  }
  return payload;
}

Future<Json> _historicalDict(Library library, Json a) async {
  final query = (a['query'] as String? ?? '').trim();
  final textId = (a['text'] as String? ?? '').trim();
  final sourceLang = (a['language'] as String? ?? '').trim();
  final targetLang = (a['target_language'] as String? ?? '').trim();
  final citationsProse = (a['citations'] as String? ?? '').trim();
  final limit = (a['limit'] as int? ?? 20).clamp(1, 100);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final entryRecords = <HistoricalDictionaryEntry>[];
  if (textId.isNotEmpty) {
    final pack = await library.open(textId);
    entryRecords.addAll(extractHistoricalDictionaryEntries(pack, query, limit: limit));
  } else if (query.isNotEmpty) {
    for (final info in library.packs) {
      if (info.references != 'lexicon' || entryRecords.length >= limit) continue;
      if (sourceLang.isNotEmpty && !servesLanguage(info.language, sourceLang)) continue;
      final pack = await library.open(info.id);
      entryRecords.addAll(
        extractHistoricalDictionaryEntries(pack, query, limit: limit - entryRecords.length),
      );
    }
  }
  final entries = [for (final e in entryRecords) e.toJson()];
  final parsedCitations = extractInlineDictionaryCitations(citationsProse);
  final extractedCitations = <Json>[
    for (final c in parsedCitations)
      {...c.toJson(), if (resolveCitationWorkId(c) case final String wid) 'canonicalWorkId': wid},
  ];
  final filteredDicts = lookupHistoricalDictionaries(
    query: query.isEmpty || entries.isNotEmpty ? null : query,
    sourceLanguage: sourceLang,
    targetLanguage: targetLang,
  );
  final activeDicts = filteredDicts.isNotEmpty || sourceLang.isNotEmpty || targetLang.isNotEmpty
      ? filteredDicts
      : historicalDictionaryRegister;
  final dicts = [for (final d in activeDicts) d.toJson()];
  final payload = <String, Object?>{
    if (query.isNotEmpty) 'query': query,
    if (extractedCitations.isNotEmpty) 'extractedCitations': extractedCitations,
    'entries': entries,
    'dictionaries': dicts,
  };
  if (format == 'tsv') {
    payload['tsv'] = citationsProse.isNotEmpty
        ? exportResolvedCitationsTsv(parsedCitations)
        : entryRecords.isNotEmpty
        ? exportHistoricalDictionaryEntriesTsv(entryRecords)
        : exportHistoricalDictionariesTsv(activeDicts);
  } else if (format == 'markdown') {
    payload['markdown'] = citationsProse.isNotEmpty
        ? exportResolvedCitationsMarkdown(parsedCitations)
        : entryRecords.isNotEmpty
        ? exportHistoricalDictionaryEntriesMarkdown(entryRecords)
        : exportHistoricalDictionariesMarkdown(activeDicts);
  } else if (format == 'json') {
    payload['json'] = const JsonEncoder.withIndent('  ').convert(payload);
  }
  return payload;
}

Future<Json> _topics(Library library, Json a) async {
  final textId = (a['text'] as String? ?? '').trim();
  final ref = (a['ref'] as String? ?? '').trim();
  final query = (a['query'] as String? ?? '').trim().toLowerCase();
  if (textId.isNotEmpty && ref.isNotEmpty) {
    final pack = await library.open(textId);
    final resolved = pack.resolve(ref);
    final matches = resolved.isEmpty
        ? const <PassageTopicMatch>[]
        : topicsForPassage(pack, resolved.first);
    return {
      'editionId': pack.info.id,
      'ref': ref,
      'matches': [for (final m in matches) m.toJson()],
    };
  }
  final filtered = query.isEmpty
      ? thematicDossiers
      : [
          for (final d in thematicDossiers)
            if (d.id.toLowerCase().contains(query) || d.title.toLowerCase().contains(query)) d,
        ];
  return {
    'topics': [for (final d in filtered) d.toJson()],
  };
}

Future<Json> _alignmentExport(Library library, Json a) async {
  final source = await library.open(a['text'] as String);
  final target = await library.open(a['target'] as String);
  final limit = (a['limit'] as int? ?? 50).clamp(1, 5000);
  final doc = AlignmentExchangeDocument.extractWordLinks(source, target, maxPassages: limit);
  return {
    ...doc.toJson(),
    'manyToManyCount': doc.manyToManyCount,
    'unalignedCount': doc.unalignedCount,
    'readerEditedCount': doc.readerEditedCount,
  };
}

Future<Json> _lxx(Library library, Json a) async {
  final hebrewId = (a['hebrew'] as String? ?? '').trim();
  final greekId = (a['greek'] as String? ?? '').trim();
  final query = (a['query'] as String? ?? '').trim();
  if (hebrewId.isNotEmpty || greekId.isNotEmpty || query.isNotEmpty) {
    if (hebrewId.isEmpty || greekId.isEmpty || query.isEmpty) {
      throw UserError(
        'Lexical correspondence lookup requires hebrew, greek, and query '
        '(or pass only book to list MT ↔ LXX structural divergences).',
      );
    }
    final hebrew = await library.open(hebrewId);
    final greek = await library.open(greekId);
    final dirRaw = (a['direction'] as String? ?? 'he_to_grc').trim().toLowerCase();
    final direction = switch (dirRaw) {
      'he_to_grc' || 'hebrew_to_greek' => SeptuagintDirection.hebrewToGreek,
      'grc_to_he' || 'greek_to_hebrew' => SeptuagintDirection.greekToHebrew,
      _ => throw UserError('Unknown direction "$dirRaw": use he_to_grc or grc_to_he'),
    };
    final cooc = (a['cooccurrence'] as String? ?? 'yes').trim().toLowerCase() != 'no';
    final limit = (a['limit'] as int? ?? 10).clamp(1, 100);
    final result = extractSeptuagintCorrespondences(
      hebrew: hebrew,
      greek: greek,
      query: query,
      direction: direction,
      allowVerseCooccurrenceFallback: cooc,
      maxAttestationsPerRendering: limit,
    );
    return result.toJson();
  }
  final book = (a['book'] as String? ?? '').trim();
  final isLxx = (a['lxx_ref'] as String? ?? 'no').trim().toLowerCase() == 'yes';
  final divs = book.isEmpty
      ? septuagintDivergences
      : septuagintDivergencesForRef(book, isLxx: isLxx);
  return {
    if (book.isNotEmpty) 'book': book,
    'isLxx': isLxx,
    'divergences': [for (final d in divs) d.toJson()],
  };
}

Future<Json> _dependence(Library library, Json a) async {
  final queries = [
    for (final q in (a['query'] as String? ?? '').split(','))
      if (q.trim().isNotEmpty) q.trim(),
  ];
  if (queries.isEmpty) {
    throw UserError('Specify at least one lemma or word in query.');
  }
  Future<List<Pack>> loadIds(String? raw) async {
    final ids = [
      for (final id in (raw ?? '').split(','))
        if (id.trim().isNotEmpty) id.trim(),
    ];
    if (ids.isEmpty) {
      return [for (final info in library.packs) await library.open(info.id)];
    }
    return [for (final id in ids) await library.open(id)];
  }

  final citing = await loadIds(a['text'] as String?);
  final sources = await loadIds(a['source'] as String?);
  final matchAll = (a['match_all'] as String? ?? 'no').trim().toLowerCase() == 'yes';
  final minTokens = (a['min_tokens'] as int? ?? 4).clamp(2, 20);
  final minLemmas = (a['min_lemmas'] as int? ?? 3).clamp(2, 20);
  final limit = (a['limit'] as int? ?? 25).clamp(1, 200);
  final result = searchLemmaQuotationsAndParaphrases(
    citingEditions: citing,
    sourceEditions: sources,
    queries: queries,
    matchAllQueries: matchAll,
    minQuotationTokens: minTokens,
    minParaphraseLemmas: minLemmas,
    maxHitsPerEdition: limit,
    maxQuotationsPerPair: limit,
    maxParaphrasesPerPair: limit,
  );
  return result.toJson();
}

Future<Json> _marksEvidence(Library library, Json a) async {
  final textId = (a['text'] as String? ?? '').trim();
  if (textId.isNotEmpty) {
    final pack = await library.open(textId);
    final metrics = measureDiacriticEvidence(pack);
    return {'editionId': pack.info.id, 'language': pack.info.language, 'metrics': metrics.toJson()};
  }
  final transRaw = (a['transcription'] as String? ?? '').trim().toLowerCase();
  final transcription = transRaw.isEmpty
      ? null
      : switch (transRaw) {
          'ocr' => TranscriptionKind.ocr,
          'diplomatic' => TranscriptionKind.diplomatic,
          'critical' => TranscriptionKind.critical,
          'manual' => TranscriptionKind.manual,
          _ => throw UserError(
            'Unknown transcription "$transRaw": use ocr, diplomatic, critical, or manual',
          ),
        };
  final filter = CatalogueEvidenceFilter(
    language: (a['language'] as String?)?.trim(),
    authorQuery: (a['author'] as String?)?.trim(),
    genre: (a['genre'] as String?)?.trim(),
    centuryMin: a['century_min'] as int?,
    centuryMax: a['century_max'] as int?,
    transcription: transcription,
  );
  final matched = filterCatalogueEvidence(library.packs, filter);
  return {
    'editions': [
      for (final info in matched)
        {
          'id': info.id,
          'title': info.title,
          'author': info.author ?? '',
          'language': info.language,
          'genre': inferGenre(info),
          'century': inferCentury(info),
          'transcription': inferTranscriptionKind(info).name,
          'licence': info.licence.id,
        },
    ],
  };
}

List<PackInfo> _permittedPacks(Library library) => isMcpStoreMode()
    ? [
        for (final p in library.packs)
          if (p.licence.availableInCorpus(forStore: true)) p,
      ]
    : library.packs;

bool _isLocalFilesystemPath(String value) =>
    value.startsWith('file://') ||
    value.startsWith('/') ||
    RegExp(r'^[A-Za-z]:[\\/]').hasMatch(value);

Future<Json> _citation(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  if (isMcpStoreMode() && !pack.info.licence.availableInCorpus(forStore: true)) {
    throw UserError(
      'Edition "${pack.info.id}" is not permitted in store/MCP scope (${pack.info.licence.id}).',
    );
  }
  final startRef = (a['ref'] as String? ?? '').trim();
  final endRef = (a['end_ref'] as String? ?? '').trim();
  final startMatches = pack.resolve(startRef);
  if (startMatches.isEmpty) {
    throw UserError('No passage "$startRef" in ${pack.info.id}');
  }
  final first = startMatches.first;
  var last = startMatches.last;
  if (endRef.isNotEmpty) {
    final endMatches = pack.resolve(endRef);
    if (endMatches.isEmpty) {
      throw UserError('No passage "$endRef" in ${pack.info.id}');
    }
    last = endMatches.last;
    if (last < first) {
      throw UserError('Ending reference "$endRef" precedes "$startRef"');
    }
  }
  final styleRaw = (a['style'] as String? ?? 'all').trim().toLowerCase();
  final selectedStyle = switch (styleRaw) {
    '' || 'all' => null,
    'chicago_note' => 'chicagoNote',
    'chicago_bibliography' => 'chicagoBibliography',
    'mla_in_text' => 'mlaInText',
    'mla_works_cited' => 'mlaWorksCited',
    _ => throw UserError(
      'Unknown style "$styleRaw": use all, chicago_note, chicago_bibliography, '
      'mla_in_text, or mla_works_cited',
    ),
  };
  final nativeTitle = (a['native_title'] as String?)?.trim();
  final transliteratedTitle = (a['transliterated_title'] as String?)?.trim();
  final citation = EditionCitation.passages(pack, first, last);
  final out = <String, Object?>{
    ...citation.toJson(
      nativeTitle: (nativeTitle == null || nativeTitle.isEmpty) ? null : nativeTitle,
      transliteratedTitle: (transliteratedTitle == null || transliteratedTitle.isEmpty)
          ? null
          : transliteratedTitle,
    ),
    'selectedStyle': ?selectedStyle,
  };
  if (isMcpRequest() &&
      out['source'] is String &&
      _isLocalFilesystemPath(out['source'] as String)) {
    out.remove('source');
  }
  return out;
}

List<String> _csvList(Object? raw) => [
  if (raw is String && raw.trim().isNotEmpty)
    for (final s in raw.split(','))
      if (s.trim().isNotEmpty) s.trim(),
];

SearchScope _buildScopeFromArgs(Library library, Json a, {required String name}) {
  final permitted = _permittedPacks(library);
  final editions = _csvList(a['editions']);
  final excluded = _csvList(a['excluded']);
  final facets = SearchScopeFacets(
    languages: _csvList(a['languages']),
    authors: _csvList(a['authors']),
    licences: _csvList(a['licences']),
    sources: _csvList(a['sources']),
    titleContains: a['title_contains'] as String?,
    requireLemmas: (a['require_lemmas'] as String? ?? 'no').trim().toLowerCase() == 'yes',
  );
  if (editions.isEmpty && facets.isEmpty) {
    throw UserError('Specify at least one edition ID or facet filter (languages, authors, etc.)');
  }
  return SearchScope(
    id: SearchScope.slugFor(name),
    name: name,
    editionIds: editions,
    excludedIds: excluded,
    facets: facets,
    pinnedRevisions: SearchScope.snapshotRevisions(editions, permitted),
  );
}

/// Resolves a `scope:<id|name|facet-expr>` reference against [library].
ResolvedSearchScope _resolveScopeSpec(Library library, String rawSpec) {
  final permitted = _permittedPacks(library);
  final body = rawSpec.substring('scope:'.length).trim();
  if (body.isEmpty) {
    throw UserError('Specify a scope name or facet expression after "scope:"');
  }
  if (library is SearchScopeLibrary) {
    final saved = library.searchScopes.scopeById(body) ?? library.searchScopes.scopeByName(body);
    if (saved != null) return saved.resolve(permitted);
  }
  if (body.contains(':')) {
    final inline = SearchScopeStore.parseInlineExpression(body, name: body);
    return inline.resolve(permitted);
  }
  throw UserError('No saved search scope "$body"');
}

const _privateHistoryScopeActions = {
  'history',
  'clear_history',
  'pause_history',
  'resume_history',
  'star',
};

Future<Json> _searchScopes(Library library, Json a) async {
  final action = (a['action'] as String? ?? 'list').trim().toLowerCase();
  if (isMcpRequest() &&
      !isMcpPrivateHistoryAllowed() &&
      _privateHistoryScopeActions.contains(action)) {
    throw UserError(
      'Private local search history is not exposed over MCP; only permitted scope metadata is shared.',
    );
  }
  final permitted = _permittedPacks(library);
  final store = library is SearchScopeLibrary ? library.searchScopes : SearchScopeStore();
  Future<void> persist() async {
    if (library is SearchScopeLibrary) await library.saveSearchScopes();
  }

  switch (action) {
    case 'list':
      return {
        if (!isMcpRequest() || isMcpPrivateHistoryAllowed()) 'historyEnabled': store.historyEnabled,
        'scopes': [
          for (final s in store.scopes) ...[
            {...s.toJson(), ...s.resolve(permitted).toJson()},
          ],
        ],
      };

    case 'save':
      final name = (a['name'] as String? ?? '').trim();
      if (name.isEmpty) throw UserError('Missing "name" for saving a search scope');
      final scope = store.upsertScope(_buildScopeFromArgs(library, a, name: name));
      await persist();
      final resolved = scope.resolve(permitted);
      return {'scope': scope.toJson(), 'resolved': resolved.toJson()};

    case 'delete':
      final name = (a['name'] as String? ?? '').trim();
      if (name.isEmpty) throw UserError('Missing "name" for deleting a search scope');
      final existing = store.scopeById(name) ?? store.scopeByName(name);
      if (existing == null) throw UserError('No saved search scope "$name"');
      store.deleteScope(existing.id);
      await persist();
      return {
        'deleted': existing.id,
        'scopes': [for (final s in store.scopes) s.toJson()],
      };

    case 'preview':
      final name = (a['name'] as String? ?? '').trim();
      final hasExplicitSpec =
          _csvList(a['editions']).isNotEmpty ||
          _csvList(a['languages']).isNotEmpty ||
          _csvList(a['authors']).isNotEmpty ||
          _csvList(a['licences']).isNotEmpty ||
          _csvList(a['sources']).isNotEmpty ||
          ((a['title_contains'] as String? ?? '').trim().isNotEmpty) ||
          (a['require_lemmas'] as String? ?? 'no').trim().toLowerCase() == 'yes';
      final SearchScope scope;
      if (hasExplicitSpec) {
        scope = _buildScopeFromArgs(library, a, name: name.isEmpty ? 'preview' : name);
      } else if (name.isNotEmpty) {
        final existing = store.scopeById(name) ?? store.scopeByName(name);
        if (existing == null) throw UserError('No saved search scope "$name"');
        scope = existing;
      } else {
        throw UserError('Specify "name" of a saved scope or facet/edition filters to preview');
      }
      final resolved = scope.resolve(permitted);
      return {'scope': scope.toJson(), 'resolved': resolved.toJson()};

    case 'history':
      return {
        'historyEnabled': store.historyEnabled,
        'savedQueries': [for (final q in store.savedQueries) q.toJson()],
        'recentQueries': [for (final q in store.recentQueries) q.toJson()],
      };

    case 'clear_history':
      store.clearRecent();
      await persist();
      return {
        'historyEnabled': store.historyEnabled,
        'savedQueries': [for (final q in store.savedQueries) q.toJson()],
        'recentQueries': const <Json>[],
      };

    case 'pause_history':
      store.setHistoryEnabled(false);
      await persist();
      return {
        'historyEnabled': false,
        'savedQueries': [for (final q in store.savedQueries) q.toJson()],
        'recentQueries': [for (final q in store.recentQueries) q.toJson()],
      };

    case 'resume_history':
      store.setHistoryEnabled(true);
      await persist();
      return {
        'historyEnabled': true,
        'savedQueries': [for (final q in store.savedQueries) q.toJson()],
        'recentQueries': [for (final q in store.recentQueries) q.toJson()],
      };

    case 'star':
      final queryText = (a['query'] as String? ?? '').trim();
      if (queryText.isEmpty) throw UserError('Missing "query" for action=star');
      final scopeName = (a['name'] as String? ?? '').trim();
      final scope = scopeName.isEmpty
          ? null
          : (store.scopeById(scopeName) ?? store.scopeByName(scopeName));
      if (scopeName.isNotEmpty && scope == null) {
        throw UserError('No saved search scope "$scopeName"');
      }
      final entry = store.saveStarredQuery(
        query: queryText,
        scopeId: scope?.id,
        scopeName: scope?.name,
        label: a['label'] as String?,
      );
      await persist();
      return {
        'historyEnabled': store.historyEnabled,
        'starred': entry.toJson(),
        'savedQueries': [for (final q in store.savedQueries) q.toJson()],
        'recentQueries': [for (final q in store.recentQueries) q.toJson()],
      };

    default:
      throw UserError(
        'Unknown scopes action "$action": use list, save, delete, preview, history, '
        'clear_history, pause_history, resume_history, or star',
      );
  }
}

Future<Json> _arabicNames(Library library, Json a) async {
  final modeRaw = (a['mode'] as String? ?? 'loose').trim().toLowerCase();
  final mode = switch (modeRaw) {
    '' || 'loose' => ArabicNameMatchMode.loose,
    'strict' => ArabicNameMatchMode.strict,
    _ => throw UserError('Unknown mode "$modeRaw": use loose or strict'),
  };
  final eraRaw = (a['era'] as String? ?? 'ce').trim().toLowerCase();
  final era = switch (eraRaw) {
    '' || 'ce' => HistoricalDateEra.ce,
    'ah' => HistoricalDateEra.ah,
    _ => throw UserError('Unknown era "$eraRaw": use ce or ah'),
  };
  final deathFrom = a['death_from'] as int?;
  final deathThrough = a['death_through'] as int?;
  HistoricalDateBounds? deathBounds;
  if (deathFrom != null || deathThrough != null) {
    try {
      deathBounds = HistoricalDateBounds.fromYears(
        from: deathFrom == null ? null : HistoricalYear(deathFrom, era),
        through: deathThrough == null ? null : HistoricalYear(deathThrough, era),
      );
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
  }
  final query = ArabicNameQuery(
    freeText: a['query'] as String?,
    kunya: a['kunya'] as String?,
    ism: a['ism'] as String?,
    nasab: a['nasab'] as String?,
    laqab: a['laqab'] as String?,
    nisba: a['nisba'] as String?,
    alias: a['alias'] as String?,
    mode: mode,
    deathBounds: deathBounds,
  );
  if (query.isEmpty) {
    throw UserError(
      'Specify query or at least one name component (kunya, ism, nasab, laqab, nisba, alias)',
    );
  }
  final profiles = [...buildPilotArabicNameProfiles()];
  final textId = (a['text'] as String? ?? '').trim();
  if (textId.isNotEmpty) {
    final pack = await library.open(textId);
    profiles.addAll(ArabicNameDirectory.profilesFromPack(pack));
  }
  final dir = ArabicNameDirectory(profiles: profiles);
  final matches = dir.search(query);
  return {
    'mode': mode.name,
    'parsedComponents': {for (final e in query.effectiveComponents().entries) e.key.name: e.value},
    'matches': [for (final m in matches) m.toJson()],
    'evidenceNotice': ArabicNameMatch.nonVerdictNotice,
  };
}

Future<Json> _searchExport(Library library, Json a) async {
  final rawText = (a['text'] as String).trim();
  final rawQuery = (a['query'] as String).trim();
  if (rawQuery.isEmpty) throw UserError('Missing "query"');
  final format = (a['format'] as String? ?? 'tsv').trim().toLowerCase();
  if (!const {'tsv', 'json', 'xlsx_base64'}.contains(format)) {
    throw UserError('Unknown format "$format": use tsv, json, or xlsx_base64');
  }
  final limit = (a['limit'] as int? ?? 200).clamp(1, 2000);
  final contextTokens = (a['context'] as int? ?? 8).clamp(0, 30);
  final cliticAware = (a['clitic_aware'] as String? ?? 'no').trim().toLowerCase() == 'yes';

  final effectiveQuery = cliticAware && !rawQuery.contains(':') && !rawQuery.contains('"')
      ? GuidedQuerySpec(
          terms: [
            for (final tok in rawQuery.split(RegExp(r'\s+')))
              if (tok.isNotEmpty) GuidedQueryTerm(alternatives: [tok], cliticAware: true),
          ],
        ).buildQueryString()
      : rawQuery;

  final Query query;
  try {
    query = Query.parse(effectiveQuery);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }

  final List<String> ids;
  String? scopeSummary;
  final warnings = <String>[];
  if (rawText.startsWith('scope:')) {
    final resolved = _resolveScopeSpec(library, rawText);
    ids = resolved.matchedIds;
    scopeSummary = '${resolved.scope.name} (${resolved.scope.id})';
    if (resolved.missingIds.isNotEmpty) {
      warnings.add('Missing scope edition(s): ${resolved.missingIds.join(', ')}');
    }
  } else {
    final wanted = rawText.split(',').map((t) => t.trim()).toList();
    ids = wanted.contains('all')
        ? _readable(library)
        : [for (final w in wanted) ...await _installedTexts(library, w)];
    scopeSummary = wanted.contains('all') ? 'All installed texts' : ids.join(', ');
  }

  final results = <(Pack, List<Hit>)>[];
  for (final id in ids) {
    final pack = await openOnce(library, id);
    final missingLayers = [
      for (final l in query.layers)
        if (!pack.queryLayers.contains(l)) l,
    ];
    if (missingLayers.isNotEmpty) {
      warnings.add('Skipped $id: missing layer(s) ${missingLayers.join(', ')}');
      continue;
    }
    final hits = query.run(pack);
    if (hits.isNotEmpty) results.add((pack, hits));
  }

  final bundle = buildSearchResultExport(
    results,
    query: effectiveQuery,
    maxRows: limit,
    contextTokens: contextTokens,
    scopeSummary: scopeSummary,
    warnings: warnings,
  );
  return {
    'format': format,
    ...bundle.toJson(),
    if (format == 'tsv') 'tsv': exportSearchResultsTsv(bundle),
    if (format == 'xlsx_base64') 'xlsxBase64': base64Encode(exportSearchResultsXlsx(bundle)),
  };
}

List<VariantQueryTerm> _parseVariantSlots(
  String raw, {
  required VariantTermLayer layer,
  required VariantTermRequirement requirement,
  required bool cliticAware,
}) => [
  for (final slot in raw.split(';'))
    if (slot.trim().isNotEmpty)
      VariantQueryTerm(
        alternatives: [
          for (final alt in slot.split('|'))
            if (alt.trim().isNotEmpty) alt.trim(),
        ],
        layer: layer,
        requirement: requirement,
        cliticAware: cliticAware,
      ),
];

Future<Json> _variantPassages(Library library, Json a) async {
  final rawText = (a['text'] as String).trim();
  final reqRaw = (a['required'] as String? ?? '').trim();
  final optRaw = (a['optional'] as String? ?? '').trim();
  if (reqRaw.isEmpty && optRaw.isEmpty) {
    throw UserError('Specify at least one term in "required" or "optional"');
  }
  final layerRaw = (a['layer'] as String? ?? 'surface').trim().toLowerCase();
  final layer = switch (layerRaw) {
    '' || 'surface' => VariantTermLayer.surface,
    'lemma' => VariantTermLayer.lemma,
    'root' => VariantTermLayer.root,
    _ => throw UserError('Unknown layer "$layerRaw": use surface, lemma, or root'),
  };
  final orderRaw = (a['order'] as String? ?? 'unordered').trim().toLowerCase();
  final order = switch (orderRaw) {
    '' || 'unordered' => VariantOrderConstraint.unordered,
    'ordered' => VariantOrderConstraint.ordered,
    _ => throw UserError('Unknown order "$orderRaw": use unordered or ordered'),
  };
  final minCovPct = (a['min_coverage'] as int? ?? 60).clamp(0, 100);
  final window = (a['window'] as int? ?? 25).clamp(1, 200);
  final limit = (a['limit'] as int? ?? 20).clamp(1, 200);
  final cliticAware = (a['clitic_aware'] as String? ?? 'yes').trim().toLowerCase() == 'yes';
  final crossPassage = (a['cross_passage'] as String? ?? 'no').trim().toLowerCase() == 'yes';

  final terms = [
    ..._parseVariantSlots(
      reqRaw,
      layer: layer,
      requirement: VariantTermRequirement.required,
      cliticAware: cliticAware,
    ),
    ..._parseVariantSlots(
      optRaw,
      layer: layer,
      requirement: VariantTermRequirement.optional,
      cliticAware: cliticAware,
    ),
  ];
  if (terms.isEmpty) {
    throw UserError('Specify at least one non-empty term in "required" or "optional"');
  }

  final List<String> ids;
  if (rawText.startsWith('scope:')) {
    ids = _resolveScopeSpec(library, rawText).matchedIds;
  } else {
    final wanted = rawText.split(',').map((t) => t.trim()).toList();
    ids = wanted.contains('all')
        ? _readable(library)
        : [for (final w in wanted) ...await _installedTexts(library, w)];
  }
  final packs = <Pack>[for (final id in ids) await openOnce(library, id)];
  final report = searchVariantPassages(
    packs,
    VariantPassageQuery(
      terms: terms,
      minCoverage: minCovPct / 100.0,
      windowTokens: window,
      order: order,
      allowCrossPassage: crossPassage,
      limit: limit,
    ),
  );
  return report.toJson();
}

Future<Json> _dossier(Library library, Json a) async {
  final textId = (a['text'] as String? ?? '').trim();
  final authorQuery = (a['author'] as String? ?? '').trim();
  if (textId.isEmpty && authorQuery.isEmpty) {
    throw UserError('Specify "text" and/or "author": folio dossier --text=<id> --author=<name>');
  }

  final forStore = isMcpStoreMode();
  EditionDossier? editionDossier;
  String? resolvedAuthor = authorQuery.isEmpty ? null : authorQuery;

  if (textId.isNotEmpty) {
    final pack = await openOnce(library, textId);
    editionDossier = buildEditionDossier(
      pack.info,
      pack: pack,
      forStore: forStore,
      includeLocalPack: !isMcpRequest(),
    );
    if (resolvedAuthor == null && (pack.info.author?.trim().isNotEmpty ?? false)) {
      resolvedAuthor = pack.info.author!.trim();
    }
  }

  AuthorDossier? authorDossier;
  if (resolvedAuthor != null && resolvedAuthor.isNotEmpty) {
    final targetRecord = isAmbiguousShortAuthorName(resolvedAuthor)
        ? null
        : lookupScholarlyAuthor(resolvedAuthor);
    final targetKey = plainName(resolvedAuthor);
    final matchingInfos = <PackInfo>[];
    final opened = <String, Pack>{};
    for (final info in library.packs) {
      final rawAuthor = (info.author ?? '').trim();
      if (rawAuthor.isEmpty) continue;
      final rec = isAmbiguousShortAuthorName(rawAuthor) ? null : lookupScholarlyAuthor(rawAuthor);
      final matches =
          (targetRecord != null && rec != null && rec.id == targetRecord.id) ||
          plainName(rawAuthor) == targetKey;
      if (!matches) continue;
      matchingInfos.add(info);
      opened[info.id] = await openOnce(library, info.id);
    }
    authorDossier = buildAuthorDossier(
      authorName: resolvedAuthor,
      editions: matchingInfos,
      installedPacks: opened,
      forStore: forStore,
    );
  }

  return {
    if (editionDossier != null) 'editionDossier': editionDossier.toJson(),
    if (authorDossier != null) 'authorDossier': authorDossier.toJson(),
  };
}

Future<Json> _reconcileCorpus(Library library, Json a) async {
  final rawJson = (a['manifest_json'] as String? ?? '').trim();
  if (rawJson.isEmpty) {
    throw UserError('Specify "manifest_json" with a JSON array of candidate records.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(rawJson);
  } on FormatException catch (e) {
    throw UserError('Invalid manifest_json: ${e.message}');
  }
  if (decoded is! List) {
    throw UserError('manifest_json must be a JSON array of candidate objects.');
  }

  final forStoreRaw = (a['for_store'] as String? ?? 'no').trim().toLowerCase();
  if (!const {'yes', 'no'}.contains(forStoreRaw)) {
    throw UserError('Unknown for_store "$forStoreRaw": use yes or no');
  }
  final forStore = forStoreRaw == 'yes' || isMcpStoreMode();

  final format = (a['format'] as String? ?? 'json').trim().toLowerCase();
  if (!const {'json', 'tsv'}.contains(format)) {
    throw UserError('Unknown format "$format": use json or tsv');
  }

  String? str(Map<String, Object?> m, String aKey, [String? bKey]) {
    final v = m[aKey] ?? (bKey != null ? m[bKey] : null);
    if (v is String) {
      final t = v.trim();
      return t.isEmpty ? null : t;
    }
    return null;
  }

  bool? flag(Map<String, Object?> m, String aKey, [String? bKey]) {
    final v = m[aKey] ?? (bKey != null ? m[bKey] : null);
    if (v is bool) return v;
    if (v is String) {
      final lower = v.trim().toLowerCase();
      if (lower == 'true' || lower == 'yes') return true;
      if (lower == 'false' || lower == 'no') return false;
    }
    return null;
  }

  int? whole(Map<String, Object?> m, String aKey, [String? bKey]) {
    final v = m[aKey] ?? (bKey != null ? m[bKey] : null);
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  final candidates = <CorpusCandidateRecord>[];
  for (var i = 0; i < decoded.length; i++) {
    final item = decoded[i];
    if (item is! Map) {
      throw UserError('manifest_json[$i] must be a JSON object.');
    }
    final map = Map<String, Object?>.from(item);
    final rightsMap = map['rights'] is Map ? Map<String, Object?>.from(map['rights']! as Map) : map;
    final id = str(map, 'id') ?? 'candidate-${i + 1}';
    final sourceName = str(map, 'sourceName', 'source_name') ?? 'external';
    final title = str(map, 'title');
    if (title == null) {
      throw UserError('manifest_json[$i] is missing required "title".');
    }
    final language = str(map, 'language') ?? 'ar';
    final kindRaw = (str(map, 'kind') ?? 'original').toLowerCase();
    final kind =
        CorpusWitnessKind.values.where((k) => k.name.toLowerCase() == kindRaw).firstOrNull ??
        CorpusWitnessKind.original;
    final compRaw = (str(map, 'completeness') ?? 'unknown').toLowerCase();
    final completeness =
        CorpusCompleteness.values.where((c) => c.name.toLowerCase() == compRaw).firstOrNull ??
        CorpusCompleteness.unknown;

    candidates.add(
      CorpusCandidateRecord(
        id: id,
        sourceName: sourceName,
        title: title,
        language: language,
        author: str(map, 'author'),
        sourceId: str(map, 'sourceId', 'source_id'),
        url: str(map, 'url'),
        kind: kind,
        completeness: completeness,
        qualityNote: str(map, 'qualityNote', 'quality_note') ?? '',
        rights: CorpusRightsAudit(
          textLicence: str(rightsMap, 'textLicence', 'text_licence'),
          annotationLicence: str(rightsMap, 'annotationLicence', 'annotation_licence'),
          metadataLicence: str(rightsMap, 'metadataLicence', 'metadata_licence'),
          attribution: str(rightsMap, 'attribution') ?? '',
          sourceVersion: str(rightsMap, 'sourceVersion', 'source_version') ?? '',
          sha256: str(rightsMap, 'sha256') ?? str(map, 'sha256'),
          authorDeathYear: whole(rightsMap, 'authorDeathYear', 'author_death_year'),
          discoveryReferenceOnly:
              flag(rightsMap, 'discoveryReferenceOnly', 'discovery_reference_only') ?? false,
          hasIndependentEditionClearance:
              flag(
                rightsMap,
                'hasIndependentEditionClearance',
                'has_independent_edition_clearance',
              ) ??
              true,
        ),
      ),
    );
  }

  final held = <CorpusHeldRecord>[
    for (final info in _permittedPacks(library))
      CorpusHeldRecord(
        id: info.id,
        inventory: 'installed',
        title: info.title,
        language: info.language,
        author: info.author,
        sourceId: extractVerifiedSourceIds(info).firstOrNull?.value,
        url: _isLocalFilesystemPath(info.source) ? null : info.source,
        sha256: (info.revision?.startsWith('sha256:') ?? false)
            ? info.revision!.substring(7)
            : null,
        licence: info.licence.id,
      ),
  ];

  final report = reconcileCorpusManifest(candidates, held, forStore: forStore);
  return {...report.toJson(), if (format == 'tsv') 'tsv': report.exportTsv()};
}
