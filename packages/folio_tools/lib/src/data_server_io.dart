import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'commands.dart';
import 'library.dart';

/// Loopback-only (`127.0.0.1`) HTTP data bridge allowing R (`crispfolio.R`),
/// Python (`crispfolio.py`), or local notebooks to query an installed
/// CrispFolio library live without exporting intermediate files (DH-43).
///
/// Security invariants:
/// - Always binds strictly to [InternetAddress.loopbackIPv4] (`127.0.0.1`).
/// - Read-only GET endpoints only (no pack mutation or arbitrary shell access).
/// - Supports optional bearer/query [token] authentication.
class FolioDataServer {
  FolioDataServer._(this._server, this.library, this.token);

  final HttpServer _server;
  final Library library;
  final String? token;

  int get port => _server.port;
  String get baseUrl => 'http://127.0.0.1:$port';

  /// Starts a loopback-only HTTP data bridge on `127.0.0.1:[port]` (pass `0` for
  /// an OS-assigned ephemeral port).
  static Future<FolioDataServer> start(Library library, {int port = 7420, String? token}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    final bridge = FolioDataServer._(
      server,
      library,
      token == null || token.trim().isEmpty ? null : token.trim(),
    );
    unawaited(bridge._serve());
    return bridge;
  }

  Future<void> close({bool force = false}) => _server.close(force: force);

  Future<void> _serve() async {
    await for (final req in _server) {
      unawaited(_handle(req));
    }
  }

  static bool _constantTimeEquals(String a, String b) {
    final ab = utf8.encode(a);
    final bb = utf8.encode(b);
    var diff = ab.length ^ bb.length;
    final len = ab.length < bb.length ? ab.length : bb.length;
    for (var i = 0; i < len; i++) {
      diff |= ab[i] ^ bb[i];
    }
    return diff == 0;
  }

  static bool _isLoopbackHost(String? rawHost) {
    if (rawHost == null || rawHost.trim().isEmpty) return false;
    final host = rawHost.trim().toLowerCase();
    if (host == 'localhost' || host == '127.0.0.1' || host == '[::1]') return true;
    if (host.startsWith('localhost:')) return int.tryParse(host.substring(10)) != null;
    if (host.startsWith('127.0.0.1:')) return int.tryParse(host.substring(10)) != null;
    if (host.startsWith('[::1]:')) return int.tryParse(host.substring(6)) != null;
    return false;
  }

