import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'commands.dart';
import 'library.dart';

/// A clickable passage link extracted from a [ScriptStepResult] for GUI jump-to-reader.
typedef ScriptPassageLink = ({String textId, String ref, String label});

/// Execution outcome of a single statement in a [FolioScriptSession] (DH-37).
class ScriptStepResult {
  const ScriptStepResult({
    required this.source,
    required this.commandName,
    required this.text,
    required this.elapsedMs,
    this.assignedVar,
    this.data,
    this.rows = const [],
    this.passageLinks = const [],
    this.error,
  });

  final String source;
  final String commandName;
  final String? assignedVar;
  final Object? data;
  final String text;
  final List<Map<String, Object?>> rows;
  final List<ScriptPassageLink> passageLinks;
  final int elapsedMs;
  final String? error;

  bool get ok => error == null;

  Map<String, Object?> toJson() => {
    'source': source,
    'command': commandName,
    'assigned_var': ?assignedVar,
    'ok': ok,
    'elapsed_ms': elapsedMs,
    'error': ?error,
    'text': text,
    if (data != null) 'data': data,
  };
}

/// Stateful, pure-Dart workbench script & REPL session shared identically by
/// `folio run`, `folio shell`, and the Flutter GUI `ConsolePage` (DH-37).
class FolioScriptSession {
  FolioScriptSession(this.library);

  final Library library;
  final Map<String, Object?> variables = {};
  final List<ScriptStepResult> history = [];

  /// Executes all statements in [script] sequentially, returning one
  /// [ScriptStepResult] per statement.
  Future<List<ScriptStepResult>> run(String script) async {
    final List<ScriptStatement> statements;
    try {
      statements = parseFolioScript(script);
    } on FormatException catch (e) {
      final err = ScriptStepResult(
        source: script.trim(),
        commandName: 'parse',
        text: 'Syntax error: ${e.message}',
        elapsedMs: 0,
        error: e.message,
      );
      history.add(err);
      return [err];
    }

    final results = <ScriptStepResult>[];
    for (final stmt in statements) {
      final res = await _evalStatement(stmt);
      history.add(res);
      results.add(res);
      if (!res.ok) break;
    }
    return results;
  }

  Future<ScriptStepResult> _evalStatement(ScriptStatement stmt) async {
    final sw = Stopwatch()..start();
    try {
      if (stmt.literalValue != null) {
        final value = _interpolate(stmt.literalValue!);
        if (stmt.assignTo != null) variables[stmt.assignTo!] = value;
        sw.stop();
        return ScriptStepResult(
          source: stmt.source,
          commandName: 'let',
          assignedVar: stmt.assignTo,
          data: value,
          text: '\$${stmt.assignTo} = "$value"',
          elapsedMs: sw.elapsedMilliseconds,
        );
      }

      if (stmt.stages.isEmpty) {
        sw.stop();
        return ScriptStepResult(
          source: stmt.source,
          commandName: 'noop',
          text: '',
          elapsedMs: sw.elapsedMilliseconds,
        );
      }

      final first = stmt.stages.first;
      Object? currentData;
      String currentText;
      String cmdName = first.name;

      if (first.isVariableRef) {
        if (!variables.containsKey(first.name)) {
          throw UserError(
            'Unknown variable "\$${first.name}". Run "vars" to list bound variables.',
          );
        }
        currentData = variables[first.name];
        currentText = _formatGeneric(currentData);
        cmdName = '\$${first.name}';
      } else {
        final (data, text) = await _runPrimaryStage(first);
        currentData = data;
        currentText = text;
      }

      for (var i = 1; i < stmt.stages.length; i++) {
        final (nextData, nextText) = _applyPipe(stmt.stages[i], currentData);
        currentData = nextData;
        currentText = nextText;
      }

      if (stmt.assignTo != null) {
        variables[stmt.assignTo!] = currentData;
      }

      final rows = _extractRows(currentData);
      final links = _extractPassageLinks(rows, currentData);
      sw.stop();
      return ScriptStepResult(
        source: stmt.source,
        commandName: cmdName,
        assignedVar: stmt.assignTo,
        data: currentData,
        text: currentText,
        rows: rows,
        passageLinks: links,
        elapsedMs: sw.elapsedMilliseconds,
      );
    } on UserError catch (e) {
      sw.stop();
      return ScriptStepResult(
        source: stmt.source,
        commandName: stmt.stages.isEmpty ? 'script' : stmt.stages.first.name,
        assignedVar: stmt.assignTo,
        text: e.message,
        elapsedMs: sw.elapsedMilliseconds,
        error: e.message,
      );
    } on FormatException catch (e) {
      sw.stop();
      return ScriptStepResult(
        source: stmt.source,
        commandName: stmt.stages.isEmpty ? 'script' : stmt.stages.first.name,
        assignedVar: stmt.assignTo,
        text: e.message,
        elapsedMs: sw.elapsedMilliseconds,
        error: e.message,
      );
    } catch (e) {
      sw.stop();
      return ScriptStepResult(
        source: stmt.source,
        commandName: stmt.stages.isEmpty ? 'script' : stmt.stages.first.name,
        assignedVar: stmt.assignTo,
        text: '$e',
        elapsedMs: sw.elapsedMilliseconds,
        error: '$e',
      );
    }
  }

