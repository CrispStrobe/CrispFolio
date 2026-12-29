import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _witness(String id, {String? author = 'Writer', String references = 'plain'}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Training $id',
      language: 'grc',
      author: author,
      references: references,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'synthetic',
      source: 'fixture',
    ),
  );
  const verb = {
    'lemma': 'λύω',
    'gloss': 'loosen',
    'pos': 'V',
    'morph': 'V-AAI-1S',
    'strong': 'G3089',
  };
  b
    ..passage('1.1.1')
    ..token('ἔλυσα', layers: verb)
    ..token(
      'λόγον',
      layers: {
        'lemma': 'λόγος',
        'gloss': 'word',
        'pos': 'N',
        'morph': 'ACC.SG',
        'relation': 'obj',
        'head': '0',
      },
    )
    ..passage('1.1.2')
    ..token('ἔλυσα', layers: verb)
    ..passage('1.2.1')
    ..token('εἰς', layers: {'lemma': 'εἰς', 'gloss': 'into'})
    ..passage('2.1.1')
    ..token('ἔλυσα', layers: verb)
    ..token('?');
  if (id == 'choices') {
    b
      ..passage('3.1.1')
      ..token('ἔπαυσα', layers: {...verb, 'lemma': 'παύω', 'gloss': 'stop', 'strong': 'G3973'})
      ..token('ἔγραψα', layers: {...verb, 'lemma': 'γράφω', 'gloss': 'write', 'strong': 'G1125'});
  }
  return Pack.open(b.build());
}

