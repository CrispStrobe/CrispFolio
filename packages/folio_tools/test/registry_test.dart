import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  test('nothing to download shares its id with something else', () async {
    final ids = [
      for (final e in catalogue) e.info().id,
      for (final m in allModels) m.id,
      for (final c in collections)
        for (final w in await worksOf(c)) w.id,
    ];
    final seen = <String>{};
    expect([
      for (final id in ids)
        if (!seen.add(id)) id,
    ], isEmpty);
  });

  test('every command has its own names and usable parameters', () {
    final names = [for (final c in commands) c.name];
    final tools = [for (final c in commands) c.tool];
    expect(names.toSet(), hasLength(names.length), reason: 'command line names');
    expect(tools.toSet(), hasLength(tools.length), reason: 'MCP tool names');
    for (final command in commands) {
      expect(command.help, isNotEmpty, reason: command.name);
      expect(command.inputSchema['type'], 'object');
      for (final p in command.params) {
        expect(['string', 'integer'], contains(p.type), reason: '${command.name}.${p.name}');
        expect(p.help, isNotEmpty, reason: '${command.name}.${p.name}');
      }
    }
  });
}
