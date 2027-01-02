part of '../commands.dart';

StandoffAlignmentStore _standoffStoreOf(Library library) {
  if (library is StandoffAlignmentLibrary) {
    return library.standoffAlignmentStore;
  }
  throw UserError('This library does not support persistent stand-off alignments.');
}

double _parseSureThreshold(Object? raw) {
  if (raw == null) return defaultStandoffSureThreshold;
  final text = '$raw'.trim();
  if (text.isEmpty) return defaultStandoffSureThreshold;
  final parsed = double.tryParse(text);
  if (parsed == null || !parsed.isFinite || parsed < 0 || parsed > 1) {
    throw UserError('Invalid sure_threshold "$raw": expected a number between 0 and 1.');
  }
  return parsed;
}

String _requireEditionParam(Json a, String key, String action) {
  final value = (a[key] as String? ?? '').trim();
  if (value.isEmpty) {
    throw UserError('action="$action" requires --$key=<edition-id>.');
  }
  if (!isValidStandoffEditionId(value)) {
    throw UserError('Invalid edition id "$value" for --$key.');
  }
  return value;
}

Future<Json> _standoffAlign(Library library, Json a) async {
  final action = (a['action'] as String? ?? 'list').trim().toLowerCase();
  final store = _standoffStoreOf(library);
  final sureThreshold = _parseSureThreshold(a['sure_threshold']);
  final installedIds = {for (final p in library.packs) p.id};

  switch (action) {
    case 'list':
      final filterEdition = (a['source'] as String? ?? '').trim();
      final docs = await store.listAlignments(
        editionId: filterEdition.isEmpty ? null : filterEdition,
      );
      return {
        'action': 'list',
        if (filterEdition.isNotEmpty) 'filter_edition': filterEdition,
        'count': docs.length,
        'alignments': [
          for (final doc in docs)
            {
              ...summarizeStandoffAlignment(doc).toJson(),
              'source_installed': installedIds.contains(doc.provenance.sourceEditionId),
              'target_installed': installedIds.contains(doc.provenance.targetEditionId),
            },
        ],
      };

    case 'import':
      final raw = (a['alignment'] as String? ?? '').trim();
      if (raw.isEmpty) {
        throw UserError(
          'action="import" requires --alignment=@file.align.json(.gz) or inline JSON.',
        );
      }
      final AlignmentExchangeDocument doc;
      try {
        doc = decodeStandoffAlignmentInput(raw);
      } on FormatException catch (e) {
        throw UserError(e.message);
      }
      await store.writeAlignment(doc);
      final summary = summarizeStandoffAlignment(doc);
      final srcId = doc.provenance.sourceEditionId;
      final tgtId = doc.provenance.targetEditionId;
      final bothInstalled = installedIds.contains(srcId) && installedIds.contains(tgtId);
      var hydrated = false;
      String? hydrationNote;
      if (bothInstalled) {
        final source = await library.open(srcId);
        final target = await library.open(tgtId);
        hydrated = StandoffAlignment.register(source, target, doc, sureThreshold: sureThreshold);
        if (!hydrated) {
          hydrationNote =
              'Saved to store, but installed edition revisions do not match provenance '
              '(${doc.provenance.sourceRevision} / ${doc.provenance.targetRevision}).';
        }
      } else {
        hydrationNote =
            'Saved to store. Install both "$srcId" and "$tgtId" to activate parallel views.';
      }
      return {
        'action': 'import',
        'stored': true,
        'hydrated': hydrated,
        'sure_threshold': sureThreshold,
        'source_installed': installedIds.contains(srcId),
        'target_installed': installedIds.contains(tgtId),
        'note': ?hydrationNote,
        'summary': summary.toJson(),
      };

    case 'inspect':
      final srcId = _requireEditionParam(a, 'source', 'inspect');
      final tgtId = _requireEditionParam(a, 'target', 'inspect');
      final doc = await store.readAlignment(srcId, tgtId);
      if (doc == null) {
        throw UserError('No stand-off alignment stored for "$srcId" and "$tgtId".');
      }
      final summary = summarizeStandoffAlignment(doc);
      final bothInstalled =
          installedIds.contains(doc.provenance.sourceEditionId) &&
          installedIds.contains(doc.provenance.targetEditionId);
      var hydrated = false;
      var standTogetherReady = false;
      var hasWordLinks = false;
      if (bothInstalled) {
        final source = await library.open(doc.provenance.sourceEditionId);
        final target = await library.open(doc.provenance.targetEditionId);
        hydrated = StandoffAlignment.register(source, target, doc, sureThreshold: sureThreshold);
        if (hydrated) {
          standTogetherReady = standTogether(source, target);
          hasWordLinks = linked(source, target);
        }
      }
      return {
        'action': 'inspect',
        'summary': summary.toJson(),
        'provenance': doc.provenance.toJson(),
        'source_installed': installedIds.contains(doc.provenance.sourceEditionId),
        'target_installed': installedIds.contains(doc.provenance.targetEditionId),
        'hydrated': hydrated,
        'stand_together': standTogetherReady,
        'has_word_links': hasWordLinks,
        'sure_threshold': sureThreshold,
      };

    case 'export':
      final srcId = _requireEditionParam(a, 'source', 'export');
      final tgtId = _requireEditionParam(a, 'target', 'export');
      final doc = await store.readAlignment(srcId, tgtId);
      if (doc == null) {
        throw UserError('No stand-off alignment stored for "$srcId" and "$tgtId".');
      }
      return {
        'action': 'export',
        'summary': summarizeStandoffAlignment(doc).toJson(),
        'document': doc.toJson(),
      };

    case 'catalog':
      final revision = (a['revision'] as String? ?? '').trim();
      final effectiveRevision = revision.isEmpty ? defaultStandoffCatalogRevision : revision;
      final filterEdition = (a['source'] as String? ?? '').trim();
      final RemoteStandoffAlignmentIndex index;
      try {
        index = await fetchRemoteStandoffIndex(
          client: standoffRemoteClientOverride,
          baseUri: standoffRemoteBaseUriOverride,
          revision: effectiveRevision,
        );
      } on FormatException catch (e) {
        throw UserError(e.message);
      }
      final localDocs = await store.listAlignments();
      final localKeys = {
        for (final d in localDocs)
          standoffPairKey(d.provenance.sourceEditionId, d.provenance.targetEditionId),
      };
      final entries = filterEdition.isEmpty ? index.entries : index.forEdition(filterEdition);
      return {
        'action': 'catalog',
        'revision': effectiveRevision,
        'updated': index.updated,
        if (filterEdition.isNotEmpty) 'filter_edition': filterEdition,
        'count': entries.length,
        'alignments': [
          for (final entry in entries)
            {
              ...entry.toJson(),
              'installed_locally': localKeys.contains(entry.pairKey),
              'source_installed': installedIds.contains(entry.sourceEditionId),
              'target_installed': installedIds.contains(entry.targetEditionId),
            },
        ],
      };

    case 'fetch':
      final revision = (a['revision'] as String? ?? '').trim();
      final effectiveRevision = revision.isEmpty ? defaultStandoffCatalogRevision : revision;
      final pairId = (a['pair'] as String? ?? '').trim();
      final srcId = (a['source'] as String? ?? '').trim();
      final tgtId = (a['target'] as String? ?? '').trim();
      final fetchAll = a['all'] == true || '${a['all'] ?? ''}'.trim().toLowerCase() == 'true';
      final RemoteStandoffAlignmentIndex index;
      try {
        index = await fetchRemoteStandoffIndex(
          client: standoffRemoteClientOverride,
          baseUri: standoffRemoteBaseUriOverride,
          revision: effectiveRevision,
        );
      } on FormatException catch (e) {
        throw UserError(e.message);
      }
      final targets = <RemoteStandoffAlignmentEntry>[];
      if (pairId.isNotEmpty) {
        final match = index.findById(pairId);
        if (match == null) {
          throw UserError('No published stand-off alignment with pair id "$pairId".');
        }
        targets.add(match);
      } else if (srcId.isNotEmpty || tgtId.isNotEmpty) {
        if (srcId.isEmpty || tgtId.isEmpty) {
          throw UserError(
            'action="fetch" requires both --source and --target, or --pair, or --all.',
          );
        }
        final match = index.findForPair(srcId, tgtId);
        if (match == null) {
          throw UserError('No published stand-off alignment found for "$srcId" and "$tgtId".');
        }
        targets.add(match);
      } else if (fetchAll) {
        for (final entry in index.entries) {
          if (installedIds.contains(entry.sourceEditionId) &&
              installedIds.contains(entry.targetEditionId)) {
            targets.add(entry);
          }
        }
      } else {
        throw UserError(
          'action="fetch" requires --pair=<id>, --source=<id> --target=<id>, or --all=true.',
        );
      }

      final fetched = <Json>[];
      for (final entry in targets) {
        try {
          final result = await syncRemoteStandoffAlignment(
            library,
            entry,
            client: standoffRemoteClientOverride,
            baseUri: standoffRemoteBaseUriOverride,
            revision: effectiveRevision,
            sureThreshold: sureThreshold,
          );
          fetched.add({
            'id': entry.id,
            'sha256': entry.sha256,
            'bytes': entry.bytes,
            'hydrated': result.hydrated,
            'source_installed': result.sourceInstalled,
            'target_installed': result.targetInstalled,
            'note': ?result.note,
            'summary': result.summary.toJson(),
          });
        } on FormatException catch (e) {
          throw UserError(e.message);
        }
      }
      return {
        'action': 'fetch',
        'revision': effectiveRevision,
        'count': fetched.length,
        'fetched': fetched,
      };

    case 'remove':
      final srcId = _requireEditionParam(a, 'source', 'remove');
      final tgtId = _requireEditionParam(a, 'target', 'remove');
      final removed = await store.deleteAlignment(srcId, tgtId);
      if (installedIds.contains(srcId) && installedIds.contains(tgtId)) {
        final source = await library.open(srcId);
        final target = await library.open(tgtId);
        StandoffAlignment.unregister(source, target);
      }
      return {
        'action': 'remove',
        'source': srcId,
        'target': tgtId,
        'pair_key': standoffPairKey(srcId, tgtId),
        'removed': removed,
      };

    default:
      throw UserError(
        'Unknown action "$action" for standoff-align: use list, catalog, fetch, import, inspect, export, or remove.',
      );
  }
}

