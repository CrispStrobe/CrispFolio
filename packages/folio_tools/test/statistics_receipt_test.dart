import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(String id, String text) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed example',
      source: 'test',
    ),
  )..passage('1');
  for (final word in text.split(' ')) {
    b.token(word);
  }
  return Pack.open(b.build());
}

void main() {
  final target = _pack('target', 'the light and truth the light');
  final reference = _pack('reference', 'the night and truth');
  final library = MemoryLibrary([target, reference]);
  Future<Json> run(String name, Json args, [MemoryLibrary? lib]) =>
      commands.singleWhere((c) => c.name == name).call(lib ?? library, args);
  test('textometry exports the exact token-context and dispersion populations', () async {
    final query = Query.parse('light');
    final hits = query.run(target);
    final expected = collocationContextJson(
      collocationContextFromHits({target: hits}, minFreq: 1, limit: 25),
    );
    final result = await run('textometry', {
      'text': 'target',
      'query': 'light',
      'min_freq': 1,
      'limit': 25,
    });
    final rows = expected.remove('rows');
    expect(result['collocations'], rows);
    expect(result['collocation_population'], expected);
    expect(result['dispersion'], dispersionJson(computeDispersion(target, hits)));
    expect((result['collocations'] as List).cast<Json>().map((r) => r['word']), contains('and'));
    final defaults = await run('textometry', {'text': 'target', 'query': 'light'});
    expect(
      (defaults['collocations'] as List).cast<Json>().map((r) => r['word']),
      isNot(contains('and')),
    );
  });

  test(
    'keyness automatic reference excludes target; exact input digests and terms recorded',
    () async {
      final result = await run('keyness', {
        'text': 'target',
        'reference': 'all',
        'unit': 'word',
        'exclude_terms': 'the,and',
      });
      final receipt = result['methods_receipt'] as Json;
      expect(receipt['schema'], 'folio.statistics-receipt');
      expect(receipt['exclude_terms'], ['and', 'the']);
      final inputs = receipt['inputs'] as Json;
      final targets = (inputs['target'] as List).cast<Json>();
      final refs = (inputs['reference'] as List).cast<Json>();
      expect(targets.single['sha256'], sha256Hex(target.bytes));
      expect(refs.single['sha256'], sha256Hex(reference.bytes));
      expect((receipt['effective_selection'] as Json)['overlapping_pack_ids'], isEmpty);
      await expectLater(
        run('keyness', {'text': 'target', 'reference': 'all'}, MemoryLibrary([target])),
        throwsA(isA<UserError>()),
      );
    },
  );

  test('matrix CSV stays machine-readable and JSON retains its methods receipt', () async {
    final result = await run('matrix', {
      'text': 'target,reference',
      'unit': 'word',
      'format': 'csv',
      'exclude_terms': 'the',
      'max_docs': 1,
    });
    final receipt = result['methods_receipt'] as Json;
    expect(receipt['exclude_terms'], ['the']);
    expect((receipt['settings'] as Json)['max_docs'], 1);
    expect(receipt['effective_selection'], result['feature_selection']);
    expect((result['output'] as String).split('\n').first, startsWith('doc_id,tokens,'));
  });

  test(
    'scoped textometry returns only selected richness, collocations, dispersion and CA',
    () async {
      final builder = PackBuilder(
        PackInfo(
          id: 'parts',
          title: 'Parts',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Constructed example',
          source: 'test',
        ),
      )..passage('1.1');
      for (final word in ['anchor', 'left', 'anchor', 'left', 'outside']) {
        builder.token(word);
      }
      builder.passage('2.1');
      for (final word in ['anchor', 'right', 'anchor', 'right', 'outside']) {
        builder.token(word);
      }
      builder.annotations
        ..add(Annotation(teiStructureType, 0, 4, {'tag': 'quote'}))
        ..add(Annotation(teiStructureType, 5, 9, {'tag': 'quote'}));
      final lib = MemoryLibrary([Pack.open(builder.build())]);
      final result = await run('textometry', {
        'text': 'parts',
        'structure': 'quote',
        'query': 'anchor',
        'ca': 'yes',
      }, lib);
      expect((result['richness'] as Json)['tokens'], 8);
      final dispersion = result['dispersion'] as Json;
      expect(dispersion['matches'], 4);
      expect(dispersion['eligible_tokens'], 8);
      final rows = (result['collocations'] as List).cast<Json>();
      expect(rows.map((r) => r['word']), isNot(contains('outside')));
      expect(rows.map((r) => r['word']), containsAll(['left', 'right']));
      expect(result['collocation_opportunity'], 'token-context');
      expect(result['collocation_population'], {
        'query_matches': 4,
        'excluded_node_tokens': 4,
        'eligible_tokens': 4,
        'context_tokens': 4,
        'background_tokens': 0,
      });
      for (final row in rows) {
        expect(row['contingency'], {
          'near_term': 2,
          'near_other': 2,
          'far_term': 0,
          'far_other': 0,
        });
        expect(row['ll'], 0);
      }
      final legacy = await run('textometry', {
        'text': 'parts',
        'structure': 'quote',
        'query': 'anchor',
        'opportunity': 'legacy-window',
      }, lib);
      expect(legacy['collocation_opportunity'], 'legacy-window');
      expect(legacy['collocation_population'], isNull);
      expect(
        (legacy['collocations'] as List).cast<Json>().every((r) => !r.containsKey('contingency')),
        isTrue,
      );

      final ca = result['correspondence_analysis'] as Json;
      expect((ca['columns'] as Json).keys, unorderedEquals(['anchor', 'left', 'right']));
      final population = ca['population'] as Json;
      expect(population['source_rows'], 2);
      expect(population['retained_rows'], ['1', '2']);
      expect(population['input_tokens'], 8);
      expect(population['retained_tokens'], 8);
      final limited = await run('textometry', {
        'text': 'parts',
        'structure': 'quote',
        'ca': 'yes',
        'ca_max_rows': 1,
        'ca_max_columns': 2,
      }, lib);
      final limitedCa = limited['correspondence_analysis'] as Json;
      final limitedPopulation = limitedCa['population'] as Json;
      expect(limitedPopulation['source_rows'], 2);
      expect(limitedPopulation['retained_rows'], ['1']);
      expect(limitedCa['rows'], isEmpty);

      final receipt = result['methods_receipt'] as Json;
      expect(receipt['effective_selection'], {'parts': 8});

      final one = await run('textometry', {'text': 'parts', 'part': '1.1', 'query': 'anchor'}, lib);
      expect((one['richness'] as Json)['tokens'], 5);
      expect((one['dispersion'] as Json)['matches'], 2);

      final empty = await run('textometry', {
        'text': 'target',
        'structure': 'quote',
        'query': 'light',
        'ca': 'yes',
      });
      expect((empty['dispersion'] as Json)['matches'], 0);
      expect((empty['dispersion'] as Json)['eligible_tokens'], 0);
      expect(empty['collocations'], isEmpty);
      expect((empty['correspondence_analysis'] as Json)['rows'], isEmpty);

      final sketch = await run('sketch', {
        'text': 'parts',
        'word': 'anchor',
        'structure': 'quote',
        'network': 'yes',
      }, lib);
      expect((sketch['network'] as Json)['nodes'], isNot(contains('outside')));

      final filtered = await run('textometry', {
        'text': 'target',
        'query': 'light',
        'exclude_terms': 'the',
      });
      expect((filtered['methods_receipt'] as Json)['exclude_terms'], ['the']);
    },
  );

  test('unfiltered stylometry and concordance explicitly retain unfiltered policy', () async {
    final concordance = await run('concordance', {'text': 'target', 'query': 'light'});
    expect((concordance['methods_receipt'] as Json)['selection'], 'unfiltered');
    final ngrams = await run('ngrams', {'text': 'target', 'n': 2, 'min_freq': 1});
    expect((ngrams['methods_receipt'] as Json)['exclude_terms'], isEmpty);
  });
}