void main() {
  final library = MemoryLibrary([
    _witness('one'),
    _witness('choices', author: 'Another'),
    _witness('two'),
    _witness('other', author: 'Another'),
    _witness('dictionary', references: 'lexicon'),
    _witness('anonymous', author: 'Anonymous'),
    _witness('unnamed', author: null),
  ]);
  Future<Json> run(String cmd, [Json args = const {}]) =>
      commands.singleWhere((c) => c.name == 'learn-$cmd').call(library, {'text': 'one', ...args});

  test('multiple references and ranges count overlaps once, with invalid input rejected', () async {
    final deck = await run('deck', {'ref': '1.1.1-2;1.1.2\n1.2'});
    expect(deck['tokens'], 4);
    expect((deck['words'] as List<Json>).first['count'], 2);
    for (final scope in ['1.1;lost', '  ;  ']) {
      await expectLater(run('deck', {'ref': scope}), throwsA(isA<UserError>()));
    }
    await expectLater(run('deck', {'editions': 'two', 'ref': '1'}), throwsA(isA<UserError>()));
  });

  test('author selection and overlap respect explicit editions and exact lexical keys', () async {
    final coverage = await run('coverage', {'same_author': 'yes', 'limit': 1});
    expect(coverage['editions'], ['one', 'two']);
    expect(coverage['tokens'], 12);
    expect(coverage['unanalysed'], 2);
    expect(coverage['overlaps'], [
      {'left': 'one', 'right': 'two', 'shared_types': 1, 'left_tokens': 3, 'right_tokens': 3},
    ]);
    final highest = (coverage['priorities'] as List<Json>).single;
    expect(highest['lemma'], 'λύω');
    expect(highest['tokens'], 6);
    final declared = await run('answer', {'id': highest['id'], 'mode': 'declare'});
    final ready = await run('coverage', {
      'same_author': 'yes',
      'editions': 'two,other,two',
      'profile': jsonEncode(declared),
    });
    expect(ready['editions'], ['one', 'two']);
    expect(ready['declared'], 6);
    expect((ready['priorities'] as List<Json>).map((v) => v['lemma']), isNot(contains('λύω')));
    final restricted = await run('deck', {'same_author': 'yes', 'editions': 'other'});
    expect(restricted['editions'], ['one']);
    for (final id in ['anonymous', 'unnamed']) {
      await expectLater(run('deck', {'text': id, 'same_author': 'yes'}), throwsA(isA<UserError>()));
    }
    await expectLater(run('deck', {'same_author': 'sometimes'}), throwsA(isA<UserError>()));
    await expectLater(
      run('deck', {'same_author': 'yes', 'editions': 'lost'}),
      throwsA(isA<UserError>()),
    );
  });

  test('section readiness supports depth, limits, and ranked partial passage groups', () async {
    final words = (await run('deck'))['words'] as List<Json>;
    final declared = await run('answer', {
      'mode': 'declare',
      'id': words.singleWhere((w) => w['lemma'] == 'εἰς')['id'],
    });
    final result = await run('sections', {'profile': jsonEncode(declared), 'limit': 1});
    expect(result['total_sections'], 3);
    final chapter = (result['sections'] as List<Json>).single;
    expect(chapter['section'], '1.2');
    expect(chapter['declared'], 1);
    expect(chapter['priorities'], isEmpty);
    final grouped = await run('sections', {'depth': 1, 'ref': '1.1;1.1.2;1.2', 'suggestions': 1});
    final book = (grouped['sections'] as List<Json>).single;
    expect(book['section'], '1');
    expect(book['tokens'], 4);
    expect(book['passages'], 3);
    expect((book['priorities'] as List).single, containsPair('tokens', 2));
    await expectLater(run('sections', {'depth': 0}), throwsA(isA<UserError>()));
    await expectLater(run('sections', {'ref': 'invalid'}), throwsA(isA<UserError>()));
  });

  test('saved-only vocabulary and contextual sessions do not affect mastery', () async {
    final words = (await run('deck'))['words'] as List<Json>;
    final id = words.first['id'];
    final profile = await run('answer', {'mode': 'save', 'id': id});
    expect(profile['reviews'], isEmpty);
    expect(profile['saved'], [id]);
    for (final skill in ['recognition', 'production', 'inflection', 'principalParts']) {
      final result = await run('review', {
        'profile': jsonEncode(profile),
        'saved_only': 'yes',
        'skill': skill,
      });
      final exercises = result['exercises'] as List<Json>;
      expect(exercises, isNotEmpty, reason: skill);
      expect(exercises.every((exercise) => exercise['id'] == id), isTrue);
    }
    final removed = await run('answer', {
      'mode': 'unsave',
      'id': id,
      'profile': jsonEncode(profile),
    });
    expect(removed['reviews'], isEmpty);
    final empty = await run('review', {'saved_only': 'yes', 'profile': jsonEncode(removed)});
    expect(empty['exercises'], isEmpty);
    await expectLater(run('review', {'saved_only': 'invalid'}), throwsA(isA<UserError>()));
  });

  test('inflection, principal parts and syntax round-trip exact contexts and answers', () async {
    for (final (skill, expected) in [
      ('inflection', 'ἔλυσα'),
      ('principalParts', 'ἔλυσα'),
      ('syntax', 'obj'),
    ]) {
      final review = await run('review', {'skill': skill, 'ref': '1.1.1'});
      final exercises = review['exercises'] as List<Json>;
      final e = exercises.singleWhere((exercise) => exercise['answer'] == expected);
      expect(e['context'], isNotEmpty);
      final args = {'id': e['id'], 'skill': skill, 'answer': expected, 'ref': '1.1.1'};
      final updated = await run('answer', {...args, 'context': e['context']});
      final profile = LearningProfile.fromJson(updated);
      final summary = profile.summary(DateTime.now())['skills'] as Json;
      expect((summary[skill] as Json)['correct'], 1);
      expect((summary['recognition'] as Json)['scheduled'], 0);
      await expectLater(run('answer', {...args, 'context': 'wrong'}), throwsA(isA<UserError>()));
    }
  });

  test('contextual choices follow the profile with a per-session override', () async {
    final prefs = await commands.singleWhere((c) => c.name == 'learn-preferences').call(library, {
      'skill': 'principalParts',
      'multiple': 'yes',
    });
    final args = {'text': 'choices', 'profile': jsonEncode(prefs)};
    final withChoices = (await run('review', args))['exercises'] as List<Json>;
    final typed = (await run('review', {...args, 'multiple': 'no'}))['exercises'] as List<Json>;
    expect(withChoices, hasLength(3));
    expect(withChoices.every((e) => (e['options'] as List).length == 3), isTrue);
    expect(typed.map((e) => e['context']), withChoices.map((e) => e['context']));
    expect(typed.every((e) => (e['options'] as List).isEmpty), isTrue);
  });

  test('CLI and MCP registry round-trip exact context and isolated skill evidence', () async {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'learning-fixture',
              title: 'Training',
              language: 'grc',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'synthetic',
              source: 'fixture',
            ),
          )
          ..passage('1')
          ..token('λόγοι', after: ' ', layers: {'lemma': 'λόγος', 'gloss': 'word', 'pos': 'N'})
          ..token('εἰς', layers: {'lemma': 'εἰς', 'gloss': 'into', 'pos': 'PREP'});
    final library = MemoryLibrary([Pack.open(builder.build())]);
    final review = commands.singleWhere((c) => c.name == 'learn-review');
    final preferences = commands.singleWhere((c) => c.name == 'learn-preferences');
    final configured = await preferences.call(library, {'skill': 'spelling', 'new': 0});
    final scheduledOnly = await review.call(library, {
      'text': 'learning-fixture',
      'profile': jsonEncode(configured),
    });
    expect(scheduledOnly['exercises'], isEmpty);
    await expectLater(preferences.call(library, {'new': 100}), throwsA(isA<UserError>()));
    final answer = commands.singleWhere((c) => c.name == 'learn-answer');
    final coverage = commands.singleWhere((c) => c.name == 'learn-coverage');
    final deck = await commands.singleWhere((c) => c.name == 'learn-deck').call(library, {
      'text': 'learning-fixture',
    });
    final words = deck['words']! as List<Json>;
    final noun = words.singleWhere((word) => word['lemma'] == 'λόγος');
    final inflection = (noun['inflections']! as List<Json>).single;
    expect(inflection['form'], 'λόγοι');
    expect(inflection['pos'], 'N');
    expect(inflection['ref'], '1');
    final export = commands.singleWhere((c) => c.name == 'learn-tsv');
    final stable = await export.call(library, {'text': 'learning-fixture', 'identity': 'stable'});
    expect(stable['tsv'], contains('CrispFolio ID'));
    expect(stable['tsv'], contains('CC0-1.0'));
    await expectLater(
      export.call(library, {'text': 'learning-fixture', 'identity': 'invalid'}),
      throwsA(isA<UserError>()),
    );
    final result = await review.call(library, {'text': 'learning-fixture', 'skill': 'spelling'});
    final exercises = result['exercises']! as List<Json>;
    final exercise = exercises.first;
    expect(exercise['context'], isNotEmpty);
    final updated = await answer.call(library, {
      'text': 'learning-fixture',
      'id': exercise['id'],
      'profile': jsonEncode(configured),
      'context': exercise['context'],
      'answer': exercise['answer'],
    });
    final next = await coverage.call(library, {
      'text': 'learning-fixture',
      'profile': jsonEncode(updated),
    });
    final summary = next['review_summary']! as Map<String, Object?>;
    final skills = summary['skills']! as Map<String, Object?>;
    expect((skills['spelling']! as Map<String, Object?>)['correct'], 1);
    expect((skills['recognition']! as Map<String, Object?>)['scheduled'], 0);
    await expectLater(
      review.call(library, {'text': 'learning-fixture', 'skill': 'invalid'}),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      answer.call(library, {
        'text': 'learning-fixture',
        'id': exercise['id'],
        'skill': 'spelling',
        'context': 'invalid',
        'answer': exercise['answer'],
      }),
      throwsA(isA<UserError>()),
    );
  });
}
