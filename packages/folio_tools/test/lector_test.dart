import 'dart:io';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

void main() {
  test('six exact Lector registry aliases carry distinct immutable pins', () {
    final variants = [for (final model in knownOcrModels) ...model.variants];
    expect(
      variants.map((v) => v.alias),
      unorderedEquals([
        for (final profile in ['lector-2b-v1', 'lector-4b-v2'])
          for (final type in ['f16', 'q8_0', 'q4_k']) '$profile-$type',
      ]),
    );
    expect(variants.map((v) => v.sha256).toSet(), hasLength(6));
    expect(variants.map((v) => v.revision).toSet(), hasLength(2));
    for (final v in variants) {
      expect(v.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(v.revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(v.bytes, greaterThan(1000000000));
    }
  });

  test('paths remain local and invalid requests fail before native resolution', () async {
    const name = 'lector-2b-v1-q4_k';
    const path = '/models/lector-2b-v1-q4_k.gguf';
    expect(await resolveRecognizerFile(path), path);
    for (final result in [
      () => resolveRecognizerFile(path, download: true),
      () => resolveRecognizerFile('lector-2b-v1', download: true),
      () => resolveRecognizerFile(name, prompt: 'custom'),
      () => resolveRecognizerFile(name, kind: HtrRecognizerKind.lighton4b),
    ]) {
      await expectLater(result(), throwsA(isA<UserError>()));
    }
  });

  final alias = Platform.environment['FOLIO_TEST_LECTOR_ALIAS'];
  if (alias == null) return;
  test('transcribe a full Lector page without a line segmenter', () async {
    final image = Platform.environment['FOLIO_TEST_LECTOR_IMAGE']!;
    final library = Platform.environment['CRISPEMBED_LIBRARY']!;
    final tmp = Directory.systemTemp.createTempSync('folio_lector_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final shelf = FolderLibrary(tmp);
    final code = await runCli([
      'transcribe',
      image,
      '--id=lector',
      '--recognizer=$alias',
      '--library=$library',
      if (Platform.environment['FOLIO_TEST_LECTOR_DOWNLOAD'] == '1') '--download-recognizer',
    ], library: shelf);
    expect(code, 0);
    final pack = await shelf.open('lector');
    final lines = [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)];
    expect(lines.join(' ').trim(), 'In principio erat Verbum.');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
