import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack fixture({String id = 'fixture', bool strong = false}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Training',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'synthetic',
      source: 'fixture',
    ),
  );
  b.passage('1');
  b.token(
    'εἰς',
    after: ' ',
    layers: {'lemma': 'εἰς', 'gloss': 'into', 'pos': 'PREP'},
  );
  b.token(
    'εἷς',
    after: ' ',
    layers: {'lemma': 'εἷς', 'gloss': 'one', 'pos': 'NUM'},
  );
  b.token(
    'εἰς',
    after: ' ',
    layers: {'lemma': 'εἰς', 'gloss': 'into', 'pos': 'PREP'},
  );
  b.token('?', after: ' ');
  b.passage('2');
  b.token(
    'λόγος',
    after: ' ',
    layers: {'lemma': 'λόγος', 'gloss': 'word', 'root': 'λεγ', if (strong) 'strong': 'G3056'},
  );
  b.token(
    'λόγοι',
    after: ' ',
    layers: {'lemma': 'λόγος', 'gloss': 'word', 'root': 'λεγ', if (strong) 'strong': 'G3056'},
  );
  return Pack.open(b.build());
}

void main() {
  test('lexical suggestions have evidence and never merge cross-language progress', () {
    final ids = <String>{};
    for (final link in learningLinks) {
      final left = LearningKey(link.language, link.lemma);
      final right = LearningKey(link.relatedLanguage, link.related);
      expect(Uri.parse(link.source).scheme, 'https');
      expect(left.lexicalLinks, contains(link));
      expect(right.lexicalLinks, contains(link));
      expect(ids.add('${left.id} ${right.id}'), isTrue);
      final profile = LearningProfile()..declare(left, true);
      expect(profile.status(right), LearningStatus.unknown);
    }
    expect(learningLinks.map((e) => e.relation).toSet(), LexicalRelation.values.toSet());
    expect(const LearningKey('grc', 'πατήρ').lexicalLinks.single.related, 'pater');
    expect(const LearningKey('ar', 'كاتب').lexicalLinks, isEmpty);
  });

  test('overlapping sections count each passage once and rank absent analyses last', () {
    final b = PackBuilder(fixture().info)
      ..passage('1.1.1')
      ..token('λέγω', layers: {'lemma': 'λέγω'})
      ..token('?', after: ' ')
      ..passage('1.1.2')
      ..token('λέγω', layers: {'lemma': 'λέγω'})
      ..passage('1.2.1')
      ..token('?', after: ' ')
      ..passage('1.3.1')
      ..token('λόγος', layers: {'lemma': 'λόγος'});
    final pack = Pack.open(b.build());
    expect(learningPassages(pack, '1.1.1-2;1.1.2\n1.3.1'), [0, 1, 3]);
    expect(() => learningPassages(pack, '1.1;invalid'), throwsFormatException);
    expect(() => learningPassages(pack, ' ; '), throwsFormatException);
    final profile = LearningProfile()..declare(LearningKey.at(pack, 4)!, true);
    final sections = learningSections(pack, profile);
    expect(sections.map((s) => s.label), ['1.3', '1.1', '1.2']);
    expect(sections.first.coverage.fraction, 0);
    expect(sections.first.coverage.includingDeclared, 1);
    expect(sections.last.coverage.fraction, isNull);
    expect(sections[1].coverage.unanalysed, 1);
    expect(sections[1].next.single.count, 2);
    expect(learningSections(pack, profile, depth: 1).single.coverage.total, 5);
    expect(learningSections(pack, profile, passages: [1, 0, 1]).single.coverage.total, 3);
  });

  test('overlap, saved lists and schedules respect lexical identities across restarts', () {
    final a = LearningDeck(fixture(id: 'a', strong: true));
    final b = LearningDeck(fixture(id: 'b', strong: true));
    final c = LearningDeck(fixture(id: 'c'));
    expect(a.overlapWith(b).toJson(), {'shared_types': 1, 'left_tokens': 2, 'right_tokens': 2});
    expect(a.overlapWith(c).types, 0);
    final key = a.words.singleWhere((w) => w.key.lemma == 'λόγος').key;
    final p = LearningProfile()..saveWord(key, true);
    final restored = LearningProfile.fromJson(p.toJson());
    final now = DateTime.utc(2026, 1, 1);
    expect(b.session(restored, now, savedOnly: true).single.key.id, key.id);
    expect(c.session(restored, now, savedOnly: true), isEmpty);
    restored.saveWord(key, false);
    expect(b.session(restored, now, savedOnly: true), isEmpty);
    expect(() => LearningProfile.fromJson(p.toJson()..['saved'] = ['bad']), throwsFormatException);
  });

  test('attested conjugation prompts skip ambiguous slots and untagged reconstructions', () {
    final b = PackBuilder(fixture().info)..passage('1');
    for (final (base, form) in [
      ('λύω', 'ἔλυσα'),
      ('γράφω', 'ἔγραψα'),
      ('πέμπω', 'ἔπεμψα'),
      ('λέγω', 'ἔλεξα'),
      ('λέγω', 'εἶπον'),
    ]) {
      b.token(form, layers: {'lemma': base, 'morph': 'V-AAI-1S', 'pos': 'V'});
    }
    b.token('λύω', layers: {'lemma': 'λύω', 'morph': 'V-PAI-1S', 'pos': 'V'});
    final deck = LearningDeck(Pack.open(b.build()));
    const skill = LearningSkill.principalParts;
    final q = deck.contextualExercises(skill).toList();
    expect(q.length, 3);
    expect(q.map((e) => e.answer), containsAll(['ἔλυσα', 'ἔγραψα', 'ἔπεμψα']));
    for (final e in q) {
      expect(e.prompt, contains('III'));
      expect(e.options, contains(e.answer));
      expect(e.options.toSet().length, e.options.length);
      expect(e.ref, '1');
      expect(e.answer, e.source!.form);
    }
    final profile = LearningProfile()..saveWord(q.first.key, true);
    final typing = deck
        .contextualSession(
          profile,
          DateTime.utc(2026),
          skill: skill,
          multipleChoice: false,
          savedOnly: true,
        )
        .single;
    expect(typing.options, isEmpty);
    expect(typing.contextId, q.first.contextId);
    expect(deck.contextualExercises(LearningSkill.inflection), hasLength(3));
  });

  test('syntax requires an in-passage, non-self governor and a source relation', () {
    final b = PackBuilder(fixture().info)
      ..passage('1')
      ..token('λόγος', layers: {'lemma': 'λόγος', 'head': '1', 'relation': 'nsubj'})
      ..token('ἦν', layers: {'lemma': 'εἰμί', 'head': '1', 'relation': 'root'})
      ..passage('2')
      ..token('πρός', layers: {'lemma': 'πρός', 'head': '1', 'relation': 'case'})
      ..token('τι', layers: {'lemma': 'τι', 'head': '10', 'relation': 'obj'});
    final deck = LearningDeck(Pack.open(b.build()));
    final e = deck.contextualExercises(LearningSkill.syntax).single;
    expect(e.answer, 'nsubj');
    expect(e.prompt, contains('λόγος → ἦν'));
    expect(e.source!.token, 0);
  });

  test('MACULA subject exercise uses one local pointer, without guessing a label', () {
    final b = PackBuilder(fixture().info)
      ..passage('1')
      ..token('Ἰωάννης', layers: {'lemma': 'Ἰωάννης'})
      ..token('λέγει', layers: {'lemma': 'λέγω', 'subject': '0'})
      ..token('λέγουσιν', layers: {'lemma': 'λέγω', 'subject': '0 1'})
      ..passage('2')
      ..token('λέγω', layers: {'lemma': 'λέγω', 'subject': '0'});
    final deck = LearningDeck(Pack.open(b.build()));
    final q = deck.contextualExercises(LearningSkill.syntax).single;
    expect(q.askSubject, isTrue);
    expect(q.prompt, contains('⟦λέγει⟧'));
    expect(q.answer, 'Ἰωάννης');
    expect(q.source!.token, 1);
  });

  test('the original Unicode form is displayed, with canonical equivalence for grading', () {
    const decomposed = 'ε\u0301λυσα';
    final b = PackBuilder(fixture().info)
      ..passage('1')
      ..token(decomposed, layers: {'lemma': 'λύω', 'morph': 'V-AAI-1S'});
    final e = LearningDeck(
      Pack.open(b.build()),
    ).contextualExercises(LearningSkill.principalParts).single;
    expect(e.answer, decomposed);
    expect(e.accepts('έλυσα'), isTrue);
  });

  test('a successful lapse retry leaves the due queue until the next UTC day', () {
    final now = DateTime.utc(2026, 1, 1, 23, 30);
    final r = LearningReview(due: now)..answer(LearningOutcome.incorrect, now);
    final copy = LearningReview.fromJson(r.toJson());
    copy.answer(LearningOutcome.correct, now.add(const Duration(minutes: 10)));
    expect(copy.due, DateTime.utc(2026, 1, 2));
    expect(copy.streak, 0);
    expect(copy.easinessFactor, r.easinessFactor);
    expect(() => LearningReview.fromJson(copy.toJson()..['last_day'] = 1), throwsFormatException);
    expect(() => copy.answer(LearningOutcome.correct, now), throwsArgumentError);
  });

  test('private profile round-trips review settings and migrates legacy preferences', () {
    final profile = LearningProfile();
    profile.setPreferences(
      const LearningPreferences(skill: LearningSkill.morphology, newLimit: 0, multipleChoice: true),
    );
    final restored = LearningProfile.fromJson(profile.toJson());
    expect(restored.preferences.skill, LearningSkill.morphology);
    expect(restored.preferences.newLimit, 0);
    expect(restored.preferences.multipleChoice, isTrue);
    final legacy = profile.toJson()..remove('preferences');
    expect(LearningProfile.fromJson(legacy).preferences.newLimit, 5);
    expect(LearningProfile.fromJson(legacy).preferences.skill, LearningSkill.recognition);
    final invalid = profile.toJson()
      ..['preferences'] = {'skill': 'invalid', 'new_limit': 200, 'multiple_choice': true};
    expect(() => LearningProfile.fromJson(invalid), throwsFormatException);
    expect(
      () => profile.setPreferences(const LearningPreferences(newLimit: 200)),
      throwsArgumentError,
    );
  });

  test('reviewed namespace-qualified sense IDs separate homographs across editions', () {
    Pack witness(String id, String sense) {
      final b = PackBuilder(fixture(id: id).info)
        ..passage('1')
        ..token(
          'λόγος',
          layers: {'lemma': 'λόγος', 'strong': 'G3056', 'learningSense': sense, 'gloss': 'word'},
        );
      return Pack.open(b.build());
    }

    final a = witness('a', 'reviewed:word'),
        b = witness('b', 'reviewed:word'),
        c = witness('c', 'reviewed:reason'),
        d = witness('d', 'unqualified'),
        e = witness('e', 'unqualified');
    final deck = LearningCollection([a, b, c, d, e]);
    expect(deck.words.map((word) => word.count), [2, 1, 1, 1]);
    expect(LearningKey.at(a, 0)!.id, LearningKey.at(b, 0)!.id);
    expect(LearningKey.at(a, 0)!.id, isNot(LearningKey.at(c, 0)!.id));
    expect(LearningKey.at(d, 0)!.id, isNot(LearningKey.at(e, 0)!.id));
    expect(LearningKey.at(d, 0)!.lexicalId, isNot('G3056'));
  });

  test('inflection index retains late forms, exact tags and collection frequencies', () {
    Pack witness(String id) {
      final b = PackBuilder(fixture(id: id).info)..passage('1');
      for (var i = 0; i < 8; i++) {
        b.token(
          'λόγος',
          layers: {'lemma': 'λόγος', 'strong': 'G3056', 'pos': 'N', 'morph': 'NOM.SG'},
        );
      }
      b.passage('2');
      b.token(
        'λόγοι',
        layers: {'lemma': 'λόγος', 'strong': 'G3056', 'pos': 'N', 'morph': 'NOM.PL'},
      );
      return Pack.open(b.build());
    }

    final a = witness('a'), b = witness('b');
    final single = LearningDeck(a), collection = LearningCollection([a, b]);
    expect(single.words.single.examples, hasLength(6));
    expect(collection.words.single.inflections.map((f) => f.count), [16, 2]);
    final plural = single.words.single.inflections.last;
    expect(plural.form, 'λόγοι');
    expect(plural.morph, 'NOM.PL');
    expect(plural.source.ref, '2');
    expect(single.morphologyExercises().map((e) => e.answer), contains('N · NOM.PL'));
  });

  test('stable Anki IDs disambiguate editions and round-trip safely', () {
    final deck = LearningCollection([fixture(id: 'a'), fixture(id: 'b')]);
    final now = DateTime.utc(2026, 1, 1);
    final legacy = learningDeckTsv(deck), stable = learningDeckTsv(deck, stableIdentity: true);
    expect(enrollLearningTsv(deck, LearningProfile(), legacy, now).ambiguous, 6);
    expect(stable, contains('CrispFolio ID'));
    expect(stable, contains('CC0-1.0'));
    expect(stable, contains('synthetic'));
    final profile = LearningProfile();
    final enrolled = enrollLearningTsv(deck, profile, stable, now);
    expect(enrolled.enrolled, 6);
    expect(enrolled.ambiguous, 0);
    for (final word in deck.words) {
      expect(profile.status(word.key), LearningStatus.learning);
      expect(profile.review(word.key, LearningSkill.recognition)!.streak, 0);
    }
    final rows = stable.split('\n');
    final fields = rows[3].split('\t');
    fields[0] = 'cf1:invalid';
    final altered = [...rows.take(3), fields.join('\t')].join('\n');
    expect(enrollLearningTsv(deck, LearningProfile(), altered, now).unmatched, 1);
    fields[0] = rows[3].split('\t').first;
    fields[2] = 'unattested';
    final wrongGloss = [...rows.take(3), fields.join('\t')].join('\n');
    expect(enrollLearningTsv(deck, LearningProfile(), wrongGloss, now).unmatched, 1);
  });

  test('Anki export escapes quotes and imports the exact attested gloss', () {
    final builder = PackBuilder(fixture().info)
      ..passage('1')
      ..token('λόγος', layers: {'lemma': 'λόγος', 'gloss': 'a "quoted" word'});
    final deck = LearningDeck(Pack.open(builder.build()));
    final tsv = learningDeckTsv(deck, stableIdentity: true);
    expect(tsv, contains('"a ""quoted"" word"'));
    final profile = LearningProfile();
    expect(enrollLearningTsv(deck, profile, tsv, DateTime.utc(2026)).enrolled, 1);
    final malformed = tsv.replaceAll('"a ""quoted"" word"', '"unterminated');
    expect(enrollLearningTsv(deck, LearningProfile(), malformed, DateTime.utc(2026)).unmatched, 1);
  });

  test('the selected gloss keeps its own edition and token past both example limits', () {
    Pack witness(String id, {String later = '', bool insert = false}) {
      final b = PackBuilder(fixture(id: id).info);
      if (insert) {
        b.passage('JHN.1.0');
        b.token('?', after: ' ');
      }
      void repeat(String gloss, int n) {
        for (var i = 0; i < n; i++) {
          b.token(
            'λόγος',
            after: ' ',
            layers: {'lemma': 'λόγος', 'strong': 'G3056', 'gloss': gloss},
          );
        }
      }

      b.passage('JHN.1.1');
      repeat('word', 6);
      if (later.isNotEmpty) {
        b.passage('JHN.1.3');
        repeat(later, 13);
      }
      return Pack.open(b.build());
    }

    final first = witness('a'), second = witness('b', later: 'speech');
    final deck = LearningCollection([first, second]);
    final word = deck.words.single;
    expect(word.examples, hasLength(12));
    expect(word.gloss, 'speech');
    final source = word.attestations.first;
    expect(source.gloss, 'speech');
    expect(source.token, 6);
    for (final skill in [LearningSkill.recognition, LearningSkill.production]) {
      final e = LearningExercise.vocabulary(deck, word, skill);
      expect(e.source, same(source));
      expect(e.edition, 'b');
      expect(e.ref, 'JHN.1.3');
      expect(skill == LearningSkill.production ? e.prompt : e.answer, 'speech');
    }
    expect(learningDeckTsv(deck), endsWith('λόγος\tspeech\tb\tJHN.1.3'));
    final moved = witness('b', later: 'speech', insert: true);
    expect(source.anchor(deck, word.key, moved)?.resolve(moved), 7);
    expect(source.anchor(deck, word.key, witness('b', later: 'changed')), isNull);
    expect(source.anchor(deck, word.key, first), isNull);
    expect(source.anchor(deck, word.key, witness('b')), isNull);
  });

  test('exact cloze spelling stays separate from recognition and summary is anonymous', () {
    final deck = LearningDeck(fixture());
    final profile = LearningProfile();
    final now = DateTime.utc(2026, 1, 1);
    final exercise = deck.contextualExercises(LearningSkill.spelling).first;
    expect(exercise.prompt, contains('____'));
    expect(exercise.contextId, isNotEmpty);
    expect(exercise.accepts(exercise.answer), isTrue);
    expect(exercise.accepts('not the source form'), isFalse);
    profile.answer(exercise, LearningOutcome.correct, now);
    expect(profile.review(exercise.key, LearningSkill.recognition), isNull);
    expect(
      profile.review(exercise.key, LearningSkill.spelling, contextId: exercise.contextId)!.streak,
      1,
    );
    final skills = profile.summary(now)['skills'] as Map;
    expect((skills['spelling'] as Map)['scheduled'], 1);
    expect((skills['recognition'] as Map)['scheduled'], 0);
    expect(profile.summary(now).toString(), isNot(contains(exercise.key.id)));
  });

  test('exact accents, scope, denominator and source references', () {
    final deck = LearningDeck(fixture());
    expect(deck.total, 6);
    expect(deck.analysed, 5);
    expect(deck.words.map((w) => w.key.lemma).toSet(), {'εἰς', 'εἷς', 'λόγος'});
    final p = LearningProfile();
    final one = deck.words.singleWhere((w) => w.key.lemma == 'εἷς');
    p.declare(one.key, true);
    expect(deck.coverage(p).declared, 1);
    expect(deck.coverage(p).fraction, 0);
    expect(deck.coverage(p).includingDeclared, closeTo(1 / 6, .0001));
    expect(LearningDeck(deck.pack, passages: [0, 0]).total, 4);
    expect(LearningDeck(deck.pack, passages: []).coverage(p).fraction, isNull);
    expect(deck.word(one.key.id), same(one));
    expect(
      deck.diacriticExercises().map((e) => e.answer).toSet(),
      containsAll(['εἰς', 'εἷς']),
    );
    expect(deck.morphologyExercises(), isNotEmpty);
  });
  test('five separate UTC days, same-day/hinted attempts and lapses', () {
    final deck = LearningDeck(fixture());
    final w = deck.words.first;
    final p = LearningProfile();
    final e = LearningExercise.vocabulary(deck, w, LearningSkill.recognition);
    final now = DateTime.utc(2026, 1, 1);
    p.answer(e, LearningOutcome.assisted, now);
    p.answer(e, LearningOutcome.correct, now.add(const Duration(minutes: 11)));
    expect(p.review(w.key, e.skill)!.streak, 0);
    for (var day = 1; day <= 5; day++) {
      final time = now.add(Duration(days: day));
      p.answer(e, LearningOutcome.correct, time);
      p.answer(
        e,
        LearningOutcome.correct,
        time.add(const Duration(minutes: 5)),
      );
    }
    expect(p.status(w.key), LearningStatus.mastered);
    expect(p.review(w.key, e.skill)!.streak, 5);
    final copy = LearningProfile.fromJson(p.toJson());
    expect(copy.toJson(), p.toJson());
    final next = now.add(const Duration(days: 6));
    copy.answer(e, LearningOutcome.incorrect, next);
    expect(copy.status(w.key), LearningStatus.learning);
    expect(
      copy.review(w.key, e.skill)!.due,
      next.add(const Duration(minutes: 10)),
    );
    final reverse = LearningExercise.vocabulary(
      deck,
      w,
      LearningSkill.production,
    );
    expect(copy.review(w.key, reverse.skill), isNull);
    expect(
      () => copy.answer(e, LearningOutcome.correct, now),
      throwsArgumentError,
    );
  });
  test('due reviews before fresh, no answer leakage across language/skill', () {
    final deck = LearningDeck(fixture()), p = LearningProfile();
    final now = DateTime.utc(2026, 2, 1), word = deck.words.last;
    final e = LearningExercise.vocabulary(
      deck,
      word,
      LearningSkill.recognition,
    );
    p.answer(e, LearningOutcome.incorrect, now);
    expect(deck.session(p, now, newLimit: 0), isEmpty);
    expect(
      deck.session(p, now.add(const Duration(minutes: 11)), newLimit: 1).first,
      word,
    );
    expect(p.status(LearningKey('la', word.key.lemma)), LearningStatus.unknown);
    expect(e.accepts('not the answer'), isFalse);
    expect(e.accepts(word.gloss.toUpperCase()), isTrue);
    expect(learningDeckTsv(deck), contains('Reference'));
    expect(
      () => LearningProfile.fromJson({'version': 2}),
      throwsFormatException,
    );
  });
  test('TSV enrolls unique exact lemma-gloss without granting mastery; private aids persist', () {
    final deck = LearningDeck(fixture()), profile = LearningProfile();
    final now = DateTime.utc(2026, 1, 1);
    final imported = enrollLearningTsv(
      deck,
      profile,
      'εἰς\tinto\nεἰς\tinto\nεἷς\twrong',
      now,
    );
    expect(imported.enrolled, 1);
    expect(imported.unmatched, 1);
    final word = deck.words.singleWhere((w) => w.key.lemma == 'εἰς');
    expect(profile.status(word.key), LearningStatus.learning);
    expect(profile.review(word.key, LearningSkill.recognition)!.due, now);
    profile.setMnemonic(word.key, 'into, with iota');
    expect(
      LearningProfile.fromJson(profile.toJson()).mnemonic(word.key),
      'into, with iota',
    );
  });
  test(
    'collection shares supplied Strong IDs but isolates unattested homographs',
    () {
      final a = fixture(id: 'a', strong: true),
          b = fixture(id: 'b', strong: true);
      final collection = LearningCollection([a, b, a]);
      expect(collection.total, 12);
      expect(collection.analysed, 10);
      final logos = collection.words.singleWhere((w) => w.key.lemma == 'λόγος');
      expect(logos.count, 4);
      expect(logos.examples.map((e) => e.edition).toSet(), {'a', 'b'});
      final one = collection.words.where((w) => w.key.lemma == 'εἷς').toList();
      expect(one, hasLength(2));
      final profile = LearningProfile()..declare(one.first.key, true);
      expect(collection.coverage(profile).declared, 1);
      expect(
        collection
            .coverageByEdition(profile)
            .values
            .map((c) => c.declared)
            .toSet(),
        {0, 1},
      );
      expect(
        () => LearningCollection([a, fixture(id: 'a')]),
        throwsArgumentError,
      );
      // Old unqualified IDs stay in exports without leaking to a new edition.
      profile.declare(const LearningKey('grc', 'εἷς'), true);
      expect(profile.status(one.last.key), LearningStatus.unknown);
    },
  );

  test('context queues prioritize due evidence, preserve editions and answer identity', () {
    final deck = LearningDeck(fixture());
    final exercises = deck.morphologyExercises();
    final now = DateTime.utc(2026, 1, 1);
    final profile = LearningProfile();
    final last = exercises.last;
    profile.answer(last, LearningOutcome.incorrect, now);
    final queue = deck.contextualSession(
      profile,
      now.add(const Duration(minutes: 11)),
      skill: LearningSkill.morphology,
      limit: 1,
      newLimit: 1,
    );
    expect(queue.single.contextId, last.contextId);
    expect(queue.single.edition, 'fixture');
    expect(profile.status(last.key), LearningStatus.unknown);
    expect(
      deck.contextualSession(profile, now, skill: LearningSkill.morphology, newLimit: 0),
      isEmpty,
    );
  });

  test('WordUniverse-derived ease adapts to unaided days and lapses only', () {
    final now = DateTime.utc(2026, 1, 1);
    final review = LearningReview(due: now);
    review.answer(LearningOutcome.correct, now);
    final ease = review.easinessFactor, due = review.due;
    review.answer(LearningOutcome.correct, now.add(const Duration(minutes: 1)));
    expect(review.easinessFactor, ease);
    expect(review.due, due);
    review.answer(
      LearningOutcome.assisted,
      now.add(const Duration(minutes: 2)),
    );
    expect(review.easinessFactor, ease);
    review.answer(
      LearningOutcome.incorrect,
      now.add(const Duration(minutes: 3)),
    );
    expect(review.easinessFactor, lessThan(ease));
    expect(review.streak, 0);
    expect(
      LearningReview.fromJson(review.toJson()).easinessFactor,
      review.easinessFactor,
    );
    final legacy = review.toJson()..remove('ease');
    expect(LearningReview.fromJson(legacy).easinessFactor, 2.5);
  });
}
