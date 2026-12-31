import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Supply a local latVUC_usfm.zip or a Latin UD .conllu test file.');
    exitCode = 64;
    return;
  }
  if (args.single.endsWith('.conllu')) {
    evaluate(File(args.single));
    return;
  }
  final entry = entryOf('vulgata');
  final file = File(args.single);
  final imported = await entry.build((uri, {range}) => file.readAsBytes());
  final book = Pack.open(imported.pack.build());
  final source = Platform.environment['FOLIO_DICTLINE'];
  final dictionary = source == null
      ? null
      : Pack.open(
          (await entryOf(
            'whitaker-la',
          ).build((uri, {range}) => File(source).readAsBytes())).pack.build(),
        );
  int alternatives = 0, reordered = 0, withheld = 0, withheldChanges = 0;
  var local = 0, wordsGlosses = 0, names = 0;
  final counts = <String, int>{};
  final words = book.layer('text')!;
  final setim = <String, int>{};
  final seas = <String>[];
  final incense = <String>[];
  var headings = 0;
  var maria = 0;
  for (var t = 0; t < book.tokenCount; t++) {
    final word = words.value(t).toLowerCase();
    final p = book.passageOf(t);
    if ((t == book.start(p) || word == 'aleph') &&
        latinReadingsAt(book, t).firstOrNull?.pos == 'letter') {
      headings++;
    }
    if (word == 'maria') {
      maria++;
      if (latinReadingsAt(book, t).firstOrNull?.lemma == 'mare') {
        seas.add(book.refs[book.passageOf(t)]);
      }
    }
    if (word == 'libanus' && latinReadingsAt(book, t).firstOrNull?.pos == 'noun') {
      incense.add(book.refs[book.passageOf(t)]);
    }
    if (word == 'setim') {
      final readings = latinReadingsAt(book, t);
      final meaning = readings.length == 1 ? readings.single.pos : 'ambiguous';
      setim.update(meaning, (n) => n + 1, ifAbsent: () => 1);
    }
    // Rank the spelling the reader sees (Levi vs levi). Report distinct
    // forms and misses case-insensitively as in earlier benchmarks.
    counts.update(words.value(t), (n) => n + 1, ifAbsent: () => 1);
  }
  stdout.writeln('Hebrew acrostic headings by occurrence: $headings');
  stdout.writeln('Setim by occurrence: $setim');
  stdout.writeln('Maria with mare first: ${seas.length}/$maria at ${seas.join(", ")}');
  stdout.writeln('Libanus with frankincense first: ${incense.join(", ")}');
  var hit = 0, multiple = 0, hints = 0, links = 0;
  final forms = <String>{};
  final misses = <String, int>{};
  final unglossed = <String, int>{};
  for (final MapEntry(key: word, value: count) in counts.entries) {
    final readings = latinReadings(word);
    final meanings = latinSentenceGlosses(word, 'en', readings, dictionary: dictionary);
    final gloss = meanings.firstOrNull;
    if (meanings.length > 1) {
      alternatives += count;
      final prior = latinSentenceGlosses(
        word,
        'en',
        readings,
        dictionary: dictionary,
        useGender: false,
      );
      final ask = latinNeedsMeaningChoice(word, readings, meanings);
      if (ask) withheld += count;
      if (prior.first != gloss) {
        if (ask) withheldChanges += count;
        reordered += count;
        stdout.writeln('Gender preference $word ($count) ${prior.first.text} → ${gloss!.text}');
      }
    }
    if (gloss != null) {
      if (gloss.words) {
        wordsGlosses += count;
      } else {
        local += count;
        if (latinNameHints(readings, 'en').isNotEmpty) names += count;
      }
    }
    if (gloss == null && readings.isNotEmpty) {
      final first = readings.first;
      final key = '${first.lemma} (${first.pos})';
      unglossed.update(key, (n) => n + count, ifAbsent: () => count);
    }
    final matches = latinWordHints(word, 'de', readings);
    if (matches.isNotEmpty) hints += count;
    if (matches.any((hint) => hint.article != null)) links += count;
    if (readings.isEmpty) {
      misses.update(word.toLowerCase(), (n) => n + count, ifAbsent: () => count);
    } else {
      hit += count;
      forms.add(word.toLowerCase());
      if (readings.length > 1) multiple += count;
    }
  }
  stdout.writeln(
    'Distinct WORDS choices on $alternatives tokens, gender changed $reordered defaults',
  );
  stdout.writeln(
    'Ambiguous capitalized nouns awaiting selection $withheld, including $withheldChanges gender changes',
  );
  stdout.writeln('Tokens with hints $hints and Georges links $links of ${book.tokenCount}');
  stdout.writeln(
    'First-reading glosses: $local built-in + $wordsGlosses WORDS = ${local + wordsGlosses}/${book.tokenCount}',
  );
  stdout.writeln(
    'Automatic glosses after capitalization check ${local + wordsGlosses - withheld}/${book.tokenCount}',
  );
  stdout.writeln('Biblical name glosses included in built-in count: $names');
  final gaps = unglossed.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  stdout.writeln(
    'Analyzed tokens without glosses by first lemma: ${gaps.take(30).map((e) => "${e.key} ${e.value}").join(", ")}',
  );
  final missing = misses.keys.toList()..sort((a, b) => misses[b]!.compareTo(misses[a]!));
  stdout.writeln(
    'Tokens with candidates $hit/${book.tokenCount} · distinct forms ${forms.length}/${forms.length + misses.length} · multiple candidates $multiple',
  );
  stdout.writeln(
    'Most frequent misses: ${missing.take(30).map((w) => "$w (${misses[w]})").join(", ")}',
  );
}

