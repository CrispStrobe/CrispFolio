import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

/// Immutable storage snapshot. The host must keep these bytes unchanged from
/// verification through the lifetime of the opened reader (e.g. a held file
/// handle to a never-overwritten version, or an immutable browser Blob).
class CompactAssetFile {
  const CompactAssetFile(this.size, this.read);
  final int size;
  final LexicalRangeReader read;
}

typedef OpenCompactAssetFile = Future<CompactAssetFile?> Function(String path);

class CompactAssetDigest {
  const CompactAssetDigest(this.bytes, this.sha256);
  final int bytes;
  final String sha256;
}

/// Reviewed external asset, not a licence claim made by the downloaded file.
/// All paths, including companion notices, are authenticated before opening.
class CompactLexicalAsset {
  const CompactLexicalAsset({
    required this.id,
    required this.language,
    required this.licence,
    required this.sourceRevision,
    required this.sourceSha256,
    required this.files,
    this.datasetRevision,
  });
  final String id, language, licence, sourceRevision, sourceSha256;
  final Map<String, CompactAssetDigest> files;
  final String? datasetRevision;
  String get folder => 'lexical/v2/$id';

  /// Explicit download only: never called by the offline reader. The returned
  /// URI names a verified immutable dataset commit and a reviewed file.
  Uri fileUri(String name) {
    final revision = datasetRevision;
    if (revision == null ||
        !RegExp(r'^[a-f0-9]{40}$').hasMatch(revision) ||
        !files.containsKey(name)) {
      throw ArgumentError('No verified download for $id/$name');
    }
    return Uri.https(
      'huggingface.co',
      '/datasets/cstr/crispfolio-sources/resolve/$revision/$folder/$name',
    );
  }

  /// SHA-256 verification streams chunks, so no complete file need be resident.
  /// Only a reviewed descriptor supplied by the host is a trust anchor.
  Future<CompactLexicalPack> openVerified(OpenCompactAssetFile open) async {
    if (!Licence.parse(licence).storeSafe) {
      throw FormatException('Compact asset is not Tier A: $id');
    }
    if (!files.containsKey('dictionary.clx') ||
        !files.containsKey('manifest.json') ||
        !files.containsKey('ATTRIBUTION.txt')) {
      throw FormatException('Incomplete reviewed file list: $id');
    }
    CompactAssetFile? dictionary;
    for (final entry in files.entries) {
      final fullPath = '$folder/${entry.key}';
      final artifact = await open(fullPath);
      if (artifact == null || artifact.size != entry.value.bytes) {
        throw FormatException('Missing or wrong size: $fullPath');
      }
      final digest = await sha256.bind(_chunks(artifact)).single;
      if (digest.toString() != entry.value.sha256) {
        throw FormatException('SHA-256 mismatch: $fullPath');
      }
      if (entry.key == 'dictionary.clx') dictionary = artifact;
    }
    final file = dictionary!;
    final pack = await CompactLexicalPack.open(file.size, file.read);
    final source = pack.source;
    if (source.id != id ||
        source.language != language ||
        source.licenceId != licence ||
        source.revision != sourceRevision ||
        source.sha256 != sourceSha256) {
      throw FormatException('Compact source metadata mismatch: $id');
    }
    return pack;
  }

  static Stream<Uint8List> _chunks(CompactAssetFile file) async* {
    const chunkSize = 256 * 1024;
    for (var offset = 0; offset < file.size;) {
      final length = (file.size - offset).clamp(0, chunkSize);
      final bytes = await file.read(offset, length);
      if (bytes.length != length) throw const FormatException('Short asset read');
      yield bytes;
      offset += length;
    }
  }
}

