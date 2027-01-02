import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected output JSON filename');
  final rng = Random(2401);
  final tables = <CollocationContingency>[
    CollocationContingency(0, 0, 0, 0),
    CollocationContingency(2, 0, 8, 0),
    CollocationContingency(0, 5, 5, 0),
    CollocationContingency(8, 2, 2, 8),
    CollocationContingency(2, 8, 8, 2),
    CollocationContingency(4, 8, 2, 4),
    for (var i = 0; i < 512; i++)
      CollocationContingency(
        rng.nextInt(300),
        rng.nextInt(300),
        rng.nextInt(300),
        rng.nextInt(300),
      ),
  ];
  final builder = PackBuilder(
    PackInfo(
      id: 'study24.context',
      title: 'Constructed context fixture',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Generated fixture',
      source: 'test',
    ),
  )..passage('1');
  for (final word in ['anchor', 'x', 'anchor', 'x', 'the', 'z', 'z', 'z', 'x', 'x', 'x']) {
    builder.token(word);
  }
  builder.passage('2');
  builder.token('adjacent');
  final result = collocationContextAnalysis(
    [Pack.open(builder.build())],
    Query.parse('anchor'),
    window: 2,
    minFreq: 1,
  );
  File(args.single).writeAsStringSync(
    jsonEncode({
      'protocol': 'study24-collocation-opportunity-v1',
      'tables': [
        for (final t in tables) {'cells': t.toJson(), 'signed_g2': t.signedG2},
      ],
      'fixture': {
        'population': result.eligibleTokens,
        'context': result.contextTokens,
        'nodes': result.excludedNodeTokens,
        'matches': result.queryMatches,
        'rows': {
          for (final row in result.rows)
            row.score.word: {'cells': row.table.toJson(), 'signed_g2': row.score.logLikelihood},
        },
      },
    }),
  );
}
