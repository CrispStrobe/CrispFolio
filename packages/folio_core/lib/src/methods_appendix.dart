import 'dart:convert';
import 'dart:typed_data';

import 'pack.dart';

/// Pure-Dart FIPS 180-4 SHA-256 digest returned as 64 lowercase hex characters.
///
/// Works identically across CLI, Desktop, Mobile, and Web/Wasm without
/// external package or `dart:io` dependencies (`DH-43`).
String sha256Hex(List<int> bytes) {
  const k = <int>[
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];

  var h0 = 0x6a09e667;
  var h1 = 0xbb67ae85;
  var h2 = 0x3c6ef372;
  var h3 = 0xa54ff53a;
  var h4 = 0x510e527f;
  var h5 = 0x9b05688c;
  var h6 = 0x1f83d9ab;
  var h7 = 0x5be0cd19;

  final len = bytes.length;
  final bitLen = len * 8;
  final padLen = ((len + 9 + 63) ~/ 64) * 64;
  final padded = Uint8List(padLen);
  for (var i = 0; i < len; i++) {
    padded[i] = bytes[i] & 0xff;
  }
  padded[len] = 0x80;
  // 64-bit big-endian length in bits (safe for payloads up to 2^53 bits).
  final hiBits = (bitLen ~/ 0x100000000) & 0xffffffff;
  final loBits = bitLen & 0xffffffff;
  final tail = padLen - 8;
  padded[tail] = (hiBits >> 24) & 0xff;
  padded[tail + 1] = (hiBits >> 16) & 0xff;
  padded[tail + 2] = (hiBits >> 8) & 0xff;
  padded[tail + 3] = hiBits & 0xff;
  padded[tail + 4] = (loBits >> 24) & 0xff;
  padded[tail + 5] = (loBits >> 16) & 0xff;
  padded[tail + 6] = (loBits >> 8) & 0xff;
  padded[tail + 7] = loBits & 0xff;

  int rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & 0xffffffff;

  final w = Uint32List(64);
  for (var offset = 0; offset < padLen; offset += 64) {
    for (var i = 0; i < 16; i++) {
      final j = offset + i * 4;
      w[i] =
          ((padded[j] << 24) | (padded[j + 1] << 16) | (padded[j + 2] << 8) | padded[j + 3]) &
          0xffffffff;
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    var a = h0;
    var b = h1;
    var c = h2;
    var d = h3;
    var e = h4;
    var f = h5;
    var g = h6;
    var h = h7;

    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ ((~e & 0xffffffff) & g);
      final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xffffffff;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }

    h0 = (h0 + a) & 0xffffffff;
    h1 = (h1 + b) & 0xffffffff;
    h2 = (h2 + c) & 0xffffffff;
    h3 = (h3 + d) & 0xffffffff;
    h4 = (h4 + e) & 0xffffffff;
    h5 = (h5 + f) & 0xffffffff;
    h6 = (h6 + g) & 0xffffffff;
    h7 = (h7 + h) & 0xffffffff;
  }

  final words = [h0, h1, h2, h3, h4, h5, h6, h7];
  final out = StringBuffer();
  for (final word in words) {
    out.write(word.toRadixString(16).padLeft(8, '0'));
  }
  return out.toString();
}

/// Computes the lowercase hex SHA-256 of UTF-8 encoded [text].
String sha256Text(String text) => sha256Hex(utf8.encode(text));

/// Reproducible provenance record for a single installed [Pack] in a
/// Zenodo-ready Methods Appendix (`DH-43`).
class PackProvenanceDigest {
  const PackProvenanceDigest({
    required this.packId,
    required this.title,
    required this.language,
    required this.licence,
    required this.attribution,
    required this.source,
    required this.passageCount,
    required this.tokenCount,
    required this.sha256,
    required this.digestScope,
    this.layers = const [],
    this.provisionalOcr = false,
  });