/// Optional test hook allowing offline unit tests to supply a mock [http.Client]
/// for `standoff-align --action=catalog|fetch`.
http.Client? standoffRemoteClientOverride;

/// Optional test hook overriding the remote catalog base URI for tests.
Uri? standoffRemoteBaseUriOverride;

String _showStandoffAlign(Json r) {
  final action = r['action'] as String? ?? 'list';
  switch (action) {
    case 'list':
      final items = _list(r, 'alignments');
      if (items.isEmpty) {
        return 'No stand-off alignments stored.';
      }
      return [
        'Stored stand-off alignments (${items.length}):',
        for (final item in items)
          '  ${item['source_edition_id']} <-> ${item['target_edition_id']} '
              '[${item['method']}] '
              'p=${item['paragraph_units']} s=${item['sentence_units']} '
              'w=${item['word_units']} unaligned=${item['unaligned_units']}'
              '${item['model_id'] != null ? ' model=${item['model_id']}' : ''}',
      ].join('\n');

    case 'catalog':
      final items = _list(r, 'alignments');
      if (items.isEmpty) {
        return 'No published stand-off alignments found.';
      }
      return [
        'Published stand-off alignments (${items.length}, revision ${r['revision']}):',
        for (final item in items)
          '  ${item['id']} (${item['source_language']}->${item['target_language']}) '
              '${item['source_edition_id']} <-> ${item['target_edition_id']} '
              'p=${item['paragraph_units_aligned']} s=${item['sentence_units_aligned']} '
              'w=${item['word_links_total']}(${item['word_links_sure']} sure) '
              '${item['installed_locally'] == true ? '[local]' : '[remote]'}',
      ].join('\n');

    case 'fetch':
      final items = _list(r, 'fetched');
      if (items.isEmpty) {
        return 'No matching published stand-off alignments to fetch for installed editions.';
      }
      return [
        'Fetched and verified ${items.length} stand-off alignment(s):',
        for (final item in items)
          () {
            final summary = item['summary'] as Json;
            return '  ${item['id']}: ${summary['source_edition_id']} <-> '
                '${summary['target_edition_id']} '
                '(p=${summary['paragraph_units']}, s=${summary['sentence_units']}, '
                'w=${summary['word_units']}, hydrated=${item['hydrated'] == true ? 'yes' : 'no'})';
          }(),
      ].join('\n');

    case 'import':
      final summary = r['summary'] as Json;
      return [
        'Imported stand-off alignment: ${summary['source_edition_id']} <-> '
            '${summary['target_edition_id']} [${summary['method']}]',
        'Units: ${summary['total_units']} '
            '(paragraphs ${summary['paragraph_units']}, '
            'sentences ${summary['sentence_units']}, '
            'words ${summary['word_units']}, '
            'unaligned ${summary['unaligned_units']})',
        'Hydrated: ${r['hydrated'] == true ? 'yes' : 'no'}',
        if (r['note'] case final String note) note,
      ].join('\n');

    case 'inspect':
      final summary = r['summary'] as Json;
      return [
        'Stand-off alignment: ${summary['source_edition_id']} <-> ${summary['target_edition_id']}',
        'Method: ${summary['method']} '
            '(editorial ${summary['editorial_units']}, '
            'reviewed ${summary['reviewed_units']}, '
            'automatic ${summary['automatic_units']})',
        if (summary['model_id'] != null)
          'Model: ${summary['model_id']}'
              '${summary['model_revision'] != null ? ' (${summary['model_revision']})' : ''}',
        'Units: ${summary['total_units']} '
            '(paragraphs ${summary['paragraph_units']}, '
            'sentences ${summary['sentence_units']}, '
            'words ${summary['word_units']}, '
            'unaligned ${summary['unaligned_units']}, '
            'many-to-many ${summary['many_to_many_units']})',
        'Installed: source=${r['source_installed']}, target=${r['target_installed']} · '
            'hydrated=${r['hydrated']} · parallel=${r['stand_together']} · '
            'word-links=${r['has_word_links']}',
      ].join('\n');

    case 'export':
      return const JsonEncoder.withIndent('  ').convert(r['document']);

    case 'remove':
      return r['removed'] == true
          ? 'Removed stand-off alignment ${r['pair_key']}.'
          : 'No stand-off alignment found for ${r['pair_key']}.';

    default:
      return const JsonEncoder.withIndent('  ').convert(r);
  }
}

