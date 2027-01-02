part of '../commands.dart';

List<Json> _overlaySources(List<GraphOverlay> overlays) => [
  for (final o in overlays) _source(o.info),
];

Future<List<GraphOverlay>> _overlaysOf(Library library, String textId) =>
    overlaysFor(library, textId, forStore: isMcpStoreMode());

String _graphSanitizeCell(String value) {
  final flat = value.replaceAll('\t', ' ').replaceAll('\r', ' ').replaceAll('\n', ' ');
  if (flat.isNotEmpty && const {'=', '+', '-', '@'}.contains(flat[0])) return "'$flat";
  return flat;
}

String _graphCsvCell(String value) {
  final safe = _graphSanitizeCell(value);
  if (safe.contains(',') || safe.contains('"')) return '"${safe.replaceAll('"', '""')}"';
  return safe;
}

List<String> _parseGraphFeatures(Object? raw) {
  if (raw is! String || raw.trim().isEmpty) return const [];
  final out = <String>[];
  final seen = <String>{};
  for (final part in raw.split(',')) {
    final name = part.trim();
    if (name.isNotEmpty && seen.add(name)) out.add(name);
  }
  return out;
}

String? _validateGraphFeatures(CorpusGraph g, List<String> features) {
  if (features.isEmpty) return null;
  final valid = g.nodeFeatureNames.toSet();
  final bad = [
    for (final f in features)
      if (!valid.contains(f)) f,
  ];
  if (bad.isEmpty) return null;
  return 'Unknown feature${bad.length == 1 ? '' : 's'} ${bad.map((f) => '"$f"').join(', ')}. '
      'Available: ${g.nodeFeatureNames.join(', ')}';
}

Map<String, String> _projectGraphFeatures(CorpusGraph g, int node, List<String> features) => {
  for (final f in features) f: ?g.featureValue(f, node),
};

String formatGraphMatchesTsv(Json result) {
  final buf = StringBuffer();
  void writeItem(Json item) {
    final src = item['source'] as Json? ?? const <String, Object?>{};
    final edition = _graphSanitizeCell('${src['id'] ?? ''}');
    final licence = _graphSanitizeCell('${src['licence'] ?? ''}');
    final attribution = _graphSanitizeCell('${src['attribution'] ?? ''}');
    buf.writeln('# edition=$edition\tlicence=$licence\tattribution=$attribution');
    if (item['overlays'] is List) {
      for (final overlay in _list(item, 'overlays')) {
        buf.writeln(
          '# layer=${_graphSanitizeCell("${overlay['id']}")}\tlicence=${_graphSanitizeCell("${overlay['licence']}")}\tattribution=${_graphSanitizeCell("${overlay['attribution']}")}',
        );
      }
    }
    if (item['totalMatches'] != null) {
      buf.writeln('edition\ttotal_matches');
      buf.writeln('$edition\t${item['totalMatches']}');
      return;
    }
    final featCols = (item['features'] as List?)?.cast<String>() ?? const <String>[];
    buf.writeln(
      [
        'edition',
        'ref',
        'node_ids',
        'node_types',
        'text',
        for (final f in featCols) _graphSanitizeCell(f),
      ].join('\t'),
    );
    for (final m in _list(item, 'matches')) {
      final nodes = _list(m, 'nodes');
      final ref = _graphSanitizeCell('${m['ref'] ?? ''}');
      final ids = [for (final n in nodes) '${n['id']}'].join(',');
      final types = [for (final n in nodes) '${n['type']}'].join(',');
      final text = _graphSanitizeCell([for (final n in nodes) '${n['text'] ?? ''}'].join(' | '));
      final extra = [
        for (final f in featCols)
          _graphSanitizeCell(
            [for (final n in nodes) ((n['features'] as Map?)?[f] ?? '').toString()].join(' | '),
          ),
      ];
      buf.writeln([edition, ref, ids, types, text, ...extra].join('\t'));
    }
  }

  if (result['results'] != null) {
    for (final item in _list(result, 'results')) {
      writeItem(item);
    }
  } else {
    writeItem(result);
  }
  return buf.toString().replaceFirst(RegExp(r'\n$'), '');
}

