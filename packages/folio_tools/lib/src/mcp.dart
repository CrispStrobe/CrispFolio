import 'dart:async';
import 'dart:convert';

import 'package:folio_core/folio_core.dart' show storeBuild;

import 'cancel.dart';
import 'commands.dart';
import 'library.dart';
import 'version.dart';

/// Revisions of the Model Context Protocol whose tool calls work as below.
const _revisions = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];

/// Version announced in MCP `serverInfo`, matching the app release.
const mcpServerVersion = folioVersion;

final _contextKey = Object();

class _RequestContext {
  _RequestContext(this.progress, {required this.forStore, required this.allowPrivateHistory});

  final void Function(num progress, {num? total, String? message})? progress;
  final bool forStore;
  final bool allowPrivateHistory;
  final token = CancellationToken();
}

/// The cancellation token for the current MCP request or CLI run, if any.
CancellationToken? currentCancellationToken() =>
    (Zone.current[_contextKey] as _RequestContext?)?.token ?? CancellationToken.current;

/// Whether the current command invocation originates from [McpServer].
bool isMcpRequest() => Zone.current[_contextKey] is _RequestContext;

/// Whether corpus-licence store gating applies to the current call.
bool isMcpStoreMode() =>
    storeBuild || ((Zone.current[_contextKey] as _RequestContext?)?.forStore ?? false);

/// Whether private local search history may be exposed in the current call.
/// CLI invocations default to true; MCP invocations default to false unless
/// opted in on [McpServer].
bool isMcpPrivateHistoryAllowed() =>
    (Zone.current[_contextKey] as _RequestContext?)?.allowPrivateHistory ?? true;

/// Whether the current MCP request has been cancelled by the client.
bool isRequestCancelled() => currentCancellationToken()?.isCancelled ?? false;

/// Registers [listener] to run if the current MCP request is cancelled.
void onRequestCancelled(void Function() listener) => currentCancellationToken()?.onCancel(listener);

/// Reports progress for the current MCP request when the client supplied a
/// `progressToken`.
void reportProgress(num progress, {num? total, String? message}) =>
    (Zone.current[_contextKey] as _RequestContext?)?.progress?.call(
      progress,
      total: total,
      message: message,
    );

/// Serves the commands as tools of the Model Context Protocol.
class McpServer {
  McpServer(
    this._library, {
    this.notify,
    this.forStore = storeBuild,
    this.allowPrivateHistory = false,
  });

  final Library _library;
  final void Function(String line)? notify;
  final bool forStore;
  final bool allowPrivateHistory;
  final _active = <Object?, _RequestContext>{};
  Future<void> _stored = Future.value();

  /// Does [work] after all work given before. Two commands that change the same
  /// text at the same time would undo each other's changes.
  Future<Json> _inTurn(Future<Json> Function() work) {
    final result = _stored.then((_) => work());
    _stored = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Answers one line of JSON, or returns null for a notification or cancelled
  /// request.
  Future<String?> handle(String line) async {
    final Object? message;
    try {
      message = jsonDecode(line);
    } on FormatException {
      return _error(null, -32700, 'Not JSON');
    }
    if (message is! Json || message['method'] is! String) {
      // Answers to requests are of no interest: this server sends none.
      if (message is Json && (message.containsKey('result') || message.containsKey('error'))) {
        return null;
      }
      return _error(null, -32600, 'Not a request');
    }
    final params = message['params'] is Json
        ? message['params'] as Json
        : const <String, Object?>{};
    if (!message.containsKey('id')) {
      if (message['method'] == 'notifications/cancelled' && params.containsKey('requestId')) {
        _active[params['requestId']]?.token.cancel();
      }
      return null;
    }
    final id = message['id'];
    switch (message['method']) {
      case 'initialize':
        final asked = params['protocolVersion'];
        return _result(id, {
          'protocolVersion': _revisions.contains(asked) ? asked : _revisions.first,
          'capabilities': {'tools': <String, Object?>{}},
          'serverInfo': {'name': 'crispfolio', 'version': mcpServerVersion},
          'instructions':
              'Classical and biblical texts with their editions. Start with list_texts. '
              'Quote only what a tool returned, and name edition and licence.',
        });
      case 'ping':
        return _result(id, const {});
      case 'tools/list':
        return _result(id, {
          'tools': [
            for (final c in commands)
              {
                'name': c.tool,
                'description': c.help,
                'inputSchema': c.inputSchema,
                'annotations': {'readOnlyHint': !c.stores, 'openWorldHint': c.online},
              },
          ],
        });
      case 'tools/call':
        final command = commands.where((c) => c.tool == params['name']).firstOrNull;
        if (command == null) return _error(id, -32602, 'Unknown tool "${params['name']}"');
        final arguments = params['arguments'] ?? const <String, Object?>{};
        if (arguments is! Json) return _error(id, -32602, 'Arguments must be an object');
        final token = params['_meta'] is Json ? (params['_meta']! as Json)['progressToken'] : null;
        final context = _RequestContext(
          token == null || notify == null
              ? null
              : (progress, {total, message}) => notify!(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'method': 'notifications/progress',
                    'params': {
                      'progressToken': token,
                      'progress': progress,
                      'total': ?total,
                      'message': ?message,
                    },
                  }),
                ),
          forStore: forStore,
          allowPrivateHistory: allowPrivateHistory,
        );
        _active[id] = context;
        try {
          Future<Json> run() async => context.token.isCancelled
              ? const {}
              : await runWithCancellation(
                  context.token,
                  () => runZoned(
                    () => command(_library, arguments),
                    zoneValues: {_contextKey: context},
                  ),
                );
          final result = await (command.stores ? _inTurn(run) : run());
          if (context.token.isCancelled) return null;
          return _result(id, {
            'content': [
              {'type': 'text', 'text': jsonEncode(result)},
            ],
            'structuredContent': result,
          });
        } on CancelledException {
          return null;
        } on UserError catch (e) {
          if (context.token.isCancelled) return null;
          return _result(id, {
            'content': [
              {'type': 'text', 'text': e.message},
            ],
            'isError': true,
          });
        } on Object catch (e) {
          if (context.token.isCancelled) return null;
          return _error(id, -32603, '$e');
        } finally {
          _active.remove(id);
        }
      default:
        return _error(id, -32601, 'Unknown method "${message['method']}"');
    }
  }

  static String _result(Object? id, Json result) =>
      jsonEncode({'jsonrpc': '2.0', 'id': id, 'result': result});

  static String _error(Object? id, int code, String message) => jsonEncode({
    'jsonrpc': '2.0',
    'id': id,
    'error': {'code': code, 'message': message},
  });
}
