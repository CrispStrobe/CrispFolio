import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:folio_core/folio_core.dart';

import 'data_bridge.dart';
import 'library.dart';

/// Local-only (`127.0.0.1`) HTTP server hosting [DataBridgeRouter] for live
/// Desktop R and Python corpus sessions (`folio serve-data`, `DH-43`).
class FolioDataBridgeServer {
  FolioDataBridgeServer._(this._server, this.token);

  final HttpServer _server;
  final String token;

  int get port => _server.port;
  String get baseUrl => 'http://127.0.0.1:$port';

  /// Starts a loopback-only HTTP data bridge on `127.0.0.1:[port]`.
  ///
  /// When [token] is omitted, generates a 128-bit cryptographically random hex
  /// bearer token so only local processes given the token can query the bridge.
  static Future<FolioDataBridgeServer> start(Library library, {int port = 0, String? token}) async {
    final secret = (token != null && token.isNotEmpty) ? token : _randomHexToken(16);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    final bridge = FolioDataBridgeServer._(server, secret);
    final router = DataBridgeRouter(library, token: secret, baseUrl: bridge.baseUrl);

    server.listen((HttpRequest req) async {
      try {
        final headers = <String, String>{};
        req.headers.forEach((name, values) {
          headers[name.toLowerCase()] = values.join(', ');
        });
        final body = req.method.toUpperCase() == 'POST' ? await utf8.decoder.bind(req).join() : '';
        final res = await router.handle(
          method: req.method,
          path: req.uri.path,
          query: req.uri.queryParameters,
          headers: headers,
          body: body,
        );
        req.response.statusCode = res.status;
        req.response.headers.set(HttpHeaders.contentTypeHeader, res.contentType);
        req.response.headers.set('Cache-Control', 'no-store');
        req.response.write(res.body);
      } catch (e) {
        req.response.statusCode = 500;
        req.response.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
        req.response.write(jsonEncode({'error': '$e'}));
      } finally {
        await req.response.close();
      }
    });
    return bridge;
  }

  Future<void> close({bool force = false}) => _server.close(force: force);
}

/// Writes every artifact in a Zenodo-ready [MethodsAppendix] bundle safely
/// beneath [outDir] (`DH-43`).
Future<List<String>> writeMethodsAppendixBundle(MethodsAppendix appendix, String outDir) async {
  final root = Directory(outDir);
  await root.create(recursive: true);
  final written = <String>[];
  for (final entry in appendix.toBundleFiles().entries) {
    final rel = entry.key;
    if (rel.contains('..') || rel.startsWith('/') || rel.startsWith(r'\')) {
      throw ArgumentError('Refusing unsafe bundle path: $rel');
    }
    final target = File('${root.path}${Platform.pathSeparator}$rel');
    await target.parent.create(recursive: true);
    await target.writeAsString(entry.value);
    written.add(target.path);
  }
  return written;
}

String _randomHexToken(int byteCount) {
  final rng = Random.secure();
  final out = StringBuffer();
  for (var i = 0; i < byteCount; i++) {
    out.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return out.toString();
}
