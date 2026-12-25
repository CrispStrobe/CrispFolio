import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/io.dart';

/// Passage-level metrics against an incomplete list of known targets.
/// Score the passages containing matched tokens, never intervening passages.
Map<String, Object> measure(Iterable<int> ranked, Set<int> expected, Set<int> controls) {
  if (expected.isEmpty || expected.intersection(controls).isNotEmpty) {
    throw ArgumentError('Provide nonempty targets disjoint from controls');
  }
  final top = <int>{};
  for (final p in ranked) {
    top.add(p);
    if (top.length == 10) break;
  }
  final hits = top.intersection(expected).length;
  final first = top.toList().indexWhere(expected.contains);
  return {
    'returned': top.length,
    'hits': hits,
    'precision_at_10': hits / 10,
    'recall_at_10': hits / expected.length,
    'reciprocal_rank_at_10': first < 0 ? 0.0 : 1 / (first + 1),
    'control_hits': top.intersection(controls).length,
  };
}

Set<int> _refs(Pack pack, String field) {
  final out = <int>{};
  for (final ref in field.split(',')) {
    final ids = pack.resolve(ref.trim());
    if (ids.isEmpty) throw FormatException('Unknown reference in ${pack.info.id}: $ref');
    out.addAll(ids);
  }
  return out;
}

Iterable<Map<String, Object>> evaluate(
  Pack source,
  String ref,
  Pack target,
  String gold,
  String negative,
) sync* {
  final query = _refs(source, ref);
  final expected = _refs(target, gold), controls = _refs(target, negative);
  if (query.length != 1) throw FormatException('One query passage required: $ref');
  if (familyOf(source.info.language) != familyOf(target.info.language)) {
    throw const FormatException('Incompatible search languages');
  }
  final from = source.start(query.single), to = source.end(query.single);
  final lemma = source.layer('lemma~');
  final tagged =
      lemma != null &&
      target.layerNames.contains('lemma~') &&
      [for (var i = from; i < to; i++) lemma.value(i)].any((s) => s.isNotEmpty);
  for (final mode in ParallelMode.values) {
    final meta = {
      'source': source.info.id,
      'query': ref,
      'target': target.info.id,
      'gold': gold,
      'controls': negative,
      'mode': mode.name,
    };
    if (mode == ParallelMode.lemma && !tagged) {
      yield {...meta, 'skipped': 'missing lemma coverage'};
      continue;
    }
    final finder = ParallelFinder(source, target, from: from, to: to, mode: mode);
    for (final _ in finder.run()) {
      // Exhaust the incremental search before reading its ranked results.
    }
    final ranked = <int>{};
    for (final match in finder.found) {
      ranked.addAll(match.otherShared.map(target.passageOf));
      if (ranked.length >= 10) break;
    }
    yield {
      ...meta,
      ...measure(ranked, expected, controls),
      'references': [for (final p in ranked.take(10)) target.refs[p]],
    };
  }
}

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.length > 2) {
    stderr.writeln('Usage: dart run tool/benchmark_parallels.dart CASES.tsv [PACK_FOLDER]');
    exitCode = 2;
    return;
  }
  final folder = args.length == 2 ? Directory(args.last) : null;
  final library = folder == null ? FolderLibrary.standard() : FolderLibrary(folder);
  final lines = await File(args.first).readAsLines();
  for (final line in lines) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final fields = line.split('\t');
    if (fields.length != 5) throw FormatException('Expected five tab-separated fields: $line');
    final source = await library.open(fields[0]);
    final target = fields[0] == fields[2] ? source : await library.open(fields[2]);
    for (final result in evaluate(source, fields[1], target, fields[3], fields[4])) {
      stdout.writeln(jsonEncode(result));
    }
  }
}
