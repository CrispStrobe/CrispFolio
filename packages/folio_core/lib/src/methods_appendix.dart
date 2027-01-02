import 'dart:convert';
import 'dart:typed_data';

import 'pack.dart';

// ---------------------------------------------------------------------------
// Pure-Dart RFC 6234 SHA-256 (zero external dependencies; works on Web/Wasm/VM)
// ---------------------------------------------------------------------------

const _sha256K = <int>[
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

int _rotr32(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

/// Computes the lowercase hex RFC 6234 SHA-256 digest of [bytes] in pure Dart.
String sha256Hex(List<int> bytes) {
  final len = bytes.length;
  final bitLen = len * 8;
  final padLen = ((len + 9 + 63) ~/ 64) * 64;
  final msg = Uint8List(padLen);
  for (var i = 0; i < len; i++) {
    msg[i] = bytes[i];
  }
  msg[len] = 0x80;
  // Write 64-bit big-endian bit length safely across both Dart VM and JS/Web.
  final hi = bitLen ~/ 0x100000000;
  final lo = bitLen & 0xffffffff;
  final bd = ByteData.sublistView(msg);
  bd.setUint32(padLen - 8, hi, Endian.big);
  bd.setUint32(padLen - 4, lo, Endian.big);

  var h0 = 0x6a09e667;
  var h1 = 0xbb67ae85;
  var h2 = 0x3c6ef372;
  var h3 = 0xa54ff53a;
  var h4 = 0x510e527f;
  var h5 = 0x9b05688c;
  var h6 = 0x1f83d9ab;
  var h7 = 0x5be0cd19;

  final w = Uint32List(64);
  for (var offset = 0; offset < padLen; offset += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = bd.getUint32(offset + i * 4, Endian.big);
    }
    for (var i = 16; i < 64; i++) {
      final s0 = _rotr32(w[i - 15], 7) ^ _rotr32(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final s1 = _rotr32(w[i - 2], 17) ^ _rotr32(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    var a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr32(e, 6) ^ _rotr32(e, 11) ^ _rotr32(e, 25);
      final ch = (e & f) ^ ((~e & 0xffffffff) & g);
      final temp1 = (h + s1 + ch + _sha256K[i] + w[i]) & 0xffffffff;
      final s0 = _rotr32(a, 2) ^ _rotr32(a, 13) ^ _rotr32(a, 22);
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

  String hex32(int v) => (v & 0xffffffff).toRadixString(16).padLeft(8, '0');
  return '${hex32(h0)}${hex32(h1)}${hex32(h2)}${hex32(h3)}'
      '${hex32(h4)}${hex32(h5)}${hex32(h6)}${hex32(h7)}';
}

// ---------------------------------------------------------------------------
// Zenodo-Ready Reproducible Methods Appendix (DH-43)
// ---------------------------------------------------------------------------

/// Provenance, rights, and checksum receipt for one pack included in a
/// [MethodsAppendix] (DH-43).
class AppendixPackReceipt {
  const AppendixPackReceipt({
    required this.id,
    required this.title,
    required this.language,
    required this.licenceId,
    required this.corpusTier,
    required this.attribution,
    required this.source,
    required this.sha256,
    required this.tokenCount,
    required this.passageCount,
    required this.layers,
    this.author,
    this.edition,
    this.revision,
    this.provisionalOcr = false,
  });

  final String id;
  final String title;
  final String? author;
  final String? edition;
  final String language;
  final String licenceId;
  final String corpusTier;
  final String attribution;
  final String source;
  final String? revision;
  final String sha256;
  final int tokenCount;
  final int passageCount;
  final List<String> layers;
  final bool provisionalOcr;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'author': ?author,
    'edition': ?edition,
    'language': language,
    'licence': licenceId,
    'corpus_tier': corpusTier,
    'attribution': attribution,
    'source': source,
    'revision': ?revision,
    'sha256': sha256,
    'tokens': tokenCount,
    'passages': passageCount,
    'layers': layers,
    'provisional_ocr': provisionalOcr,
  };
}

/// Self-contained reproducible research bundle combining corpus SHA-256
/// receipts, licences, `.folio` pipeline scripts, command recipes, and exported
/// CSV/TSV/SVG artifacts for publication or Zenodo archiving (DH-43).
class MethodsAppendix {
  const MethodsAppendix({
    required this.title,
    required this.generatedAtIso,
    required this.toolVersion,
    required this.packs,
    this.script,
    this.recipes = const {},
    this.artifacts = const {},
    this.notes = const [],
  });

  final String title;
  final String generatedAtIso;
  final String toolVersion;
  final List<AppendixPackReceipt> packs;
  final String? script;
  final Map<String, Object?> recipes;
  final Map<String, String> artifacts;
  final List<String> notes;

  int get totalTokens => packs.fold<int>(0, (s, p) => s + p.tokenCount);

  bool get containsProvisionalOcr => packs.any((p) => p.provisionalOcr);

  /// Conservative bundle licence summary: never overstates permissiveness when
  /// packs combine Tier A, Tier B (SA/NC), or excluded licences.
  String get recommendedZenodoLicence {
    final ids = {for (final p in packs) p.licenceId};
    if (ids.length == 1) return ids.single;
    if (packs.any((p) => p.corpusTier == 'excluded')) return 'other-closed';
    if (packs.any((p) => p.licenceId.contains('NC'))) return 'cc-by-nc-sa-4.0';
    if (packs.any((p) => p.licenceId.contains('SA'))) return 'cc-by-sa-4.0';
    return 'cc-by-4.0';
  }

  Map<String, Object?> toJson() => {
    'schema': 'crispfolio.methods_appendix/v1',
    'title': title,
    'generated_at': generatedAtIso,
    'tool': toolVersion,
    'total_tokens': totalTokens,
    'contains_provisional_ocr': containsProvisionalOcr,
    'packs': [for (final p in packs) p.toJson()],
    if (script != null && script!.trim().isNotEmpty) 'script': script,
    if (recipes.isNotEmpty) 'recipes': recipes,
    if (artifacts.isNotEmpty)
      'artifacts': {
        for (final e in artifacts.entries)
          e.key: {'bytes': utf8.encode(e.value).length, 'sha256': sha256Hex(utf8.encode(e.value))},
      },
    if (notes.isNotEmpty) 'notes': notes,
  };

  /// Exports Zenodo deposit metadata (`zenodo.json` compatible) preserving
  /// per-pack checksums, licences, and attributions.
  Map<String, Object?> toZenodoJson() => {
    'title': title,
    'upload_type': 'dataset',
    'publication_date': generatedAtIso.length >= 10
        ? generatedAtIso.substring(0, 10)
        : generatedAtIso,
    'license': recommendedZenodoLicence,
    'description':
        'Reproducible corpus linguistics and text-reuse methods appendix generated by '
        '$toolVersion covering ${packs.length} CrispFolio pack(s) ($totalTokens tokens). '
        'Individual source editions retain their original licences and attributions listed below.',
    'keywords': [
      'CrispFolio',
      'corpus linguistics',
      'digital humanities',
      'reproducible research',
      for (final lang in {for (final p in packs) p.language}) 'lang:$lang',
    ],
    'notes': [
      'Tool: $toolVersion',
      if (containsProvisionalOcr)
        'OCR provenance warning: one or more included packs contain provisional OCR.',
      for (final p in packs)
        'Pack ${p.id} (${p.licenceId}, tier ${p.corpusTier}): sha256:${p.sha256} — ${p.attribution}',
      ...notes,
    ].join('\n'),
    'crispfolio_appendix': toJson(),
  };

  /// Renders a publication-ready Markdown Methods Appendix.
  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# $title')
      ..writeln()
      ..writeln('- **Generated:** `$generatedAtIso`')
      ..writeln('- **Toolchain:** `$toolVersion`')
      ..writeln('- **Corpus scope:** ${packs.length} pack(s), $totalTokens tokens')
      ..writeln(
        '- **Suggested archive licence:** `$recommendedZenodoLicence` (per-pack licences govern individual source texts)',
      )
      ..writeln();

    if (containsProvisionalOcr) {
      final ocrIds = [
        for (final p in packs)
          if (p.provisionalOcr) '`${p.id}`',
      ].join(', ');
      buf
        ..writeln(
          '> **OCR Provenance Notice:** Provisional or flagged OCR is present in $ocrIds. '
          'Verify lexical frequency, keyness, and alignment results against page facsimiles before publication.',
        )
        ..writeln();
    }

    buf
      ..writeln('## 1. Corpus Sources, Licences & SHA-256 Receipts')
      ..writeln()
      ..writeln(
        '| Pack ID | Title | Lang | Tokens | Licence (Tier) | Pack SHA-256 (prefix) | Attribution |',
      )
      ..writeln('|---|---|---|---:|---|---|---|');
    for (final p in packs) {
      final shortSha = p.sha256.length >= 16 ? p.sha256.substring(0, 16) : p.sha256;
      final escAttr = p.attribution.replaceAll('|', r'\|');
      final escTitle = p.title.replaceAll('|', r'\|');
      buf.writeln(
        '| `${p.id}` | $escTitle | `${p.language}` | ${p.tokenCount} | '
        '`${p.licenceId}` (${p.corpusTier.toUpperCase()}) | `$shortSha…` | $escAttr |',
      );
    }
    buf.writeln();

    if (script != null && script!.trim().isNotEmpty) {
      buf
        ..writeln('## 2. Reproducible CrispFolio Pipeline Script (`.folio`)')
        ..writeln()
        ..writeln('```folio')
        ..writeln(script!.trim())
        ..writeln('```')
        ..writeln();
    }

    if (recipes.isNotEmpty) {
      buf
        ..writeln('## 3. Analysis Parameters & Recipes')
        ..writeln()
        ..writeln('```json')
        ..writeln(const JsonEncoder.withIndent('  ').convert(recipes))
        ..writeln('```')
        ..writeln();
    }

    if (artifacts.isNotEmpty) {
      buf
        ..writeln('## 4. Bundled Artifact Digests')
        ..writeln()
        ..writeln('| File | Bytes | SHA-256 |')
        ..writeln('|---|---:|---|');
      for (final e in artifacts.entries) {
        final raw = utf8.encode(e.value);
        buf.writeln('| `${e.key}` | ${raw.length} | `${sha256Hex(raw)}` |');
      }
      buf.writeln();
    }

    if (notes.isNotEmpty) {
      buf
        ..writeln('## 5. Methodological Notes')
        ..writeln();
      for (final n in notes) {
        buf.writeln('- $n');
      }
      buf.writeln();
    }

    return buf.toString().trimRight();
  }
}

bool _looksLikeProvisionalOcr(Pack pack) {
  for (final a in pack.annotations) {
    if (a.type == 'ocr-flagged' || a.type == 'ocr-quality' || a.type == 'ocr_warning') {
      return true;
    }
  }
  final hay = '${pack.info.source} ${pack.info.edition ?? ''} ${pack.info.notes.join(' ')}'
      .toLowerCase();
  return hay.contains('provisional ocr') ||
      hay.contains('ocr-flagged') ||
      hay.contains('unverified ocr') ||
      hay.contains('provider ocr');
}

/// Builds a Zenodo-ready [MethodsAppendix] over [packs] with exact pack-byte
/// SHA-256 digests, licence tiers, and optional script/recipes/artifacts (DH-43).
MethodsAppendix buildMethodsAppendix(
  List<Pack> packs, {
  String title = 'CrispFolio Reproducible Methods Appendix',
  String? script,
  Map<String, Object?> recipes = const {},
  Map<String, String> artifacts = const {},
  List<String> notes = const [],
  String? generatedAtIso,
  String toolVersion = 'CrispFolio Workbench',
}) {
  final receipts = <AppendixPackReceipt>[
    for (final p in packs)
      AppendixPackReceipt(
        id: p.info.id,
        title: p.info.title,
        author: p.info.author,
        edition: p.info.edition,
        language: p.info.language,
        licenceId: p.info.licence.id,
        corpusTier: p.info.licence.corpusTier.name,
        attribution: p.info.attribution,
        source: p.info.source,
        revision: p.info.revision,
        sha256: sha256Hex(p.bytes),
        tokenCount: p.tokenCount,
        passageCount: p.passageCount,
        layers: p.layerNames.toList()..sort(),
        provisionalOcr: _looksLikeProvisionalOcr(p),
      ),
  ];
  return MethodsAppendix(
    title: title,
    generatedAtIso: generatedAtIso ?? DateTime.now().toUtc().toIso8601String(),
    toolVersion: toolVersion,
    packs: receipts,
    script: script,
    recipes: recipes,
    artifacts: artifacts,
    notes: notes,
  );
}

// ---------------------------------------------------------------------------
// Thin R and Python Live Data Bridge Client Modules (DH-43)
// ---------------------------------------------------------------------------

/// Generates a lightweight R helper script (`crispfolio.R`) for querying a
/// local `folio serve-data` loopback bridge directly into `data.frame` /
/// `quanteda::dfm` objects (DH-43).
String generateRBridgeClient({String baseUrl = 'http://127.0.0.1:7420', String? token}) {
  final cleanUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
  final tokenExpr = token == null || token.isEmpty
      ? 'Sys.getenv("FOLIO_DATA_TOKEN", "")'
      : '"$token"';
  return '''
# CrispFolio Local R Data Bridge Client (DH-43)
# Start the local loopback bridge first: folio serve-data --port=7420
# Requires: jsonlite (optional: quanteda for dfm conversion)

folio_base_url <- "$cleanUrl"
folio_token <- $tokenExpr

.folio_url <- function(path, query = list()) {
  if (nzchar(folio_token)) query\$token <- folio_token
  if (length(query) == 0) return(paste0(folio_base_url, path))
  pairs <- vapply(names(query), function(k) {
    paste0(utils::URLencode(k, reserved = TRUE), "=",
           utils::URLencode(as.character(query[[k]]), reserved = TRUE))
  }, character(1))
  paste0(folio_base_url, path, "?", paste(pairs, collapse = "&"))
}

folio_texts <- function() {
  jsonlite::fromJSON(.folio_url("/texts"))
}

folio_dfm <- function(text = "all", unit = "auto", weighting = "raw", top = 500) {
  u <- .folio_url("/dfm", list(text = text, unit = unit, weighting = weighting, top = top, format = "csv"))
  df <- utils::read.csv(u, check.names = FALSE, stringsAsFactors = FALSE)
  rownames(df) <- df[[1]]
  df[[1]] <- NULL
  df
}

folio_quanteda_dfm <- function(text = "all", unit = "auto", top = 500) {
  mat <- as.matrix(folio_dfm(text = text, unit = unit, weighting = "raw", top = top))
  quanteda::as.dfm(mat)
}

folio_keyness <- function(text, reference = "all", sort = "welcht", limit = 50) {
  res <- jsonlite::fromJSON(.folio_url("/keyness", list(text = text, reference = reference, sort = sort, limit = limit)))
  as.data.frame(res\$keywords)
}

folio_concordance <- function(text, query, sort = "gdex", sample = 0, seed = 42, limit = 100) {
  u <- .folio_url("/concordance", list(text = text, query = query, sort = sort, sample = sample, seed = seed, limit = limit, format = "csv"))
  utils::read.csv(u, stringsAsFactors = FALSE)
}

folio_reuse <- function(text = "all", mode = "hybrid", feature = "auto", unattributed = "no", cluster_align = "no") {
  jsonlite::fromJSON(.folio_url("/reuse", list(
    text = text, mode = mode, feature = feature,
    unattributed = unattributed, cluster_align = cluster_align
  )))
}

folio_sketch <- function(text, word, pos = "", gdex = "no", over_time = "no") {
  q <- list(text = text, word = word, gdex = gdex, over_time = over_time)
  if (nzchar(pos)) q\$pos <- pos
  jsonlite::fromJSON(.folio_url("/sketch", q))
}

folio_appendix <- function(text = "all", format = "markdown") {
  paste(readLines(.folio_url("/appendix", list(text = text, format = format)), warn = FALSE), collapse = "\\n")
}

folio_graph_profile <- function(text, top = 10, samples = 3) {
  jsonlite::fromJSON(.folio_url("/graph/profile", list(text = text, top = top, samples = samples)))
}

folio_graph_features <- function(text, kind = "all") {
  jsonlite::fromJSON(.folio_url("/graph/features", list(text = text, kind = kind)))
}

folio_graph_values <- function(text, feature, type = "", limit = 30) {
  q <- list(text = text, feature = feature, limit = limit)
  if (nzchar(type)) q\$type <- type
  jsonlite::fromJSON(.folio_url("/graph/values", q))
}

folio_graph_check <- function(text, query, features = "", fmt = "") {
  q <- list(text = text, query = query)
  if (nzchar(features)) q\$features <- features
  if (nzchar(fmt)) q\$fmt <- fmt
  jsonlite::fromJSON(.folio_url("/graph/check", q))
}

folio_graph_search <- function(text, query, features = "", fmt = "", limit = 100, offset = 0) {
  q <- list(text = text, query = query, limit = limit, offset = offset, format = "tsv")
  if (nzchar(features)) q\$features <- features
  if (nzchar(fmt)) q\$fmt <- fmt
  utils::read.delim(.folio_url("/graph/search", q), comment.char = "#", stringsAsFactors = FALSE, check.names = FALSE)
}

folio_graph_node <- function(text, node = NULL, ref = "", type = "", features = "", fmt = "") {
  q <- list(text = text)
  if (!is.null(node)) q\$node <- node
  if (nzchar(ref)) q\$ref <- ref
  if (nzchar(type)) q\$type <- type
  if (nzchar(features)) q\$features <- features
  if (nzchar(fmt)) q\$fmt <- fmt
  jsonlite::fromJSON(.folio_url("/graph/node", q))
}

folio_graph_traverse <- function(text, node, relation, direction = "out", type = "", features = "", fmt = "", limit = 50) {
  q <- list(text = text, node = node, relation = relation, direction = direction, limit = limit)
  if (nzchar(type)) q\$type <- type
  if (nzchar(features)) q\$features <- features
  if (nzchar(fmt)) q\$fmt <- fmt
  jsonlite::fromJSON(.folio_url("/graph/traverse", q))
}

folio_graph_aggregate <- function(text, query, group_by, cross_by = "", node_index = 0, cross_node_index = NULL) {
  q <- list(text = text, query = query, group_by = group_by, node_index = node_index, format = "csv")
  if (nzchar(cross_by)) q\$cross_by <- cross_by
  if (!is.null(cross_node_index)) q\$cross_node_index <- cross_node_index
  utils::read.csv(.folio_url("/graph/aggregate", q), check.names = FALSE, stringsAsFactors = FALSE)
}
''';
}

/// Generates a zero-dependency Python 3 client (`crispfolio.py`) for querying a
/// local `folio serve-data` loopback bridge into dicts or `pandas.DataFrame`s (DH-43).
String generatePythonBridgeClient({String baseUrl = 'http://127.0.0.1:7420', String? token}) {
  final cleanUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
  final tokenArg = token == null || token.isEmpty ? 'None' : '"$token"';
  return '''
"""CrispFolio Local Python Data Bridge Client (DH-43).

Start the loopback bridge first:
    folio serve-data --port=7420
"""

from __future__ import annotations

import io
import json
import os
import urllib.parse
import urllib.request
from typing import Any


class FolioClient:
    def __init__(self, base_url: str = "$cleanUrl", token: str | None = $tokenArg) -> None:
        self.base_url = base_url.rstrip("/")
        self.token = token or os.environ.get("FOLIO_DATA_TOKEN")

    def _get(self, path: str, params: dict[str, Any] | None = None) -> bytes:
        qs = urllib.parse.urlencode({k: v for k, v in (params or {}).items() if v is not None and v != ""})
        url = f"{self.base_url}{path}" + (f"?{qs}" if qs else "")
        req = urllib.request.Request(url)
        if self.token:
            req.add_header("Authorization", f"Bearer {self.token}")
        with urllib.request.urlopen(req) as resp:
            return resp.read()

    def health(self) -> dict[str, Any]:
        return json.loads(self._get("/health"))

    def texts(self) -> dict[str, Any]:
        return json.loads(self._get("/texts"))

    def dfm_csv(self, text: str = "all", unit: str = "auto", weighting: str = "raw", top: int = 500) -> str:
        return self._get("/dfm", {"text": text, "unit": unit, "weighting": weighting, "top": top, "format": "csv"}).decode("utf-8")

    def dfm_dataframe(self, text: str = "all", unit: str = "auto", weighting: str = "raw", top: int = 500):
        import pandas as pd  # optional dependency
        return pd.read_csv(io.StringIO(self.dfm_csv(text=text, unit=unit, weighting=weighting, top=top)), index_col=0)

    def keyness(self, text: str, reference: str = "all", sort: str = "welcht", limit: int = 50) -> dict[str, Any]:
        return json.loads(self._get("/keyness", {"text": text, "reference": reference, "sort": sort, "limit": limit}))

    def concordance_csv(self, text: str, query: str, sort: str = "gdex", sample: int = 0, seed: int = 42, limit: int = 100) -> str:
        return self._get("/concordance", {
            "text": text, "query": query, "sort": sort,
            "sample": sample, "seed": seed, "limit": limit, "format": "csv",
        }).decode("utf-8")

    def reuse(self, text: str = "all", mode: str = "hybrid", feature: str = "auto", unattributed: str = "no", cluster_align: str = "no") -> dict[str, Any]:
        return json.loads(self._get("/reuse", {
            "text": text, "mode": mode, "feature": feature,
            "unattributed": unattributed, "cluster_align": cluster_align,
        }))

    def sketch(self, text: str, word: str, pos: str = "", gdex: str = "no", over_time: str = "no") -> dict[str, Any]:
        return json.loads(self._get("/sketch", {
            "text": text, "word": word, "pos": pos, "gdex": gdex, "over_time": over_time,
        }))

    def appendix(self, text: str = "all", fmt: str = "markdown") -> str:
        return self._get("/appendix", {"text": text, "format": fmt}).decode("utf-8")

    def graph_profile(self, text: str, top: int = 10, samples: int = 3) -> dict[str, Any]:
        return json.loads(self._get("/graph/profile", {"text": text, "top": top, "samples": samples}))

    def graph_features(self, text: str, kind: str = "all") -> dict[str, Any]:
        return json.loads(self._get("/graph/features", {"text": text, "kind": kind}))

    def graph_values(self, text: str, feature: str, node_type: str = "", limit: int = 30) -> dict[str, Any]:
        return json.loads(self._get("/graph/values", {"text": text, "feature": feature, "type": node_type, "limit": limit}))

    def graph_check(self, text: str, query: str, features: str = "", fmt: str = "") -> dict[str, Any]:
        return json.loads(self._get("/graph/check", {
            "text": text, "query": query, "features": features, "fmt": fmt,
        }))

    def graph_search(
        self,
        text: str,
        query: str,
        features: str = "",
        fmt: str = "",
        count_only: str = "no",
        offset: int = 0,
        limit: int = 100,
    ) -> dict[str, Any]:
        return json.loads(self._get("/graph/search", {
            "text": text, "query": query, "features": features, "fmt": fmt,
            "count_only": count_only, "offset": offset, "limit": limit, "format": "json",
        }))

    def graph_search_tsv(self, text: str, query: str, features: str = "", fmt: str = "", offset: int = 0, limit: int = 100) -> str:
        return self._get("/graph/search", {
            "text": text, "query": query, "features": features, "fmt": fmt,
            "offset": offset, "limit": limit, "format": "tsv",
        }).decode("utf-8")

    def graph_search_dataframe(self, text: str, query: str, features: str = "", fmt: str = "", offset: int = 0, limit: int = 100):
        import pandas as pd  # optional dependency
        return pd.read_csv(io.StringIO(self.graph_search_tsv(
            text=text, query=query, features=features, fmt=fmt, offset=offset, limit=limit,
        )), sep="\\t", comment="#")

    def graph_node(self, text: str, node: int | None = None, ref: str = "", node_type: str = "", features: str = "", fmt: str = "") -> dict[str, Any]:
        return json.loads(self._get("/graph/node", {
            "text": text, "node": node, "ref": ref, "type": node_type, "features": features, "fmt": fmt,
        }))

    def graph_traverse(
        self,
        text: str,
        node: int,
        relation: str,
        direction: str = "out",
        node_type: str = "",
        features: str = "",
        fmt: str = "",
        limit: int = 50,
    ) -> dict[str, Any]:
        return json.loads(self._get("/graph/traverse", {
            "text": text, "node": node, "relation": relation, "direction": direction,
            "type": node_type, "features": features, "fmt": fmt, "limit": limit,
        }))

    def graph_aggregate(
        self,
        text: str,
        query: str,
        group_by: str,
        cross_by: str = "",
        node_index: int = 0,
        cross_node_index: int | None = None,
    ) -> dict[str, Any]:
        return json.loads(self._get("/graph/aggregate", {
            "text": text, "query": query, "group_by": group_by, "cross_by": cross_by,
            "node_index": node_index, "cross_node_index": cross_node_index, "format": "json",
        }))

    def graph_aggregate_csv(
        self,
        text: str,
        query: str,
        group_by: str,
        cross_by: str = "",
        node_index: int = 0,
        cross_node_index: int | None = None,
    ) -> str:
        return self._get("/graph/aggregate", {
            "text": text, "query": query, "group_by": group_by, "cross_by": cross_by,
            "node_index": node_index, "cross_node_index": cross_node_index, "format": "csv",
        }).decode("utf-8")

    def graph_aggregate_dataframe(
        self,
        text: str,
        query: str,
        group_by: str,
        cross_by: str = "",
        node_index: int = 0,
        cross_node_index: int | None = None,
    ):
        import pandas as pd  # optional dependency
        return pd.read_csv(io.StringIO(self.graph_aggregate_csv(
            text=text, query=query, group_by=group_by, cross_by=cross_by,
            node_index=node_index, cross_node_index=cross_node_index,
        )))
''';
}