/// Asset identity is pinned to the locally reproduced publisher outputs; no
/// mutable branch URL or unverified dataset commit is a download source.
/// The companion notice files must be kept alongside the pack.
const reviewedCompactLexicalAssets = <CompactLexicalAsset>[
  CompactLexicalAsset(
    id: 'arabic-chainbank-v1.3',
    datasetRevision: '0b2ad5b01ab5dd178c84e247390c7f6e3467f865',
    language: 'ar',
    licence: 'CC-BY-4.0',
    sourceRevision: 'd41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5',
    sourceSha256: 'bcf3a4f15f7ea5edba24ade243196ecd04dd3b80afaadaaf80464571e6e38e7c',
    files: {
      'ATTRIBUTION.txt': CompactAssetDigest(
        483,
        '0218b656e5e76ea00885bf52234cf640dddfe45179532944f76d164962166432',
      ),
      'dictionary.clx': CompactAssetDigest(
        11431578,
        '081ac156a6a75f924384b8ab18acfe0ab773bb4cfcd5b331fe3e0904071a7018',
      ),
      'manifest.json': CompactAssetDigest(
        1497,
        '6fed4edb3321e9c939fd08b7624d0034268ddc5bd3c5eda4037275cc197ac571',
      ),
      'upstream-README.md': CompactAssetDigest(
        6206,
        'd13a042f25ace9c92370ac54c02c10c94f3d613d6a75e6102caa1e4c5300c76d',
      ),
    },
  ),
  CompactLexicalAsset(
    id: 'arabic-wordnet-v4.1',
    datasetRevision: '0b2ad5b01ab5dd178c84e247390c7f6e3467f865',
    language: 'ar',
    licence: 'CC-BY-4.0',
    sourceRevision: '3d244b30a0e4a8807bc7509cac32342ad5a4e86d',
    sourceSha256: 'bd24bee99026ecc773cf51f3dc58979d8424092a49dc80f90b938fb44d32a085',
    files: {
      'ATTRIBUTION.txt': CompactAssetDigest(
        582,
        'a9e88a762b6fc93b7fcf05e7d9792273b04aad93cfcc7fa557a7e53fcd788d67',
      ),
      'dictionary.clx': CompactAssetDigest(
        85847961,
        'aa980ebb005636c19c03fc5d4a814744e925ee1c90383381acc688f8ad8e11f1',
      ),
      'manifest.json': CompactAssetDigest(
        2313,
        '11fa7bc718cafb1f759aee430f2c9c246602590afa0bf928ce284f6b5d56f83b',
      ),
      'notices/LICENSE': CompactAssetDigest(
        808,
        'fe1695068028d7c608422e5193b4946216fc74892b20e8f79ed85353225199fc',
      ),
      'notices/NOTICE': CompactAssetDigest(
        989,
        '4bc7afa9ff87b30383336a1d8963bd845f0be7588c04f37cb1e7d2020cf87fb8',
      ),
      'notices/OEWN-LICENSE.md': CompactAssetDigest(
        20562,
        '5d02a553699c4841d8b33cc5a1313cff1f96264e36e9dc98be829dfc94a6cc73',
      ),
      'notices/OEWN-WNDB-License.txt': CompactAssetDigest(
        1740,
        'df30ec18fbabcdaf031b79ea026d3e6b959010cffe6dd7be9ac137822175b904',
      ),
      'notices/Princeton-WordNet-License.txt': CompactAssetDigest(
        1563,
        '3cafea2fc6288483d7de5501d00f4e7d6aea5077dafeecdd1bb2fa492ab7f774',
      ),
      'notices/README.md': CompactAssetDigest(
        1945,
        '47e6592755cddb76f23525ce55f30bbbd3505f2e3ea8f600f71406d349576afc',
      ),
    },
  ),
];

typedef CompactLexicalResult = ({CompactLexicalSource source, CompactLexicalPage page});

/// Capability for local/native or browser storage, using the same offline
/// command contract. No automatic download or change to regular folio packs.
abstract interface class CompactLexicalLibrary {
  Future<CompactLexicalResult> lookupCompact(
    CompactLexicalAsset asset,
    String word, {
    required CompactLexicalQuery field,
    required bool fold,
    required int offset,
    required int limit,
  });
}
