/// Verify exact source bytes, actual catalogue import and half-open reader cuts.
/// Usage: dart run tool/verify_cited_reader_ranges.dart SOURCE_DIR MANIFEST RECEIPT DATA
/// All TEI and generated packs stay local. The output contains only references,
/// checksums and coordinates, never the text or a machine word alignment.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Map<String, dynamic> obj(dynamic x) => (x as Map).cast<String, dynamic>();
List<Map<String, dynamic>> rows(dynamic x) => (x as List).map(obj).toList();
String hash(List<int> bytes) => sha256.convert(bytes).toString();

class Witness {
  Witness(this.pack, this.digest, this.sourceDigest, this.markers);
  final Pack pack;
  final String digest, sourceDigest;
  final List<TeiBoundary?> markers;
}

/// The selected marker must be an actual element of the pin-verified TEI.
/// Independent verification uses the exact catalogue builder, with its normal
/// source URL and download revision; the observer must not change ANY byte.
Future<Witness> verifyWitness(
  Directory directory,
  Work work,
  Collection collection,
  Map<String, dynamic> metadata,
  List<Map<String, dynamic>> markers,
  String revision,
) async {
  final id = metadata['id'] as String;
  final sourceDigest = metadata['sha256'] as String;
  final path = metadata['path'] as String;
  if (work.id != id ||
      work.language != metadata['language'] ||
      work.place != '$path|$sourceDigest|$revision') {
    throw FormatException('Catalogue pin differs for $id');
  }
  final bytes = File('${directory.path}/$id.xml').readAsBytesSync();
  if (bytes.length != metadata['bytes'] || hash(bytes) != sourceDigest) {
    throw FormatException('Unverified source $id');
  }
  final uri = Uri.parse(
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
  );
  final entry = collection.entry(work);
  var requests = 0;
  final normal = await entry.build((address, {range}) async {
    if (address != uri || range != null || ++requests != 1) {
      throw FormatException('Unexpected catalogue request for $id');
    }
    return bytes;
  });
  if (requests != 1) throw FormatException('Missing source request for $id');
  // Match folio_tools/download.dart's source digest revision, not the HF
  // revision alone. The catalogue metadata supplies all pack credits.
  final packRevision = 'sha256:${hash(utf8.encode('$uri $sourceDigest'))}';
  normal.pack.info.revision = packRevision;
  final normalBytes = normal.pack.build();
  final audit = TeiBoundaryAudit();
  final observed = importTei(
    utf8.decode(bytes),
    entry.info()..revision = packRevision,
    paragraphs: true,
    boundaryAudit: audit,
    prepare: (text) {
      for (final (i, marker) in markers.indexed) {
        var element = text;
        for (final n in (marker['path'] as List).cast<int>()) {
          if (n < 0 || n >= element.childElements.length) {
            throw FormatException('Marker path out of bounds in $id');
          }
          element = element.childElements.elementAt(n);
        }
        if (element.localName != marker['tag'] ||
            element.getAttribute('n') != marker['n'] ||
            element.getAttribute('unit') != marker['unit'] ||
            element.getAttribute('edRef') != marker['edRef']) {
          throw FormatException('Marker identity mismatch in $id');
        }
        audit.track(element, '$i');
      }
    },
  );
  final observedBytes = observed.pack.build();
  final digest = hash(normalBytes);
  if (normalBytes.length != observedBytes.length || digest != hash(observedBytes)) {
    throw StateError('Coordinate observer changed the pack $id');
  }
  final pack = Pack.open(normalBytes);
  final positions = audit.places;
  final result = <TeiBoundary?>[for (var i = 0; i < markers.length; i++) positions['$i']];
  TeiBoundary? before;
  for (final m in result) {
    if (m == null) continue;
    if (m.token < 0 ||
        m.token > pack.tokenCount ||
        m.within < 0 ||
        (m.token == pack.tokenCount && m.within != 0) ||
        (m.token < pack.tokenCount && m.within >= pack.layer('text')!.value(m.token).length) ||
        (before != null &&
            (m.token < before.token || m.token == before.token && m.within < before.within))) {
      throw StateError('Invalid observed marker order/coordinates $id');
    }
    before = m;
  }
  return Witness(pack, digest, sourceDigest, result);
}

