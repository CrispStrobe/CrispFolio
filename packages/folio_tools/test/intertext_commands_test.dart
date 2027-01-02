import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

class _MemLibrary implements Library {
  _MemLibrary(List<Pack> packs)
    : _byId = {for (final p in packs) p.info.id: p},
      packs = [for (final p in packs) p.info];

  final Map<String, Pack> _byId;
  @override
  final List<PackInfo> packs;

  @override
  Future<Pack> open(String id) async => _byId[id]!;
}

Library _sampleLibrary() {
  Pack makePack(String id, String lang, Map<String, String> passages) {
    final b = PackBuilder(
      PackInfo(
        id: id,
        title: id,
        language: lang,
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test://$id',
        references: 'plain',
      ),
    );
    for (final e in passages.entries) {
      b.passage(e.key);
      for (final w in e.value.split(RegExp(r'\s+'))) {
        if (w.isNotEmpty) b.token(w);
      }
    }
    return Pack.open(b.build());
  }

  return _MemLibrary([
    makePack('syriac-sample', 'syr', {'1': 'ܩܪܝܢܐ ܘܦܘܪܩܢܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ'}),
    makePack('bible-en', 'en', {
      'MAT.19.24': 'Easier for a camel to go through the eye of a needle than for a rich man.',
    }),
  ]);
}

void main() {
  test(
    'semitic-cognates, intertext-discover, and intertext-graph commands work end-to-end',
    () async {
      final lib = _sampleLibrary();

      final cogCmd = commands.firstWhere((c) => c.name == 'semitic-cognates');
      final cogRes = await cogCmd(lib, {
        'text_a': 'قرآن فرقان صلاة ملكوت',
        'lang_a': 'ar',
        'text_b': 'ܩܪܝܢܐ ܦܘܪܩܢܐ ܨܠܘܬܐ ܡܠܟܘܬܐ',
        'lang_b': 'syr',
        'format': 'markdown',
      });
      expect(cogRes['distinctiveCount'], equals(4));
      expect(cogRes['parallelomaniaRisk'], equals('low'));
      expect(cogCmd.show(cogRes), contains('Semitic Cognate Alignment'));

      final discCmd = commands.firstWhere((c) => c.name == 'intertext-discover');
      final discRes = await discCmd(lib, {
        'query': 'until the camel passes through the eye of a needle',
        'language': 'en',
      });
      expect(discRes['candidateCount'], greaterThanOrEqualTo(1));
      expect(((discRes['candidates'] as List).first as Map)['targetRef'], equals('MAT.19.24'));

      final graphCmd = commands.firstWhere((c) => c.name == 'intertext-graph');
      final gTtl = await graphCmd(lib, {'ref': '112:1', 'format': 'turtle'});
      expect(graphCmd.show(gTtl), contains('cf:polemical_reworking'));

      final gTei = await graphCmd(lib, {'ref': '5:32', 'format': 'tei', 'chains': 'yes'});
      expect(graphCmd.show(gTei), contains('<linkGrp'));
      expect((gTei['chains'] as List), isNotEmpty);

      // Merge external Sefaria + BIBLINDEX links on the fly
      final gMerged = await graphCmd(lib, {
        'sefaria':
            'Citation 1,Citation 2,Conection Type\nGenesis 4:10,Mishnah Sanhedrin 4:5,midrash',
        'biblindex':
            'id,pat,bib,rel,lang,author,s,e,motif\nb1,urn:cts:greekLit:tlg2042:1,Gen 1:1,allusion,grc,Origen,220,248,Creation',
        'corpora': 'yes',
      });
      expect((gMerged['importedSources'] as List), containsAll(['sefaria-links', 'biblindex']));
      expect((gMerged['corpusStack'] as List).length, equals(6));
    },
  );

  test(
    'MCP exposes folio://intertext/semitic-lexicon resource and cross_tradition_reception prompt',
    () async {
      final lib = _sampleLibrary();
      final mcp = McpServer(lib);

      final resList =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'resources/list'}),
                ))!,
              )
              as Map<String, Object?>;
      final uris = ((resList['result'] as Map)['resources'] as List)
          .map((r) => (r as Map)['uri'])
          .toList();
      expect(uris, contains('folio://intertext/semitic-lexicon'));

      final resRead =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 2,
                    'method': 'resources/read',
                    'params': {'uri': 'folio://intertext/semitic-lexicon'},
                  }),
                ))!,
              )
              as Map<String, Object?>;
      final content =
          (((resRead['result'] as Map)['contents'] as List).first as Map)['text'] as String;
      final decoded = jsonDecode(content) as Map<String, Object?>;
      expect(decoded['lexiconCount'], greaterThanOrEqualTo(30));

      final prompt =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 3,
                    'method': 'prompts/get',
                    'params': {
                      'name': 'cross_tradition_reception',
                      'arguments': {'ref': '18:10'},
                    },
                  }),
                ))!,
              )
              as Map<String, Object?>;
      final text =
          ((((prompt['result'] as Map)['messages'] as List).first as Map)['content'] as Map)['text']
              as String;
      expect(text, contains('parallelomania'));
      expect(text, contains('intertext_graph'));
    },
  );

  test('guessFormat auto-detects tuk-tei and syriaca-tei', () {
    expect(
      guessFormat(
        '<TEI><teiHeader><sourceDesc><msDesc xml:id="tuk_5"/></sourceDesc></teiHeader></TEI>',
      ),
      equals('tuk-tei'),
    );
    expect(
      guessFormat(
        '<TEI><teiHeader><title ref="http://syriaca.org/work/8503">Demo</title></teiHeader></TEI>',
      ),
      equals('syriaca-tei'),
    );
  });
}
