/// Fails if a package we use has a licence outside the list, or if a text that
/// may only be downloaded has been put into the repository.
///
///     dart run tool/licence_check.dart
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Licence and words that identify it. LGPL is allowed by the project's rules
/// but cannot be met by a store build that links statically, so it needs a
/// decision each time and is not on the list.
const _allowed = {
  'BSD': ['Redistribution and use in source and binary forms'],
  'MIT': ['Permission is hereby granted, free of charge'],
  'Apache-2.0': ['Apache License', 'Version 2.0'],
  'MPL-2.0': ['Mozilla Public License', '2.0'],
};

/// The font files of the app, with their licence beside them.
const _fonts = 'app/assets/fonts/';

/// The clearance ledger grows with the catalogue. Bound each metadata record
/// independently, reject missing evidence and keep text files out of the audit.
bool _clearanceLedger(File file) {
  final registry = jsonDecode(file.readAsStringSync()) as Object?;
  if (registry is! Map<String, Object?>) return false;
  if (registry case {
    'metadata': final Map<String, Object?> metadata,
    'items': final List<Object?> items,
  }) {
    if (registry.length != 2 || utf8.encode(jsonEncode(metadata)).length > 4096) return false;
    final seen = <String>{};
    for (final item in items) {
      if (item case {
        'id': final String id,
        'status': final String status,
        'mirror': final bool mirror,
        'rights': final Map<String, Object?> rights,
        'source': final Map<String, Object?> source,
      }) {
        if (id.isEmpty ||
            !seen.add(id) ||
            !const {'cleared', 'pending', 'excluded'}.contains(status) ||
            mirror && status != 'cleared' ||
            rights.isEmpty ||
            source.isEmpty ||
            utf8.encode(jsonEncode(item)).length > 4096) {
          return false;
        }
      } else {
        return false;
      }
    }
    return items.isNotEmpty;
  }
  return false;
}

/// A held witness must point to the same file and reader as its audit record.
bool validOtzarHolds(Object? value) {
  if (value is! List<Object?> || value.isEmpty) return false;
  final seen = <String>{};
  const fields = {
    'kind',
    'reader_id',
    'path',
    'sha256',
    'claimed_licence',
    'status',
    'provider',
    'source',
    'version',
    'provenance_evidence',
    'upstream_terms',
    'reason',
  };
  for (final row in value) {
    if (row is! Map<String, Object?> ||
        row.length != 2 ||
        utf8.encode(jsonEncode(row)).length > 4096) {
      return false;
    }
    final hold = row['hold'], evidence = row['evidence'];
    if (hold is! Map<String, Object?> ||
        evidence is! Map<String, Object?> ||
        !hold.keys.every(fields.contains) ||
        !hold.values.every((v) => v is String) ||
        hold['status'] != 'hold' ||
        hold['kind'] != 'pinned') {
      return false;
    }
    final id = hold['reader_id'], digest = hold['sha256'], ids = evidence['reader_ids'];
    const evidenceFields = {
      'variant',
      'reader_ids',
      'path',
      'sha256',
      'claimed_licence',
      'edition',
      'export_url',
      'api',
      'version',
      'source',
      'label',
      'version_notes',
      'provider',
      'review_status',
    };
    if (id is! String ||
        id.isEmpty ||
        !seen.add(id) ||
        digest is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest) ||
        ids is! List<Object?> ||
        ids.length != 1 ||
        ids.single != id ||
        !evidence.keys.every(evidenceFields.contains) ||
        evidence.entries.any(
          (e) => e.key != 'reader_ids' && e.value != null && e.value is! String,
        ) ||
        [
          'sha256',
          'path',
          'claimed_licence',
          'provider',
        ].any((k) => hold[k] == null || hold[k] != evidence[k])) {
      return false;
    }
  }
  return true;
}

