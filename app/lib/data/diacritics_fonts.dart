import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'storage.dart';

/// Base raw GitHub URL for compiled OpenType fonts from CrispStrobe/crisp-diacritics.
///
/// A fixed commit, so that the options below are those of the font. With a new
/// one, change the versions and SHA-256 digests of the fonts, too: a font that
/// is on the device already is only replaced when its version differs.
const crispDiacriticsBaseUrl =
    'https://raw.githubusercontent.com/CrispStrobe/crisp-diacritics/'
    'cb981210432abacfd8aa08d3d477adde59b7c317/dist';

/// Whether [language] is Hebrew or Aramaic written in the Hebrew script.
bool isHebrew(String language) => const {'hbo', 'he', 'arc'}.contains(language.split('-').first);

/// Whether [language] is Ancient Greek.
bool isAncientGreek(String language) => language.split('-').first == 'grc';

/// Font options for Hebrew texts, including Crisp Diacritics `Niqqud Noto`
/// (SIL OFL 1.1, 447k compiled OpenType GSUB rules; zero text mutation).
enum HebrewLetters {
  /// Plain Noto Serif Hebrew — displays the text exactly as stored.
  plain('Noto Serif Hebrew', null, null, null, null),

  /// Crisp Diacritics `Niqqud Noto` — adds Biblical, Classical, Rabbinic, and
  /// Modern Hebrew niqqud live in the font shaping layer.
  niqqud(
    'Niqqud Noto',
    '2.010',
    'NiqqudNoto.ttf',
    '$crispDiacriticsBaseUrl/NiqqudNoto.ttf',
    '4c6c4fea99e490c9726c2e6f61e7ba83a1030ff4859972ea3e1f2257e981356f',
  );

  const HebrewLetters(this.family, this.version, this.fileName, this.downloadUrl, this.sha256);

  final String family;
  final String? version;
  final String? fileName;
  final String? downloadUrl;
  final String? sha256;
}

/// Font options for Ancient Greek texts, including Crisp Diacritics
/// `Polytonic Gentium` (SIL OFL 1.1, 160k compiled OpenType GSUB rules).
enum GreekLetters {
  /// Plain Gentium Plus — displays the text exactly as stored.
  plain('Gentium Plus', null, null, null, null),

  /// Crisp Diacritics `Polytonic Gentium` — adds Ancient Greek polytonic
  /// breathings, accents, iota subscript, and enclitic rules live in the font.
  polytonic(
    'Polytonic Gentium',
    '6.115',
    'PolytonicGentium.ttf',
    '$crispDiacriticsBaseUrl/PolytonicGentium.ttf',
    '373d85250e918d57dbcd773b6789eb6f10fca98b30bf80ad77e6d93f602a1618',
  );

  const GreekLetters(this.family, this.version, this.fileName, this.downloadUrl, this.sha256);

  final String family;
  final String? version;
  final String? fileName;
  final String? downloadUrl;
  final String? sha256;
}

/// OpenType stylistic-set features for `Niqqud Noto`.
///
/// - `ss01`: vowels & shin/sin dots only (hides consonant dagesh/mappiq)
/// - `ss03`: known lexicon words only
/// - `ss04`: leave the Tetragrammaton (`יהוה`) bare
/// - `ss05`: dagesh, mappiq & shin/sin dots only (hides vowel points and shuruq)
/// - `ss06`: prefer the readings of the Kaufmann manuscript of the Mishnah
List<FontFeature> hebrewFontFeatures({
  required HebrewLetters letters,
  bool noDagesh = false,
  bool knownOnly = false,
  bool bareYhwh = false,
  bool dotsOnly = false,
  bool mishnah = false,
}) {
  if (letters != HebrewLetters.niqqud) return const [];
  return [
    if (noDagesh) FontFeature.stylisticSet(1),
    if (knownOnly) FontFeature.stylisticSet(3),
    if (bareYhwh) FontFeature.stylisticSet(4),
    if (dotsOnly) FontFeature.stylisticSet(5),
    if (mishnah) FontFeature.stylisticSet(6),
  ];
}

