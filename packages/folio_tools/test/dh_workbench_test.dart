import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Pack _pack(String id, List<(String ref, List<(String w, Map<String, String> layers)>)> passages) {
  final info = PackInfo(
    id: id,
    title: id,
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'DH Workbench Test',
    source: 'none',
  );
  final b = PackBuilder(info);
  for (final (ref, tokens) in passages) {
    b.passage(ref);
    for (var i = 0; i < tokens.length; i++) {
      b.token(tokens[i].$1, after: i + 1 == tokens.length ? '' : ' ', layers: tokens[i].$2);
    }
  }
  return Pack.open(b.build());
}

void main() {
  final p1 = _pack('wit.a', [
    (
      '1.1',
      [
        ('In', {'lemma': 'in', 'pos': 'ADP', 'head': '1', 'relation': 'case'}),
        ('principio', {'lemma': 'principium', 'pos': 'NOUN', 'head': '2', 'relation': 'obl'}),
        ('creavit', {'lemma': 'creo', 'pos': 'VERB', 'relation': 'root'}),
        ('Deus', {'lemma': 'deus', 'pos': 'NOUN', 'head': '2', 'relation': 'nsubj'}),
        ('caelum', {'lemma': 'caelum', 'pos': 'NOUN', 'head': '2', 'relation': 'obj'}),
      ],
    ),
  ]);
  final p2 = _pack('wit.b', [
    (
      '1.1',
      [
        ('In', {'lemma': 'in', 'pos': 'ADP'}),
        ('principio', {'lemma': 'principium', 'pos': 'NOUN'}),
        ('fecit', {'lemma': 'facio', 'pos': 'VERB'}),
        ('Deus', {'lemma': 'deus', 'pos': 'NOUN'}),
        ('celum', {'lemma': 'caelum', 'pos': 'NOUN'}),
      ],
    ),
  ]);
  final p3 = _pack('wit.c', [
    (
      '1.1',
      [
        ('In', {'lemma': 'in', 'pos': 'ADP'}),
        ('principio', {'lemma': 'principium', 'pos': 'NOUN'}),
        ('creavit', {'lemma': 'creo', 'pos': 'VERB'}),
        ('Deus', {'lemma': 'deus', 'pos': 'NOUN'}),
        ('caelum', {'lemma': 'caelum', 'pos': 'NOUN'}),
      ],
    ),
  ]);

  final library = MemoryLibrary([p1, p2, p3]);
  Command cmd(String name) => commands.singleWhere((c) => c.name == name);

  test('sketch and textometry commands work end-to-end', () async {
    final sketch = await cmd('sketch')(library, {'text': 'wit.a', 'word': 'creo'});
    expect(sketch['has_syntax'], isTrue);
    final rels = sketch['relations'] as Map;
    expect(rels.keys, containsAll(['nsubj', 'obj', 'obl']));
    expect(cmd('sketch').show(sketch), contains('Word Sketch for "creo"'));

    final textom = await cmd('textometry')(library, {
      'text': 'wit.a,wit.b,wit.c',
      'query': 'deus',
      'ca': 'yes',
    });
    expect((textom['richness'] as Map)['tokens'], 15);
    expect(textom['correspondence_analysis'], isNotNull);
    expect(cmd('textometry').show(textom), contains('Correspondence Analysis'));
  });

  test('reuse, collate-multi, stemma, and publish commands work end-to-end', () async {
    final reuse = await cmd('reuse')(library, {
      'text': 'wit.a,wit.b,wit.c',
      'mode': 'verbatim',
      'feature': 'spelling',
      'min_tokens': 3,
    });
    expect((reuse['matches'] as List), isNotEmpty);
    expect((reuse['clusters'] as List), isNotEmpty);

    final collTei = await cmd('collate-multi')(library, {
      'text': 'wit.a,wit.b,wit.c',
      'format': 'tei',
    });
    expect(collTei['output'], contains('<app '));

    final stemma = await cmd('stemma')(library, {'text': 'wit.a,wit.b,wit.c', 'export': 'nexus'});
    expect(stemma['output'], contains('#NEXUS'));
    expect(stemma['newick'], endsWith(';'));

    final webEd = await cmd('publish')(library, {
      'text': 'wit.a',
      'translation': 'wit.b',
      'format': 'web-edition',
    });
    expect(webEd['output'], contains('<!DOCTYPE html>'));

    final typst = await cmd('publish')(library, {'text': 'wit.a', 'format': 'typst'});
    expect(typst['output'], contains('#set par.line('));

    final reledmac = await cmd('publish')(library, {'text': 'wit.a', 'format': 'reledmac'});
    expect(reledmac['output'], contains(r'\usepackage[series={A,B,C,D}]{reledmac}'));
  });

  test('exportText and importText support conllu, tei-ling, typst, reledmac, web-edition', () {
    final conlluBytes = exportText(p1, 'conllu');
    final conlluText = utf8.decode(conlluBytes);
    expect(guessFormat(conlluText), 'conllu');
    final imported = importText('conllu', conlluText, p1.info);
    final reopened = Pack.open(imported.pack.build());
    expect(reopened.layer('relation')?.value(3), 'nsubj');

    expect(utf8.decode(exportText(p1, 'tei-ling')), contains('lemma="deus"'));
    expect(utf8.decode(exportText(p1, 'typst')), contains('#set page('));
    expect(utf8.decode(exportText(p1, 'reledmac')), contains(r'\beginnumbering'));
    expect(utf8.decode(exportText(p1, 'web-edition')), contains('<!DOCTYPE html>'));
  });

  test('runExternalConlluNlp pipes CoNLL-U through stdio process and tags provenance', () async {
    if (!Platform.isLinux && !Platform.isMacOS) return;
    final res = await runExternalConlluNlp(p1, executable: '/bin/cat', backendLabel: 'mock-udpipe');
    final merged = Pack.open(res.pack.build());
    expect(merged.layer('lemma')?.value(2), 'creo');
    expect(
      merged.annotations.any(
        (a) => a.type == 'nlp-provenance' && a.data['backend'] == 'mock-udpipe',
      ),
      isTrue,
    );
  });

  test('folio tag-external tags a pack via --cmd and persists it to FolderLibrary', () async {
    if (!Platform.isLinux && !Platform.isMacOS) return;
    final dir = await Directory.systemTemp.createTemp('folio_tag_ext_');
    addTearDown(() => dir.delete(recursive: true));
    final folder = FolderLibrary(dir);
    await folder.store(p1.bytes);

    final code = await runCli([
      'tag-external',
      'wit.a',
      '--backend=udpipe',
      '--cmd=/bin/cat',
      '--json',
    ], library: folder);
    expect(code, 0);

    final reloaded = await folder.open('wit.a');
    expect(reloaded.layer('lemma')?.value(2), 'creo');
    expect(
      reloaded.annotations.any((a) => a.type == 'nlp-provenance' && a.data['backend'] == 'udpipe'),
      isTrue,
    );
    await folder.close();
  });

  test('DH-20: DH commands accept CAT-07 scope:<name> reusable subcorpora', () async {
    final dir = await Directory.systemTemp.createTemp('folio_dh_scope_');
    addTearDown(() => dir.delete(recursive: true));
    final folder = FolderLibrary(dir);
    await folder.store(p1.bytes);
    await folder.store(p2.bytes);
    await folder.store(p3.bytes);
    folder.searchScopes.upsertScope(
      SearchScope(
        id: 'latin-wits',
        name: 'Latin Witnesses',
        facets: SearchScopeFacets(languages: ['la']),
      ),
    );
    await folder.saveSearchScopes();

    final sk = await cmd('sketch')(folder, {
      'text': 'scope:latin-wits',
      'word': 'creo',
      'network': 'graphml',
    });
    expect(sk['network_export'], contains('<graphml'));

    final diff = await cmd('sketch-diff')(folder, {
      'text': 'scope:latin-wits',
      'word': 'creo',
      'other': 'deus',
    });
    expect(diff['word_a'], 'creo');
    expect(diff['word_b'], 'deus');

    final reuse = await cmd('reuse')(folder, {
      'text': 'scope:latin-wits',
      'mode': 'verbatim',
      'feature': 'spelling',
      'min_tokens': 3,
      'cluster': 'yes',
    });
    expect(reuse['matches'], isNotEmpty);

    final agg = await cmd('aggregate')(folder, {'text': 'scope:latin-wits'});
    expect((agg['scope'] as Map)['scopeId'], 'latin-wits');

    final key = await cmd('keyness')(folder, {'text': 'wit.a', 'reference': 'scope:latin-wits'});
    expect(key['target'], 'wit.a');
    expect(key['items'], isA<List<Object?>>());

    final thes = await cmd('thesaurus')(folder, {'text': 'scope:latin-wits', 'word': 'mundus'});
    expect(thes['word'], isNotEmpty);

    final tr = await cmd('trends')(folder, {
      'text': 'scope:latin-wits',
      'words': 'deus,creo',
      'segments': 3,
    });
    expect((tr['series'] as List), hasLength(2));

    final corr = await cmd('correct-token')(folder, {
      'text': 'wit.a',
      'token': 1,
      'lemma': 'optimus',
      'pos': 'ADJ',
      'relation': 'amod',
    });
    expect(corr['persisted'], isTrue);
    expect(corr['lemma'], 'optimus');
    final reloadedAfterEdit = await folder.open('wit.a');
    expect(reloadedAfterEdit.layer('lemma')?.value(1), 'optimus');

    final ng = await cmd('ngrams')(folder, {
      'text': 'scope:latin-wits',
      'n': 2,
      'min_freq': 1,
      'format': 'csv',
    });
    expect(ng['output'], contains('ngram,count,range,per_10k,pmi'));

    final stylo = await cmd('stylometry')(folder, {
      'text': 'scope:latin-wits',
      'metric': 'cosine',
      'mfw': 20,
    });
    expect((stylo['samples'] as List).length, 3);
    expect(stylo['newick'], isNotEmpty);

    final cg = await cmd('citation-graph')(folder, {
      'text': 'scope:latin-wits',
      'include_reuse': 'yes',
      'format': 'graphml',
    });
    expect(cg['output'], contains('<graphml'));

    final col = await cmd('collate-multi')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'format': 'graphml',
    });
    final stemFromGml = await cmd('stemma')(folder, {
      'graphml': col['output'] as String,
      'method': 'nj',
    });
    expect((stemFromGml['witnesses'] as List), hasLength(3));
    expect(stemFromGml['newick'], isNotEmpty);

    // DH-29: Sortable KWIC concordance + dispersion barcode + CSV/TSV export.
    final kw = await cmd('concordance')(folder, {
      'text': 'scope:latin-wits',
      'query': 'deus',
      'sort': 'left1',
      'format': 'csv',
    });
    expect(kw['total_hits'], greaterThanOrEqualTo(3));
    expect(kw['output'], contains('pack_id,ref,position,left,node,right'));
    expect((kw['dispersion'] as List), hasLength(3));

    // DH-31: Vocabulary growth curve + Heaps/Zipf + CSV.
    final vg = await cmd('vocab-growth')(folder, {
      'text': 'scope:latin-wits',
      'steps': 4,
      'format': 'csv',
    });
    expect(vg['total_tokens'], greaterThan(5));
    expect(vg['output'], contains('tokens,types,hapax'));

    // DH-30: Multi-layer critical apparatus editor persisted to FolderLibrary.
    final appRes = await cmd('annotate-apparatus')(folder, {
      'text': 'wit.a',
      'stream': 'criticus',
      'body': 'dominus',
      'witnesses': 'D E',
      'token': 2,
    });
    expect(appRes['persisted'], isTrue);
    expect(appRes['stream'], 'criticus');
    final reloadedApp = await folder.open('wit.a');
    final edAfter = CriticalEdition.fromPack(reloadedApp);
    expect(edAfter.stream(ApparatusStream.criticus).any((e) => e.body.contains('dominus')), isTrue);

    // DH-32: CorpusGraph node/feature slicing across textometry & concordance.
    final gInfo = PackInfo(
      id: 'graph.wit',
      title: 'Graph Witness',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final gb = PackBuilder(gInfo)
      ..passage('1.1')
      ..token('deus')
      ..token('creavit')
      ..token('caelum')
      ..passage('1.2')
      ..token('rex')
      ..token('dixit')
      ..token('verbum');
    final gBuilder = CorpusGraphBuilder(slotCount: 6);
    final cNarr = gBuilder.addContiguousNode('clause', 0, 3);
    final cSpch = gBuilder.addContiguousNode('clause', 3, 6);
    gBuilder.setNodeFeature('typ', cNarr, 'narrative');
    gBuilder.setNodeFeature('typ', cSpch, 'speech');
    gBuilder.writeTo(gb);
    await folder.store(gb.build());

    final texGraph = await cmd('textometry')(folder, {
      'text': 'graph.wit',
      'graph_node': 'clause[typ=narrative]',
    });
    expect((texGraph['richness'] as Map)['tokens'], 3);
    final kwGraph = await cmd('concordance')(folder, {
      'text': 'graph.wit',
      'query': 'deus',
      'graph_node': 'clause[typ=speech]',
    });
    expect(kwGraph['total_hits'], 0);

    // DH-35: folio matrix (DFM CSV, Matrix Market, R & Python scripts)
    final matCsv = await cmd('matrix')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'unit': 'pos',
      'format': 'csv',
    });
    expect(matCsv['document_count'], 3);
    expect(matCsv['output'], contains('doc_id,tokens,'));
    final matR = await cmd('matrix')(folder, {'text': 'wit.a,wit.b', 'format': 'r'});
    expect(matR['output'], contains('library(quanteda)'));
    final matMtx = await cmd('matrix')(folder, {'text': 'wit.a,wit.b', 'format': 'mtx'});
    expect(matMtx['output'], contains('%%MatrixMarket'));

    // DH-36: dispersion-aware keyness (unit=pos, sort=welcht) & Mann-Kendall trend test
    final kwPos = await cmd('keyness')(folder, {
      'text': 'wit.a',
      'reference': 'wit.b,wit.c',
      'unit': 'pos',
      'sort': 'welcht',
    });
    expect(kwPos['unit'], 'pos');
    expect((kwPos['items'] as List), isNotEmpty);
    expect(((kwPos['items'] as List).first as Map).containsKey('gries_dp'), isTrue);

    final trRes = await cmd('trends')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'words': 'deus',
      'segments': 3,
    });
    final firstSeries = ((trRes['series'] as List).first as Map);
    expect(firstSeries.containsKey('mann_kendall_tau'), isTrue);
    expect(firstSeries.containsKey('spearman_rho'), isTrue);

    // DH-33: character k-gram reuse + unattributed + common_source + diff ops
    final charReuse = await cmd('reuse')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'mode': 'verbatim',
      'feature': 'char',
      'min_tokens': 3,
      'common_source': 'wit.a',
    });
    final charMatches = (charReuse['matches'] as List).cast<Map<String, Object?>>();
    expect(charMatches, isNotEmpty);
    expect(charMatches.first['diff'], isNotEmpty);
    expect(charMatches.first['significance'], greaterThan(0));

    // DH-37: FolioScriptSession stateful variables, pipes, and live CLI `folio run --expr`
    final session = FolioScriptSession(folder);
    final steps = await session.run(r'''
$pool = "wit.a,wit.b,wit.c"
$r = reuse $pool mode=verbatim feature=char min_tokens=3
$r | filter aligned_tokens>=3 | count by=tier
$r | select tier,score,aligned_tokens | csv
''');
    expect(steps, hasLength(4));
    expect(steps.every((s) => s.ok), isTrue);
    expect(steps[2].text, contains('group='));
    expect(steps[3].text, contains('tier,score,aligned_tokens'));
    expect(session.variables.containsKey('r'), isTrue);

    final cliExit = await runCli([
      'run',
      '--expr',
      'texts | filter language==la | count',
      '--json',
    ], library: folder);
    expect(cliExit, 0);

    // DH-45: Offline UD treebank evaluation CLI/MCP command.
    final ev = await cmd('eval-ud')(folder, {
      'predicted': 'wit.a',
      'gold': 'wit.a',
      'format': 'markdown',
    });
    expect((ev['metrics_pct'] as Map)['upos'], 100.0);
    expect(ev['output'], contains('| UPOS | 100.00 |'));

    // DH-46: 2D TEI cross-tabulation with χ² & Cramér's V via folio aggregate --col-by.
    final aggCt = await cmd('aggregate')(folder, {
      'text': 'scope:latin-wits',
      'tag': '*',
      'group_by': 'tag',
      'col_by': 'pack',
      'format': 'csv',
    });
    expect(aggCt['crosstab'], isA<Map<String, Object?>>());
    expect(aggCt['crosstab_output'], contains('"tag \\ pack"'));

    // DH-47: Felsenstein bootstrap support & witness agreement CSV via folio stemma.
    final bootRes = await cmd('stemma')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'method': 'nj',
      'bootstrap': 25,
      'export': 'agreement-csv',
    });
    expect(bootRes['bootstrap'], isA<Map<String, Object?>>());
    expect(bootRes['output'], contains('witness,"wit.a"'));

    // DH-48: Token-level alignment diff and batch fontium promotion via folio reuse.
    final reuseAlign = await cmd('reuse')(folder, {
      'text': 'scope:latin-wits',
      'mode': 'verbatim',
      'feature': 'spelling',
      'min_tokens': 3,
      'align': 'yes',
      'promote': 'yes',
    });
    final rMatches = (reuseAlign['matches'] as List).cast<Map<String, Object?>>();
    expect(rMatches, isNotEmpty);
    expect(rMatches.first['alignment'], isA<List<Object?>>());
    expect((reuseAlign['promoted_fontium'] as int), greaterThan(0));

    // DH-38 + DH-41: CQP regex/alternation query + GDEX sort + deterministic thinning + breakdown
    final kwicRes = await cmd('concordance')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'query': '([pos="VERB"] | [pos="ADP"]) [pos="NOUN"]',
      'sort': 'gdex',
      'sample': 2,
      'seed': 42,
      'breakdown': 'R1.pos',
    });
    expect(kwicRes['sort'], 'gdex');
    expect((kwicRes['lines'] as List).length, lessThanOrEqualTo(2));
    expect(kwicRes.containsKey('breakdown'), isTrue);

    // DH-39: declarative Word Sketch with POS scoping, custom grammar, GDEX, and over_time diachronic
    final diaSketch = await cmd('sketch')(folder, {
      'text': 'wit.a,wit.b,wit.c',
      'word': 'creo',
      'pos': 'VERB',
      'gdex': 'yes',
      'over_time': 'yes',
    });
    expect(diaSketch['grammar'], 'ud-default');
    expect(diaSketch['gdex'], isTrue);
    expect(diaSketch['pos'], 'VERB');
    expect(diaSketch.containsKey('diachronic'), isTrue);
    expect(((diaSketch['diachronic'] as Map)['eras'] as List), ['wit.a', 'wit.b', 'wit.c']);

    // DH-41: COMBO preset exists in externalNlpPresets
    expect(externalNlpPresets.containsKey('combo'), isTrue);

    await folder.close();
  });

  test(
    'DH-42, DH-43, DH-44: cluster MSA, AI triage guard, appendix, loopback bridge, OCR warning & prosody-overlay',
    () async {
      Pack makePlain(
        String id,
        String lang,
        List<(String ref, List<String> words)> passages, {
        String? edition,
        String licence = 'CC-BY-4.0',
        String source = 'test',
        List<String> notes = const [],
      }) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id,
            edition: edition,
            language: lang,
            licence: Licence.parse(licence),
            attribution: 'Test ($id)',
            source: source,
            notes: notes,
          ),
        );
        for (final (ref, words) in passages) {
          b.passage(ref);
          for (var i = 0; i < words.length; i++) {
            b.token(words[i], after: i + 1 < words.length ? ' ' : '\n');
          }
        }
        return Pack.open(b.build());
      }

      final aug = makePlain('aug', 'la', [
        ('1.1', ['In', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ], edition: '426 CE');
      final aquinas = makePlain('aquinas', 'la', [
        ('1.1', ['In', 'principio', 'fecit', 'deus', 'caelum', 'et', 'terram']),
      ], edition: '1270 CE');
      final ocrPack = makePlain(
        'ocr-wit',
        'la',
        [
          ('1.1', ['In', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
        ],
        edition: '1892 CE',
        notes: ['Provisional OCR from 1892 scan'],
      );
      final noAiPack = makePlain('bilara-noai', 'la', [
        ('1.1', ['In', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ], source: 'https://suttacentral.net/bilara-data');
      final aeneid = makePlain('aeneid', 'la', [
        ('1.1', ['Arma', 'virumque', 'cano', 'Troiae', 'qui', 'primus', 'ab', 'oris']),
      ]);

      final lib = MemoryLibrary([aug, aquinas, ocrPack, noAiPack, aeneid]);
      Future<Json> run(String name, Json args) async {
        final c = commands.firstWhere((x) => x.name == name);
        final filled = <String, Object?>{};
        for (final p in c.params) {
          if (args.containsKey(p.name)) {
            filled[p.name] = args[p.name];
          } else if (p.fallback != null) {
            filled[p.name] = p.fallback;
          }
        }
        return c.call(lib, filled);
      }

      // DH-42: cluster_align=yes + verify_ai=yes + DH-44 ocr_warning on reuse
      final reuseRes = await run('reuse', {
        'text': 'aug,aquinas,ocr-wit,bilara-noai',
        'mode': 'verbatim',
        'feature': 'spelling',
        'min_tokens': 4,
        'cluster_align': 'yes',
        'verify_ai': 'yes',
      });
      expect(reuseRes['ocr_warning'], isA<Map<String, Object?>>());
      final clusters = (reuseRes['clusters'] as List).cast<Map<String, Object?>>();
      expect(clusters, isNotEmpty);
      expect(clusters.first['consensus_ascii'], contains('CONSENSUS'));
      expect(clusters.first['consensus_markdown'], contains('426 CE'));

      final matches = (reuseRes['matches'] as List).cast<Map<String, Object?>>();
      final blockedTriage = matches.where((m) => (m['ai_triage'] as Map?)?['allowed'] == false);
      final allowedTriage = matches.where((m) => (m['ai_triage'] as Map?)?['allowed'] == true);
      expect(blockedTriage, isNotEmpty);
      expect(allowedTriage, isNotEmpty);

      // DH-43: folio appendix (markdown, zenodo, r-client, python-client)
      final mdApp = await run('appendix', {
        'text': 'aug,ocr-wit',
        'title': 'Wave 10 Study',
        'script': 'texts',
        'format': 'markdown',
      });
      expect(mdApp['output'], contains('# Wave 10 Study'));
      expect(mdApp['output'], contains('OCR Provenance Notice'));
      expect(mdApp['output'], contains('`aug`'));

      final zenApp = await run('appendix', {'text': 'aug,ocr-wit', 'format': 'zenodo'});
      final zenJson = jsonDecode(zenApp['output'] as String) as Map<String, Object?>;
      expect(zenJson['upload_type'], 'dataset');

      final rClient = await run('appendix', {'text': 'aug', 'format': 'r-client'});
      expect(rClient['output'], contains('folio_quanteda_dfm'));
      final pyClient = await run('appendix', {'text': 'aug', 'format': 'python-client'});
      expect(pyClient['output'], contains('class FolioClient'));

      // DH-43: Live loopback-only FolioDataServer (127.0.0.1:0) with token auth
      final bridge = await FolioDataServer.start(lib, port: 0, token: 'secret-wave10');
      final client = HttpClient();
      try {
        // /health works without token
        final hReq = await client.getUrl(Uri.parse('${bridge.baseUrl}/health'));
        final hRes = await hReq.close();
        expect(hRes.statusCode, 200);
        final hBody = jsonDecode(await hRes.transform(utf8.decoder).join()) as Map<String, Object?>;
        expect(hBody['loopback_only'], isTrue);
        expect(hBody['auth_required'], isTrue);

        // /texts without token -> 401
        final unauthReq = await client.getUrl(Uri.parse('${bridge.baseUrl}/texts'));
        final unauthRes = await unauthReq.close();
        expect(unauthRes.statusCode, 401);
        await unauthRes.drain<void>();

        // POST -> 405 Method Not Allowed (read-only)
        final postReq = await client.postUrl(Uri.parse('${bridge.baseUrl}/texts'));
        postReq.headers.set('Authorization', 'Bearer secret-wave10');
        final postRes = await postReq.close();
        expect(postRes.statusCode, 405);
        await postRes.drain<void>();

        // /dfm CSV with Bearer token -> 200 text/csv
        final dfmReq = await client.getUrl(
          Uri.parse('${bridge.baseUrl}/dfm?text=aug,aquinas&format=csv'),
        );
        dfmReq.headers.set('Authorization', 'Bearer secret-wave10');
        final dfmRes = await dfmReq.close();
        expect(dfmRes.statusCode, 200);
        final dfmCsv = await dfmRes.transform(utf8.decoder).join();
        expect(dfmCsv, contains('doc_id'));
        expect(dfmCsv, contains('aug'));

        // /client.R and /client.py serve pre-configured client helpers
        final rReq = await client.getUrl(
          Uri.parse('${bridge.baseUrl}/client.R?token=secret-wave10'),
        );
        final rRes = await rReq.close();
        expect(rRes.statusCode, 200);
        expect(await rRes.transform(utf8.decoder).join(), contains(bridge.baseUrl));

        // Security: DNS-rebinding non-loopback Host header -> 403
        final rebindReq = await client.getUrl(Uri.parse('${bridge.baseUrl}/texts'));
        rebindReq.headers.set(HttpHeaders.hostHeader, 'evil.example:${bridge.port}');
        rebindReq.headers.set('Authorization', 'Bearer secret-wave10');
        final rebindRes = await rebindReq.close();
        expect(rebindRes.statusCode, 403);
        await rebindRes.drain<void>();

        // Security: cross-origin / cross-site browser requests -> 403
        final corsReq = await client.getUrl(Uri.parse('${bridge.baseUrl}/texts'));
        corsReq.headers.set('Origin', 'https://evil.example');
        corsReq.headers.set('Authorization', 'Bearer secret-wave10');
        final corsRes = await corsReq.close();
        expect(corsRes.statusCode, 403);
        await corsRes.drain<void>();

        final fetchReq = await client.getUrl(Uri.parse('${bridge.baseUrl}/texts'));
        fetchReq.headers.set('Sec-Fetch-Site', 'cross-site');
        fetchReq.headers.set('Authorization', 'Bearer secret-wave10');
        final fetchRes = await fetchReq.close();
        expect(fetchRes.statusCode, 403);
        await fetchRes.drain<void>();

        // Security: read-only GET /reuse rejects promote=yes mutation -> 403
        final promoteReq = await client.getUrl(
          Uri.parse('${bridge.baseUrl}/reuse?text=aug,aquinas&promote=yes'),
        );
        promoteReq.headers.set('Authorization', 'Bearer secret-wave10');
        final promoteRes = await promoteReq.close();
        expect(promoteRes.statusCode, 403);
        await promoteRes.drain<void>();

        // Read-only GET /reuse without promote succeeds -> 200
        final reuseGetReq = await client.getUrl(
          Uri.parse(
            '${bridge.baseUrl}/reuse?text=aug,aquinas&mode=verbatim&feature=spelling&min_tokens=4',
          ),
        );
        reuseGetReq.headers.set('Authorization', 'Bearer secret-wave10');
        final reuseGetRes = await reuseGetReq.close();
        expect(reuseGetRes.statusCode, 200);
        final reuseGetJson =
            jsonDecode(await reuseGetRes.transform(utf8.decoder).join()) as Map<String, Object?>;
        expect(reuseGetJson['matches'], isA<List<Object?>>());
      } finally {
        client.close(force: true);
        await bridge.close(force: true);
      }

      // DH-44: OCR warning surfaced by textometry & matrix
      final textom = await run('textometry', {'text': 'aug,ocr-wit'});
      expect((textom['ocr_warning'] as Map?)?['has_warning'], isTrue);
      final mat = await run('matrix', {'text': 'aug,ocr-wit', 'format': 'summary'});
      expect((mat['ocr_warning'] as Map?)?['has_warning'], isTrue);

      // DH-44: folio prosody-overlay attaches .folio-layer & materializes CQP layers
      final prosRes = await run('prosody-overlay', {
        'text': 'aeneid',
        'attach': 'yes',
        'materialize': 'yes',
      });
      expect(prosRes['metre_system'], 'hexameter');
      expect(prosRes['passages_resolved'], 1);
      expect(prosRes['attached'], isTrue);
      expect(prosRes['materialized_cqp_layers'], isTrue);
      expect(await lib.overlaysOf('aeneid'), hasLength(1));

      final enrichedAeneid = await lib.open('aeneid');
      expect(Query.parse('[metre_kind="dactyl"]').run(enrichedAeneid), isNotEmpty);
    },
  );

  test(
    'DH-40: LibraryIndexManager persists .folio-cidx/.folio-ridx on disk with incremental updates & folio index CLI/MCP',
    () async {
      final dir = await Directory.systemTemp.createTemp('folio_sidecar_test_');
      addTearDown(() => dir.delete(recursive: true));
      final folder = FolderLibrary(dir);
      try {
        final p1 = _pack('la1', [
          (
            '1.1',
            [
              ('Deus', {'lemma': 'deus', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'}),
              ('creatur', {'lemma': 'creo', 'pos': 'VERB', 'morph': 'Tense=Pres|Voice=Pass'}),
              ('caelum', {'lemma': 'caelum', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'}),
            ],
          ),
        ]);
        final p2 = _pack('la2', [
          (
            '1.1',
            [
              ('Deus', {'lemma': 'deus', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'}),
              ('creavit', {'lemma': 'creo', 'pos': 'VERB', 'morph': 'Tense=Past|Voice=Act'}),
              ('caelum', {'lemma': 'caelum', 'pos': 'NOUN', 'morph': 'Case=Acc|Number=Sing'}),
            ],
          ),
        ]);
        await folder.store(p1.bytes);
        await folder.store(p2.bytes);

        Future<Json> run(String name, Json args) async {
          final c = commands.firstWhere((x) => x.name == name);
          final filled = <String, Object?>{};
          for (final p in c.params) {
            if (args.containsKey(p.name)) {
              filled[p.name] = args[p.name];
            } else if (p.fallback != null) {
              filled[p.name] = p.fallback;
            }
          }
          return c.call(folder, filled);
        }

        final build1 = await run('index', {'action': 'build', 'kind': 'all', 'text': 'all'});
        final built1 = (build1['built'] as Map).cast<String, Object?>();
        expect(((built1['cidx'] as Map)['update'] as Map)['indexed_packs'], 2);
        expect(((built1['ridx'] as Map)['update'] as Map)['indexed_packs'], 2);

        // Verify files actually exist on disk under <folder>/indexes/
        final idxDir = Directory('${dir.path}/indexes');
        expect(await File('${idxDir.path}/corpus.folio-cidx').exists(), isTrue);
        expect(await File('${idxDir.path}/reuse_auto.folio-ridx').exists(), isTrue);

        // Second incremental build reuses both packs without re-indexing
        final build2 = await run('index', {'action': 'build', 'kind': 'cidx', 'text': 'all'});
        final cidx2 = ((build2['built'] as Map)['cidx'] as Map)['update'] as Map;
        expect(cidx2['reused_packs'], 2);
        expect(cidx2['indexed_packs'], 0);

        // Fast decomposed UD feat.* query via folio index --action=query
        final qRes = await run('index', {
          'action': 'query',
          'query': 'pos=VERB & feat.Voice=Pass',
          'text': 'all',
        });
        expect(qRes['hit_count'], 1);
        final hit = (qRes['hits'] as List).single as Map;
        expect(hit['text'], 'la1');
        expect(hit['word'], 'creatur');

        final status = await run('index', {'action': 'status'});
        expect((status['files'] as List).length, greaterThanOrEqualTo(2));

        final cleared = await run('index', {'action': 'clear', 'kind': 'all'});
        expect(cleared['removed_files'] as int, greaterThanOrEqualTo(2));
      } finally {
        await folder.close();
      }
    },
  );

  test(
    'DH-52..54: cluster, rolling-style, trends change-point, reuse tesserae/heatmap/use_index & eval-reuse',
    () async {
      Pack mk(String id, String lang, List<(String, String)> passages) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id.toUpperCase(),
            language: lang,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        for (final (ref, txt) in passages) {
          b.passage(ref);
          final ws = txt.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
          for (var i = 0; i < ws.length; i++) {
            b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
          }
        }
        return Pack.open(b.build());
      }

      final lib = MemoryLibrary([
        mk('a1', 'la', [
          ('1.1', List.filled(4, 'deus gratia fides spiritus caritas pax').join(' ')),
          ('1.2', List.filled(4, 'gratia fides deus pax spiritus caritas').join(' ')),
        ]),
        mk('a2', 'la', [
          ('1.1', List.filled(4, 'deus fides gratia caritas spiritus pax').join(' ')),
          ('1.2', List.filled(4, 'spiritus gratia deus caritas fides pax').join(' ')),
        ]),
        mk('b1', 'la', [
          ('1.1', List.filled(4, 'bellum gladius miles castra legio hostis').join(' ')),
          ('1.2', List.filled(4, 'miles castra bellum legio gladius hostis').join(' ')),
        ]),
        mk('b2', 'la', [
          ('1.1', List.filled(4, 'legio castra bellum miles hostis gladius').join(' ')),
          ('1.2', List.filled(4, 'hostis gladius bellum legio miles castra').join(' ')),
        ]),
        mk('comp', 'la', [
          ('1.1', List.filled(6, 'deus gratia fides spiritus caritas pax').join(' ')),
          ('2.1', List.filled(6, 'bellum gladius miles castra legio hostis').join(' ')),
        ]),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{};
        for (final p in c.params) {
          if (args.containsKey(p.name)) {
            filled[p.name] = args[p.name];
          } else if (p.fallback != null) {
            filled[p.name] = p.fallback;
          }
        }
        return c.call(lib, filled);
      }

      // DH-52: cluster (Ward + PCA)
      final ward = await run('cluster', {
        'text': 'a1,a2,b1,b2',
        'method': 'ward',
        'k': 2,
        'unit': 'word',
      });
      expect(ward['k'], 2);
      expect(ward['silhouette_score'] as num, greaterThan(0.5));
      expect((ward['newick'] as String), endsWith(';'));

      final pca = await run('cluster', {
        'text': 'a1,a2,b1,b2',
        'method': 'pca',
        'unit': 'word',
        'format': 'csv',
      });
      expect((pca['output'] as String), contains('PC1,PC2'));

      // DH-52: rolling-style
      final roll = await run('rolling-style', {
        'target': 'comp',
        'references': 'a1,b1',
        'window': 30,
        'step': 15,
        'mfw': 20,
      });
      expect((roll['shifts'] as List), isNotEmpty);

      // DH-52: trends OLS + Pettitt change-point
      final tr = await run('trends', {'text': 'comp', 'words': 'bellum', 'segments': 6});
      final s0 = (tr['series'] as List).first as Map;
      expect(s0['ols_slope'], isA<num>());
      expect(s0['change_point_label'], isA<String>());

      // DH-53 & DH-54: reuse tesserae + heatmap SVG + use_index sidecar
      final reuseRes = await run('reuse', {
        'text': 'a1,a2',
        'mode': 'tesserae',
        'heatmap': 'svg',
        'use_index': 'yes',
      });
      expect((reuseRes['matches'] as List), isNotEmpty);
      expect((reuseRes['heatmap_output'] as String), contains('<svg'));
      final sc = reuseRes['sidecar'] as Map;
      expect(sc['used'], isTrue);
      expect(sc['indexed_packs'], 2);

      // Second call with use_index reuses cached sidecar
      final reuseRes2 = await run('reuse', {
        'text': 'a1,a2',
        'mode': 'tesserae',
        'use_index': 'yes',
      });
      expect((reuseRes2['sidecar'] as Map)['reused_packs'], 2);

      // DH-53: eval-reuse
      final ev = await run('eval-reuse', {
        'text': 'a1,a2',
        'gold': 'a1,1.1,a2,1.1',
        'mode': 'tesserae',
        'format': 'markdown',
      });
      expect(ev['true_positives'], 1);
      expect(ev['recall'], 1.0);
      expect((ev['output'] as String), contains('# Text Reuse Evaluation Report'));
    },
  );

  test(
    'STUDY-04 & STUDY-06: diachronic corpus explorer and blinded review/adjudication CLI/MCP commands',
    () async {
      Pack mkDated(String id, String? date, String text) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id.toUpperCase(),
            language: 'la',
            edition: date,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        b.passage('1.1');
        final ws = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        for (var i = 0; i < ws.length; i++) {
          b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
        }
        return Pack.open(b.build());
      }

      final lib = MemoryLibrary([
        mkDated('p1050', '1050', 'deus gratia fides spiritus caritas pax lumen'),
        mkDated('p1085', 'c. 1085', 'deus gratia fides spiritus caritas pax amor'),
        mkDated('p1320', '1320', 'bellum ratio natura ratio ratio ratio bellum'),
        mkDated('p_undated', null, 'ratio ratio ratio undated text'),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{};
        for (final p in c.params) {
          if (args.containsKey(p.name)) {
            filled[p.name] = args[p.name];
          } else if (p.fallback != null) {
            filled[p.name] = p.fallback;
          }
        }
        return c.call(lib, filled);
      }

      // STUDY-04: diachronic with gaps, undated isolation, uncertain-date disclosure, contrast & SVG/CSV
      final dia = await run('diachronic', {
        'text': 'all',
        'queries': 'ratio,deus',
        'bin_years': 100,
        'contrast_split': '1200',
        'format': 'svg',
      });
      expect(dia['included_dated_count'], 3);
      expect(dia['undated_count'], 1);
      expect(dia['gap_bin_count'], 2); // 1100-1199 and 1200-1299 are explicit gaps
      expect((dia['output'] as String), contains('<svg'));
      final series = (dia['series'] as List).cast<Map<Object?, Object?>>();
      final ratioSeries = series.firstWhere((s) => s['query'] == 'ratio');
      expect(ratioSeries['undated_hits'], 3);
      expect((ratioSeries['contrast'] as Map<Object?, Object?>)['late_hits'], 4);
      final bins = (ratioSeries['bins'] as List).cast<Map<Object?, Object?>>();
      expect(bins.any((b) => b['is_gap'] == true), isTrue);
      expect(bins.first['uncertain_date_docs'], 1);

      final diaCsv = await run('diachronic', {
        'text': 'all',
        'queries': 'ratio',
        'bin_years': 100,
        'format': 'csv',
      });
      expect((diaCsv['output'] as String), contains('ci_low_per_10k'));

      // STUDY-06: blind -> merge (with drift & disagreement) -> agreement -> export-gold
      final blind = await run('adjudicate', {
        'action': 'blind',
        'text': 'p1050,p1085',
        'mode': 'verbatim',
        'seed': 7,
        'format': 'jsonl',
      });
      expect(blind['item_count'] as int, greaterThanOrEqualTo(1));
      final jsonl = blind['output'] as String;
      expect(jsonl, isNot(contains('detector_score')));
      final firstItem = jsonDecode(jsonl.trim().split('\n').first) as Map<String, Object?>;
      final spanId = firstItem['span_id'] as String;
      final sourceId = firstItem['source_id'] as String;
      final targetId = firstItem['target_id'] as String;
      final sourceSha = firstItem['source_sha256'] as String;

      final revA = jsonEncode([
        {
          'span_id': spanId,
          'source_id': sourceId,
          'source_ref': '1.1',
          'target_id': targetId,
          'target_ref': '1.1',
          'reviewer': 'alice',
          'verdict': 'confirmed',
          'source_sha256': sourceSha,
          'note': 'PRIVATE alice note',
        },
        {
          'span_id': 's2',
          'source_id': 'p1050',
          'source_ref': '1.1',
          'target_id': 'p1320',
          'target_ref': '1.1',
          'reviewer': 'alice',
          'verdict': 'rejected',
        },
      ]);
      final revB = jsonEncode([
        {
          'span_id': spanId,
          'source_id': sourceId,
          'source_ref': '1.1',
          'target_id': targetId,
          'target_ref': '1.1',
          'reviewer': 'bob',
          'verdict': 'allusion',
          'source_sha256': '00000000deadbeef',
          'note': 'PRIVATE bob note',
        },
        {
          'span_id': 's2',
          'source_id': 'p1050',
          'source_ref': '1.1',
          'target_id': 'p1320',
          'target_ref': '1.1',
          'reviewer': 'bob',
          'verdict': 'rejected',
        },
      ]);

      final merged = await run('adjudicate', {
        'action': 'merge',
        'text': 'p1050,p1085,p1320',
        'reviews': revA,
        'other_reviews': revB,
      });
      expect(merged['disagreement_count'], 1);
      expect(merged['drift_warning_count'] as int, greaterThanOrEqualTo(1));

      final iaa = await run('adjudicate', {
        'action': 'agreement',
        'text': 'p1050,p1085,p1320',
        'reviews': revA,
        'other_reviews': revB,
        'format': 'markdown',
      });
      expect(iaa['raw_agreement'], 0.5);
      expect(iaa['cohens_kappa'], isNotNull);
      expect(iaa['krippendorff_alpha'], isNotNull);
      expect((iaa['output'] as String), contains('# Inter-Annotator Agreement Report'));

      final gold = await run('adjudicate', {
        'action': 'export-gold',
        'text': 'p1050,p1085,p1320',
        'reviews': revA,
        'other_reviews': revB,
        'include_notes': 'no',
        'format': 'json',
      });
      expect((gold['output'] as String), isNot(contains('PRIVATE')));
      expect(gold['unresolved_disagreements'], 1);

      final goldCsv = await run('adjudicate', {
        'action': 'export-gold',
        'reviews': revA,
        'format': 'csv',
      });
      expect((goldCsv['output'] as String), contains('source_id,source_ref,target_id,target_ref'));
    },
  );

  test(
    'STUDY-03 & STUDY-05: research notebook headless replay/redaction and multi-evidence intertextuality network CLI/MCP',
    () async {
      Pack mk(
        String id,
        String text, {
        String? edition,
        String licence = 'CC0-1.0',
        String? biblTarget,
      }) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id.toUpperCase(),
            language: 'la',
            edition: edition,
            licence: Licence.parse(licence),
            attribution: 'Test',
            source: 'test',
          ),
        );
        b.passage('1.1');
        final ws = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        for (var i = 0; i < ws.length; i++) {
          b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
        }
        if (biblTarget != null && ws.isNotEmpty) {
          b.annotations.add(
            Annotation(teiStructureType, 0, ws.length, {'tag': 'bibl', 'corresp': biblTarget}),
          );
        }
        return Pack.open(b.build());
      }

      final lib = MemoryLibrary([
        mk('vul', 'in principio creavit deus caelum et terram', edition: '405'),
        mk(
          'aug',
          'in principio creavit deus caelum et terram',
          edition: '415',
          biblTarget: 'external_lost:3.2',
        ),
        mk(
          'nc_thom',
          'in principio creavit deus caelum et terram',
          edition: '1270',
          licence: 'CC-BY-NC-4.0',
        ),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{};
        for (final p in c.params) {
          if (args.containsKey(p.name)) {
            filled[p.name] = args[p.name];
          } else if (p.fallback != null) {
            filled[p.name] = p.fallback;
          }
        }
        return c.call(lib, filled);
      }

      // STUDY-03: init -> subcorpus -> headless replay -> to-script -> public markdown/bundle redaction
      final initNb = await run('notebook', {
        'action': 'init',
        'text': 'vul,aug,nc_thom',
        'title': 'Creation Reception',
      });
      final nbJson = (initNb['notebook'] as Map<Object?, Object?>).cast<String, Object?>();
      // Inject a private note cell & restricted passage cell to verify public redaction
      final cells = [
        ...((nbJson['cells'] as List).cast<Map<Object?, Object?>>()),
        {
          'id': 'p-nc',
          'kind': 'passage',
          'title': 'NC Passage',
          'content': 'RESTRICTED_NC_TEXT_BODY',
          'pack_id': 'nc_thom',
          'ref': '1.1',
          'citation': 'NC_THOM 1.1',
        },
        {
          'id': 'n-priv',
          'kind': 'note',
          'title': 'Private Draft',
          'content': 'SECRET_PRIVATE_NOTE',
          'is_private': true,
        },
      ];
      nbJson['cells'] = cells;

      final replayed = await run('notebook', {
        'action': 'replay',
        'text': 'vul,aug,nc_thom',
        'notebook': jsonEncode(nbJson),
        'format': 'markdown',
      });
      expect(replayed['executed_commands'], 1);
      expect(replayed['failed_commands'], 0);
      final md = replayed['output'] as String;
      expect(md, isNot(contains('SECRET_PRIVATE_NOTE')));
      expect(md, isNot(contains('RESTRICTED_NC_TEXT_BODY')));
      expect(md, contains('Restricted text omitted from public export'));
      expect(md, contains('Methods Appendix'));

      final subRes = await run('notebook', {
        'action': 'subcorpus',
        'text': 'vul,aug,nc_thom',
        'notebook': jsonEncode(nbJson),
        'name': 'deus_corpus',
        'query': 'deus',
      });
      final subs = ((subRes['notebook'] as Map<Object?, Object?>)['subcorpora'] as List)
          .cast<Map<Object?, Object?>>();
      expect(subs.single['name'], 'deus_corpus');
      expect(subs.single['included_hits'], 3);

      final scriptRes = await run('notebook', {
        'action': 'to-script',
        'notebook': jsonEncode(nbJson),
        'format': 'folio',
      });
      expect(scriptRes['output'] as String, contains('# @notebook'));
      expect(scriptRes['output'] as String, isNot(contains('SECRET_PRIVATE_NOTE')));

      // STUDY-05: intertext-network separating explicit/lexical/reviewed + unmatched bridges + CSV/GraphML
      const revCsv =
          'span_id,reviewer,verdict,source_id,source_ref,target_id,target_ref\n'
          's1,alice,confirmed,aug,1.1,nc_thom,1.1\n'
          's1,bob,confirmed,aug,1.1,nc_thom,1.1\n';
      final net = await run('intertext-network', {
        'text': 'vul,aug,nc_thom',
        'mode': 'verbatim',
        'common_source': 'vul',
        'reviews': revCsv,
        'format': 'graphml',
      });
      final evCounts = (net['evidence_counts'] as Map<Object?, Object?>);
      expect(evCounts['explicitCitation'], 1);
      expect((evCounts['lexical'] as int? ?? 0), greaterThanOrEqualTo(1));
      expect(evCounts['reviewed'], 1);
      expect(net['unmatched_bridge_count'], 1);
      expect(net['output'] as String, contains('<graphml'));
      expect(net['output'] as String, contains('g_filter'));

      final netCsv = await run('intertext-network', {
        'text': 'vul,aug,nc_thom',
        'evidence': 'reviewed,explicitCitation',
        'reviews': revCsv,
        'format': 'csv',
      });
      final csvText = netCsv['output'] as String;
      expect(csvText, contains('# filter='));
      expect(csvText, contains('reviewed'));
      expect(csvText, isNot(contains(',lexical,')));
    },
  );

  test(
    'STUDY-07: folio hypotheses ranks suggestions with BH-FDR, blocks restricted AI assistance & evaluates Precision@K',
    () async {
      Pack mk(String id, String text, {String? edition, String licence = 'CC0-1.0'}) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id.toUpperCase(),
            language: 'la',
            edition: edition,
            licence: Licence.parse(licence),
            attribution: 'Test',
            source: 'test',
          ),
        );
        b.passage('1.1');
        final ws = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        for (var i = 0; i < ws.length; i++) {
          b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
        }
        return Pack.open(b.build());
      }

      final lib = MemoryLibrary([
        mk(
          'schol',
          'ratio ratio ratio ratio ratio intellectus gratia fides spiritus caritas pax',
          edition: '1320',
        ),
        mk(
          'patr',
          'deus deus deus deus gratia fides spiritus caritas pax bellum gladius',
          edition: '410',
        ),
        mk('nc_ref', 'deus deus deus pax bellum gladius', edition: '450', licence: 'CC-BY-NC-4.0'),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{};
        for (final p in c.params) {
          if (args.containsKey(p.name)) {
            filled[p.name] = args[p.name];
          } else if (p.fallback != null) {
            filled[p.name] = p.fallback;
          }
        }
        return c.call(lib, filled);
      }

      final res = await run('hypotheses', {
        'text': 'schol',
        'reference': 'patr',
        'fdr_alpha': '0.10',
        'assistant_model': 'audit-v1',
        'gold_keys': 'construction:auto:ratio',
        'format': 'markdown',
      });
      expect(res['human_review_required'], isTrue);
      expect((res['model_assistance'] as Map<Object?, Object?>)['permitted'], isTrue);
      expect((res['budget_evaluation'] as Map<Object?, Object?>)['map'] as num, greaterThan(0));
      expect(res['output'] as String, contains('Human Review Required'));
      expect(res['output'] as String, contains('Hypothesis Review-Budget Evaluation'));

      // Fail-closed on restricted NC reference pack
      final blocked = await run('hypotheses', {
        'text': 'schol',
        'reference': 'nc_ref',
        'assistant_model': 'audit-v1',
      });
      expect((blocked['model_assistance'] as Map<Object?, Object?>)['permitted'], isFalse);
    },
  );

  test(
    'DH-55: folio topic-model runs deterministic LDA and NMF with Markdown, CSV, R & Python exports',
    () async {
      Pack mk(String id, String title, List<(String, String)> passages) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: title,
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        for (final (ref, text) in passages) {
          b.passage(ref);
          final ws = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
          for (var i = 0; i < ws.length; i++) {
            b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
          }
        }
        return Pack.open(b.build());
      }

      final lib = MemoryLibrary([
        mk('meta', 'Metaphysics (1250)', [
          ('1.1', 'essentia substantia forma materia actus potentia causa prima'),
          ('1.2', 'forma substantia materia actus potentia essentia causa'),
          ('1.3', 'actus potentia essentia substantia forma materia'),
        ]),
        mk('ethics', 'Ethics (1450)', [
          ('1.1', 'virtus iustitia prudentia temperantia fortitudo civitas lex'),
          ('1.2', 'iustitia lex civitas virtus prudentia temperantia'),
          ('1.3', 'prudentia fortitudo virtus iustitia civitas lex'),
        ]),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{
          for (final p in c.params)
            if (args.containsKey(p.name))
              p.name: args[p.name]
            else if (p.fallback != null)
              p.name: p.fallback,
        };
        return c.call(lib, filled);
      }

      final lda = await run('topic-model', {
        'text': 'meta,ethics',
        'algorithm': 'lda',
        'topics': 2,
        'unit': 'passage',
        'iterations': 50,
        'seed': 7,
        'format': 'markdown',
      });
      expect(lda['topic_count'], 2);
      expect((lda['topics'] as List).length, 2);
      expect((lda['diachronic_bins'] as List).length, 2);
      expect(lda['output'] as String, contains('Topic Model (LDA, K=2'));

      final nmfR = await run('topic-model', {
        'text': 'meta,ethics',
        'algorithm': 'nmf',
        'topics': 2,
        'unit': 'passage',
        'iterations': 40,
        'format': 'r',
      });
      expect(nmfR['algorithm'], 'nmf');
      expect(nmfR['output'] as String, contains('pivot_longer'));
    },
  );

  test(
    'DH-56: folio authorship runs Craig’s Zeta, General Impostors & Bootstrap Consensus',
    () async {
      Pack styled(String id, List<String> markers) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id,
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'test',
          ),
        );
        for (var p = 1; p <= 3; p++) {
          b.passage('1.$p');
          final ws = [...markers, 'rex', 'urbs', 'homo', 'dies', 'nox', 'via', ...markers];
          for (var i = 0; i < ws.length; i++) {
            b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
          }
        }
        return Pack.open(b.build());
      }

      const aM = ['igitur', 'quoniam', 'scilicet', 'videlicet', 'item', 'praeterea'];
      const bM = ['namque', 'quippe', 'veluti', 'atque', 'etenim', 'proinde'];
      const cM = ['sane', 'porro', 'verum', 'nimirum', 'profecto', 'nempe'];

      final lib = MemoryLibrary([
        styled('disp', aM),
        styled('a1', aM),
        styled('b1', bM),
        styled('c1', cM),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{
          for (final p in c.params)
            if (args.containsKey(p.name))
              p.name: args[p.name]
            else if (p.fallback != null)
              p.name: p.fallback,
        };
        return c.call(lib, filled);
      }

      final zeta = await run('authorship', {
        'mode': 'zeta',
        'target': 'a1',
        'candidates': 'b1',
        'slice_tokens': 12,
        'format': 'markdown',
      });
      expect((zeta['preferred'] as List), isNotEmpty);
      expect(zeta['output'] as String, contains('Craig’s Zeta'));

      final imp = await run('authorship', {
        'mode': 'impostors',
        'target': 'disp',
        'candidates': 'a1',
        'impostors': 'b1,c1',
        'mfw': 30,
        'iterations': 60,
        'seed': 42,
      });
      expect(imp['score'] as num, greaterThanOrEqualTo(0.8));
      expect(imp['verdict'], 'likelySameAuthor');

      final cons = await run('authorship', {
        'mode': 'consensus',
        'target': 'disp',
        'candidates': 'AuthorA=a1,AuthorB=b1,AuthorC=c1',
        'mfw_bands': '10,20,30',
        'iterations': 25,
        'format': 'csv',
      });
      expect(((cons['candidates'] as List).first as Map)['author'], 'AuthorA');
      expect(cons['output'] as String, contains('AuthorA'));
    },
  );

  test(
    'DH-57: folio grammar-profile computes UPOS/morph entropy, MDD/NDD, valency frames & comparative syntactic keyness',
    () async {
      PackInfo mkInfo(String id, String title) => PackInfo(
        id: id,
        title: title,
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
      );
      const schol = '''
# sent_id = 1.1
1\tRatio\tratio\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t2\tnsubj:pass\t_\t_
2\tdicitur\tdico\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t0\troot\t_\t_
3\tquod\tquod\tSCONJ\t_\t_\t5\tmark\t_\t_
4\tveritas\tveritas\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t5\tnsubj:pass\t_\t_
5\tcognoscitur\tcognosco\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t2\tccomp\t_\t_
''';
      const classLat = '''
# sent_id = 1.1
1\tRex\trex\tNOUN\t_\tCase=Nom|Gender=Masc|Number=Sing\t3\tnsubj\t_\t_
2\turbem\turbs\tNOUN\t_\tCase=Acc|Gender=Fem|Number=Sing\t3\tobj\t_\t_
3\tvidit\tvideo\tVERB\t_\tMood=Ind|Tense=Past|VerbForm=Fin|Voice=Act\t0\troot\t_\t_
''';
      final bPlain = PackBuilder(mkInfo('plain', 'Plain'));
      bPlain.passage('1.1');
      bPlain.token('verbum', after: '');

      final lib = MemoryLibrary([
        Pack.open(parseConllu(schol, mkInfo('schol', 'Scholastic')).build()),
        Pack.open(parseConllu(classLat, mkInfo('class', 'Classical')).build()),
        Pack.open(bPlain.build()),
      ]);

      Future<Map<String, Object?>> run(String name, Map<String, Object?> args) async {
        final c = commands.firstWhere((cmd) => cmd.name == name);
        final filled = <String, Object?>{
          for (final p in c.params)
            if (args.containsKey(p.name))
              p.name: args[p.name]
            else if (p.fallback != null)
              p.name: p.fallback,
        };
        return c.call(lib, filled);
      }

      final prof = await run('grammar-profile', {
        'text': 'schol',
        'reference': 'class',
        'format': 'markdown',
      });
      final syn = prof['syntax'] as Map<Object?, Object?>;
      expect(syn['mdd'], closeTo(1.75, 1e-4));
      expect((prof['valency_frames'] as List), isNotEmpty);
      expect((prof['contrasts'] as List), isNotEmpty);
      expect(prof['output'] as String, contains('Comparative Syntactic Keyness'));

      final plainRes = await run('grammar-profile', {'text': 'plain'});
      expect(plainRes['syntax'], isNull);
      expect((plainRes['warnings'] as List), isNotEmpty);
    },
  );
}
