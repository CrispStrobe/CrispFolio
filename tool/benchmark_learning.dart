// Run outside CI with a locally supplied, edition-pinned MACULA Greek TSV.
// Only licensed importer columns enter the Pack. The input is never uploaded.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

const revision = '8423afe47b9e8f24b7772e808af45c7159a6fe7e';
const digest = '7f71504fdee8659bdd9f85342e4103d645864c2851b8205915bb298f0c004cc5';

Pack _read(File file) {
  final bytes = file.readAsBytesSync();
  if (sha256.convert(bytes).toString() != digest) throw const FormatException('Unexpected edition');
  final result = importMacula(
    const LineSplitter().convert(utf8.decode(bytes)),
    PackInfo(
      id: 'sblgnt',
      language: 'grc',
      references: 'bible',
      title: 'SBL Greek New Testament',
      licence: Licence.parse('CC-BY-4.0'),
      source:
          'https://github.com/Clear-Bible/macula-greek/blob/$revision/SBLGNT/tsv/macula-greek-SBLGNT.tsv',
      attribution:
          'SBLGNT © 2010 Society of Biblical Literature and Logos Bible Software. MACULA Greek © Biblica, Inc. CC BY 4.0.',
    ),
  );
  return Pack.open(result.pack.build());
}

/// Test review, serialization and recovery with a disposable profile only.
/// This measures the VM and local filesystem, not Flutter frames or OS eviction.
Map<String, Object> _sustain(LearningDeck deck, int rounds) {
  final folder = Directory.systemTemp.createTempSync('folio-learning-');
  try {
    final path = '${folder.path}/learning-profile.json';
    final file = File(path);
    final temp = File('$path.part');
    final select = <int>[], save = <int>[], reopen = <int>[];
    var profile = LearningProfile();
    final clock = Stopwatch();
    var answers = 0;
    for (var day = 0; day < rounds; day++) {
      final now = DateTime.utc(2026, 1, 1).add(Duration(days: day));
      clock
        ..reset()
        ..start();
      final cards = deck.session(profile, now, newLimit: 10);
      select.add(clock.elapsedMicroseconds);
      if (cards.isEmpty) throw StateError('Empty review');
      for (final word in cards) {
        final card = LearningExercise.vocabulary(deck, word, LearningSkill.recognition);
        final outcome = answers++ % 11 == 0 ? LearningOutcome.incorrect : LearningOutcome.correct;
        clock.reset();
        final next = profile.clone()..answer(card, outcome, now);
        final payload = jsonEncode(next.toJson());
        temp.writeAsStringSync(payload, flush: true);
        temp.renameSync(path);
        save.add(clock.elapsedMicroseconds);
        profile = next;
      }
      clock.reset();
      final restored = LearningProfile.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
      );
      reopen.add(clock.elapsedMicroseconds);
      if (jsonEncode(profile.toJson()) != jsonEncode(restored.toJson())) {
        throw StateError('Schedule changed on reopen');
      }
      profile = restored;
    }
    Map<String, int> latency(List<int> data) {
      data.sort();
      return {
        'samples': data.length,
        'p50_us': data[(data.length * .50).ceil() - 1],
        'p95_us': data[(data.length * .95).ceil() - 1],
        'max_us': data.last,
      };
    }

    return {
      'simulated_days': rounds,
      'selection': latency(select),
      'answer_and_save': latency(save),
      'reopen': latency(reopen),
      'final_bytes': file.lengthSync(),
    };
  } finally {
    folder.deleteSync(recursive: true);
  }
}

void main(List<String> arguments) {
  if (arguments.length == 2 && arguments.last == '--sustain') {
    final deck = LearningDeck(_read(File(arguments.first)));
    print(
      jsonEncode({'sha256': digest, ..._sustain(deck, 60), 'peak_rss_bytes': ProcessInfo.maxRss}),
    );
    return;
  }
  final pack = _read(File(arguments.single));
  final watch = Stopwatch()..start();
  final deck = LearningDeck(pack);
  final profile = LearningProfile();
  for (final word in deck.words.take(28)) {
    profile.declare(word.key, true);
  }
  final deckMs = watch.elapsedMilliseconds;
  final sections = learningSections(pack, profile);
  final books = learningSections(pack, profile, depth: 1);
  final countMs = watch.elapsedMilliseconds - deckMs;
  final john = LearningDeck(pack, passages: learningPassages(pack, 'John'));
  final mark = LearningDeck(pack, passages: learningPassages(pack, 'Mark'));
  if (books.length != 27 ||
      sections.fold<int>(0, (n, s) => n + s.coverage.total) != pack.tokenCount ||
      deck.coverage(profile).mastered != 0 ||
      john.total == 0 ||
      mark.total == 0) {
    throw StateError('Unexpected scope or token accounting');
  }
  final prompts = <String, int>{};
  for (final skill in [
    LearningSkill.inflection,
    LearningSkill.principalParts,
    LearningSkill.syntax,
  ]) {
    var count = 0;
    for (final e in deck.contextualExercises(skill)) {
      if (e.source?.form != e.answer && skill != LearningSkill.syntax ||
          e.options.isNotEmpty && !e.options.contains(e.answer)) {
        throw StateError('Prompt lost its source form');
      }
      count++;
    }
    prompts[skill.name] = count;
  }
  print(
    const JsonEncoder.withIndent('  ').convert({
      'source_revision': revision,
      'sha256': digest,
      'books': books.length,
      'chapters': sections.length,
      'passages': pack.passageCount,
      'types': deck.words.length,
      'top_28_declared': deck.coverage(profile).toJson(),
      'john_tokens': john.total,
      'mark_tokens': mark.total,
      'john_mark_overlap': john.overlapWith(mark).toJson(),
      'exercises': prompts,
      'deck_ms': deckMs,
      'section_and_book_ms': countMs,
      'total_after_import_ms': watch.elapsedMilliseconds,
      'process_peak_rss_bytes': ProcessInfo.maxRss,
    }),
  );
}
