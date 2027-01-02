part of '../commands.dart';

const _editionConcordanceCommands = <Command>[_editionConcordanceCommand];

EditionConcordanceStore _editionConcordanceStoreOf(Library library) {
  if (library is EditionConcordanceLibrary) {
    return library.editionConcordanceStore;
  }
  throw UserError('This library does not provide persistent edition-concordance storage');
}

const _editionConcordanceCommand = Command(
  'edition-concordance',
  'edition_concordance',
  'Manages and queries universal declarative multi-edition numbering concordances '
      '(.edition-concordance.json/.gz or TSV) for any author or work (e.g. Meister Eckhart '
      'DW/Pfeiffer/Paradisus, Plato Stephanus, Aristotle Bekker, Avicenna Cairo/Latin, '
      'Averroes Bouyges/Crawford, Proclus Dodds/Cousin). Supports listing, importing '
      '(including legacy Eckhart JSON auto-upgrade), bidirectional scheme crosswalks, '
      'diacritic-folded search, scheme coverage summaries, and JSON/TSV/Markdown export.',
  [
    Param(
      'action',
      'Action: auto (default: crosswalk when to is given, resolve when ref is given, search when '
          'query is given, coverage when concordance is given, else list), list, import, resolve, '
          'crosswalk, search, coverage, export, or remove',
      fallback: 'auto',
    ),
    Param(
      'concordance',
      'Stored concordance ID (or built-in "eckhart"), or inline JSON/TSV / @path/to/file payload',
      table: true,
    ),
    Param('id', 'Optional concordance ID override when importing TSV or legacy JSON'),
    Param('title', 'Optional title override when importing a flat TSV concordance'),
    Param('author', 'Optional author name when importing a flat TSV concordance'),
    Param('ref', 'Reference to resolve or crosswalk (e.g. "DW 52", "Pf. 87", "St. 327a", "1028a")'),
    Param('from', 'Source edition scheme key or alias (e.g. "dw", "pfeiffer", "stephanus")'),
    Param('to', 'Target edition scheme key or alias for crosswalk'),
    Param('query', 'Free-text query for diacritic-folded search across titles, incipits, and loci'),
    Param('pack', 'Optional pack ID filter when listing stored concordances'),
    Param('author_id', 'Optional canonical author ID or name filter when listing'),
    Param('work', 'Optional canonical work ID filter when listing'),
    Param('format', 'Output format: text, markdown, tsv, or json', fallback: 'text'),
  ],
  _runEditionConcordance,
  _showEditionConcordance,
);

Future<EditionConcordanceDocument> _loadEditionConcordance(
  Library library,
  String rawInput, {
  String? fallbackId,
  String title = '',
  String author = '',
}) async {
  final trimmed = rawInput.trim();
  if (trimmed.isEmpty) {
    throw UserError(
      'Specify --concordance=<id>, --concordance=eckhart, or --concordance=@path/to/file.json',
    );
  }
  if (trimmed.toLowerCase() == 'eckhart' || trimmed.toLowerCase() == 'meister-eckhart-german') {
    if (library is EditionConcordanceLibrary) {
      final stored = await library.editionConcordanceStore.readConcordance(
        'meister-eckhart-german',
      );
      if (stored != null) return stored;
    }
    return eckhartConcordance.toUniversal();
  }
  if (trimmed.startsWith('{') || (trimmed.contains('\t') && trimmed.contains('\n'))) {
    try {
      return decodeEditionConcordanceInput(
        trimmed,
        fallbackId: fallbackId,
        title: title,
        author: author,
      );
    } on FormatException catch (e) {
      throw UserError('Invalid edition concordance input: ${e.message}');
    }
  }
  if (isValidEditionConcordanceId(trimmed) && library is EditionConcordanceLibrary) {
    final stored = await library.editionConcordanceStore.readConcordance(trimmed);
    if (stored != null) return stored;
  }
  try {
    return decodeEditionConcordanceInput(
      trimmed,
      fallbackId: fallbackId,
      title: title,
      author: author,
    );
  } on FormatException {
    throw UserError(
      'No stored edition concordance "$trimmed" found (and input is not valid JSON/TSV).',
    );
  }
}

