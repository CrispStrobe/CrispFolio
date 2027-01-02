import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

/// Compare first readings on the same tokens, without passing the annotations
/// to the reader. Supply comma-separated spellings and one or more UD files.
Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln(
      'Usage: dart tool/latin_phrase_eval.dart form,form|--neuter-plurals [--show-regressions] ...conllu',
    );
    exitCode = 64;
    return;
  }
  final targets = args.first.split(',').map((w) => fold(w, 'la')).toSet();
  final plurals = args.first == '--neuter-plurals';
  bool selected(List<String> row) {
    if (!plurals) return targets.contains(fold(row[1], 'la'));
    final f = row[5].split('|');
    return row[3] == 'NOUN' &&
        f.contains('Gender=Neut') &&
        f.contains('Number=Plur') &&
        (f.contains('Case=Nom') || f.contains('Case=Acc'));
  }

  final lexicalByCase = <String, int>{}, phraseByCase = <String, int>{};
  final labels = <String, int>{};
  var lexical = 0, phrase = 0, baseline = 0, ranked = 0, tagged = 0;
  var total = 0;
  final regressions = args.contains('--show-regressions');
  for (final path in args.skip(1).where((p) => p != '--show-regressions')) {
    final builder = PackBuilder(
      PackInfo(
        id: 'ud',
        title: 'Sample',
        language: 'la',
        licence: Licence.parse('LicenseRef-Unknown'),
        attribution: 'in-memory evaluation',
        source: 'local',
      ),
    );
    final expected = <int, List<String>>{};
    var count = 0, passage = 0;
    // Each file contributes its own vocabulary. Retain the distinct forms
    // of omitted sentences without mixing evidence between treebanks.
    final vocabulary = <String>{};
    final sentence = <List<String>>[];
    void flush() {
      if (sentence.any(selected)) {
        builder.passage('${++passage}');
        for (final row in sentence) {
          if (selected(row) && row[2] != '_') expected[count] = row;
          // Punctuation tokens remain between their neighbours.
          builder.token(row[1], after: ' ');
          count++;
        }
      }
      sentence.clear();
    }

    final lines = File(path).openRead().transform(utf8.decoder).transform(const LineSplitter());
    await for (final line in lines) {
      if (line.isEmpty) {
        flush();
      } else if (!line.startsWith('#')) {
        final row = line.split('\t');
        if (row.length != 10) throw FormatException('Expected ten columns in $path');
        if (int.tryParse(row.first) != null) {
          vocabulary.add(row[1]);
          sentence.add(row);
        }
      }
    }
    flush();
    if (expected.isEmpty) continue;
    total += expected.length;
    builder.passage('vocabulary');
    for (final word in vocabulary) {
      builder.token(word);
    }
    final pack = Pack.open(builder.build());
    for (final MapEntry(key: i, value: row) in expected.entries) {
      final label = plurals
          ? row[5].split('|').firstWhere((f) => f.startsWith('Case='))
          : '${row[2]} ${row[3]}';
      labels.update(label, (n) => n + 1, ifAbsent: () => 1);
      final before = latinReadings(row[1]).firstOrNull;
      final after = latinReadingsAt(pack, i).firstOrNull;
      bool matches(LatinReading? r) => r != null && fold(r.lemma, 'la') == fold(row[2], 'la');
      if (matches(before)) lexical++;
      if (matches(after)) phrase++;
      final features = row[5]
          .split('|')
          .where((f) => const {'Case', 'Gender', 'Number'}.contains(f.split('=').first))
          .toSet();
      if (features.isEmpty) continue;
      tagged++;
      bool exact(LatinReading? r) =>
          matches(r) && r!.features.split('|').toSet().containsAll(features);
      if (regressions && exact(before) && !exact(after)) {
        final passage = pack.passageOf(i);
        stdout.writeln(
          '$path ${row[1]} ${row[5]} → ${after?.features} · ${pack.passageText(passage)}',
        );
      }
      if (exact(before)) {
        baseline++;
        lexicalByCase.update(label, (n) => n + 1, ifAbsent: () => 1);
      }
      if (exact(after)) {
        ranked++;
        phraseByCase.update(label, (n) => n + 1, ifAbsent: () => 1);
      }
    }
  }
  if (total == 0) {
    stdout.writeln('No annotated matches.');
    return;
  }
  stdout.writeln('Labels $labels');
  if (plurals) {
    for (final label in labels.keys) {
      stdout.writeln(
        '$label with lemma, number and gender ${lexicalByCase[label] ?? 0} → ${phraseByCase[label] ?? 0} / ${labels[label]}',
      );
    }
  }
  stdout.writeln(
    'Lemma $lexical → $phrase / $total, with case, gender and number $baseline → $ranked / $tagged',
  );
}