bool _validSourceSchemaNode(Object? node, {int depth = 0}) {
  if (depth > 8 || node is! Map<String, Object?>) return false;
  const allowed = {'addressTypes', 'depth', 'key', 'nodes', 'sectionNames'};
  if (!node.keys.every(allowed.contains)) return false;
  final key = node['key'];
  if (key is! String || key.isEmpty || key.length > 256) return false;
  final nodeDepth = node['depth'];
  if (nodeDepth != null && (nodeDepth is! int || nodeDepth < 0 || nodeDepth > 16)) return false;
  for (final listKey in const ['sectionNames', 'addressTypes']) {
    final values = node[listKey];
    if (values != null &&
        (values is! List<Object?> ||
            values.length > 16 ||
            values.any((v) => v is! String || v.length > 128))) {
      return false;
    }
  }
  final children = node['nodes'];
  if (children != null) {
    if (children is! List<Object?> || children.length > 512) return false;
    if (!children.every((child) => _validSourceSchemaNode(child, depth: depth + 1))) {
      return false;
    }
  }
  return true;
}

bool _validSourceStructure(Object? structure) {
  if (structure == null) return true;
  if (structure is! Map<String, Object?>) return false;
  const allowed = {
    'address_types',
    'base_text_mapping',
    'base_text_titles',
    'index_schema',
    'notes',
    'parallel_row_group',
    'section_names',
    'source_address_scheme',
    'source_rows',
  };
  if (!structure.keys.every(allowed.contains)) return false;
  for (final listKey in const ['address_types', 'base_text_titles', 'section_names']) {
    final values = structure[listKey];
    if (values != null &&
        (values is! List<Object?> ||
            values.length > 64 ||
            values.any((v) => v is! String || v.length > 256))) {
      return false;
    }
  }
  for (final strKey in const ['base_text_mapping', 'parallel_row_group', 'source_address_scheme']) {
    final value = structure[strKey];
    if (value != null && (value is! String || value.length > 256)) return false;
  }
  for (final intKey in const ['notes', 'source_rows']) {
    final value = structure[intKey];
    if (value != null && (value is! int || value < 0)) return false;
  }
  final schema = structure['index_schema'];
  if (schema != null && !_validSourceSchemaNode(schema)) return false;
  return true;
}

bool _validWikiPages(Object? pages) {
  if (pages == null) return true;
  if (pages is! List<Object?>) return false;
  const allowed = {
    'blocks',
    'history',
    'key',
    'revision',
    'selection',
    'sha256',
    'title',
    'url',
    'words',
  };
  const selectionAllowed = {'kind', 'value'};
  final hex64 = RegExp(r'^[a-f0-9]{64}$');
  for (final page in pages) {
    if (page is! Map<String, Object?> ||
        !page.keys.every(allowed.contains) ||
        utf8.encode(jsonEncode(page)).length > 1024) {
      return false;
    }
    final digest = page['sha256'];
    final url = page['url'];
    if (digest is! String ||
        !hex64.hasMatch(digest) ||
        url is! String ||
        !url.startsWith('https://')) {
      return false;
    }
    for (final entry in page.entries) {
      final v = entry.value;
      if (entry.key == 'selection') {
        if (v != null &&
            (v is! Map<String, Object?> ||
                !v.keys.every(selectionAllowed.contains) ||
                v.values.any((sv) => sv != null && (sv is! String || sv.length > 256)))) {
          return false;
        }
      } else if (v != null && v is! int && (v is! String || v.length > 512)) {
        return false;
      }
    }
  }
  return true;
}

