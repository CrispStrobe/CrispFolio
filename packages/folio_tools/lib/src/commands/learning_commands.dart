part of '../commands.dart';

const _profile = Param(
  'profile',
  'Private learning profile JSON; omitted for an empty profile',
  table: true,
);
const _scope = Param(
  'ref',
  'One or more references or ranges in a single edition, separated by semicolons or newlines',
);
const _editions = Param('editions', 'Additional comma-separated installed edition IDs');
const _sameAuthor = Param(
  'same_author',
  'Include installed texts with the same named author as the selected text (yes or no). '
      'With editions, restrict those IDs to the same author.',
);
const _learningSkill = Param(
  'skill',
  'recognition, production, spelling, diacritics, morphology, inflection, principalParts or syntax',
);

bool _learningFlag(Json args, String name, {bool fallback = false}) => switch (args[name]) {
  null => fallback,
  'yes' => true,
  'no' => false,
  _ => throw UserError('Expected yes or no for $name'),
};

List<int>? _learningPassages(Pack pack, Json args) {
  final scope = args['ref'] as String?;
  if (scope == null) return null;
  try {
    return learningPassages(pack, scope);
  } on FormatException catch (error) {
    throw UserError(error.message);
  }
}

Future<LearningVocabulary> _learningVocabulary(Library library, Json args) async {
  final primary = await openOnce(library, args['text'] as String);
  final ids =
      (args['editions'] as String? ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
        ..remove(primary.info.id);
  if (_learningFlag(args, 'same_author')) {
    final author = primary.info.author?.trim();
    if (author == null ||
        author.isEmpty ||
        {'unknown', 'anonymous'}.contains(author.toLowerCase())) {
      throw UserError('Choose an edition with a named author');
    }
    const nonTexts = {'lexicon', 'forms', 'index'};
    final installed = {for (final info in library.packs) info.id: info};
    final unknown = ids.difference(installed.keys.toSet());
    if (unknown.isNotEmpty) throw UserError('Unknown edition: ${unknown.first}');
    // An explicit list constrains the search even if it contains only the seed.
    final selected = (args['editions'] as String?)?.trim().isNotEmpty ?? false;
    final matches = [
      for (final info in installed.values)
        if (info.id != primary.info.id &&
            info.author?.trim() == author &&
            !nonTexts.contains(info.references) &&
            (!selected || ids.contains(info.id)))
          info.id,
    ]..sort();
    ids
      ..clear()
      ..addAll(matches);
  }
  if (ids.isEmpty) return LearningDeck(primary, passages: _learningPassages(primary, args));
  if (args['ref'] != null) throw UserError('Reference scope requires one edition');
  final packs = [primary];
  for (final id in ids) {
    packs.add(await openOnce(library, id));
  }
  return LearningCollection(packs);
}

List<Json> _learningOverlaps(LearningCollection collection, String primary) {
  final seed = collection.editionDeck(primary)!;
  return [
    for (final id in collection.editions)
      if (id != primary)
        {'left': primary, 'right': id, ...seed.overlapWith(collection.editionDeck(id)!).toJson()},
  ];
}

LearningProfile _learningProfile(Json args) => args['profile'] == null
    ? LearningProfile()
    : LearningProfile.fromJson(
        Map<String, Object?>.from(jsonDecode(args['profile'] as String) as Map),
      );

final _learningCommands = <Command>[
  Command(
    'learn-deck',
    'learning_deck',
    'Rank exact edition lemmas by running-token frequency',
    const [
      _text,
      _editions,
      _sameAuthor,
      _scope,
      Param('limit', 'Maximum lemmas', type: 'integer', fallback: 100),
    ],
    (library, args) async {
      final deck = await _learningVocabulary(library, args);
      return {
        if (deck is LearningDeck) 'source': _source(deck.pack.info),
        'editions': deck.editions,
        'tokens': deck.total,
        'analysed': deck.analysed,
        'words': [
          for (final w in deck.words.take(args['limit'] as int))
            {
              'id': w.key.id,
              'lemma': w.key.lemma,
              'gloss': w.gloss,
              'count': w.count,
              'refs': w.attestations.map((e) => e.ref).toSet().toList(),
              'attestations': [
                for (final e in w.attestations)
                  {'edition': e.edition, 'ref': e.ref, 'gloss': e.gloss},
              ],
              'roots': w.roots.toList(),
              'lexical_links': [for (final link in w.key.lexicalLinks) link.toJson()],
              'inflections': [
                for (final f in w.inflections)
                  {
                    'form': f.form,
                    'pos': f.pos,
                    'morph': f.morph,
                    'count': f.count,
                    'edition': f.source.edition,
                    'ref': f.source.ref,
                  },
              ],
            },
        ],
      };
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-coverage',
    'learning_coverage',
    'Measure learner-specific, token-weighted vocabulary coverage; not a comprehension score',
    const [
      _text,
      _editions,
      _sameAuthor,
      _scope,
      _profile,
      Param('limit', 'Maximum next lemmas', type: 'integer', fallback: 10),
    ],
    (library, args) async {
      final deck = await _learningVocabulary(library, args),
          profile = _learningProfile(args);
      return {
        if (deck is LearningDeck) 'source': _source(deck.pack.info),
        'editions': deck.editions,
        ...deck.coverage(profile).toJson(),
        'review_summary': profile.summary(DateTime.now()),
        'priorities': [
          for (final w in deck.priorities(profile).take(args['limit'] as int))
            {
              'id': w.key.id,
              'lemma': w.key.lemma,
              'gloss': w.gloss,
              'tokens': w.count,
              'status': profile.status(w.key).name,
              'edition': w.attestations.firstOrNull?.edition,
              'ref': w.attestations.firstOrNull?.ref,
            },
        ],
        if (deck is LearningCollection) ...{
          'by_edition': deck.coverageByEdition(profile).map((id, c) => MapEntry(id, c.toJson())),
          'overlaps': _learningOverlaps(deck, args['text'] as String),
        },
      };
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-sections',
    'learning_sections',
    'Rank sections in an edition by vocabulary coverage and show useful next lemmas',
    const [
      _text,
      _scope,
      _profile,
      Param(
        'depth',
        'Reference components per section (book 1, chapter 2)',
        type: 'integer',
        fallback: 2,
      ),
      Param('limit', 'Maximum sections', type: 'integer', fallback: 20),
      Param('suggestions', 'Maximum next lemmas per section', type: 'integer', fallback: 5),
    ],
    (library, args) async {
      final depth = args['depth'] as int;
      if (depth < 1) throw UserError('Section depth must be positive');
      final pack = await openOnce(library, args['text'] as String);
      final sections = learningSections(
        pack,
        _learningProfile(args),
        depth: depth,
        suggestions: args['suggestions'] as int,
        passages: _learningPassages(pack, args),
      );
      return {
        'source': _source(pack.info),
        'depth': depth,
        'total_sections': sections.length,
        'sections': [for (final s in sections.take(args['limit'] as int)) s.toJson()],
      };
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-preferences',
    'learning_preferences',
    'Return updated private review preferences and profile without library writes',
    const [
      _profile,
      _learningSkill,
      Param('new', 'Preferred new cards (0, 3, 5, 8, 12)', type: 'integer'),
      Param('multiple', 'Multiple choice: yes or no'),
    ],
    (library, args) async {
      final profile = _learningProfile(args);
      final skill = args.containsKey('skill')
          ? LearningSkill.values.asNameMap()[args['skill']]
          : profile.preferences.skill;
      if (skill == null) throw UserError('Unsupported learning skill');
      final limit = args['new'] as int? ?? profile.preferences.newLimit;
      if (!LearningPreferences.supportedNewLimits.contains(limit)) {
        throw UserError('Unsupported new-card limit');
      }
      final multiple = _learningFlag(
        args,
        'multiple',
        fallback: profile.preferences.multipleChoice,
      );
      profile.setPreferences(
        LearningPreferences(skill: skill, newLimit: limit, multipleChoice: multiple),
      );
      return profile.toJson();
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-review',
    'learning_review',
    'Generate a due/new review queue without altering local progress',
    const [
      _text,
      _editions,
      _sameAuthor,
      _scope,
      _profile,
      _learningSkill,
      Param('saved_only', 'Review only words saved in the current profile (yes or no)'),
      Param('new', 'Number of new words (defaults to profile)', type: 'integer'),
      Param('multiple', 'Multiple choice: yes or no (defaults to profile)'),
      Param('limit', 'Maximum exercises', type: 'integer', fallback: 20),
    ],
    (library, args) async {
      final deck = await _learningVocabulary(library, args), profile = _learningProfile(args);
      final skill = args.containsKey('skill')
          ? LearningSkill.values.asNameMap()[args['skill']]
          : profile.preferences.skill;
      if (skill == null) throw UserError('Unsupported learning skill');
      final now = DateTime.now(), limit = args['limit'] as int;
      final newLimit = args['new'] as int? ?? profile.preferences.newLimit;
      final multiple = _learningFlag(
        args,
        'multiple',
        fallback: profile.preferences.multipleChoice,
      );
      final savedOnly = _learningFlag(args, 'saved_only');
      List<LearningExercise> exercises;
      switch (skill) {
        case LearningSkill.spelling:
        case LearningSkill.diacritics:
        case LearningSkill.morphology:
        case LearningSkill.inflection:
        case LearningSkill.principalParts:
        case LearningSkill.syntax:
          exercises = deck.contextualSession(
            profile,
            now,
            skill: skill,
            limit: limit,
            newLimit: newLimit,
            savedOnly: savedOnly,
            multipleChoice: multiple,
          );
        case LearningSkill.recognition:
        case LearningSkill.production:
          final words = deck.session(
            profile,
            now,
            skill: skill,
            limit: limit,
            newLimit: newLimit,
            savedOnly: savedOnly,
          );
          exercises = words
              .map((w) => LearningExercise.vocabulary(deck, w, skill, multipleChoice: multiple))
              .toList();
      }
      return {
        if (deck is LearningDeck) 'source': _source(deck.pack.info),
        'editions': deck.editions,
        'exercises': [
          for (final e in exercises)
            if (profile
                    .review(e.key, e.skill, contextId: e.contextId)
                    ?.due
                    .isAfter(now) !=
                true)
              {
                'id': e.key.id,
                'skill': e.skill.name,
                'prompt': e.prompt,
                if (e.skill == LearningSkill.syntax)
                  'task': e.askSubject ? 'subject_form' : 'relation_label',
                'answer': e.answer,
                'ref': e.ref,
                'edition': e.edition,
                'context': e.contextId,
                'options': e.options,
              },
        ],
      };
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-answer',
    'learning_answer',
    'Return updated explicit profile JSON; no implicit library writes',
    const [
      _text,
      _editions,
      _sameAuthor,
      _scope,
      _profile,
      Param('id', 'Exact lexical ID from learn-deck or learn-review', required: true),
      _learningSkill,
      Param('context', 'Exact context ID returned by learn-review for a contextual exercise'),
      Param('answer', 'Unaided typed answer; empty if assisted/incorrect', fallback: ''),
      Param(
        'mode',
        'typed, assisted, incorrect, declare, undeclare, enroll, save or unsave',
        fallback: 'typed',
      ),
    ],
    (library, args) async {
      final deck = await _learningVocabulary(library, args),
          profile = _learningProfile(args);
      final word = deck.word(args['id'] as String);
      if (word == null) throw UserError('Lexical ID not available in the scope');
      final skill = args.containsKey('skill')
          ? LearningSkill.values.asNameMap()[args['skill']]
          : profile.preferences.skill;
      final mode = args['mode'] as String;
      if (mode == 'declare' || mode == 'undeclare') {
        profile.declare(word.key, mode == 'declare');
      } else if (mode == 'save' || mode == 'unsave') {
        profile.saveWord(word.key, mode == 'save');
      } else if (mode == 'enroll') {
        profile.enroll(word.key, DateTime.now());
      } else {
        if (skill == null) throw UserError('Invalid vocabulary skill');
        final LearningExercise exercise;
        if (skill != LearningSkill.recognition && skill != LearningSkill.production) {
          final context = args['context'] as String?;
          final matches = deck
              .contextualExercises(skill)
              .where((e) => e.key.id == word.key.id && e.contextId == context)
              .toList();
          if (matches.length != 1) {
            throw UserError('Choose one exact available contextual exercise');
          }
          exercise = matches.single;
        } else {
          if (word.gloss.isEmpty) throw UserError('No source gloss');
          if (deck.words
                      .where(
                        (w) => w.key.language == word.key.language && w.key.lemma == word.key.lemma,
                      )
                      .length !=
                  1 ||
              (skill == LearningSkill.production &&
                  deck.words
                          .where((w) => w.gloss.toLowerCase() == word.gloss.toLowerCase())
                          .length !=
                      1)) {
            throw UserError('Ambiguous answer; use contextual exercises');
          }
          exercise = LearningExercise.vocabulary(
            deck,
            word,
            skill,
            multipleChoice: false,
          );
        }
        final outcome = switch (mode) {
          'typed' =>
            exercise.accepts(args['answer'] as String)
                ? LearningOutcome.correct
                : LearningOutcome.incorrect,
          'assisted' => LearningOutcome.assisted,
          'incorrect' => LearningOutcome.incorrect,
          _ => throw UserError('Invalid answer mode'),
        };
        profile.answer(exercise, outcome, DateTime.now());
      }
      return profile.toJson();
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-tsv',
    'learning_tsv',
    'Export source-attributed vocabulary TSV for Anki',
    const [
      _text,
      _editions,
      _sameAuthor,
      _scope,
      Param('identity', 'basic or stable (first-field lexical ID)', fallback: 'basic'),
    ],
    (library, args) async {
      final identity = args['identity'] as String;
      if (identity != 'basic' && identity != 'stable') {
        throw UserError('Invalid TSV identity format');
      }
      return {
        'tsv': learningDeckTsv(
          await _learningVocabulary(library, args),
          stableIdentity: identity == 'stable',
        ),
      };
    },
    (r) => r['tsv'] as String,
  ),
];
