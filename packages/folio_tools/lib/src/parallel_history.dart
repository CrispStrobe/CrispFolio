/// Device-local comparison history. Only an explicit save creates a passage link.
library;

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

typedef _Endpoint = (String, String, String);
typedef _Link = (_Endpoint, _Endpoint);

class ParallelHistory {
  final _pairs = <(String, String)>[];
  final _links = <_Link>{};

  List<String> partners(String id) => [
    for (final (a, b) in _pairs)
      if (a == id) b else if (b == id) a,
  ];

  void remember(String a, String b) {
    if (a == b) return;
    _pairs.removeWhere((p) => p == (a, b) || p == (b, a));
    _pairs.insert(0, (a, b));
  }

  void forget(String a, String b) {
    _pairs.removeWhere((p) => p == (a, b) || p == (b, a));
  }

  void removeEdition(String id) {
    _pairs.removeWhere((p) => p.$1 == id || p.$2 == id);
    _links.removeWhere((p) => p.$1.$1 == id || p.$2.$1 == id);
  }

  _Endpoint _point(Pack p, int i) {
    final hash = sha256.convert(
      utf8.encode(
        jsonEncode([
          p.info.language,
          p.info.revision,
          p.info.numbering,
          p.info.references,
          p.passageText(i),
        ]),
      ),
    );
    return (p.info.id, p.refs[i], hash.toString());
  }

  void setSaved(Pack a, int i, Pack b, int j, bool save) {
    if (a.info.id == b.info.id) return;
    final left = _point(a, i), right = _point(b, j);
    _links.remove((left, right));
    _links.remove((right, left));
    if (save) {
      remember(left.$1, right.$1);
      _links.add((left, right));
    }
  }

  /// Resolve again by reference so insertions do not move a saved link.
  /// Suppress stale or ambiguous endpoints in either direction.
  Set<int> saved(Pack a, int i, Pack b) {
    if (_links.isEmpty || i < 0 || i >= a.passageCount) return {};
    final own = _point(a, i);
    if (a.find(own.$2).length != 1) return {};
    final result = <int>{};
    for (final (x, y) in _links) {
      final other = x == own
          ? y
          : y == own
          ? x
          : null;
      if (other == null || other.$1 != b.info.id) continue;
      final found = b.find(other.$2);
      if (found.length == 1 && _point(b, found.single) == other) result.add(found.single);
    }
    return result;
  }

  Map<String, Object> toJson() => {
    'pairs': [
      for (final (a, b) in _pairs) [a, b],
    ],
    'links': [
      for (final (a, b) in _links) [a.$1, a.$2, a.$3, b.$1, b.$2, b.$3],
    ],
  };

  void restore(Object? raw) {
    _pairs.clear();
    _links.clear();
    if (raw is! Map<String, Object?>) return;
    if (raw['pairs'] case final List<Object?> pairs) {
      for (final row in pairs.reversed) {
        if (row case [final String a, final String b]) remember(a, b);
      }
    }
    if (raw['links'] case final List<Object?> links) {
      for (final row in links) {
        if (row case [
          final String a,
          final String r,
          final String h,
          final String b,
          final String s,
          final String k,
        ]) {
          if (a != b) _links.add(((a, r, h), (b, s, k)));
        }
      }
    }
  }
}
