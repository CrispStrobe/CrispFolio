import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

const _keys = {'Case', 'Gender', 'Number', 'Person', 'Mood', 'Voice', 'Tense'};

/// An explicit aspect is required. Bare Past cannot decide between
/// imperfect and perfect. Retain the strict comparison alongside this one.
Set<String> latinComparisonFeatures(String raw, {required bool harmonize}) {
  final tags = raw.split('|').toSet();
  final result = tags.where((t) => _keys.contains(t.split('=').first)).toSet();
  if (harmonize && tags.contains('Tense=Past')) {
    final tense = switch (tags.where((v) => v.startsWith('Aspect=')).firstOrNull) {
      'Aspect=Perf' => 'Perf',
      'Aspect=Imp' => 'Imp',
      _ => null,
    };
    if (tense != null) {
      result.remove('Tense=Past');
      result.add('Tense=$tense');
    }
  }
  return result;
}

class _Report {
  final buckets = [0, 0, 0, 0];
  int old = 0,
      rules = 0,
      ranked = 0,
      gains = 0,
      losses = 0,
      rare = 0,
      recovered = 0,
      lemmaFirst = 0,
      proposed = 0,
      proposedLemma = 0,
      proposedMatch = 0;
  void add(
    List<LatinReading> lexical,
    List<LatinReading> prior,
    List<LatinReading> governed,
    List<LatinReading> contextual,
    String lemma,
    Set<String> features,
    bool extra,
    List<LatinHypothesis> guesses,
  ) {
    bool same(LatinReading r) => fold(r.lemma, 'la') == lemma;
    bool match(LatinReading r) => same(r) && r.features.split('|').toSet().containsAll(features);
    if (guesses.isNotEmpty) {
      proposed++;
      if (guesses.any((g) => same(g.reading))) proposedLemma++;
      if (guesses.any((g) => match(g.reading))) proposedMatch++;
    }
    final i = lexical.indexWhere(match);
    buckets[i == 0
        ? 0
        : i > 0
        ? 1
        : lexical.any(same)
        ? 2
        : 3]++;
    if (lexical.isNotEmpty && same(lexical.first)) lemmaFirst++;
    if (extra) {
      rare++;
      if (i >= 0) recovered++;
    }
    final before = prior.isNotEmpty && match(prior.first);
    final after = contextual.isNotEmpty && match(contextual.first);
    if (before) old++;
    if (governed.isNotEmpty && match(governed.first)) rules++;
    if (after) ranked++;
    if (before && !after) losses++;
    if (!before && after) gains++;
  }

  Map<String, Object> json() => {
    'first': buckets[0],
    'lower': buckets[1],
    'featureGap': buckets[2],
    'lemmaGap': buckets[3],
    'firstLemma': lemmaFirst,
    'previousContext': old,
    'rules': rules,
    'context': ranked,
    'gains': gains,
    'losses': losses,
    'rareCandidates': rare,
    'rareMatches': recovered,
    'unknownGuesses': proposed,
    'unknownLemma': proposedLemma,
    'unknownMatch': proposedMatch,
  };
}

void main(List<String> files) {
  if (files.isEmpty) throw ArgumentError('Supply .conllu files, one per evaluation split');
  for (final path in files) {
    final bytes = File(path).readAsBytesSync();
    final b = PackBuilder(
      PackInfo(
        id: 'sample',
        title: 'Sample',
        language: 'la',
        licence: Licence.parse('LicenseRef-Unknown'),
        attribution: 'local evaluation',
        source: 'local',
      ),
    );
    final rows = <List<String>>[];
    var boundary = true;
    for (final line in const LineSplitter().convert(utf8.decode(bytes))) {
      if (line.isEmpty) {
        boundary = true;
        continue;
      }
      if (line.startsWith('#')) continue;
      final row = line.split('\t');
      if (row.length != 10) throw FormatException('Expected ten columns');
      if (int.tryParse(row[0]) == null) continue;
      if (boundary) {
        b.passage('${rows.length + 1}');
        boundary = false;
      }
      b.token(row[1], after: ' ');
      rows.add(row);
    }
    final book = Pack.open(b.build());
    final reports = <String, _Report>{};
    final watch = Stopwatch()..start();
    for (final (token, row) in rows.indexed) {
      if (row[2] == '_' || row[3] == 'PUNCT') continue;
      final strict = latinComparisonFeatures(row[5], harmonize: false);
      if (strict.isEmpty) continue;
      final mapped = latinComparisonFeatures(row[5], harmonize: true);
      final word = row[1], expected = fold(row[2], 'la');
      final regular = latinReadings(word, includeRare: false);
      final lexical = regular.isEmpty ? latinReadings(word) : regular;
      final guesses = lexical.isEmpty ? latinHypotheses(word) : const <LatinHypothesis>[];
      final prior = latinReadingsAt(book, token, contextModel: false);
      final governed = latinReadingsAt(book, token, learned: false);
      final contextual = latinReadingsAt(book, token);
      for (final (score, features) in [('strict', strict), ('mapped', mapped)]) {
        for (final group in ['all', row[3]]) {
          reports
              .putIfAbsent('$score/$group', _Report.new)
              .add(
                lexical,
                prior,
                governed,
                contextual,
                expected,
                features,
                regular.isEmpty && lexical.isNotEmpty,
                guesses,
              );
        }
      }
    }
    stdout.writeln(
      jsonEncode({
        'file': File(path).uri.pathSegments.last,
        'sha256': sha256.convert(bytes).toString(),
        'elapsedMs': watch.elapsedMilliseconds,
        'scores': reports.map((k, r) => MapEntry(k, r.json())),
      }),
    );
  }
}