  static bool _isLoopbackOrigin(String origin) {
    final uri = Uri.tryParse(origin.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return false;
    final h = uri.host.toLowerCase();
    return h == '127.0.0.1' || h == 'localhost' || h == '::1';
  }

  bool _authorized(HttpRequest req) {
    final expected = token;
    if (expected == null) return true;
    final auth = req.headers.value(HttpHeaders.authorizationHeader) ?? '';
    if (auth.startsWith('Bearer ') && _constantTimeEquals(auth.substring(7), expected)) {
      return true;
    }
    final qpToken = req.uri.queryParameters['token'];
    if (qpToken != null && _constantTimeEquals(qpToken, expected)) return true;
    return false;
  }

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    res.headers
      ..set('X-Content-Type-Options', 'nosniff')
      ..set('Cache-Control', 'no-store');
    try {
      // Defend against DNS rebinding and cross-site browser requests.
      if (!_isLoopbackHost(req.headers.value(HttpHeaders.hostHeader))) {
        res.statusCode = HttpStatus.forbidden;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'error': 'Forbidden: loopback Host header required'}));
        await res.close();
        return;
      }
      final fetchSite = req.headers.value('sec-fetch-site')?.trim().toLowerCase();
      final origin = req.headers.value('origin');
      if (fetchSite == 'cross-site' || (origin != null && !_isLoopbackOrigin(origin))) {
        res.statusCode = HttpStatus.forbidden;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'error': 'Forbidden: cross-origin requests are not allowed'}));
        await res.close();
        return;
      }

      if (req.method != 'GET') {
        res.statusCode = HttpStatus.methodNotAllowed;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'error': 'Read-only data bridge: GET only'}));
        await res.close();
        return;
      }

      final path = req.uri.path;
      if (path == '/health') {
        res.headers.contentType = ContentType.json;
        res.write(
          jsonEncode({
            'ok': true,
            'server': 'crispfolio-data-bridge',
            'loopback_only': true,
            'port': port,
            'auth_required': token != null,
          }),
        );
        await res.close();
        return;
      }

      if (!_authorized(req)) {
        res.statusCode = HttpStatus.unauthorized;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'error': 'Unauthorized: supply Authorization: Bearer <token>'}));
        await res.close();
        return;
      }

      final qp = req.uri.queryParameters;

      if (path == '/client.R') {
        res.headers.contentType = ContentType('text', 'plain', charset: 'utf-8');
        res.write(generateRBridgeClient(baseUrl: baseUrl));
        await res.close();
        return;
      }
      if (path == '/client.py') {
        res.headers.contentType = ContentType('text', 'x-python', charset: 'utf-8');
        res.write(generatePythonBridgeClient(baseUrl: baseUrl));
        await res.close();
        return;
      }

      final mapped = _mapEndpoint(path, qp);
      if (mapped == null) {
        res.statusCode = HttpStatus.notFound;
        res.headers.contentType = ContentType.json;
        res.write(
          jsonEncode({
            'error': 'Unknown endpoint "$path"',
            'endpoints': [
              '/health',
              '/texts',
              '/dfm',
              '/keyness',
              '/concordance',
              '/reuse',
              '/sketch',
              '/appendix',
              '/graph/profile',
              '/graph/features',
              '/graph/values',
              '/graph/check',
              '/graph/search',
              '/graph/node',
              '/graph/traverse',
              '/graph/aggregate',
              '/client.R',
              '/client.py',
            ],
          }),
        );
        await res.close();
        return;
      }

      final (cmdName, args, rawFormat) = mapped;
      final cmd = commands.where((c) => c.name == cmdName).firstOrNull;
      if (cmd == null) {
        res.statusCode = HttpStatus.internalServerError;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'error': 'Command "$cmdName" unavailable'}));
        await res.close();
        return;
      }

      final result = await cmd.call(library, args);
      if (rawFormat != null && result['output'] is String) {
        res.headers.contentType = switch (rawFormat) {
          'csv' => ContentType('text', 'csv', charset: 'utf-8'),
          'tsv' || 'tidy' => ContentType('text', 'tab-separated-values', charset: 'utf-8'),
          'markdown' => ContentType('text', 'markdown', charset: 'utf-8'),
          'zenodo' => ContentType.json,
          _ => ContentType('text', 'plain', charset: 'utf-8'),
        };
        res.write(result['output'] as String);
      } else if (rawFormat == 'tsv' && result['tsv'] is String) {
        res.headers.contentType = ContentType('text', 'tab-separated-values', charset: 'utf-8');
        res.write(result['tsv'] as String);
      } else if (rawFormat == 'csv' && result['csv'] is String) {
        res.headers.contentType = ContentType('text', 'csv', charset: 'utf-8');
        res.write(result['csv'] as String);
      } else if (rawFormat == 'markdown' && result['markdown'] is String) {
        res.headers.contentType = ContentType('text', 'markdown', charset: 'utf-8');
        res.write(result['markdown'] as String);
      } else {
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode(result));
      }
      await res.close();
    } on _ForbiddenError catch (e) {
      res.statusCode = HttpStatus.forbidden;
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode({'error': e.message}));
      await res.close();
    } on UserError catch (e) {
      res.statusCode = HttpStatus.badRequest;
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode({'error': e.message}));
      await res.close();
    } on FormatException catch (e) {
      res.statusCode = HttpStatus.badRequest;
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode({'error': e.message}));
      await res.close();
    } catch (e) {
      res.statusCode = HttpStatus.internalServerError;
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode({'error': '$e'}));
      await res.close();
    }
  }

  (String cmdName, Json args, String? rawFormat)? _mapEndpoint(
    String path,
    Map<String, String> qp,
  ) {
    Json withParams(String cmdName, Map<String, String> defaults) {
      final cmd = commands.where((c) => c.name == cmdName).first;
      final out = <String, Object?>{};
      for (final p in cmd.params) {
        final raw = qp[p.name] ?? defaults[p.name];
        if (raw == null || raw.isEmpty) {
          if (p.fallback != null) out[p.name] = p.fallback;
          continue;
        }
        if (p.type == 'integer') {
          final parsed = int.tryParse(raw);
          if (parsed == null) throw UserError('Parameter "${p.name}" must be an integer');
          out[p.name] = parsed;
        } else {
          out[p.name] = raw;
        }
      }
      return out;
    }

    switch (path) {
      case '/texts':
        return ('texts', withParams('texts', const {}), null);
      case '/dfm':
        final fmt = (qp['format'] ?? 'csv').trim().toLowerCase();
        final args = withParams('matrix', {'text': 'all', 'format': fmt});
        return ('matrix', args, fmt == 'json' ? null : fmt);
      case '/keyness':
        return ('keyness', withParams('keyness', {'text': 'all', 'reference': 'all'}), null);
      case '/concordance':
        final fmt = (qp['format'] ?? 'json').trim().toLowerCase();
        final args = withParams('concordance', {'text': 'all'});
        return ('concordance', args, fmt == 'csv' ? 'csv' : null);
      case '/reuse':
        final promote = qp['promote']?.trim().toLowerCase();
        if (promote != null && promote.isNotEmpty && promote != 'no' && promote != 'false') {
          throw _ForbiddenError('Read-only data bridge: promote is not permitted over GET /reuse');
        }
        final args = withParams('reuse', {'text': 'all', 'promote': 'no'});
        args['promote'] = 'no';
        return ('reuse', args, null);
      case '/sketch':
        return ('sketch', withParams('sketch', {'text': 'all'}), null);
      case '/appendix':
        final fmt = (qp['format'] ?? 'markdown').trim().toLowerCase();
        final args = withParams('appendix', {'text': 'all', 'format': fmt});
        return ('appendix', args, fmt == 'json' ? null : fmt);
      case '/graph/profile':
        final fmt = (qp['format'] ?? 'json').trim().toLowerCase();
        final args = withParams('profile', {'format': fmt});
        return ('profile', args, fmt == 'markdown' ? 'markdown' : null);
      case '/graph/features':
        return ('features', withParams('features', const {}), null);
      case '/graph/values':
        return ('values', withParams('values', const {}), null);
      case '/graph/check':
        return (
          'graph-search',
          withParams('graph-search', {'dry_run': 'yes', 'format': 'json'}),
          null,
        );
      case '/graph/search':
        final fmt = (qp['format'] ?? 'json').trim().toLowerCase();
        final args = withParams('graph-search', {'format': fmt});
        return ('graph-search', args, fmt == 'tsv' ? 'tsv' : null);
      case '/graph/node':
        return ('node', withParams('node', const {}), null);
      case '/graph/traverse':
        return ('traverse', withParams('traverse', const {}), null);
      case '/graph/aggregate':
        final fmt = (qp['format'] ?? 'json').trim().toLowerCase();
        final args = withParams('graph-aggregate', {'format': fmt});
        return ('graph-aggregate', args, (fmt == 'tsv' || fmt == 'csv') ? fmt : null);
      default:
        return null;
    }
  }
}

class _ForbiddenError {
  const _ForbiddenError(this.message);
  final String message;
}
