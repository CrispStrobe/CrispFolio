import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'georges_parallel.dart' show loadEdition;

List<String> tokens(Pack pack, int p) {
  final layer = pack.layer('text')!;
  return [for (var i = pack.start(p); i < pack.end(p); i++) layer.value(i)];
}

Map<String, Object>? span(
  List<String> source,
  List<String> target,
  String word,
  List<WordLink> links,
) {
  final index = source.indexed
      .where((v) => v.$2.toLowerCase() == word.toLowerCase())
      .singleOrNull
      ?.$1;
  if (index == null) return null;
  final match = linkedWordSpan(index, target.length, links);
  if (match == null) return null;
  return {
    'source': index,
    'word': source[index],
    'start': match.start,
    'end': match.end,
    'tokens': target,
    'scores': match.scores,
  };
}

Map<String, Object?> align(
  Pack source,
  Pack target,
  Map<String, String> words,
  Map<String, String>? latin,
) {
  final pairs = <Bitext>[];
  final lookup = <String, (int, int, int)>{};
  final src = WordNumbers(source, {}, lemmas: latin != null, known: latin ?? const {});
  final tgt = WordNumbers(
    target,
    {},
    lemmas: latin != null,
    known: latin == null ? const {} : alignmentForms(target),
  );
  List<int> numbers(Pack pack, int p, WordNumbers ids) => [
    for (var t = pack.start(p); t < pack.end(p); t++) ids[t],
  ];

  for (var p = 0; p < source.passageCount; p++) {
    final q = alongside(source, p, target).singleOrNull;
    if (q == null || alongside(target, q, source).singleOrNull != p) continue;
    final ref = source.refs[p];
    if (!words.containsKey(ref) &&
        (p % 4 != 0 ||
            source.end(p) - source.start(p) > 45 ||
            target.end(q) - target.start(q) > 55)) {
      continue;
    }
    if (words.containsKey(ref)) lookup[ref] = (pairs.length, p, q);
    pairs.add((source: numbers(source, p, src), target: numbers(target, q, tgt)));
  }
  stderr.writeln('${target.info.id} ${pairs.length} pairs');
  final aligner = WordAligner(pairs, rounds: 2);
  for (final _ in aligner.train()) {
    // Consume every training step before reading the posterior scores.
  }
  final result = <String, Object?>{};
  for (final entry in lookup.entries) {
    final (i, p, q) = entry.value;
    result[entry.key] = {
      'ref': target.refs[q],
      'span': span(tokens(source, p), tokens(target, q), words[entry.key]!, aligner.links(i)),
    };
  }
  return result;
}

Future<void> main(List<String> args) async {
  final morphology = args.length == 3 && args.last == '--morphology';
  if (!morphology && args.length != 2) {
    throw ArgumentError('ARCHIVE_DIRECTORY CRISPEMBED_NLP_DIRECTORY [--morphology]');
  }
  final words = <String, String>{};
  for (final suite in ['passages', 'challenge', 'affection', 'parallel_trial', 'word_links']) {
    for (final line in await File('${args[1]}/georges_$suite.tsv').readAsLines()) {
      final [ref, word, ...] = line.split('\t');
      if (!RegExp(r'^[A-Z0-9]{3}\.\d+\.\d+$').hasMatch(ref)) continue;
      if (words.putIfAbsent(ref, () => word) != word) {
        throw FormatException('Conflicting targets for $ref');
      }
    }
  }
  final source = await loadEdition(args.first, 'vulgata');
  final latin = morphology ? alignmentForms(source) : null;
  final output = <String, Object>{};
  for (final id in ['luther', 'elberfelder']) {
    output[id] = align(source, await loadEdition(args.first, id), words, latin);
    stderr.writeln('Finished $id');
  }
  stdout.writeln(jsonEncode(output));
}
