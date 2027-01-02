@TestOn('browser')
library;

import 'package:crispfolio/data/asset_store.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_tools/folio_tools.dart' show CancelledException;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Cache Storage commits only verified streams and reuses the worker URL', () async {
    const revision = 'ab19534a3b5cc12bc2741478e9790eadb328654a';
    final url =
        'https://huggingface.co/cstr/example/resolve/$revision/'
        'test-${DateTime.now().microsecondsSinceEpoch}.gguf';
    addTearDown(() => removeAsset(url));
    final digest = sha256.convert([1, 2, 3]).toString();
    var requests = 0;
    Future<void> install(String hash, {bool cancel = false}) => http.runWithClient(
      () => installAsset(url, 3, hash, (fraction) => !cancel || fraction == 0),
      () => MockClient.streaming((request, _) async {
        requests++;
        return http.StreamedResponse(
          Stream.fromIterable([
            [1],
            [2],
            [3],
          ]),
          200,
        );
      }),
    );

    await expectLater(install(digest, cancel: true), throwsA(isA<CancelledException>()));
    await expectLater(install('0' * 64), throwsA(isA<AssetException>()));
    expect(await installedAssets(), isNot(contains(url)));

    await install(digest);
    expect(await installedAssets(), contains(url));
    expect(assetLocation(url), isNull);
    await install(digest);
    expect(requests, 3);

    await expectLater(install('0' * 64), throwsA(isA<AssetException>()));
    await install(digest);
    expect(requests, 4);
    await removeAsset(url);
    expect(await installedAssets(), isNot(contains(url)));
  });
}
