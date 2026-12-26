/// Offline experiment. Rank the scanner's reading against abstention.
/// No reader defaults, downloaded model or runtime training dependency.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'benchmark_metre.dart' show scheme;
import 'evaluate_prose.dart' show windows;

typedef Reading = ({String? ordinary, String? strict, String? gold});

/// Bins are indexed by (available neighbours, strict neighbours, strict centre).
/// Only centres with a proposed reading enter the conditional model.
class PassageRanker {
  final _verse = List.filled(10, 0);
  final _prose = List.filled(10, 0);

  static int? bin(List<Reading> lines, int i) {
    final row = lines[i];
    if (lines.length < 2 || (row.ordinary == null && row.strict == null)) return null;
    final left = i > 0;
    final right = i + 1 < lines.length;
    final hits =
        (left && lines[i - 1].strict != null ? 1 : 0) +
        (right && lines[i + 1].strict != null ? 1 : 0);
    return (left && right ? 4 : 0) + 2 * hits + (row.strict != null ? 1 : 0);
  }

  void train(List<Reading> lines) {
    for (var i = 0; i < lines.length; i++) {
      final key = bin(lines, i);
      if (key == null) continue;
      final counts = lines[i].gold == null ? _prose : _verse;
      counts[key]++;
    }
  }

  /// Equal class priors, add-one smoothing. This is a relative score,
  /// not the probability of an exact metrical analysis.
  double score(int key) {
    double likelihood(List<int> counts) =>
        (counts[key] + 1) / (counts.reduce((a, b) => a + b) + counts.length);
    final v = likelihood(_verse);
    return v / (v + likelihood(_prose));
  }

  String? predict(List<Reading> lines, int i) {
    final row = lines[i];
    final key = bin(lines, i);
    if (key == null || _verse[key] + _prose[key] == 0) return row.strict;
    return score(key) >= 0.5 ? row.strict ?? row.ordinary : null;
  }
}

/// Break on excluded source lines as well as book boundaries.
Iterable<List<Reading>> verses(Iterable<String> rows, Reading Function(String, String) read) sync* {
  var group = <Reading>[];
  var previous = '';
  var last = -1;
  for (final line in rows) {
    final data = jsonDecode(line) as Map<String, dynamic>;
    final parts = (data['ref'] as String).split('.');
    final number = int.parse(parts.last);
    if (parts.length != 2 || number < 1) throw const FormatException('Bad verse reference');
    if (group.isNotEmpty &&
        (data['newPoem'] == true || parts.first != previous || number != last + 1)) {
      yield group;
      group = [];
    }
    previous = parts.first;
    last = number;
    group.add(read(data['text'] as String, data['scheme'] as String));
  }
  if (group.isNotEmpty) yield group;
}

Iterable<List<Reading>> prose(Pack pack, String book, Reading Function(String) read) sync* {
  final chapters = <String, List<String>>{};
  final layer = pack.layer('text')!;
  final letter = RegExp(r'\p{L}', unicode: true);
  for (var i = 0; i < pack.passageCount; i++) {
    final parts = pack.refs[i].split('.');
    if (parts.length < 3 || parts.first != book) continue;
    final words = chapters.putIfAbsent(parts[1], () => []);
    for (var j = pack.start(i); j < pack.end(i); j++) {
      final word = layer.value(j);
      if (letter.hasMatch(word)) words.add(word);
    }
  }
  if (chapters.isEmpty) throw ArgumentError.value(book);
  for (final words in chapters.values) {
    yield windows([words], 8).map(read).toList();
  }
}

Map<String, int> evaluate(PassageRanker model, Iterable<List<Reading>> groups) {
  var addedWrong = 0;
  var total = 0, ordinary = 0, strict = 0, ranked = 0, gained = 0, lost = 0;
  for (final group in groups) {
    for (var i = 0; i < group.length; i++) {
      final row = group[i];
      bool hit(String? s) => s != null && (row.gold == null || s == row.gold);
      final before = hit(row.strict);
      final predicted = model.predict(group, i);
      final after = hit(predicted);
      if (row.strict == null && predicted != null && !after) addedWrong++;
      total++;
      if (hit(row.ordinary)) ordinary++;
      if (before) strict++;
      if (after) ranked++;
      if (before && !after) lost++;
      if (!before && after) gained++;
    }
  }
  if (total == 0) throw const FormatException('Empty sample');
  return {
    'total': total,
    'ordinary': ordinary,
    'mixed': strict,
    'ranked': ranked,
    'rescueOnly': strict + gained,
    'rescueAddedWrong': addedWrong,
    'added': gained,
    'removed': lost,
  };
}

void main(List<String> args) {
  final ranking = args.length == 4 && args.last == '--ranking';
  if ((!ranking && args.length != 3) || !['la', 'grc'].contains(args.first)) {
    stderr.writeln('Usage: evaluate_passages.dart la|grc FIXTURE_FOLDER PACK_FOLDER [--ranking]');
    exitCode = 2;
    return;
  }
  final lang = args.first;
  final latin = lang == 'la';
  final scan = latin ? scanLatinHexameter : scanGreekHexameter;
  final pack = Pack.open(
    File('${args[2]}/${latin ? "vulgata" : "lxx-brenton"}.folio').readAsBytesSync(),
  );
  if (pack.info.language != lang) throw const FormatException('Unexpected language');
  Reading read(String line, [String? gold]) =>
      (ordinary: scheme(scan(line)), strict: scheme(scan(line, mixedText: true)), gold: gold);
  List<String> rows(String split) => File('${args[1]}/$split.jsonl').readAsLinesSync();
  final model = PassageRanker();
  for (final group in [...verses(rows(lang), read), ...prose(pack, 'GEN', read)]) {
    model.train(group);
  }
  final split = '${latin ? "latin" : "greek"}_${ranking ? "ranking" : "authors"}';
  final test = verses(rows(split), read).toList();
  final controls = prose(pack, ranking ? 'NUM' : 'LEV', read).toList();
  final flat = controls.expand((g) => g).toList();
  // Place each verse between two prose windows. Score only the centre.
  var i = 0;
  var isolated = 0, rescued = 0, wrong = 0;
  for (final v in test.expand((g) => g)) {
    final group = [flat[i++ % flat.length], v, flat[i++ % flat.length]];
    final predicted = model.predict(group, 1);
    if (predicted == v.gold) isolated++;
    if (v.strict == null && predicted != null && predicted != v.gold) wrong++;
    if ((v.strict ?? predicted) == v.gold) rescued++;
  }
  stdout.writeln(
    jsonEncode({
      'language': lang,
      'split': split,
      'exactVerseHigherBetter': evaluate(model, test),
      'acceptedProseLowerBetter': evaluate(model, controls),
      'isolatedVerseExact': isolated,
      'isolatedRescueOnlyExact': rescued,
      'isolatedRescueAddedWrong': wrong,
    }),
  );
}
