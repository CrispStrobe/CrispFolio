// Run via tool/verify_learning_web.py in an isolated Chromium profile.
import 'dart:convert';
import 'dart:typed_data';

import 'package:crispfolio/data/learning_profiles.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/learning_session.dart';
import 'package:folio_core/folio_core.dart';
import 'package:web/web.dart' as web;

/// A dedicated namespace also prevents collisions if opened by hand.
class _TestFiles implements Storage {
  _TestFiles(this.base);
  final Storage base;

  @override
  String? get folder => null;
  @override
  Future<void> delete(String name) => base.delete('learning-smoke-$name');
  @override
  Future<Uint8List?> read(String name) => base.read('learning-smoke-$name');
  @override
  Future<void> write(String name, Uint8List bytes) => base.write('learning-smoke-$name', bytes);
}

void _check(bool ok, String field) {
  if (!ok) throw StateError('IndexedDB mismatch in $field');
}

Future<void> main() async {
  final phase = Uri.base.queryParameters['phase'];
  if (Uri.base.host != '127.0.0.1' || !{'write', 'restore', 'verify'}.contains(phase)) return;
  final storage = _TestFiles(await openStorage());
  final profiles = LearningProfiles(storage, () {});
  const word = LearningKey('grc', 'λόγος', 'G3056');
  const e = LearningExercise(word, LearningSkill.recognition, 'λόγος', 'word', '1', []);
  final day = DateTime.utc(2026, 1, 1, 12);
  final builder =
      PackBuilder(
          PackInfo(
            id: 'demo',
            title: 'Demo',
            language: 'grc',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'test',
            source: 'test',
          ),
        )
        ..passage('1')
        ..token('λόγος', layers: {'lemma': 'λόγος', 'gloss': 'word'})
        ..token('ἀρχή', layers: {'lemma': 'ἀρχή', 'gloss': 'beginning'});
  final deck = LearningDeck(Pack.open(builder.build()));
  await profiles.restoreOverlay();
  if (phase == 'write') {
    await profiles.updateLearningProfile((p) => p.setMnemonic(word, 'private'));
    await profiles.selectLearner('Second');
    await Future.wait([
      profiles.updateLearningProfile((p) {
        p.saveWord(word, true);
        p.answer(e, LearningOutcome.correct, day);
        p.setPreferences(const LearningPreferences(skill: LearningSkill.syntax, newLimit: 0));
      }),
      profiles.toggleLearningOverlay(),
    ]);
    final cards = [
      for (final w in deck.words) LearningExercise.vocabulary(deck, w, LearningSkill.recognition),
    ];
    final session = LearningSession.start(deck, [0], cards, choice: false, savedOnly: false);
    await profiles.startSession(profiles.learningProfile!, session);
    await profiles.gradeSession(session, cards.first, LearningOutcome.correct, day);
    await profiles.revealSession(profiles.pendingSession!);
  } else if (phase == 'restore') {
    _check(profiles.activeLearner == 'Second' && profiles.learningOverlay, 'selection');
    final profile = profiles.learningProfile!;
    _check(profile.saved(word) && profile.mnemonic(word) == null, 'privacy');
    _check(
      profile.preferences.newLimit == 0 && profile.preferences.skill == LearningSkill.syntax,
      'preferences',
    );
    final review = profile.review(word, LearningSkill.recognition)!;
    _check(review.streak == 1 && review.due == day.add(const Duration(days: 1)), 'schedule');
    final saved = profiles.pendingSession!;
    _check(saved.cursor == 1 && saved.correct == 1 && saved.revealed, 'interrupted session');
    final last = saved.restore(deck)!.last;
    await profiles.gradeSession(saved, last, LearningOutcome.assisted, day);
    await profiles.selectLearner('Default');
  } else {
    _check(!profiles.learningOverlay && profiles.activeLearner == 'Default', 'overlay isolation');
    final original = await profiles.openLearningProfile();
    _check(original.mnemonic(word) == 'private' && !original.saved(word), 'original learner');
    _check(!jsonEncode(original.summary(day)).contains('private'), 'summary privacy');
    _check(profiles.pendingSession == null, 'session isolation');
    await profiles.selectLearner('Second');
    _check(profiles.pendingSession == null, 'session completion');
    final key = deck.words.last.key;
    _check(
      profiles.learningProfile!.review(key, LearningSkill.recognition)!.assisted == 1,
      'assisted',
    );
  }
  web.document.body!.textContent = 'passed-$phase';
}
