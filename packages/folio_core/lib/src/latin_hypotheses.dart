import 'fold.dart';
import 'latin_analogy.g.dart';
import 'latin_verbs.dart';
import 'latin_verbs.g.dart' show latinLabels;

final _patterns = _indexPatterns();
final _medievalSegments = RegExp(r'[ct]i(?=[aeou])|ae|oe|e|y|i');

Iterable<String> _medievalVariants(String key) sync* {
  // Generate only one change per candidate. Longer segments take precedence
  // so an already written diphthong does not gain a second vowel.
  for (final match in _medievalSegments.allMatches(key)) {
    final replacements = switch (match[0]) {
      'ci' => const ['ti'],
      'ti' => const ['ci'],
      'ae' || 'oe' => const ['e'],
      'e' => const ['ae', 'oe'],
      'y' => const ['i'],
      'i' => const ['y'],
      _ => const <String>[],
    };
    for (final replacement in replacements) {
      yield key.replaceRange(match.start, match.end, replacement);
    }
  }
  if (key.startsWith('h')) {
    yield key.substring(1);
  } else if ('aeiouy'.contains(key[0])) {
    yield 'h$key';
  }
}

Map<String, List<(String, String, String, int)>> _indexPatterns() {
  final labels = latinLabels.trim().split('\n');
  final patterns = <String, List<(String, String, String, int)>>{};
  for (final row in latinAnalogyRows.trim().split('\n')) {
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
  if (key.length < 6 ||
      key.length > 48 ||
      !RegExp(r'^[a-z]+$').hasMatch(key) ||
      latinReadings(word).isNotEmpty) {
    return const [];
  }
  // Try at most one orthographic change, retaining the actual spelling
  // that led to a dictionary hit. Avoid a combinatorial spelling search.
  final variants = <String>{
    if (key.contains('ci')) key.replaceFirst(RegExp('ci(?=[aeou])'), 'ti'),
    if (key.contains('ti')) key.replaceFirst(RegExp('ti(?=[aeou])'), 'ci'),
    if (key.startsWith('pre')) 'prae${key.substring(3)}',
    if (key.endsWith('e')) '${key.substring(0, key.length - 1)}ae',
  };
  final guesses = <LatinHypothesis>{};
  for (final variant in variants.where((v) => v != key)) {
    for (final r in latinReadings(variant)) {
      if (r.pos != 'name') guesses.add((reading: r, variant: variant, support: null));
    }
  }
  if (guesses.isNotEmpty) return guesses.take(8).toList();
  // The broader spelling search needs agreement across dictionary hits.
  // Keep the inflection alternatives for that lemma.
  final restored = <LatinHypothesis>{};
  final restoredLemmas = <String>{};
  for (final variant in _medievalVariants(key).toSet().difference(variants)) {
    for (final reading in latinReadings(variant)) {
      if (reading.pos == 'name') continue;
      restoredLemmas.add(fold(reading.lemma, 'la'));
      restored.add((reading: reading, variant: variant, support: null));
    }
  }
  if (restoredLemmas.length == 1) return restored.take(8).toList();
  // The longest supported ending wins. The learner only emits rewrites
  // with at least 30 distinct supporting lemmas and one citation ending.
  if (word.length != key.length) return const [];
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