final standoffAlignmentCommand = Command(
  'standoff-align',
  'manage_standoff_alignments',
  'List, browse remote catalog, fetch (SHA-256 verified), import, inspect, export, or remove '
      'persistent stand-off alignment packs (.align.json or .align.json.gz) that link two editions '
      'across paragraph, sentence, and word granularities without modifying the original .folio files.',
  [
    const Param(
      'action',
      'Operation: list, catalog, fetch, import, inspect, export, or remove',
      fallback: 'list',
    ),
    const Param(
      'alignment',
      'Stand-off alignment JSON or base64 gzipped payload (for action=import)',
      table: true,
    ),
    const Param('pair', 'Published catalog pair ID (e.g. ghazali-munqidh-ar-en) for action=fetch'),
    const Param(
      'source',
      'First edition ID (filter for list/catalog; required with target for fetch/inspect/export/remove)',
    ),
    const Param('target', 'Second edition ID (required for fetch/inspect/export/remove)'),
    const Param(
      'all',
      'When true with action=fetch, fetch all published alignments whose both editions are installed',
    ),
    const Param(
      'revision',
      'Optional 40-hex commit SHA in cstr/crispfolio-sources for action=catalog|fetch',
    ),
    const Param(
      'sure_threshold',
      'Confidence cutoff in [0, 1] separating sure word links from doubtful (?) links',
      fallback: '0.65',
    ),
  ],
  _standoffAlign,
  _showStandoffAlign,
  stores: true,
);