/// Evaluate lexical retrieval separately from the Vulgate coverage count.
/// Compare only categories shared with the inspector. Preserve exact values
/// (including mismatches from different treebank conventions).
void evaluate(File file) {
  const keys = {'Case', 'Gender', 'Number', 'Person', 'Mood', 'Voice', 'Tense'};
  var tokens = 0, any = 0, lemma = 0, first = 0, tagged = 0, correct = 0;
  var nameHints = 0, proper = 0, matching = 0;
  final other = <String, int>{};
  for (final line in file.readAsLinesSync()) {
    if (line.isEmpty || line.startsWith('#')) continue;
    final row = line.split('\t');
    if (row.length != 10) throw const FormatException('Expected ten CoNLL-U columns');
    if (int.tryParse(row[0]) == null || row[2] == '_' || row[3] == 'PUNCT') continue;
    tokens++;
    final readings = latinReadings(row[1]);
    final expected = fold(row[2], 'la');
    bool matches(LatinReading r) => fold(r.lemma, 'la') == expected;
    final names = latinNameHints(readings, 'en');
    if (names.isNotEmpty) {
      nameHints++;
      if (row[3] == 'PROPN') {
        proper++;
        if (readings.any((r) => r.pos == 'name' && matches(r))) matching++;
      } else {
        other.update('${row[1]} (${row[3]})', (n) => n + 1, ifAbsent: () => 1);
      }
    }
    if (readings.isNotEmpty) {
      any++;
      if (matches(readings.first)) first++;
      if (readings.any(matches)) lemma++;
    }
    final features = row[5]
        .split('|')
        .where((pair) => keys.contains(pair.split('=').first))
        .toSet();
    if (features.isEmpty) continue;
    tagged++;
    if (readings.any((r) => matches(r) && r.features.split('|').toSet().containsAll(features))) {
      correct++;
    }
  }
  final conflicts = other.keys.toList()..sort((a, b) => other[b]!.compareTo(other[a]!));
  stdout.writeln(
    'Biblical name hints $nameHints · tagged PROPN $proper · matching name lemma $matching',
  );
  stdout.writeln('Other tags: ${conflicts.take(10).map((w) => "$w × ${other[w]}").join(", ")}');
  stdout.writeln(
    'UD tokens $tokens · covered $any · first lemma $first · any lemma $lemma · lemma and all selected features $correct/$tagged',
  );
}
