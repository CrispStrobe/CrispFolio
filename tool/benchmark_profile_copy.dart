import 'dart:convert';
import 'package:folio_core/folio_core.dart';

void main() {
  final p = LearningProfile();
  final start = DateTime.utc(2026);
  for (var i = 1; i <= 10000; i++) {
    final word = LearningKey('grc', 'λόγος', 'G$i');
    p.enroll(word, start);
    p.saveWord(word, true);
  }
  LearningProfile legacy() => LearningProfile.fromJson(p.toJson());
  if (jsonEncode(legacy().toJson()) != jsonEncode(p.copyForEdit().toJson())) {
    throw StateError('Copy differs from serialized profile');
  }
  for (final entry in {'json': legacy, 'typed': p.copyForEdit}.entries) {
    final times = <int>[];
    for (var i = 0; i < 9; i++) {
      final timer = Stopwatch()..start();
      final copy = entry.value();
      timer.stop();
      if (!copy.saved(const LearningKey('grc', 'λόγος', 'G10000'))) {
        throw StateError('Missing word');
      }
      times.add(timer.elapsedMicroseconds);
    }
    times.sort();
    print('${entry.key} 10000 cards median ${times[4]} us');
  }
}
