/// Run the production ReuseIndex on the frozen independent verse retrieval inputs.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

Pack buildPack(String id, List<Map<String, Object?>> rows) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Burns et al. (2021), PoetryMTEB packaging',
      source: 'https://huggingface.co/datasets/PoetryMTEB/LatinEpicIntertextualityRetrieval',
    ),
  );
  for (final row in rows) {
    b.passage(row['id'] as String);
    final words = RegExp(r'[\p{L}\p{N}]+', unicode: true)
        .allMatches(row['text'] as String)
        .map((m) => m.group(0)!)
        .toList();
    if (words.isEmpty) throw StateError('Empty token stream: ${row['id']}');
    for (final word in words) {
      b.token(word, after: ' ');
    }
  }
  return Pack.open(b.build());
}

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected output directory');
  final dir = args.single;
  final groups = <String, List<Map<String, Object?>>>{};
  final queries = <Map<String, Object?>>[];
  for (final line in File('$dir/input.jsonl').readAsLinesSync()) {
    final row = (jsonDecode(line) as Map).cast<String, Object?>();
    if (row['role'] == 'source') {
      (groups[row['group'] as String] ??= []).add(row);
    } else if (row['role'] == 'query') {
      queries.add(row);
    } else {
      throw StateError('Unknown role');
    }
  }
  final packs = [for (final entry in groups.entries) buildPack(entry.key, entry.value)];
  final byId = {for (final p in packs) p.info.id: p};
  final indexes = [
    for (final feature in [ReuseFeature.char, ReuseFeature.surface])
      ReuseIndex.build(
        packs,
        recipe: ReuseRecipe(
          mode: ReuseMode.verbatim,
          minAlignedTokens: 3,
          feature: feature,
          maxResults: 200,
        ),
      ),
  ];
  final rankings = <String, List<String>>{};
  for (final row in queries) {
    final id = row['id'] as String;
    final target = buildPack(id, [row]);
    final best = <String, double>{};
    for (final index in indexes) {
      final matches = index.scan(
        target,
        accept: (m) {
          final source = byId[m.sourceId]!;
          // Only count alignments contained in one candidate verse.
          final passage = source.passageOf(m.sourceStart);
          return m.sourceEnd <= source.end(passage);
        },
      );
      for (final m in matches) {
        if (!m.score.isFinite) throw StateError('Non-finite reuse score');
        if (m.score > (best[m.sourceRef] ?? double.negativeInfinity)) {
          best[m.sourceRef] = m.score;
        }
      }
    }
    final sorted = best.entries.toList()
      ..sort((a, b) {
        final score = b.value.compareTo(a.value);
        return score != 0 ? score : a.key.compareTo(b.key);
      });
    rankings[id] = [for (final item in sorted.take(10)) item.key];
  }
  File('$dir/folio.json').writeAsStringSync(jsonEncode(rankings));
}