String formatGraphAggregationDelimited(Json result, {required bool csv}) {
  final sep = csv ? ',' : '\t';
  String cell(String s) => csv ? _graphCsvCell(s) : _graphSanitizeCell(s);
  final src = result['source'] as Json? ?? const <String, Object?>{};
  final groupBy = '${result['groupBy'] ?? ''}';
  final crossBy = result['crossBy'] as String?;
  final buf = StringBuffer();
  if (!csv) {
    buf.writeln(
      '# edition=${_graphSanitizeCell('${src['id'] ?? ''}')}'
      '\tlicence=${_graphSanitizeCell('${src['licence'] ?? ''}')}'
      '\tgroup_by=${_graphSanitizeCell(groupBy)}'
      '${crossBy == null ? '' : '\tcross_by=${_graphSanitizeCell(crossBy)}'}'
      '\ttotal=${result['totalMatches']}',
    );
    if (result['overlays'] is List) {
      for (final overlay in _list(result, 'overlays')) {
        buf.writeln(
          '# layer=${_graphSanitizeCell("${overlay['id']}")}'
          '\tlicence=${_graphSanitizeCell("${overlay['licence']}")}'
          '\tattribution=${_graphSanitizeCell("${overlay['attribution']}")}',
        );
      }
    }
  }
  final matrix = result['matrix'] as Map<String, Object?>?;
  if (crossBy != null && matrix != null) {
    final colTotals = <String, int>{};
    for (final row in matrix.values) {
      if (row is Map<String, Object?>) {
        for (final e in row.entries) {
          colTotals[e.key] = (colTotals[e.key] ?? 0) + (e.value as int? ?? 0);
        }
      }
    }
    final cols = colTotals.keys.toList()
      ..sort((a, b) {
        final cmp = (colTotals[b] ?? 0).compareTo(colTotals[a] ?? 0);
        return cmp != 0 ? cmp : a.compareTo(b);
      });
    buf.writeln(
      [cell('$groupBy\\$crossBy'), for (final c in cols) cell(c), cell('total')].join(sep),
    );
    for (final entry in _list(result, 'counts')) {
      final rowKey = '${entry['value']}';
      final rowMap = matrix[rowKey] as Map<String, Object?>? ?? const {};
      buf.writeln(
        [cell(rowKey), for (final c in cols) '${rowMap[c] ?? 0}', '${entry['count']}'].join(sep),
      );
    }
  } else {
    buf.writeln([cell('value'), cell('count')].join(sep));
    for (final entry in _list(result, 'counts')) {
      buf.writeln([cell('${entry['value']}'), '${entry['count']}'].join(sep));
    }
  }
  return buf.toString().trimRight();
}

