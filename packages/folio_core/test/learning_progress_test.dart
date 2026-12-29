import 'dart:convert';
import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1);
  PackInfo info(String id, String author) => PackInfo(
    id: id,
    title: 'fixture',
    language: 'grc',
    author: author,
    licence: Licence.parse('CC0-1.0'),
    attribution: 'test',
    source: 'test',
  );

  test('edition assignments reject homonyms and mismatched credits', () {
    expect(studyAuthorId(info('gltp-plato-apology-burnet', 'Plato')), 'Q859');
    expect(studyAuthorId(info('unreviewed', 'Plato')), isNull);
    expect(studyAuthorId(info('gltp-plato-apology-burnet', 'Pseudo-Plato')), isNull);
    expect(
      studyAuthorId(info('rouse-greek-reader-exocortex', 'William Henry Denham Rouse')),
      'Q7945630',
    );
  });
  test('boxes respect distinct days, skill isolation and copied evidence', () {
    const key = LearningKey('grc', 'λόγος', 'G3056');
    const card = LearningExercise(key, LearningSkill.recognition, 'λόγος', 'word', '1', []);
    final p = LearningProfile()
      ..enroll(key, now)
      ..saveWord(key, true)
      ..declare(key, true)
      ..setMnemonic(key, 'private');
    for (var i = 0; i < 5; i++) {
      p.answer(card, LearningOutcome.correct, now.add(Duration(days: i)));
      expect(p.boxCounts(card.skill).indexOf(1), [1, 2, 3, 3, 4][i]);
    }
    expect(p.boxCounts(LearningSkill.production), [0, 0, 0, 0, 0]);
    final before = jsonEncode(p.toJson());
    final copy = p.copyForEdit();
    expect(jsonEncode(copy.toJson()), before);
    copy
      ..answer(card, LearningOutcome.incorrect, now.add(const Duration(days: 6)))
      ..setMnemonic(key, 'changed')
      ..saveWord(key, false);
    expect(copy.boxCounts(card.skill), [1, 0, 0, 0, 0]);
    expect(jsonEncode(p.toJson()), before);
  });
  test('guided steps require playable evidence and obey the new-card limit', () {
    final b = PackBuilder(info('test', 'test'))
      ..passage('1')
      ..token('λόγος', layers: {'lemma': 'λόγος', 'gloss': 'word'});
    final d = LearningDeck(Pack.open(b.build()));
    final p = LearningProfile();
    expect(d.playableSteps(practiceRoutes.first, p, now), [
      LearningSkill.recognition,
      LearningSkill.production,
    ]);
    expect(d.playableSteps(practiceRoutes.last, p, now), isEmpty);
    expect(d.playableSteps(practiceRoutes.first, p, now, savedOnly: true), isEmpty);
    p.setPreferences(const LearningPreferences(newLimit: 0));
    expect(d.playableSteps(practiceRoutes.first, p, now), isEmpty);
    p.enroll(d.words.first.key, now);
    expect(d.playableSteps(practiceRoutes.first, p, now), [LearningSkill.recognition]);
  });
}
