import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/data_bridge_io.dart';
import 'package:folio_tools/src/folder.dart';
import 'package:test/test.dart';

Pack _makePack(
  String id,
  String text, {
  String source = 'none',
  String attribution = 'Test',
  List<String> notes = const [],
}) {
  final info = PackInfo(
    id: id,
    title: 'Pack $id',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: attribution,
    source: source,
    notes: notes,
  );
  final b = PackBuilder(info)..passage('1.1');
  final words = text.split(' ');
  for (var i = 0; i < words.length; i++) {
    b.token(
      words[i],
      after: i + 1 == words.length ? '' : ' ',
      layers: {'lemma': words[i].toLowerCase(), 'pos': 'NOUN'},
    );
  }
  return Pack.open(b.build());
}

void main() {
  test('pure-Dart sha256Hex agrees with package:crypto sha256 (DH-43)', () {
    const sample = 'In principio creavit Deus caelum et terram — Ἐν ἀρχῇ ἦν ὁ λόγος';
    final expected = crypto.sha256.convert(utf8.encode(sample)).toString();
    expect(sha256Text(sample), expected);
  });

  test(
    'verifyReuseCandidatesWithAi enforces opt-in and forbidsAiDocumentation guard (DH-42)',
    () async {
      final vul = _makePack('vul', 'In principio creavit Deus caelum');
      final aug = _makePack('aug', 'In principio creavit Deus caelum');
      final pali = _makePack(
        'pli.dn1',
        'Evam me sutam ekam samayam',
        source: 'https://suttacentral.net/dn1',
        notes: const ['No generative AI use permitted (SuttaCentral / Bilara)'],
      );
      const okMatch = ReuseMatch(
        sourceId: 'vul',
        targetId: 'aug',
        sourceStart: 0,
        sourceEnd: 5,
        targetStart: 0,
        targetEnd: 5,
        sourceRef: '1.1',
        targetRef: '1.1',
        sourceText: 'In principio creavit Deus caelum',
        targetText: 'In principio creavit Deus caelum',
        score: 9.0,
        identity: 1.0,
        tier: 'paraphrase',
        alignedTokens: 5,
      );
      const blockedMatch = ReuseMatch(
        sourceId: 'pli.dn1',
        targetId: 'aug',
        sourceStart: 0,
        sourceEnd: 5,
        targetStart: 0,
        targetEnd: 5,
        sourceRef: '1.1',
        targetRef: '1.1',
        sourceText: 'Evam me sutam ekam samayam',
        targetText: 'In principio creavit Deus caelum',
        score: 6.0,
        identity: 0.7,
        tier: 'paraphrase',
        alignedTokens: 5,
      );
      final infos = {vul.info.id: vul.info, aug.info.id: aug.info, pali.info.id: pali.info};

      var llmCalls = 0;
      Future<String> fakeLlm(String sys, String user) async {
        llmCalls++;
        return '{"verdict":"confirmed","confidence":0.92,"rationale":"Direct Genesis quotation"}';
      }

      // 1. Without explicit opt-in, no LLM call is made.
      final noOptIn = await verifyReuseCandidatesWithAi(
        [okMatch],
        infos,
        allowAi: false,
        llmCall: fakeLlm,
      );
      expect(noOptIn.single.blocked, isTrue);
      expect(llmCalls, 0);

      // 2. With opt-in, allowed pair succeeds with aiUnreviewedProvenance while
      //    SuttaCentral/Bilara pair is blocked fail-closed by forbidsAiDocumentation.
      final checked = await verifyReuseCandidatesWithAi(
        [okMatch, blockedMatch],
        infos,
        allowAi: true,
        llmCall: fakeLlm,
      );
      expect(llmCalls, 1);
      expect(checked[0].blocked, isFalse);
      expect(checked[0].verdict, ReuseVerdict.confirmed);
      expect(checked[0].provenance, aiUnreviewedProvenance);
      expect(checked[1].blocked, isTrue);
      expect(checked[1].blockedReason, contains('forbidsAiDocumentation'));
    },
  );

  test(
    'FolioDataBridgeServer serves loopback-only /health, /texts, /dfm, /tokens, /client/*, and /run with auth + Origin guard (DH-43)',
    () async {
      final dir = await Directory.systemTemp.createTemp('folio_bridge_test_');
      addTearDown(() => dir.delete(recursive: true));
      final folder = FolderLibrary(dir);
      await folder.store(
        PackBuilder.from(_makePack('vul', 'In principio creavit Deus caelum et terram')).build(),
      );
      await folder.store(
        PackBuilder.from(
          _makePack('aug', 'Quomodo in principio creavit Deus caelum et terram'),
        ).build(),
      );

      final bridge = await FolioDataBridgeServer.start(folder, port: 0, token: 'test-secret-42');
      addTearDown(() async {
        await bridge.close(force: true);
        await folder.close();
      });

      final client = HttpClient();
      addTearDown(client.close);

      Future<(int status, String body)> req(
        String method,
        String path, {
        String? token,
        String? origin,
        String? body,
      }) async {
        final uri = Uri.parse('${bridge.baseUrl}$path');
        final r = await client.openUrl(method, uri);
        if (token != null) r.headers.set('Authorization', 'Bearer $token');
        if (origin != null) r.headers.set('Origin', origin);
        if (body != null) {
          r.headers.set('Content-Type', 'text/plain; charset=utf-8');
          r.write(body);
        }
        final resp = await r.close();
        final text = await utf8.decoder.bind(resp).join();
        return (resp.statusCode, text);
      }

      // /health works without auth.
      final health = await req('GET', '/health');
      expect(health.$1, 200);
      expect(jsonDecode(health.$2)['texts'], 2);

      // /texts requires bearer token.
      final unauth = await req('GET', '/texts');
      expect(unauth.$1, 401);

      // Cross-origin browser request is rejected (403).
      final cors = await req(
        'GET',
        '/texts',
        token: 'test-secret-42',
        origin: 'https://evil.example',
      );
      expect(cors.$1, 403);

      // Authenticated endpoints succeed.
      final texts = await req('GET', '/texts', token: 'test-secret-42');
      expect(texts.$1, 200);
      expect((jsonDecode(texts.$2)['texts'] as List).length, 2);

      final dfm = await req('GET', '/dfm?text=all&format=csv', token: 'test-secret-42');
      expect(dfm.$1, 200);
      expect(dfm.$2, contains('doc_id,tokens,'));

      final toks = await req('GET', '/tokens?text=vul&format=csv', token: 'test-secret-42');
      expect(toks.$1, 200);
      expect(toks.$2, contains('index,ref,form,lemma,pos'));
      expect(toks.$2, contains('principio'));

      final rMod = await req('GET', '/client/r', token: 'test-secret-42');
      expect(rMod.$1, 200);
      expect(rMod.$2, contains('folio_quanteda_dfm'));

      final pyMod = await req('GET', '/client/python', token: 'test-secret-42');
      expect(pyMod.$1, 200);
      expect(pyMod.$2, contains('class FolioBridge'));

      final runRes = await req(
        'POST',
        '/run?format=json',
        token: 'test-secret-42',
        body: 'texts | filter language==la | count',
      );
      expect(runRes.$1, 200);
      expect(jsonDecode(runRes.$2)['ok'], isTrue);

      // Verify CLI/MCP methods-appendix, bridge-client, bundle writing, and reuse consensus MSA.
      Command cmd(String name) => commands.singleWhere((c) => c.name == name);
      final ma = await cmd('methods-appendix')(folder, {
        'text': 'all',
        'title': 'Genesis Study',
        'include_dfm': 'yes',
        'script': 'texts | count',
        'author': 'Test Researcher',
      });
      expect(ma['pack_count'], 2);
      expect(ma['output'], contains('# Genesis Study'));
      expect((ma['files'] as Map).containsKey('tables/dfm.csv'), isTrue);

      final outDir = Directory('${dir.path}/zenodo_bundle');
      final appendix = buildMethodsAppendix(
        title: 'Genesis Study',
        packs: [await folder.open('vul'), await folder.open('aug')],
        script: 'texts | count',
      );
      final written = await writeMethodsAppendixBundle(appendix, outDir.path);
      expect(written.any((p) => p.endsWith('METHODS_APPENDIX.md')), isTrue);
      expect(written.any((p) => p.endsWith('CITATION.cff')), isTrue);
      expect(written.any((p) => p.endsWith('manifest.json')), isTrue);

      final reuseMsa = await cmd('reuse')(folder, {
        'text': 'vul,aug',
        'mode': 'verbatim',
        'feature': 'spelling',
        'min_tokens': 4,
        'cluster': 'yes',
        'cluster_mode': 'density',
        'consensus': 'yes',
        'witness_years': 'vul=382,aug=400',
      });
      expect(reuseMsa['cluster_mode'], 'density');
      final clusters = (reuseMsa['clusters'] as List).cast<Map<String, Object?>>();
      expect(clusters, hasLength(1));
      expect((clusters.single['origin'] as Map)['pack_id'], 'vul');
      expect((clusters.single['origin'] as Map)['kind'], 'chronological');
      expect(clusters.single['consensus_markdown'], contains('**Consensus**'));
    },
  );
}
