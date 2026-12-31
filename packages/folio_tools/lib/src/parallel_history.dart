/// Device-local comparison history. Only an explicit save creates a passage link.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'parallel_navigation.dart';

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

  /// Apply live confirmations after cache lookup. Never override editorial
  /// evidence, structural matches, omissions or a direct confirmation.
  ParallelSuggestions refine(Pack a, int i, Pack b, ParallelSuggestions base) {
    if (base.method != 'position') return base;
    // An older positional result must not override an abstention.
    if (bibleStudyPair(a.info, b.info) ||
        teachingReaderPair(a.info, b.info) ||
        sharesJudaicaWork(a.info, b.info) ||
        isSourceRecensionPair(a.info, b.info)) {
      return suggestParallel(a, i, b);
    }
    if (_links.length < 2) return base;
    final anchors = <(int, int)>[];
    (int, int)? left, right;
    for (final (x, y) in _links) {
      final (l, r) = x.$1 == a.info.id ? (x, y) : (y, x);
      if (l.$1 != a.info.id || r.$1 != b.info.id) continue;
      final u = _resolve(a, l), v = _resolve(b, r);
      if (u == null || v == null) continue;
      if (u == i) return base;
      if (a.end(u) <= a.start(u) || b.end(v) <= b.start(v)) continue;
      anchors.add((u, v));
      if (u < i && (left == null || u > left.$1)) left = (u, v);
      if (u > i && (right == null || u < right.$1)) right = (u, v);
    }
    if (left == null || right == null || left.$2 >= right.$2) return base;
    // A reorder wholly before or after this interval is harmless. Each
    // boundary must still separate the same sets of links in both books.
    for (final p in anchors) {
      if (p == left || p == right) continue;
      if (p.$1 < left.$1 && p.$2 < left.$2) continue;
      if (p.$1 > right.$1 && p.$2 > right.$2) continue;
      return base;
    }
    return ParallelIndex(a, b).betweenLinks(i, left, right) ?? base;
  }

  // Share only explicit passage anchors. Never include reading history or text.
  String exportLinks(Pack a, Pack b) {
    final rows = <String>[];
    for (final (x, y) in _links) {
      final (l, r) = x.$1 == a.info.id ? (x, y) : (y, x);
      if (l.$1 != a.info.id || r.$1 != b.info.id) continue;
      if (!_matches(a, l) || !_matches(b, r)) continue;
      rows.add(jsonEncode([l.$2, l.$3, r.$2, r.$3]));
    }
    rows.sort();
    return jsonEncode({
      'format': 'crispfolio-passage-links-v1',
      'editions': [a.info.id, b.info.id],
      'links': rows.map(jsonDecode).toList(),
    });
  }

  bool _matches(Pack pack, _Endpoint point) => _resolve(pack, point) != null;

  int? _resolve(Pack pack, _Endpoint point) {
    final found = pack.find(point.$2);
    return found.length == 1 && _point(pack, found.single) == point ? found.single : null;
  }

  /// Validate the complete exchange before changing local review state.
  /// A changed or ambiguous passage rejects the batch. Merging is additive.
  int importLinks(Pack a, Pack b, String input) {
    const invalid = FormatException('Invalid or stale passage links');
    if (input.length > 8 * 1024 * 1024 || a.info.id == b.info.id) throw invalid;
    final Object? data = jsonDecode(input);
    if (data is! Map<String, Object?> || data['format'] != 'crispfolio-passage-links-v1') {
      throw invalid;
    }
    final ids = data['editions'], rows = data['links'];
    if (ids is! List<Object?> || ids.length != 2 || rows is! List<Object?> || rows.length > 40000) {
      throw invalid;
    }
    final (first, second) = ids.first == a.info.id ? (a, b) : (b, a);
    if (ids.first != first.info.id || ids.last != second.info.id) throw invalid;
    final pending = <_Link>{};
    for (final row in rows) {
      if (row case [final String r, final String h, final String s, final String k]) {
        final l = (first.info.id, r, h), t = (second.info.id, s, k);
        if (!_matches(first, l) || !_matches(second, t)) throw invalid;
        if (!_links.contains((t, l)) && !_links.contains((l, t))) pending.add((l, t));
      } else {
        throw invalid;
      }
    }
    if (pending.isNotEmpty) {
      _links.addAll(pending);
      remember(a.info.id, b.info.id);
    }
    return pending.length;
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
