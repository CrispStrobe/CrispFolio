import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';

import '../../../tool/semantic_vector_cache.dart';

void main() {
  test(
    'local vector cache round trips without storing strings and refuses partial or stale identities',
    () {
      final dir = Directory.systemTemp.createTempSync('folio-vector-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/vectors.jsonl');
      const texts = ['first secret string', 'second secret string'];
      final identity = vectorIdentity(
        texts,
        inputSha: 'input',
        modelSha: 'model',
        prompt: 'query: ',
      );
      writeDiagnosticVectors(
        file,
        texts,
        identity,
        (s) => (
          vector: Float32List.fromList(s == texts.first ? [1, 0] : [0, 1]),
          truncated: s == texts.last,
        ),
      );
      final read = readDiagnosticVectors(file, texts, identity);
      expect(read.vectors[texts.first], [1, 0]);
      expect(read.vectors[texts.last], [0, 1]);
      expect(read.truncated, 1);
      expect(read.digest, hasLength(64));
      final raw = file.readAsStringSync();
      expect(raw, isNot(contains(texts.first)));
      expect(
        () => readDiagnosticVectors(file, texts, {...identity, 'modelSha256': 'wrong'}),
        throwsArgumentError,
      );
      expect(
        () => readDiagnosticVectors(
          file,
          texts.reversed.toList(),
          vectorIdentity(
            texts.reversed.toList(),
            inputSha: 'input',
            modelSha: 'model',
            prompt: 'query: ',
          ),
        ),
        throwsArgumentError,
      );
      file.writeAsStringSync(raw.split('\n').take(2).join('\n'));
      expect(() => readDiagnosticVectors(file, texts, identity), throwsArgumentError);
    },
  );
  test('resume validates completed prefix and discards only a torn last record', () {
    final dir = Directory.systemTemp.createTempSync('folio-vector-resume-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/vectors.jsonl');
    const texts = ['one', 'two', 'three'];
    final identity = vectorIdentity(texts, inputSha: 'input', modelSha: 'model', prompt: 'query: ');
    ({Float32List vector, bool truncated}) encode(String text) =>
        (vector: Float32List.fromList([texts.indexOf(text) + 1.0, 1]), truncated: false);
    writeDiagnosticVectors(file, texts, identity, encode);
    final complete = file.readAsStringSync();
    final prefix = '${complete.split('\n').take(2).join('\n')}\n';
    final broken = '$prefix{"index":1,"vector":';
    file.writeAsStringSync(broken);
    final calls = <String>[];
    resumeDiagnosticVectors(file, texts, identity, (text) {
      calls.add(text);
      return encode(text);
    });
    expect(calls, ['two', 'three']);
    expect(file.readAsStringSync(), complete);
    expect(readDiagnosticVectors(file, texts, identity).vectors.length, 3);
    resumeDiagnosticVectors(file, texts, identity, (_) => throw StateError('already complete'));
    expect(file.readAsStringSync(), complete);
    for (final invalid in ['${prefix}bad record\n', '${complete}unexpected']) {
      file.writeAsStringSync(invalid);
      expect(() => resumeDiagnosticVectors(file, texts, identity, encode), throwsA(anything));
      expect(file.readAsStringSync(), invalid);
    }
    file.writeAsStringSync(broken);
    expect(
      () => resumeDiagnosticVectors(file, texts, {...identity, 'modelSha256': 'wrong'}, encode),
      throwsArgumentError,
    );
    expect(file.readAsStringSync(), broken);
    expect(
      () => resumeDiagnosticVectors(
        file,
        texts,
        identity,
        (text) => (vector: encode(text).vector, truncated: true),
        requireUntruncated: (_) => true,
      ),
      throwsArgumentError,
    );
    // No new invalid complete line is accepted.
    expect(file.readAsStringSync(), prefix);
  });
}
