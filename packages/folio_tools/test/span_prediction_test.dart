import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../../../tool/predict_semantic_spans.dart';
import '../../../tool/semantic_vector_cache.dart';

Map<String, Object> input({
  List<String> source = const ['first', 'omitted', 'last'],
  List<String> target = const ['uno', 'ultimo'],
}) {
  Map<String, Object> side(String lang, List<String> texts) => {
    'edition': lang,
    'language': lang,
    'licence': 'synthetic',
    'revision': 'fixture',
    'units': [
      for (final (i, text) in texts.indexed) {'id': '$lang-$i', 'text': text},
    ],
  };
  return {'schema': 'span-input-v1', 'source': side('en', source), 'target': side('it', target)};
}

SpanPredictionInput parse(Map<String, Object> value) =>
    SpanPredictionInput.parse(utf8.encode(jsonEncode(value)));
Float32List basis(int i) => Float32List(384)..[i] = 1;
String get digest => 'a' * 64;

void main() {
  test('cross-language exact segmentation hash matches Python, including astral and NUL', () {
    const units = [(id: 'α', text: 'a\nβ\u0000'), (id: 'ب', text: '𐀀  ')];
    expect(
      spanSegmentationDigest(units),
      'dd1ce605fd23e9e6530df9284f29331895987e03fb364d81225563c5ea36d725',
    );
    expect(spanSegmentationDigest(units.reversed.toList()), isNot(spanSegmentationDigest(units)));
    expect(
      () => spanSegmentationDigest([(id: 'a', text: String.fromCharCode(0xd800))]),
      throwsArgumentError,
    );
  });

  test('fixed policy file belongs to this scorer', () {
    final path = File('tool/span_prediction_policy.json');
    final policy = (path.existsSync() ? path : File('../../tool/span_prediction_policy.json'))
        .readAsBytesSync();
    expect(sha256.convert(policy).toString(), spanPolicySha);
  });

  test('real scorer produces half-open rectangles and abstains on an omitted unit', () {
    final data = parse(input());
    final vectors = {
      'first': basis(0),
      'omitted': basis(1),
      'last': basis(2),
      'uno': basis(0),
      'ultimo': basis(2),
    };
    final predicted = data.predict(vectors, cacheSha: digest);
    expect(predicted['blocks'], [
      {'from': 0, 'to': 1, 'start': 0, 'end': 1},
      {'from': 2, 'to': 3, 'start': 1, 'end': 2},
    ]);
    expect(predicted['sourceSegmentationSha256'], data.source.digest);
    expect(predicted['targetSegmentationSha256'], data.target.digest);
    expect(predicted['vectorCacheSha256'], digest);
    expect(predicted['diagnosticStatus'], 'scored');
  });

  test('no outside competitors and equal similarities abstain', () {
    final single = parse(input(source: ['alone']));
    expect(
      single.predict({for (final s in single.texts) s: basis(0)}, cacheSha: digest)['blocks'],
      isEmpty,
    );
    final data = parse(input());
    expect(
      data.predict({for (final s in data.texts) s: basis(0)}, cacheSha: digest)['blocks'],
      isEmpty,
    );
  });

  test('reject annotations, duplicate IDs, excessive windows and unit count', () {
    expect(() => parse({...input(), 'sure': []}), throwsArgumentError);
    final leaked = input();
    final units = (leaked['source']! as Map<String, Object>)['units']! as List<Map<String, String>>;
    units.first['status'] = 'absent';
    expect(() => parse(leaked), throwsArgumentError);
    units.first.remove('status');
    units[1]['id'] = units.first['id']!;
    expect(() => parse(leaked), throwsArgumentError);
    expect(() => parse(input(source: List.filled(257, 'x'))), throwsArgumentError);
    final many = List.filled(10000, 'word').join(' ');
    expect(() => parse(input(source: [many], target: [many])), throwsArgumentError);
  });

  test('raw text edits bind input and cache even if normalised windows are identical', () {
    final data = parse(input());
    final changed = parse(input(source: ['first ', 'omitted', 'last']));
    expect(data.texts, changed.texts);
    expect(data.source.digest, isNot(changed.source.digest));
    expect(data.identity, isNot(changed.identity));
    final dir = Directory.systemTemp.createTempSync('span-prediction-test');
    try {
      final file = File('${dir.path}/vectors');
      writeDiagnosticVectors(
        file,
        data.texts,
        data.identity,
        (_) => (vector: basis(0), truncated: false),
      );
      expect(
        readDiagnosticVectors(file, data.texts, data.identity).vectors.length,
        data.texts.length,
      );
      expect(
        () => readDiagnosticVectors(file, changed.texts, changed.identity),
        throwsArgumentError,
      );
      expect(
        () => data.predict({for (final s in data.texts) s: Float32List(384)}, cacheSha: digest),
        throwsArgumentError,
      );
      expect(
        () => data.predict({
          for (final s in data.texts) s: Float32List(1)..[0] = 1,
        }, cacheSha: digest),
        throwsArgumentError,
      );
      expect(() => data.predict({}, cacheSha: digest), throwsArgumentError);
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
