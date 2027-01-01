import 'dart:convert';

import 'commands.dart';
import 'library.dart';
import 'script_runner.dart';
import 'version.dart';

/// Pure-Dart HTTP response returned by [DataBridgeRouter] (`DH-43`).
///
/// Kept free of `dart:io` so the bridge router and R/Python helper generators
/// work identically across CLI, Desktop, Mobile, and Web/Wasm.
class DataBridgeResponse {
  const DataBridgeResponse({required this.status, required this.contentType, required this.body});

  factory DataBridgeResponse.json(Object? data, {int status = 200}) => DataBridgeResponse(
    status: status,
    contentType: 'application/json; charset=utf-8',
    body: jsonEncode(data),
  );

  factory DataBridgeResponse.text(
    String body, {
    int status = 200,
    String contentType = 'text/plain; charset=utf-8',
  }) => DataBridgeResponse(status: status, contentType: contentType, body: body);

  final int status;
  final String contentType;
  final String body;
}

/// Pure-Dart request router for the local-only Desktop R / Python live data
/// bridge (`folio serve-data`, `DH-43`).
///
/// Endpoints:
/// - `GET /health` — server version & installed pack count
/// - `GET /texts` — JSON metadata of all installed packs
/// - `GET /dfm?text=...&unit=...&weighting=...&format=csv|json|mtx|tidy|docvars`
/// - `GET /tokens?text=<id>&format=csv|json&limit=<n>` — token stream with UD layers
/// - `GET /client/r` — thin R (`folio_bridge.R`) helper module
/// - `GET /client/python` — thin Python (`folio_bridge.py`) helper module
/// - `POST /run` — executes a `.folio` script via [FolioScriptSession] (JSON or CSV)
class DataBridgeRouter {
  DataBridgeRouter(this.library, {this.token, this.baseUrl = 'http://127.0.0.1:8787'});

  final Library library;
  final String? token;
  final String baseUrl;