/// Independent Judaica edition metadata grows with verified editions. Bound each
/// metadata record independently so no text payloads can enter the registry.
bool _judaicaRegistry(File file) {
  final registry = jsonDecode(file.readAsStringSync()) as Object?;
  if (registry is! Map<String, Object?>) return false;
  if (registry case {'schema': 1, 'works': final List<Object?> works}) {
    final header = {
      for (final e in registry.entries)
        if (e.key != 'works') e.key: e.value,
    };
    if (file.path.endsWith('otzar_next_editions.json') &&
        !validOtzarHolds(header.remove('upstream_rights_holds'))) {
      return false;
    }
    if (utf8.encode(jsonEncode(header)).length > 4096) return false;
    final seen = <String>{};
    final hex64 = RegExp(r'^[a-f0-9]{64}$');
    for (final work in works) {
      if (work case {
        'id': final String id,
        'tier': final String tier,
        'path': final String path,
        'sha256': final String sha256,
        'licence': final String licence,
        'credit': final String credit,
      }) {
        final base = Map<String, Object?>.of(work as Map<String, Object?>);
        final sourceStructure = base.remove('source_structure');
        final pages = base.remove('pages');
        if (id.isEmpty ||
            !seen.add(id) ||
            !const {'A', 'B'}.contains(tier) ||
            !path.startsWith('authors/') ||
            !hex64.hasMatch(sha256) ||
            licence.isEmpty ||
            credit.isEmpty ||
            !_validSourceStructure(sourceStructure) ||
            !_validWikiPages(pages) ||
            utf8.encode(jsonEncode(base)).length > 4096) {
          return false;
        }
      } else {
        return false;
      }
    }
    return works.isNotEmpty;
  }
  return false;
}

/// Per-work Arabic vocalisation coverage ledger (JSONL). Bound each row and
/// allow only numeric counts plus provenance metadata, never source text.
bool _hallbergCoverageLedger(File file) {
  const allowed = {
    'every_letter_vowelled',
    'final_mark_words',
    'letters',
    'licence',
    'licence_tier',
    'marked_letters',
    'marked_percent',
    'marked_words',
    'path',
    'quality',
    'reader',
    'sha256',
    'status',
    'vocalization_origin',
    'words',
  };
  const intFields = {
    'every_letter_vowelled',
    'final_mark_words',
    'letters',
    'marked_letters',
    'marked_words',
    'words',
  };
  final hex64 = RegExp(r'^[a-f0-9]{64}$');
  final seen = <String>{};
  var rows = 0;
  for (final raw in const LineSplitter().convert(file.readAsStringSync())) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    rows++;
    if (utf8.encode(line).length > 1024) return false;
    final decoded = jsonDecode(line) as Object?;
    if (decoded is! Map<String, Object?> || !decoded.keys.every(allowed.contains)) {
      return false;
    }
    final reader = decoded['reader'];
    final path = decoded['path'];
    final digest = decoded['sha256'];
    final licence = decoded['licence'];
    final tier = decoded['licence_tier'];
    final quality = decoded['quality'];
    final status = decoded['status'];
    final origin = decoded['vocalization_origin'];
    final pct = decoded['marked_percent'];
    if (reader is! String ||
        reader.isEmpty ||
        reader.length > 128 ||
        !seen.add(reader) ||
        path is! String ||
        !path.startsWith('authors/') ||
        path.length > 256 ||
        digest is! String ||
        !hex64.hasMatch(digest) ||
        licence is! String ||
        licence.isEmpty ||
        licence.length > 128 ||
        !const {'A', 'B'}.contains(tier) ||
        quality is! String ||
        quality.isEmpty ||
        quality.length > 128 ||
        status is! String ||
        status.isEmpty ||
        status.length > 64 ||
        origin is! String ||
        origin.isEmpty ||
        origin.length > 128 ||
        pct is! num ||
        pct < 0 ||
        pct > 100) {
      return false;
    }
    for (final field in intFields) {
      final value = decoded[field];
      if (value is! int || value < 0) return false;
    }
  }
  return rows > 0;
}