Future<Json> _runEditionConcordance(Library library, Json a) async {
  final rawAction = (a['action'] as String).trim().toLowerCase();
  final rawConc = (a['concordance'] as String?)?.trim() ?? '';
  final ref = (a['ref'] as String?)?.trim() ?? '';
  final from = (a['from'] as String?)?.trim() ?? '';
  final to = (a['to'] as String?)?.trim() ?? '';
  final query = (a['query'] as String?)?.trim() ?? '';
  final idOverride = (a['id'] as String?)?.trim();
  final title = (a['title'] as String?)?.trim() ?? '';
  final author = (a['author'] as String?)?.trim() ?? '';
  final format = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'tsv', 'json'}.contains(format)) {
    throw UserError('Unknown format "$format": use text, markdown, tsv, or json');
  }

  final action = rawAction == 'auto'
      ? (to.isNotEmpty && ref.isNotEmpty
            ? 'crosswalk'
            : (ref.isNotEmpty
                  ? 'resolve'
                  : (query.isNotEmpty ? 'search' : (rawConc.isNotEmpty ? 'coverage' : 'list'))))
      : rawAction;

  switch (action) {
    case 'list':
      final store = _editionConcordanceStoreOf(library);
      final docs = await store.listConcordances(
        packId: (a['pack'] as String?)?.trim(),
        authorId: (a['author_id'] as String?)?.trim(),
        workId: (a['work'] as String?)?.trim(),
      );
      return {
        'action': 'list',
        'format': format,
        'count': docs.length,
        'concordances': [
          for (final d in docs)
            {
              'id': d.id,
              'title': d.title,
              if (d.author.isNotEmpty) 'author': d.author,
              'licence': d.licence,
              'schemes': [for (final s in d.schemes) s.key],
              'entry_count': d.entries.length,
            },
        ],
      };

    case 'import':
      if (rawConc.isEmpty) {
        throw UserError('Specify --concordance=@path/to/concordance.json (or .tsv) to import');
      }
      final store = _editionConcordanceStoreOf(library);
      final doc = await _loadEditionConcordance(
        library,
        rawConc,
        fallbackId: (idOverride != null && idOverride.isNotEmpty) ? idOverride : null,
        title: title,
        author: author,
      );
      await store.writeConcordance(doc);
      final cov = doc.coverageSummary();
      return {
        'action': 'import',
        'format': format,
        'id': doc.id,
        'title': doc.title,
        'licence': doc.licence,
        'scheme_count': doc.schemes.length,
        'entry_count': doc.entries.length,
        'coverage': cov.toJson(),
      };

    case 'remove':
    case 'delete':
      if (rawConc.isEmpty) {
        throw UserError('Specify --concordance=<id> to remove');
      }
      final store = _editionConcordanceStoreOf(library);
      final removed = await store.deleteConcordance(rawConc);
      return {'action': 'remove', 'format': format, 'id': rawConc, 'removed': removed};

    case 'resolve':
      if (ref.isEmpty) throw UserError('Specify --ref=<reference> to resolve');
      final doc = await _loadEditionConcordance(
        library,
        rawConc,
        fallbackId: (idOverride != null && idOverride.isNotEmpty) ? idOverride : null,
      );
      final matches = from.isNotEmpty ? doc.resolveAll(from, ref) : [?doc.resolveAny(ref)];
      return {
        'action': 'resolve',
        'format': format,
        'concordance_id': doc.id,
        'query_ref': ref,
        if (from.isNotEmpty) 'from_scheme': from,
        'found': matches.isNotEmpty,
        'matches': [for (final m in matches) m.toJson()],
      };

    case 'crosswalk':
      if (ref.isEmpty || from.isEmpty || to.isEmpty) {
        throw UserError('crosswalk requires --from=<scheme>, --to=<scheme>, and --ref=<reference>');
      }
      final doc = await _loadEditionConcordance(
        library,
        rawConc,
        fallbackId: (idOverride != null && idOverride.isNotEmpty) ? idOverride : null,
      );
      final res = doc.crosswalk(from, to, ref);
      return {'action': 'crosswalk', 'format': format, ...res.toJson()};

    case 'search':
      final doc = await _loadEditionConcordance(
        library,
        rawConc,
        fallbackId: (idOverride != null && idOverride.isNotEmpty) ? idOverride : null,
      );
      final hits = doc.search(query);
      return {
        'action': 'search',
        'format': format,
        'concordance_id': doc.id,
        'query': query,
        'match_count': hits.length,
        'matches': [for (final m in hits.take(50)) m.toJson()],
      };

    case 'coverage':
      final doc = await _loadEditionConcordance(
        library,
        rawConc,
        fallbackId: (idOverride != null && idOverride.isNotEmpty) ? idOverride : null,
      );
      final cov = doc.coverageSummary();
      final output = switch (format) {
        'markdown' => doc.toMarkdown(),
        'tsv' => doc.toTsv(),
        _ => null,
      };
      return {
        'action': 'coverage',
        'format': format,
        'id': doc.id,
        'title': doc.title,
        if (doc.author.isNotEmpty) 'author': doc.author,
        'licence': doc.licence,
        'schemes': [for (final s in doc.schemes) s.toJson()],
        'coverage': cov.toJson(),
        'output': ?output,
      };

    case 'export':
      final doc = await _loadEditionConcordance(
        library,
        rawConc,
        fallbackId: (idOverride != null && idOverride.isNotEmpty) ? idOverride : null,
      );
      final output = switch (format) {
        'markdown' => doc.toMarkdown(),
        'tsv' => doc.toTsv(),
        'json' => doc.encodeJson(pretty: true),
        _ => doc.toMarkdown(),
      };
      return {
        'action': 'export',
        'format': format,
        'id': doc.id,
        'entry_count': doc.entries.length,
        'output': output,
      };

    default:
      throw UserError(
        'Unknown action "$action": use list, import, resolve, crosswalk, search, coverage, export, or remove',
      );
  }
}

