part of '../commands.dart';

/// Quote one JSON argument for the Workbench Console. Its parser unescapes
/// quotes and backslashes, then interpolates variables inside arguments.
String researchScript(Json result, String table) {
  if (!RegExp(r'^[A-Za-z][A-Za-z0-9_-]*$').hasMatch(table)) {
    throw ArgumentError.value(table, 'table');
  }
  final json = jsonEncode(result['recipe'])
      .replaceAll("'", r'\u0027')
      .replaceAll(r'$', r'\u0024')
      .replaceAll(r'\', r'\\')
      .replaceAll(r'\\"', r'\\\"');
  return "research --recipe='$json' --table=$table";
}

/// Inspect a grammatical count in its original edition and subcorpus.
/// Use the same literal category as the table, including multi-valued UD tags.
String? researchExamples(Json result, String table, Json row, String column) {
  if (column != 'count' && column != 'reference_count') return null;
  if (row['unit'] != 'pack' || row[column] == 0) return null;
  final layer = row['layer'], value = row['value'];
  if (layer is! String || value is! String || !RegExp(r'^[\w,:-]+$').hasMatch(value)) return null;
  final tag = const {'pos', 'xpos', 'relation'}.contains(layer);
  if (!tag && !layer.startsWith('morph:')) return null;
  final recipe = result['recipe'] as Json;
  final step = _list(recipe, 'steps').singleWhere((s) => s['id'] == table);
  final prefix = column == 'count' ? '' : 'reference_';
  final text = row['${prefix}pack'] as String;
  final pins = recipe['pins'] as Json;
  final examples = {
    'version': 1,
    'text': text,
    'pins': {for (final id in text.split(',')) id: pins[id]},
    'steps': [
      {
        'op': 'examples',
        'id': 'kwic',
        'layer': layer,
        'value': value,
        'limit': 100,
        'structure': ?step['${prefix}structure'],
        'graph_node': ?step['${prefix}graph_node'],
      },
    ],
  };
  return researchScript({'recipe': examples}, 'kwic');
}

/// A plain-text methods appendix without quotation snippets or private notes.
/// Reproduce the selections with the pinned recipe in the full JSON run.
String researchMethods(Json result) {
  final recipe = result['recipe'] as Json;
  final tables = result['tables'] as Json;
  final lines = <String>[
    'CrispFolio ${result['engine']}',
    'Research recipe v${recipe['version']}',
    '',
    'INPUT EDITIONS',
  ];
  for (final p in _list(result, 'inputs')) {
    final backends = (p['annotation_backends'] as List<Object?>).toSet();
    lines.addAll([
      '${p['role']} · ${p['id']} · ${p['title']} (${p['language']})',
      if (p['author'] != null) 'Author · ${p['author']}',
      if (p['edition'] != null) 'Edition · ${p['edition']}',
      if (p['translator'] != null) 'Translation · ${p['translator']}',
      '${p['tokens']} tokens in ${p['passages']} passages',
      '${p['licence']} · ${p['attribution']}',
      'Revision · ${p['revision'] ?? 'unspecified'}',
      'Pack SHA-256 · ${p['sha256']}',
      if (backends.isNotEmpty) 'Recorded NLP backends · ${backends.join(', ')}',
      '',
    ]);
  }
  if (result['check_summary'] case final Json summary) {
    lines.add('Research checks passed · ${summary['passed']}/${summary['total']}');
    lines.add('Checks apply to the returned rows after filtering and limits.');
    lines.add('');
  }
  lines.add('ANALYSES');
  for (final step in _list(recipe, 'steps')) {
    final name = step['id'] as String;
    final rows = _list(tables, name);
    lines.addAll(['', '$name · ${rows.length} rows returned', jsonEncode(step)]);
    if (step['lexical_profile'] case final Json profile) {
      lines.add(
        'Lexical candidate profile v${profile['version']} · ${profile['language']} · ${profile['selection']}',
      );
    }
    if (step['anchor_profile'] case final Json profile) {
      lines.add('Tesserae anchor profile v${profile['version']} · ${profile['language']}');
      lines.add('Anchor selection preserves source token positions and rarity denominators.');
    }
    if (step['exclude_terms'] case final List<Object?> exclusions when exclusions.isNotEmpty) {
      lines.add('Lexical candidate exclusions: ${exclusions.join(', ')}.');
      lines.add('Original counts, denominators and token positions are unchanged.');
      if (step['op'] == 'ngrams') {
        lines.add('Only bundles made entirely of excluded words are hidden.');
      }
    }
    switch (step['op']) {
      case 'coverage':
        lines.add('Field presence measures coverage. It does not measure annotation accuracy.');
        for (final row in rows) {
          lines.add('${row['pack']} · ${row['layer']} · ${row['observed']}/${row['tokens']}');
        }
      case 'features':
        lines.add('Counts and rates per 10,000 observed tokens. Missing values are excluded.');
      case 'keyness':
        lines.add('Signed G² compares pooled value versus other counts among observed tokens.');
        lines.add('Positive means higher in the target. For log2 ratios only, a zero hit count');
        lines.add('adds 0.5 to all four cells. No document-level inference or multiple testing.');
      case 'richness':
        lines.add('TTR divides distinct types by tokens. MATTR averages over moving windows.');
      case 'examples':
      case 'kwic':
        final n = rows.isEmpty ? 0 : rows.first['total_hits'];
        lines.add('$n concordance spans before limiting. Offsets are zero-based, end-exclusive.');
      case 'collocations':
        lines.add('Each collocate counts once per node window, bounded by the passage.');
      case 'sketch':
        lines.add('Relations use available syntax or immediate position, recorded per edition.');
      case 'ngrams':
        lines.add('Bundles use the selected form or lemma sequence within passages.');
      case 'reuse':
      case 'semantic':
        if (step['op'] == 'semantic') {
          lines.add('Centred cosine on prepared indexes. Passages under three tokens are skipped.');
          lines.add('Retain the model and prepared vectors separately for exact reproduction.');
        } else {
          lines.add('Lexical retrieval uses local alignment, rare-word allusions or both.');
        }
        lines.add('Scores rank candidates. Markup labels concern the target span only.');
        lines.add('Neither similarity nor missing citation evidence establishes attribution.');
        for (final field in ['tier', 'marking', 'status']) {
          final counts = <String, int>{};
          for (final row in rows) {
            final key = row[field] as String;
            counts[key] = (counts[key] ?? 0) + 1;
          }
          lines.add('$field · ${jsonEncode(counts)}');
        }
      case 'graph_search':
        lines.add(
          'Structural GraphQuery matches across native or projected corpus graphs (including attached overlays).',
        );
      case 'graph_aggregate':
        lines.add(
          'Exact in-engine frequency counts or 2D cross-tabulations over structural GraphQuery matches.',
        );
    }
  }
  final unmatched = result['unmatched_reviews'] as List<Object?>;
  if (unmatched.isNotEmpty) {
    lines.add('Saved decisions outside these results · ${unmatched.length}');
  }
  return lines.join('\n');
}
