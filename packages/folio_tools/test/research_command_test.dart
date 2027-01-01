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
}
