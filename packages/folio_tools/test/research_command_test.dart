import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(String id, {String last = 'hodie', String revision = 'v1'}) {
  final info = PackInfo(
    id: id,
    title: id,
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
    revision: revision,
  );
  final builder = PackBuilder(info)
    ..passage('1.1')
    ..token('Amatur', layers: {'lemma': 'amo', 'pos': 'VERB', 'morph': 'Tense=Pres|Voice=Pass'})
    ..token('a', layers: {'lemma': 'a', 'pos': 'ADP'})
    ..token('matre', layers: {'lemma': 'mater', 'pos': 'NOUN'})
    ..token('puer', layers: {'lemma': 'puer', 'pos': 'NOUN'})
    ..token('qui', layers: {'lemma': 'qui', 'pos': 'PRON'})
    ..token('historias', layers: {'lemma': 'historia', 'pos': 'NOUN'})
    ..token('narrat', layers: {'lemma': 'narro', 'pos': 'VERB', 'morph': 'Voice=Act'})
    ..token(last, layers: {'lemma': last, 'pos': 'ADV'});
  return Pack.open(builder.build());
}

const _kwic = {'op': 'kwic', 'query': '[pos="VERB" & morph="Voice=Pass"] [pos="ADP" & lemma="a"]'};
const _tags = {'op': 'features', 'layer': 'pos', 'unit': 'passage', 'id': 'tags'};
const _reuse = {
  'op': 'reuse',
  'mode': 'verbatim',
  'feature': 'surface',
  'marking': 'all',
  'limit': 10,
};
const _study = <String, Object?>{
  'version': 1,
  'text': 'a',
  'reference': 'b',
  'steps': [
    {'op': 'coverage'},
    _tags,
    {'op': 'keyness', 'layer': 'pos'},
    _kwic,
  ],
};

List<Json> _rows(Json result, String table) =>
    ((result['tables'] as Json)[table] as List<Object?>).cast<Json>();

