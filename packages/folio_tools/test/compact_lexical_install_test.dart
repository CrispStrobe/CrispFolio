import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/compact_lexical_io.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../../folio_core/test/compact_lexical_fixture.dart';

void main() {
  final files = {
    'dictionary.clx': base64Decode(compactFixtureA),
    'manifest.json': Uint8List.fromList(utf8.encode('{}')),
    'ATTRIBUTION.txt': Uint8List.fromList(utf8.encode('Test authors')),
    'notices/LICENSE': Uint8List.fromList(utf8.encode('CC BY 4.0')),
  };
  final asset = CompactLexicalAsset(
    id: 'fixture',
    language: 'ar',
    licence: 'CC-BY-4.0',
    datasetRevision: '0b2ad5b01ab5dd178c84e247390c7f6e3467f865',
    sourceRevision: 'v1',
    sourceSha256: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    files: {
      for (final e in files.entries)
        e.key: CompactAssetDigest(e.value.length, sha256.convert(e.value).toString()),
    },
  );
  late Directory folder;
  setUp(() async => folder = await Directory.systemTemp.createTemp('compact-install-test-'));
  tearDown(() async => folder.delete(recursive: true));
  Directory target() => Directory('${folder.path}/${asset.folder}');
  MockClient client(Map<String, Uint8List> data) => MockClient((req) async {
    final path = req.url.path.split('/${asset.folder}/').last;
    expect(req.url, asset.fileUri(path));
    final bytes = data[path];
    return bytes == null ? http.Response('missing', 404) : http.Response.bytes(bytes, 200);
  });

  test(
    'download complete immutable tree, query offline, verify existing without network',
    () async {
      await installCompactFolder(folder, asset, client(files));
      expect(target().existsSync(), isTrue);
      final lookup = await lookupCompactFolder(folder, asset, 'كَتَبَ');
      expect(lookup.page.entries.single['lemma'], 'كَتَبَ');
      await installCompactFolder(
        folder,
        asset,
        MockClient((_) async => throw StateError('unexpected network')),
      );
    },
  );

  test('tampering or missing companion never exposes a partial installation', () async {
    final bad = Uint8List.fromList(files['notices/LICENSE']!)..[0] ^= 1;
    await expectLater(
      installCompactFolder(folder, asset, client({...files, 'notices/LICENSE': bad})),
      throwsFormatException,
    );
    expect(target().existsSync(), isFalse);
    final missing = Map.of(files)..remove('notices/LICENSE');
    await expectLater(installCompactFolder(folder, asset, client(missing)), throwsFormatException);
    expect(target().existsSync(), isFalse);
    expect(folder.listSync(), isEmpty);
  });

  test('cancellation cleans staged files and exposes no installed source', () async {
    final cancel = CancellationToken();
    await expectLater(
      installCompactFolder(
        folder,
        asset,
        client(files),
        cancel: cancel,
        onProgress: (_, _) => cancel.cancel(),
      ),
      throwsA(isA<CancelledException>()),
    );
    expect(target().existsSync(), isFalse);
    expect(folder.listSync(), isEmpty);
  });
}
