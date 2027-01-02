import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _buildBhsaPack({String id = 'bhsa-demo', String source = 'https://example.org/bhsa'}) {
  final pb = PackBuilder(
    PackInfo(
      id: id,
      title: 'Genesis BHSA Sample',
      language: 'hbo',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test Corpus',
      source: source,
    ),
  );
  pb.passage('GEN.1.1');
  final w = ['בְּ', 'רֵאשִׁית', 'בָּרָא', 'אֱלֹהִים', 'אֵת', 'הַ', 'שָּׁמַיִם'];
  final lem = ['ב', 'ראשית', 'ברא', 'אלהים', 'את', 'ה', 'שמים'];
  final sp = ['prep', 'subs', 'verb', 'subs', 'prep', 'art', 'subs'];
  for (var i = 0; i < w.length; i++) {
    pb.token(w[i], after: i == 0 || i == 5 ? '' : ' ', layers: {'lemma': lem[i], 'sp': sp[i]});
  }
  pb.passage('GEN.1.2');
  pb.token('וְ', after: '', layers: {'lemma': 'ו', 'sp': 'conj'});
  pb.token('הָ', after: '', layers: {'lemma': 'ה', 'sp': 'art'});
  pb.token('אָרֶץ', after: ' ', layers: {'lemma': 'ארץ', 'sp': 'subs'});

  final gb = CorpusGraphBuilder(slotCount: pb.tokenCount, slotType: 'word');
  final v1 = gb.addContiguousNode('verse', 0, 7);
  final v2 = gb.addContiguousNode('verse', 7, 10);
  gb.setIntNodeFeature('verse_no', v1, 1);
  gb.setIntNodeFeature('verse_no', v2, 2);

  final c1 = gb.addContiguousNode('clause', 2, 9);
  gb.setNodeFeature('typ', c1, 'WayX', description: 'ETCBC clause type');
  final c2 = gb.addNode('clause', [0, 1, 4, 5, 6]);
  gb.setNodeFeature('typ', c2, 'NmCl');
  gb.addEdge('mother', c1, c2, description: 'Clause mother');
  gb.addEdge('dep', 3, 2, value: 'subj');
  gb.writeTo(pb);
  return Pack.open(pb.build());
}

Future<Json> _rpc(McpServer server, String method, [Json params = const {}]) async {
  final line = await server.handle(
    jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}),
  );
  return jsonDecode(line!) as Json;
}

