part of '../commands.dart';

const _profile = Param(
  'profile',
  'Private learning profile JSON; omitted for an empty profile',
  table: true,
);
const _scope = Param('ref', 'Optional source reference or range');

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
    const [_text, _scope, Param('limit', 'Maximum lemmas', type: 'integer', fallback: 100)],
    (library, args) async {
      final deck = await _learningDeck(library, args);
      return {
        'source': _source(deck.pack.info),
        'tokens': deck.total,
        'analysed': deck.analysed,
        'words': [
          for (final w in deck.words.take(args['limit'] as int))
            {
              'id': w.key.id,
              'lemma': w.key.lemma,
              'gloss': w.gloss,
              'count': w.count,
              'refs': w.examples.map((e) => e.ref).toSet().toList(),
              'roots': w.roots.toList(),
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
    const [_text, _scope, _profile],
    (library, args) async {
      final deck = await _learningDeck(library, args), profile = _learningProfile(args);
      return {'source': _source(deck.pack.info), ...deck.coverage(profile).toJson()};
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'learn-review',
    'learning_review',
    'Generate a due/new review queue without altering local progress',
    const [
      _text,
      _scope,
      _profile,
      Param('skill', 'recognition, production, diacritics or morphology', fallback: 'recognition'),
      Param('new', 'Number of new words', type: 'integer', fallback: 5),
      Param('limit', 'Maximum exercises', type: 'integer', fallback: 20),
    ],
    (library, args) async {
      final deck = await _learningDeck(library, args), profile = _learningProfile(args);
      final skill = LearningSkill.values.asNameMap()[args['skill']];
      final now = DateTime.now(), limit = args['limit'] as int;
      List<LearningExercise> exercises;
      switch (skill) {
        case LearningSkill.diacritics:
          exercises = deck.diacriticExercises(limit: limit);
        case LearningSkill.morphology:
          exercises = deck.morphologyExercises(limit: limit);
        case LearningSkill.recognition:
        case LearningSkill.production:
          final vocabularySkill = skill!;
          final words = deck.session(
            profile,
            now,
            skill: vocabularySkill,
            limit: limit,
            newLimit: args['new'] as int,
          );
          exercises = words
              .map(
                (w) => LearningExercise.vocabulary(deck, w, vocabularySkill, multipleChoice: true),
              )
              .toList();
        default:
          throw UserError('Unsupported learning skill');
      }
      return {
        'source': _source(deck.pack.info),
        'exercises': [
          for (final e in exercises)
            if (profile.review(e.key, e.skill, contextId: e.contextId)?.due.isAfter(now) != true)
              {
                'id': e.key.id,
                'skill': e.skill.name,
                'prompt': e.prompt,
                'answer': e.answer,
                'ref': e.ref,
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
      _scope,
      _profile,
      Param('id', 'Exact lexical ID from learn-deck or learn-review', required: true),
      Param('skill', 'recognition or production', fallback: 'recognition'),
      Param('answer', 'Unaided typed answer; empty if assisted/incorrect', fallback: ''),
      Param('mode', 'typed, assisted, incorrect, declare, undeclare or enroll', fallback: 'typed'),
    ],
    (library, args) async {
      final deck = await _learningDeck(library, args), profile = _learningProfile(args);
      final word = deck.word(args['id'] as String);
      if (word == null) throw UserError('Lexical ID not available in the scope');
      final skill = LearningSkill.values.asNameMap()[args['skill']];
      final mode = args['mode'] as String;
      if (mode == 'declare' || mode == 'undeclare') {
        profile.declare(word.key, mode == 'declare');
      } else if (mode == 'enroll') {
        profile.enroll(word.key, DateTime.now());
      } else {
        if (skill != LearningSkill.recognition && skill != LearningSkill.production) {
          throw UserError('Invalid vocabulary skill');
        }
        if (word.gloss.isEmpty) throw UserError('No source gloss');
        if (deck.words.where((w) => w.key.lemma == word.key.lemma).length != 1 ||
            (skill == LearningSkill.production &&
                deck.words.where((w) => w.gloss.toLowerCase() == word.gloss.toLowerCase()).length !=
                    1)) {
          throw UserError('Ambiguous answer; use contextual exercises');
        }
        final exercise = LearningExercise.vocabulary(deck, word, skill!, multipleChoice: false);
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
    const [_text, _scope],
    (library, args) async => {'tsv': learningDeckTsv(await _learningDeck(library, args))},
    (r) => r['tsv'] as String,
  ),
];