/// Verified Hallberg & SCTA reader pin index. Bound each bibliographic record
/// independently so no text payloads can enter the index.
bool _hallbergSctaReaderIndex(File file) {
  final decoded = jsonDecode(file.readAsStringSync()) as Object?;
  if (decoded is! Map<String, Object?> || decoded.length != 4) return false;
  final revision = decoded['revision'];
  final receipt = decoded['receipt_sha256'];
  final records = decoded['records'];
  final hex40 = RegExp(r'^[a-f0-9]{40}$');
  final hex64 = RegExp(r'^[a-f0-9]{64}$');
  if (decoded['schema'] != 1 ||
      revision is! String ||
      !hex40.hasMatch(revision) ||
      receipt is! String ||
      !hex64.hasMatch(receipt) ||
      records is! List<Object?> ||
      records.isEmpty) {
    return false;
  }
  const topKeys = {'authors', 'sources', 'variants', 'works'};
  const authorKeys = {'name'};
  const workKeys = {'title'};
  const sourceKeys = {'category', 'translation_status'};
  const variantKeys = {
    'bytes',
    'components',
    'credit',
    'id',
    'language',
    'licence',
    'notes',
    'path',
    'sha256',
    'source',
    'source_url',
    'tier',
    'total_components',
    'work',
  };
  const intVariantKeys = {'bytes', 'components', 'total_components'};
  final seen = <String>{};
  for (final record in records) {
    if (record is! Map<String, Object?> ||
        !record.keys.every(topKeys.contains) ||
        record.length != 4 ||
        utf8.encode(jsonEncode(record)).length > 2048) {
      return false;
    }
    final authors = record['authors'];
    final works = record['works'];
    final sources = record['sources'];
    final variants = record['variants'];
    if (authors is! Map<String, Object?> ||
        !authors.keys.every(authorKeys.contains) ||
        authors['name'] is! String ||
        (authors['name']! as String).length > 256 ||
        works is! Map<String, Object?> ||
        !works.keys.every(workKeys.contains) ||
        works['title'] is! String ||
        (works['title']! as String).length > 512 ||
        sources is! Map<String, Object?> ||
        !sources.keys.every(sourceKeys.contains) ||
        sources.values.any((v) => v != null && (v is! String || v.length > 128)) ||
        variants is! Map<String, Object?> ||
        !variants.keys.every(variantKeys.contains)) {
      return false;
    }
    final id = variants['id'];
    final path = variants['path'];
    final sha256 = variants['sha256'];
    final tier = variants['tier'];
    final licence = variants['licence'];
    final credit = variants['credit'];
    if (id is! String ||
        id.isEmpty ||
        !seen.add(id) ||
        path is! String ||
        !path.startsWith('authors/') ||
        sha256 is! String ||
        !hex64.hasMatch(sha256) ||
        !const {'A', 'B'}.contains(tier) ||
        licence is! String ||
        licence.isEmpty ||
        credit is! String ||
        credit.isEmpty) {
      return false;
    }
    for (final entry in variants.entries) {
      final v = entry.value;
      if (intVariantKeys.contains(entry.key)) {
        if (v != null && (v is! int || v < 0)) return false;
      } else if (v != null && (v is! String || v.length > 1024)) {
        return false;
      }
    }
  }
  return true;
}

