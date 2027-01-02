/// Observe production KWIC windows and WordStatistics.near on frozen UD input.
/// Independent verification uses external CQP span output, not these matches.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 1) {
    throw ArgumentError('Expected directory containing frozen CQP inputs');
  }
  final dir = args.single;
  final input = jsonDecode(File('$dir/inputs.json').readAsStringSync()) as Map;
  final corpora = <Map<String, Object?>>[];
  for (final corpus in input['corpora'] as List) {
    final language = corpus['language'] as String;
    final pack = Pack.open(
      parseConllu(
        File('$dir/$language.conllu').readAsStringSync(),
        PackInfo(
          id: 'study19.$language',
          title: corpus['treebank'] as String,
          language: language,
          licence: Licence.parse(corpus['licence'] as String),
          attribution: corpus['treebank'] as String,
          source: corpus['source'] as String,
          revision: corpus['revision'] as String,
        ),
      ).build(),
    );
    final lemma = pack.layer('lemma~')!;
    final df = <String, int>{};
    for (var p = 0; p < pack.passageCount; p++) {
      final keys = {
        for (var t = pack.start(p); t < pack.end(p); t++) lemma.value(t),
      }..remove('');
      for (final key in keys) {
        df.update(key, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final adaptive = [
      for (final entry in df.entries)
        if (10 * entry.value > pack.passageCount) entry.key,
    ]..sort();
    final preset = commonFunctionWordsV1(language);
    final policies = <String, List<String>>{
      'none': [],
      'preset': preset,
      'adaptive': adaptive,
      'combined': [...preset, ...adaptive],
    };
    final statistics = WordStatistics(pack, lemmas: true);
    final cases = <Map<String, Object?>>[];
    for (final q in input['queries'] as List) {
      final query = Query.parse(q['folio'] as String);
      query.checkLayers(pack);
      final hits = query.run(pack);
      for (final distance in [1, 3, 5]) {
        final kwic = kwicFromHits(
          pack,
          hits,
          window: distance,
          sortBy: KwicSortKey.document,
          limit: 0,
        );
        cases.add({
          'query': q['id'],
          'distance': distance,
          'total_hits': kwic.totalHits,
          'lines': [
            for (final line in kwic.lines)
              {
                'ref': line.ref,
                'start': line.start,
                'end': line.end,
                'left': line.leftTokens,
                'node': line.nodeTokens,
                'right': line.rightTokens,
              },
          ],
          'policies': [
            for (final entry in policies.entries)
              {
                'policy': entry.key,
                'rows': [
                  for (final row in statistics.near(
                    hits,
                    distance: distance,
                    limit: pack.tokenCount,
                    excludeTerms: entry.value,
                  ))
                    {
                      'term': fold(row.word, language),
                      'count': row.count,
                      'expected': row.expected,
                      'weight': row.weight,
                    },
                ],
              },
          ],
        });
      }
    }
    corpora.add({
      'language': language,
      'sample_sha256': corpus['sample_sha256'],
      'tokens': pack.tokenCount,
      'passages': pack.passageCount,
      'presets': policies,
      'cases': cases,
    });
  }
  File('$dir/study19-folio.json').writeAsStringSync(
    jsonEncode({'protocol': 'cqp-window-selection-v1', 'corpora': corpora}),
  );
}
