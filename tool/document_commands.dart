// Run from the repository root after dart pub get.
import 'dart:io';

import 'package:folio_tools/folio_tools.dart' show commands;

String cell(String s) => s.replaceAll('|', r'\|').replaceAll(RegExp(r'\s+'), ' ');

String render() {
  final rows = commands.toList()..sort((a, b) => a.name.compareTo(b.name));
  final out = StringBuffer()
    ..writeln('# Shared command index')
    ..writeln()
    ..writeln(
      'Generated from the Dart registry by [document_commands.dart](../tool/document_commands.dart). '
      'For CLI-only operations and worked examples, see the [command guide](CLI_REFERENCE.md).',
    )
    ..writeln()
    ..writeln(
      'The registry contains ${rows.length} shared commands. An asterisk marks a required argument. '
      'Defaults appear after an equals sign. Use `folio help NAME` or MCP `tools/list` for descriptions and types.',
    )
    ..writeln()
    ..writeln('| CLI | MCP tool | Parameters |')
    ..writeln('|---|---|---|');
  for (final c in rows) {
    final params = c.params
        .map((p) {
          final suffix = p.required
              ? '*'
              : p.fallback == null
              ? ''
              : '=${p.fallback}';
          return '`${cell(p.name + suffix)}`';
        })
        .join(', ');
    out.writeln('| `folio ${c.name}` | `${c.tool}` | ${params.isEmpty ? '—' : params} |');
  }
  return out.toString();
}

void main(List<String> args) {
  final target = File('docs/COMMAND_INDEX.md');
  final output = render();
  if (args.isEmpty) {
    target.writeAsStringSync(output);
  } else if (args.length == 1 && args.single == '--check') {
    if (!target.existsSync() || target.readAsStringSync() != output) {
      stderr.writeln('Run dart run tool/document_commands.dart to refresh the index.');
      exitCode = 1;
    }
  } else {
    stderr.writeln('Usage: dart run tool/document_commands.dart [--check]');
    exitCode = 64;
  }
}