/// The inventory contains per-language bibliographic records. Limit each
/// independently, including nested source credits and coverage statistics.
bool validVeteraInventory(Object? value) {
  if (value is! Map<String, Object?> || value.length != 3) return false;
  final rows = value['rows'];
  final digest = value['catalogue_sha256'];
  if (rows is! List<Object?> ||
      rows.isEmpty ||
      value['checked'] is! String ||
      !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(value['checked']! as String) ||
      DateTime.tryParse(value['checked']! as String) == null ||
      digest is! String ||
      !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
    return false;
  }
  bool fields(Object? data, Set<String> allowed, int limit) =>
      data is Map<String, Object?> &&
      data.keys.every(allowed.contains) &&
      data.values.every(
        (v) => v == null || v is bool || v is int || v is String && v.length <= 1024,
      ) &&
      utf8.encode(jsonEncode(data)).length <= limit;
  final seen = <(String, String)>{};
  for (final row in rows) {
    if (row is! Map<String, Object?> || utf8.encode(jsonEncode(row)).length > 8192) {
      return false;
    }
    final metadata = {...row};
    final inspection = metadata.remove('inspection');
    final slug = row['slug'];
    final language = row['language'];
    if (slug is! String ||
        slug.isEmpty ||
        language is! String ||
        language.isEmpty ||
        !seen.add((slug, language)) ||
        row['work_url'] != 'https://veteranovis.org/works/$slug' ||
        !fields(metadata, const {
          'slug',
          'language',
          'original_language',
          'author',
          'author_id',
          'author_death',
          'title',
          'complete',
          'work_rights',
          'work_contribution',
          'parallel_paragraphs',
          'language_added',
          'status',
          'work_url',
        }, 1024)) {
      return false;
    }
    if (inspection == null) continue;
    if (inspection is! Map<String, Object?>) return false;
    final review = {...inspection};
    final sources = review.remove('sources') ?? const <Object?>[];
    final coverage = review.remove('coverage');
    if (!fields(review, const {
      'bytes',
      'evidence',
      'hf_revision',
      'licence',
      'reason',
      'sections',
      'sha256',
      'state',
    }, 1024)) {
      return false;
    }
    if (coverage != null) {
      if (coverage is! Map<String, Object?>) return false;
      final counts = {...coverage};
      final headings = counts.remove('heading_only');
      if (headings != null &&
          (headings is! List<Object?> ||
              headings.length > 64 ||
              headings.any(
                (id) => id is! String || !RegExp(r'^section-[0-9]{1,12}$').hasMatch(id),
              ))) {
        return false;
      }
      if (!fields(counts, const {
        'ordered',
        'translation_only',
        'shared',
        'scope',
        'original_only',
      }, 256)) {
        return false;
      }
    }
    if (sources is! List<Object?> || sources.length > 16) return false;
    for (final source in sources) {
      if (!fields(source, const {
        'basis',
        'credit',
        'id',
        'licence_code',
        'licence_url',
        'title',
        'url',
      }, 1536)) {
        return false;
      }
    }
  }
  return true;
}

/// The upstream audit records claims and review decisions, never source text.
bool validOtzarAudit(Object? audit) {
  if (audit is! Map<String, Object?> || audit['schema'] != 1) return false;
  final revision = audit['hf_revision'];
  if (revision is! String || !RegExp(r'^[a-f0-9]{40}$').hasMatch(revision)) return false;
  const tables = {'direct', 'pinned', 'representative_direct_version_checks'};
  final header = Map.of(audit)..removeWhere((key, _) => tables.contains(key));
  if (utf8.encode(jsonEncode(header)).length > 4096) return false;
  const fields = {
    'variant',
    'reader_ids',
    'path',
    'sha256',
    'claimed_licence',
    'edition',
    'export_url',
    'api',
    'version',
    'source',
    'label',
    'version_notes',
    'provider',
    'review_status',
    'reader_id',
    'title',
    'source_parts',
    'family',
  };
  bool scalar(Object? value) => value == null || value is num || value is bool || value is String;
  const partFields = {'bytes', 'version', 'source', 'path'};
  for (final table in tables) {
    final rows = audit[table];
    if (rows is! List<Object?>) return false;
    for (final row in rows) {
      if (row is! Map<String, Object?> ||
          !row.keys.every(fields.contains) ||
          row['review_status'] is! String ||
          utf8.encode(jsonEncode(row)).length > 4096) {
        return false;
      }
      for (final entry in row.entries) {
        if (entry.key == 'source_parts') continue;
        final value = entry.value;
        if (entry.key == 'reader_ids') {
          if (table != 'pinned' || value is! List<Object?> || !value.every((id) => id is String)) {
            return false;
          }
        } else if (!scalar(value)) {
          return false;
        }
      }
      if (table == 'direct') {
        final parts = row['source_parts'];
        if (row['reader_id'] is! String ||
            parts is! List<Object?> ||
            !parts.every(
              (part) =>
                  part is Map<String, Object?> &&
                  part.keys.every(partFields.contains) &&
                  part.values.every(scalar),
            )) {
          return false;
        }
      } else if (row['path'] is! String || row.containsKey('source_parts')) {
        return false;
      }
    }
  }
  return true;
}

