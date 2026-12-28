import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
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
