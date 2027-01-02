/// Pure-Dart parser and AST for the CrispFolio workbench scripting & pipeline DSL (DH-37).
///
/// Supports comments (`#`), multi-statement scripts (newlines or `;`),
/// variable assignments (`$name = ...`), string/variable interpolation (`$name`),
/// and composable post-processing pipes (`| filter ... | sort ... | take ... | count ... | csv|tsv|json`).
library;

/// One stage in a pipeline: either a command invocation (`sketch vulgata deus`)
/// or a variable reference (`$hits`) or a pipe operator (`filter tier==verbatim`).
class ScriptStage {
  const ScriptStage({
    required this.name,
    this.positional = const [],
    this.named = const {},
    this.isVariableRef = false,
  });

  final String name;
  final List<String> positional;
  final Map<String, String> named;
  final bool isVariableRef;
}

/// One parsed statement: optional `$var =` target + ordered pipeline stages.
class ScriptStatement {
  const ScriptStatement({
    required this.source,
    required this.stages,
    this.assignTo,
    this.literalValue,
  });

  final String source;
  final String? assignTo;

  /// Non-null when the statement assigns a bare string literal (`$x = "vul,aug"`).
  final String? literalValue;
  final List<ScriptStage> stages;
}

/// Parses a CrispFolio workbench script into executable [ScriptStatement]s.
List<ScriptStatement> parseFolioScript(String script) {
  final rawStatements = _splitStatements(script);
  final out = <ScriptStatement>[];
  for (final raw in rawStatements) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) continue;
    out.add(_parseStatement(trimmed));
  }
  return out;
}

/// Splits [script] into individual non-empty statements on unquoted newlines or `;`,
/// honoring `#` line comments and trailing `\` line continuations.
List<String> _splitStatements(String script) {
  final out = <String>[];
  final buf = StringBuffer();
  var quote = 0;
  var i = 0;
  final n = script.length;

  void flush() {
    final s = buf.toString().trim();
    if (s.isNotEmpty) out.add(s);
    buf.clear();
  }

  while (i < n) {
    final cu = script.codeUnitAt(i);
    if (quote != 0) {
      buf.writeCharCode(cu);
      if (cu == 0x5C && i + 1 < n) {
        buf.writeCharCode(script.codeUnitAt(++i));
      } else if (cu == quote) {
        quote = 0;
      }
      i++;
      continue;
    }
    if (cu == 0x22 || cu == 0x27) {
      quote = cu;
      buf.writeCharCode(cu);
      i++;
      continue;
    }
    // Line continuation `\<newline>`
    if (cu == 0x5C &&
        i + 1 < n &&
        (script.codeUnitAt(i + 1) == 0x0A || script.codeUnitAt(i + 1) == 0x0D)) {
      i += 2;
      if (i < n && script.codeUnitAt(i - 1) == 0x0D && script.codeUnitAt(i) == 0x0A) i++;
      buf.write(' ');
      continue;
    }
    // `#` comment to end of line
    if (cu == 0x23) {
      while (i < n && script.codeUnitAt(i) != 0x0A) {
        i++;
      }
      continue;
    }
    if (cu == 0x0A || cu == 0x0D || cu == 0x3B) {
      flush();
      i++;
      continue;
    }
    buf.writeCharCode(cu);
    i++;
  }
  if (quote != 0) {
    throw const FormatException('Unclosed quote in Folio script');
  }
  flush();
  return out;
}

final _assignRe = RegExp(r'^\$([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.+)$', dotAll: true);

ScriptStatement _parseStatement(String stmt) {
  String? assignTo;
  var body = stmt;
  final m = _assignRe.firstMatch(stmt);
  if (m != null) {
    assignTo = m[1]!;
    body = m[2]!.trim();
    if (body.isEmpty) {
      throw FormatException('Missing expression after "\$$assignTo ="');
    }
    // Pure quoted string literal assignment (`$scope = "vul,aug"`).
    if (_isSingleQuotedLiteral(body)) {
      return ScriptStatement(
        source: stmt,
        assignTo: assignTo,
        literalValue: _unquote(body),
        stages: const [],
      );
    }
  }

  final rawStages = _splitUnquoted(body, 0x7C); // '|'
  if (rawStages.isEmpty || rawStages.any((s) => s.trim().isEmpty)) {
    throw FormatException('Empty pipeline stage in "$stmt"');
  }
  final stages = [for (final s in rawStages) _parseStage(s.trim())];
  return ScriptStatement(source: stmt, assignTo: assignTo, stages: stages);
}

bool _isSingleQuotedLiteral(String s) {
  if (s.length < 2) return false;
  final q = s.codeUnitAt(0);
  if (q != 0x22 && q != 0x27) return false;
  if (s.codeUnitAt(s.length - 1) != q) return false;
  for (var i = 1; i < s.length - 1; i++) {
    final cu = s.codeUnitAt(i);
    if (cu == 0x5C) {
      i++;
      continue;
    }
    if (cu == q) return false;
  }
  return true;
}

