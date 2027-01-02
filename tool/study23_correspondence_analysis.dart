import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected output JSON filename');
  final cases = <Map<String, Object?>>[];
  void add(String id, Map<String, Map<String, int>> table, {int dims = 2, int maxColumns = 100}) {
    final ca = correspondenceAnalysis(table, dims: dims, maxColumns: maxColumns);
    cases.add({
      'id': id,
      'table': table,
      'dims': dims,
      'max_columns': maxColumns,
      'result': {
        'retained_rows': ca.retainedRows,
        'retained_columns': ca.retainedColumns,
        'excluded_rows': ca.excludedRows,
        'input_tokens': ca.inputTokens,
        'retained_tokens': ca.retainedTokens,
        'total_inertia': ca.totalInertia,
        'eigenvalues': ca.eigenvalues,
        'explained_inertia_pct': ca.explainedInertia,
        'rows': ca.rowCoords,
        'columns': ca.colCoords,
      },
    });
  }

  add('zero', {
    'empty': {},
    'zero': {'a': 0},
  });
  add('single-row', {
    'one': {'a': 3, 'b': 7},
  });
  add('single-column', {
    'a': {'x': 7},
    'b': {'x': 3},
  });
  add('independent', {
    'a': {'x': 2, 'y': 3},
    'b': {'x': 4, 'y': 6},
  });
  add('pruned', {
    'a': {'alpha': 10, 'beta': 5},
    'b': {'alpha': 5, 'beta': 10},
    'rare': {'rare': 1},
    'empty': {},
  }, maxColumns: 2);
  add('tied-features', {
    'a': {'c': 1, 'b': 2, 'a': 3},
    'b': {'c': 3, 'b': 2, 'a': 1},
  }, maxColumns: 2);
  final diagonal = {
    'a': {'x': 5},
    'b': {'y': 5},
    'c': {'z': 5},
  };
  add('repeated-full', diagonal);
  add('repeated-split', diagonal, dims: 1);

  final b = PackBuilder(
    PackInfo(
      id: 'study23.ca',
      title: 'CA fixture',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Generated fixture',
      source: 'test',
    ),
  );
  b.passage('1.1');
  for (final w in ['a', 'a', 'b', 'outside']) {
    b.token(w);
  }
  b.passage('2.1');
  for (final w in ['b', 'b', 'a', 'ignored']) {
    b.token(w);
  }
  b.passage('3.1');
  b.token('rare');
  final pack = Pack.open(b.build());
  final input = correspondenceInput(
    [pack],
    tokenScope: {
      pack: {0, 1, 2, 4, 5, 6, 8},
    },
  );
  add('production-scope', input.table, maxColumns: 2);

  final rng = Random(2311);
  for (var k = 0; k < 48; k++) {
    final m = 2 + rng.nextInt(11);
    final n = 2 + rng.nextInt(14);
    final table = {
      for (var i = 0; i < m; i++)
        'r$i': {for (var j = 0; j < n; j++) 'f$j': rng.nextInt(4) == 0 ? 0 : rng.nextInt(50)},
    };
    add('generated-$k', table, dims: 1 + rng.nextInt(3), maxColumns: 1 + rng.nextInt(n));
  }
  File(
    args.single,
  ).writeAsStringSync(jsonEncode({'protocol': 'study23-correspondence-svd-v1', 'cases': cases}));
}
