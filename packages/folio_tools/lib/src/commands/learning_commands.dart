part of '../commands.dart';

const _profile = Param(
  'profile',
  'Private learning profile JSON; omitted for an empty profile',
  table: true,
);
const _scope = Param('ref', 'Optional source reference or range');

Future<LearningVocabulary> _learningVocabulary(Library library, Json args) async {
  final list = args['editions'] as String?;
  if (list == null || list.trim().isEmpty) return _learningDeck(library, args);
  if (args['ref'] != null) throw UserError('Reference scope requires one edition');
  final packs = <Pack>[];
  final ids = {
    args['text'] as String,
    ...list.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
  };
  for (final id in ids) {
    packs.add(await openOnce(library, id));
  }
  if (packs.isEmpty) throw UserError('Choose at least one edition');
  return LearningCollection(packs);
}

const _editions = Param('editions', 'Additional comma-separated installed edition IDs');

Future<LearningDeck> _learningDeck(Library library, Json args) async {
  final pack = await openOnce(library, args['text'] as String);
  final scope = args['ref'] as String?;
  if (scope == null) return LearningDeck(pack);
  final passages = pack.find(scope).toList();
  if (passages.isEmpty) throw UserError('No passages match "$scope"');
  return LearningDeck(pack, passages: passages);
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
    const [_text, _editions, _scope, _profile],
    (library, args) async {
      final deck = await _learningVocabulary(library, args), profile = _learningProfile(args);
      return {
        if (deck is LearningDeck) 'source': _source(deck.pack.info),
        'editions': deck.editions,
        ...deck.coverage(profile).toJson(),
        'review_summary': profile.summary(DateTime.now()),
        if (deck is LearningCollection)
          'by_edition': deck.coverageByEdition(profile).map((id, c) => MapEntry(id, c.toJson())),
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
      Param('skill', 'Preferred review skill'),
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
      final multiple = switch (args['multiple']) {
        null => profile.preferences.multipleChoice,
        'yes' => true,
        'no' => false,
        _ => throw UserError('Expected yes or no for multiple'),
      };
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
      _scope,
      _profile,
      Param('skill', 'recognition, production, spelling, diacritics or morphology'),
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
      final multiple = switch (args['multiple']) {
        null => profile.preferences.multipleChoice,
        'yes' => true,
        'no' => false,
        _ => throw UserError('Expected yes or no for multiple'),
      };
      List<LearningExercise> exercises;
      switch (skill) {
        case LearningSkill.spelling:
        case LearningSkill.diacritics:
        case LearningSkill.morphology:
          exercises = deck.contextualSession(
            profile,
            now,
            skill: skill,
            limit: limit,
            newLimit: newLimit,
          );
        case LearningSkill.recognition:
        case LearningSkill.production:
          final words = deck.session(profile, now, skill: skill, limit: limit, newLimit: newLimit);
          exercises = words
              .map((w) => LearningExercise.vocabulary(deck, w, skill, multipleChoice: multiple))
              .toList();
      }
      return {
        if (deck is LearningDeck) 'source': _source(deck.pack.info),
        'editions': deck.editions,
        'exercises': [
          for (final e in exercises)
            if (profile.review(e.key, e.skill, contextId: e.contextId)?.due.isAfter(now) != true)
              {
                'id': e.key.id,
                'skill': e.skill.name,
                'prompt': e.prompt,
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
      _scope,
      _profile,
      Param('id', 'Exact lexical ID from learn-deck or learn-review', required: true),
      Param('skill', 'recognition, production, spelling, morphology or diacritics'),
      Param('context', 'Exact context ID for a spelling, morphology or diacritics exercise'),
      Param('answer', 'Unaided typed answer; empty if assisted/incorrect', fallback: ''),
      Param('mode', 'typed, assisted, incorrect, declare, undeclare or enroll', fallback: 'typed'),
    ],
    (library, args) async {
      final deck = await _learningVocabulary(library, args), profile = _learningProfile(args);
      final word = deck.word(args['id'] as String);
      if (word == null) throw UserError('Lexical ID not available in the scope');
      final skill = args.containsKey('skill')
          ? LearningSkill.values.asNameMap()[args['skill']]
          : profile.preferences.skill;
      final mode = args['mode'] as String;
      if (mode == 'declare' || mode == 'undeclare') {
        profile.declare(word.key, mode == 'declare');
      } else if (mode == 'enroll') {
        profile.enroll(word.key, DateTime.now());
      } else {
        if (skill == null) throw UserError('Invalid vocabulary skill');
        final LearningExercise exercise;
        if (skill == LearningSkill.morphology ||
            skill == LearningSkill.diacritics ||
            skill == LearningSkill.spelling) {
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
          if (skill != LearningSkill.recognition && skill != LearningSkill.production) {
            throw UserError('Invalid vocabulary skill');
          }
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
          exercise = LearningExercise.vocabulary(deck, word, skill, multipleChoice: false);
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
