import 'dart:async';
import 'dart:convert';

import 'package:folio_core/folio_core.dart';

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

/// Serves the commands as tools, corpus schemas/docs as resources, and query
/// workflows as prompts of the Model Context Protocol.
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
          'capabilities': {
            'tools': <String, Object?>{},
            'resources': <String, Object?>{},
            'prompts': <String, Object?>{},
          },
          'serverInfo': {'name': 'crispfolio', 'version': mcpServerVersion},
          'instructions':
              'Classical, biblical, Islamic, Judaic, and historical texts with annotated corpus '
              'graphs. Start with list_texts, then describe_corpus / list_features to discover '
              'node types and features before calling search_graph or aggregate_graph. '
              'Quote only what a tool returned, and always name edition and licence.',
        });
      case 'ping':
        return _result(id, const {});
      case 'resources/list':
        return _result(id, {
          'resources': [
            for (final p in _library.packs)
              if (!forStore || p.licence.availableInCorpus(forStore: true)) ...[
                {
                  'uri': 'folio://corpus/${p.id}/schema',
                  'name': '${p.title} — Graph Schema',
                  'description':
                      'Measured node types, overlapping hierarchy matrix, and feature inventory for '
                      '${p.id} (${p.language}, ${p.licence.id})',
                  'mimeType': 'application/json',
                },
                {
                  'uri': 'folio://corpus/${p.id}/docs',
                  'name': '${p.title} — Corpus Documentation',
                  'description':
                      'Structured Markdown feature guide and verified GraphQuery recipes for ${p.id}',
                  'mimeType': 'text/markdown',
                },
              ],
          ],
        });
      case 'resources/templates/list':
        return _result(id, {
          'resourceTemplates': const [
            {
              'uriTemplate': 'folio://corpus/{id}/schema',
              'name': 'Corpus Graph Schema (JSON)',
              'description': 'Measured node types, hierarchy overlaps, features, and edges',
              'mimeType': 'application/json',
            },
            {
              'uriTemplate': 'folio://corpus/{id}/docs',
              'name': 'Corpus Documentation (Markdown)',
              'description': 'Auto-generated feature guide and verified structural query recipes',
              'mimeType': 'text/markdown',
            },
            {
              'uriTemplate': 'folio://corpus/{id}/features/{feature}',
              'name': 'Feature Value Distribution (JSON)',
              'description': 'Exact frequency table and tagset glosses for one corpus feature',
              'mimeType': 'application/json',
            },
          ],
        });
      case 'resources/read':
        final uri = params['uri'];
        if (uri is! String) return _error(id, -32602, 'Missing resource uri');
        try {
          final content = await _readResource(uri);
          return _result(id, {
            'contents': [content],
          });
        } on UserError catch (e) {
          return _error(id, -32602, e.message);
        } on Object catch (e) {
          return _error(id, -32603, '$e');
        }
      case 'prompts/list':
        return _result(id, {
          'prompts': const [
            {
              'name': 'explore_corpus',
              'description':
                  'Guided workflow to inspect an unfamiliar annotated corpus schema and answer '
                  'structural/linguistic questions with exact verified queries.',
              'arguments': [
                {
                  'name': 'text',
                  'description': 'Installed pack ID (from list_texts)',
                  'required': true,
                },
                {
                  'name': 'question',
                  'description': 'Research question in natural language',
                  'required': false,
                },
              ],
            },
            {
              'name': 'graph_query_guide',
              'description':
                  'Concise reference for CrispFolio GraphQuery structural template syntax '
                  '(overlapping hierarchies, edges, quantifiers, aggregations).',
              'arguments': <Object?>[],
            },
          ],
        });
      case 'prompts/get':
        final promptName = params['name'];
        final args = params['arguments'] is Json
            ? params['arguments'] as Json
            : const <String, Object?>{};
        if (promptName == 'explore_corpus') {
          final textId = '${args['text'] ?? '<pack_id>'}';
          final q = args['question'] is String && (args['question']! as String).trim().isNotEmpty
              ? ' Research question: ${args['question']}'
              : '';
          return _result(id, {
            'description': 'Explore corpus "$textId" using exact structural graph queries.',
            'messages': [
              {
                'role': 'user',
                'content': {
                  'type': 'text',
                  'text':
                      'Explore installed corpus "$textId".$q\n'
                      '1. Call describe_corpus (or read folio://corpus/$textId/docs) to discover '
                      'exact node types, overlapping hierarchies, features, and edges.\n'
                      '2. Use feature_values to verify exact tag spellings before querying.\n'
                      '3. Run search_graph with count_only=yes first, or aggregate_graph for exact '
                      'frequency tables — never extrapolate counts from truncated samples.\n'
                      '4. Quote only verified tool output and always cite edition and licence.',
                },
              },
            ],
          });
        }
        if (promptName == 'graph_query_guide') {
          return _result(id, {
            'description': 'CrispFolio GraphQuery structural template syntax guide.',
            'messages': [
              {
                'role': 'user',
                'content': {
                  'type': 'text',
                  'text':
                      'CrispFolio GraphQuery syntax:\n'
                      '- Indentation implies containment (`[[`): a child line is embedded in its parent.\n'
                      '- Predicates: `feat=a|b`, `feat~folded`, `feat~/regex/`, `feat!=val`, '
                      '`feat>3`, `feat=1..5`, `feat*` (present), `!feat` (absent), `discontinuous=true`.\n'
                      '- Topological & node relations (between aliases `a:type` and `b:type`): '
                      '`[[` embeds, `]]` embedded in, `&&` overlaps, `<>` crosses boundary, '
                      '`==` same slots, `||` disjoint, `<:` adjacent before, `<<` precedes, '
                      '`=:` same start, `:=` same end, `::` same bounds, `#` / `!=` distinct nodes.\n'
                      '- Cross-node feature comparisons: `.feat.` / `.f1=f2.` (equal), '
                      '`.feat#.` / `.f1!=f2.` (different), `.f1<f2.`, `.f1<=f2.`, `.f1>f2.`, `.f1>=f2.`.\n'
                      '- Edges: `-edge>` (out), `<edge-` (in), `<edge>` (either direction), '
                      '`-edge[val]>`, `-edge*1..3>`.\n'
                      '- Quantifiers: `/without/ ... /-/`, `/with/ ... /-/`, `/or/ ... || ... /-/.\n'
                      '- Output options: pass `features: "feat1,feat2"` to project features on every '
                      'returned node and `fmt: "<otext-format>"` to choose a display format.',
                },
              },
            ],
          });
        }
        return _error(id, -32602, 'Unknown prompt "$promptName"');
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

  Future<Json> _readResource(String uri) async {
    final parsed = Uri.tryParse(uri);
    if (parsed == null || parsed.scheme != 'folio' || parsed.host != 'corpus') {
      throw UserError('Unsupported resource URI "$uri"');
    }
    final segs = parsed.pathSegments;
    if (segs.length < 2) throw UserError('Invalid corpus resource URI "$uri"');
    final packId = segs[0];
    final kind = segs[1];
    final pack = await _library.open(packId);
    if (forStore && !pack.info.licence.availableInCorpus(forStore: true)) {
      throw UserError(
        'Edition "${pack.info.id}" is not permitted in store/MCP scope (${pack.info.licence.id}).',
      );
    }
    final overlays = await overlaysFor(_library, packId, forStore: forStore);
    if (kind == 'schema' && segs.length == 2) {
      final profile = CorpusProfile.of(pack, overlays: overlays);
      return {
        'uri': uri,
        'mimeType': 'application/json',
        'text': const JsonEncoder.withIndent('  ').convert(profile.toJson()),
      };
    }
    if (kind == 'docs' && segs.length == 2) {
      final profile = CorpusProfile.of(pack, overlays: overlays);
      return {'uri': uri, 'mimeType': 'text/markdown', 'text': profile.toMarkdown()};
    }
    if (kind == 'features' && segs.length == 3) {
      final feat = segs[2];
      final g = CorpusGraph.of(pack, overlays: overlays);
      final isNodeFeat = g.nodeFeatureNames.contains(feat);
      final isEdgeFeat = !isNodeFeat && g.edgeFeatureNames.contains(feat);
      if (!isNodeFeat && !isEdgeFeat) {
        final available = [...g.nodeFeatureNames, ...g.edgeFeatureNames];
        throw UserError('Unknown feature "$feat" in "$packId". Available: ${available.join(', ')}');
      }
      final counts = isEdgeFeat ? g.edgeValueCounts(feat) : g.featureValueCounts(feat);
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
      final payload = {
        'source': {
          'id': pack.info.id,
          'title': pack.info.title,
          'licence': pack.info.licence.id,
          'attribution': pack.info.attribution,
        },
        if (overlays.isNotEmpty)
          'overlays': [
            for (final o in overlays)
              {
                'id': o.info.id,
                'title': o.info.title,
                'licence': o.info.licence.id,
                'attribution': o.info.attribution,
              },
          ],
        'feature': feat,
        'kind': isEdgeFeat ? 'edge' : 'node',
        'distinctCount': counts.length,
        'values': [
          for (final e in sorted.take(100))
            {'value': e.key, 'count': e.value, 'gloss': ?decodeKnownTag(feat, e.key)},
        ],
      };
      return {
        'uri': uri,
        'mimeType': 'application/json',
        'text': const JsonEncoder.withIndent('  ').convert(payload),
      };
    }
    throw UserError('Unknown resource path in "$uri"');
  }

  static String _result(Object? id, Json result) =>
      jsonEncode({'jsonrpc': '2.0', 'id': id, 'result': result});

  static String _error(Object? id, int code, String message) => jsonEncode({
    'jsonrpc': '2.0',
    'id': id,
    'error': {'code': code, 'message': message},
  });
}
