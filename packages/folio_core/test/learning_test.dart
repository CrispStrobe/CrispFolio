import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack fixture() {
  final b = PackBuilder(
    PackInfo(
      id: 'fixture',
      title: 'Training',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'synthetic',
      source: 'fixture',
    ),
  );
  b.passage('1');
  b.token('εἰς', after: ' ', layers: {'lemma': 'εἰς', 'gloss': 'into', 'pos': 'PREP'});
  b.token('εἷς', after: ' ', layers: {'lemma': 'εἷς', 'gloss': 'one', 'pos': 'NUM'});
  b.token('εἰς', after: ' ', layers: {'lemma': 'εἰς', 'gloss': 'into', 'pos': 'PREP'});
  b.token('?', after: ' ');
  b.passage('2');
  b.token('λόγος', after: ' ', layers: {'lemma': 'λόγος', 'gloss': 'word', 'root': 'λεγ'});
  b.token('λόγοι', after: ' ', layers: {'lemma': 'λόγος', 'gloss': 'word', 'root': 'λεγ'});
  return Pack.open(b.build());
}

void main() {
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
    expect(deck.diacriticExercises().map((e) => e.answer).toSet(), containsAll(['εἰς', 'εἷς']));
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
      p.answer(e, LearningOutcome.correct, time.add(const Duration(minutes: 5)));
    }
    expect(p.status(w.key), LearningStatus.mastered);
    expect(p.review(w.key, e.skill)!.streak, 5);
    final copy = LearningProfile.fromJson(p.toJson());
    expect(copy.toJson(), p.toJson());
    final next = now.add(const Duration(days: 6));
    copy.answer(e, LearningOutcome.incorrect, next);
    expect(copy.status(w.key), LearningStatus.learning);
    expect(copy.review(w.key, e.skill)!.due, next.add(const Duration(minutes: 10)));
    final reverse = LearningExercise.vocabulary(deck, w, LearningSkill.production);
    expect(copy.review(w.key, reverse.skill), isNull);
    expect(() => copy.answer(e, LearningOutcome.correct, now), throwsArgumentError);
  });
  test('due reviews before fresh, no answer leakage across language/skill', () {
    final deck = LearningDeck(fixture()), p = LearningProfile();
    final now = DateTime.utc(2026, 2, 1), word = deck.words.last;
    final e = LearningExercise.vocabulary(deck, word, LearningSkill.recognition);
    p.answer(e, LearningOutcome.incorrect, now);
    expect(deck.session(p, now, newLimit: 0), isEmpty);
    expect(deck.session(p, now.add(const Duration(minutes: 11)), newLimit: 1).first, word);
    expect(p.status(LearningKey('la', word.key.lemma)), LearningStatus.unknown);
    expect(e.accepts('not the answer'), isFalse);
    expect(e.accepts(word.gloss.toUpperCase()), isTrue);
    expect(learningDeckTsv(deck), contains('Reference'));
    expect(() => LearningProfile.fromJson({'version': 2}), throwsFormatException);
  });
  test('TSV enrolls unique exact lemma-gloss without granting mastery; private aids persist', () {
    final deck = LearningDeck(fixture()), profile = LearningProfile();
    final now = DateTime.utc(2026, 1, 1);
    final imported = enrollLearningTsv(deck, profile, 'εἰς\tinto\nεἰς\tinto\nεἷς\twrong', now);
    expect(imported.enrolled, 1);
    expect(imported.unmatched, 1);
    final word = deck.words.singleWhere((w) => w.key.lemma == 'εἰς');
    expect(profile.status(word.key), LearningStatus.learning);
    expect(profile.review(word.key, LearningSkill.recognition)!.due, now);
    profile.setMnemonic(word.key, 'into, with iota');
    expect(LearningProfile.fromJson(profile.toJson()).mnemonic(word.key), 'into, with iota');
  });
}