// Generated from the pinned WORDS data in crisp_language/tool/words.py.
const _sharedWords = {
  'packages/crisp_language/lib/src/words_endings.dart':
      '68422f3daea5103a828d9e7a92ea94b3bb3aa6a5421fc2f83ced3601e8b2c122',
  'packages/crisp_language/lib/src/words_stems1.dart':
      '849116505c4b3cd924d22427e2d2e8564b09e5f93cf68e7c0711432e4d0b4b5d',
  'packages/crisp_language/lib/src/words_stems2.dart':
      'afd95c6714dd68b0ff1fc05a0051894fa1c2409ba960393c5c1728d8dc904c49',
  'packages/crisp_language/tool/words_NOTICE.md':
      '14516cb5bb1207cd0b02f5299eb4f4ef1c7d08d25858815123bc087b728dda79',
};

// Single-thread CrispASR build 9c105682, artifact 18397676727, with the
// licence and notices from that revision. See app/web/crispasr/README.md.
const _readerRuntime = {
  'app/web/crispasr/libwhisper.wasm':
      'ad7544fcc5fbf159587e240f3cdb1d29d4f2093b56c2712f1ee74b06c4c7587a',
  'app/web/crispasr/libwhisper.js':
      '12a304ed75098de3d7f8456f3e58bc98cabb1563ad44f2fe784bf160716ff3ff',
  'app/web/crispasr/LICENSE': 'aa918fb53ff1948e12cdae8136e045210fb6db222a1f6f0c14bad48e6de2100e',
  'app/web/crispasr/THIRD_PARTY_NOTICES.txt':
      '176a1417b47dc146a7c36b7a51c77b6a33c406ba679772dac10c71faf9a51bf0',
};

