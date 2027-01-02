part of '../commands.dart';

/// Both the editor and CLI run this closed list of read-only operations.
const researchCommand = Command(
  'research',
  'corpus_research',
  'Run a version 1 research recipe on installed texts. Example: folio research '
      '--recipe=@study.json --table=pos. Use the Statistics recipe editor or see '
      'docs/RESEARCH.md for examples. Returns a JSON run, a CSV table or a methods report.',
  [
    Param(
      'recipe',
      'JSON with version, text, optional reference and steps',
      required: true,
      table: true,
    ),
    Param('table', 'Print one named result table as UTF-8 CSV'),
    Param('format', 'run, recipe, methods or verify (fail on unmet checks)', fallback: 'run'),
  ],
  _research,
  _showResearch,
);

/// Review labels never change a pack or its critical apparatus.
const researchStatuses = ['candidate', 'possible', 'supported', 'shared_source', 'rejected'];

class _ResearchOptions {
  _ResearchOptions(Json fields) : _fields = {...fields};

  final Json _fields;
  final Json resolved = {};

  Object? _take(String key, Object? fallback) {
    final value = _fields.containsKey(key) ? _fields.remove(key) : fallback;
    resolved[key] = value;
    return value;
  }

  String string(String key, [String? fallback]) {
    final value = _take(key, fallback);
    if (value is String && value.trim().isNotEmpty) {
      resolved[key] = value.trim();
      return value.trim();
    }
    throw FormatException('Expected non-empty "$key"');
  }

  List<String> exclusions({
    required String operation,
    required String layer,
    required String documentUnit,
    required Iterable<Pack> packs,
  }) {
    LexicalCandidateProfile? profile;
    if (_fields.containsKey('lexical_profile')) {
      final raw = _fields.remove('lexical_profile');
      if (raw is! Json) throw const FormatException('Expected an object for lexical_profile');
      profile = LexicalCandidateProfile.fromJson(raw);
      profile.check(
        languages: packs.map((p) => p.info.language),
        operation: operation,
        layer: layer,
        documentUnit: documentUnit,
      );
      resolved['lexical_profile'] = profile.toJson();
    }
    if (!_fields.containsKey('exclude_terms')) {
      if (profile != null) resolved['exclude_terms'] = profile.excludeTerms;
      return profile?.excludeTerms ?? const [];
    }
    final value = _take('exclude_terms', const <String>[]);
    if (value is! List<Object?> ||
        value.length > 1000 ||
        value.any((v) => v is! String || v.trim().isEmpty || RegExp(r'\s').hasMatch(v.trim()))) {
      throw const FormatException('exclude_terms must be an array of up to 1000 individual words');
    }
    final terms = {for (final v in value.cast<String>()) v.trim()}.toList()..sort();
    if (profile != null && jsonEncode(profile.excludeTerms) != jsonEncode(terms)) {
      throw const FormatException('exclude_terms conflicts with lexical_profile');
    }
    resolved['exclude_terms'] = terms;
    return terms;
  }

  TesseraeAnchorProfile? anchorProfile(ReuseMode mode, Iterable<Pack> packs) {
    if (!_fields.containsKey('anchor_profile')) return null;
    if (mode != ReuseMode.tesserae) {
      throw const FormatException('anchor_profile requires mode=tesserae');
    }
    final profile = TesseraeAnchorProfile.fromJson(map('anchor_profile'));
    profile.check(packs.map((p) => p.info.language));
    resolved['anchor_profile'] = profile.toJson();
    return profile;
  }

  String? optional(String key) => _fields.containsKey(key) ? string(key) : null;

  List<String> anchors(List<Pack> sources) {
    final ids = _take('common_source_ids', const <String>[]);
    final valid = sources.map((p) => p.info.id).toSet();
    if (ids is! List<Object?> || !ids.every(valid.contains)) {
      throw const FormatException('Use an array of reference IDs for common_source_ids');
    }
    return ids.cast<String>();
  }

  String choice(String key, List<String> options, String fallback) {
    final value = string(key, fallback);
    if (!options.contains(value)) throw FormatException('Choose $key from ${options.join(', ')}');
    return value;
  }

  T named<T extends Enum>(String key, List<T> options, T fallback) =>
      options.byName(choice(key, [for (final item in options) item.name], fallback.name));

  int number(String key, int fallback, int low, int high) {
    final value = _take(key, fallback);
    if (value is int && value >= low && value <= high) return value;
    throw FormatException('Expected integer "$key" in $low..$high');
  }

