import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(String id, String words) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed test',
      source: 'test',
    ),
  )..passage('1');
  for (final w in words.split(' ')) {
    b.token(w);
  }
  return Pack.open(b.build());
}

void main() {
  final target = _pack('target', 'the the light and truth the light and truth');
  final reference = _pack('reference', 'the the night and truth');
  final library = MemoryLibrary([target, reference]);
  Future<Json> run(String name, Json args) =>
      commands.singleWhere((c) => c.name == name).call(library, args);
  List<Json> rows(Json r, String key) => (r[key] as List).cast<Json>();
  const terms = 'the, and';
  test('standalone collocation/keyness/ngram filters preserve retained results', () async {
    final cases = [
      ('textometry', 'collocations', <String, Object?>{'text': 'target', 'query': 'light'}),
      (
        'keyness',
        'items',
        <String, Object?>{'text': 'target', 'reference': 'reference', 'unit': 'word'},
      ),
      ('ngrams', 'entries', <String, Object?>{'text': 'target', 'n': 2, 'min_freq': 1}),
    ];
    for (final (name, table, args) in cases) {
      final full = await run(name, args);
      final filtered = await run(name, {...args, 'exclude_terms': terms});
      expect(filtered['exclude_terms'], ['and', 'the']);
      final key = name == 'textometry'
          ? 'word'
          : name == 'keyness'
          ? 'term'
          : 'ngram';
      final expected = rows(full, table).where(
        (row) => !(row[key] as String).toLowerCase().split(' ').every(['and', 'the'].contains),
      );
      expect(rows(filtered, table), expected.toList());
      if (name == 'keyness') {
        expect(filtered['target_tokens'], full['target_tokens']);
        expect(filtered['reference_tokens'], full['reference_tokens']);
      }
      if (name == 'ngrams') expect(filtered['total_tokens'], full['total_tokens']);
      if (name == 'textometry') expect(filtered['richness'], full['richness']);
    }
  });
  test('matrix CLI exposes explicit term and document-frequency selection', () async {
    final matrix = await run('matrix', {
      'text': 'target,reference',
      'unit': 'word',
      'exclude_terms': terms,
      'max_docs': 1,
      'format': 'csv',
    });
    expect(matrix['features'], ['light', 'night']);
    expect(matrix['exclude_terms'], ['and', 'the']);
    expect((matrix['output'] as String).split('\n').first, 'doc_id,tokens,light,night');
    expect((matrix['feature_selection'] as Map)['population'], 2);
    await expectLater(
      run('matrix', {'text': 'target', 'exclude_terms': 'the and'}),
      throwsA(isA<UserError>()),
    );
  });
  test('topic CLI uses custom-only English folding and emits receipt', () async {
    final result = await run('topic-model', {
      'text': 'target,reference',
      'topics': 2,
      'unit': 'pack',
      'stopwords': 'no',
      'extra_stopwords': 'light',
      'min_length': 1,
      'min_df': 1,
      'max_df_ratio': '1',
      'iterations': 10,
      'format': 'json',
    });
    final receipt = result['preprocessing'] as Map;
    expect(receipt['effective_stopwords'], {
      'en': ['light'],
    });
    expect(receipt['input_pack_tokens'], 14);
    expect(result['total_tokens'], 12);
  });
}
