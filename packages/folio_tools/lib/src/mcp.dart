import 'dart:convert';

import 'commands.dart';
import 'library.dart';

/// Revisions of the Model Context Protocol whose tool calls work as below.
const _revisions = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];

/// Serves the commands as tools of the Model Context Protocol.
class McpServer {
  McpServer(this._library);

  final Library _library;

  /// Answers one line of JSON, or returns null for a notification.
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
    if (!message.containsKey('id')) return null;
    final id = message['id'];
    final params = message['params'] is Json
        ? message['params'] as Json
        : const <String, Object?>{};
    switch (message['method']) {
      case 'initialize':
        final asked = params['protocolVersion'];
        return _result(id, {
          'protocolVersion': _revisions.contains(asked) ? asked : _revisions.first,
          'capabilities': {'tools': <String, Object?>{}},
          'serverInfo': {'name': 'crispfolio', 'version': '0.1.0'},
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
        try {
          final result = await command(_library, arguments);
          return _result(id, {
            'content': [
              {'type': 'text', 'text': jsonEncode(result)},
            ],
            'structuredContent': result,
          });
        } on UserError catch (e) {
          return _result(id, {
            'content': [
              {'type': 'text', 'text': e.message},
            ],
            'isError': true,
          });
        } on Exception catch (e) {
          return _error(id, -32603, '$e');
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