void main() {
  late MemoryLibrary library;
  setUp(() {
    library = MemoryLibrary([_pack('a'), _pack('b')]);
  });

  Future<Json> run(Json recipe, {String? table}) =>
      researchCommand(library, {'recipe': jsonEncode(recipe), 'table': ?table});

  test('lexical exclusions are explicit, replayable and do not change retained counts', () async {
    final study = {
      ..._study,
      'steps': [
        {'op': 'features', 'id': 'all', 'layer': 'lemma'},
        {
          'op': 'features',
          'id': 'filtered',
          'layer': 'lemma',
          'exclude_terms': ['qui', 'A', 'qui'],
        },
        {
          'op': 'keyness',
          'layer': 'surface',
          'exclude_terms': ['a'],
        },
      ],
    };
    final result = await run(study);
    final filtered = _rows(result, 'filtered');
    expect(
      filtered,
      _rows(result, 'all').where((row) => !['a', 'qui'].contains(row['value'])).toList(),
    );
    expect(filtered.every((row) => row['observed'] == 8), isTrue);
    expect(_rows(result, 'keyness').any((row) => row['value'] == 'a'), isFalse);
    expect((await run(result['recipe'] as Json))['tables'], result['tables']);
    expect(researchMethods(result), contains('Lexical candidate exclusions: A, qui.'));
    await expectLater(
      run({
        ..._study,
        'steps': [
          {
            'op': 'features',
            'layer': 'pos',
            'exclude_terms': ['a'],
          },
        ],
      }),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      run({
        ..._study,
        'steps': [
          {'op': 'features', 'layer': 'lemma', 'exclude_terms': 'a'},
        ],
      }),
      throwsA(isA<UserError>()),
    );
  });

  test('checks distinguish mismatches, missing cells and ambiguous rows', () async {
    const column = {'table': 'tags', 'column': 'count'};
    const nouns = {'value': 'NOUN'};
    const absent = {'value': 'SYMBOL'};
    final study = {
      ..._study,
      'checks': [
        {...column, 'id': 'right', 'where': nouns, 'equals': 3.01, 'tolerance': 0.02},
        {...column, 'id': 'wrong', 'where': nouns, 'equals': 4},
        {...column, 'id': 'types', 'where': nouns, 'equals': '3'},
        {...column, 'id': 'missing', 'where': absent, 'equals': null},
        {...column, 'id': 'many', 'equals': null},
        {'id': 'none', 'table': 'tags', 'where': absent, 'rows': 0},
      ],
    };
    final report = await run(study, table: 'checks');
    final rows = _rows(report, 'checks');
    expect(report['check_summary'], {'total': 6, 'passed': 2});
    expect(rows[1]['actual'], 3);
    expect(rows[1]['reason'], 'mismatch');
    expect(rows[3]['reason'], 'expected_one_row');
    expect(rows[3]['matches'], 0);
    expect(rows[4]['actual'], isNull);
    expect(rows[4]['matches'], greaterThan(1));
    expect(rows.last['passed'], isTrue);
    expect(researchCommand.show(report), contains('wrong,false,tags,count,4,3'));
    expect((await run(report['recipe'] as Json))['tables'], report['tables']);
    await expectLater(
      researchCommand(library, {'recipe': jsonEncode(study), 'format': 'verify'}),
      throwsA(isA<UserError>().having((e) => e.message, 'failed IDs', contains('wrong, types'))),
    );
    final script = researchScript(report, 'checks');
    final output = await FolioScriptSession(library).run('$script | count');
    expect(output.single.text, '6 rows');
  });

  test('empty results cannot silently pass filtered checks', () async {
    const count = {'table': 'kwic', 'rows': 0};
    final report = await run({
      ..._study,
      'steps': [
        {'op': 'kwic', 'query': 'absentword'},
      ],
      'checks': [
        {...count, 'id': 'empty'},
        {
          ...count,
          'id': 'filtered',
          'where': {'ref': '1.1'},
        },
      ],
    });
    final rows = _rows(report, 'checks');
    expect(rows.first['passed'], isTrue);
    expect(rows.last['reason'], 'empty_table');
    expect(rows.last['passed'], isFalse);
  });

  test('malformed expectations and absent verification rules fail explicitly', () async {
    const check = {'id': 'rows', 'table': 'tags', 'rows': 1};
    const cell = {'id': 'verbs', 'table': 'tags', 'column': 'count', 'equals': 2};
    final rejected = throwsA(isA<UserError>());
    for (final bad in <Object?>[
      null,
      [],
      [check, check],
      List.filled(257, check),
      for (final c in [
        {...check, 'table': 'typo'},
        {...check, 'rows': -1},
        {...check, 'equals': 1},
        {...check, 'tolerance': 1},
        {...cell, 'tolerance': -1},
        {...cell, 'column': 'typo'},
        {...cell, 'extra': true},
        {...cell, 'column': 'note'},
        {
          ...check,
          'where': {'typo': 0},
        },
      ])
        [c],
    ]) {
      await expectLater(run({..._study, 'checks': bad}), rejected);
    }
    await expectLater(
      researchCommand(library, {'recipe': jsonEncode(_study), 'format': 'verify'}),
      rejected,
    );
    final legacy = {
      ..._study,
      'steps': [
        {..._tags, 'id': 'checks'},
      ],
    };
    expect((await run(legacy)).containsKey('check_summary'), isFalse);
    await expectLater(
      run({
        ...legacy,
        'checks': [check],
      }),
      rejected,
    );
  });

  test('the registered research command rejects malformed or ambiguous recipes', () async {
    expect(commands.singleWhere((c) => c.name == 'research'), same(researchCommand));
    expect(researchCommand.stores, isFalse);
    final rejected = throwsA(isA<UserError>());
    await expectLater(researchCommand(library, {'recipe': '{'}), rejected);
    for (final recipe in <Json>[
      {..._study, 'version': 2},
      {..._study, 'unexpected': true},
      {..._study, 'reference': 'a'},
      {..._study, 'steps': <Json>[]},
      {
        'version': 1,
        'text': 'a',
        'steps': [_reuse],
      },
      {..._study, 'steps': List.filled(33, _tags)},
      {
        ..._study,
        'steps': ['coverage'],
      },
      {
        ..._study,
        'steps': [_tags, _tags],
      },
      for (final step in <Json>[
        {'op': 'unknown'},
        {..._tags, 'id': 'bad name'},
        {..._tags, 'layers': 'lemma'},
        {..._tags, 'unit': 'verse'},
        {..._kwic, 'query': '[xpos="absent"]'},
        {..._kwic, 'window': 0},
        {..._reuse, 'limit': '10'},
        {..._reuse, 'marking': 'certain'},
        {..._reuse, 'mode': 'paraphrase'},
        {..._reuse, 'band_width': 0},
        {
          ..._reuse,
          'common_source_ids': ['missing'],
        },
      ])
        {
          ..._study,
          'steps': [step],
        },
      for (final review in <Json>[
        {'status': 'proven'},
        {'status': 'supported', 'note': 3},
        {'status': 'candidate', 'other': true},
      ])
        {
          ..._study,
          'reviews': {'k': review},
        },
    ]) {
      await expectLater(run(recipe), rejected, reason: jsonEncode(recipe));
    }
    await expectLater(run(_study, table: 'missing'), rejected);
  });

  test('CQL, coverage, features and reference results survive a pinned JSON replay', () async {
    final first = await run(_study);
    final report = jsonDecode(researchCommand.show(first)) as Json;
    final inputs = (report['inputs'] as List<Object?>).cast<Json>();
    expect(inputs.map((i) => i['role']), ['target', 'reference']);
    expect(inputs.map((i) => i['id']), ['a', 'b']);
    final recipe = report['recipe'] as Json;
    final pins = recipe['pins'] as Json;
    for (final input in inputs) {
      expect(input['sha256'], matches(RegExp(r'^[a-f0-9]{64}$')));
      expect(pins[input['id'] as String], input['sha256']);
    }
    final pos = _rows(report, 'coverage').singleWhere((r) => r['layer'] == 'pos');
    expect(pos['observed'], 8);
    final nouns = _rows(report, 'tags').singleWhere((r) => r['value'] == 'NOUN');
    expect(nouns['ref'], '1.1');
    expect(nouns['count'], 3);
    final verbs = _rows(report, 'keyness').singleWhere((r) => r['value'] == 'VERB');
    expect(verbs['reference_count'], 2);
    expect(verbs['signed_g2'], 0);
    final hit = _rows(report, 'kwic').single;
    expect(hit['ref'], '1.1');
    expect(hit['node'], 'Amatur a');
    expect((await run(recipe))['tables'], report['tables']);

    // Keep id and revision unchanged while replacing just the contents.
    await library.store(_pack('b', last: 'heri').bytes);
    await expectLater(
      run(recipe),
      throwsA(isA<UserError>().having((e) => e.message, 'message', contains('pinned'))),
    );
  });

  test('lexical steps use the chosen layer and label positional sketch evidence', () async {
    final result = await run({
      'version': 1,
      'text': 'a',
      'steps': [
        {'op': 'richness', 'layer': 'lemma', 'window': 4},
        {'op': 'ngrams', 'layer': 'lemma', 'n': 2, 'min_freq': 1},
        {'op': 'collocations', 'query': 'lemma:amo', 'window': 1, 'min_freq': 1},
        {'op': 'sketch', 'word': 'amo'},
      ],
    });
    final richness = _rows(result, 'richness').single;
    expect(richness['tokens'], 8);
    expect(richness['ttr'], 1.0);
    expect(richness['mattr'], 1.0);
    expect(_rows(result, 'ngrams').map((r) => r['ngram']), contains('amo a'));
    expect(_rows(result, 'collocations').single['word'], 'a');
    final sketch = _rows(result, 'sketch').single;
    expect(sketch['basis'], 'position');
    expect(sketch['word'], 'a');
  });

  test('only the selected table is printed in CSV and fields are escaped losslessly', () async {
    final result = await run(_study, table: 'tags');
    final csv = researchCommand.show(result);
    expect(csv, researchCsv(_rows(result, 'tags')));
    expect(csv, contains('\r\na,passage,1.1,pos,NOUN,3,'));
    expect(csv, isNot(contains('signed_g2')));
    expect(
      researchCsv([
        {'name': 'λόγος, "word"', 'note': 'first\r\nsecond', 'empty': null},
      ]),
      'name,note,empty\r\n"λόγος, ""word""","first\r\nsecond",',
    );
    expect(researchCsv([]), isEmpty);
  });

  test('a grammar count opens a pinned concordance on the selected side', () async {
    final result = await run({
      ..._study,
      'steps': [
        {'op': 'keyness', 'layer': 'morph:Voice'},
      ],
    });
    final row = _rows(result, 'keyness').singleWhere((r) => r['value'] == 'Pass');
    final session = FolioScriptSession(library);
    for (final field in ['count', 'reference_count']) {
      final script = researchExamples(result, 'keyness', row, field)!;
      final step = (await session.run(script)).single;
      expect(step.error, isNull);
      expect(step.rows.single['node'], 'Amatur');
      expect(step.passageLinks.single.textId, field == 'count' ? 'a' : 'b');
    }
    expect(researchExamples(result, 'keyness', row, 'log2_ratio'), isNull);
  });

  test('count links preserve multi-valued features and skip unannotated texts', () async {
    final tagged = PackBuilder(_pack('cases').info)
      ..passage('1')
      ..token('puerum', layers: {'morph': 'Case=Acc'})
      ..token('bellum', layers: {'morph': 'Case=Acc,Nom'})
      ..token('matrem', layers: {'morph': 'Case=Acc'});
    final plain = PackBuilder(_pack('plain').info)
      ..passage('1')
      ..token('arma');
    await library.store(tagged.build());
    await library.store(plain.build());
    final result = await run({
      ..._study,
      'text': 'cases,plain',
      'steps': [
        {'op': 'keyness', 'layer': 'morph:Case'},
        {'op': 'examples', 'layer': 'morph:Case', 'value': 'Acc', 'limit': 1},
      ],
    });
    final preview = _rows(result, 'examples').single;
    expect(preview['node'], 'puerum');
    expect(preview['total_hits'], 2);
    final session = FolioScriptSession(library);
    final rows = _rows(result, 'keyness');
    expect(rows, hasLength(2));
    for (final row in rows) {
      final script = researchExamples(result, 'keyness', row, 'count')!;
      final output = (await session.run(script)).single;
      expect(output.error, isNull);
      expect(output.rows.length, row['count']);
      final nodes = output.rows.map((r) => r['node']);
      expect(nodes, row['value'] == 'Acc' ? ['puerum', 'matrem'] : ['bellum']);
    }
  });

  test('pinned tables can be piped and reviewed from the Workbench Console', () async {
    final study = {
      ..._study,
      'steps': [_kwic, _reuse],
    };
    final first = await run(study);
    final key = _rows(first, 'reuse').single['review_key'] as String;
    const note = r'''O'Brien | filter "x" == 'y'; $x \n # test''';
    final reviewed = await run({
      ...study,
      'reviews': {
        key: {'status': 'possible', 'note': note},
      },
    });
    final script = researchScript(reviewed, 'reuse');
    final session = FolioScriptSession(library);
    session.variables['x'] = 'substitution';
    final results = await session.run('\$hits = $script\n\$hits | count');
    expect(results.first.error, isNull);
    expect(results.first.rows.single['note'], note);
    expect(results.first.passageLinks.map((p) => p.textId), unorderedEquals(['a', 'b']));
    expect(results.last.text, '1 rows');
  });

  test('reviews follow the passage and become unmatched when its edition changes', () async {
    final study = {
      ..._study,
      'steps': [_reuse],
    };
    final initial = await run(study);
    final candidate = _rows(initial, 'reuse').single;
    expect(candidate['target_id'], 'a');
    expect(candidate['source_id'], 'b');
    expect(candidate['status'], 'candidate');
    expect(candidate['marking'], 'unknown');
    final key = candidate['review_key'] as String;
    const note = 'Cf. "locus", 1.1\nCheck apparatus';
    final reviews = {
      key: {'status': 'supported', 'note': note},
    };
    final pinned = initial['recipe'] as Json;
    final reviewed = await run({...pinned, 'reviews': reviews}, table: 'reuse');
    final row = _rows(reviewed, 'reuse').single;
    expect(row['status'], 'supported');
    expect(row['note'], note);
    expect(reviewed['unmatched_reviews'], isEmpty);
    expect(researchCommand.show(reviewed), contains('"Cf. ""locus"", 1.1\nCheck apparatus"'));

    // Explicitly rerun against the revised edition without the old input pins.
    await library.store(_pack('b', revision: 'v2').bytes);
    final revised = await run({...study, 'reviews': reviews});
    expect(revised['unmatched_reviews'], [key]);
    expect((revised['recipe'] as Json)['reviews'], reviews);
    final fresh = _rows(revised, 'reuse').single;
    expect(fresh['review_key'], isNot(key));
    expect(fresh['status'], 'candidate');
    expect(fresh['note'], isEmpty);
  });

  test(
    'graph_search and graph_aggregate work in reproducible research recipes, checks, methods, and study jobs',
    () async {
      final pb = PackBuilder(
        PackInfo(
          id: 'bhsa-study',
          title: 'Genesis Study Sample',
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
      gb.writeTo(pb);
      final graphPack = Pack.open(pb.build());
      final lib = MemoryLibrary([graphPack]);

      // Attach a separately licensed stand-off overlay to verify overlay provenance in recipes
      final ob = GraphOverlayBuilder(
        info: PackInfo(
          id: 'discourse-ov',
          title: 'Discourse Overlay',
          language: 'hbo',
          licence: Licence.parse('CC-BY-SA-4.0'),
          attribution: 'Overlay Team',
          source: 'local',
        ),
        baseId: 'bhsa-study',
        tokenCount: graphPack.tokenCount,
      );
      ob.graph.setNodeFeature('role', 0, 'predicate');
      await lib.saveOverlay('bhsa-study', ob.build());

      final recipe = <String, Object?>{
        'version': 1,
        'text': 'bhsa-study',
        'steps': [
          {
            'id': 'verbs',
            'op': 'graph_search',
            'query': 'c:clause\n  w:word role=predicate',
            'features': 'typ,lemma,role',
            'fmt': 'lex-orig-plain',
          },
          {
            'id': 'clause_x_sp',
            'op': 'graph_aggregate',
            'query': 'c:clause\n  w:word',
            'group_by': 'typ',
            'cross_by': 'sp',
            'node_index': 0,
            'cross_node_index': 1,
          },
        ],
        'checks': [
          {
            'id': 'verb-hit-count',
            'table': 'verbs',
            'where': {'pack': 'bhsa-study'},
            'column': 'total_matches',
            'equals': 1,
          },
          {
            'id': 'wayx-verb-cell',
            'table': 'clause_x_sp',
            'where': {'value': 'WayX', 'cross_value': 'verb'},
            'column': 'count',
            'equals': 1,
          },
        ],
      };

      final report = await researchCommand(lib, {'recipe': jsonEncode(recipe)});
      expect(report['check_summary'], {'total': 2, 'passed': 2});

      final verbRow = _rows(report, 'verbs').single;
      expect(verbRow['overlays'], 'discourse-ov[CC-BY-SA-4.0]');
      expect(verbRow['text'], 'ברא אלהים | ברא');
      expect(verbRow['lemma'], ' | ברא');
      expect(verbRow['role'], ' | predicate');

      final crossRows = _rows(report, 'clause_x_sp');
      expect(crossRows, hasLength(2));
      expect(crossRows.singleWhere((r) => r['cross_value'] == 'verb')['row_total'], 2);

      // Verify --format=verify succeeds and --format=methods describes both graph ops
      final verified = await researchCommand(lib, {
        'recipe': jsonEncode(recipe),
        'format': 'verify',
      });
      expect(verified['check_summary'], {'total': 2, 'passed': 2});
      final methods = researchCommand.show(
        await researchCommand(lib, {'recipe': jsonEncode(recipe), 'format': 'methods'}),
      );
      expect(methods, contains('Structural GraphQuery matches'));
      expect(methods, contains('2D cross-tabulations over structural GraphQuery matches'));

      // Verify studyJobCommand runs pack-separable graph_search / graph_aggregate steps cleanly
      final jobOut = await studyJobCommand(lib, {'action': 'run', 'recipe': jsonEncode(recipe)});
      expect(jobOut['status'], 'completed');
      final jobResult = await studyJobCommand(lib, {
        'action': 'result',
        'job_id': jobOut['job_id'],
      });
      expect(_rows(jobResult, 'verbs'), hasLength(1));
      expect(_rows(jobResult, 'clause_x_sp'), hasLength(2));
    },
  );
}
