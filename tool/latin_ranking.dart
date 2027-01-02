import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

class _Counts {
  int n = 0,
      tagged = 0,
      first = 0,
      ranked = 0,
      before = 0,
      after = 0,
      pos = 0,
      heads = 0,
      other = 0,
      hinted = 0,
      correctHints = 0,
      correctLinks = 0,
      labeled = 0;
  @override
  String toString() =>
      'lemma $first → $ranked / $n, lemma + features $before → $after / $tagged, POS $pos, UAS $heads, LAS $labeled / $n'
      ' · unspecified $other, suggested $hinted, correct roles $correctHints, correct role and head $correctLinks';
}

// Perseus LId values distinguish lexical entries. These are local to
// this treebank and are not the numbering in Georges or WORDS.
const _perseusVerbs = {
  'dico1': 'dicare',
  'dico2': 'dicere',
  'lego1': 'legare',
  'lego2': 'legere',
  'appello1': 'appellare',
  'appello2': 'appellere',
  'volo1': 'velle',
  'volo2': 'volare',
};

class _Homographs {
  int correct = 0, ambiguous = 0, wrong = 0, missing = 0;

  void score(String word, Iterable<LatinReading> readings, String target) {
    final options = {
      for (final r in readings)
        if (r.pos == 'verb') ...latinVerbAlternatives(word, r.lemma, features: r.features),
    };
    if (options.isEmpty) {
      missing++;
    } else if (!options.contains(target)) {
      wrong++;
    } else if (options.length > 1) {
      ambiguous++;
    } else {
      correct++;
    }
  }

  @override
  String toString() =>
      'unique correct $correct, includes target with alternatives $ambiguous, excludes target $wrong, unavailable $missing';
}

/// Compare identical candidates on exactly token-aligned sentences. No gold
/// features, dependencies or lemmas enter the ranking function.
void main(List<String> args) {
  final all = _Homographs(), lexical = _Homographs(), syntax = _Homographs();
  final context = args.skip(2).contains('--context');
  final perseus = args.skip(2).contains('--perseus-homographs');
  final sections = File(args[0]).readAsStringSync().trim().split(RegExp(r'\r?\n\r?\n'));
  final documents = File(args[1]).readAsLinesSync();
  if (documents.length != sections.length) {
    throw FormatException('Expected ${sections.length} predictions');
  }
  // The lexical-only run remains available for comparisons with older
  // benchmarks. Build a single edition with sentence boundaries for the
  // reader's phrase rules. Gold lemmas, tags and trees never enter the pack.
  final offsets = <int>[];
  Pack? book;
  if (context) {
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
    var count = 0;
    for (final (i, section) in sections.indexed) {
      offsets.add(count);
      b.passage('${i + 1}');
      for (final line in section.split('\n').where((l) => RegExp(r'^\d+\t').hasMatch(l))) {
        b.token(line.split('\t')[1], after: ' ');
        count++;
      }
    }
    book = Pack.open(b.build());
  }
  final totals = <_Counts>[_Counts(), _Counts(), _Counts()];
  var skipped = 0, lost = 0;
  for (final (s, section) in sections.indexed) {
    final rows = section
        .split('\n')
        .where((l) => RegExp(r'^\d+\t').hasMatch(l))
        .map((l) => l.split('\t'))
        .toList();
    final doc = jsonDecode(documents[s]) as Map<String, dynamic>;
    final tokens = (doc['tokens'] as List).cast<Map<String, dynamic>>();
    if (doc['text'] != rows.map((r) => r[1]).join(' ')) {
      throw FormatException('Wrong prediction for sentence $s');
    }
    if (tokens.length != rows.length || rows.indexed.any((e) => e.$2[1] != tokens[e.$1]['text'])) {
      skipped++;
      lost += rows.length;
      continue;
    }
    for (final (i, row) in rows.indexed) {
      if (row[2] == '_' || row[3] == 'PUNCT') continue;
      final readings = book == null ? latinReadings(row[1]) : latinReadingsAt(book, offsets[s] + i);
      final ranked = rankLatinReadings(readings, tokens, i);
      if (perseus && row[3] == 'VERB') {
        final id = RegExp(r'(?:^|\|)LId=([^|]+)').firstMatch(row[9])?.group(1);
        if (_perseusVerbs[id] case final target?) {
          all.score(row[1], readings, target);
          lexical.score(row[1], readings.take(1), target);
          syntax.score(row[1], ranked.take(1), target);
        }
      }
      const keys = {'Case', 'Gender', 'Number', 'Person', 'Mood', 'Voice', 'Tense'};
      final features = row[5].split('|').where((v) => keys.contains(v.split('=').first)).toSet();
      final t = tokens[i];
      final hint = latinRelationHint(tokens, i);
      final head = t['head'] == i ? 0 : (t['head'] as int) + 1;
      bool lemma(List<LatinReading> r) =>
          r.isNotEmpty && fold(r.first.lemma, 'la') == fold(row[2], 'la');
      bool exact(List<LatinReading> r) =>
          lemma(r) && r.first.features.split('|').toSet().containsAll(features);
      for (final count in [totals.first, totals[section.contains("Jerome's Vulgate") ? 1 : 2]]) {
        count.n++;
        if (lemma(readings)) count.first++;
        if (lemma(ranked)) count.ranked++;
        if (features.isNotEmpty) {
          count.tagged++;
          if (exact(readings)) count.before++;
          if (exact(ranked)) count.after++;
        }
        if (row[3] == t['pos']) count.pos++;
        if (t['dep'] == 'other') count.other++;
        if (hint != null) {
          count.hinted++;
          if (hint == row[7]) {
            count.correctHints++;
            if (int.parse(row[6]) == head) count.correctLinks++;
          }
        }
        if (int.parse(row[6]) == head) {
          count.heads++;
          if (row[7] == t['dep']) count.labeled++;
        }
      }
    }
  }
  if (perseus) {
    print('Perseus homographs, all candidates: $all');
    print('Perseus homographs, lexical: $lexical');
    print('Perseus homographs, ranked: $syntax');
  }
  print('Skipped $skipped of ${sections.length} sentences ($lost rows) due to tokenization');
  for (final (i, name) in ['All', 'Vulgate', 'Other'].indexed) {
    print('$name ${totals[i]}');
  }
}
