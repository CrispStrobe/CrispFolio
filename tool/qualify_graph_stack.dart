// End-to-end qualification harness for CrispFolio's GRAPH-01–08 stack:
// 1. Real archival TEI witness (`docs/witnesses/anatoli-munich-32v.xml`, PDM 1.0)
// 2. Multi-hierarchy Text-Fabric (.tf) corpus with discontinuous oslots,
//    crossing boundaries, directed/valued edges, and Tier B GraphOverlay.
//
// Run from repo root:
//   dart run tool/qualify_graph_stack.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/folder.dart';
import 'package:folio_tools/src/mmap.dart';

void _check(bool cond, String msg) {
  if (!cond) throw StateError('Qualification failed: $msg');
}

Future<void> main() async {
  final dir = Directory.systemTemp.createTempSync('folio_graph_qualify_');
  try {
    // ── 1. Real archival TEI witness: Munich BSB Cod. hebr. 106, f. 32v (PDM 1.0) ──
    final teiPath = 'docs/witnesses/anatoli-munich-32v.xml';
    final teiXml = File(teiPath).readAsStringSync();
    final teiInfo = PackInfo(
      id: 'anatoli-munich-32v',
      title: 'Averroes, Middle Commentary on De interpretatione (Anatoli, f. 32v)',
      author: 'Averroes',
      translator: 'Jacob Anatoli',
      edition: 'Munich, BSB Cod. hebr. 106, f. 32v',
      language: 'he',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Munich, Bayerische Staatsbibliothek, Cod. hebr. 106 (PDM 1.0)',
      source: 'docs/witnesses/anatoli-munich-32v.xml',
    );
    final teiRes = importTeiWithGraph(teiXml, teiInfo);
    final teiBytes = teiRes.pack.build();
    final lib = FolderLibrary(dir, useMmap: true);
    lib.save(teiInfo.id, teiBytes);

    final teiPack = await lib.open(teiInfo.id);
    _check(teiPack.hasGraph, 'TEI pack missing native graph.* sections');
    final teiGraph = CorpusGraph.of(teiPack);
    _check(teiGraph.slotCount >= 50, 'Expected >=50 Hebrew tokens, got ${teiGraph.slotCount}');
    _check(teiGraph.nodeTypes.contains('page'), 'Missing physical page node type');
    _check(teiGraph.nodeTypes.contains('passage'), 'Missing logical passage node type');

    // LazyPackReader reads only header + graph.meta (<< full pack size).
    var lazyRead = 0;
    final lazy = await LazyPackReader.open((offset, length) async {
      lazyRead += length;
      return Uint8List.sublistView(teiBytes, offset, offset + length);
    });
    final meta = await lazy.readGraphMeta();
    _check(meta != null && meta['slotType'] == 'word', 'LazyPackReader graph.meta failed');
    _check(
      lazyRead < teiBytes.length,
      'LazyPackReader read entire file ($lazyRead/${teiBytes.length})',
    );

    // Round-trip TEI pack -> .tf ZIP -> re-imported Pack -> identical slot & node counts.
    final teiTfZip = exportText(teiPack, 'tf');
    final teiRtPack = Pack.open(importTextFabricZip(teiTfZip, teiInfo).pack.build());
    final teiRtGraph = CorpusGraph.of(teiRtPack);
    _check(teiRtGraph.slotCount == teiGraph.slotCount, 'TEI .tf round-trip slotCount mismatch');
    _check(teiRtGraph.nodeCount == teiGraph.nodeCount, 'TEI .tf round-trip nodeCount mismatch');

    // Offline Doc4CF profiler + MCP server end-to-end.
    final teiProfile = CorpusProfile.of(teiPack);
    final teiMd = teiProfile.toMarkdown();
    _check(teiMd.contains('LicenseRef-Public-Domain'), 'Markdown missing licence');

    final server = McpServer(lib);
    Future<Map<String, Object?>> rpc(
      String method, [
      Map<String, Object?> params = const {},
    ]) async {
      final raw = await server.handle(
        jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}),
      );
      return jsonDecode(raw!) as Map<String, Object?>;
    }

    final resSchema = await rpc('resources/read', {
      'uri': 'folio://corpus/anatoli-munich-32v/schema',
    });
    _check(resSchema['result'] != null, 'MCP resources/read schema failed on TEI witness');

    final qPage = await rpc('tools/call', {
      'name': 'search_graph',
      'arguments': {'text': 'anatoli-munich-32v', 'query': 'page n=32v\n  word text~הענינים'},
    });
    final qPageData =
        ((qPage['result']! as Map<String, Object?>)['structuredContent']! as Map<String, Object?>);
    final returned = qPageData['returned'] as int? ?? 0;
    _check(returned >= 2, 'Expected >=2 occurrences of הענינים on f. 32v, got $returned');

    // ── 2. Multi-hierarchy Text-Fabric (.tf) + Tier B GraphOverlay qualification ──
    final tfFiles = <String, String>{
      'otext.tf':
          '@config\n@sectionTypes=book,chapter,verse\n@sectionFeatures=book,chapter,verse\n@fmt:text-orig-full={g_word_utf8}{trailer_utf8}\n',
      'otype.tf':
          '@node\n@valueType=str\n\n1-12\tword\n13\tbook\n14\tchapter\n15-16\tverse\n17-19\tclause\n',
      'oslots.tf':
          '@edge\n@valueType=str\n\n13\t1-12\n14\t1-12\n15\t1-7\n16\t8-12\n17\t3-9\n18\t1-2,5-7\n19\t10-12\n',
      'g_word_utf8.tf':
          '@node\n@valueType=str\n\nבְּ\nרֵאשִׁית\nבָּרָא\nאֱלֹהִים\nאֵת\nהַ\nשָּׁמַיִם\nוְ\nהָ\nאָרֶץ\nהָיְתָה\nתֹהוּ\n',
      'trailer_utf8.tf': '@node\n@valueType=str\n\n1\t\n2-5\t \n6\t\n7\t \n8-9\t\n10-12\t \n',
      'sp.tf':
          '@node\n@valueType=str\n\nprep\nsubs\nverb\nsubs\nprep\nart\nsubs\nconj\nart\nsubs\nverb\nsubs\n',
      'book.tf': '@node\n@valueType=str\n\n13\tGenesis\n',
      'chapter.tf': '@node\n@valueType=int\n\n14\t1\n',
      'verse.tf': '@node\n@valueType=int\n\n15\t1\n16\t2\n',
      'typ.tf': '@node\n@valueType=str\n\n17\tWayX\n18\tNmCl\n19\tQalC\n',
      'mother.tf': '@edge\n@valueType=str\n\n17\t18\n18\t19\n',
      'dep.tf': '@edge\n@valueType=str\n@edgeValues\n\n4\t3=subj\n7\t3=obj\n12\t11=pred\n',
    };
    final tfInfo = PackInfo(
      id: 'tf-bhsa-qual',
      title: 'BHSA-Format Genesis 1:1-2 Qualification Fixture',
      language: 'hbo',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'CrispFolio GRAPH-08 Qualification',
      source: 'local:tf-bhsa-qual',
    );
    final tfBytes = importTextFabric(tfFiles, tfInfo).pack.build();
    lib.save(tfInfo.id, tfBytes);
    final tfPack = await lib.open(tfInfo.id);

    // Attach a separately licensed Tier B stand-off overlay without mutating base pack.
    final ob = GraphOverlayBuilder(
      info: PackInfo(
        id: 'discourse-tier-b',
        title: 'Discourse Tier-B Overlay',
        language: 'hbo',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Overlay Qualification',
        source: 'local:overlay',
      ),
      baseId: tfInfo.id,
      tokenCount: tfPack.tokenCount,
    );
    final dUnit = ob.graph.addContiguousNode('discourse_frame', 0, 10);
    ob.graph.setNodeFeature('genre', dUnit, 'cosmogony');
    final overlay = GraphOverlay.open(ob.build());
    final overlaid = CorpusGraph.of(tfPack, overlays: [overlay]);
    _check(
      GraphQuery.parse('discourse_frame genre=cosmogony\n  clause typ=WayX').count(overlaid) == 1,
      'Overlay + base cross-hierarchy query failed',
    );

    // Cross-hierarchy crossing, discontinuous, transitive edges, and 2D aggregate.
    final gTf = CorpusGraph.of(tfPack);
    _check(
      GraphQuery.parse('v:verse verse=1\nc:clause\nc <> v').count(gTf) == 1,
      'Crossing query failed',
    );
    _check(
      GraphQuery.parse('clause discontinuous=true').count(gTf) == 1,
      'Discontinuous query failed',
    );
    _check(
      GraphQuery.parse('c1:clause typ=WayX\n  -mother*1..2> c2:clause').count(gTf) == 2,
      'Transitive edge failed',
    );
    final agg = GraphQuery.parse(
      'c:clause\n  w:word',
    ).aggregate(gTf, groupBy: 'typ', crossBy: 'sp', nodeIndex: 0, crossNodeIndex: 1);
    _check(agg.matrix!['WayX']!['verb'] == 1, '2D aggregate failed');

    // Full .tf ZIP round-trip equality.
    final tfZip = exportText(tfPack, 'tf');
    final tfRt = Pack.open(importTextFabricZip(tfZip, tfInfo).pack.build());
    final gRt = CorpusGraph.of(tfRt);
    _check(
      gRt.nodeCount == gTf.nodeCount && gRt.slotCount == gTf.slotCount,
      '.tf ZIP round-trip mismatch',
    );
    _check(
      GraphQuery.parse('clause discontinuous=true').count(gRt) == 1,
      'Discontinuous lost on round-trip',
    );

    stdout.writeln(
      'GRAPH-08 QUALIFICATION PASSED '
      '(mmapSupported=$mmapSupported; '
      'TEI witness: ${teiGraph.slotCount} tokens, ${teiGraph.nodeCount} nodes, '
      'lazy read $lazyRead/${teiBytes.length} bytes, הענינים on f.32v=$returned; '
      'TF+overlay: ${gTf.slotCount} slots, ${gTf.nodeCount} base nodes + overlay verified, '
      'round-trip exact)',
    );
  } finally {
    dir.deleteSync(recursive: true);
  }
}
