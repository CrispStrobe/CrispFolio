part of '../commands.dart';

const _commentaryMapCommands = <Command>[_commentaryMapCommand];

CommentaryMapStore _commentaryMapStoreOf(Library library) {
  if (library is CommentaryMapLibrary) {
    return library.commentaryMapStore;
  }
  throw UserError('This library does not provide persistent commentary-map storage');
}

const _commentaryMapCommand = Command(
  'commentary-map',
  'commentary_map',
  'Manages and queries declarative bidirectional commentary maps (.commentary-map.json/.gz or '
      'compact chapter-index JSON) for any base text and its commentaries/supercommentaries '
      '(e.g. Maimonides, Avicenna, Averroes, Aristotle, Plato, Proclus). Supports listing, '
      'importing, bidirectional unit resolution, explicit export-gap disclosure, honest '
      'unreviewed-candidate labels, human review overlays, script-agnostic live incipit '
      'attestation, and TSV/Markdown/JSON export.',
  [
    Param(
      'action',
      'Action: auto (default: resolve when ref is given, coverage when map is given, else list), '
          'list, import, resolve, coverage, export, or remove',
      fallback: 'auto',
    ),
    Param(
      'map',
      'Stored commentary-map ID, or inline JSON / @path/to/map.commentary-map.json(.gz) payload',
      table: true,
    ),
    Param(
      'id',
      'Optional map ID override when importing a compact JSON file without an "id" field',
    ),
    Param(
      'ref',
      'Structural unit reference to resolve (e.g. "Part 2.19.1", "II.19", "Namat 4.1", "1028a")',
    ),
    Param(
      'from',
      'Edition key, pack ID, or alias to resolve from (defaults to the map’s base edition)',
    ),
    Param(
      'group',
      'Optional group/part/book filter for coverage summaries (e.g. "Part 2", "2", "Namat 4")',
    ),
    Param(
      'gaps_only',
      'yes: restrict coverage summary units to those with at least one export gap',
      fallback: 'no',
    ),
    Param(
      'reviews',
      'Optional JSON or TSV human review overlay (inline or @path/to/reviews.tsv)',
      table: true,
    ),
    Param(
      'attest',
      'yes: inspect installed packs for live incipits and script-agnostic heuristic overlap '
          '(never auto-promotes unreviewed candidates)',
      fallback: 'yes',
    ),
    Param('pack', 'Optional pack ID filter when listing stored commentary maps'),
    Param('work', 'Optional canonical work ID filter when listing stored commentary maps'),
    Param('format', 'Output format: text, markdown, tsv, or json', fallback: 'text'),
  ],
  _runCommentaryMap,
  _showCommentaryMap,
);

Future<CommentaryMapDocument> _loadCommentaryMap(
  Library library,
  String rawMap, {
  String? fallbackId,
}) async {
  final trimmed = rawMap.trim();
  if (trimmed.isEmpty) {
    throw UserError('Specify --map=<id> or --map=@path/to/map.commentary-map.json');
  }
  if (trimmed.startsWith('{')) {
    try {
      return decodeCommentaryMapInput(trimmed, fallbackId: fallbackId);
    } on FormatException catch (e) {
      throw UserError('Invalid commentary map JSON: ${e.message}');
    }
  }
  if (isValidCommentaryMapId(trimmed) && library is CommentaryMapLibrary) {
    final stored = await library.commentaryMapStore.readMap(trimmed);
    if (stored != null) return stored;
  }
  // Fall back to base64 / gzip decoding (e.g. @file.commentary-map.json.gz read via table param).
  try {
    return decodeCommentaryMapInput(trimmed, fallbackId: fallbackId);
  } on FormatException {
    throw UserError(
      'No stored commentary map "$trimmed" found (and input is not valid commentary-map JSON).',
    );
  }
}