String _unquote(String s) {
  if (s.length < 2) return s;
  final q = s.codeUnitAt(0);
  if ((q == 0x22 || q == 0x27) && s.codeUnitAt(s.length - 1) == q) {
    final inner = s.substring(1, s.length - 1);
    return inner.replaceAll(r'\"', '"').replaceAll(r"\'", "'").replaceAll(r'\\', r'\');
  }
  return s;
}

List<String> _splitUnquoted(String input, int sepCodeUnit) {
  final out = <String>[];
  var start = 0;
  var quote = 0;
  var bracketDepth = 0;
  for (var i = 0; i < input.length; i++) {
    final cu = input.codeUnitAt(i);
    if (quote != 0) {
      if (cu == 0x5C && i + 1 < input.length) {
        i++;
      } else if (cu == quote) {
        quote = 0;
      }
      continue;
    }
    if (cu == 0x22 || cu == 0x27) {
      quote = cu;
    } else if (cu == 0x5B) {
      bracketDepth++;
    } else if (cu == 0x5D && bracketDepth > 0) {
      bracketDepth--;
    } else if (cu == sepCodeUnit && bracketDepth == 0) {
      out.add(input.substring(start, i));
      start = i + 1;
    }
  }
  out.add(input.substring(start));
  return out;
}

ScriptStage _parseStage(String text) {
  final tokens = tokenizeScriptLine(text);
  if (tokens.isEmpty) {
    throw const FormatException('Empty command stage');
  }
  final first = tokens.first;
  if (tokens.length == 1 && first.startsWith(r'$') && first.length > 1) {
    return ScriptStage(name: first.substring(1), isVariableRef: true);
  }

  final name = first;
  final positional = <String>[];
  final named = <String, String>{};
  for (var i = 1; i < tokens.length; i++) {
    final tok = tokens[i];
    if (tok.startsWith('--')) {
      final body = tok.substring(2);
      final eq = body.indexOf('=');
      if (eq > 0) {
        named[body.substring(0, eq).replaceAll('-', '_')] = _unquote(body.substring(eq + 1));
      } else if (i + 1 < tokens.length && !tokens[i + 1].startsWith('--')) {
        named[body.replaceAll('-', '_')] = _unquote(tokens[++i]);
      } else {
        named[body.replaceAll('-', '_')] = 'yes';
      }
      continue;
    }
    // `key=value` named parameter (skipping CQL `[...]` tokens and filter ops like `a>=5`).
    final eq = tok.indexOf('=');
    if (eq > 0 &&
        !tok.startsWith('[') &&
        !tok.startsWith('"') &&
        !tok.startsWith("'") &&
        !tok.contains('==') &&
        !tok.contains('!=') &&
        !tok.contains('>=') &&
        !tok.contains('<=')) {
      final key = tok.substring(0, eq);
      if (RegExp(r'^[A-Za-z_][A-Za-z0-9_-]*$').hasMatch(key)) {
        named[key.replaceAll('-', '_')] = _unquote(tok.substring(eq + 1));
        continue;
      }
    }
    positional.add(_unquote(tok));
  }
  return ScriptStage(name: name, positional: positional, named: named);
}

/// Shell-like tokenizer respecting single/double quotes and CQL `[...]` brackets.
List<String> tokenizeScriptLine(String line) {
  final out = <String>[];
  final buf = StringBuffer();
  var quote = 0;
  var bracketDepth = 0;
  var inToken = false;

  for (var i = 0; i < line.length; i++) {
    final cu = line.codeUnitAt(i);
    if (quote != 0) {
      buf.writeCharCode(cu);
      if (cu == 0x5C && i + 1 < line.length) {
        buf.writeCharCode(line.codeUnitAt(++i));
      } else if (cu == quote) {
        quote = 0;
      }
      continue;
    }
    if (cu == 0x22 || cu == 0x27) {
      quote = cu;
      inToken = true;
      buf.writeCharCode(cu);
      continue;
    }
    if (cu == 0x5B) {
      bracketDepth++;
      inToken = true;
      buf.writeCharCode(cu);
      continue;
    }
    if (cu == 0x5D && bracketDepth > 0) {
      bracketDepth--;
      buf.writeCharCode(cu);
      continue;
    }
    if ((cu == 0x20 || cu == 0x09) && bracketDepth == 0) {
      if (inToken) {
        out.add(buf.toString());
        buf.clear();
        inToken = false;
      }
      continue;
    }
    inToken = true;
    buf.writeCharCode(cu);
  }
  if (quote != 0) {
    throw const FormatException('Unclosed quote in command');
  }
  if (inToken) out.add(buf.toString());
  return out;
}
