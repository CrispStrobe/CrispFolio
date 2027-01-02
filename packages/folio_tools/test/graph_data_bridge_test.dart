@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Pack _sampleGraphPack() {
  final pb = PackBuilder(
    PackInfo(
      id: 'bhsa-bridge',
      title: 'Genesis Graph Bridge Demo',
      language: 'hbo',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test Corpus',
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
  final c = gb.addContiguousNode('clause', 0, 2);
  gb.setNodeFeature('typ', c, 'WayX');
  gb.addEdge('dep', 1, 0, value: 'subj');
  gb.writeTo(pb);
  return Pack.open(pb.build());
}

Future<({int status, String contentType, String body})> _get(
  FolioDataServer bridge,
  String pathAndQuery, {
  String? token,
}) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(Uri.parse('${bridge.baseUrl}$pathAndQuery'));
    if (token != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    final res = await req.close();
    final body = await utf8.decoder.bind(res).join();
    return (
      status: res.statusCode,
      contentType: res.headers.contentType?.mimeType ?? '',
      body: body,
    );
  } finally {
    client.close(force: true);
  }
}

void main() {
  group('FolioDataServer Corpus Graph endpoints', () {
    late FolioDataServer bridge;
    const secret = 'graph-bridge-token';

    setUpAll(() async {
      bridge = await FolioDataServer.start(
        MemoryLibrary([_sampleGraphPack()]),
        port: 0,
        token: secret,
      );
    });

    tearDownAll(() => bridge.close(force: true));

    test('serves /graph/profile, /graph/features, and /graph/values (node & edge)', () async {
      // Unauthenticated request rejected
      final unauth = await _get(bridge, '/graph/profile?text=bhsa-bridge');
      expect(unauth.status, HttpStatus.unauthorized);

      // JSON profile
      final profJson = await _get(bridge, '/graph/profile?text=bhsa-bridge', token: secret);
      expect(profJson.status, HttpStatus.ok);
      expect(profJson.contentType, 'application/json');
      final prof = jsonDecode(profJson.body) as Map<String, Object?>;
      expect((prof['textFormats']! as Map)['lex-orig-plain'], '{lemma} ');

      // Markdown profile
      final profMd = await _get(
        bridge,
        '/graph/profile?text=bhsa-bridge&format=markdown',
        token: secret,
      );
      expect(profMd.status, HttpStatus.ok);
      expect(profMd.contentType, 'text/markdown');
      expect(profMd.body, contains('Genesis Graph Bridge Demo'));

      // Features and edge values
      final feats = await _get(bridge, '/graph/features?text=bhsa-bridge&kind=edge', token: secret);
      expect(feats.status, HttpStatus.ok);
      expect(feats.body, contains('"dep"'));

      final edgeVals = await _get(
        bridge,
        '/graph/values?text=bhsa-bridge&feature=dep',
        token: secret,
      );
      expect(edgeVals.status, HttpStatus.ok);
      final valsJson = jsonDecode(edgeVals.body) as Map<String, Object?>;
      expect(valsJson['kind'], 'edge');
      expect(((valsJson['values']! as List).first as Map)['value'], 'subj');
    });

    test(
      'serves /graph/search (JSON & TSV), /graph/node, /graph/traverse, and /graph/aggregate (CSV)',
      () async {
        final q = Uri.encodeQueryComponent('c:clause\n  w:word sp=verb');
        final searchJson = await _get(
          bridge,
          '/graph/search?text=bhsa-bridge&query=$q&features=typ,lemma&fmt=lex-orig-plain',
          token: secret,
        );
        expect(searchJson.status, HttpStatus.ok);
        final sj = jsonDecode(searchJson.body) as Map<String, Object?>;
        expect(sj['returned'], 1);
        final nodes = (((sj['matches']! as List).first as Map<String, Object?>)['nodes']! as List)
            .cast<Map<String, Object?>>();
        expect(nodes[0]['text'], 'ברא אלהים');
        expect((nodes[1]['features']! as Map<String, Object?>)['lemma'], 'ברא');

        final searchTsv = await _get(
          bridge,
          '/graph/search?text=bhsa-bridge&query=$q&features=typ,lemma&format=tsv',
          token: secret,
        );
        expect(searchTsv.status, HttpStatus.ok);
        expect(searchTsv.contentType, 'text/tab-separated-values');
        expect(searchTsv.body, contains('# edition=bhsa-bridge\tlicence=CC0-1.0'));
        expect(searchTsv.body, contains('edition\tref\tnode_ids\tnode_types\ttext\ttyp\tlemma'));

        final nodeRes = await _get(
          bridge,
          '/graph/node?text=bhsa-bridge&ref=GEN.1.1&type=clause&features=typ',
          token: secret,
        );
        expect(nodeRes.status, HttpStatus.ok);
        expect(nodeRes.body, contains('"WayX"'));

        final travRes = await _get(
          bridge,
          '/graph/traverse?text=bhsa-bridge&node=0&relation=next&features=lemma',
          token: secret,
        );
        expect(travRes.status, HttpStatus.ok);
        expect(travRes.body, contains('"אלהים"'));

        final aggQ = Uri.encodeQueryComponent('c:clause\n  w:word');
        final aggCsv = await _get(
          bridge,
          '/graph/aggregate?text=bhsa-bridge&query=$aggQ&group_by=typ&cross_by=sp&node_index=0&cross_node_index=1&format=csv',
          token: secret,
        );
        expect(aggCsv.status, HttpStatus.ok);
        expect(aggCsv.contentType, 'text/csv');
        expect(aggCsv.body, contains(r'typ\sp'));
        expect(aggCsv.body, contains('WayX'));

        final checkOk = await _get(
          bridge,
          '/graph/check?text=bhsa-bridge&query=$q&features=typ,lemma&fmt=lex-orig-plain',
          token: secret,
        );
        expect(checkOk.status, HttpStatus.ok);
        final ckJson = jsonDecode(checkOk.body) as Map<String, Object?>;
        expect(ckJson['valid'], isTrue);
        expect(ckJson['atomCount'], 2);

        final checkBad = await _get(
          bridge,
          '/graph/check?text=bhsa-bridge&query=${Uri.encodeQueryComponent('clause bad_feat=1')}',
          token: secret,
        );
        expect(checkBad.status, HttpStatus.ok);
        final badJson = jsonDecode(checkBad.body) as Map<String, Object?>;
        expect(badJson['valid'], isFalse);
        expect(badJson['error'], contains('Unknown feature "bad_feat"'));

        // Generated R and Python bridge clients advertise graph helpers
        final pyRes = await _get(bridge, '/client.py', token: secret);
        expect(pyRes.status, HttpStatus.ok);
        expect(pyRes.body, contains('def graph_check'));
        expect(pyRes.body, contains('def graph_search_dataframe'));
        expect(pyRes.body, contains('def graph_aggregate_dataframe'));

        final rRes = await _get(bridge, '/client.R', token: secret);
        expect(rRes.status, HttpStatus.ok);
        expect(rRes.body, contains('folio_graph_check <- function'));
        expect(rRes.body, contains('folio_graph_search <- function'));
        expect(rRes.body, contains('folio_graph_aggregate <- function'));
      },
    );
  });
}