  /// Builds a deterministic [PackProvenanceDigest] from an opened [pack].
  ///
  /// When [fileSha256] is provided (e.g. from disk bytes), it is recorded as
  /// `digestScope: 'file'`; otherwise a canonical content SHA-256 over pack
  /// metadata, passage boundaries, and surface tokens is computed (`'canonical'`).
  factory PackProvenanceDigest.fromPack(Pack pack, {String? fileSha256}) {
    final info = pack.info;
    final digest = (fileSha256 != null && fileSha256.trim().isNotEmpty)
        ? fileSha256.trim().toLowerCase()
        : canonicalPackSha256(pack);
    final hay = '${info.source} ${info.attribution} ${info.notes.join(' ')}'.toLowerCase();
    final hasOcrFlag =
        hay.contains('ocr') ||
        hay.contains('provisional') ||
        hay.contains('needs_review') ||
        pack.annotations.any((a) => a.type == 'ocr' || a.type == 'ocr-line' || a.type == 'page');
    return PackProvenanceDigest(
      packId: info.id,
      title: info.title,
      language: info.language,
      licence: info.licence.id,
      attribution: info.attribution,
      source: info.source,
      passageCount: pack.passageCount,
      tokenCount: pack.tokenCount,
      sha256: digest,
      digestScope: (fileSha256 != null && fileSha256.trim().isNotEmpty) ? 'file' : 'canonical',
      layers: pack.layerNames.toList()..sort(),
      provisionalOcr: hasOcrFlag,
    );
  }

  final String packId;
  final String title;
  final String language;
  final String licence;
  final String attribution;
  final String source;
  final int passageCount;
  final int tokenCount;
  final String sha256;
  final String digestScope;
  final List<String> layers;
  final bool provisionalOcr;

  Map<String, Object?> toJson() => {
    'id': packId,
    'title': title,
    'language': language,
    'licence': licence,
    'attribution': attribution,
    'source': source,
    'passages': passageCount,
    'tokens': tokenCount,
    'sha256': sha256,
    'digest_scope': digestScope,
    'layers': layers,
    'provisional_ocr': provisionalOcr,
  };
}

/// Computes a deterministic canonical content SHA-256 over [pack]'s identity,
/// licence, passage refs, and surface token stream so checksums match identically
/// across native CLI and Web/Wasm runtimes.
String canonicalPackSha256(Pack pack) {
  final buf = StringBuffer()
    ..writeln(pack.info.id)
    ..writeln(pack.info.language)
    ..writeln(pack.info.licence.id)
    ..writeln(pack.info.attribution)
    ..writeln(pack.info.source)
    ..writeln(pack.passageCount)
    ..writeln(pack.tokenCount);
  for (var p = 0; p < pack.passageCount; p++) {
    buf
      ..write(pack.refs[p])
      ..write('\t')
      ..write(pack.start(p))
      ..write('\t')
      ..writeln(pack.end(p));
  }
  final forms = pack.layer('form');
  if (forms != null) {
    for (var i = 0; i < pack.tokenCount; i++) {
      buf
        ..write(forms.value(i))
        ..write('\u001f');
    }
  }
  return sha256Text(buf.toString());
}

/// A self-contained, Zenodo-ready reproducible Methods Appendix bundle (`DH-43`).
///
/// Captures exact corpus pack SHA-256 digests, licences, attribution, the
/// reproducible `.folio` analysis script, structured JSON recipes, CSV/TSV
/// output tables, optional SVG plots, and `CITATION.cff` / `manifest.json`
/// metadata.
class MethodsAppendix {
  const MethodsAppendix({
    required this.title,
    required this.generatedAtUtc,
    required this.folioVersion,
    required this.packs,
    this.script = '',
    this.recipes = const {},
    this.tables = const {},
    this.figures = const {},
    this.notes = const [],
    this.authors = const [],
  });

  final String title;
  final String generatedAtUtc;
  final String folioVersion;
  final List<PackProvenanceDigest> packs;
  final String script;
  final Map<String, Object?> recipes;
  final Map<String, String> tables;
  final Map<String, String> figures;
  final List<String> notes;
  final List<String> authors;

  /// Unique SPDX / Folio licence identifiers present across all included packs.
  List<String> get licences => ({for (final p in packs) p.licence}.toList()..sort());