Future<Json> _runCommentaryMap(Library library, Json a) async {
  final fmt = (a['format'] as String? ?? 'text').trim().toLowerCase();
  if (!const {'text', 'markdown', 'tsv', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use text, markdown, tsv, or json');
  }

  final rawMap = (a['map'] as String?)?.trim() ?? '';
  final refRaw = (a['ref'] as String?)?.trim() ?? '';
  final overrideId = (a['id'] as String?)?.trim();
  var action = (a['action'] as String? ?? 'auto').trim().toLowerCase();
  if (action == 'auto') {
    if (rawMap.isEmpty) {
      action = 'list';
    } else if (refRaw.isNotEmpty) {
      action = 'resolve';
    } else {
      action = 'coverage';
    }
  }

  switch (action) {
    case 'list':
      final store = _commentaryMapStoreOf(library);
      final packFilter = (a['pack'] as String?)?.trim();
      final workFilter = (a['work'] as String?)?.trim();
      final maps = await store.listMaps(packId: packFilter, workId: workFilter);
      final rows = [
        for (final m in maps)
          {
            'id': m.id,
            'title': m.title,
            'base_key': m.baseKey,
            if (m.baseWorkId.isNotEmpty) 'base_work_id': m.baseWorkId,
            'editions': m.editions.length,
            'units': m.units.length,
            'licence': m.licence,
          },
      ];
      return {
        'mode': 'list',
        'format': fmt,
        'count': rows.length,
        'maps': rows,
        if (fmt == 'json') 'output': const JsonEncoder.withIndent('  ').convert({'maps': rows}),
      };

    case 'import':
      final store = _commentaryMapStoreOf(library);
      if (rawMap.isEmpty) {
        throw UserError('Pass --map=@file.commentary-map.json(.gz) to import a commentary map');
      }
      final CommentaryMapDocument doc;
      try {
        doc = decodeCommentaryMapInput(
          rawMap,
          fallbackId: (overrideId != null && overrideId.isNotEmpty) ? overrideId : null,
        );
      } on FormatException catch (e) {
        throw UserError('Invalid commentary map: ${e.message}');
      }
      await store.writeMap(doc);
      final cov = doc.coverageReport();
      return {
        'mode': 'import',
        'format': fmt,
        'id': doc.id,
        'title': doc.title,
        'editions': doc.editions.length,
        'units': doc.units.length,
        'total_candidate_links': cov.totalCandidateLinks,
        'total_gaps': cov.totalGaps,
        if (fmt == 'json') 'output': const JsonEncoder.withIndent('  ').convert(doc.toJson()),
      };

    case 'remove':
      final store = _commentaryMapStoreOf(library);
      final id = (overrideId != null && overrideId.isNotEmpty) ? overrideId : rawMap;
      if (id.isEmpty || !isValidCommentaryMapId(id)) {
        throw UserError('Specify a valid stored map ID via --map=<id> or --id=<id> to remove');
      }
      final removed = await store.deleteMap(id);
      return {'mode': 'remove', 'format': fmt, 'id': id, 'removed': removed};

    case 'export':
      final doc = await _loadCommentaryMap(
        library,
        rawMap,
        fallbackId: (overrideId != null && overrideId.isNotEmpty) ? overrideId : null,
      );
      final payload = doc.encodeJson(pretty: true);
      return {'mode': 'export', 'format': 'json', 'output': payload, ...doc.toJson()};

    case 'resolve':
      final doc = await _loadCommentaryMap(
        library,
        rawMap,
        fallbackId: (overrideId != null && overrideId.isNotEmpty) ? overrideId : null,
      );
      if (refRaw.isEmpty) {
        throw UserError('Specify --ref=<unit> when using --action=resolve');
      }
      final fromRaw = (a['from'] as String?)?.trim() ?? '';
      if (fromRaw.isNotEmpty && doc.editionFor(fromRaw) == null) {
        throw UserError(
          'Unknown edition "$fromRaw" in map "${doc.id}": expected one of ${doc.editionKeys.join(", ")}',
        );
      }
      final reviews = _parseReviewsArg(a['reviews'] as String?);
      final attest = (a['attest'] as String? ?? 'yes').trim().toLowerCase() != 'no';
      final installedPacks = <String, Pack>{};
      if (attest) {
        final packIds = {
          for (final ed in doc.editions)
            if (ed.packId.isNotEmpty) ed.packId.toLowerCase(),
        };
        for (final info in library.packs) {
          if (packIds.contains(info.id.toLowerCase()) || doc.editionFor(info.id) != null) {
            installedPacks[info.id] = await openOnce(library, info.id);
          }
        }
      }
      final resolution = doc.resolve(
        refRaw,
        from: fromRaw.isEmpty ? null : fromRaw,
        reviews: reviews,
        installedPacks: installedPacks,
      );
      if (resolution == null) {
        throw UserError('Could not resolve unit "$refRaw" in commentary map "${doc.id}"');
      }
      final output = switch (fmt) {
        'markdown' => resolution.toMarkdown(),
        'tsv' => resolution.toTsv(),
        'json' => const JsonEncoder.withIndent('  ').convert(resolution.toJson()),
        _ => '',
      };
      return {
        'mode': 'resolve',
        'format': fmt,
        if (output.isNotEmpty) 'output': output,
        ...resolution.toJson(),
      };

    case 'coverage':
      final doc = await _loadCommentaryMap(
        library,
        rawMap,
        fallbackId: (overrideId != null && overrideId.isNotEmpty) ? overrideId : null,
      );
      final group = (a['group'] as String?)?.trim();
      final gapsOnly = (a['gaps_only'] as String? ?? 'no').trim().toLowerCase() == 'yes';
      final reviews = _parseReviewsArg(a['reviews'] as String?);
      final report = doc.coverageReport(group: group, gapsOnly: gapsOnly, reviews: reviews);
      final output = switch (fmt) {
        'markdown' => report.toMarkdown(),
        'tsv' => report.toTsv(),
        'json' => const JsonEncoder.withIndent('  ').convert(report.toJson()),
        _ => '',
      };
      return {
        'mode': 'coverage',
        'format': fmt,
        if (output.isNotEmpty) 'output': output,
        ...report.toJson(),
      };

    default:
      throw UserError(
        'Unknown action "$action": use auto, list, import, resolve, coverage, export, or remove',
      );
  }
}

Map<String, CommentaryLinkReviewRecord> _parseReviewsArg(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) return const {};
  try {
    return parseCommentaryLinkReviews(trimmed);
  } on FormatException catch (e) {
    throw UserError('Invalid review overlay: ${e.message}');
  }
}