void main(List<String> arguments) {
  final appOnly = arguments.contains('--app');
  final requireApp = appOnly || arguments.contains('--require-app');
  final problems = <String>[];
  final seen = <String, int>{};
  final checked = <Uri>{};
  void check(File config) {
    final packages =
        (jsonDecode(config.readAsStringSync()) as Map<String, Object?>)['packages']
            as List<Object?>;
    for (final p in packages.cast<Map<String, Object?>>()) {
      final root = config.absolute.uri.resolve('${p['rootUri']}/');
      if (root.path.startsWith(Directory.current.absolute.uri.path)) continue; // our own
      if (!checked.add(root)) continue;
      final licence = _licence(root);
      if (licence == null) {
        problems.add('${p['name']}: no licence on the list');
      } else {
        seen.update(licence, (n) => n + 1, ifAbsent: () => 1);
      }
    }
  }

  if (!appOnly) {
    final config = File('.dart_tool/package_config.json');
    if (!config.existsSync()) {
      stderr.writeln('Run "dart pub get" in the root folder first.');
      exit(2);
    }
    check(config);
  }
  final app = File('app/.dart_tool/package_config.json');
  if (app.existsSync()) {
    check(app);
  } else if (requireApp) {
    stderr.writeln('Run "flutter pub get" in app/ first.');
    exit(2);
  } else {
    stdout.writeln('App not checked: run "flutter pub get" in app/ first.');
  }

  final tracked = Process.runSync('git', ['ls-files', '-co', '--exclude-standard']);
  if (tracked.exitCode != 0) problems.add('git ls-files failed: ${tracked.stderr}');
  final paths = const LineSplitter().convert(tracked.stdout as String).toSet();
  for (final entry in _sharedWords.entries) {
    final file = File(entry.key);
    if (!paths.contains(entry.key) ||
        !file.existsSync() ||
        sha256.convert(file.readAsBytesSync()).toString() != entry.value) {
      problems.add('${entry.key}: review shared WORDS tables and notice');
    }
  }
  if (paths.any(_readerRuntime.containsKey)) {
    for (final entry in _readerRuntime.entries) {
      final file = File(entry.key);
      if (!paths.contains(entry.key) ||
          !file.existsSync() ||
          sha256.convert(file.readAsBytesSync()).toString() != entry.value) {
        problems.add('${entry.key}: review missing or changed CrispASR runtime or notices');
      }
    }
  }
  for (final path in paths) {
    if (_readerRuntime.containsKey(path) || _sharedWords.containsKey(path)) continue;
    final file = File(path);
    final fixture = path.startsWith('packages/folio_core/test/fixtures/');
    if (path.endsWith('.folio') && !fixture) {
      problems.add('$path: packs are not kept in the repository');
    }
    if (path == 'tool/hf_clearance.json' || path == 'tool/quran_clearance.json') {
      if (!_clearanceLedger(file)) problems.add('$path: invalid clearance metadata');
    } else if (const {
      'tool/torahcloud_editions.json',
      'tool/otzar_gap_editions.json',
      'tool/otzar_licensed_editions.json',
      'tool/otzar_next_editions.json',
      'tool/otzar_radak_editions.json',
    }.contains(path)) {
      if (!_judaicaRegistry(file)) problems.add('$path: invalid Judaica edition metadata');
    } else if (path == 'tool/hallberg_scta_reader.json') {
      // The 1,458 edition records contain catalogue and provenance metadata.
      // Review any replacement separately from the external TEI texts.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '8da2d25d57e321b8962c9f3cb63fc9a5ba4c3db0d3fd3edbbd264cde2fe8a70a') {
        problems.add('$path: review changed Hallberg and SCTA catalogue metadata');
      } else if (!_hallbergSctaReaderIndex(file)) {
        problems.add('$path: invalid Hallberg/SCTA reader metadata');
      }
    } else if (const {
      'tool/hallberg_reader_coverage.jsonl',
      'tool/hallberg_reader_coverage_staged.jsonl',
    }.contains(path)) {
      if (!_hallbergCoverageLedger(file)) {
        problems.add('$path: invalid Hallberg coverage metadata');
      }
    } else if (path == 'tool/otzar_upstream_rights_audit.json') {
      if (!validOtzarAudit(jsonDecode(file.readAsStringSync()))) {
        problems.add('$path: invalid rights audit metadata');
      }
    } else if (path == 'tool/vetera_library_inventory.json') {
      if (!validVeteraInventory(jsonDecode(file.readAsStringSync()))) {
        problems.add('$path: invalid Vetera edition metadata');
      }
    } else if (path == 'docs/benchmarks/excerpt-comparability-development.json') {
      // Frozen development scores and audit metadata only. Both qualification
      // reports reference these exact bytes in test_excerpt_comparability_receipts.py.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '86fd6480447898509b2bbb7cd68b3b826bd991935cb3e6dc84f8adc27d79fec0') {
        problems.add('$path: review changed excerpt benchmark metadata');
      }
    } else if (path == 'docs/benchmarks/window-expansion-development.json') {
      // Pin the reviewed compact file. test_semantic_window_expansion.py
      // also checks the historical digest after restoring the original indentation.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          'bd36f00a192e46f99df0e95c22ebcb3aa498fd385448b03d301c70f3ce186316') {
        problems.add('$path: review changed window expansion benchmark metadata');
      }
    } else if (path == 'tool/scholarly_etext_ren-first_receipt.json') {
      // Exact CC BY 4.0 ReN metadata and publication receipt (80 editions).
      // The raw text payloads remain on the dataset; require review if this
      // receipt changes, just as for other large frozen metadata registers.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '81f9307863aa4003357084ccfa46eb29e5834bf7214de9bf3841a10eadaf0b59') {
        problems.add('$path: review changed ReN edition metadata');
      }
    } else if (path == 'tool/camena_works.json') {
      // Reviewed acquisition metadata. The text payloads remain on the dataset.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '8d6a688b2d9419b7c8add4eadef1662b8d71295592f6a12cadba8dd35e5d9c07') {
        problems.add('$path: review changed source register');
      }
    } else if (path == 'tool/early_modern_works.json') {
      // Reviewed acquisition metadata. The text payloads remain on the dataset.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '72e78e64e4822ac55343f3e107a67ca2848d6b390ccd89103ac9012556ed5a88') {
        problems.add('$path: review changed source register');
      }
    } else if (path == 'tool/mirror_german_thought.py') {
      // Reviewed acquisition metadata. The text payloads remain on the dataset.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '4112ed2221ec6a7902a2ac72a2ce91f0b733bcfcf167efa696abcd2b8e448ad9') {
        problems.add('$path: review changed source register');
      }
    } else if (path == 'packages/folio_tools/lib/src/commands/arabic_paradigms.g.dart') {
      // Only the generated Camel Morph MSA v1.0 selection credited in NOTICE.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          'c78ee6474518bc2a73056aaab860344c17f2bcccdb028f80136528ea1cea2e98') {
        problems.add('$path: review changed Arabic paradigms and attribution');
      }
    } else if (path == 'packages/folio_core/lib/src/latin_verbs.g.dart') {
      // Only the reviewed WORDS tables described in NOTICE and docs/LATIN_WORDS.md.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '0fc0ffdaf0f5a2f3a7cf0ad473d49575be0e0413a0ab7d0529858edab3c8295b') {
        problems.add('$path: review regenerated Latin data and its licence');
      }
    } else if (path == 'packages/folio_core/lib/src/ocr_scores.g.dart') {
      // Numeric text-only triage scores computed from the mirrored corpus; no source text.
      if (sha256.convert(file.readAsBytesSync()).toString() !=
          '2e4d1961db1e5872079702a58f8a213842433620450a19588daa2e0671fe79a3') {
        problems.add('$path: review regenerated OCR quality score table');
      }
    } else if (file.existsSync() && file.lengthSync() > 512 * 1024 && !path.startsWith(_fonts)) {
      problems.add('$path: over 512 KB, so probably data');
    }
  }

  stdout.writeln('Packages: ${seen.entries.map((e) => '${e.value} ${e.key}').join(', ')}');
  problems.forEach(stderr.writeln);
  if (problems.isNotEmpty) exit(1);
}

/// The licence of the package in [root]. Packages of the Flutter SDK share the
/// one at its top.
String? _licence(Uri root) {
  final folders = [?_flutter(root), root];
  for (final folder in folders) {
    for (final name in const ['LICENSE', 'LICENSE.md', 'LICENSE.txt', 'COPYING']) {
      final file = File.fromUri(folder.resolve(name));
      if (!file.existsSync()) continue;
      final text = file.readAsStringSync().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      if (RegExp('gnu (affero |lesser )?general public').hasMatch(text)) return null;
      return _allowed.entries
          .where((e) => e.value.every((w) => text.contains(w.toLowerCase())))
          .firstOrNull
          ?.key;
    }
  }
  return null;
}

/// The top of the Flutter SDK that [root] is in, whatever its folder is called.
Uri? _flutter(Uri root) {
  for (var at = root; at.path != '/' && at.pathSegments.length > 1; at = at.resolve('../')) {
    if (File.fromUri(at.resolve('bin/flutter')).existsSync()) return at;
  }
  return null;
}
