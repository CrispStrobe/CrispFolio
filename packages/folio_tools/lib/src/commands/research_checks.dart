part of '../commands.dart';

/// Compare returned rows with independent expectations in a study recipe.
/// Checks do not depend on result order, display precision or review decisions.
List<Json> _researchChecks(Object? input, Map<String, List<Json>> tables) {
  if (input is! List<Object?> || input.isEmpty || input.length > 256) {
    throw const FormatException('Expected 1 to 256 research checks');
  }
  if (tables.containsKey('checks')) {
    throw const FormatException('Rename the analysis table "checks" to use research checks');
  }
  final ids = <String>{};
  final results = <Json>[];
  for (final (index, item) in input.indexed) {
    final number = index + 1;
    if (item is! Json) throw FormatException('Expected an object at check $number');
    final args = _ResearchOptions(item);
    final id = args.string('id');
    final table = args.string('table');
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9_-]*$').hasMatch(id) || !ids.add(id)) {
      throw FormatException('Give check $number a unique simple id');
    }
    final rows = tables[table];
    if (rows == null) throw FormatException('Unknown result table "$table"');
    final where = args.map('where');
    final counts = item.containsKey('rows');
    final column = counts ? null : args.string('column');
    final expected = counts ? item['rows'] : item['equals'];
    final tolerance = item['tolerance'];
    if (counts) {
      args._fields.remove('rows');
      if (expected is! int || expected < 0) {
        throw FormatException('Expected a nonnegative row count for "$id"');
      }
    } else {
      args._fields.remove('equals');
      args._fields.remove('tolerance');
      if (!item.containsKey('equals') || !_checkScalar(expected)) {
        throw FormatException('Expected a scalar "equals" value for "$id"');
      }
      if (item.containsKey('tolerance') &&
          (expected is! num || tolerance is! num || !tolerance.isFinite || tolerance < 0)) {
        throw FormatException('Invalid numeric tolerance for "$id"');
      }
    }
    args.check();
    for (final key in {...where.keys, ?column}) {
      if (const {'note', 'status'}.contains(key) ||
          (rows.isNotEmpty && !rows.first.containsKey(key)) ||
          !_checkScalar(where[key])) {
        throw FormatException('Invalid check field "$key" in "$id"');
      }
    }

    var matches = 0;
    Object? actual;
    for (final row in rows) {
      if (!where.entries.every((e) => row.containsKey(e.key) && row[e.key] == e.value)) continue;
      matches++;
      if (column != null) actual = row[column];
    }
    // A missing or ambiguous cell must never compare equal to a literal null.
    // On an empty table only an unfiltered count can be validated.
    final unknown = rows.isEmpty && where.isNotEmpty;
    final unique = counts || matches == 1;
    if (counts) actual = matches;
    if (!unique || unknown) actual = null;
    final equal = actual is num && expected is num && tolerance is num
        ? (actual - expected).abs() <= tolerance
        : actual == expected;
    String? reason;
    if (unknown) {
      reason = 'empty_table';
    } else if (!unique) {
      reason = 'expected_one_row';
    } else if (!equal) {
      reason = 'mismatch';
    }
    results.add({
      'id': id,
      'passed': reason == null,
      'table': table,
      'column': column,
      'expected': expected,
      'actual': actual,
      'tolerance': tolerance,
      'matches': matches,
      'reason': reason,
    });
  }
  return results;
}

bool _checkScalar(Object? value) =>
    value == null || value is bool || value is String || (value is num && value.isFinite);