String _showCommentaryMap(Json r) {
  final fmt = r['format'] as String? ?? 'text';
  if (fmt != 'text' && r['output'] is String) {
    return r['output'] as String;
  }

  final mode = r['mode'] as String? ?? '';
  final b = StringBuffer();

  if (mode == 'list') {
    final maps = _list(r, 'maps');
    if (maps.isEmpty) {
      return 'No commentary maps stored yet. Import one with: folio commentary-map --action=import --map=@file.commentary-map.json';
    }
    b.writeln('Stored commentary maps (${maps.length}):');
    for (final m in maps) {
      b.writeln('  - ${m['id']}: ${m['title']} (${m['editions']} editions, ${m['units']} units)');
    }
    return b.toString().trimRight();
  }

  if (mode == 'import') {
    return 'Imported commentary map "${r['id']}" (${r['title']}): '
        '${r['editions']} editions, ${r['units']} units, '
        '${r['total_candidate_links']} candidate links, ${r['total_gaps']} export gaps.';
  }

  if (mode == 'remove') {
    return r['removed'] == true
        ? 'Removed commentary map "${r['id']}".'
        : 'No commentary map "${r['id']}" was stored.';
  }

  if (mode == 'resolve') {
    b
      ..writeln(
        '${r['map_title']} — ${r['unit_label']} (from ${r['from_key']}: ${r['from_title']})',
      )
      ..writeln('  Evidence notice: ${r['disclosure']}')
      ..writeln('  Canonical unit: ${r['unit_id']}');
    if (r['source_has_gap'] == true) {
      b.writeln('  Queried edition: [GAP] ${r['source_gap_notice']}');
    } else {
      b.writeln('  Queried edition ref: ${r['source_ref']}');
    }
    b.writeln(
      '  Targets: ${r['populated_count']} populated (${r['reviewed_count']} reviewed, '
      '${r['unreviewed_count']} unreviewed), ${r['gap_count']} gaps',
    );
    for (final link in _list(r, 'links')) {
      final isGap = link['is_gap'] == true;
      final tag = isGap ? 'GAP' : (link['is_reviewed'] == true ? 'REVIEWED' : 'UNREVIEWED');
      final refText = isGap ? '(no populated segment in export)' : '${link['target_ref']}';
      final author = '${link['target_author'] ?? ''}'.isNotEmpty
          ? '${link['target_author']}'
          : '${link['target_key']}';
      b.writeln(
        '  [$tag] ${link['direction']} -> $author (${link['target_key']}, ${link['target_role']}): '
        '$refText · ${link['review_label']}',
      );
      if (link['gap_notice'] case final String g when g.isNotEmpty) {
        b.writeln('      Gap note: $g');
      }
      if (link['review_note'] case final String n when n.isNotEmpty) {
        b.writeln('      Review note (${link['reviewer']}): $n');
      }
      if (link['target_incipit'] case final String inc when inc.isNotEmpty) {
        b.writeln('      Incipit: $inc');
      }
      final overlap = (link['lexical_overlap_tokens'] as List?)?.cast<String>() ?? const [];
      if (overlap.isNotEmpty) {
        b.writeln(
          '      Heuristic lexical overlap (${overlap.length} words; not verification): '
          '${overlap.take(8).join(', ')}',
        );
      }
    }
    return b.toString().trimRight();
  }

  final scope = r['group_filter'] ?? 'All groups';
  b
    ..writeln('${r['map_title']} — Bidirectional Coverage ($scope)')
    ..writeln('  Evidence notice: ${r['disclosure']}')
    ..writeln(
      '  Units: ${r['total_units']} · Candidate links: ${r['total_candidate_links']} '
      '(${r['reviewed_links']} reviewed, ${r['unreviewed_links']} unreviewed) · '
      'Export gaps: ${r['total_gaps']}',
    );
  for (final ed in _list(r, 'editions')) {
    final name = '${ed['author'] ?? ''}'.isNotEmpty ? '${ed['author']}' : '${ed['key']}';
    b.writeln(
      '  - $name (${ed['key']} · ${ed['role']} · ${ed['pack_id']}): '
      'populated ${ed['filtered_populated']}/${ed['filtered_total_units']}, gaps ${ed['filtered_gaps']}',
    );
  }
  if (r['gaps_only'] == true) {
    final units = _list(r, 'units');
    b.writeln('  Units with export gaps (${units.length}):');
    for (final u in units.take(20)) {
      final missing = (u['missing_editions'] as List).join(', ');
      b.writeln('    ${u['id']} (${u['label']}): missing $missing');
    }
    if (units.length > 20) {
      b.writeln('    … and ${units.length - 20} more (use --format=tsv or --format=json for all)');
    }
  }
  return b.toString().trimRight();
}