void main() {
  test('TSV retains layer provenance, node positions and empty trailing columns', () {
    final tsv = formatGraphMatchesTsv({
      'source': {'id': 'test', 'licence': 'CC0-1.0', 'attribution': 'Editor'},
      'overlays': [
        {'id': 'notes', 'licence': 'CC-BY-4.0', 'attribution': 'Annotator'},
      ],
      'features': ['sp', 'missing'],
      'matches': [
        {
          'ref': 'A',
          'nodes': [
            {'id': 0, 'type': 'word', 'text': 'word'},
            {
              'id': 1,
              'type': 'word',
              'text': 'verb',
              'features': {'sp': 'verb'},
            },
          ],
        },
      ],
    });
    expect(tsv, contains('# layer=notes\tlicence=CC-BY-4.0\tattribution=Annotator'));
    expect(tsv.split('\n').last.split('\t'), [
      'test',
      'A',
      '0,1',
      'word,word',
      'word | verb',
      ' | verb',
      ' | ',
    ]);
  });

  test('CLI names for graph and TEI aggregation are unique', () {
    expect(
      commands.singleWhere((command) => command.name == 'aggregate').tool,
      'aggregate_tei_structure',
    );
    expect(
      commands.singleWhere((command) => command.name == 'graph-aggregate').tool,
      'aggregate_graph',
    );
  });
  group('MCP Graph Server, Offline Profiler & Doc4CF (GRAPH-05, 06, 07)', () {
    late Pack pack;
    late McpServer server;

    setUpAll(() {
      pack = _buildBhsaPack();
      server = McpServer(MemoryLibrary([pack]));
    });

    test('MCP initialize announces tools, resources, and prompts', () async {
      final res = await _rpc(server, 'initialize', {'protocolVersion': '2025-11-25'});
      final caps = (res['result']! as Json)['capabilities']! as Json;
      expect(caps.keys, containsAll(['tools', 'resources', 'prompts']));

      final rList = await _rpc(server, 'resources/list');
      final uris = [
        for (final r in ((rList['result']! as Json)['resources']! as List).cast<Json>()) r['uri'],
      ];
      expect(
        uris,
        containsAll(['folio://corpus/bhsa-demo/schema', 'folio://corpus/bhsa-demo/docs']),
      );

      final rSchema = await _rpc(server, 'resources/read', {
        'uri': 'folio://corpus/bhsa-demo/schema',
      });
      final schemaText =
          (((rSchema['result']! as Json)['contents']! as List).first as Json)['text']! as String;
      final schemaJson = jsonDecode(schemaText) as Json;
      expect((schemaJson['summary']! as Json)['slotCount'], 10);

      final rDocs = await _rpc(server, 'resources/read', {'uri': 'folio://corpus/bhsa-demo/docs'});
      final docsText =
          (((rDocs['result']! as Json)['contents']! as List).first as Json)['text']! as String;
      expect(docsText, contains('overlaps_crossing'));
      expect(docsText, contains('wayyiqtol clause with explicit subject'));

      final rFeat = await _rpc(server, 'resources/read', {
        'uri': 'folio://corpus/bhsa-demo/features/typ',
      });
      final featText =
          (((rFeat['result']! as Json)['contents']! as List).first as Json)['text']! as String;
      expect(featText, contains('WayX'));

      final pList = await _rpc(server, 'prompts/list');
      final prompts = ((pList['result']! as Json)['prompts']! as List).cast<Json>();
      expect(
        prompts.map((p) => p['name']),
        containsAll([
          'explore_corpus',
          'graph_query_guide',
          'quran_verse_study',
          'cross_tradition_reception',
        ]),
      );
      final pGet = await _rpc(server, 'prompts/get', {
        'name': 'explore_corpus',
        'arguments': {'text': 'bhsa-demo', 'question': 'Find clauses crossing verse boundaries'},
      });
      final msg =
          ((((pGet['result']! as Json)['messages']! as List).first as Json)['content']!
                  as Json)['text']!
              as String;
      expect(msg, contains('describe_corpus'));
    });

    test(
      'MCP graph tools execute describe, list, values, search, inspect, traverse, aggregate',
      () async {
        Future<Json> call(String tool, Json args) async {
          final r = await _rpc(server, 'tools/call', {'name': tool, 'arguments': args});
          return (r['result']! as Json)['structuredContent']! as Json;
        }

        final described = await call('describe_corpus', {'text': 'bhsa-demo'});
        expect((described['summary']! as Json)['nodeTypeCount'], 3); // word, verse, clause

        final feats = await call('list_features', {'text': 'bhsa-demo', 'kind': 'edge'});
        final edgeNames = [for (final e in (feats['features']! as List).cast<Json>()) e['name']];
        expect(edgeNames, containsAll(['mother', 'dep']));

        final vals = await call('feature_values', {'text': 'bhsa-demo', 'feature': 'typ'});
        expect(vals['distinctCount'], 2);

        // Structural crossing-boundary search (dry_run + count_only + full results)
        const q = 'v:verse verse_no=1\nc:clause\nc <> v';
        final dryOk = await call('search_graph', {
          'text': 'bhsa-demo',
          'query': q,
          'dry_run': 'yes',
        });
        expect(dryOk['valid'], isTrue);
        expect(dryOk['atomCount'], 2);
        expect(dryOk['relationCount'], 1);

        final dryBad = await call('search_graph', {
          'text': 'bhsa-demo',
          'query': 'clause bogus_feat=1',
          'dry_run': 'yes',
        });
        expect(dryBad['valid'], isFalse);
        expect(dryBad['error'], contains('Unknown feature "bogus_feat"'));

        final dryBadFmt = await call('search_graph', {
          'text': 'bhsa-demo',
          'query': q,
          'fmt': 'nonexistent-fmt',
          'dry_run': 'yes',
        });
        expect(dryBadFmt['valid'], isFalse);
        expect(dryBadFmt['error'], contains('Unknown text format'));

        final counted = await call('search_graph', {
          'text': 'bhsa-demo',
          'query': q,
          'count_only': 'yes',
        });
        expect(counted['totalMatches'], 1);

        final found = await call('search_graph', {'text': 'bhsa-demo', 'query': q});
        final match = ((found['matches']! as List).first as Json);
        final clauseId = (match['aliases']! as Json)['c']! as int;

        final inspected = await call('inspect_node', {'text': 'bhsa-demo', 'node': clauseId});
        expect(((inspected['node']! as Json)['features']! as Json)['typ'], 'WayX');

        final trav = await call('traverse_graph', {
          'text': 'bhsa-demo',
          'node': clauseId,
          'relation': 'mother',
          'direction': 'out',
        });
        expect(trav['count'], 1);

        final agg = await call('aggregate_graph', {
          'text': 'bhsa-demo',
          'query': 'c:clause\n  w:word',
          'group_by': 'typ',
          'cross_by': 'sp',
          'node_index': 0,
          'cross_node_index': 1,
        });
        expect(agg['totalMatches'], 12); // 7 slots in c1 + 5 slots in c2
        expect(((agg['matrix']! as Json)['WayX']! as Json)['verb'], 1);
      },
    );

    test(
      'Doc4CF verifies LLM query recipes, rejects hallucinated ones, and blocks no-AI sources',
      () async {
        final doc = await generateCorpusDoc(
          pack,
          modelLabel: 'mock-llm',
          llmCall: (sys, user) async => jsonEncode({
            'overview': 'A 10-word Biblical Hebrew sample with overlapping verses and clauses.',
            'featureExplanations': {'typ': 'Clause syntactic classification (WayX, NmCl).'},
            'disambiguationNotes': ['WayX clauses can cross verse boundaries in this sample.'],
            'queryRecipes': [
              {'title': 'Clauses with a verb', 'query': 'clause\n  word sp=verb'},
              {'title': 'Hallucinated bogus feature query', 'query': 'clause bogus_tag=xyz'},
            ],
          }),
        );

        expect(doc.aiGenerated, isTrue);
        expect(doc.aiRecipes.where((r) => r.verified), hasLength(1));
        expect(doc.aiRecipes.where((r) => r.verified).single.hitCount, 1);
        expect(doc.rejectedRecipes, hasLength(1));
        expect(doc.rejectedRecipes.single.error, contains('Unknown feature "bogus_tag"'));
        final md = doc.toMarkdown();
        expect(md, contains(aiUnreviewedProvenance));
        expect(md, contains('Rejected Candidate Queries'));

        // Enforce BUD-01 / SuttaCentral no-AI-use restriction.
        final scPack = _buildBhsaPack(
          id: 'suttacentral-mn1',
          source: 'https://github.com/suttacentral/bilara-data',
        );
        expect(
          () => generateCorpusDoc(scPack, llmCall: (_, _) async => '{}'),
          throwsA(
            isA<UserError>().having(
              (e) => e.message,
              'message',
              contains('prohibit generative-AI'),
            ),
          ),
        );
      },
    );

    test('ZIP .tf export and import round-trips through folio_tools', () {
      final zipBytes = exportText(pack, 'tf');
      final reimported = importTextFabricZip(
        zipBytes,
        PackInfo(
          id: 'bhsa-zip-rt',
          title: 'Reimported',
          language: 'hbo',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
      );
      final p2 = Pack.open(reimported.pack.build());
      final g2 = CorpusGraph.of(p2);
      expect(g2.slotCount, 10);
      expect(g2.nodesWithFeature('typ', 'WayX', type: 'clause'), hasLength(1));
      expect(g2.edgesIn('dep', 2).single.value, 'subj');
    });

    test('search_graph resolves CAT-07 named and inline search scopes', () async {
      final latinPb = PackBuilder(
        PackInfo(
          id: 'latin-plain',
          title: 'Latin Plain Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
      );
      latinPb.passage('1');
      latinPb.token('arma', after: ' ');
      latinPb.token('virumque', after: ' ');
      final latinPack = Pack.open(latinPb.build());

      final store = SearchScopeStore();
      store.upsertScope(
        SearchScope(
          id: 'hebrew-study',
          name: 'Hebrew Study',
          editionIds: const ['bhsa-demo', 'latin-plain'],
        ),
      );
      final scopedServer = McpServer(MemoryLibrary([pack, latinPack], searchScopes: store));

      // Saved named scope spanning both editions: matches bhsa-demo and cleanly skips latin-plain
      // (which lacks the 'clause' node type).
      final bySaved = await _rpc(scopedServer, 'tools/call', {
        'name': 'search_graph',
        'arguments': {
          'text': 'scope:hebrew-study',
          'query': 'clause\n  word sp=verb',
          'count_only': 'yes',
        },
      });
      final savedBody = (bySaved['result']! as Json)['structuredContent']! as Json;
      expect((savedBody['scope']! as Json)['scopeName'], 'Hebrew Study');
      final results = (savedBody['results']! as List).cast<Json>();
      expect(results, hasLength(1));
      expect(results.single['totalMatches'], 1);
      expect(
        (savedBody['skipped']! as Json)['latin-plain'],
        contains('Unknown node type "clause"'),
      );

      // Inline facet scope (lang:hbo) selects only bhsa-demo with nothing skipped.
      final byInline = await _rpc(scopedServer, 'tools/call', {
        'name': 'search_graph',
        'arguments': {'text': 'scope:lang:hbo', 'query': 'clause typ=WayX', 'count_only': 'yes'},
      });
      final inlineBody = (byInline['result']! as Json)['structuredContent']! as Json;
      expect((inlineBody['results']! as List), hasLength(1));
      expect(((inlineBody['results']! as List).first as Json)['totalMatches'], 1);
      expect(inlineBody.containsKey('skipped'), isFalse);
    });

    test(
      'stand-off .tf overlay ZIP attaches via GraphOverlayLibrary, surfaces in MCP tools/resources, and detaches cleanly',
      () async {
        final archive = Archive();
        void addTf(String name, String content) {
          final b = utf8.encode(content);
          archive.addFile(ArchiveFile(name, b.length, b));
        }

        addTf(
          'discourse_role.tf',
          '@node\n@valueType=str\n@description=Discourse role overlay\n\n3\taction\n4\tsubject\n',
        );
        final zipBytes = ZipEncoder().encode(archive);
        final overlayInfo = PackInfo(
          id: 'bhsa-discourse-mod',
          title: 'Discourse Role Overlay',
          language: 'hbo',
          licence: Licence.parse('CC-BY-SA-4.0'),
          attribution: 'Discourse Project',
          source: 'https://example.org/discourse',
        );
        final built = importTextFabricOverlayZip(
          zipBytes,
          basePack: pack,
          overlayInfo: overlayInfo,
        );
        final lib = MemoryLibrary([pack]);
        await lib.saveOverlay(pack.info.id, built.bytes);
        final overlayServer = McpServer(lib);

        // 1. list_graph_overlays reports the attached overlay with its separate licence.
        final listed = await _rpc(overlayServer, 'tools/call', {
          'name': 'list_graph_overlays',
          'arguments': {'text': 'bhsa-demo'},
        });
        final listBody = (listed['result']! as Json)['structuredContent']! as Json;
        final ovList = (listBody['overlays']! as List).cast<Json>();
        expect(ovList, hasLength(1));
        expect(ovList.single['id'], 'bhsa-discourse-mod');
        expect(ovList.single['licence'], 'CC-BY-SA-4.0');

        // 2. search_graph queries the overlay feature and cites overlay licence alongside base pack.
        final hit = await _rpc(overlayServer, 'tools/call', {
          'name': 'search_graph',
          'arguments': {'text': 'bhsa-demo', 'query': 'word discourse_role=action'},
        });
        final hitBody = (hit['result']! as Json)['structuredContent']! as Json;
        expect(hitBody['returned'], 1);
        expect(((hitBody['overlays']! as List).first as Json)['licence'], 'CC-BY-SA-4.0');

        // 3. MCP resources/read surfaces the overlay feature & provenance.
        final featRes = await _rpc(overlayServer, 'resources/read', {
          'uri': 'folio://corpus/bhsa-demo/features/discourse_role',
        });
        final featText =
            (((featRes['result']! as Json)['contents']! as List).first as Json)['text']! as String;
        expect(featText, contains('CC-BY-SA-4.0'));
        expect(featText, contains('action'));

        // 3b. Store-mode MCP server strictly excludes Tier B (CC-BY-SA-4.0) overlays while
        // keeping the Tier A (CC0-1.0) base pack accessible and advertising write capability.
        final storeServer = McpServer(lib, forStore: true);
        final toolsList = await _rpc(storeServer, 'tools/list');
        final ovTool = ((toolsList['result']! as Json)['tools']! as List).cast<Json>().singleWhere(
          (t) => t['name'] == 'list_graph_overlays',
        );
        expect((ovTool['annotations']! as Json)['readOnlyHint'], isFalse);

        final storeListed = await _rpc(storeServer, 'tools/call', {
          'name': 'list_graph_overlays',
          'arguments': {'text': 'bhsa-demo'},
        });
        final storeListBody = (storeListed['result']! as Json)['structuredContent']! as Json;
        expect((storeListBody['overlays']! as List), isEmpty);

        final storeFeatRes = await _rpc(storeServer, 'resources/read', {
          'uri': 'folio://corpus/bhsa-demo/features/discourse_role',
        });
        expect(storeFeatRes['error'], isNotNull);

        // 4. Detach removes overlay cleanly without mutating the base pack.
        final removed = await _rpc(overlayServer, 'tools/call', {
          'name': 'list_graph_overlays',
          'arguments': {'text': 'bhsa-demo', 'remove': 'bhsa-discourse-mod'},
        });
        final remBody = (removed['result']! as Json)['structuredContent']! as Json;
        expect(remBody['removed'], 'bhsa-discourse-mod');
        expect((remBody['overlays']! as List), isEmpty);
      },
    );

    test('unzipped and CorpusImport auto-detect .tf ZIPs, .tf folders, and --graph TEI', () {
      // 1. Export pack to .tf.zip and pass it through unzipped + formatOf + CorpusImport
      final tfZipBytes = exportText(pack, 'tf');
      final zipUserFile = (name: 'bhsa_roundtrip.tf.zip', bytes: tfZipBytes);
      final kept = unzipped([zipUserFile]).toList();
      expect(kept, hasLength(1));
      expect(formatOf(kept.single), 'tf');
      final impZip = CorpusImport(
        MemoryLibrary(const []),
        facts: const {'language': 'hbo', 'licence': 'CC0-1.0'},
      ).add(kept.single);
      expect(impZip.problem, isNull);
      final zipPack = Pack.open(impZip.packs.single);
      expect(CorpusGraph.of(zipPack).isNative, isTrue);
      expect(zipPack.tokenCount, pack.tokenCount);

      // 2. Loose .tf files inside a folder are bundled together by belongingTo / unzipped
      final decoded = ZipDecoder().decodeBytes(tfZipBytes);
      final looseFiles = [
        for (final entry in decoded)
          if (entry.isFile)
            (
              name: 'my_tf_dir/${entry.name}',
              bytes: Uint8List.fromList(entry.content as List<int>),
            ),
      ];
      final bundled = unzipped(looseFiles).toList();
      expect(bundled, hasLength(1));
      expect(bundled.single.name, 'my_tf_dir.zip');
      expect(formatOf(bundled.single), 'tf');
      final impDir = CorpusImport(
        MemoryLibrary(const []),
        facts: const {'language': 'hbo', 'licence': 'CC0-1.0'},
      ).add(bundled.single);
      expect(impDir.problem, isNull);
      final dirPack = Pack.open(impDir.packs.single);
      expect(dirPack.info.id, 'my-tf-dir');
      expect(CorpusGraph.of(dirPack).isNative, isTrue);

      // 3. CorpusImport(preserveGraph: true) preserves native graph sections for TEI XML
      const tei = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <teiHeader><fileDesc><titleStmt><title>Demo</title></titleStmt></fileDesc></teiHeader>
  <text><body><div type="chapter" n="1"><p><pb n="1r"/>Hello <lb/>world</p></div></body></text>
</TEI>''';
      final impTei = CorpusImport(
        MemoryLibrary(const []),
        facts: const {'id': 'tei-graph', 'language': 'en', 'licence': 'CC0-1.0'},
        preserveGraph: true,
      ).add((name: 'demo.xml', bytes: Uint8List.fromList(utf8.encode(tei))));
      expect(impTei.problem, isNull);
      final teiPack = Pack.open(impTei.packs.single);
      expect(CorpusGraph.of(teiPack).isNative, isTrue);
      expect(CorpusGraph.of(teiPack).nodeTypes, contains('page'));
    });

    test(
      'graph-search and graph-aggregate support TSV and 2D CSV exports with provenance',
      () async {
        final searchRes = await _rpc(server, 'tools/call', {
          'name': 'search_graph',
          'arguments': {'text': 'bhsa-demo', 'query': 'clause\n  word sp=verb', 'format': 'tsv'},
        });
        final searchBody = (searchRes['result']! as Json)['structuredContent']! as Json;
        final tsv = searchBody['tsv']! as String;
        expect(tsv, contains('# edition=bhsa-demo\tlicence=CC0-1.0'));
        expect(tsv, contains('edition\tref\tnode_ids\tnode_types\ttext'));
        expect(tsv, contains('clause,word'));

        final agg2dRes = await _rpc(server, 'tools/call', {
          'name': 'aggregate_graph',
          'arguments': {
            'text': 'bhsa-demo',
            'query': 'clause\n  word',
            'group_by': 'typ',
            'cross_by': 'sp',
            'node_index': 0,
            'cross_node_index': 1,
            'format': 'csv',
          },
        });
        final aggBody = (agg2dRes['result']! as Json)['structuredContent']! as Json;
        final csv = aggBody['csv']! as String;
        expect(csv, contains(r'typ\sp'));
        expect(csv, contains('WayX'));
        expect(csv, contains(',total'));

        final aggCmd = commands.singleWhere((c) => c.name == 'graph-aggregate');
        final text2d = aggCmd.show(
          await aggCmd.run(MemoryLibrary([pack]), {
            'text': 'bhsa-demo',
            'query': 'clause\n  word',
            'group_by': 'typ',
            'cross_by': 'sp',
            'node_index': 0,
            'cross_node_index': 1,
            'format': 'text',
          }),
        );
        expect(text2d, contains('grouped by typ × sp'));
        expect(text2d, contains('WayX'));
      },
    );

    test('inspect_node supports --ref lookup and traverse_graph supports next/prev', () async {
      final byRef = await _rpc(server, 'tools/call', {
        'name': 'inspect_node',
        'arguments': {'text': 'bhsa-demo', 'ref': 'GEN.1.1', 'type': 'clause'},
      });
      final refBody = (byRef['result']! as Json)['structuredContent']! as Json;
      expect(refBody['passages'], ['GEN.1.1']);
      final refNodes = (refBody['nodes']! as List).cast<Json>();
      expect(refNodes, isNotEmpty);
      expect(refNodes.first['type'], 'clause');

      final slot0 = await _rpc(server, 'tools/call', {
        'name': 'inspect_node',
        'arguments': {'text': 'bhsa-demo', 'node': 0},
      });
      final slot0Node = ((slot0['result']! as Json)['structuredContent']! as Json)['node']! as Json;
      expect(slot0Node['prev'], isNull);
      expect(slot0Node['next'], 1);

      final nextRes = await _rpc(server, 'tools/call', {
        'name': 'traverse_graph',
        'arguments': {'text': 'bhsa-demo', 'node': 0, 'relation': 'next', 'limit': 2},
      });
      final nextBody = (nextRes['result']! as Json)['structuredContent']! as Json;
      expect(((nextBody['nodes']! as List).cast<Json>()).map((n) => n['id']), [1, 2]);

      final prevRes = await _rpc(server, 'tools/call', {
        'name': 'traverse_graph',
        'arguments': {'text': 'bhsa-demo', 'node': 3, 'relation': 'prev', 'limit': 2},
      });
      final prevBody = (prevRes['result']! as Json)['structuredContent']! as Json;
      expect(((prevBody['nodes']! as List).cast<Json>()).map((n) => n['id']), [2, 1]);
    });

    test(
      'feature_values and resources support edge features; search/node/traverse support fmt',
      () async {
        // 1. Edge feature value counts via MCP tool and resource URI
        final depTool = await _rpc(server, 'tools/call', {
          'name': 'feature_values',
          'arguments': {'text': 'bhsa-demo', 'feature': 'dep'},
        });
        final depBody = (depTool['result']! as Json)['structuredContent']! as Json;
        expect(depBody['kind'], 'edge');
        expect(depBody['totalPopulated'], 1);
        expect(((depBody['values']! as List).first as Json)['value'], 'subj');

        final depRes = await _rpc(server, 'resources/read', {
          'uri': 'folio://corpus/bhsa-demo/features/dep',
        });
        final depResJson =
            jsonDecode(
                  (((depRes['result']! as Json)['contents']! as List).first as Json)['text']!
                      as String,
                )
                as Json;
        expect(depResJson['kind'], 'edge');
        expect(((depResJson['values']! as List).first as Json)['value'], 'subj');

        // 2. Pack with custom otext @fmt: formats
        final pb = PackBuilder(
          PackInfo(
            id: 'fmt-mcp',
            title: 'Formatted Demo',
            language: 'hbo',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'local',
          ),
        );
        pb.passage('GEN.1.1');
        pb.token('בָּרָא', after: ' ', layers: {'lemma': 'ברא', 'sp': 'verb'});
        pb.token('אֱלֹהִים', after: '.', layers: {'lemma': 'אלהים', 'sp': 'subs'});
        final gb = CorpusGraphBuilder(
          slotCount: pb.tokenCount,
          slotType: 'word',
          config: const {'fmt:text-orig-full': '{text}{after}', 'fmt:lex-orig-plain': '{lemma} '},
        );
        gb.addContiguousNode('clause', 0, 2);
        gb.writeTo(pb);
        final fmtServer = McpServer(MemoryLibrary([Pack.open(pb.build())]));

        final prof = await _rpc(fmtServer, 'tools/call', {
          'name': 'describe_corpus',
          'arguments': {'text': 'fmt-mcp'},
        });
        final profBody = (prof['result']! as Json)['structuredContent']! as Json;
        expect((profBody['textFormats']! as Json)['lex-orig-plain'], '{lemma} ');

        final searched = await _rpc(fmtServer, 'tools/call', {
          'name': 'search_graph',
          'arguments': {'text': 'fmt-mcp', 'query': 'clause', 'fmt': 'lex-orig-plain'},
        });
        final searchBody = (searched['result']! as Json)['structuredContent']! as Json;
        expect(searchBody['fmt'], 'lex-orig-plain');
        final firstMatchNodes = (((searchBody['matches']! as List).first as Json)['nodes']! as List)
            .cast<Json>();
        expect(firstMatchNodes.single['text'], 'ברא אלהים');

        final inspected = await _rpc(fmtServer, 'tools/call', {
          'name': 'inspect_node',
          'arguments': {'text': 'fmt-mcp', 'node': 2, 'fmt': 'lex-orig-plain'},
        });
        final inspBody = (inspected['result']! as Json)['structuredContent']! as Json;
        expect(inspBody['fmt'], 'lex-orig-plain');
        expect((inspBody['node']! as Json)['text'], 'ברא אלהים');

        final traversed = await _rpc(fmtServer, 'tools/call', {
          'name': 'traverse_graph',
          'arguments': {'text': 'fmt-mcp', 'node': 0, 'relation': 'next', 'fmt': 'lex-orig-plain'},
        });
        final travBody = (traversed['result']! as Json)['structuredContent']! as Json;
        expect(travBody['fmt'], 'lex-orig-plain');
        expect(((travBody['nodes']! as List).first as Json)['text'], 'אלהים');

        // Unknown fmt produces a clean error
        final badFmt = await _rpc(fmtServer, 'tools/call', {
          'name': 'search_graph',
          'arguments': {'text': 'fmt-mcp', 'query': 'clause', 'fmt': 'unknown-fmt'},
        });
        expect((badFmt['result']! as Json)['isError'], isTrue);
      },
    );

    test(
      'search_graph, inspect_node, and traverse_graph support features projection and cross-node comparisons',
      () async {
        // 1. Cross-node feature equality (.lemma.) + features projection in JSON & TSV
        final repeated = await _rpc(server, 'tools/call', {
          'name': 'search_graph',
          'arguments': {
            'text': 'bhsa-demo',
            'query': 'w1:word\nw2:word\nw1 << w2\nw1 .lemma. w2',
            'features': 'lemma,sp',
            'format': 'tsv',
          },
        });
        final repBody = (repeated['result']! as Json)['structuredContent']! as Json;
        expect(repBody['returned'], 1);
        expect(repBody['features'], ['lemma', 'sp']);
        final repNodes = (((repBody['matches']! as List).first as Json)['nodes']! as List)
            .cast<Json>();
        expect(repNodes[0]['features'], {'lemma': 'ה', 'sp': 'art'});
        expect(repNodes[1]['features'], {'lemma': 'ה', 'sp': 'art'});
        final tsv = repBody['tsv']! as String;
        expect(tsv, contains('edition\tref\tnode_ids\tnode_types\ttext\tlemma\tsp'));
        expect(tsv, contains('ה | ה\tart | art'));

        // Plain-text CLI formatter includes compact [feat=val] tags
        final searchCmd = commands.singleWhere((c) => c.name == 'graph-search');
        final txt = searchCmd.show(
          await searchCmd.run(MemoryLibrary([pack]), {
            'text': 'bhsa-demo',
            'query': 'c:clause typ=WayX\n  w:word sp=verb',
            'count_only': 'no',
            'offset': 0,
            'limit': 25,
            'format': 'text',
            'features': 'typ,lemma',
          }),
        );
        expect(txt, contains('[typ=WayX]'));
        expect(txt, contains('[lemma=ברא]'));

        // 2. inspect_node projects requested features on single node and --ref
        final insp = await _rpc(server, 'tools/call', {
          'name': 'inspect_node',
          'arguments': {'text': 'bhsa-demo', 'node': 2, 'features': 'lemma'},
        });
        final inspBody = (insp['result']! as Json)['structuredContent']! as Json;
        expect((inspBody['node']! as Json)['features'], {'lemma': 'ברא'});

        // 3. traverse_graph projects requested features on returned neighbors
        final trav = await _rpc(server, 'tools/call', {
          'name': 'traverse_graph',
          'arguments': {
            'text': 'bhsa-demo',
            'node': 2,
            'relation': 'next',
            'limit': 1,
            'features': 'lemma,sp',
          },
        });
        final travBody = (trav['result']! as Json)['structuredContent']! as Json;
        expect(((travBody['nodes']! as List).first as Json)['features'], {
          'lemma': 'אלהים',
          'sp': 'subs',
        });

        // 4. Unknown feature in features param yields an actionable error
        final badFeat = await _rpc(server, 'tools/call', {
          'name': 'search_graph',
          'arguments': {'text': 'bhsa-demo', 'query': 'word', 'features': 'no_such_feature'},
        });
        expect((badFeat['result']! as Json)['isError'], isTrue);

        // 5. Exported formatGraphAggregationDelimited preserves overlay provenance on TSV
        final tsvWithLayer = formatGraphAggregationDelimited({
          'source': {'id': 'bhsa-demo', 'licence': 'CC0-1.0', 'attribution': 'Test'},
          'overlays': [
            {'id': 'mod-a', 'licence': 'CC-BY-SA-4.0', 'attribution': 'Overlay Team'},
          ],
          'groupBy': 'typ',
          'totalMatches': 2,
          'counts': [
            {'value': 'WayX', 'count': 2},
          ],
        }, csv: false);
        expect(
          tsvWithLayer,
          contains('# layer=mod-a\tlicence=CC-BY-SA-4.0\tattribution=Overlay Team'),
        );
      },
    );
  });
}