  Future<DataBridgeResponse> handle({
    required String method,
    required String path,
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    String body = '',
  }) async {
    // Reject cross-origin browser requests to prevent DNS rebinding / CSRF.
    final origin = _header(headers, 'origin');
    if (origin != null && origin.trim().isNotEmpty) {
      return DataBridgeResponse.json({
        'error': 'Cross-origin browser requests are forbidden on local data bridge.',
      }, status: 403);
    }

    // Optional constant-time bearer token check (required for all routes except /health).
    if (token != null && token!.isNotEmpty && path != '/health') {
      final auth = _header(headers, 'authorization') ?? '';
      final expected = 'Bearer $token';
      if (!_constantTimeEquals(auth, expected)) {
        return DataBridgeResponse.json({'error': 'Unauthorized'}, status: 401);
      }
    }

    try {
      final upper = method.toUpperCase();
      if (upper == 'GET' && path == '/health') {
        return DataBridgeResponse.json({
          'ok': true,
          'service': 'crispfolio-data-bridge',
          'version': folioVersion,
          'texts': library.packs.length,
        });
      }
      if (upper == 'GET' && path == '/texts') {
        return DataBridgeResponse.json({
          'texts': [
            for (final p in library.packs)
              {
                'id': p.id,
                'title': p.title,
                'language': p.language,
                'licence': p.licence.id,
                'attribution': p.attribution,
                'source': p.source,
              },
          ],
        });
      }
      if (upper == 'GET' && path == '/client/r') {
        return DataBridgeResponse.text(
          generateRBridgeModule(baseUrl: baseUrl, token: token),
          contentType: 'text/plain; charset=utf-8',
        );
      }
      if (upper == 'GET' && path == '/client/python') {
        return DataBridgeResponse.text(
          generatePythonBridgeModule(baseUrl: baseUrl, token: token),
          contentType: 'text/x-python; charset=utf-8',
        );
      }
      if (upper == 'GET' && path == '/dfm') {
        final text = (query['text'] ?? 'all').trim();
        final args = <String, Object?>{
          'text': text.isEmpty ? 'all' : text,
          if (query['unit'] != null) 'unit': query['unit']!,
          if (query['weighting'] != null) 'weighting': query['weighting']!,
          if (query['by_part'] != null) 'by_part': query['by_part']!,
          if (query['min_freq'] != null) 'min_freq': int.tryParse(query['min_freq']!) ?? 1,
          if (query['max_features'] != null)
            'max_features': int.tryParse(query['max_features']!) ?? 500,
          if (query['queries'] != null) 'queries': query['queries']!,
          'format': query['format'] ?? 'csv',
        };
        final matrixCmd = commands.singleWhere((c) => c.name == 'matrix');
        final res = await matrixCmd(library, args);
        final fmt = (query['format'] ?? 'csv').trim().toLowerCase();
        if (fmt == 'json') {
          return DataBridgeResponse.json(res);
        }
        final out = res['output'] as String? ?? '';
        final ct = fmt == 'tidy'
            ? 'text/tab-separated-values; charset=utf-8'
            : fmt == 'mtx'
            ? 'text/plain; charset=utf-8'
            : 'text/csv; charset=utf-8';
        return DataBridgeResponse.text(out, contentType: ct);
      }
      if (upper == 'GET' && path == '/tokens') {
        final textId = (query['text'] ?? '').trim();
        if (textId.isEmpty) {
          return DataBridgeResponse.json({'error': 'Missing query parameter "text"'}, status: 400);
        }
        final pack = await library.open(textId);
        final limit = int.tryParse(query['limit'] ?? '') ?? pack.tokenCount;
        final capped = limit.clamp(0, pack.tokenCount);
        final fmt = (query['format'] ?? 'csv').trim().toLowerCase();
        final form = pack.layer('form');
        final lemma = pack.layer('lemma');
        final pos = pack.layer('pos');
        final morph = pack.layer('morph');
        final head = pack.layer('head');
        final rel = pack.layer('relation');

        // Build token-to-passage-ref lookup once in O(tokens).
        final refs = List<String>.filled(capped, '');
        for (var p = 0; p < pack.passageCount; p++) {
          final start = pack.start(p);
          final end = pack.end(p);
          final hi = end < capped ? end : capped;
          final ref = pack.refs[p];
          for (var i = start; i < hi; i++) {
            refs[i] = ref;
          }
        }

        if (fmt == 'json') {
          return DataBridgeResponse.json({
            'text': pack.info.id,
            'language': pack.info.language,
            'licence': pack.info.licence.id,
            'tokens': [
              for (var i = 0; i < capped; i++)
                {
                  'index': i,
                  'ref': refs[i],
                  'form': form?.value(i) ?? '',
                  'lemma': lemma?.value(i) ?? '',
                  'pos': pos?.value(i) ?? '',
                  'morph': morph?.value(i) ?? '',
                  'head': head?.value(i) ?? '',
                  'relation': rel?.value(i) ?? '',
                },
            ],
          });
        }

        final buf = StringBuffer('index,ref,form,lemma,pos,morph,head,relation\n');
        for (var i = 0; i < capped; i++) {
          buf.writeln(
            [
              '$i',
              _csvCell(refs[i]),
              _csvCell(form?.value(i) ?? ''),
              _csvCell(lemma?.value(i) ?? ''),
              _csvCell(pos?.value(i) ?? ''),
              _csvCell(morph?.value(i) ?? ''),
              _csvCell(head?.value(i) ?? ''),
              _csvCell(rel?.value(i) ?? ''),
            ].join(','),
          );
        }
        return DataBridgeResponse.text(buf.toString(), contentType: 'text/csv; charset=utf-8');
      }
      if (upper == 'POST' && path == '/run') {
        String script;
        final trimmed = body.trim();
        if (trimmed.startsWith('{')) {
          final decoded = jsonDecode(trimmed);
          if (decoded is! Map<String, Object?> || decoded['script'] is! String) {
            return DataBridgeResponse.json({
              'error': 'JSON body must include a string "script" field',
            }, status: 400);
          }
          script = decoded['script'] as String;
        } else {
          script = body;
        }
        final session = FolioScriptSession(library);
        final steps = await session.run(script);
        final fmt = (query['format'] ?? 'json').trim().toLowerCase();
        if (fmt == 'text' || fmt == 'csv') {
          final last = steps.isEmpty ? '' : steps.last.text;
          return DataBridgeResponse.text(
            last,
            contentType: fmt == 'csv' ? 'text/csv; charset=utf-8' : 'text/plain; charset=utf-8',
          );
        }
        return DataBridgeResponse.json({
          'ok': steps.every((s) => s.ok),
          'steps': [for (final s in steps) s.toJson()],
        });
      }
      return DataBridgeResponse.json({'error': 'Not found: $method $path'}, status: 404);
    } on UserError catch (e) {
      return DataBridgeResponse.json({'error': e.message}, status: 400);
    } catch (e) {
      return DataBridgeResponse.json({'error': '$e'}, status: 500);
    }
  }
}

