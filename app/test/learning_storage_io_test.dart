@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('folder restarts preserve legacy and named learners with independent reviews', () async {
    final folder = await Directory.systemTemp.createTemp('folio-learn-');
    addTearDown(() => folder.delete(recursive: true));

    // Each launch gets a fresh storage adapter as well as a fresh shelf.
    Future<void> launch(Future<void> Function(Shelf) run) async {
      final shelf = await shelfWith([], storage: openFolderStorage(folder));
      try {
        await run(shelf);
      } finally {
        shelf.dispose();
      }
    }

    const word = LearningKey('grc', 'λόγος', 'G3056');
    const beginning = LearningKey('grc', 'ἀρχή', 'G746');
    const skill = LearningSkill.recognition;
    const card = LearningExercise(word, skill, 'λόγος', 'word', 'JHN.1.2', []);
    final first = DateTime.utc(2026, 1, 23, 9);
    final tomorrow = first.add(const Duration(days: 1));
    final retry = first.add(const Duration(minutes: 10));

    // Before named learners there was just one file, with no index or preferences.
    await File('${folder.path}/learning-profile.json').writeAsString(
      jsonEncode({
        'version': 1,
        'declared': <String>[],
        'saved': [word.id],
        'mnemonics': {word.id: 'my original note'},
        'reviews': <String, Object?>{},
      }),
      flush: true,
    );

    await launch((shelf) async {
      expect(shelf.activeLearner, 'Default');
      final legacy = await shelf.openLearningProfile();
      expect(legacy.saved(word), isTrue);
      expect(legacy.mnemonic(word), 'my original note');
      await shelf.updateLearningProfile((p) => p.answer(card, LearningOutcome.correct, first));

      await shelf.selectLearner('Σοφία');
      final other = await shelf.openLearningProfile();
      expect(other.saved(word), isFalse);
      expect(other.mnemonic(word), isNull);
      expect(other.review(word, skill), isNull);
      await shelf.updateLearningProfile((p) {
        p.saveWord(beginning, true);
        p.setMnemonic(word, 'δική μου σημείωση');
        p.answer(card, LearningOutcome.incorrect, first);
      });
      await shelf.toggleLearningOverlay();
    });

    await launch((shelf) async {
      expect(shelf.learningProfiles, ['Default', 'Σοφία']);
      expect(shelf.activeLearner, 'Σοφία');
      expect(shelf.learningOverlay, isTrue);
      final other = shelf.learningProfile!;
      expect(other.saved(word), isFalse);
      expect(other.saved(beginning), isTrue);
      expect(other.mnemonic(word), 'δική μου σημείωση');
      expect(other.review(word, skill)!.due, retry);

      await shelf.selectLearner('Default');
      expect(shelf.learningOverlay, isFalse);
      final legacy = await shelf.openLearningProfile();
      expect(legacy.saved(word), isTrue);
      expect(legacy.mnemonic(word), 'my original note');
      expect(legacy.saved(beginning), isFalse);
      expect(legacy.review(word, skill)!.due, tomorrow);
      await shelf.updateLearningProfile((p) => p.answer(card, LearningOutcome.correct, tomorrow));
    });

    await launch((shelf) async {
      expect(shelf.activeLearner, 'Default');
      expect(shelf.learningOverlay, isFalse);
      final review = (await shelf.openLearningProfile()).review(word, skill)!;
      expect(review.streak, 2);
      expect(review.due, tomorrow.add(const Duration(days: 3)));
      await shelf.selectLearner('Σοφία');
      expect(shelf.learningOverlay, isTrue);
      expect(shelf.learningProfile!.review(word, skill)!.due, retry);
      expect(shelf.learningProfile!.mnemonic(word), 'δική μου σημείωση');
    });

    final index = await File('${folder.path}/learning-profiles.json').readAsString();
    expect(index, isNot(contains('my original note')));
    expect(index, isNot(contains('δική μου σημείωση')));
  });
}
