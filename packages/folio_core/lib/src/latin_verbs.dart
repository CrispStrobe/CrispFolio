import 'fold.dart';
import 'latin_names.dart';
import 'latin_verbs.g.dart';

/// Candidate readings, never saved as supplied annotation. Quantity marks
/// cover some inflections only. An unmarked vowel may still be long.
typedef LatinReading = ({String lemma, String form, String features, String pos});
typedef LatinVerbReading = ({String lemma, String form, String features});

typedef _Stem = ({String stem, String lemma, int frequency, int table});

// Each stem occurs once per compatible inflection table. Load only the
// initial letters read, including the empty stem of sum (est, eram, ...).
class _Bucket {
  _Bucket(this.rows);
  final String rows;
  late final index = _expand();

  Map<String, List<_Stem>> _expand() {
    final out = <String, List<_Stem>>{};
    for (final row in rows.split('\n')) {
      final space = row.indexOf(' ');
      final stem = row.substring(0, space);
      var at = space + 2;
      while (at < row.length && row.codeUnitAt(at) >= 48 && row.codeUnitAt(at) <= 57) {
        at++;
      }
      final tail = row.substring(at);
      (out[fold(stem, 'la')] ??= []).add((
        stem: stem,
        lemma: tail.startsWith('=') ? tail.substring(1) : stem + tail,
        frequency: row.codeUnitAt(space + 1),
        table: int.parse(row.substring(space + 2, at)),
      ));
    }
    return out;
  }
}

final _buckets = {
  for (final rows in latinStemRows.split('\n\n'))
    if (rows.isNotEmpty) fold(rows[0], 'la'): _Bucket(rows),
};

final _labels = [
  for (final row in latinLabels.trim().split('\n'))
    (pos: row.split(':').first, features: row.split(':').last),
];

Map<String, List<(String, int)>> _table(String row) {
  final endings = <String, List<(String, int)>>{};
  for (final pair in row.split(' ')) {
    final parts = pair.split(':');
    (endings[fold(parts.first, 'la')] ??= []).add((parts.first, int.parse(parts.last)));
  }
  return endings;
}

final _tables = latinEndings.trim().split('\n').map(_table).toList();

/// Query only stem/ending splits licensed by Whitaker's WORDS. Keep
/// ambiguity, ordered by dictionary frequency, and prefer direct readings
/// over analyses obtained by splitting off an enclitic.
List<LatinReading> latinReadings(String word) {
  final surface = fold(word, 'la');
  if (surface.isEmpty || surface.length > 48) return const [];
  final readings = <LatinReading, int>{};
  void match(String text) {
    if (text.isEmpty) return;
    final bucket = _buckets[text[0]];
    for (var split = text.length; split >= 0; split--) {
      final stems = split == 0 ? _buckets[' '] : bucket;
      final entries = stems?.index[text.substring(0, split)];
      if (entries == null) continue;
      final ending = text.substring(split);
      for (final entry in entries) {
        final labels = _tables[entry.table][ending];
        if (labels == null) continue;
        for (final (suffix, index) in labels) {
          final label = _labels[index];
          final reading = (
            form: entry.stem + suffix,
            lemma: entry.lemma,
            pos: label.pos,
            features: label.features,
          );
          if ((readings[reading] ?? 100) > entry.frequency) readings[reading] = entry.frequency;
        }
      }
    }
  }

  match(surface);
  for (final name in latinNames(surface)) {
    readings[name] = 65;
  }
  if (readings.isEmpty && surface.endsWith('cum')) {
    final pronoun = surface.substring(0, surface.length - 3);
    if (const {'me', 'te', 'se', 'nobis', 'uobis', 'quo', 'qua', 'quibus'}.contains(pronoun)) {
      match(pronoun);
      readings.removeWhere((r, _) => r.pos != 'pron' || !r.features.contains('Case=Abl'));
    }
  }
  if (readings.isEmpty && surface.endsWith('dam')) {
    final base = surface.substring(0, surface.length - 3).replaceFirst(RegExp(r'n$'), 'm');
    match(base);
    final candidates = readings.keys
        .where((r) => r.pos == 'pron' && (r.lemma == 'qui' || r.lemma == 'quis'))
        .toList();
    readings.clear();
    for (final r in candidates) {
      readings[(form: surface, lemma: 'quidam', pos: 'pron', features: r.features)] = 65;
    }
  }
  if (surface == 'unusquisque') {
    readings[(
          form: surface,
          lemma: 'unusquisque',
          pos: 'pron',
          features: 'Case=Nom|Number=Sing|Gender=Masc',
        )] =
        65;
  }
  if (readings.isEmpty) {
    for (final ending in ['que', 'ue', 'ne']) {
      if (surface.endsWith(ending) && surface.length > ending.length + 1) {
        match(surface.substring(0, surface.length - ending.length));
        break;
      }
    }
  }
  int priority(LatinReading r) {
    final f = r.features;
    return readings[r]! * 10 +
        (r.pos == 'name'
            ? 0
            : f.contains('Mood=Ind') || f.contains('Case=Nom')
            ? 1
            : f.contains('Case=Voc') || f.contains('Mood=Imp')
            ? 4
            : f.contains('Number=Plur')
            ? 3
            : 2);
  }

  return readings.keys.toList()..sort((a, b) => priority(a).compareTo(priority(b)));
}

/// Preserve the original dictionary-backed active indicative query.
List<LatinVerbReading> latinVerbReadings(String word) => [
  for (final reading in latinReadings(word))
    if (reading.pos == 'verb' && reading.features.contains('Mood=Ind|Voice=Act'))
      (lemma: reading.lemma, form: reading.form, features: reading.features),
];
