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

/// Compare identical candidates on exactly token-aligned sentences. No gold
/// features, dependencies or lemmas enter the ranking function.
void main(List<String> args) {
  final sections = File(args[0]).readAsStringSync().trim().split(RegExp(r'\r?\n\r?\n'));
  final documents = File(args[1]).readAsLinesSync();
  if (documents.length != sections.length) {
    throw FormatException('Expected ${sections.length} predictions');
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
      final readings = latinReadings(row[1]);
      final ranked = rankLatinReadings(readings, tokens, i);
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
  print('Skipped $skipped of ${sections.length} sentences ($lost rows) due to tokenization');
  for (final (i, name) in ['All', 'Vulgate', 'Other'].indexed) {
    print('$name ${totals[i]}');
  }
}
