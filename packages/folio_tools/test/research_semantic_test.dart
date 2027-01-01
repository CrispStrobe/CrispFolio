import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/research_semantic.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

/// No model is installed. Downloading, encoding or writing would fail the test.
class _Stored extends MemoryLibrary implements MeaningLibrary {
  _Stored(super.packs);

  final rows = <String, Uint8List>{};

  void prepare(Pack pack, List<List<double>> vectors) {
    final index = MeaningIndex(pack, 'meaning');
    for (final vector in vectors) {
      index.add(Float32List.fromList(vector));
    }
    rows[pack.info.id] = index.bytes;
  }

  @override
  final installedModels = <String>{};

  @override
  Future<Uint8List?> readDirections(String text, String model) async =>
      model == 'meaning' ? rows[text] : null;

  @override
  Future<Encoder> encoder(MeaningSearchModel model) => throw StateError('Unexpected encoding');

  @override
  Future<Uint8List?> finishedDirections(Uri address) => throw StateError('Unexpected download');

  @override
  Future<void> writeDirections(String text, String model, Uint8List bytes) =>
      throw StateError('Unexpected write');
}

Pack _pack(String id, String language, List<String> passages, {bool mark = false}) {
  final info = PackInfo(
    id: id,
    title: id,
    language: language,
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
  );
  final builder = PackBuilder(info);
  for (final (p, text) in passages.indexed) {
    builder.passage('p$p');
    for (final token in text.split(' ')) {
      builder.token(token);
    }
  }
  if (mark) builder.annotations.add(Annotation('tei', 1, 2, {'tag': 'quote'}));
  return Pack.open(builder.build());
}

void main() {
  final target = _pack('t', 'grc', ['ἐν ἀρχῇ ἦν', 'δέ', 'ἐγένετο φῶς νῦν'], mark: true);
  final source = _pack('s', 'la', ['in principio erat', 'nunc lux facta']);
  final other = _pack('d', 'de', ['am Anfang war', 'da ward Licht']);
  const opposite = <List<double>>[
    [1, 0],
    [-1, 0],
  ];
  late _Stored library;
  setUp(() {
    library = _Stored([target, source, other])
      ..prepare(target, opposite)
      ..prepare(source, opposite)
      ..prepare(other, [
        [1, 1],
        [-1, -1],
      ]);
  });

  Future<List<Json>> scan({
    int offset = 0,
    int count = 10,
    int neighbors = 1,
    int limit = 10,
    double minCosine = 0.6,
    String marking = 'all',
  }) => researchSemantic(
    library,
    target,
    [other, target, source],
    model: 'meaning',
    offset: offset,
    count: count,
    neighbors: neighbors,
    minCosine: minCosine,
    limit: limit,
    marking: marking,
  );

  test('global neighbors, centred cosine and marking before final limit', () async {
    final rows = await scan();
    expect(rows.map((r) => r['source_id']), ['s', 's']);
    expect(rows.map((r) => r['target_ref']), ['p0', 'p2']);
    expect(rows.first['tier'], 'paraphrase');
    expect(rows.first['marking'], 'marked');
    expect(rows.first['score'], closeTo(1, 1e-6));
    expect(rows.first['aligned_tokens'], isNull);
    expect(rows.first['identity'], isNull);
    final single = (await scan(marking: 'unmarked', limit: 1)).single;
    expect(single['target_text'], 'ἐγένετο φῶς νῦν');
    expect(single['source_text'], 'nunc lux facta');
    expect(single['target_start'], 4);
    expect(single['target_end'], 7);
    expect(single['source_start'], 3);
    expect(single['source_end'], 6);
  });

  test('offset refers to original passages and cosine threshold prunes neighbors', () async {
    final rows = await scan(offset: 2, neighbors: 2);
    expect(rows.map((r) => r['source_id']), ['s', 'd']);
    expect(rows.last['score'], closeTo(0.707107, 1e-5));
    expect(await scan(offset: 2, neighbors: 2, minCosine: 0.8), hasLength(1));
    await expectLater(scan(offset: 1, count: 1), throwsA(isA<UserError>()));
    await expectLater(scan(count: 1001), throwsA(isA<UserError>()));
    await expectLater(scan(offset: 3), throwsA(isA<UserError>()));
  });

  test('the recipe command exposes the same semantic review rows', () async {
    final result = await researchCommand(library, {
      'recipe':
          '{"version":1,"text":"t","reference":"s,d","steps":['
          '{"op":"semantic","marking":"marked","neighbors":1}]}',
    });
    final tables = result['tables'] as Map<String, List<Json>>;
    final row = tables['semantic']!.single;
    expect(row['review_key'], (await scan(marking: 'marked')).single['review_key']);
    expect(row['status'], 'candidate');
    expect(row['note'], '');
  });

  test('missing, incomplete and incompatible indexes fail without preparation', () async {
    library.rows.remove('s');
    await expectLater(scan(), throwsA(isA<UserError>()));
    library.prepare(source, [opposite.first]);
    await expectLater(scan(), throwsA(isA<UserError>()));
    library.prepare(source, [
      [1, 0, 0],
      [-1, 0, 0],
    ]);
    await expectLater(scan(), throwsA(isA<UserError>()));
  });
}
