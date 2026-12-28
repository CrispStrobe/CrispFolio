import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, List<int> concepts) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      source: 'fixture',
      attribution: 'synthetic',
    ),
  );
  for (final (i, concept) in concepts.indexed) {
    b.passage('p$i');
    // Equal sentence sizes with a distinct marker to drive the test encoder;
    // these generated passages are not a translation benchmark.
    for (final (j, word) in ['topic$concept', 'word', 'another', 'topic$concept'].indexed) {
      b.token(word, after: j == 3 ? '. ' : ' ');
    }
  }
  return Pack.open(b.build());
}

class _Concepts implements Encoder {
  int calls = 0;
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    calls++;
    for (final t in texts) {
      final match = RegExp(r'topic(\d+)').firstMatch(t);
      final v = Float32List(48);
      v[int.parse(match![1]!)] = 1;
      yield v;
    }
  }
}

class _UniformEncoder implements Encoder {
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final _ in texts) {
      yield Float32List.fromList([1, 0, 0, 0]);
    }
  }
}

class _BadEncoder implements Encoder {
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    yield Float32List.fromList([1, 0]);
  }
}

void main() {
  test('bounded proposals persist with both pack digests, model and direction', () async {
    final concepts = List.generate(24, (i) => i);
    final a = _pack('a', 'grc', concepts);
    final b = _pack('b', 'en', [
      for (final c in concepts)
        if (c != 11) c,
    ]);
    final window = refinementWindow(a, 14, b)!;
    final encoder = _Concepts(), model = meaningModels.first;
    final result = await ParallelRefinement.build(a, b, window, encoder: encoder, model: model);
    expect(encoder.calls, 2);
    expect(result.proof, inInclusiveRange(0, 1));
    expect(result.spans.length, greaterThan(8));
    final key = refinementModelKey(model)!;
    final bytes = result.encode(a, b)!;
    final saved = ParallelRefinement.decode(a, b, window, key, bytes)!;
    expect(saved.spans, result.spans);
    expect(saved.proof, result.proof);
    var previousSource = 0, previousTarget = 0;
    for (final s in saved.spans) {
      expect(s.from, greaterThanOrEqualTo(previousSource));
      expect(s.start, greaterThanOrEqualTo(previousTarget));
      expect(saved.at(s.from), s);
      expect(saved.at(s.start, reverse: true), (
        from: s.start,
        to: s.end,
        start: s.from,
        end: s.to,
      ));
      final p = saved.preview(b, s.from)!;
      expect(p.token, inInclusiveRange(s.start, s.end - 1));
      expect(b.refs[p.passage], startsWith('p'));
      previousSource = s.to;
      previousTarget = s.end;
    }
    expect(saved.at(-1), isNull);
    final different = _pack('b', 'en', [
      for (final c in concepts)
        if (c != 12) c,
    ]);
    expect(saved.encode(a, different), isNull);
    expect(ParallelRefinement.decode(a, different, window, key, bytes), isNull);
    expect(ParallelRefinement.decode(a, b, window, 'another-model', bytes), isNull);
    final reversed = refinementWindow(b, 0, a)!;
    expect(ParallelRefinement.decode(b, a, reversed, key, bytes), isNull);
    bytes[bytes.length ~/ 2] ^= 1;
    expect(ParallelRefinement.decode(a, b, window, key, bytes), isNull);
  });

  test('under-evidenced short texts abstain, invalid model batches fail', () async {
    final a = _pack('a', 'la', [1, 2]), b = _pack('b', 'en', [12, 13]);
    final w = refinementWindow(a, 0, b)!;
    final result = await ParallelRefinement.build(a, b, w);
    expect(result.spans, isEmpty);
    expect(result.preview(b, 0), isNull);
    await expectLater(
      ParallelRefinement.build(a, b, w, encoder: _BadEncoder(), model: meaningModels.first),
      throwsFormatException,
    );
    expect(refinementWindow(a, -1, b), isNull);
    expect(refinementWindow(a, 2, b), isNull);
  });
  test('an uninformative model cannot turn positional coincidence into evidence', () async {
    final concepts = List.generate(24, (i) => i);
    final a = _pack('g', 'grc', concepts);
    final b = _pack('e', 'en', concepts);
    final result = await ParallelRefinement.build(
      a,
      b,
      refinementWindow(a, 10, b)!,
      encoder: _UniformEncoder(),
      model: meaningModels.first,
    );
    expect(result.spans, isEmpty);
  });
}