/// Generates a thin, zero-extra-dependency R helper module (`folio_bridge.R`)
/// that connects to a local-only `folio serve-data` bridge (`DH-43`).
String generateRBridgeModule({String baseUrl = 'http://127.0.0.1:8787', String? token}) {
  final safeUrl = baseUrl.replaceAll('"', '');
  final safeTok = (token ?? '').replaceAll('"', '');
  return '''
# CrispFolio Local Data Bridge for R (DH-43)
# Start the local-only bridge first: folio serve-data --port=8787
# Usage:
#   source("folio_bridge.R")
#   conn <- folio_connect("$safeUrl", token = "$safeTok")
#   dfm_df <- folio_dfm(conn, text = "all", unit = "lemma", weighting = "per10k")
#   toks   <- folio_tokens(conn, text = "vulgata")

folio_connect <- function(base_url = "$safeUrl", token = "$safeTok") {
  list(base_url = sub("/\$", "", base_url), token = token)
}

.folio_headers <- function(conn) {
  if (!is.null(conn\$token) && nzchar(conn\$token)) {
    c(Authorization = paste("Bearer", conn\$token))
  } else {
    character(0)
  }
}

.folio_get_text <- function(conn, path) {
  url <- paste0(conn\$base_url, path)
  if (requireNamespace("curl", quietly = TRUE)) {
    h <- curl::new_handle()
    hdrs <- .folio_headers(conn)
    if (length(hdrs) > 0) curl::handle_setheaders(h, .list = as.list(hdrs))
    res <- curl::curl_fetch_memory(url, handle = h)
    if (res\$status_code >= 400) stop(rawToChar(res\$content))
    return(rawToChar(res\$content))
  }
  paste(readLines(url, warn = FALSE), collapse = "\\n")
}

folio_texts <- function(conn) {
  txt <- .folio_get_text(conn, "/texts")
  if (requireNamespace("jsonlite", quietly = TRUE)) {
    return(jsonlite::fromJSON(txt)\$texts)
  }
  txt
}

folio_dfm <- function(conn, text = "all", unit = "auto", weighting = "raw", max_features = 500) {
  q <- sprintf(
    "/dfm?text=%s&unit=%s&weighting=%s&max_features=%d&format=csv",
    utils::URLencode(text, reserved = TRUE),
    utils::URLencode(unit, reserved = TRUE),
    utils::URLencode(weighting, reserved = TRUE),
    as.integer(max_features)
  )
  csv <- .folio_get_text(conn, q)
  utils::read.csv(text = csv, check.names = FALSE, stringsAsFactors = FALSE)
}

folio_quanteda_dfm <- function(conn, text = "all", unit = "lemma", max_features = 500) {
  if (!requireNamespace("quanteda", quietly = TRUE)) {
    stop("Install quanteda to convert to a quanteda dfm object.")
  }
  df <- folio_dfm(conn, text = text, unit = unit, weighting = "raw", max_features = max_features)
  mat <- as.matrix(df[, -(1:2), drop = FALSE])
  rownames(mat) <- df\$doc_id
  quanteda::as.dfm(mat)
}

folio_tokens <- function(conn, text, limit = NULL) {
  q <- sprintf("/tokens?text=%s&format=csv", utils::URLencode(text, reserved = TRUE))
  if (!is.null(limit)) q <- paste0(q, "&limit=", as.integer(limit))
  csv <- .folio_get_text(conn, q)
  utils::read.csv(text = csv, stringsAsFactors = FALSE)
}

folio_run <- function(conn, script, format = "json") {
  url <- sprintf("%s/run?format=%s", conn\$base_url, utils::URLencode(format, reserved = TRUE))
  if (!requireNamespace("curl", quietly = TRUE)) {
    stop("Install the curl package to POST scripts to /run.")
  }
  h <- curl::new_handle(copypostfields = script)
  hdrs <- c(.folio_headers(conn), "Content-Type" = "text/plain; charset=utf-8")
  curl::handle_setheaders(h, .list = as.list(hdrs))
  res <- curl::curl_fetch_memory(url, handle = h)
  txt <- rawToChar(res\$content)
  if (res\$status_code >= 400) stop(txt)
  if (format == "json" && requireNamespace("jsonlite", quietly = TRUE)) {
    return(jsonlite::fromJSON(txt))
  }
  txt
}
''';
}