/// A reader excerpt includes only *whole* tokens inside the editorial range.
/// An intra-token start excludes that word, as does an intra-token end.
(int, int)? interior(TeiBoundary? a, TeiBoundary? b) {
  if (a == null || b == null) return null;
  final start = a.token + (a.within == 0 ? 0 : 1), end = b.token;
  return start < end ? (start, end) : null;
}

String dartString(String value) =>
    "'${value.replaceAll('\\', '\\\\').replaceAll("'", "\\'").replaceAll(r'$', r'\$')}'";

Future<void> main(List<String> args) async {
  if (args.length != 4) throw ArgumentError('SOURCE_DIR MANIFEST RECEIPT DATA');
  final directory = Directory(args[0]);
  final manifestBytes = File(args[1]).readAsBytesSync();
  final manifest = obj(jsonDecode(utf8.decode(manifestBytes)));
  final revision = manifest['revision'] as String;
  if (manifest['schema'] != 'alcorpus-cited-reader-input-v1' ||
      manifest['licence'] != 'CC-BY-SA-4.0' ||
      manifest['tier'] != 'B') {
    throw const FormatException('Unexpected coordinate input');
  }
  final collection = collections.singleWhere((c) => c.id == 'alcorpus');
  final works = {for (final w in await worksOf(collection)) w.id: w};
  final metadata = obj(manifest['witnesses']);
  final witnesses = <String, (Witness, String)>{};
  final packed = <String, dynamic>{};
  final pairRows = <Map<String, dynamic>>[];
  final data = StringBuffer(
    '// Generated by tool/verify_cited_reader_ranges.dart. Do not edit.\n'
    '// Derived coordinates: Arabic and Latin Corpus v0.4.0, University of Würzburg, CC BY-SA 4.0 (Tier B).\n',
  );
  final maps = StringBuffer(
    'const citedRangePairs = <(String, String), List<(int, int, int, int, String, String)>>{\n',
  );
  Future<Witness> load(String id, List<Map<String, dynamic>> markers) async {
    final markerKey = hash(utf8.encode(jsonEncode(markers)));
    if (witnesses[id] case final old?) {
      if (old.$2 != markerKey) throw StateError('Different marker stream for $id');
      return old.$1;
    }
    final w = await verifyWitness(
      directory,
      works[id]!,
      collection,
      obj(metadata[id]),
      markers,
      revision,
    );
    witnesses[id] = (w, markerKey);
    packed[id] = {
      'sha256': w.digest,
      'sourceSha256': w.sourceDigest,
      'revision': w.pack.info.revision,
      'tokens': w.pack.tokenCount,
      'passages': w.pack.passageCount,
      'bytes': w.pack.byteLength,
      'observedMarkers': w.markers.whereType<TeiBoundary>().length,
      'unresolvedMarkers': w.markers.where((m) => m == null).length,
      'intraTokenMarkers': w.markers.where((m) => m != null && m.within != 0).length,
    };
    return w;
  }

  var total = 0, withheld = 0, rounded = 0;
  for (final p in rows(manifest['pairs'])) {
    final source = p['source'] as String, target = p['target'] as String;
    final a = await load(source, rows(p['sourceMarkers']));
    final b = await load(target, rows(p['targetMarkers']));
    final links = <List<Object>>[], reasons = <String, int>{};
    var oldA = 0, oldB = 0, cutWords = 0;
    maps.writeln('  (${dartString(source)}, ${dartString(target)}): [');
    for (final row in rows(p['ranges'])) {
      final x = a.markers[(row['citingStartOrdinal'] as int) - 1],
          y = a.markers[(row['citingEndExclusiveOrdinal'] as int) - 1];
      final u = b.markers[(row['targetStartOrdinal'] as int) - 1],
          v = b.markers[(row['targetEndExclusiveOrdinal'] as int) - 1];
      final l = interior(x, y), r = interior(u, v);
      if (l == null || r == null) {
        final reason = [x, y, u, v].contains(null) ? 'unobserved-marker' : 'no-whole-tokens';
        reasons.update(reason, (n) => n + 1, ifAbsent: () => 1);
        withheld++;
        continue;
      }
      if (l.$1 < oldA || r.$1 < oldB || l.$2 > a.pack.tokenCount || r.$2 > b.pack.tokenCount) {
        throw StateError('Overlapping or out-of-bounds reader range');
      }
      oldA = l.$2;
      oldB = r.$2;
      final labels = (row['labels'] as List).cast<String>();
      if ([x!, y!, u!, v!].any((m) => m.within != 0)) {
        cutWords++;
        rounded++;
      }
      links.add([
        l.$1,
        l.$2,
        r.$1,
        r.$2,
        labels[0],
        labels[1],
        a.pack.refs[a.pack.passageOf(l.$1)],
        a.pack.refs[a.pack.passageOf(l.$2 - 1)],
        b.pack.refs[b.pack.passageOf(r.$1)],
        b.pack.refs[b.pack.passageOf(r.$2 - 1)],
        x.within,
        y.within,
        u.within,
        v.within,
      ]);
      maps.writeln(
        '    (${l.$1}, ${l.$2}, ${r.$1}, ${r.$2}, ${dartString(labels[0])}, ${dartString(labels[1])}),',
      );
    }
    maps.writeln('  ],');
    total += links.length;
    pairRows.add({
      'source': source,
      'target': target,
      'edRef': p['edRef'],
      'sourceUnit': p['sourceUnit'],
      'targetKind': p['targetKind'],
      'inputRanges': (p['ranges'] as List).length,
      'readerRanges': links.length,
      'withheldReasons': reasons,
      'inwardRoundedRanges': cutWords,
      'ranges': links,
    });
    stderr.writeln('$source → $target: ${links.length} reader ranges, $reasons');
  }
  maps.writeln('};');
  data.writeln('const citedRangePacks = <String, (String, String, int, int)>{');
  for (final id in packed.keys.toList()..sort()) {
    final p = obj(packed[id]);
    data.writeln(
      '  ${dartString(id)}: (${dartString(p['sha256'] as String)}, ${dartString(p['revision'] as String)}, ${p['tokens']}, ${p['passages']}),',
    );
  }
  data.writeln('};');
  data.write(maps);
  final receipt = {
    'schema': 'alcorpus-cited-reader-ranges-v1',
    'revision': revision,
    'licence': 'CC-BY-SA-4.0',
    'tier': 'B',
    'manifestSha256': hash(manifestBytes),
    'packVerification':
        'Byte-identical actual catalogue builder and audit importer, including metadata and source revision.',
    'rowFields': [
      'sourceStart',
      'sourceEndExclusive',
      'targetStart',
      'targetEndExclusive',
      'startCitedLabel',
      'endCitedLabel',
      'sourceFirstRef',
      'sourceLastRef',
      'targetFirstRef',
      'targetLastRef',
      'sourceStartWithin',
      'sourceEndWithin',
      'targetStartWithin',
      'targetEndWithin',
    ],
    'packCount': packed.length,
    'readerRanges': total,
    'withheldAtImport': withheld,
    'inwardRoundedRanges': rounded,
    'packs': packed,
    'pairs': pairRows,
  };
  File(args[2]).writeAsStringSync('${jsonEncode(receipt)}\n');
  File(args[3]).writeAsStringSync('$data');
}