/// OpenType stylistic-set features for `Polytonic Gentium`.
///
/// - `ss02`: breathings & iota subscript only (hides pitch accents)
/// - `ss06`: acute in place of every grave
/// - `ss08`: leave words that have accents already as the edition has them
List<FontFeature> greekFontFeatures({
  required GreekLetters letters,
  bool breathingsOnly = false,
  bool acuteOnly = false,
  bool bareOnly = false,
}) {
  if (letters != GreekLetters.polytonic) return const [];
  return [
    if (breathingsOnly) FontFeature.stylisticSet(2),
    if (acuteOnly) FontFeature.stylisticSet(6),
    if (bareOnly) FontFeature.stylisticSet(8),
  ];
}

/// Downloads (once, cached in [Storage] under `fonts/`) and registers an
/// on-demand Crisp Diacritics OpenType font via Flutter's [FontLoader].
class DiacriticsFontLoader {
  static final _loaded = <String, Future<void>>{};

  /// Loads [family] from [storage] cache (`fonts/<fileName>`) or downloads it
  /// from [downloadUrl] and caches it locally so subsequent sessions stay
  /// completely offline.
  ///
  /// When [expectedSha256] is supplied, freshly downloaded bytes are checked
  /// against it before caching or registering.
  ///
  /// If the cache has another version than [version], it is shown for now, and
  /// [version] is downloaded for the next session.
  static Future<void> ensureLoaded({
    required String family,
    required String version,
    required String fileName,
    required String downloadUrl,
    required Storage storage,
    String? expectedSha256,
    Future<Uint8List> Function(String url)? fetch,
    Future<void> Function(String family, Uint8List bytes)? register,
  }) {
    return _loaded[family] ??=
        _load(
          family: family,
          version: version,
          fileName: fileName,
          downloadUrl: downloadUrl,
          storage: storage,
          expectedSha256: expectedSha256,
          fetch: fetch,
          register: register,
        ).catchError((Object error, StackTrace stack) {
          _loaded.remove(family);
          Error.throwWithStackTrace(error, stack);
        });
  }

  static void _verifySha256(String family, Uint8List bytes, String? expectedSha256) {
    if (expectedSha256 == null) return;
    final actual = crypto.sha256.convert(bytes).toString();
    if (actual != expectedSha256) {
      throw FormatException(
        'Font digest mismatch for $family (expected $expectedSha256, got $actual)',
      );
    }
  }

  static Future<void> _load({
    required String family,
    required String version,
    required String fileName,
    required String downloadUrl,
    required Storage storage,
    String? expectedSha256,
    Future<Uint8List> Function(String url)? fetch,
    Future<void> Function(String family, Uint8List bytes)? register,
  }) async {
    final key = 'fonts/$fileName';
    final versionKey = '$key.version';
    Future<Uint8List> renew() async {
      final bytes = await (fetch ?? _download)(downloadUrl);
      _verifySha256(family, bytes, expectedSha256);
      await storage.write(key, bytes);
      await storage.write(versionKey, utf8.encode(version));
      return bytes;
    }

    var bytes = await storage.read(key);
    if (bytes == null || bytes.isEmpty) {
      bytes = await renew();
    } else {
      final stored = await storage.read(versionKey);
      if (stored == null || utf8.decode(stored, allowMalformed: true) != version) {
        // Without a connection, the next session tries again.
        unawaited(renew().then((_) {}, onError: (Object _) {}));
      } else if (expectedSha256 != null &&
          crypto.sha256.convert(bytes).toString() != expectedSha256) {
        // Cached bytes for the current version are corrupted; re-fetch cleanly.
        bytes = await renew();
      }
    }
    if (register != null) {
      await register(family, bytes);
    } else {
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  }

  static Future<Uint8List> _download(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
      throw Exception('Failed to download font ($url): HTTP ${response.statusCode}');
    }
    return response.bodyBytes;
  }

  /// Clears the in-memory loaded set (for unit tests).
  static void resetForTest() => _loaded.clear();
}
