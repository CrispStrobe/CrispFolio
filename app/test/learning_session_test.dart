import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:crispfolio/data/learning_profiles.dart';
import 'package:crispfolio/data/learning_session.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:flutter_test/flutter_test.dart';

Pack pack(String id, {String gloss = 'word'}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    ),
  );
  b
    ..passage('a')
    ..token('ὁ')
    ..token('λόγος', layers: {'lemma': 'λόγος', 'gloss': gloss})
    ..passage('b')
    ..token('ἀρχή', layers: {'lemma': 'ἀρχή', 'gloss': 'beginning'});
  return Pack.open(b.build());
}

class Delayed extends MemoryStorage {
  final started = Completer<void>(), release = Completer<void>();
  bool fail = false;
  @override
  Future<Uint8List?> read(String name) async {
    if (name == 'learning-profile.json' && !started.isCompleted) {
      started.complete();
      await release.future;
    }
    return super.read(name);
  }

  @override
  Future<void> write(String name, Uint8List bytes) async {
    if (fail) throw StateError('disk full');
    return super.write(name, bytes);
  }
}

void main() {
  final deck = LearningDeck(pack('one'));
  final cards = [
    for (final word in deck.words)
      LearningExercise.vocabulary(deck, word, LearningSkill.recognition, multipleChoice: true),
  ];
  final session = LearningSession.start(deck, [0, 1], cards, choice: true, savedOnly: false);
  final now = DateTime.utc(2026, 1, 1);
  test('resume the exact unanswered card and never grant unaided credit after reveal', () async {
    final files = MemoryStorage();
    final store = LearningProfiles(files, () {});
    await store.startSession(await store.openLearningProfile(), session);
    await store.gradeSession(session, cards.first, LearningOutcome.correct, now);
    await store.revealSession(store.pendingSession!);
    expect(store.learningProfile!.toJson(), isNot(contains('session')));
    expect(jsonEncode(store.pendingSession!.toJson()), isNot(contains('beginning')));
    await store.selectLearner('B');
    expect(store.pendingSession, isNull);
    await store.selectLearner('Default');
    final next = LearningProfiles(files, () {});
    await next.openLearningProfile();
    final saved = next.pendingSession!;
    expect(saved.cursor, 1);
    expect(saved.correct, 1);
    expect(saved.revealed, isTrue);
    expect(saved.passages(deck.pack), [0, 1]);
    expect(saved.restore(LearningDeck(pack('one', gloss: 'different'))), isNull);
    final card = saved.restore(deck)![saved.cursor];
    expect(card.options, cards.last.options);
    await expectLater(
      next.gradeSession(saved, card, LearningOutcome.correct, now),
      throwsStateError,
    );
    await next.gradeSession(saved, card, LearningOutcome.assisted, now);
    expect(next.pendingSession, isNull);
    await expectLater(
      next.gradeSession(saved, card, LearningOutcome.assisted, now),
      throwsStateError,
    );
    final reopened = LearningProfiles(files, () {});
    final progress = await reopened.openLearningProfile();
    expect(reopened.pendingSession, isNull);
    expect(progress.review(card.key, card.skill)!.assisted, 1);
    expect(progress.review(cards.first.key, cards.first.skill)!.successes, 1);
  });

  test('context cards restore across editions and reject changed order and corrupt cursors', () {
    final collection = LearningCollection([pack('one'), pack('two')]);
    final queue = collection.contextualSession(
      LearningProfile(),
      now,
      skill: LearningSkill.spelling,
      multipleChoice: false,
    );
    expect(queue, isNotEmpty);
    final s = LearningSession.start(collection, null, queue, choice: false, savedOnly: false);
    expect(s.restore(collection)!.map((e) => e.contextId), queue.map((e) => e.contextId));
    expect(s.restore(LearningCollection([pack('two'), pack('one')])), isNull);
    expect(LearningSession.read({...s.toJson(), 'cursor': s.total}), isNull);
  });

  test('late load cannot replace active learner and failed grades can be retried', () async {
    final files = Delayed();
    final store = LearningProfiles(files, () {});
    final stale = store.openLearningProfile();
    await files.started.future;
    await store.selectLearner('Second');
    final owner = store.learningProfile!;
    files.release.complete();
    expect(await stale, same(owner));
    expect(store.learningProfile, same(owner));
    await store.startSession(owner, session);
    files.fail = true;
    await expectLater(
      store.gradeSession(session, cards.first, LearningOutcome.correct, now),
      throwsStateError,
    );
    expect(store.pendingSession, same(session));
    expect(store.learningProfile!.review(cards.first.key, cards.first.skill), isNull);
    files.fail = false;
    await store.gradeSession(session, cards.first, LearningOutcome.correct, now);
    expect(store.pendingSession!.cursor, 1);
  });

  test('large learner switches isolate saved words, notes and schedules', () async {
    final files = MemoryStorage();
    final store = LearningProfiles(files, () {});
    LearningKey key(int i) => LearningKey('grc', 'λόγος', 'G$i');
    await store.updateLearningProfile((p) {
      for (var i = 1; i <= 10000; i++) {
        p.enroll(key(i), now);
        p.saveWord(key(i), true);
      }
      p.setMnemonic(key(10000), 'private');
    });
    await store.selectLearner('Other');
    expect(store.learningProfile!.saved(key(10000)), isFalse);
    expect(store.learningProfile!.mnemonic(key(10000)), isNull);
    await store.selectLearner('Default');
    expect(store.learningProfile!.saved(key(10000)), isTrue);
    expect(store.learningProfile!.review(key(10000), LearningSkill.recognition)!.due, now);
    expect(store.learningProfile!.mnemonic(key(10000)), 'private');
  });
}