  /// Fraction of included packs flagged as containing provisional OCR.
  double get provisionalOcrShare =>
      packs.isEmpty ? 0.0 : packs.where((p) => p.provisionalOcr).length / packs.length;

  /// Generates a Zenodo-compatible `CITATION.cff` (version 1.2.0).
  String toCitationCff() {
    final dateOnly = generatedAtUtc.length >= 10 ? generatedAtUtc.substring(0, 10) : generatedAtUtc;
    final b = StringBuffer()
      ..writeln('cff-version: 1.2.0')
      ..writeln('message: "If you use this corpus analysis appendix, please cite it as below."')
      ..writeln('type: dataset')
      ..writeln('title: ${_yamlQuote(title)}')
      ..writeln('date-released: ${_yamlQuote(dateOnly)}')
      ..writeln('version: ${_yamlQuote(folioVersion)}');
    if (licences.length == 1) {
      b.writeln('license: ${_yamlQuote(licences.single)}');
    } else if (licences.isNotEmpty) {
      b.writeln('license:');
      for (final lic in licences) {
        b.writeln('  - ${_yamlQuote(lic)}');
      }
    }
    b.writeln('authors:');
    if (authors.isEmpty) {
      b.writeln('  - name: "CrispFolio Workbench User"');
    } else {
      for (final a in authors) {
        b.writeln('  - name: ${_yamlQuote(a)}');
      }
    }
    b
      ..writeln('keywords:')
      ..writeln('  - digital-humanities')
      ..writeln('  - corpus-linguistics')
      ..writeln('  - crispfolio')
      ..writeln('  - reproducible-research');
    return b.toString();
  }

