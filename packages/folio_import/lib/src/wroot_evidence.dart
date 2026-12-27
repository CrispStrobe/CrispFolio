import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

const wrootEvidenceId = 'wroot-source-index';
const wrootEvidenceRevision = 'dc2ae49383a88bda77b5db70f6cead340bc9e7cd';
const wrootEvidenceBytes = 43753447;
const wrootEvidenceSha256 = 'a2732e19955ceddf623d85db3f30b71f1301fb814cc2c0f04278b0bc1dfb7993';
final wrootEvidenceArchive = Uri.https(
  'huggingface.co',
  '/datasets/cstr/crispfolio-sources/resolve/$wrootEvidenceRevision/'
      'authors/bonaventure/works/wroot-opera-omnia/wroot-87d489b1cc3e/source-archive.zip',
);

/// Reuses the already published, independently verified source archive.
/// No second HF payload and no claim that the source's citation resolutions
/// have been independently adjudicated.
ImportResult importVerifiedWrootEvidence(Uint8List bytes, PackInfo info) {
  if (bytes.length != wrootEvidenceBytes ||
      sha256.convert(bytes).toString() != wrootEvidenceSha256) {
    throw const FormatException('Wroot source archive does not match the verified receipt');
  }
  info.revision = wrootEvidenceRevision;
  final archive = ZipDecoder().decodeBytes(bytes);
  String read(String name) {
    final files = archive.files.where((f) => f.isFile && f.name == name);
    if (files.length != 1) throw FormatException('Missing or duplicate Wroot index: $name');
    return utf8.decode(files.single.content);
  }

  final result = importWrootEvidence(
    works: read('index/works.tsv'),
    citations: read('index/citations.tsv'),
    authorities: read('index/authorities.tsv'),
    chunkIds: [
      for (final f in archive.files)
        if (f.isFile && RegExp(r'^vol\d+/bon-[A-Za-z0-9-]+\.md$').hasMatch(f.name))
          // This one filename differs from the admitted source chunk ID.
          f.name == 'vol1/bon-sent-I-d41-divisio.md'
              ? 'bon-sent-I-d41-p1-divisio'
              : f.name.split('/').last.replaceFirst('.md', ''),
    ],
    info: info,
    expectedCounts: (3048, 69490, 22863),
  );
  return result;
}

