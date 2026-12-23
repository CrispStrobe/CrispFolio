import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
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
