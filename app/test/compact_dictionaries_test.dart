import 'dart:convert';
import 'dart:typed_data';

import 'package:crispfolio/data/compact_dictionaries.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../packages/folio_core/test/compact_lexical_fixture.dart';

void main() {
  const size = 256 * 1024;
  final forms = 'كتب\t${'كتب\t' * 80000}\n';
  final files = {
    'dictionary.clx': base64Decode(compactFixtureA),
    'manifest.json': utf8.encode('{}'),
    'ATTRIBUTION.txt': utf8.encode('Test authors'),
    'forms.tsv': utf8.encode(forms),
    'notices/LICENSE': utf8.encode('CC BY 4.0'),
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

  late MemoryStorage storage;
  late CompactDictionaries dictionaries;
  setUp(() {
    storage = MemoryStorage();
    dictionaries = CompactDictionaries(storage);
  });

  MockClient client(Map<String, Uint8List> data) => MockClient((req) async {
    final path = req.url.path.split('/${asset.folder}/').last;
    expect(req.url, asset.fileUri(path));
    final bytes = data[path];
    return bytes == null ? http.Response('missing', 404) : http.Response.bytes(bytes, 200);
  });

  test(
    'ready only after verification, offline reopen, attributed companions and removal',
    () async {
      expect(await dictionaries.installed(asset), isFalse);
      await expectLater(dictionaries.open(asset), throwsA(isA<UserError>()));
      final token = CancellationToken();
      var last = 0;
      await dictionaries.install(
        asset,
        client: client(files),
        cancel: token,
        onProgress: (done, total) {
          expect(storage.files.keys.any((k) => k.endsWith('.ready')), isFalse);
          expect(done, greaterThan(last));
          expect(done, lessThanOrEqualTo(total));
          last = done;
        },
      );
      token.cancel();
      expect(last, files.values.fold<int>(0, (n, b) => n + b.length));
      expect(await dictionaries.installed(asset), isTrue);
      expect(storage.files.values.every((b) => b.length <= size), isTrue);
      expect(await dictionaries.text(asset, 'forms.tsv'), forms);
      final notices = await dictionaries.notices(asset);
      expect(notices, contains('Test authors'));
      expect(notices, contains('CC BY 4.0'));
      expect(notices, isNot(contains('forms.tsv')));
      expect(() => dictionaries.text(asset, '../unknown'), throwsArgumentError);
      final reopened = CompactDictionaries(storage);
      final result = await reopened.lookupCompact(
        asset,
        'كتب',
        field: CompactLexicalQuery.root,
        fold: true,
        offset: 1,
        limit: 1,
      );
      expect(result.page.total, 2);
      expect(result.page.entries, hasLength(1));
      expect(result.page.hasMore, isFalse);
      expect(result.source.id, 'fixture');
      await reopened.install(
        asset,
        client: MockClient((_) async => throw StateError('unexpected network')),
      );
      await reopened.remove(asset);
      expect(storage.files, isEmpty);
      expect(await dictionaries.installed(asset), isFalse);
      await expectLater(dictionaries.open(asset), throwsA(isA<UserError>()));
    },
  );

  test('missing, corrupt or oversized companion never publishes an incomplete source', () async {
    for (final changed in [
      Map.of(files)..remove('notices/LICENSE'),
      {...files, 'notices/LICENSE': utf8.encode('CC BY 3.0')},
      {...files, 'manifest.json': utf8.encode('{ }')},
      {...files, 'forms.tsv': Uint8List(20)},
    ]) {
      await expectLater(
        dictionaries.install(asset, client: client(changed)),
        changed.containsKey('notices/LICENSE') ? throwsFormatException : throwsA(isA<UserError>()),
      );
      expect(await dictionaries.installed(asset), isFalse);
      expect(storage.files, isEmpty);
    }
  });

  test('corrupt installed chunks fail closed before lookup or disclosure', () async {
    await dictionaries.install(asset, client: client(files));
    final name = storage.files.entries.firstWhere((e) => e.value.length == size).key;
    storage.files[name] = Uint8List(size);
    await expectLater(dictionaries.text(asset, 'forms.tsv'), throwsFormatException);
    await expectLater(CompactDictionaries(storage).open(asset), throwsFormatException);
    await dictionaries.remove(asset);
    expect(storage.files, isEmpty);
  });

  test('storage failure cleans partially written files', () async {
    final broken = _FailingStorage();
    final db = CompactDictionaries(broken);
    await expectLater(db.install(asset, client: client(files)), throwsStateError);
    expect(await db.installed(asset), isFalse);
    expect(broken.files, isEmpty);
  });

  test('cancelled transfer cleans chunks before the next request can install', () async {
    final cancel = CancellationToken();
    final first = dictionaries.install(
      asset,
      client: client(files),
      cancel: cancel,
      onProgress: (done, total) {
        if (done >= size) cancel.cancel();
      },
    );
    final next = dictionaries.install(asset, client: client(files));
    await expectLater(first, throwsA(isA<CancelledException>()));
    await next;
    expect(await dictionaries.installed(asset), isTrue);
    expect(await dictionaries.text(asset, 'forms.tsv'), forms);
    await dictionaries.remove(asset);
    expect(storage.files, isEmpty);
  });
}

class _FailingStorage extends MemoryStorage {
  @override
  Future<void> write(String name, Uint8List bytes) async {
    await super.write(name, bytes);
    if (files.length >= 3) throw StateError('Storage full');
  }
}