/// Turns the source ledger into a searchable auxiliary pack. All raw fields
/// (including unresolved/ambiguous rows and translator/editorial anchors) stay
/// on each annotation. A candidate self-link requires an exact admitted chunk;
/// it is not proof of quotation or textual dependence.
ImportResult importWrootEvidence({
  required String works,
  required String citations,
  required String authorities,
  required Iterable<String> chunkIds,
  required PackInfo info,
  (int, int, int)? expectedCounts,
}) {
  if (info.licence.id != 'CC-BY-NC-4.0') {
    throw const FormatException('Wroot source indices are noncommercial only');
  }
  final prefixes = [
    for (final row in _tsv(works, const ['id_prefix', 'slug', 'tome', 'title'])) row['id_prefix']!,
  ]..sort((a, b) => b.length.compareTo(a.length));
  if (prefixes.toSet().length != prefixes.length) {
    throw const FormatException('Duplicate Wroot work prefix');
  }
  final ids = <String, String>{};
  final rows = <String, List<Map<String, String>>>{};
  final pattern = RegExp(r'^bon-[A-Za-z0-9-]+$');
  for (final id in chunkIds) {
    final prefix = prefixes.where((p) => id == p || id.startsWith('$p-')).firstOrNull;
    if (!pattern.hasMatch(id) || prefix == null || ids.containsKey(id)) {
      throw FormatException('Unknown or duplicate Wroot chunk: $id');
    }
    ids[id] = 'wroot-bonaventure.${prefix.toLowerCase()}';
    rows[id] = [];
  }
  var citationCount = 0, authorityCount = 0;
  for (final (source, required, table) in [
    (
      citations,
      const [
        'chunk_id',
        'volume',
        'section',
        'anchor_label',
        'class',
        'raw_text',
        'normalized_target',
        'confidence',
        'resolution',
      ],
      'citation',
    ),
    (
      authorities,
      const ['chunk_id', 'volume', 'note', 'author', 'work', 'locus', 'locus_key', 'raw'],
      'authority',
    ),
  ]) {
    for (final row in _tsv(source, required)) {
      final chunk = row['chunk_id']!;
      final sourceWork = ids[chunk];
      if (sourceWork == null) throw FormatException('Index row for unadmitted chunk: $chunk');
      final candidate = row['class'] == 'crossref' && row['resolution'] == 'chunk'
          ? row['normalized_target']
          : null;
      final targetWork = ids[candidate];
      rows[chunk]!.add({
        for (final entry in row.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value,
        'table': table,
        'sourceWork': sourceWork,
        'targetWork': ?targetWork,
      });
      if (table == 'citation') {
        citationCount++;
      } else {
        authorityCount++;
      }
    }
  }
  if (expectedCounts != null && (ids.length, citationCount, authorityCount) != expectedCounts) {
    throw const FormatException('Wroot archive index coverage differs from verified receipt');
  }
  final result = ImportResult(PackBuilder(info));
  for (final MapEntry(key: chunk, value: entries) in rows.entries) {
    final text = StringBuffer(), offsets = <int>[];
    // Even chunks without index rows can be the destination of a reference.
    text.writeln(chunk);
    for (final row in entries) {
      offsets.add(text.length);
      text.writeln(
        [
          if (row['table'] == 'authority') ...[
            'authority',
            ?row['author'],
            ?row['work'],
            ?row['locus'],
            ?row['raw'],
          ] else ...[
            ?row['class'],
            ?row['raw_text'],
            ?row['normalized_target'],
            ?row['resolution'],
          ],
        ].join(' · '),
      );
    }
    final first = result.pack.tokenCount;
    final tokens = addPassage(result.pack, chunk, text.toString(), marks: offsets);
    result.pack.annotations.add(
      Annotation('wroot-index-source', first, first, {
        'chunk_id': chunk,
        'sourceWork': ids[chunk]!,
        'at': 'start',
      }),
    );
    for (final (i, start) in tokens.indexed) {
      result.pack.annotations.add(Annotation('wroot-evidence', start, start, entries[i]));
    }
  }
  return result;
}

/// TSV with ordinary CSV quoting (double quotes and escaped double quotes).
/// Fail closed on ragged records or unterminated quotes. Newlines in quoted
/// cells are preserved; an empty final field is not lost.
Iterable<Map<String, String>> _tsv(String source, List<String> required) sync* {
  final records = _records(source).iterator;
  if (!records.moveNext()) throw const FormatException('Empty Wroot index');
  final header = records.current;
  if (header.toSet().length != header.length || !required.every(header.contains)) {
    throw const FormatException('Invalid Wroot index header');
  }
  while (records.moveNext()) {
    final row = records.current;
    if (row.length != header.length) throw const FormatException('Ragged Wroot index record');
    yield {for (var i = 0; i < header.length; i++) header[i]: row[i]};
  }
}

Iterable<List<String>> _records(String source) sync* {
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false, closed = false, started = false;
  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < source.length && source[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
          closed = true;
        }
      } else {
        cell.write(c);
      }
    } else if (c == '\t' || c == '\n' || c == '\r') {
      row.add(cell.toString());
      cell.clear();
      started = closed = false;
      if (c != '\t') {
        if (c == '\r' && i + 1 < source.length && source[i + 1] == '\n') i++;
        yield row;
        row = [];
      }
    } else {
      if (closed) throw const FormatException('Unexpected characters after quoted TSV field');
      if (!started && c == '"') {
        quoted = true;
        started = true;
      } else {
        cell.write(c);
        started = true;
      }
    }
  }
  if (quoted) throw const FormatException('Unterminated quoted TSV field');
  if (row.isNotEmpty || started) yield [...row, cell.toString()];
}