/// Generates a thin Python 3 helper module (`folio_bridge.py`) using only the
/// Python standard library (with optional `pandas` DataFrame conversion) (`DH-43`).
String generatePythonBridgeModule({String baseUrl = 'http://127.0.0.1:8787', String? token}) {
  final safeUrl = baseUrl.replaceAll('"', '');
  final safeTok = (token ?? '').replaceAll('"', '');
  return '''
"""CrispFolio Local Data Bridge for Python (DH-43).

Start the local-only bridge first:
    folio serve-data --port=8787

Example:
    from folio_bridge import FolioBridge
    fb = FolioBridge("$safeUrl", token="$safeTok")
    df = fb.dfm("all", unit="lemma", weighting="per10k")
"""
from __future__ import annotations

import io
import json
import urllib.parse
import urllib.request
from typing import Any


class FolioBridge:
    def __init__(self, base_url: str = "$safeUrl", token: str = "$safeTok") -> None:
        self.base_url = base_url.rstrip("/")
        self.token = token

    def _headers(self, content_type: str | None = None) -> dict[str, str]:
        headers: dict[str, str] = {}
        if self.token:
            headers["Authorization"] = f"Bearer {self.token}"
        if content_type:
            headers["Content-Type"] = content_type
        return headers

    def _get(self, path: str) -> str:
        req = urllib.request.Request(f"{self.base_url}{path}", headers=self._headers())
        with urllib.request.urlopen(req) as resp:
            return resp.read().decode("utf-8")

    def health(self) -> dict[str, Any]:
        return json.loads(self._get("/health"))

    def texts(self) -> list[dict[str, Any]]:
        return json.loads(self._get("/texts")).get("texts", [])

    def dfm(
        self,
        text: str = "all",
        unit: str = "auto",
        weighting: str = "raw",
        max_features: int = 500,
    ) -> Any:
        q = urllib.parse.urlencode(
            {
                "text": text,
                "unit": unit,
                "weighting": weighting,
                "max_features": max_features,
                "format": "csv",
            }
        )
        csv_text = self._get(f"/dfm?{q}")
        try:
            import pandas as pd  # type: ignore

            return pd.read_csv(io.StringIO(csv_text))
        except ImportError:
            return csv_text

    def tokens(self, text: str, limit: int | None = None) -> Any:
        params: dict[str, Any] = {"text": text, "format": "csv"}
        if limit is not None:
            params["limit"] = limit
        csv_text = self._get(f"/tokens?{urllib.parse.urlencode(params)}")
        try:
            import pandas as pd  # type: ignore

            return pd.read_csv(io.StringIO(csv_text))
        except ImportError:
            return csv_text

    def run(self, script: str, fmt: str = "json") -> Any:
        q = urllib.parse.urlencode({"format": fmt})
        req = urllib.request.Request(
            f"{self.base_url}/run?{q}",
            data=script.encode("utf-8"),
            headers=self._headers("text/plain; charset=utf-8"),
            method="POST",
        )
        with urllib.request.urlopen(req) as resp:
            body = resp.read().decode("utf-8")
        return json.loads(body) if fmt == "json" else body
''';
}

String? _header(Map<String, String> headers, String name) {
  final lower = name.toLowerCase();
  for (final e in headers.entries) {
    if (e.key.toLowerCase() == lower) return e.value;
  }
  return null;
}

bool _constantTimeEquals(String a, String b) {
  final ba = utf8.encode(a);
  final bb = utf8.encode(b);
  if (ba.length != bb.length) return false;
  var diff = 0;
  for (var i = 0; i < ba.length; i++) {
    diff |= ba[i] ^ bb[i];
  }
  return diff == 0;
}

String _csvCell(String s) {
  final guarded =
      s.isNotEmpty &&
          (s.startsWith('=') || s.startsWith('+') || s.startsWith('-') || s.startsWith('@'))
      ? "'$s"
      : s;
  if (guarded.contains(',') ||
      guarded.contains('"') ||
      guarded.contains('\n') ||
      guarded.contains('\r')) {
    return '"${guarded.replaceAll('"', '""')}"';
  }
  return guarded;
}