  Future<(Object?, String)> _runPrimaryStage(ScriptStage stage) async {
    final name = stage.name.toLowerCase();
    final pos = [for (final p in stage.positional) _interpolate(p)];
    final named = {for (final e in stage.named.entries) e.key: _interpolate(e.value)};

    if (name == 'help') {
      if (pos.isNotEmpty) {
        final target = pos.first.toLowerCase();
        final cmd = commands.where((c) => c.name == target).firstOrNull;
        if (cmd == null) {
          throw UserError('Unknown command "$target". Run "help" to list commands.');
        }
        final lines = <String>[
          '${cmd.name} (MCP: ${cmd.tool})',
          cmd.help,
          '',
          'Parameters:',
          for (final p in cmd.params)
            '  ${p.name} (${p.type}${p.required
                ? ', required'
                : p.fallback != null
                ? ', default=${p.fallback}'
                : ''}): ${p.help}',
        ];
        final out = lines.join('\n');
        return ({'command': cmd.name, 'help': out}, out);
      }
      final names = [for (final c in commands) c.name]..sort();
      final text = [
        'CrispFolio Workbench Console (DH-37)',
        'Built-ins: texts, vars, clear, help [cmd]',
        'Pipe operators: | filter <field><op><val> | sort <field> [asc|desc] | take <n> | count [by=<field>] | select <f1,f2> | csv | tsv | json',
        'Variables: \$x = "vul,aug"   or   \$hits = reuse \$x mode=verbatim',
        '',
        'Commands (${names.length}): ${names.join(', ')}',
      ].join('\n');
      return ({'commands': names}, text);
    }

    if (name == 'texts') {
      final rows = [
        for (final p in library.packs)
          {'id': p.id, 'title': p.title, 'language': p.language, 'licence': p.licence.id},
      ];
      final lines = [
        '${rows.length} installed texts',
        for (final r in rows) '  ${r['id']}  [${r['language']}]  ${r['title']} (${r['licence']})',
      ];
      return ({'items': rows}, lines.join('\n'));
    }

    if (name == 'vars') {
      final rows = [
        for (final e in variables.entries)
          {
            'name': '\$${e.key}',
            'type': e.value.runtimeType.toString(),
            'rows': _extractRows(e.value).length,
          },
      ];
      final lines = rows.isEmpty
          ? ['(no bound variables)']
          : [for (final r in rows) '  ${r['name']}: ${r['type']} (${r['rows']} rows)'];
      return ({'items': rows}, lines.join('\n'));
    }

    if (name == 'clear') {
      variables.clear();
      return ({'cleared': true}, 'Cleared all session variables.');
    }

    final command = commands.where((c) => c.name == name).firstOrNull;
    if (command == null) {
      throw UserError('Unknown command "$name". Run "help" to see available commands.');
    }

    final args = <String, Object?>{};
    named.forEach((k, v) => args[k] = v);
    var posIdx = 0;
    for (final p in command.params) {
      if (posIdx >= pos.length) break;
      if (args.containsKey(p.name)) continue;
      args[p.name] = pos[posIdx++];
    }
    if (posIdx < pos.length) {
      throw UserError('Too many positional arguments for "${command.name}"');
    }

    final result = await command(library, args);
    if (command.name == 'research' && result['selected'] is String) {
      final tables = result['tables'] as Json;
      return (tables[result['selected']], command.show(result));
    }
    return (result, command.show(result));
  }

  (Object?, String) _applyPipe(ScriptStage stage, Object? data) {
    final op = stage.name.toLowerCase();
    final rows = _extractRows(data);

    switch (op) {
      case 'take' || 'head':
        final n = int.tryParse(
          stage.positional.isNotEmpty ? _interpolate(stage.positional.first) : '10',
        );
        if (n == null || n < 0) throw UserError('$op expects a non-negative integer');
        final sliced = rows.take(n).toList();
        final out = {'items': sliced, 'count': sliced.length};
        return (out, _formatRows(sliced));

      case 'filter' || 'where':
        if (stage.positional.isEmpty && stage.named.isEmpty) {
          throw UserError('filter expects a predicate like "score>=5" or "tier==verbatim"');
        }
        final expr = stage.positional.isNotEmpty
            ? _interpolate(stage.positional.join(' '))
            : '${stage.named.keys.first}==${_interpolate(stage.named.values.first)}';
        final filtered = _filterRows(rows, expr);
        final out = {'items': filtered, 'count': filtered.length};
        return (out, _formatRows(filtered));

      case 'sort':
        if (stage.positional.isEmpty) throw UserError('sort expects a field name');
        final field = _interpolate(stage.positional.first);
        final desc = stage.positional.length > 1
            ? _interpolate(stage.positional[1]).toLowerCase() == 'desc'
            : (stage.named['order']?.toLowerCase() != 'asc');
        final sorted = [...rows]
          ..sort((a, b) {
            final va = _dotGet(a, field);
            final vb = _dotGet(b, field);
            final cmp = _compareValues(va, vb);
            return desc ? -cmp : cmp;
          });
        final out = {'items': sorted, 'count': sorted.length};
        return (out, _formatRows(sorted));

      case 'count':
        final by = stage.named['by'] != null
            ? _interpolate(stage.named['by']!)
            : (stage.positional.isNotEmpty ? _interpolate(stage.positional.first) : null);
        if (by == null || by.isEmpty) {
          final out = {'count': rows.length};
          return (out, '${rows.length} rows');
        }
        final counts = <String, int>{};
        for (final r in rows) {
          final k = '${_dotGet(r, by) ?? '(empty)'}';
          counts[k] = (counts[k] ?? 0) + 1;
        }
        final entries = counts.entries.toList()
          ..sort(
            (a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key),
          );
        final grouped = [
          for (final e in entries) {'group': e.key, 'count': e.value},
        ];
        return ({'items': grouped, 'by': by, 'total': rows.length}, _formatRows(grouped));

      case 'select':
        if (stage.positional.isEmpty) throw UserError('select expects comma-separated field names');
        final fields = _interpolate(
          stage.positional.join(','),
        ).split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
        final projected = [
          for (final r in rows) {for (final f in fields) f: _dotGet(r, f)},
        ];
        return ({'items': projected, 'count': projected.length}, _formatRows(projected));

      case 'csv':
        final csv = _rowsToDelimited(rows, ',');
        return (csv, csv);

      case 'tsv':
        final tsv = _rowsToDelimited(rows, '\t');
        return (tsv, tsv);

      case 'json':
        final pretty = const JsonEncoder.withIndent('  ').convert(data);
        return (data, pretty);

      default:
        throw UserError(
          'Unknown pipe operator "$op". Available: filter, sort, take, head, count, select, csv, tsv, json',
        );
    }
  }

  String _interpolate(String raw) {
    return raw.replaceAllMapped(RegExp(r'\$([A-Za-z_][A-Za-z0-9_]*)'), (m) {
      final key = m[1]!;
      if (!variables.containsKey(key)) return m[0]!;
      final val = variables[key];
      if (val is String) return val;
      if (val is num || val is bool) return '$val';
      return jsonEncode(val);
    });
  }

  static List<Map<String, Object?>> _extractRows(Object? data) {
    if (data is List) {
      return [
        for (final item in data)
          if (item is Map) item.cast<String, Object?>(),
      ];
    }
    if (data is Map) {
      for (final key in const [
        'items',
        'matches',
        'rows',
        'hits',
        'entries',
        'clusters',
        'documents',
        'series',
        'lines',
        'results',
      ]) {
        final v = data[key];
        if (v is List) {
          return [
            for (final item in v)
              if (item is Map) item.cast<String, Object?>(),
          ];
        }
      }
      return [data.cast<String, Object?>()];
    }
    return const [];
  }

  static List<ScriptPassageLink> _extractPassageLinks(
    List<Map<String, Object?>> rows,
    Object? data,
  ) {
    final links = <ScriptPassageLink>[];
    final seen = <String>{};
    String? defaultText;
    if (data is Map && data['sources'] is List && (data['sources'] as List).length == 1) {
      final src = (data['sources'] as List).first;
      if (src is Map && src['id'] is String) defaultText = src['id'] as String;
    }

    void addLink(String? textId, String? ref, String label) {
      if (textId == null || textId.isEmpty || ref == null || ref.isEmpty) return;
      final k = '$textId::$ref';
      if (seen.add(k) && links.length < 30) {
        links.add((textId: textId, ref: ref, label: label));
      }
    }

    for (final r in rows) {
      final textId = (r['text'] as String?) ?? (r['pack_id'] as String?) ?? defaultText;
      final ref = (r['ref'] as String?) ?? (r['sample_ref'] as String?);
      if (textId != null && ref != null) {
        addLink(textId, ref, '$textId $ref');
      }
      for (final role in ['source', 'target']) {
        final id = r['${role}_id'], at = r['${role}_ref'];
        if (id is String && at is String) addLink(id, at, '$id $at');
      }
      if (r['source'] is Map) {
        final s = (r['source'] as Map).cast<String, Object?>();
        addLink(s['text'] as String?, s['ref'] as String?, '${s['text']} ${s['ref']}');
      }
      if (r['target'] is Map) {
        final t = (r['target'] as Map).cast<String, Object?>();
        addLink(t['text'] as String?, t['ref'] as String?, '${t['text']} ${t['ref']}');
      }
    }
    return links;
  }

  static Object? _dotGet(Map<String, Object?> row, String path) {
    Object? cur = row;
    for (final seg in path.split('.')) {
      if (cur is Map && cur.containsKey(seg)) {
        cur = cur[seg];
      } else {
        return null;
      }
    }
    return cur;
  }

  static final _predRe = RegExp(r'^([A-Za-z0-9_.\-]+)\s*(==|!=|>=|<=|>|<|~|=)\s*(.+)$');

  static List<Map<String, Object?>> _filterRows(List<Map<String, Object?>> rows, String expr) {
    final m = _predRe.firstMatch(expr.trim());
    if (m == null) {
      throw UserError('Invalid filter "$expr": expected <field><op><value> (e.g. score>=5)');
    }
    final field = m[1]!;
    final op = m[2]!;
    var rawVal = m[3]!.trim();
    if (rawVal.length >= 2 &&
        ((rawVal.startsWith('"') && rawVal.endsWith('"')) ||
            (rawVal.startsWith("'") && rawVal.endsWith("'")))) {
      rawVal = rawVal.substring(1, rawVal.length - 1);
    }
    final numVal = num.tryParse(rawVal);

    return [
      for (final r in rows)
        if (_matchesPred(_dotGet(r, field), op, rawVal, numVal)) r,
    ];
  }

  static bool _matchesPred(Object? actual, String op, String rawVal, num? numVal) {
    if (actual == null) return op == '!=';
    final actualNum = actual is num ? actual : num.tryParse('$actual');
    if (numVal != null && actualNum != null) {
      return switch (op) {
        '==' || '=' => actualNum == numVal,
        '!=' => actualNum != numVal,
        '>' => actualNum > numVal,
        '>=' => actualNum >= numVal,
        '<' => actualNum < numVal,
        '<=' => actualNum <= numVal,
        '~' => '$actual'.toLowerCase().contains(rawVal.toLowerCase()),
        _ => false,
      };
    }
    final s = '$actual';
    return switch (op) {
      '==' || '=' => s.toLowerCase() == rawVal.toLowerCase(),
      '!=' => s.toLowerCase() != rawVal.toLowerCase(),
      '~' => s.toLowerCase().contains(rawVal.toLowerCase()),
      '>' => s.compareTo(rawVal) > 0,
      '>=' => s.compareTo(rawVal) >= 0,
      '<' => s.compareTo(rawVal) < 0,
      '<=' => s.compareTo(rawVal) <= 0,
      _ => false,
    };
  }

  static int _compareValues(Object? a, Object? b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    final na = a is num ? a : num.tryParse('$a');
    final nb = b is num ? b : num.tryParse('$b');
    if (na != null && nb != null) return na.compareTo(nb);
    return '$a'.compareTo('$b');
  }

  static String _formatRows(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return '(0 rows)';
    final lines = <String>['${rows.length} rows'];
    for (final r in rows.take(40)) {
      final flat = [
        for (final e in r.entries)
          if (e.value is! List) '${e.key}=${e.value is Map ? jsonEncode(e.value) : e.value}',
      ].join(' · ');
      lines.add('  $flat');
    }
    if (rows.length > 40) lines.add('  … (+${rows.length - 40} more)');
    return lines.join('\n');
  }

  static String _rowsToDelimited(List<Map<String, Object?>> rows, String sep) {
    if (rows.isEmpty) return '';
    final cols = <String>[];
    final seen = <String>{};
    for (final r in rows) {
      for (final k in r.keys) {
        if (seen.add(k)) cols.add(k);
      }
    }
    String cell(Object? v) {
      final s = v == null ? '' : (v is Map || v is List ? jsonEncode(v) : '$v');
      if (sep == ',' && (s.contains(',') || s.contains('"') || s.contains('\n'))) {
        return '"${s.replaceAll('"', '""')}"';
      }
      return s.replaceAll('\t', ' ').replaceAll('\n', ' ');
    }

    final out = StringBuffer()..writeln(cols.join(sep));
    for (final r in rows) {
      out.writeln([for (final c in cols) cell(r[c])].join(sep));
    }
    return out.toString();
  }

  static String _formatGeneric(Object? data) {
    if (data is String) return data;
    final rows = _extractRows(data);
    if (rows.isNotEmpty) return _formatRows(rows);
    return const JsonEncoder.withIndent('  ').convert(data);
  }
}
