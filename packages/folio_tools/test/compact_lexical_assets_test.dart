import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

import '../../folio_core/test/compact_lexical_fixture.dart';

void main() {
  final files = {
    'dictionary.clx': base64Decode(compactFixtureA),
    'manifest.json': Uint8List.fromList(utf8.encode('{}')),
    'ATTRIBUTION.txt': Uint8List.fromList(utf8.encode('Test authors')),
    'notices/LICENSE': Uint8List.fromList(utf8.encode('CC BY 4.0')),
  };
  final digests = {
    for (final entry in files.entries)
      entry.key: CompactAssetDigest(entry.value.length, sha256.convert(entry.value).toString()),
  };
  CompactLexicalAsset asset({String revision = 'v1'}) => CompactLexicalAsset(
    id: 'fixture',
    language: 'ar',
    licence: 'CC-BY-4.0',
    sourceRevision: revision,
    sourceSha256: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    files: digests,
  );
  OpenCompactAssetFile opener(Map<String, Uint8List> contents, {bool short = false}) =>
      (path) async {
        final bytes = contents[path.substring('lexical/v2/fixture/'.length)];
        return bytes == null
            ? null
            : CompactAssetFile(bytes.length, (o, n) async {
                return Uint8List.sublistView(bytes, o, o + n - (short ? 1 : 0));
              });
      };

  test('verify companion files and exact source metadata before search', () async {
    final pack = await asset().openVerified(opener(files));
    expect((await pack.lookup('ar', 'يكتب')).single['lemma'], 'كَتَبَ');
    await expectLater(asset(revision: 'v2').openVerified(opener(files)), throwsFormatException);
  });

  test('withhold tampered pack or absent/changed notices', () async {
    final damaged = Uint8List.fromList(files['dictionary.clx']!)..[20] ^= 1;
    await expectLater(
      asset().openVerified(opener({...files, 'dictionary.clx': damaged})),
      throwsFormatException,
    );
    final missing = Map.of(files)..remove('notices/LICENSE');
    await expectLater(asset().openVerified(opener(missing)), throwsFormatException);
    final badNotice = Uint8List.fromList(files['notices/LICENSE']!)..[0] ^= 1;
    await expectLater(
      asset().openVerified(opener({...files, 'notices/LICENSE': badNotice})),
      throwsFormatException,
    );
    await expectLater(asset().openVerified(opener(files, short: true)), throwsFormatException);
  });

  test('reviewed source registry contains both independent asset sets', () {
    expect(reviewedCompactLexicalAssets.map((a) => a.id), [
      'arabic-chainbank-v1.3',
      'arabic-wordnet-v4.1',
    ]);
    expect(reviewedCompactLexicalAssets.map((a) => a.files.length), [4, 9]);
    expect(reviewedCompactLexicalAssets.every((a) => a.licence == 'CC-BY-4.0'), isTrue);
    for (final a in reviewedCompactLexicalAssets) {
      expect(
        a.fileUri('dictionary.clx').path,
        '/datasets/cstr/crispfolio-sources/resolve/0b2ad5b01ab5dd178c84e247390c7f6e3467f865/${a.folder}/dictionary.clx',
      );
      expect(() => a.fileUri('../unknown'), throwsArgumentError);
    }
  });
  test('shared command accepts explicit query field and enforces capability and source', () async {
    final pack = await CompactLexicalPack.fromBytes(base64Decode(compactFixtureA));
    final library = _QueryLibrary(pack);
    final command = commands.firstWhere((c) => c.name == 'compact-define');
    final args = {
      'word': 'كتب',
      'dictionary': 'arabic-chainbank-v1.3',
      'field': 'root',
      'offset': 1,
      'limit': 1,
    };
    final result = await command(library, args);
    expect(result['total'], 2);
    expect(result['offset'], 1);
    expect(result['hasMore'], isFalse);
    expect((result['entries'] as List), hasLength(1));
    expect(library.sourceId, 'arabic-chainbank-v1.3');
    await expectLater(command(MemoryLibrary([]), args), throwsA(isA<UserError>()));
    await expectLater(
      command(library, {...args, 'dictionary': 'unknown'}),
      throwsA(isA<UserError>()),
    );
    await expectLater(command(library, {...args, 'field': 'unknown'}), throwsA(isA<UserError>()));
  });
}

class _QueryLibrary extends MemoryLibrary implements CompactLexicalLibrary {
  _QueryLibrary(this.pack) : super([]);
  final CompactLexicalPack pack;
  String? sourceId;
  @override
  Future<CompactLexicalResult> lookupCompact(
    CompactLexicalAsset asset,
    String word, {
    required CompactLexicalQuery field,
    required bool fold,
    required int offset,
    required int limit,
  }) async {
    sourceId = asset.id;
    final page = await pack.lookupPage(
      'ar',
      word,
      field: field,
      fold: fold,
      offset: offset,
      limit: limit,
    );
    return (source: pack.source, page: page);
  }
}
