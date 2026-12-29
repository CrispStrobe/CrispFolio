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
}