  double fraction(String key, double fallback) {
    final value = _take(key, fallback);
    if (value is num && value >= 0 && value <= 1) return value.toDouble();
    throw FormatException('Expected "$key" between 0 and 1');
  }

  Json map(String key) {
    if (!_fields.containsKey(key)) return {};
    final value = _fields.remove(key);
    if (value is Json) return value;
    throw FormatException('Expected an object for "$key"');
  }

  void check() {
    if (_fields.isNotEmpty) throw FormatException('Unknown option "${_fields.keys.first}"');
  }
}

Future<Json> _research(Library library, Json arguments) async {
  try {
    final format = arguments['format'] as String;
    if (!const {'run', 'recipe', 'methods', 'verify'}.contains(format)) {
      throw const FormatException('Choose run, recipe, methods or verify');
    }
    if (format != 'run' && arguments.containsKey('table')) {
      throw const FormatException('Choose either a table or a report format');
    }
    final Object? raw = jsonDecode(arguments['recipe'] as String);
    if (raw is! Json || raw['version'] != 1) {
      throw const FormatException('Expected a version 1 research recipe');
    }
    final steps = raw['steps'];
    if (steps is! List<Object?> || steps.isEmpty || steps.length > 32) {
      throw const FormatException('Expected 1 to 32 analysis steps');
    }
    final options = _ResearchOptions(
      {...raw}
        ..remove('steps')
        ..remove('checks')
        ..remove('version'),
    );
    final text = options.string('text');
    final reference = options.optional('reference');
    final pinned = options.map('pins');
    final reviews = options.map('reviews');
    options.check();
    for (final review in reviews.entries) {
      final value = review.value;
      if (value is! Json ||
          !researchStatuses.contains(value['status']) ||
          (value.containsKey('note') && value['note'] is! String) ||
          value.keys.any((k) => k != 'status' && k != 'note')) {
        throw FormatException('Invalid review for ${review.key}');
      }
    }

    final targets = await _resolveTextPacks(library, text);
    final sources = reference == null ? <Pack>[] : await _resolveTextPacks(library, reference);
    final ids = targets.map((p) => p.info.id).toSet();
    if (sources.any((p) => ids.contains(p.info.id))) {
      throw const FormatException('Choose disjoint target and reference texts');
    }
    final inputs = <Json>[];
    final pins = <String, String>{};
    for (final pack in [...targets, ...sources]) {
      final info = pack.info;
      if (isMcpStoreMode() && !info.licence.availableInCorpus(forStore: true)) {
        throw UserError('Edition "${info.id}" is unavailable in this build');
      }
      final digest = sha256.convert(pack.bytes).toString();
      pins[info.id] = digest;
      inputs.add({
        ..._source(info),
        'role': ids.contains(info.id) ? 'target' : 'reference',
        'revision': info.revision,
        'author': info.author,
        'annotation_backends': [
          for (final a in pack.annotations)
            if (a.type == 'nlp-provenance') ?a.data['backend'],
        ],
        'language': info.language,
        'tokens': pack.tokenCount,
        'passages': pack.passageCount,
        'sha256': digest,
      });
    }
    if (raw.containsKey('pins') &&
        (pins.length != pinned.length || pins.keys.any((id) => pinned[id] != pins[id]))) {
      throw const FormatException('The installed texts differ from the pinned recipe');
    }

    final tables = <String, List<Json>>{};
    final pending = reviews.keys.toSet();
    final resolved = <Json>[];
    for (final (i, step) in steps.indexed) {
      if (step is! Json) throw FormatException('Expected an object at step ${i + 1}');
      try {
        final args = _ResearchOptions(step);
        final op = args.string('op');
        final name = args.string('id', op);
        if (!RegExp(r'^[A-Za-z][A-Za-z0-9_-]*$').hasMatch(name) || tables.containsKey(name)) {
          throw FormatException('Give each table a unique simple id. Check "$name"');
        }
        await Future<void>.delayed(Duration.zero);
        if (isRequestCancelled()) throw UserError('Research cancelled');
        final rows = await _runAnalysis(library, targets, sources, op, args);
        args.check();
        if (op == 'reuse' || op == 'semantic') {
          for (final row in rows) {
            final key = row['review_key'] as String;
            final review = reviews[key] as Json?;
            row['status'] = review?['status'] ?? 'candidate';
            row['note'] = review?['note'] ?? '';
            pending.remove(key);
          }
        }
        tables[name] = rows;
        resolved.add(args.resolved);
      } on FormatException catch (e) {
        throw FormatException('Step ${i + 1}: ${e.message}');
      }
    }
    Json? summary;
    if (raw.containsKey('checks')) {
      final checks = _researchChecks(raw['checks'], tables);
      tables['checks'] = checks;
      final failures = [
        for (final row in checks)
          if (row['passed'] == false) row['id'],
      ];
      summary = {'total': checks.length, 'passed': checks.length - failures.length};
      if (format == 'verify' && failures.isNotEmpty) {
        throw UserError('Failed research checks: ${failures.join(', ')}');
      }
    } else if (format == 'verify') {
      throw const FormatException('Add checks to the recipe before verification');
    }
    final selected = arguments['table'] as String?;
    if (selected != null && !tables.containsKey(selected)) {
      throw UserError('Choose a table from ${tables.keys.join(', ')}');
    }
    return {
      'engine': folioVersionLabel,
      'format': format,
      'recipe': {
        ...raw,
        'text': targets.map((p) => p.info.id).join(','),
        if (sources.isNotEmpty) 'reference': sources.map((p) => p.info.id).join(','),
        'pins': pins,
        'steps': resolved,
      },
      'inputs': inputs,
      'unmatched_reviews': pending.toList(),
      'tables': tables,
      'check_summary': ?summary,
      'selected': ?selected,
    };
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
}

/// Row values are scalar. Retain the order of the fields and lossless text.
String researchCsv(List<Json> rows) {
  if (rows.isEmpty) return '';
  final columns = rows.first.keys;
  String quote(Object? v) {
    final s = v?.toString() ?? '';
    return s.contains(RegExp('[",\r\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final out = StringBuffer(columns.map(quote).join(','));
  for (final row in rows) {
    out.write('\r\n');
    out.write(columns.map((c) => quote(row[c])).join(','));
  }
  return out.toString();
}

String _showResearch(Json result) {
  final tables = result['tables'] as Map<String, List<Json>>;
  if (result['selected'] case final String name) return researchCsv(tables[name]!);
  const pretty = JsonEncoder.withIndent('  ');
  if (result['format'] == 'verify') return pretty.convert(result['check_summary']);
  if (result['format'] == 'methods') return researchMethods(result);
  if (result['format'] == 'recipe') return pretty.convert(result['recipe']);
  return pretty.convert(result);
}

Future<List<Json>> _runAnalysis(
  Library library,
  List<Pack> targets,
  List<Pack> sources,
  String op,
  _ResearchOptions args,
) async {
  Subcorpus slice() => Subcorpus.ofPacks(
    'target',
    targets,
    structure: args.optional('structure'),
    graphNode: args.optional('graph_node'),
  );

  void requireSources() {
    if (sources.isEmpty) throw FormatException('Set "reference" for $op');
  }

  bool useLemmas() {
    final lemma = args.choice('layer', ['form', 'lemma'], 'form') == 'lemma';
    if (lemma) {
      for (final pack in targets) {
        if (!pack.hasLayer('lemma~')) throw FormatException('${pack.info.id} lacks indexed lemmas');
      }
    }
    return lemma;
  }

  Query query() {
    final q = Query.parse(args.string('query'));
    for (final pack in targets) {
      q.checkLayers(pack);
    }
    return q;
  }

  int window() => args.number('window', 5, 1, 20);
  int limit() => args.number('limit', 100, 1, 10000);
  String marking() => args.choice('marking', [
    'all',
    'marked',
    'unmarked',
    'unknown',
    'unmarked_or_unknown',
  ], 'all');

  switch (op) {
    case 'coverage':
      return researchCoverage(slice());
    case 'features':
      final layer = args.string('layer');
      final unit = args.string('unit', 'pack');
      return researchFeatures(
        slice(),
        layer: layer,
        unit: unit,
        excludeTerms: args.exclusions(
          operation: op,
          layer: layer,
          documentUnit: unit,
          packs: targets,
        ),
      );
    case 'keyness':
      requireSources();
      final layer = args.string('layer');
      return researchFeatures(
        slice(),
        layer: layer,
        unit: 'pack',
        excludeTerms: args.exclusions(
          operation: op,
          layer: layer,
          documentUnit: 'pack',
          packs: [...targets, ...sources],
        ),
        reference: Subcorpus.ofPacks(
          'reference',
          sources,
          structure: args.optional('reference_structure'),
          graphNode: args.optional('reference_graph_node'),
        ),
      );
    case 'richness':
      final lemmas = useLemmas();
      final size = args.number('window', 50, 1, 100000);
      final rows = <Json>[];
      for (final item in slice().slices) {
        final rich = lexicalRichness(Subcorpus('pack', [item]), lemmas: lemmas, mattrWindow: size);
        rows.add({
          'pack': item.pack.info.id,
          'layer': lemmas ? 'lemma' : 'form',
          'tokens': rich.tokens,
          'types': rich.types,
          'hapax': rich.hapax,
          'ttr': rich.ttr,
          'mattr': rich.mattr,
          'window': rich.mattrWindow,
        });
      }
      return rows;
    case 'examples':
      return researchFeatureExamples(
        slice(),
        layer: args.string('layer'),
        value: args.string('value'),
        window: window(),
        limit: args.number('limit', 100, 0, 1000000),
      );
    case 'kwic':
      final result = kwicConcordance(
        targets,
        query(),
        window: window(),
        sortBy: args.named('sort', KwicSortKey.values, KwicSortKey.document),
        limit: args.number('limit', 0, 0, 1000000),
        structure: args.optional('structure'),
        graphNode: args.optional('graph_node'),
      );
      return [
        for (final line in result.lines) {...line.toJson(), 'total_hits': result.totalHits},
      ];
    case 'collocations':
      final lemmas = useLemmas();
      final result = collocationsFor(
        targets,
        query(),
        lemmas: lemmas,
        window: window(),
        minFreq: args.number('min_freq', 2, 1, 1000000),
        sortBy: args.named('metric', AssociationMetric.values, AssociationMetric.logDice),
        excludeTerms: args.exclusions(
          operation: op,
          layer: lemmas ? 'lemma' : 'form',
          documentUnit: 'window',
          packs: targets,
        ),
        limit: limit(),
      );
      return [
        for (final c in result)
          {
            'word': c.word,
            'cooccurrence': c.cooccurrence,
            'frequency': c.corpusFreq,
            'log_dice': c.logDice,
            'mi': c.mi,
            'mi3': c.mi3,
            't_score': c.tScore,
            'g2': c.logLikelihood,
          },
      ];
    case 'ngrams':
      final lemmas = useLemmas();
      final result = corpusNgrams(
        targets,
        n: args.number('n', 3, 2, 6),
        maxSkip: args.number('skip', 0, 0, 3),
        excludeTerms: args.exclusions(
          operation: op,
          layer: lemmas ? 'lemma' : 'form',
          documentUnit: 'bundle',
          packs: targets,
        ),
        minFreq: args.number('min_freq', 2, 1, 1000000),
        lemmas: lemmas,
        limit: limit(),
      );
      return [
        for (final entry in result.entries)
          {
            'ngram': entry.ngram,
            'count': entry.count,
            'range': entry.range,
            'per_10k': entry.per10k,
            'pmi': entry.pmi,
          },
      ];
    case 'sketch':
      final word = args.string('word');
      final size = args.number('limit', 15, 1, 100);
      final rows = <Json>[];
      for (final pack in targets) {
        final sketch = wordSketch([pack], word, limitPerRelation: size);
        for (final entry in sketch.relations.entries) {
          for (final p in entry.value) {
            rows.add({
              'pack': pack.info.id,
              'basis': sketch.hasSyntax ? 'dependency' : 'position',
              'relation': entry.key,
              'word': p.word,
              'count': p.count,
              'log_dice': p.logDice,
              'ref': p.sampleRef,
              'example': p.sampleText,
            });
          }
        }
      }
      return rows;
    case 'reuse':
      requireSources();
      final mode = args.named('mode', ReuseMode.values, ReuseMode.hybrid);
      final recipe = ReuseRecipe(
        mode: mode,
        tesseraeAnchorProfile: args.anchorProfile(mode, [...targets, ...sources]),
        feature: args.named('feature', ReuseFeature.values, ReuseFeature.auto),
        shingleSize: args.number('shingle_size', 3, 1, 12),
        charShingleSize: args.number('char_shingle_size', 5, 2, 32),
        winnowWindow: args.number('winnow_window', 2, 1, 20),
        minAlignedTokens: args.number('min_tokens', 4, 2, 4000),
        bandWidth: args.number('band_width', 48, 1, 512),
        gapExtend: args.number('gap_extend', -1, -10, 0),
        commonSourceIds: args.anchors(sources),
        minIdentity: args.fraction('min_identity', 0.55),
        ocrTolerance: args.number('ocr_tolerance', 1, 0, 3),
        maxShingleFreq: args.number('max_shingle_freq', 120, 1, 100000),
        maxResults: limit(),
      );
      return researchReuse(targets, sources, recipe: recipe, marking: marking());
    case 'semantic':
      requireSources();
      if (targets.length != 1) throw const FormatException('Use one target for semantic retrieval');
      return researchSemantic(
        library,
        targets.single,
        sources,
        model: args.string('model', 'meaning'),
        offset: args.number('offset', 0, 0, targets.single.passageCount - 1),
        count: args.number('count', 20, 1, 1000),
        neighbors: args.number('neighbors', 3, 1, 50),
        minCosine: args.fraction('min_cosine', 0.72),
        limit: limit(),
        marking: marking(),
      );
    case 'graph_search':
      final parsed = GraphQuery.parse(args.string('query'));
      final reqFeatures = _parseGraphFeatures(args.optional('features'));
      final textFmt = args.optional('fmt');
      final offset = args.number('offset', 0, 0, 1000000);
      final maxRows = args.number('limit', 100, 1, 10000);
      final rows = <Json>[];
      for (final pack in targets) {
        final overlays = await _overlaysOf(library, pack.info.id);
        final g = CorpusGraph.of(pack, overlays: overlays);
        if (textFmt != null && !g.textFormats.containsKey(textFmt)) {
          throw FormatException(
            '${pack.info.id}: Unknown text format "$textFmt". Available: ${g.textFormats.keys.join(', ')}',
          );
        }
        if (_validateGraphFeatures(g, reqFeatures) case final featErr?) {
          throw FormatException('Graph query for ${pack.info.id}: $featErr');
        }
        parsed.validate(g);
        final total = parsed.count(g, isCancelled: isRequestCancelled);
        final overlaySummary = overlays.isEmpty
            ? null
            : overlays.map((o) => '${o.info.id}[${o.info.licence.id}]').join('; ');
        for (final m in parsed.run(
          g,
          offset: offset,
          limit: maxRows,
          isCancelled: isRequestCancelled,
        )) {
          rows.add({
            'pack': pack.info.id,
            'licence': pack.info.licence.id,
            'overlays': ?overlaySummary,
            'ref': g.passageRefOf(m.nodes.first) ?? '',
            'node_ids': m.nodes.join(','),
            'node_types': [for (final n in m.nodes) g.nodeType(n)].join(','),
            'text': [for (final n in m.nodes) g.formatText(n, fmt: textFmt)].join(' | '),
            for (final f in reqFeatures)
              f: [for (final n in m.nodes) g.featureValue(f, n) ?? ''].join(' | '),
            'total_matches': total,
          });
        }
      }
      return rows;
    case 'graph_aggregate':
      final parsed = GraphQuery.parse(args.string('query'));
      final groupBy = args.string('group_by');
      final crossBy = args.optional('cross_by');
      final nodeIndex = args.number('node_index', 0, 0, parsed.atomCount - 1);
      final crossNodeIndex = crossBy == null
          ? null
          : args.number('cross_node_index', nodeIndex, 0, parsed.atomCount - 1);
      final rows = <Json>[];
      for (final pack in targets) {
        final overlays = await _overlaysOf(library, pack.info.id);
        final g = CorpusGraph.of(pack, overlays: overlays);
        parsed.validate(g);
        final agg = parsed.aggregate(
          g,
          groupBy: groupBy,
          crossBy: crossBy,
          nodeIndex: nodeIndex,
          crossNodeIndex: crossNodeIndex,
          isCancelled: isRequestCancelled,
        );
        final overlaySummary = overlays.isEmpty
            ? null
            : overlays.map((o) => '${o.info.id}[${o.info.licence.id}]').join('; ');
        final sorted = agg.counts.entries.toList()
          ..sort(
            (a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key),
          );
        if (crossBy != null && agg.matrix != null) {
          for (final entry in sorted) {
            final rowCells = (agg.matrix![entry.key] ?? const <String, int>{}).entries.toList()
              ..sort(
                (a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key),
              );
            for (final cell in rowCells) {
              rows.add({
                'pack': pack.info.id,
                'licence': pack.info.licence.id,
                'overlays': ?overlaySummary,
                'group_by': groupBy,
                'value': entry.key,
                'cross_by': crossBy,
                'cross_value': cell.key,
                'count': cell.value,
                'row_total': entry.value,
                'total_matches': agg.totalMatches,
              });
            }
          }
        } else {
          for (final entry in sorted) {
            rows.add({
              'pack': pack.info.id,
              'licence': pack.info.licence.id,
              'overlays': ?overlaySummary,
              'group_by': groupBy,
              'value': entry.key,
              'count': entry.value,
              'total_matches': agg.totalMatches,
            });
          }
        }
      }
      return rows;
    default:
      throw FormatException('Unknown analysis "$op"');
  }
}
