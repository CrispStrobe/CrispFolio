import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

class _EmptyLib implements Library {
  @override
  final List<PackInfo> packs = const [];

  @override
  Future<Pack> open(String id) => throw UserError('Not installed: $id');
}

void main() {
  test(
    'MCP server exposes Quran resource, prompt, and all 5 tools with store-tier gating',
    () async {
      Future<Map<String, Object?>> rpc(
        McpServer srv,
        int id,
        String method, [
        Map<String, Object?>? params,
      ]) async {
        final raw = await srv.handle(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': id,
            'method': method,
            if (params != null) 'params': params,
          }),
        );
        return jsonDecode(raw!) as Map<String, Object?>;
      }

      // 1. Open build MCP server (Tier A + Tier B)
      final openMcp = McpServer(_EmptyLib(), forStore: false);
      final resList = (await rpc(openMcp, 1, 'resources/list'))['result'] as Map<String, Object?>;
      final uris = [for (final r in resList['resources'] as List) (r as Map)['uri']];
      expect(uris, contains('folio://quran/reference-system'));

      final readOpen =
          (await rpc(openMcp, 2, 'resources/read', {
                'uri': 'folio://quran/reference-system',
              }))['result']
              as Map<String, Object?>;
      final refJsonOpen =
          jsonDecode(((readOpen['contents'] as List).single as Map)['text'] as String)
              as Map<String, Object?>;
      expect(refJsonOpen['suras'], 114);
      expect(refJsonOpen['verses'], 6236);
      expect([
        for (final c in refJsonOpen['landmarkCodices'] as List) (c as Map)['id'],
      ], contains('cudl-ms-add-01125'));

      // 2. Store build MCP server (Tier A only — Tier B CUDL must be excluded)
      final storeMcp = McpServer(_EmptyLib(), forStore: true);
      final readStore =
          (await rpc(storeMcp, 3, 'resources/read', {
                'uri': 'folio://quran/reference-system',
              }))['result']
              as Map<String, Object?>;
      final refJsonStore =
          jsonDecode(((readStore['contents'] as List).single as Map)['text'] as String)
              as Map<String, Object?>;
      expect([
        for (final c in refJsonStore['landmarkCodices'] as List) (c as Map)['id'],
      ], isNot(contains('cudl-ms-add-01125')));

      // 3. Guided Quran prompt
      final prompts = (await rpc(openMcp, 4, 'prompts/list'))['result'] as Map<String, Object?>;
      expect([
        for (final p in prompts['prompts'] as List) (p as Map)['name'],
      ], contains('quran_verse_study'));
      final gotPrompt =
          (await rpc(openMcp, 5, 'prompts/get', {
                'name': 'quran_verse_study',
                'arguments': {'ref': '2:255'},
              }))['result']
              as Map<String, Object?>;
      expect(
        (((gotPrompt['messages'] as List).single as Map)['content'] as Map)['text'],
        contains('Q 2:255'),
      );

      // 4. Direct MCP tools/call for qiraat & quran_parallels
      final toolList = (await rpc(openMcp, 6, 'tools/list'))['result'] as Map<String, Object?>;
      final toolNames = [for (final t in toolList['tools'] as List) (t as Map)['name']];
      expect(
        toolNames,
        containsAll(['quran', 'tafsir', 'qiraat', 'quran_witnesses', 'quran_parallels']),
      );

      final callParallels =
          (await rpc(openMcp, 7, 'tools/call', {
                'name': 'quran_parallels',
                'arguments': {'ref': '19:18'},
              }))['result']
              as Map<String, Object?>;
      expect(callParallels['isError'], isNot(true));
      expect(
        (((callParallels['content'] as List).first as Map)['text'] as String),
        contains('Luke 1:26'),
      );
    },
  );
}