  /// Generates a publication-ready `METHODS_APPENDIX.md` document.
  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# $title')
      ..writeln()
      ..writeln('- **Generated (UTC):** `$generatedAtUtc`')
      ..writeln('- **Engine:** CrispFolio `$folioVersion`')
      ..writeln('- **Texts included:** ${packs.length}')
      ..writeln('- **Total tokens:** ${packs.fold<int>(0, (sum, p) => sum + p.tokenCount)}')
      ..writeln(
        '- **Licences:** ${licences.isEmpty ? 'none' : licences.map((l) => '`$l`').join(', ')}',
      );
    if (provisionalOcrShare > 0) {
      b.writeln(
        '- **OCR sensitivity notice:** ${(provisionalOcrShare * 100).toStringAsFixed(1)}% of packs '
        '(${packs.where((p) => p.provisionalOcr).length}/${packs.length}) contain provisional or OCR-derived text; '
        'interpret lexical counts and rare hapax terms with OCR error bounds in mind.',
      );
    }
    b
      ..writeln()
      ..writeln('## 1. Corpus Inventory & Checksums')
      ..writeln()
      ..writeln('| Pack ID | Title | Lang | Tokens | Licence | OCR | SHA-256 (`scope`) |')
      ..writeln('|---|---|---|---:|---|---|---|');
    for (final p in packs) {
      final shortSha = p.sha256.length >= 16 ? '${p.sha256.substring(0, 16)}…' : p.sha256;
      b.writeln(
        '| `${p.packId}` | ${_mdCell(p.title)} | `${p.language}` | ${p.tokenCount} | '
        '`${p.licence}` | ${p.provisionalOcr ? 'yes' : 'no'} | `$shortSha` (${p.digestScope}) |',
      );
    }
    b
      ..writeln()
      ..writeln('### Attributions & Sources')
      ..writeln();
    for (final p in packs) {
      b.writeln('- **`${p.packId}`** (`${p.licence}`): ${p.attribution} — `${p.source}`');
    }
    if (script.trim().isNotEmpty) {
      b
        ..writeln()
        ..writeln('## 2. Reproducible Analysis Script (`analysis.folio`)')
        ..writeln()
        ..writeln('```folio')
        ..writeln(script.trim())
        ..writeln('```');
    }
    if (recipes.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## 3. Parameter Recipes (`recipes.json`)')
        ..writeln()
        ..writeln('```json')
        ..writeln(const JsonEncoder.withIndent('  ').convert(recipes))
        ..writeln('```');
    }
    if (tables.isNotEmpty || figures.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## 4. Exported Data Tables & Figures')
        ..writeln();
      for (final name in tables.keys.toList()..sort()) {
        final sha = sha256Text(tables[name]!).substring(0, 16);
        b.writeln('- `tables/$name` (SHA-256 `$sha…`, ${tables[name]!.length} chars)');
      }
      for (final name in figures.keys.toList()..sort()) {
        final sha = sha256Text(figures[name]!).substring(0, 16);
        b.writeln('- `figures/$name` (SHA-256 `$sha…`, ${figures[name]!.length} chars)');
      }
    }
    if (notes.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## 5. Methodological Notes')
        ..writeln();
      for (final n in notes) {
        b.writeln('- $n');
      }
    }
    return b.toString();
  }

  /// Structured JSON manifest with checksums for every artifact file.
  Map<String, Object?> toManifest() {
    final files = _dataFiles();
    return {
      'schema': 'crispfolio.methods-appendix.v1',
      'title': title,
      'generated_at_utc': generatedAtUtc,
      'folio_version': folioVersion,
      'licences': licences,
      'provisional_ocr_share': double.parse(provisionalOcrShare.toStringAsFixed(4)),
      'packs': [for (final p in packs) p.toJson()],
      'recipes': recipes,
      'notes': notes,
      'artifacts': [
        for (final entry in files.entries)
          {
            'path': entry.key,
            'bytes': utf8.encode(entry.value).length,
            'sha256': sha256Text(entry.value),
          },
      ],
    };
  }

  /// Pretty-printed JSON string of [toManifest].
  String toManifestJson() => const JsonEncoder.withIndent('  ').convert(toManifest());

  /// Returns every relative file path and UTF-8 content in the Zenodo deposit bundle.
  Map<String, String> toBundleFiles() {
    final files = _dataFiles();
    return {...files, 'manifest.json': toManifestJson()};
  }

  Map<String, String> _dataFiles() {
    final files = <String, String>{
      'METHODS_APPENDIX.md': toMarkdown(),
      'CITATION.cff': toCitationCff(),
    };
    if (script.trim().isNotEmpty) {
      files['analysis.folio'] = '${script.trim()}\n';
    }
    if (recipes.isNotEmpty) {
      files['recipes.json'] = '${const JsonEncoder.withIndent('  ').convert(recipes)}\n';
    }
    for (final name in tables.keys.toList()..sort()) {
      files['tables/${_safeBundleName(name)}'] = tables[name]!;
    }
    for (final name in figures.keys.toList()..sort()) {
      files['figures/${_safeBundleName(name)}'] = figures[name]!;
    }
    return files;
  }
}

/// Builds a [MethodsAppendix] directly from opened [packs], optional `.folio`
/// [script], structured [recipes], CSV/TSV [tables], and SVG [figures] (`DH-43`).
MethodsAppendix buildMethodsAppendix({
  required String title,
  required List<Pack> packs,
  String folioVersion = '0.1.0',
  DateTime? generatedAt,
  Map<String, String> fileSha256ById = const {},
  String script = '',
  Map<String, Object?> recipes = const {},
  Map<String, String> tables = const {},
  Map<String, String> figures = const {},
  List<String> notes = const [],
  List<String> authors = const [],
}) {
  final ts = (generatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String();
  final digests = [
    for (final p in packs) PackProvenanceDigest.fromPack(p, fileSha256: fileSha256ById[p.info.id]),
  ]..sort((a, b) => a.packId.compareTo(b.packId));
  return MethodsAppendix(
    title: title,
    generatedAtUtc: ts,
    folioVersion: folioVersion,
    packs: digests,
    script: script,
    recipes: recipes,
    tables: tables,
    figures: figures,
    notes: notes,
    authors: authors,
  );
}

String _yamlQuote(String s) => '"${s.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

String _mdCell(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ').trim();

String _safeBundleName(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  return cleaned.isEmpty ? 'artifact.txt' : cleaned;
}
