import 'fold.dart';
import 'latin_tables_vm.dart' if (dart.library.js_interop) 'latin_tables_web.dart' as latin_tables;
import 'latin_verbs.dart';

Map<String, List<(String, String, String, int)>>? _patternsCache;

Map<String, List<(String, String, String, int)>> get _patterns {
  if (!latin_tables.latinMorphologyLoaded) return const {};
  return _patternsCache ??= _indexPatterns();
}

Map<String, List<(String, String, String, int)>> _indexPatterns() {
  final labels = latin_tables.latinLabelsData.trim().split('\n');
  final patterns = <String, List<(String, String, String, int)>>{};
  for (final row in latin_tables.latinAnalogyRowsData.trim().split('\n')) {
    final fields = row.split(' ');
    final label = labels[int.parse(fields[2])].split(':');
    (patterns[fields[0]] ??= []).add((fields[1], label.first, label.last, int.parse(fields[3])));
  }
  return patterns;
}

/// Candidate analyses for an otherwise unknown spelling. Never add a
/// hypothetical lemma to the dictionary or an edition annotation.
typedef LatinHypothesis = ({LatinReading reading, String? variant, int? support});

List<LatinHypothesis> latinHypotheses(String word) {
  final key = fold(word, 'la');
  if (key.length < 5 ||
      key.length > 48 ||
      !RegExp(r'^[a-z]+$').hasMatch(key) ||
      latinReadings(word).isNotEmpty) {
    return const [];
  }
  // Check all single-change candidates against the reader's lexicon.
  // A second attested lemma vetoes the spelling suggestion.
  final restored = <LatinHypothesis>{};
  final restoredLemmas = <String>{};
  for (final variant in latin_tables.sharedLatinSpellingVariants(word)) {
    for (final reading in latinReadings(variant)) {
      if (reading.pos == 'name') continue;
      restoredLemmas.add(fold(reading.lemma, 'la'));
      restored.add((reading: reading, variant: variant, support: null));
    }
  }
  if (restoredLemmas.length == 1) return restored.take(8).toList();
  // The longest supported ending wins. The learner only emits rewrites
  // with at least 30 distinct supporting lemmas and one citation ending.
  if (key.length < 6 || word.length != key.length) return const [];
  final guesses = <LatinHypothesis>{};
  final base = key.endsWith('que') ? key.substring(0, key.length - 3) : key;
  for (var length = 10; length >= 4; length--) {
    final split = base.length - length;
    if (split < 3) continue;
    final rules = _patterns[base.substring(split)];
    if (rules == null) continue;
    final stem = word.substring(0, split).toLowerCase();
    for (final (replacement, pos, features, support) in rules) {
      guesses.add((
        reading: (form: word, lemma: '$stem$replacement', pos: pos, features: features),
        variant: null,
        support: support,
      ));
    }
    break;
  }
  return guesses.toList();
}
