import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

/// Local progress only. Rebuild cards from installed evidence. Never persist
/// prompts, responses, or a duplicate copy of the reading in the checkpoint.
class LearningSession {
  LearningSession._(
    this.editions,
    this.references,
    this.skill,
    this.choice,
    this.savedOnly,
    this._cards,
    this.cursor,
    this.correct, {
    this.revealed = false,
  });

  final bool revealed;

  final List<String> editions;
  final List<String>? references;
  final LearningSkill skill;
  final bool choice, savedOnly;
  final List<String> _cards;
  final int cursor, correct;
  int get total => _cards.length;

  static String _digest(LearningExercise e) => sha256
      .convert(
        utf8.encode(
          jsonEncode([
            e.key.id,
            e.skill.name,
            e.edition,
            e.ref,
            e.contextId,
            e.askSubject,
            e.prompt,
            e.answer,
            e.options,
          ]),
        ),
      )
      .toString();

  factory LearningSession.start(
    LearningVocabulary deck,
    List<int>? passages,
    List<LearningExercise> cards, {
    required bool choice,
    required bool savedOnly,
  }) {
    if (cards.isEmpty || cards.length > 30 || cards.any((e) => e.skill != cards.first.skill)) {
      throw ArgumentError('Invalid review queue');
    }
    final refs = passages == null
        ? null
        : [for (final p in passages) (deck as LearningDeck).pack.refs[p]];
    return LearningSession._(
      List.unmodifiable(deck.editions),
      refs == null ? null : List.unmodifiable(refs),
      cards.first.skill,
      choice,
      savedOnly,
      List.unmodifiable(cards.map(_digest)),
      0,
      0,
    );
  }

  LearningSession reveal() => LearningSession._(
    editions,
    references,
    skill,
    choice,
    savedOnly,
    _cards,
    cursor,
    correct,
    revealed: true,
  );

  LearningSession? advance(LearningExercise exercise, LearningOutcome outcome) {
    if (revealed && outcome != LearningOutcome.assisted) {
      throw StateError('Revealed answer requires assisted review');
    }
    if (_digest(exercise) != _cards[cursor]) throw StateError('Review card changed');
    if (cursor + 1 == total) return null;
    return LearningSession._(
      editions,
      references,
      skill,
      choice,
      savedOnly,
      _cards,
      cursor + 1,
      correct + (outcome == LearningOutcome.correct ? 1 : 0),
    );
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'editions': editions,
    'refs': ?references,
    'skill': skill.name,
    'choice': choice,
    'savedOnly': savedOnly,
    'cards': _cards,
    'cursor': cursor,
    'correct': correct,
    'revealed': revealed,
  };

  // A damaged optional checkpoint must not lock a learner out of their SRS data.
  static LearningSession? read(Object? data) {
    if (data is! Map || data['version'] != 1) return null;
    List<String>? strings(Object? v) =>
        v is List && v.isNotEmpty && v.every((e) => e is String && e.isNotEmpty)
        ? List<String>.unmodifiable(v)
        : null;
    final editions = strings(data['editions']), refs = strings(data['refs']);
    final cards = strings(data['cards']);
    final skill = LearningSkill.values.asNameMap()[data['skill']];
    final cursor = data['cursor'], correct = data['correct'];
    if (editions == null ||
        editions.toSet().length != editions.length ||
        (data['refs'] != null && (refs == null || editions.length != 1)) ||
        cards == null ||
        cards.length > 30 ||
        cards.any((c) => c.length != 64) ||
        cursor is! int ||
        cursor < 0 ||
        cursor >= cards.length ||
        correct is! int ||
        correct < 0 ||
        correct > cursor ||
        skill == null ||
        data['choice'] is! bool ||
        data['savedOnly'] is! bool ||
        data['revealed'] is! bool) {
      return null;
    }
    return LearningSession._(
      editions,
      refs,
      skill,
      data['choice'] as bool,
      data['savedOnly'] as bool,
      cards,
      cursor,
      correct,
      revealed: data['revealed'] == true,
    );
  }

  List<int>? passages(Pack pack) {
    final refs = references;
    if (refs == null) return null;
    final out = <int>[];
    for (final ref in refs) {
      final found = pack.find(ref);
      if (found.length != 1 || pack.refs[found.first] != ref) {
        throw StateError('Missing review passage');
      }
      out.add(found.first);
    }
    return out;
  }

  /// Replay the original order even after due dates and study settings change.
  /// Changed prompts, options or answers invalidate the session.
  List<LearningExercise>? restore(LearningVocabulary deck) {
    if (jsonEncode(deck.editions) != jsonEncode(editions)) return null;
    final wanted = _cards.toSet(), found = <String, LearningExercise>{};
    void consider(LearningExercise e) {
      final id = _digest(e);
      if (wanted.remove(id)) found[id] = e;
    }

    if (skill == LearningSkill.recognition || skill == LearningSkill.production) {
      for (final w in deck.words) {
        if (w.gloss.isEmpty) continue;
        consider(LearningExercise.vocabulary(deck, w, skill, multipleChoice: choice));
        if (wanted.isEmpty) break;
      }
    } else {
      for (final e in deck.contextualExercises(skill)) {
        consider(
          choice || e.options.isEmpty
              ? e
              : LearningExercise(
                  e.key,
                  e.skill,
                  e.prompt,
                  e.answer,
                  e.ref,
                  const [],
                  source: e.source,
                  askSubject: e.askSubject,
                  contextId: e.contextId,
                  edition: e.edition,
                ),
        );
        if (wanted.isEmpty) break;
      }
    }
    return wanted.isEmpty ? [for (final id in _cards) found[id]!] : null;
  }
}