final List<Command> _graphCommands = [
  Command(
    'profile',
    'describe_corpus',
    'Inspect an installed text\'s annotated corpus graph schema: node types (otype), overlapping '
        'hierarchy matrix, token/node/edge features, value distributions, verified example queries, '
        'and edition/licence provenance. Fully offline, no LLM required.',
    const [
      _text,
      Param('top', 'Most frequent values to show per feature', type: 'integer', fallback: 10),
      Param('samples', 'Sample attested nodes per type', type: 'integer', fallback: 3),
      Param('format', 'json or markdown', fallback: 'json'),
    ],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      final profile = CorpusProfile.of(
        pack,
        overlays: overlays,
        topValues: (a['top'] as int).clamp(1, 100),
        sampleNodes: (a['samples'] as int).clamp(0, 20),
      );
      final json = profile.toJson();
      if (a['format'] == 'markdown') {
        return {...json, 'markdown': profile.toMarkdown()};
      }
      return json;
    },
    (r) => r['markdown'] is String
        ? r['markdown']! as String
        : const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'features',
    'list_features',
    'List all token layers, node features, and directed edge features in an installed text, '
        'with value types, coverage, cardinalities, and descriptions.',
    const [_text, Param('kind', 'Filter: all, node, token, or edge', fallback: 'all')],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      final profile = CorpusProfile.of(pack, overlays: overlays, topValues: 5, sampleNodes: 0);
      final kind = (a['kind'] as String).toLowerCase();
      final items = <Map<String, Object?>>[
        if (kind == 'all' || kind == 'node' || kind == 'token')
          for (final f in profile.features)
            if (kind == 'all' ||
                (kind == 'token' && f.kind == 'token_layer') ||
                (kind == 'node' && f.kind == 'node_feature'))
              f.toJson(),
        if (kind == 'all' || kind == 'edge')
          for (final e in profile.edges) e.toJson(),
      ];
      return {
        'source': _source(pack.info),
        if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
        'nodeTypes': [
          for (final t in profile.nodeTypes) {'type': t.type, 'count': t.count},
        ],
        'features': items,
      };
    },
    (r) => [
      for (final f in _list(r, 'features'))
        '${'${f['name']}'.padRight(18)} ${'${f['kind']}'.padRight(13)} '
            '${'${f['valueType']}'.padRight(5)} ${f['populatedCount']} values '
            '(${f['distinctCount']} distinct)  ${f['description'] ?? ''}',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'values',
    'feature_values',
    'Return the exact value frequency distribution, tagset glosses, and sample nodes for one '
        'feature in an installed text.',
    const [
      _text,
      Param('feature', 'Feature name (from list_features)', required: true),
      Param('type', 'Optional node type filter (e.g. clause, word, verse)'),
      Param('limit', 'Most frequent values to show', type: 'integer', fallback: 30),
    ],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      final g = CorpusGraph.of(pack, overlays: overlays);
      final feat = a['feature'] as String;
      final nodeType = a['type'] as String?;
      if (nodeType != null && !g.nodeTypes.contains(nodeType)) {
        throw UserError('Unknown node type "$nodeType". Available: ${g.nodeTypes.join(', ')}');
      }
      final isNodeFeat = g.nodeFeatureNames.contains(feat);
      final isEdgeFeat = !isNodeFeat && g.edgeFeatureNames.contains(feat);
      if (!isNodeFeat && !isEdgeFeat) {
        final available = [...g.nodeFeatureNames, ...g.edgeFeatureNames];
        throw UserError('Unknown feature "$feat". Available: ${available.join(', ')}');
      }
      final counts = isEdgeFeat
          ? g.edgeValueCounts(feat)
          : g.featureValueCounts(feat, type: nodeType);
      final sorted = counts.entries.toList()
        ..sort((x, y) => y.value != x.value ? y.value.compareTo(x.value) : x.key.compareTo(y.key));
      final limit = (a['limit'] as int).clamp(1, 500);
      final total = counts.values.fold<int>(0, (x, y) => x + y);
      return {
        'source': _source(pack.info),
        if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
        'feature': feat,
        'kind': isEdgeFeat ? 'edge' : 'node',
        'type': ?nodeType,
        'totalPopulated': total,
        'distinctCount': counts.length,
        'values': [
          for (final e in sorted.take(limit))
            {'value': e.key, 'count': e.value, 'gloss': ?decodeKnownTag(feat, e.key)},
        ],
        if (sorted.length > limit) 'more': sorted.length - limit,
      };
    },
    (r) => [
      '${r['feature']}: ${r['totalPopulated']} populated, ${r['distinctCount']} distinct',
      for (final v in _list(r, 'values'))
        '  ${'${v['count']}'.padLeft(7)}  ${v['value']}${v['gloss'] == null ? '' : '  (${v['gloss']})'}',
      if (r['more'] != null) '  … ${r['more']} more values',
      _credit(r),
    ].join('\n'),
  ),
  Command(
    'graph-search',
    'search_graph',
    'Run a declarative structural and topological graph query (Text-Fabric template syntax) '
        'across overlapping hierarchies, discontinuous spans, k-near proximity (<k:, :k>, =k:, '
        ':k=, :k:), directed/bidirectional edges, and quantifiers (/without/, /with/ ... /or/, '
        '/where/ ... /have/). Supports dry_run validation, count_only, pagination, and named '
        'search scopes (scope:<name|facet-expr>).',
    const [
      Param(
        'text',
        'Id of one installed text, comma-separated edition IDs, all, or scope:<name|facet-expr>',
        required: true,
      ),
      Param(
        'query',
        'Structural query template (indentation = containment [[; <> = crosses boundary; -edge> = edge)',
        required: true,
      ),
      Param('count_only', 'yes: return exact hit counts without listing matches', fallback: 'no'),
      Param(
        'dry_run',
        'yes: parse and validate the template against the corpus schema without running a search',
        fallback: 'no',
      ),
      Param('offset', 'Matches to skip for pagination', type: 'integer', fallback: 0),
      Param('limit', 'Maximum matches to return per text', type: 'integer', fallback: 25),
      Param('format', 'text, tsv, or json', fallback: 'text'),
      Param('fmt', 'Optional Text-Fabric text format (from profile/describe_corpus)'),
      Param(
        'features',
        'Optional comma-separated feature names to include per matched node (e.g. typ,lemma,sp)',
      ),
    ],
    (library, a) async {
      final fmt = (a['format'] as String).toLowerCase();
      if (!const {'text', 'tsv', 'json'}.contains(fmt)) {
        throw UserError('Unknown format "$fmt". Use text, tsv, or json');
      }
      final textFmt = (a['fmt'] as String?)?.trim();
      final reqFeatures = _parseGraphFeatures(a['features']);
      final rawQuery = a['query'] as String;
      final dryRun = ((a['dry_run'] as String?) ?? 'no').toLowerCase() == 'yes';
      final countOnly = ((a['count_only'] as String?) ?? 'no').toLowerCase() == 'yes';
      final offset = a['offset'] as int;
      final limit = (a['limit'] as int).clamp(1, 500);
      final rawText = (a['text'] as String).trim();
      ResolvedSearchScope? resolvedScope;
      final List<String> ids;
      var singleExplicit = false;
      if (rawText.startsWith('scope:')) {
        resolvedScope = _resolveScopeSpec(library, rawText);
        ids = resolvedScope.matchedIds;
      } else {
        final wanted = rawText.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
        if (wanted.isEmpty) throw UserError('Provide at least one text ID');
        final all = wanted.contains('all');
        ids = all ? _readable(library) : wanted;
        singleExplicit = !all && wanted.length == 1;
      }

      if (dryRun) {
        final checks = <Json>[];
        for (final id in ids) {
          final pack = singleExplicit ? await library.open(id) : await openOnce(library, id);
          final overlays = await _overlaysOf(library, pack.info.id);
          final g = CorpusGraph.of(pack, overlays: overlays);
          final check = GraphQuery.inspect(rawQuery, g);
          var valid = check.valid;
          var error = check.error;
          if (valid &&
              textFmt != null &&
              textFmt.isNotEmpty &&
              !g.textFormats.containsKey(textFmt)) {
            valid = false;
            error = 'Unknown text format "$textFmt". Available: ${g.textFormats.keys.join(', ')}';
          }
          if (valid) {
            if (_validateGraphFeatures(g, reqFeatures) case final featErr?) {
              valid = false;
              error = featErr;
            }
          }
          checks.add({
            'source': _source(pack.info),
            if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
            ...check.toJson(),
            'valid': valid,
            'error': ?error,
          });
        }
        final payload = singleExplicit
            ? {...checks.single, 'query': rawQuery}
            : <String, Object?>{
                'query': rawQuery,
                'results': checks,
                if (resolvedScope != null) 'scope': resolvedScope.toJson(),
              };
        if (fmt == 'json') return {...payload, 'format': 'json'};
        return payload;
      }

      final GraphQuery parsed;
      try {
        parsed = GraphQuery.parse(rawQuery);
      } on FormatException catch (e) {
        throw UserError('Invalid graph query: ${e.message}');
      }

      final results = <Json>[];
      final skipped = <String, String>{};
      for (final id in ids) {
        final pack = singleExplicit ? await library.open(id) : await openOnce(library, id);
        final overlays = await _overlaysOf(library, pack.info.id);
        final g = CorpusGraph.of(pack, overlays: overlays);
        if (textFmt != null && textFmt.isNotEmpty && !g.textFormats.containsKey(textFmt)) {
          final msg = 'Unknown text format "$textFmt". Available: ${g.textFormats.keys.join(', ')}';
          if (singleExplicit) throw UserError('${pack.info.id}: $msg');
          skipped[id] = msg;
          continue;
        }
        if (_validateGraphFeatures(g, reqFeatures) case final featErr?) {
          if (singleExplicit) throw UserError('${pack.info.id}: $featErr');
          skipped[id] = featErr;
          continue;
        }
        try {
          parsed.validate(g);
        } on FormatException catch (e) {
          if (singleExplicit) throw UserError('${pack.info.id}: ${e.message}');
          skipped[id] = e.message;
          continue;
        }
        if (countOnly) {
          final total = parsed.count(g, isCancelled: isRequestCancelled);
          results.add({
            'source': _source(pack.info),
            if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
            'totalMatches': total,
          });
        } else {
          final hits = parsed
              .run(g, offset: offset, limit: limit + 1, isCancelled: isRequestCancelled)
              .toList();
          final hasMore = hits.length > limit;
          final page = hasMore ? hits.sublist(0, limit) : hits;
          results.add({
            'source': _source(pack.info),
            if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
            if (textFmt != null && textFmt.isNotEmpty) 'fmt': textFmt,
            if (reqFeatures.isNotEmpty) 'features': reqFeatures,
            'returned': page.length,
            'offset': offset,
            'hasMore': hasMore,
            'matches': [
              for (final m in page)
                m.toJson(
                  g,
                  fmt: textFmt == null || textFmt.isEmpty ? null : textFmt,
                  features: reqFeatures,
                ),
            ],
          });
        }
      }
      final payload = singleExplicit
          ? {...results.single, 'query': rawQuery}
          : <String, Object?>{
              'query': rawQuery,
              'results': results,
              if (skipped.isNotEmpty) 'skipped': skipped,
              if (resolvedScope != null) 'scope': resolvedScope.toJson(),
            };
      if (fmt == 'tsv') return {...payload, 'tsv': formatGraphMatchesTsv(payload)};
      if (fmt == 'json') return {...payload, 'format': 'json'};
      return payload;
    },
    (r) {
      if (r['tsv'] is String) return r['tsv']! as String;
      if (r['format'] == 'json') {
        final copy = {...r}..remove('format');
        return const JsonEncoder.withIndent('  ').convert(copy);
      }
      String formatOne(Json item) {
        if (item.containsKey('valid')) {
          if (item['valid'] == true) {
            return 'Valid query (${item['atomCount']} atoms, '
                '${item['relationCount']} relations, '
                '${item['quantifierCount']} quantifiers)\n${_credit(item)}';
          }
          return 'Invalid query: ${item['error']}\n${_credit(item)}';
        }
        if (item['totalMatches'] != null) {
          return '${item['totalMatches']} matches\n${_credit(item)}';
        }
        final lines = <String>[];
        for (final m in _list(item, 'matches')) {
          final nodes = _list(m, 'nodes');
          final summary = [
            for (final n in nodes)
              () {
                final feats = n['features'] as Map<Object?, Object?>?;
                final featStr = feats == null || feats.isEmpty
                    ? ''
                    : ' [${[for (final e in feats.entries) '${e.key}=${e.value}'].join(', ')}]';
                return '${n['type']}#${n['id']} "${n['text']}"$featStr';
              }(),
          ].join('  ->  ');
          lines.add('${m['ref'] ?? '-'}  $summary');
        }
        if (item['hasMore'] == true) lines.add('… more matches available (increase --offset)');
        lines.add(_credit(item));
        return lines.join('\n');
      }

      if (r['results'] != null) {
        final parts = [for (final item in _list(r, 'results')) formatOne(item)];
        if (r['skipped'] case final Map<Object?, Object?> skipped when skipped.isNotEmpty) {
          parts.add(
            ['Skipped:', for (final e in skipped.entries) '  ${e.key}: ${e.value}'].join('\n'),
          );
        }
        return parts.join('\n\n');
      }
      return formatOne(r);
    },
  ),
  Command(
    'node',
    'inspect_node',
    'Inspect one node by zero-based ID—or list all graph nodes covering a passage reference '
        '(--ref=GEN.1.1)—with type, slots, surface text, features, edges, and enclosing/embedded '
        'contexts.',
    const [
      _text,
      Param('node', 'Zero-based node ID (omit when using --ref)', type: 'integer'),
      Param('context', 'yes: include levUp, levDown, and prev/next sibling IDs', fallback: 'yes'),
      Param('ref', 'Passage or section reference (e.g. GEN.1.1, JHN 1:1) to list covering nodes'),
      Param('type', 'Optional node type filter when inspecting by --ref'),
      Param(
        'limit',
        'Maximum nodes to return when inspecting by --ref',
        type: 'integer',
        fallback: 50,
      ),
      Param('fmt', 'Optional Text-Fabric text format (from profile/describe_corpus)'),
      Param(
        'features',
        'Optional comma-separated feature names to project (omit for all features)',
      ),
    ],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      final g = CorpusGraph.of(pack, overlays: overlays);
      final rawFmt = (a['fmt'] as String?)?.trim();
      final textFmt = rawFmt == null || rawFmt.isEmpty ? null : rawFmt;
      if (textFmt != null && !g.textFormats.containsKey(textFmt)) {
        throw UserError(
          'Unknown text format "$textFmt". Available: ${g.textFormats.keys.join(', ')}',
        );
      }
      final reqFeatures = _parseGraphFeatures(a['features']);
      if (_validateGraphFeatures(g, reqFeatures) case final featErr?) {
        throw UserError('${pack.info.id}: $featErr');
      }
      Map<String, String> featuresOf(int n) =>
          reqFeatures.isEmpty ? g.nodeFeaturesOf(n) : _projectGraphFeatures(g, n, reqFeatures);
      final node = a['node'] as int?;
      final ref = (a['ref'] as String?)?.trim();
      if (node == null && (ref == null || ref.isEmpty)) {
        throw UserError('Provide either a zero-based node ID or --ref=<passage>');
      }
      if (ref != null && ref.isNotEmpty) {
        final wantType = a['type'] as String?;
        if (wantType != null && !g.nodeTypes.contains(wantType)) {
          throw UserError('Unknown node type "$wantType". Available: ${g.nodeTypes.join(', ')}');
        }
        final passages = pack.resolve(ref);
        if (passages.isEmpty) {
          throw UserError('${pack.info.id} has no passage "$ref"');
        }
        final limit = (a['limit'] as int).clamp(1, 500);
        final matched = g.nodesAtRef(ref, type: wantType);
        final shown = matched.take(limit).toList();
        return {
          'source': _source(pack.info),
          if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
          'fmt': ?textFmt,
          if (reqFeatures.isNotEmpty) 'features': reqFeatures,
          'ref': ref,
          'passages': [for (final p in passages) pack.refs[p]],
          'type': ?wantType,
          'totalNodes': matched.length,
          'returned': shown.length,
          'nodes': [
            for (final n in shown)
              {
                'id': n,
                'type': g.nodeType(n),
                'firstSlot': g.firstSlot(n),
                'lastSlot': g.lastSlot(n),
                'discontinuous': g.isDiscontinuous(n),
                'text': g.formatText(n, fmt: textFmt),
                'features': featuresOf(n),
              },
          ],
        };
      }
      final id = node!;
      if (id < 0 || id >= g.nodeCount) {
        throw UserError('Node $id out of range 0..${g.nodeCount - 1}');
      }
      final includeContext = (a['context'] as String).toLowerCase() != 'no';
      return {
        'source': _source(pack.info),
        if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
        'fmt': ?textFmt,
        if (reqFeatures.isNotEmpty) 'features': reqFeatures,
        'node': {
          'id': id,
          'type': g.nodeType(id),
          'ref': g.passageRefOf(id),
          'firstSlot': g.firstSlot(id),
          'lastSlot': g.lastSlot(id),
          'slotCount': g.slotCountOf(id),
          'discontinuous': g.isDiscontinuous(id),
          if (g.slotCountOf(id) <= 64) 'slots': g.slotsOf(id),
          'text': g.formatText(id, fmt: textFmt),
          'features': featuresOf(id),
          'edgesOut': {
            for (final e in g.allEdgesOut(id).entries)
              e.key: [
                for (final edge in e.value)
                  {
                    'to': edge.to,
                    'toType': g.nodeType(edge.to),
                    if (edge.value != null) 'value': edge.value,
                  },
              ],
          },
          'edgesIn': {
            for (final e in g.allEdgesIn(id).entries)
              e.key: [
                for (final edge in e.value)
                  {
                    'from': edge.from,
                    'fromType': g.nodeType(edge.from),
                    if (edge.value != null) 'value': edge.value,
                  },
              ],
          },
          if (includeContext) ...{
            'prev': ?g.prevNodes(id, limit: 1).firstOrNull,
            'next': ?g.nextNodes(id, limit: 1).firstOrNull,
            'levUp': [
              for (final u in g.levUp(id).take(30))
                {'id': u, 'type': g.nodeType(u), 'slots': g.slotCountOf(u)},
            ],
            'levDown': [
              for (final d in g.levDown(id).take(40))
                {'id': d, 'type': g.nodeType(d), 'slots': g.slotCountOf(d)},
            ],
          },
        },
      };
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'traverse',
    'traverse_graph',
    'Traverse outward/inward edges, sequential siblings (next, prev), or overlapping topological '
        'neighborhoods (levUp, levDown, overlapping, crossing) from a specific node.',
    const [
      _text,
      Param('node', 'Zero-based starting node ID', type: 'integer', required: true),
      Param(
        'relation',
        'levUp, levDown, overlapping, crossing, next, prev, or an edge feature name',
        required: true,
      ),
      Param('direction', 'For edges: out or in', fallback: 'out'),
      Param('type', 'Optional target node type filter'),
      Param('limit', 'Maximum related nodes to return', type: 'integer', fallback: 50),
      Param('fmt', 'Optional Text-Fabric text format (from profile/describe_corpus)'),
      Param(
        'features',
        'Optional comma-separated feature names to include per returned node (e.g. typ,lemma,sp)',
      ),
    ],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      final g = CorpusGraph.of(pack, overlays: overlays);
      final rawFmt = (a['fmt'] as String?)?.trim();
      final textFmt = rawFmt == null || rawFmt.isEmpty ? null : rawFmt;
      if (textFmt != null && !g.textFormats.containsKey(textFmt)) {
        throw UserError(
          'Unknown text format "$textFmt". Available: ${g.textFormats.keys.join(', ')}',
        );
      }
      final reqFeatures = _parseGraphFeatures(a['features']);
      if (_validateGraphFeatures(g, reqFeatures) case final featErr?) {
        throw UserError('${pack.info.id}: $featErr');
      }
      Json nodeItem(int n, {String? edgeValue}) => {
        'id': n,
        'type': g.nodeType(n),
        'ref': g.passageRefOf(n),
        'edgeValue': ?edgeValue,
        'text': g.formatText(n, fmt: textFmt),
        if (reqFeatures.isNotEmpty) 'features': _projectGraphFeatures(g, n, reqFeatures),
      };
      final node = a['node'] as int;
      if (node < 0 || node >= g.nodeCount) {
        throw UserError('Node $node out of range 0..${g.nodeCount - 1}');
      }
      final rel = a['relation'] as String;
      final dir = (a['direction'] as String).toLowerCase();
      final wantType = a['type'] as String?;
      final limit = (a['limit'] as int).clamp(1, 500);

      final items = <Json>[];
      switch (rel) {
        case 'levUp':
          for (final n in g.levUp(node, type: wantType).take(limit)) {
            items.add(nodeItem(n));
          }
        case 'levDown':
          for (final n in g.levDown(node, type: wantType).take(limit)) {
            items.add(nodeItem(n));
          }
        case 'overlapping':
          for (final n in g.overlapping(node, type: wantType).take(limit)) {
            items.add(nodeItem(n));
          }
        case 'crossing':
          for (final n in g.overlapping(node, type: wantType)) {
            if (!g.crossesBoundary(node, n)) continue;
            items.add(nodeItem(n));
            if (items.length >= limit) break;
          }
        case 'next':
          for (final n in g.nextNodes(node, type: wantType, limit: limit)) {
            items.add(nodeItem(n));
          }
        case 'prev':
          for (final n in g.prevNodes(node, type: wantType, limit: limit)) {
            items.add(nodeItem(n));
          }
        default:
          if (!g.edgeFeatureNames.contains(rel)) {
            throw UserError(
              'Unknown relation "$rel". Use levUp, levDown, overlapping, crossing, next, prev, or '
              'an edge: ${g.edgeFeatureNames.isEmpty ? 'none' : g.edgeFeatureNames.join(', ')}',
            );
          }
          final edges = dir == 'in' ? g.edgesIn(rel, node) : g.edgesOut(rel, node);
          for (final e in edges) {
            final target = dir == 'in' ? e.from : e.to;
            if (wantType != null && g.nodeType(target) != wantType) continue;
            items.add(nodeItem(target, edgeValue: e.value));
            if (items.length >= limit) break;
          }
      }
      return {
        'source': _source(pack.info),
        if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
        'fmt': ?textFmt,
        if (reqFeatures.isNotEmpty) 'features': reqFeatures,
        'from': {'id': node, 'type': g.nodeType(node)},
        'relation': rel,
        'count': items.length,
        'nodes': items,
      };
    },
    (r) => const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'graph-aggregate',
    'aggregate_graph',
    'Compute exact in-engine frequency counts or 2D cross-tabulations over structural GraphQuery '
        'matches (group by any feature, @ref, @section, or @type).',
    const [
      _text,
      Param('query', 'Structural GraphQuery template', required: true),
      Param('group_by', 'Feature name or @ref / @section / @type', required: true),
      Param('cross_by', 'Optional second feature for 2D cross-tabulation'),
      Param('node_index', 'Zero-based query atom index for group_by', type: 'integer', fallback: 0),
      Param(
        'cross_node_index',
        'Zero-based query atom index for cross_by (defaults to node_index)',
        type: 'integer',
      ),
      Param('format', 'text, tsv, csv, or json', fallback: 'text'),
    ],
    (library, a) async {
      final fmt = (a['format'] as String).toLowerCase();
      if (!const {'text', 'tsv', 'csv', 'json'}.contains(fmt)) {
        throw UserError('Unknown format "$fmt". Use text, tsv, csv, or json');
      }
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      final g = CorpusGraph.of(pack, overlays: overlays);
      final GraphQuery parsed;
      try {
        parsed = GraphQuery.parse(a['query'] as String);
        parsed.validate(g);
      } on FormatException catch (e) {
        throw UserError('Invalid graph query: ${e.message}');
      }
      final agg = parsed.aggregate(
        g,
        groupBy: a['group_by'] as String,
        crossBy: a['cross_by'] as String?,
        nodeIndex: a['node_index'] as int,
        crossNodeIndex: a['cross_node_index'] as int?,
        isCancelled: isRequestCancelled,
      );
      final payload = <String, Object?>{
        'source': _source(pack.info),
        if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
        ...agg.toJson(),
      };
      if (fmt == 'tsv') {
        return {...payload, 'tsv': formatGraphAggregationDelimited(payload, csv: false)};
      }
      if (fmt == 'csv') {
        return {...payload, 'csv': formatGraphAggregationDelimited(payload, csv: true)};
      }
      if (fmt == 'json') return {...payload, 'format': 'json'};
      return payload;
    },
    (r) {
      if (r['tsv'] is String) return r['tsv']! as String;
      if (r['csv'] is String) return r['csv']! as String;
      if (r['format'] == 'json') {
        final copy = {...r}..remove('format');
        return const JsonEncoder.withIndent('  ').convert(copy);
      }
      final crossBy = r['crossBy'] as String?;
      final matrix = r['matrix'] as Map<String, Object?>?;
      return [
        '${r['totalMatches']} matches grouped by ${r['groupBy']}'
            '${crossBy == null ? '' : ' × $crossBy'}',
        for (final c in _list(r, 'counts')) ...[
          () {
            final key = '${c['value']}';
            final row = matrix?[key] as Map<String, Object?>?;
            if (row == null || row.isEmpty) {
              return '  ${'${c['count']}'.padLeft(7)}  $key';
            }
            final detail = row.entries.map((e) => '${e.key}=${e.value}').join(', ');
            return '  ${'${c['count']}'.padLeft(7)}  $key  ($detail)';
          }(),
        ],
        _credit(r),
      ].join('\n');
    },
  ),
  Command(
    'doc',
    'document_corpus',
    'Generate structured human- and AI-readable corpus documentation (Doc4CF style): offline '
        'measured feature inventory + value distributions + verified query recipes, with optional '
        'opt-in LLM enrichment via a configured service (folio services).',
    const [
      _text,
      Param(
        'service',
        'Optional configured LLM service name (omit for offline deterministic docs)',
      ),
      Param('format', 'markdown or json', fallback: 'markdown'),
    ],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      final overlays = await _overlaysOf(library, pack.info.id);
      TranslationService? service;
      if (a['service'] case final String svcName when svcName.trim().isNotEmpty) {
        if (library is! ServiceLibrary) {
          throw UserError('Configured LLM services are not available in this library');
        }
        final chosen = library.serviceNamed(svcName.trim());
        if (chosen == null) {
          throw UserError('No configured service "$svcName". Set one up with: folio services');
        }
        if (chosen is! TranslationService) {
          throw UserError('Service "$svcName" does not support LLM documentation prompts');
        }
        service = chosen;
      }
      final doc = await generateCorpusDoc(pack, overlays: overlays, service: service);
      final json = doc.toJson();
      if (a['format'] == 'markdown') {
        return {...json, 'markdown': doc.toMarkdown()};
      }
      return json;
    },
    (r) => r['markdown'] is String
        ? r['markdown']! as String
        : const JsonEncoder.withIndent('  ').convert(r),
  ),
  Command(
    'overlays',
    'list_graph_overlays',
    'List stand-off .folio-layer annotation overlays attached to an installed text (with separate '
        'licences and attributions), or detach one with remove=<overlayId>.',
    const [_text, Param('remove', 'Optional overlay ID to detach without modifying the base text')],
    (library, a) async {
      final pack = await library.open(a['text'] as String);
      String? removed;
      if (a['remove'] case final String rem when rem.trim().isNotEmpty) {
        if (library is! GraphOverlayLibrary) {
          throw UserError('Stand-off overlays are not writable in this library');
        }
        final ok = await library.deleteOverlay(pack.info.id, rem.trim());
        if (!ok) throw UserError('No overlay "${rem.trim()}" attached to ${pack.info.id}');
        removed = rem.trim();
      }
      final overlays = await _overlaysOf(library, pack.info.id);
      return {
        'source': _source(pack.info),
        'removed': ?removed,
        'overlays': [
          for (final o in overlays)
            {
              ..._source(o.info),
              'baseId': o.baseId,
              'tokenCount': o.tokenCount,
              'baseSha256': ?o.baseSha256,
            },
        ],
      };
    },
    (r) {
      final list = _list(r, 'overlays');
      return [
        if (r['removed'] != null) 'Detached overlay "${r['removed']}".',
        if (list.isEmpty)
          'No stand-off overlays attached.'
        else
          for (final o in list)
            '${'${o['id']}'.padRight(24)} [${o['licence']}]  ${o['title']} (${o['attribution']})',
        _credit(r),
      ].join('\n');
    },
    stores: true,
  ),
];