String _showEditionConcordance(Json r) {
  if (r['output'] case final String out) return out;
  final action = r['action'] as String? ?? '';
  switch (action) {
    case 'list':
      final items = _list(r, 'concordances');
      if (items.isEmpty) return 'No stored edition concordances.';
      return [
        'Stored edition concordances (${items.length}):',
        for (final c in items)
          '  ${c['id']} — ${c['title']} (${c['entry_count']} entries, schemes: ${(c['schemes'] as List).join(', ')})',
      ].join('\n');

    case 'import':
      return 'Imported edition concordance "${r['id']}" (${r['entry_count']} entries, ${r['scheme_count']} schemes).';

    case 'remove':
      return r['removed'] == true
          ? 'Removed edition concordance "${r['id']}".'
          : 'Edition concordance "${r['id']}" was not found.';

    case 'crosswalk':
      if (r['found'] != true) {
        return 'No match for ${r['source_scheme']} "${r['query_ref']}" (${r['note']}).';
      }
      if (r['target_present'] != true) {
        return '${r['source_scheme']} ${r['source_ref']} -> ${r['target_scheme']}: [not attested] (${r['note']})';
      }
      final pages = r['target_pages'] != null ? ' (pp. ${r['target_pages']})' : '';
      return '${r['source_scheme']} ${r['source_ref']} -> ${r['target_scheme']} ${r['target_ref']}$pages';

    case 'resolve':
      final matches = _list(r, 'matches');
      if (matches.isEmpty) return 'No entry found for "${r['query_ref']}".';
      return [
        for (final m in matches)
          '${m['id']} [${m['kind']}] ${(m['refs'] as Map<Object?, Object?>?)?.entries.map((e) => '${e.key}=${e.value}').join(', ') ?? ''}'
              '${m['canonical_title'] != null ? ' — ${m['canonical_title']}' : (m['incipit'] != null ? ' — ${m['incipit']}' : '')}',
      ].join('\n');

    case 'search':
      final matches = _list(r, 'matches');
      return [
        'Matches for "${r['query']}" (${r['match_count']}):',
        for (final m in matches.take(20))
          '  ${m['id']}: ${m['canonical_title'] ?? m['incipit'] ?? ''}',
      ].join('\n');

    case 'coverage':
      final cov = (r['coverage'] as Map<Object?, Object?>?) ?? const {};
      final byScheme = (cov['by_scheme'] as Map<Object?, Object?>?) ?? const {};
      return [
        '${r['title']} (${r['id']}) — ${cov['total_entries']} entries (${r['licence']})',
        '  Schemes: ${byScheme.entries.map((e) => '${e.key}=${e.value}').join(', ')}',
      ].join('\n');

    default:
      return jsonEncode(r);
  }
}
