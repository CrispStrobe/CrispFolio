import 'dart:typed_data';

import 'corpus_graph.dart';
import 'fold.dart';
import 'pack.dart';
import 'structure.dart';

/// Structural or graph boundary requested by a CQP `within ...` clause.
class CqpBoundary {
  const CqpBoundary({required this.name, this.attributes = const {}, this.isTag = false});

  /// Boundary type or TEI tag name, e.g. `s`, `clause`, `quote`, `div`.
  final String name;

  /// Optional XML/graph attribute constraints, e.g. `type="biblical"`.
  final Map<String, String> attributes;

  /// Whether written with angle brackets (`<quote>`, `<div type="chapter">`).
  final bool isTag;

  /// Equivalent TEI [StructureSelector] for this boundary.
  StructureSelector toSelector() {
    final preds = [
      for (final e in attributes.entries) (name: e.key, pattern: e.value.isEmpty ? null : e.value),
    ];
    return StructureSelector([StructureStep(name, preds)]);
  }
}

/// One predicate inside a CQP token `[...]` expression.
class CqpPredicate {
  CqpPredicate({
    required this.layer,
    required this.exact,
    required this.negated,
    this.values = const [],
    this.regex,
    this.regexPattern,
    this.caseInsensitive = false,
    this.dotAll = false,
  });

  /// Target layer name, `null` for surface word/form, or `'in'` for TEI scope.
  final String? layer;

  /// True for `==` (exact layer match without folded companion).
  final bool exact;

  /// True for `!=` or leading `!`.
  final bool negated;

  /// Literal/wildcard alternatives when [regex] is null.
  final List<String> values;

  /// Compiled regular expression when written as `/pat/[flags]`.
  final RegExp? regex;

  /// Raw regex source pattern (without delimiters) when [regex] is non-null.
  final String? regexPattern;

  final bool caseInsensitive;
  final bool dotAll;

  bool get isRegex => regex != null;
}

/// AST node for a CQP token-pattern expression.
sealed class CqpNode {
  const CqpNode();
}

/// A single token pattern `[...]` (optionally labeled as `a:[...]`).
final class CqpTokenNode extends CqpNode {
  const CqpTokenNode(this.predicates, {this.label});

  final List<CqpPredicate> predicates;
  final String? label;

  bool get isWildcard => predicates.isEmpty;
}

/// Concatenation of child CQP nodes.
final class CqpSeqNode extends CqpNode {
  const CqpSeqNode(this.items);

  final List<CqpNode> items;
}

/// Alternation `(A | B | ...)`.
final class CqpAltNode extends CqpNode {
  const CqpAltNode(this.branches);

  final List<CqpNode> branches;
}

/// Repetition `inner{min,max}` (`max == null` means unbounded: `+`, `*`, `{m,}`).
final class CqpRepeatNode extends CqpNode {
  const CqpRepeatNode(this.inner, this.min, this.max);

  final CqpNode inner;
  final int min;
  final int? max;
}

/// Reference to an attribute on a labeled token, e.g. `a.Case` or `b.lemma`.
class CqpAttrRef {
  const CqpAttrRef(this.label, this.attr);

  final String label;
  final String attr;
}

/// Comparison operator inside a `::` constraint.
enum CqpCompareOp { exactEq, foldedEq, neq }

/// Right-hand side of an attribute comparison in `::`.
sealed class CqpCompareRhs {
  const CqpCompareRhs();
}

final class CqpAttrRhs extends CqpCompareRhs {
  const CqpAttrRhs(this.ref);
  final CqpAttrRef ref;
}

final class CqpLiteralRhs extends CqpCompareRhs {
  const CqpLiteralRhs(this.value);
  final String value;
}

final class CqpRegexRhs extends CqpCompareRhs {
  const CqpRegexRhs(this.regex, this.pattern, {this.caseInsensitive = false});
  final RegExp regex;
  final String pattern;
  final bool caseInsensitive;
}

/// Post-match constraint AST evaluated after `::`.
sealed class CqpConstraint {
  const CqpConstraint();
}

final class CqpAndConstraint extends CqpConstraint {
  const CqpAndConstraint(this.left, this.right);
  final CqpConstraint left;
  final CqpConstraint right;
}

final class CqpOrConstraint extends CqpConstraint {
  const CqpOrConstraint(this.left, this.right);
  final CqpConstraint left;
  final CqpConstraint right;
}

final class CqpNotConstraint extends CqpConstraint {
  const CqpNotConstraint(this.inner);
  final CqpConstraint inner;
}

final class CqpAttrCompareConstraint extends CqpConstraint {
  const CqpAttrCompareConstraint(this.left, this.op, this.right);
  final CqpAttrRef left;
  final CqpCompareOp op;
  final CqpCompareRhs right;
}

/// Dependency constraint `dep(head, dep[, rel])` bridging into [CorpusGraph].
final class CqpDepConstraint extends CqpConstraint {
  const CqpDepConstraint(this.headLabel, this.depLabel, {this.relPattern, this.relRegex});

  final String headLabel;
  final String depLabel;
  final String? relPattern;
  final RegExp? relRegex;
}

/// General directed [CorpusGraph] edge constraint `edge(from, to, name[, value])`.
final class CqpEdgeConstraint extends CqpConstraint {
  const CqpEdgeConstraint(
    this.fromLabel,
    this.toLabel,
    this.edgeName, {
    this.valuePattern,
    this.valueRegex,
  });

  final String fromLabel;
  final String toLabel;
  final String edgeName;
  final String? valuePattern;
  final RegExp? valueRegex;
}

/// Parsed extended CQP expression with optional `::` constraints and `within` boundary.
class CqpExpression {
  CqpExpression({required this.root, this.constraint, this.within, required this.labels});

  final CqpNode root;
  final CqpConstraint? constraint;
  final CqpBoundary? within;

  /// Ordered unique label names declared in [root].
  final List<String> labels;

  /// Whether this expression bridges into [CorpusGraph] (`within` or `dep`/`edge`).
  bool get usesGraph => within != null || _constraintUsesGraph(constraint);

  /// Layers referenced by token predicates and `::` attribute constraints.
  Set<String> get layers {
    final out = <String>{};
    void visitNode(CqpNode node) {
      switch (node) {
        case CqpTokenNode(:final predicates):
          for (final p in predicates) {
            if (p.layer != null && p.layer != 'in') out.add(p.layer!);
          }
        case CqpSeqNode(:final items):
          for (final item in items) {
            visitNode(item);
          }
        case CqpAltNode(:final branches):
          for (final branch in branches) {
            visitNode(branch);
          }
        case CqpRepeatNode(:final inner):
          visitNode(inner);
      }
    }

    void visitAttr(CqpAttrRef ref) {
      final mapped = mapCqpConstraintLayer(ref.attr);
      if (mapped != null) out.add(mapped);
    }

    void visitConstraint(CqpConstraint? c) {
      if (c == null) return;
      switch (c) {
        case CqpAndConstraint(:final left, :final right):
        case CqpOrConstraint(:final left, :final right):
          visitConstraint(left);
          visitConstraint(right);
        case CqpNotConstraint(:final inner):
          visitConstraint(inner);
        case CqpAttrCompareConstraint(:final left, :final right):
          visitAttr(left);
          if (right is CqpAttrRhs) visitAttr(right.ref);
        case CqpDepConstraint():
        case CqpEdgeConstraint():
          break;
      }
    }

    visitNode(root);
    visitConstraint(constraint);
    return out;
  }

  static bool _constraintUsesGraph(CqpConstraint? c) {
    if (c == null) return false;
    return switch (c) {
      CqpDepConstraint() || CqpEdgeConstraint() => true,
      CqpAndConstraint(:final left, :final right) || CqpOrConstraint(:final left, :final right) =>
        _constraintUsesGraph(left) || _constraintUsesGraph(right),
      CqpNotConstraint(:final inner) => _constraintUsesGraph(inner),
      CqpAttrCompareConstraint() => false,
    };
  }
}

/// Maps a CQP `a.<attr>` attribute name to its backing [Pack] layer name, or
/// `null` when it refers to the default surface/word layer.
String? mapCqpConstraintLayer(String attr) {
  if (attr == 'word' || attr == 'text' || attr == 'form') return null;
  if (_isUdMorphFeatureName(attr)) return 'morph';
  return attr;
}

/// UD morphological feature keys start with an uppercase ASCII letter (`Case`,
/// `Number`, `Gender`, `Tense`, `Mood`, `Voice`, `Person`, `VerbForm`, ...).
bool _isUdMorphFeatureName(String name) =>
    name.isNotEmpty && name.codeUnitAt(0) >= 0x41 && name.codeUnitAt(0) <= 0x5A;

/// Maximum explicit finite brace repetition `{m,n}` allowed before requiring
/// unbounded `{m,}` / `+` / `*` (which have zero upper cap).
const _maxFiniteBraceUnroll = 4096;

/// Maximum distinct label binding tuples kept per `(token, nfaState)` to
/// guarantee polynomial execution time on adversarial multi-label wildcards.
const _maxEnvPerState = 64;

/// Checks whether [source] at offset [i] begins a CQP expression (`[`, `(`, or
/// `label:[`).
bool startsCqpExpression(String source, int i) {
  if (i >= source.length) return false;
  final cu = source.codeUnitAt(i);
  if (cu == 0x5B || cu == 0x28) return true; // '[' or '('
  return _matchLabelPrefix(source, i) != null;
}

/// If [source] at [i] begins `<ident>:[`, returns `(label, bracketIndex)`.
(String label, int bracketIndex)? _matchLabelPrefix(String source, int i) {
  final len = source.length;
  if (i >= len || !_isIdentStart(source.codeUnitAt(i))) return null;
  var j = i + 1;
  while (j < len && _isIdentPart(source.codeUnitAt(j))) {
    j++;
  }
  if (j + 1 < len && source.codeUnitAt(j) == 0x3A && source.codeUnitAt(j + 1) == 0x5B) {
    return (source.substring(i, j), j + 1);
  }
  return null;
}

bool _isSpace(int cu) => cu == 0x20 || cu == 0x09 || cu == 0x0A || cu == 0x0D;
bool _isIdentStart(int cu) =>
    (cu >= 0x41 && cu <= 0x5A) || (cu >= 0x61 && cu <= 0x7A) || cu == 0x5F;
bool _isIdentPart(int cu) => _isIdentStart(cu) || (cu >= 0x30 && cu <= 0x39);

/// Parses a full extended CQP expression starting at [start] in [source],
/// returning the parsed [CqpExpression] and the next index in [source].
(CqpExpression, int) parseCqpExpression(String source, int start) {
  final p = _CqpParser(source, start);
  final expr = p.parseExpression();
  return (expr, p.pos);
}

class _CqpParser {
  _CqpParser(this.s, this.pos);

  final String s;
  int pos;
  final _labels = <String>[];
  final _labelSet = <String>{};

  int get len => s.length;

  static final _braceQuant = RegExp(r'^\{(\d+)(?:,(\d*))?\}');
  static final _cqlClause = RegExp(
    r'^(!)?([A-Za-z_][A-Za-z0-9_]*)\s*(!=|==|=|:)\s*(.*)$',
    dotAll: true,
  );
  static final _nearAhead = RegExp(r'^NEAR/\d{1,3}(?:$|\s)');

  Never _fail(String why) => throw FormatException('$why in query', s);

  void _skipWs() {
    while (pos < len && _isSpace(s.codeUnitAt(pos))) {
      pos++;
    }
  }

  CqpExpression parseExpression() {
    final root = _parseAlt(topLevel: true);
    CqpConstraint? constraint;
    CqpBoundary? within;

    while (true) {
      final saved = pos;
      _skipWs();
      if (pos >= len) {
        pos = saved;
        break;
      }
      if (constraint == null &&
          pos + 1 < len &&
          s.codeUnitAt(pos) == 0x3A &&
          s.codeUnitAt(pos + 1) == 0x3A) {
        pos += 2;
        constraint = _parseConstraintOr();
        continue;
      }
      if (within == null && _consumeKeyword('within')) {
        within = _parseBoundary();
        continue;
      }
      pos = saved;
      break;
    }

    if (constraint != null) {
      _validateConstraintLabels(constraint);
    }

    return CqpExpression(
      root: root,
      constraint: constraint,
      within: within,
      labels: List.unmodifiable(_labels),
    );
  }

  void _validateConstraintLabels(CqpConstraint c) {
    void checkLabel(String label) {
      if (!_labelSet.contains(label)) {
        _fail('Unknown CQP label "$label"');
      }
    }

    switch (c) {
      case CqpAndConstraint(:final left, :final right):
      case CqpOrConstraint(:final left, :final right):
        _validateConstraintLabels(left);
        _validateConstraintLabels(right);
      case CqpNotConstraint(:final inner):
        _validateConstraintLabels(inner);
      case CqpAttrCompareConstraint(:final left, :final right):
        checkLabel(left.label);
        if (right is CqpAttrRhs) checkLabel(right.ref.label);
      case CqpDepConstraint(:final headLabel, :final depLabel):
        checkLabel(headLabel);
        checkLabel(depLabel);
      case CqpEdgeConstraint(:final fromLabel, :final toLabel):
        checkLabel(fromLabel);
        checkLabel(toLabel);
    }
  }

  bool _consumeKeyword(String keyword) {
    final saved = pos;
    _skipWs();
    if (pos + keyword.length > len) {
      pos = saved;
      return false;
    }
    if (s.substring(pos, pos + keyword.length) != keyword) {
      pos = saved;
      return false;
    }
    final after = pos + keyword.length;
    if (after < len && _isIdentPart(s.codeUnitAt(after))) {
      pos = saved;
      return false;
    }
    pos = after;
    return true;
  }

  bool _peekKeyword(String keyword) {
    final saved = pos;
    final ok = _consumeKeyword(keyword);
    pos = saved;
    return ok;
  }

  CqpNode _parseAlt({required bool topLevel}) {
    final branches = <CqpNode>[_parseSeq(topLevel: topLevel)];
    while (true) {
      final saved = pos;
      _skipWs();
      if (pos < len && s.codeUnitAt(pos) == 0x7C) {
        // '|'
        pos++;
        branches.add(_parseSeq(topLevel: topLevel));
      } else {
        pos = saved;
        break;
      }
    }
    return branches.length == 1 ? branches.single : CqpAltNode(branches);
  }

  CqpNode _parseSeq({required bool topLevel}) {
    final items = <CqpNode>[];
    while (true) {
      final saved = pos;
      _skipWs();
      if (pos >= len) {
        pos = saved;
        break;
      }
      final cu = s.codeUnitAt(pos);
      if (cu == 0x29 || cu == 0x7C) {
        // ')' or '|'
        pos = saved;
        break;
      }
      if (topLevel && !startsCqpExpression(s, pos)) {
        pos = saved;
        break;
      }
      if (!topLevel && !startsCqpExpression(s, pos)) {
        _fail('Unexpected token in parenthesized CQP expression');
      }
      items.add(_parseQuantified());
    }
    if (items.isEmpty) {
      _fail('Empty CQP expression');
    }
    return items.length == 1 ? items.single : CqpSeqNode(items);
  }

  CqpNode _parseQuantified() {
    _skipWs();
    final CqpNode atom;
    if (s.codeUnitAt(pos) == 0x28) {
      // '('
      pos++;
      atom = _parseAlt(topLevel: false);
      _skipWs();
      if (pos >= len || s.codeUnitAt(pos) != 0x29) {
        _fail('Unclosed ( in CQP expression');
      }
      pos++;
    } else {
      atom = _parseTokenAtom();
    }

    // Optional quantifier: ?, +, *, {m}, {m,n}, {m,}
    if (pos < len) {
      final ch = s.codeUnitAt(pos);
      if (ch == 0x3F) {
        pos++;
        return CqpRepeatNode(atom, 0, 1);
      } else if (ch == 0x2B) {
        pos++;
        return CqpRepeatNode(atom, 1, null);
      } else if (ch == 0x2A) {
        pos++;
        return CqpRepeatNode(atom, 0, null);
      } else if (ch == 0x7B) {
        final qm = _braceQuant.firstMatch(s.substring(pos));
        if (qm == null) _fail('Invalid CQL quantifier');
        final min = int.parse(qm[1]!);
        final hi = qm[2];
        final int? max;
        if (hi == null) {
          max = min;
        } else if (hi.isEmpty) {
          max = null;
        } else {
          max = int.parse(hi);
        }
        if (max != null && (max < min || max == 0)) {
          _fail('Invalid CQL repetition bounds {$min,$max}');
        }
        if (min > _maxFiniteBraceUnroll || (max != null && max > _maxFiniteBraceUnroll)) {
          _fail(
            'CQL finite repetition bound exceeds $_maxFiniteBraceUnroll (use {m,} for unbounded)',
          );
        }
        pos += qm.end;
        if (min == 1 && max == 1) return atom;
        return CqpRepeatNode(atom, min, max);
      }
    }
    return atom;
  }

  CqpNode _parseTokenAtom() {
    String? label;
    if (_matchLabelPrefix(s, pos) case final m?) {
      label = m.$1;
      pos = m.$2;
      if (_labelSet.add(label)) _labels.add(label);
    }
    if (pos >= len || s.codeUnitAt(pos) != 0x5B) {
      _fail('Expected [ in CQL token');
    }
    final bodyStart = pos + 1;
    var i = bodyStart;
    var quote = 0;
    var inRegex = false;
    var inRegexClass = false;
    while (i < len) {
      final cu = s.codeUnitAt(i);
      if (inRegex) {
        if (cu == 0x5C && i + 1 < len) {
          i += 2;
          continue;
        }
        if (cu == 0x5B) {
          inRegexClass = true;
        } else if (cu == 0x5D && inRegexClass) {
          inRegexClass = false;
        } else if (cu == 0x2F && !inRegexClass) {
          inRegex = false;
        }
      } else if (quote != 0) {
        if (cu == 0x5C && i + 1 < len) {
          i += 2;
          continue;
        }
        if (cu == quote) quote = 0;
      } else if (cu == 0x22 || cu == 0x27) {
        quote = cu;
      } else if (cu == 0x2F) {
        inRegex = true;
      } else if (cu == 0x5D) {
        break;
      }
      i++;
    }
    if (i >= len || s.codeUnitAt(i) != 0x5D) _fail('Unclosed [ in CQL token');
    if (inRegex) _fail('Unclosed / regex literal in CQL token');
    if (quote != 0) _fail('Unclosed quote in CQL token');
    final body = s.substring(bodyStart, i).trim();
    pos = i + 1;
    if (body.isEmpty) return CqpTokenNode(const [], label: label);
    final branches = [
      for (final branch in _splitClauses(body, disjunction: true))
        CqpTokenNode([for (final c in _splitClauses(branch)) _parsePredicate(c)], label: label),
    ];
    return branches.length == 1 ? branches.single : CqpAltNode(branches);
  }

  /// Split flat token-predicate conjunctions and disjunctions; ignore quoted and regex literals.
  List<String> _splitClauses(String body, {bool disjunction = false}) {
    final out = <String>[];
    var start = 0;
    var quote = 0;
    var inRegex = false;
    var inRegexClass = false;
    for (var i = 0; i < body.length; i++) {
      final cu = body.codeUnitAt(i);
      if (inRegex) {
        if (cu == 0x5C && i + 1 < body.length) {
          i++;
          continue;
        }
        if (cu == 0x5B) {
          inRegexClass = true;
        } else if (cu == 0x5D && inRegexClass) {
          inRegexClass = false;
        } else if (cu == 0x2F && !inRegexClass) {
          inRegex = false;
        }
      } else if (quote != 0) {
        if (cu == 0x5C && i + 1 < body.length) {
          i++;
          continue;
        }
        if (cu == quote) quote = 0;
      } else if (cu == 0x22 || cu == 0x27) {
        quote = cu;
      } else if (cu == 0x2F) {
        inRegex = true;
      } else if ((!disjunction && cu == 0x26) || (disjunction && cu == 0x7C)) {
        final doubled = i + 1 < body.length && body.codeUnitAt(i + 1) == cu;
        if (disjunction && !doubled) {
          // Unquoted value alternatives (pos=VERB|AUX) are legacy syntax.
          // An explicit predicate after a separated | is a boolean OR.
          final left = body.substring(start, i).trimRight();
          final right = body.substring(i + 1).trimLeft();
          final separated =
              left.length != i - start ||
              right.length != body.length - i - 1 ||
              left.endsWith('"') ||
              left.endsWith("'") ||
              left.endsWith('/');
          if (!separated || (right.isNotEmpty && !_cqlClause.hasMatch(right))) continue;
        }
        final part = body.substring(start, i).trim();
        if (part.isEmpty) _fail('Empty CQL clause');
        out.add(part);
        if (doubled) i++;
        start = i + 1;
      }
    }
    if (quote != 0) _fail('Unclosed quote in CQL token');
    if (inRegex) _fail('Unclosed / regex literal in CQL token');
    final tail = body.substring(start).trim();
    if (tail.isEmpty) _fail('Empty CQL clause');
    out.add(tail);
    return out;
  }

  CqpPredicate _parsePredicate(String clause) {
    final m = _cqlClause.firstMatch(clause);
    if (m == null) _fail('Invalid CQL predicate "$clause"');
    final bang = m[1] != null;
    final layer = m[2]!;
    final op = m[3]!;
    final rawVal = m[4]!.trim();
    final negated = bang != (op == '!=');
    final exact = op == '==';

    // Regex literal `/pat/[flags]`
    if (rawVal.startsWith('/')) {
      if (layer == 'in') _fail('Regex literals are not supported for structural "in" selector');
      final (re, pat, ci, dotAll) = _parseRegexLiteralString(rawVal);
      final targetLayer = layer == 'word' ? null : layer;
      return CqpPredicate(
        layer: targetLayer,
        exact: exact,
        negated: negated,
        regex: re,
        regexPattern: pat,
        caseInsensitive: ci,
        dotAll: dotAll,
      );
    }

    var unquoted = rawVal;
    if (unquoted.length >= 2 &&
        ((unquoted.startsWith('"') && unquoted.endsWith('"')) ||
            (unquoted.startsWith("'") && unquoted.endsWith("'")))) {
      unquoted = unquoted.substring(1, unquoted.length - 1);
    }
    final values = unquoted.split('|');
    if (values.any((v) => v.isEmpty)) _fail('Missing value in CQL predicate "$clause"');
    if (layer == 'in') {
      for (final v in values) {
        StructureSelector.parse(v);
      }
      return CqpPredicate(layer: layer, exact: exact, negated: negated, values: values);
    }
    final targetLayer = layer == 'word' ? null : layer;
    return CqpPredicate(layer: targetLayer, exact: exact, negated: negated, values: values);
  }

  (RegExp, String, bool, bool) _parseRegexLiteralString(String raw) {
    var i = 1; // skip opening '/'
    var inClass = false;
    final buf = StringBuffer();
    var closed = false;
    while (i < raw.length) {
      final cu = raw.codeUnitAt(i);
      if (cu == 0x5C && i + 1 < raw.length) {
        final next = raw.codeUnitAt(i + 1);
        if (next == 0x2F && !inClass) {
          buf.write('/');
        } else {
          buf.writeCharCode(cu);
          buf.writeCharCode(next);
        }
        i += 2;
        continue;
      }
      if (cu == 0x5B) {
        inClass = true;
      } else if (cu == 0x5D && inClass) {
        inClass = false;
      } else if (cu == 0x2F && !inClass) {
        closed = true;
        i++;
        break;
      }
      buf.writeCharCode(cu);
      i++;
    }
    if (!closed) _fail('Unclosed / regex literal');
    final pattern = buf.toString();
    if (pattern.isEmpty) _fail('Empty regex literal //');
    var ci = false;
    var dotAll = false;
    for (var j = i; j < raw.length; j++) {
      final ch = raw[j];
      if (ch == 'i') {
        ci = true;
      } else if (ch == 's') {
        dotAll = true;
      } else if (ch == 'u') {
        // Unicode mode is always enabled.
      } else {
        _fail('Unknown regex flag "$ch"');
      }
    }
    try {
      final re = RegExp(pattern, unicode: true, caseSensitive: !ci, dotAll: dotAll);
      return (re, pattern, ci, dotAll);
    } on FormatException catch (e) {
      _fail('Invalid regex /$pattern/: ${e.message}');
    }
  }

  /// Parses `within <boundary>`: either `<tag attr="val"...>` or bare identifier.
  CqpBoundary _parseBoundary() {
    _skipWs();
    if (pos >= len) _fail('Missing boundary after within');
    if (s.codeUnitAt(pos) == 0x3C) {
      // `<tag ...>`
      pos++;
      _skipWs();
      final nameStart = pos;
      while (pos < len &&
          (_isIdentPart(s.codeUnitAt(pos)) ||
              s.codeUnitAt(pos) == 0x2D ||
              s.codeUnitAt(pos) == 0x3A)) {
        pos++;
      }
      if (pos == nameStart) _fail('Missing tag name in within <...>');
      final name = s.substring(nameStart, pos);
      final attrs = <String, String>{};
      while (true) {
        _skipWs();
        if (pos >= len) _fail('Unclosed <$name> in within clause');
        if (s.codeUnitAt(pos) == 0x3E) {
          pos++;
          break;
        }
        if (s.codeUnitAt(pos) == 0x2F && pos + 1 < len && s.codeUnitAt(pos + 1) == 0x3E) {
          pos += 2;
          break;
        }
        final kStart = pos;
        while (pos < len &&
            (_isIdentPart(s.codeUnitAt(pos)) ||
                s.codeUnitAt(pos) == 0x2D ||
                s.codeUnitAt(pos) == 0x3A)) {
          pos++;
        }
        if (pos == kStart) _fail('Invalid attribute in within <$name>');
        final key = s.substring(kStart, pos);
        _skipWs();
        var value = '';
        if (pos < len && s.codeUnitAt(pos) == 0x3D) {
          pos++;
          _skipWs();
          value = _parseStringOrBareValue();
        }
        attrs[key] = value;
      }
      return CqpBoundary(name: name, attributes: attrs, isTag: true);
    }

    final start = pos;
    while (pos < len &&
        (_isIdentPart(s.codeUnitAt(pos)) ||
            s.codeUnitAt(pos) == 0x2D ||
            s.codeUnitAt(pos) == 0x3A)) {
      pos++;
    }
    if (pos == start) _fail('Invalid boundary after within');
    final name = s.substring(start, pos);
    return CqpBoundary(name: name);
  }

  String _parseStringOrBareValue() {
    _skipWs();
    if (pos >= len) _fail('Missing value');
    final cu = s.codeUnitAt(pos);
    if (cu == 0x22 || cu == 0x27) {
      final quote = cu;
      pos++;
      final buf = StringBuffer();
      while (pos < len) {
        final c = s.codeUnitAt(pos);
        if (c == 0x5C && pos + 1 < len) {
          buf.writeCharCode(s.codeUnitAt(pos + 1));
          pos += 2;
          continue;
        }
        if (c == quote) {
          pos++;
          return buf.toString();
        }
        buf.writeCharCode(c);
        pos++;
      }
      _fail('Unclosed quote');
    }
    final start = pos;
    while (pos < len) {
      final c = s.codeUnitAt(pos);
      if (_isSpace(c) || c == 0x3E || c == 0x29 || c == 0x2C || c == 0x26 || c == 0x7C) break;
      pos++;
    }
    if (pos == start) _fail('Missing value');
    return s.substring(start, pos);
  }

  // ---- Constraint expression parser (`:: ...`) ----

  CqpConstraint _parseConstraintOr() {
    var left = _parseConstraintAnd();
    while (true) {
      final saved = pos;
      _skipWs();
      if (pos < len && s.codeUnitAt(pos) == 0x7C) {
        pos++;
        if (pos < len && s.codeUnitAt(pos) == 0x7C) pos++;
        left = CqpOrConstraint(left, _parseConstraintAnd());
      } else {
        pos = saved;
        break;
      }
    }
    return left;
  }

  CqpConstraint _parseConstraintAnd() {
    var left = _parseConstraintUnary();
    while (true) {
      final saved = pos;
      _skipWs();
      if (pos < len && s.codeUnitAt(pos) == 0x26) {
        pos++;
        if (pos < len && s.codeUnitAt(pos) == 0x26) pos++;
        left = CqpAndConstraint(left, _parseConstraintUnary());
      } else {
        pos = saved;
        break;
      }
    }
    return left;
  }

  CqpConstraint _parseConstraintUnary() {
    _skipWs();
    if (pos < len && s.codeUnitAt(pos) == 0x21) {
      pos++;
      return CqpNotConstraint(_parseConstraintUnary());
    }
    if (pos < len && s.codeUnitAt(pos) == 0x28) {
      pos++;
      final inner = _parseConstraintOr();
      _skipWs();
      if (pos >= len || s.codeUnitAt(pos) != 0x29) {
        _fail('Unclosed ( in CQP :: constraint');
      }
      pos++;
      return inner;
    }
    return _parseConstraintAtom();
  }

  CqpConstraint _parseConstraintAtom() {
    _skipWs();
    if (pos >= len || _peekKeyword('within') || _nearAhead.hasMatch(s.substring(pos))) {
      _fail('Expected constraint after ::');
    }
    final ident = _parseIdent('constraint identifier');
    _skipWs();

    // Function call: `dep(a, b[, rel])` or `edge(a, b, name[, val])`
    if (pos < len && s.codeUnitAt(pos) == 0x28) {
      pos++;
      if (ident == 'dep') {
        return _parseDepCall();
      }
      if (ident == 'edge') {
        return _parseEdgeCall();
      }
      _fail('Unknown CQP constraint function "$ident"');
    }

    // Attribute comparison: `a.Case == b.Case`, `a.lemma = /.../`, `a.Case != "Nom"`
    if (pos >= len || s.codeUnitAt(pos) != 0x2E) {
      _fail('Expected "." or "(" after "$ident" in CQP :: constraint');
    }
    pos++;
    final attr = _parseIdent('attribute name');
    final leftRef = CqpAttrRef(ident, attr);

    _skipWs();
    final CqpCompareOp op;
    if (pos + 1 < len && s.codeUnitAt(pos) == 0x3D && s.codeUnitAt(pos + 1) == 0x3D) {
      op = CqpCompareOp.exactEq;
      pos += 2;
    } else if (pos + 1 < len && s.codeUnitAt(pos) == 0x21 && s.codeUnitAt(pos + 1) == 0x3D) {
      op = CqpCompareOp.neq;
      pos += 2;
    } else if (pos < len && s.codeUnitAt(pos) == 0x3D) {
      op = CqpCompareOp.foldedEq;
      pos++;
    } else {
      _fail('Expected ==, !=, or = in CQP :: constraint');
    }

    _skipWs();
    if (pos >= len) _fail('Missing right-hand side in CQP :: constraint');
    final cu = s.codeUnitAt(pos);
    final CqpCompareRhs rhs;
    if (cu == 0x2F) {
      // Regex literal `/pat/[flags]`
      final raw = _consumeRegexToken();
      final (re, pat, ci, _) = _parseRegexLiteralString(raw);
      rhs = CqpRegexRhs(re, pat, caseInsensitive: ci);
    } else if (cu == 0x22 || cu == 0x27) {
      rhs = CqpLiteralRhs(_parseStringOrBareValue());
    } else if (_isIdentStart(cu)) {
      final saved = pos;
      final rhsIdent = _parseIdent('right-hand side');
      if (pos < len && s.codeUnitAt(pos) == 0x2E) {
        pos++;
        final rhsAttr = _parseIdent('attribute name');
        rhs = CqpAttrRhs(CqpAttrRef(rhsIdent, rhsAttr));
      } else {
        pos = saved;
        rhs = CqpLiteralRhs(_parseStringOrBareValue());
      }
    } else {
      _fail('Invalid right-hand side in CQP :: constraint');
    }

    return CqpAttrCompareConstraint(leftRef, op, rhs);
  }

  CqpDepConstraint _parseDepCall() {
    _skipWs();
    final headLabel = _parseIdent('head label in dep()');
    _expectChar(0x2C, ',');
    _skipWs();
    final depLabel = _parseIdent('dependent label in dep()');
    _skipWs();
    String? relPattern;
    RegExp? relRegex;
    if (pos < len && s.codeUnitAt(pos) == 0x2C) {
      pos++;
      _skipWs();
      if (pos < len && s.codeUnitAt(pos) == 0x2F) {
        final raw = _consumeRegexToken();
        final (re, _, _, _) = _parseRegexLiteralString(raw);
        relRegex = re;
      } else {
        relPattern = _parseStringOrBareValue();
      }
      _skipWs();
    }
    _expectChar(0x29, ')');
    return CqpDepConstraint(headLabel, depLabel, relPattern: relPattern, relRegex: relRegex);
  }

  CqpEdgeConstraint _parseEdgeCall() {
    _skipWs();
    final fromLabel = _parseIdent('source label in edge()');
    _expectChar(0x2C, ',');
    _skipWs();
    final toLabel = _parseIdent('target label in edge()');
    _expectChar(0x2C, ',');
    _skipWs();
    final edgeName = _parseStringOrBareValue();
    _skipWs();
    String? valPattern;
    RegExp? valRegex;
    if (pos < len && s.codeUnitAt(pos) == 0x2C) {
      pos++;
      _skipWs();
      if (pos < len && s.codeUnitAt(pos) == 0x2F) {
        final raw = _consumeRegexToken();
        final (re, _, _, _) = _parseRegexLiteralString(raw);
        valRegex = re;
      } else {
        valPattern = _parseStringOrBareValue();
      }
      _skipWs();
    }
    _expectChar(0x29, ')');
    return CqpEdgeConstraint(
      fromLabel,
      toLabel,
      edgeName,
      valuePattern: valPattern,
      valueRegex: valRegex,
    );
  }

  String _consumeRegexToken() {
    final start = pos;
    pos++; // skip '/'
    var inClass = false;
    var closed = false;
    while (pos < len) {
      final cu = s.codeUnitAt(pos);
      if (cu == 0x5C && pos + 1 < len) {
        pos += 2;
        continue;
      }
      if (cu == 0x5B) {
        inClass = true;
      } else if (cu == 0x5D && inClass) {
        inClass = false;
      } else if (cu == 0x2F && !inClass) {
        pos++;
        closed = true;
        break;
      }
      pos++;
    }
    if (!closed) _fail('Unclosed / regex literal');
    while (pos < len && _isIdentStart(s.codeUnitAt(pos))) {
      pos++;
    }
    return s.substring(start, pos);
  }

  String _parseIdent(String expected) {
    _skipWs();
    if (pos >= len || !_isIdentStart(s.codeUnitAt(pos))) {
      _fail('Expected $expected');
    }
    final start = pos++;
    while (pos < len && _isIdentPart(s.codeUnitAt(pos))) {
      pos++;
    }
    return s.substring(start, pos);
  }

  void _expectChar(int codeUnit, String display) {
    _skipWs();
    if (pos >= len || s.codeUnitAt(pos) != codeUnit) {
      _fail('Expected "$display"');
    }
    pos++;
  }
}

// ============================================================================
// Thompson NFA Compiler & Executor
// ============================================================================

/// Compiled token-level predicate binder supplied by `query.dart` so CQP reuses
/// all existing folding, Judaeo-Arabic, Strong's, wildcard, fuzzy, morph-part,
/// and TEI `in:` matching logic identically.
abstract class BoundCqpAtom {
  bool get canBeAnchor;
  int get cost;
  Uint32List candidates();
  int end(int token);
}

typedef BindCqpToken = BoundCqpAtom Function(CqpTokenNode node);

enum _NfaKind { split, match, accept }

class _NfaState {
  _NfaState.split(this.out1, this.out2) : kind = _NfaKind.split, atomIndex = -1, labelId = -1;

  _NfaState.match(this.atomIndex, this.out1, {this.labelId = -1})
    : kind = _NfaKind.match,
      out2 = -1;

  _NfaState.accept() : kind = _NfaKind.accept, atomIndex = -1, labelId = -1, out1 = -1, out2 = -1;

  final _NfaKind kind;
  final int atomIndex;
  final int labelId;
  int out1;
  int out2;
}

/// Bound and NFA-compiled [CqpExpression] ready to execute against a [Pack]
/// (and optional [CorpusGraph]).
class BoundCqpExpression {
  BoundCqpExpression(this.pack, this.expr, BindCqpToken bindToken, {this.graph}) {
    final labelIds = {for (final (idx, name) in expr.labels.indexed) name: idx};
    _labelIds = labelIds;
    final states = <_NfaState>[];
    final atoms = <BoundCqpAtom>[];
    final atomNodes = <CqpTokenNode>[];

    (int start, int end) compile(CqpNode node) {
      switch (node) {
        case CqpTokenNode():
          final atomIdx = atoms.length;
          atoms.add(bindToken(node));
          atomNodes.add(node);
          final accept = states.length;
          states.add(_NfaState.split(-1, -1));
          final lid = node.label == null ? -1 : labelIds[node.label!]!;
          final s = states.length;
          states.add(_NfaState.match(atomIdx, accept, labelId: lid));
          return (s, accept);

        case CqpSeqNode(:final items):
          var (firstStart, curEnd) = compile(items.first);
          for (var i = 1; i < items.length; i++) {
            final (nextStart, nextEnd) = compile(items[i]);
            states[curEnd].out1 = nextStart;
            curEnd = nextEnd;
          }
          return (firstStart, curEnd);

        case CqpAltNode(:final branches):
          final join = states.length;
          states.add(_NfaState.split(-1, -1));
          var (accStart, accEnd) = compile(branches.first);
          states[accEnd].out1 = join;
          for (var i = 1; i < branches.length; i++) {
            final (bStart, bEnd) = compile(branches[i]);
            states[bEnd].out1 = join;
            final split = states.length;
            states.add(_NfaState.split(accStart, bStart));
            accStart = split;
          }
          return (accStart, join);

        case CqpRepeatNode(:final inner, :final min, :final max):
          final after = states.length;
          states.add(_NfaState.split(-1, -1));

          int? chainStart;
          int? chainEnd;
          void appendCompiled(int s, int e) {
            if (chainStart == null) {
              chainStart = s;
              chainEnd = e;
            } else {
              states[chainEnd!].out1 = s;
              chainEnd = e;
            }
          }

          for (var k = 0; k < min; k++) {
            final (s, e) = compile(inner);
            appendCompiled(s, e);
          }

          if (max == null) {
            // Unbounded tail: loopStart -> split(body.start, after), body.end -> loopStart.
            final (bStart, bEnd) = compile(inner);
            final loopStart = states.length;
            states.add(_NfaState.split(bStart, after));
            states[bEnd].out1 = loopStart;
            appendCompiled(loopStart, after);
          } else {
            final opt = max - min;
            for (var k = 0; k < opt; k++) {
              final (bStart, bEnd) = compile(inner);
              final skipSplit = states.length;
              states.add(_NfaState.split(bStart, after));
              appendCompiled(skipSplit, bEnd);
            }
            if (chainStart == null) {
              return (after, after);
            }
            states[chainEnd!].out1 = after;
          }
          return (chainStart!, after);
      }
    }

    final (start, end) = compile(expr.root);
    final acceptState = states.length;
    states.add(_NfaState.accept());
    states[end].out1 = acceptState;

    _states = states;
    _atoms = atoms;
    _startState = start;
    _acceptState = acceptState;

    // Precompute first-token atoms reachable via epsilon from `_startState`.
    final firstSet = <int>{};
    var canEmpty = false;
    final seen = Uint8List(states.length);
    final stack = <int>[start];
    while (stack.isNotEmpty) {
      final st = stack.removeLast();
      if (st < 0 || seen[st] != 0) continue;
      seen[st] = 1;
      final node = states[st];
      switch (node.kind) {
        case _NfaKind.split:
          if (node.out1 >= 0) stack.add(node.out1);
          if (node.out2 >= 0) stack.add(node.out2);
        case _NfaKind.match:
          firstSet.add(node.atomIndex);
        case _NfaKind.accept:
          canEmpty = true;
      }
    }
    _firstAtoms = firstSet.toList();
    _canAcceptEmpty = canEmpty;

    // Precompute cheapest required anchor list for fast posting-list pruning.
    final anchors = _computeAnchorAtoms(expr.root, atomNodes, atoms);
    _anchorAtoms = anchors;
    _cost = anchors == null ? pack.tokenCount : anchors.fold<int>(0, (sum, a) => sum + a.cost);
  }

  final Pack pack;
  final CqpExpression expr;
  final CorpusGraph? graph;
  late final Map<String, int> _labelIds;
  late final List<_NfaState> _states;
  late final List<BoundCqpAtom> _atoms;
  late final int _startState;
  late final int _acceptState;
  late final List<int> _firstAtoms;
  late final bool _canAcceptEmpty;
  late final List<BoundCqpAtom>? _anchorAtoms;
  late final int _cost;

  int get cost => _cost;

  late final CorpusGraph _resolvedGraph = graph ?? CorpusGraph.of(pack);

  /// Finds the cheapest set of atoms such that EVERY match of [node] must
  /// include at least one token matching one of the returned atoms, or `null`
  /// if no positive anchor is guaranteed (e.g. `[]+` or `[pos!="PUNCT"]+`).
  static List<BoundCqpAtom>? _computeAnchorAtoms(
    CqpNode root,
    List<CqpTokenNode> atomNodes,
    List<BoundCqpAtom> atoms,
  ) {
    // Map identity of CqpTokenNode -> BoundCqpAtom (first occurrence if repeated).
    final map = Map<CqpTokenNode, BoundCqpAtom>.identity();
    for (var i = 0; i < atomNodes.length; i++) {
      map.putIfAbsent(atomNodes[i], () => atoms[i]);
    }

    int listCost(List<BoundCqpAtom> list) => list.fold(0, (s, a) => s + a.cost);

    List<BoundCqpAtom>? anchorOf(CqpNode node) {
      switch (node) {
        case CqpTokenNode():
          final b = map[node];
          if (b == null || !b.canBeAnchor) return null;
          return [b];
        case CqpSeqNode(:final items):
          List<BoundCqpAtom>? best;
          var bestCost = -1;
          for (final item in items) {
            final cand = anchorOf(item);
            if (cand == null) continue;
            final c = listCost(cand);
            if (best == null || c < bestCost) {
              best = cand;
              bestCost = c;
            }
          }
          return best;
        case CqpRepeatNode(:final inner, :final min):
          if (min < 1) return null;
          return anchorOf(inner);
        case CqpAltNode(:final branches):
          final combined = <BoundCqpAtom>[];
          for (final b in branches) {
            final cand = anchorOf(b);
            if (cand == null) return null;
            combined.addAll(cand);
          }
          return combined;
      }
    }

    return anchorOf(root);
  }

  /// Runs the compiled NFA over [pack] and returns all non-overlapping
  /// leftmost-longest spans `({int start, int end})`.
  List<({int start, int end})> match() {
    if (pack.tokenCount == 0 || pack.passageCount == 0) return const [];
    if (_anchorAtoms != null && _cost == 0) return const [];

    // Resolve candidate anchor tokens (if any) to prune passages/boundaries.
    List<int>? anchorTokens;
    if (_anchorAtoms case final anchors?) {
      if (anchors.length == 1) {
        anchorTokens = anchors.single.candidates();
      } else {
        final merged = <int>[];
        for (final a in anchors) {
          merged.addAll(a.candidates());
        }
        merged.sort();
        anchorTokens = merged;
      }
      if (anchorTokens.isEmpty) return const [];
    }

    final boundaries = _resolveBoundaries(anchorTokens);
    if (boundaries.isEmpty) return const [];

    final candidates = <({int start, int end})>[];
    final seenStamps = Int32List(_states.length);
    var stamp = 0;

    for (final (bStart, bEnd) in boundaries) {
      if (bEnd <= bStart) continue;
      for (var start = bStart; start < bEnd; start++) {
        if (!_canAcceptEmpty && !_matchesFirstAtom(start)) continue;

        final int end;
        if (expr.constraint == null) {
          final (e, nextStamp) = _runUnlabeled(start, bEnd, seenStamps, stamp);
          end = e;
          stamp = nextStamp;
        } else {
          end = _runLabeled(start, bEnd);
        }

        if (end > start) {
          candidates.add((start: start, end: end));
          start = end - 1;
        }
      }
    }
    if (candidates.length <= 1) return candidates;
    candidates.sort(
      (a, b) => a.start != b.start ? a.start.compareTo(b.start) : b.end.compareTo(a.end),
    );
    final out = <({int start, int end})>[];
    for (final s in candidates) {
      if (out.isEmpty || s.start >= out.last.end) out.add(s);
    }
    return out;
  }

  bool _matchesFirstAtom(int token) {
    for (var i = 0; i < _firstAtoms.length; i++) {
      if (_atoms[_firstAtoms[i]].end(token) >= 0) return true;
    }
    return false;
  }

  (int end, int stamp) _runUnlabeled(int start, int limit, Int32List seen, int stamp) {
    var current = <int>[];
    var next = <int>[];
    Map<int, List<int>>? future;
    final stack = <int>[];

    void addClosure(int state, List<int> target, int curStamp) {
      stack.add(state);
      while (stack.isNotEmpty) {
        final s = stack.removeLast();
        if (s < 0 || seen[s] == curStamp) continue;
        seen[s] = curStamp;
        final node = _states[s];
        if (node.kind == _NfaKind.split) {
          if (node.out2 >= 0) stack.add(node.out2);
          if (node.out1 >= 0) stack.add(node.out1);
        } else {
          target.add(s);
        }
      }
    }

    stamp++;
    addClosure(_startState, current, stamp);
    var longestEnd = -1;

    for (var t = start; t <= limit; t++) {
      if (future != null) {
        final arriving = future.remove(t);
        if (arriving != null) {
          for (final s in arriving) {
            addClosure(s, current, stamp);
          }
        }
      }
      if (current.isEmpty) {
        if (future == null || future.isEmpty) break;
        continue;
      }

      for (var i = 0; i < current.length; i++) {
        if (current[i] == _acceptState && t > start) {
          longestEnd = t;
        }
      }
      if (t == limit) break;

      stamp++;
      next.clear();
      for (var i = 0; i < current.length; i++) {
        final s = current[i];
        final node = _states[s];
        if (node.kind != _NfaKind.match) continue;
        final nextPos = _atoms[node.atomIndex].end(t);
        if (nextPos < 0 || nextPos > limit) continue;
        if (nextPos == t + 1) {
          addClosure(node.out1, next, stamp);
        } else {
          ((future ??= <int, List<int>>{})[nextPos] ??= <int>[]).add(node.out1);
        }
      }
      final tmp = current;
      current = next;
      next = tmp;
    }

    return (longestEnd, stamp);
  }

  int _runLabeled(int start, int limit) {
    final labelCount = expr.labels.length;
    final initEnv = Int32List(labelCount)..fillRange(0, labelCount, -1);

    // Map position -> state -> list of distinct binding environments.
    final atPos = <int, Map<int, List<Int32List>>>{};

    void addEnv(Map<int, List<Int32List>> bucket, int state, Int32List env) {
      // Epsilon closure for this (state, env) pair.
      final stack = <int>[state];
      final localSeen = <int>{};
      while (stack.isNotEmpty) {
        final s = stack.removeLast();
        if (s < 0 || !localSeen.add(s)) continue;
        final node = _states[s];
        if (node.kind == _NfaKind.split) {
          if (node.out2 >= 0) stack.add(node.out2);
          if (node.out1 >= 0) stack.add(node.out1);
        } else {
          final list = bucket[s] ??= <Int32List>[];
          if (list.length >= _maxEnvPerState) continue;
          var dup = false;
          for (var i = 0; i < list.length; i++) {
            if (_envEquals(list[i], env)) {
              dup = true;
              break;
            }
          }
          if (!dup) list.add(env);
        }
      }
    }

    final startBucket = <int, List<Int32List>>{};
    addEnv(startBucket, _startState, initEnv);
    atPos[start] = startBucket;

    var longestEnd = -1;
    final constraint = expr.constraint!;

    for (var t = start; t <= limit; t++) {
      final bucket = atPos.remove(t);
      if (bucket == null || bucket.isEmpty) {
        if (atPos.isEmpty) break;
        continue;
      }

      if (t > start) {
        final accepted = bucket[_acceptState];
        if (accepted != null) {
          for (final env in accepted) {
            if (_evalConstraint(constraint, env)) {
              longestEnd = t;
              break;
            }
          }
        }
      }
      if (t == limit) break;

      for (final MapEntry(key: s, value: envs) in bucket.entries) {
        final node = _states[s];
        if (node.kind != _NfaKind.match) continue;
        final nextPos = _atoms[node.atomIndex].end(t);
        if (nextPos < 0 || nextPos > limit) continue;
        final targetBucket = atPos[nextPos] ??= <int, List<Int32List>>{};
        for (final env in envs) {
          final Int32List nextEnv;
          if (node.labelId >= 0) {
            nextEnv = Int32List.fromList(env);
            nextEnv[node.labelId] = t;
          } else {
            nextEnv = env;
          }
          addEnv(targetBucket, node.out1, nextEnv);
        }
      }
    }

    return longestEnd;
  }

  static bool _envEquals(Int32List a, Int32List b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ---- Boundary resolution (`within ...` or passages) ----

  List<(int start, int end)> _resolveBoundaries(List<int>? anchorTokens) {
    final within = expr.within;
    if (within == null) {
      if (anchorTokens == null) {
        return [for (var p = 0; p < pack.passageCount; p++) (pack.start(p), pack.end(p))];
      }
      final passages = <int>{};
      var p = 0;
      for (final tok in anchorTokens) {
        if (tok >= pack.end(p)) p = pack.passageOf(tok);
        passages.add(p);
      }
      final sorted = passages.toList()..sort();
      return [for (final idx in sorted) (pack.start(idx), pack.end(idx))];
    }

    final raw = <(int, int)>[];
    final seen = <(int, int)>{};

    void addSpan(int s, int e) {
      final cs = s < 0 ? 0 : s;
      final ce = e > pack.tokenCount ? pack.tokenCount : e;
      if (ce > cs && seen.add((cs, ce))) {
        raw.add((cs, ce));
      }
    }

    // 1. CorpusGraph nodes (native graph, overlays, or synthesized annotations).
    final graph = _resolvedGraph;
    final graphTypes = _matchingGraphTypes(graph, within.name);
    for (final gType in graphTypes) {
      for (final node in graph.nodesOfType(gType)) {
        if (within.attributes.isNotEmpty &&
            !_graphNodeMatchesAttrs(graph, node, within.attributes)) {
          continue;
        }
        addSpan(graph.firstSlot(node), graph.lastSlot(node) + 1);
      }
    }

    // 2. TEI StructureIndex spans (`ann.type == 'tei'`).
    final structSpans = StructureIndex.of(pack).match(within.toSelector());
    for (final sp in structSpans) {
      if (!sp.isPoint) addSpan(sp.start, sp.end);
    }

    // 3. Sentence punctuation / UD tree fallback for `within s` / `within sentence`
    //    when no explicit `s`/`sentence` nodes or TEI `<s>` tags exist.
    if (raw.isEmpty &&
        within.attributes.isEmpty &&
        (within.name == 's' || within.name == 'sentence')) {
      for (final sp in _fallbackSentences(pack)) {
        addSpan(sp.$1, sp.$2);
      }
    }

    // 4. Passage fallback for `within p` when no explicit `p` nodes exist.
    if (raw.isEmpty &&
        within.attributes.isEmpty &&
        (within.name == 'p' || within.name == 'passage')) {
      for (var p = 0; p < pack.passageCount; p++) {
        addSpan(pack.start(p), pack.end(p));
      }
    }

    if (raw.isEmpty) return const [];
    raw.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));

    if (anchorTokens == null) return raw;

    // Keep only boundaries containing at least one anchor token (via binary search).
    final filtered = <(int, int)>[];
    for (final b in raw) {
      if (_containsAnyToken(anchorTokens, b.$1, b.$2)) {
        filtered.add(b);
      }
    }
    return filtered;
  }

  static List<String> _matchingGraphTypes(CorpusGraph graph, String name) {
    final lower = name.toLowerCase();
    final out = <String>[];
    for (final t in graph.nodeTypes) {
      if (t == graph.slotType) continue;
      final tl = t.toLowerCase();
      if (tl == lower) {
        out.add(t);
      } else if ((lower == 's' && tl == 'sentence') || (lower == 'sentence' && tl == 's')) {
        out.add(t);
      }
    }
    return out;
  }

  static bool _graphNodeMatchesAttrs(CorpusGraph graph, int node, Map<String, String> attrs) {
    for (final MapEntry(:key, :value) in attrs.entries) {
      final actual = graph.featureValue(key, node);
      if (actual == null || actual.isEmpty) return false;
      if (value.isNotEmpty && !_matchWildcardCaseInsensitive(actual, value)) return false;
    }
    return true;
  }

  static final _sentenceEndPunct = RegExp(r'[.!?·;؛؟׃।。]');

  static List<(int, int)> _fallbackSentences(Pack pack) {
    final text = pack.layer('text');
    final after = pack.layer('after');
    final pos = pack.layer('pos');
    final out = <(int, int)>[];

    for (var p = 0; p < pack.passageCount; p++) {
      final pStart = pack.start(p);
      final pEnd = pack.end(p);
      if (pEnd <= pStart) continue;
      var sStart = pStart;
      for (var t = pStart; t < pEnd; t++) {
        final afterVal = after?.value(t) ?? '';
        final textVal = text?.value(t) ?? '';
        final isPunctTok = pos?.value(t) == 'PUNCT' || textVal.length == 1;
        final endsSentence =
            _sentenceEndPunct.hasMatch(afterVal) ||
            (isPunctTok && _sentenceEndPunct.hasMatch(textVal));
        if (endsSentence) {
          out.add((sStart, t + 1));
          sStart = t + 1;
        }
      }
      if (sStart < pEnd) {
        out.add((sStart, pEnd));
      }
    }
    return out;
  }

  static bool _containsAnyToken(List<int> sortedTokens, int start, int end) {
    var lo = 0;
    var hi = sortedTokens.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (sortedTokens[mid] < start) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo < sortedTokens.length && sortedTokens[lo] < end;
  }

  // ---- Post-match constraint evaluation (`::`) ----

  bool _evalConstraint(CqpConstraint c, Int32List env) {
    switch (c) {
      case CqpAndConstraint(:final left, :final right):
        return _evalConstraint(left, env) && _evalConstraint(right, env);
      case CqpOrConstraint(:final left, :final right):
        return _evalConstraint(left, env) || _evalConstraint(right, env);
      case CqpNotConstraint(:final inner):
        return !_evalConstraint(inner, env);
      case CqpAttrCompareConstraint(:final left, :final op, :final right):
        return _evalAttrCompare(left, op, right, env);
      case CqpDepConstraint():
        return _evalDep(c, env);
      case CqpEdgeConstraint():
        return _evalEdge(c, env);
    }
  }

  bool _evalAttrCompare(CqpAttrRef left, CqpCompareOp op, CqpCompareRhs right, Int32List env) {
    final lTok = env[_labelIds[left.label]!];
    if (lTok < 0) return false;
    final lVal = _resolveAttrValue(lTok, left.attr, folded: op == CqpCompareOp.foldedEq);
    if (lVal == null || lVal.isEmpty) return false;

    switch (right) {
      case CqpAttrRhs(:final ref):
        final rTok = env[_labelIds[ref.label]!];
        if (rTok < 0) return false;
        final rVal = _resolveAttrValue(rTok, ref.attr, folded: op == CqpCompareOp.foldedEq);
        if (rVal == null || rVal.isEmpty) return false;
        return switch (op) {
          CqpCompareOp.exactEq => lVal == rVal,
          CqpCompareOp.foldedEq => lVal == rVal,
          CqpCompareOp.neq => lVal != rVal,
        };

      case CqpLiteralRhs(:final value):
        final cmpTarget = op == CqpCompareOp.foldedEq ? fold(value, _attrLang(left.attr)) : value;
        final matched = _matchWildcard(lVal, cmpTarget);
        return op == CqpCompareOp.neq ? !matched : matched;

      case CqpRegexRhs(:final regex, :final caseInsensitive):
        final rawL = _resolveAttrValue(lTok, left.attr, folded: false) ?? '';
        var matched = regex.hasMatch(rawL);
        if (!matched &&
            op != CqpCompareOp.exactEq &&
            (caseInsensitive || !hasUppercaseHint(right.pattern))) {
          final foldedL = _resolveAttrValue(lTok, left.attr, folded: true);
          if (foldedL != null && foldedL != rawL) {
            matched = RegExp(right.pattern, unicode: true, caseSensitive: false).hasMatch(foldedL);
          }
        }
        return op == CqpCompareOp.neq ? !matched : matched;
    }
  }

  String _attrLang(String attr) =>
      const {'gloss', 'sense', 'domain'}.contains(attr) ? 'en' : pack.info.language;

  String? _resolveAttrValue(int token, String attr, {required bool folded}) {
    if (attr == 'word' || attr == 'text') {
      final layer = folded ? (pack.layer('form') ?? pack.layer('text')) : pack.layer('text');
      final v = layer?.value(token);
      return (v == null || v.isEmpty) ? null : v;
    }
    if (attr == 'deprel' || attr == 'relation') {
      final layer = pack.layer(attr) ?? pack.layer(attr == 'deprel' ? 'relation' : 'deprel');
      final v = layer?.value(token);
      if (v != null && v.isNotEmpty) {
        return folded ? fold(v, pack.info.language) : v;
      }
      return null;
    }
    // 1. Direct token layer on pack.
    if (folded && pack.hasLayer('$attr~')) {
      final v = pack.layer('$attr~')!.value(token);
      if (v.isNotEmpty) return v;
    }
    if (pack.layer(attr) case final layer?) {
      final v = layer.value(token);
      if (v.isNotEmpty) return folded ? fold(v, _attrLang(attr)) : v;
    }
    // 2. UD morph sub-feature (e.g. `Case`, `Number`, `Gender`, `Tense`, ...).
    if (_isUdMorphFeatureName(attr)) {
      final morph = pack.layer('morph')?.value(token);
      if (morph != null && morph.isNotEmpty) {
        final sub = extractMorphFeature(morph, attr);
        if (sub != null && sub.isNotEmpty) {
          return folded ? sub.toLowerCase() : sub;
        }
      }
    }
    // 3. Direct CorpusGraph slot feature (if native graph or overlay provided).
    if (graph != null || pack.hasGraph) {
      final v = _resolvedGraph.featureValue(attr, token);
      if (v != null && v.isNotEmpty) {
        return folded ? fold(v, _attrLang(attr)) : v;
      }
    }
    return null;
  }

  /// Evaluates `dep(head, dep[, rel])` via [CorpusGraph] (`head` and `dep`
  /// edges) and UD `head`/`relation`/`deprel` token layers.
  bool _evalDep(CqpDepConstraint c, Int32List env) {
    final headTok = env[_labelIds[c.headLabel]!];
    final depTok = env[_labelIds[c.depLabel]!];
    if (headTok < 0 || depTok < 0) return false;

    final graph = _resolvedGraph;
    final relFallback = (pack.layer('relation') ?? pack.layer('deprel'))?.value(depTok);

    bool matchesRel(String? edgeValue) {
      if (c.relPattern == null && c.relRegex == null) return true;
      final effective = (edgeValue != null && edgeValue.isNotEmpty)
          ? edgeValue
          : (relFallback != null && relFallback.isNotEmpty ? relFallback : null);
      if (effective == null) return false;
      if (c.relRegex case final re?) return re.hasMatch(effective);
      return _matchWildcard(effective, c.relPattern!);
    }

    // Standard CrispFolio synthesized + native edge direction: dependent -> head.
    for (final edgeName in const ['head', 'dep']) {
      for (final edge in graph.edgesOut(edgeName, depTok)) {
        if (edge.to == headTok && matchesRel(edge.value)) return true;
      }
    }
    return false;
  }

  /// Evaluates `edge(from, to, edgeName[, value])` directly on [CorpusGraph].
  bool _evalEdge(CqpEdgeConstraint c, Int32List env) {
    final fromTok = env[_labelIds[c.fromLabel]!];
    final toTok = env[_labelIds[c.toLabel]!];
    if (fromTok < 0 || toTok < 0) return false;
    final graph = _resolvedGraph;
    for (final edge in graph.edgesOut(c.edgeName, fromTok)) {
      if (edge.to != toTok) continue;
      if (c.valuePattern == null && c.valueRegex == null) return true;
      final v = edge.value;
      if (v == null) continue;
      if (c.valueRegex case final re?) {
        if (re.hasMatch(v)) return true;
      } else if (_matchWildcard(v, c.valuePattern!)) {
        return true;
      }
    }
    return false;
  }
}

/// Extracts a UD key-value morphological feature such as `Case` from a
/// pipe-separated `morph` string like `Case=Nom|Gender=Masc|Number=Sing`.
String? extractMorphFeature(String morph, String featureName) {
  final target = featureName.toLowerCase();
  var start = 0;
  final n = morph.length;
  while (start < n) {
    var end = morph.indexOf('|', start);
    if (end < 0) end = n;
    final eq = morph.indexOf('=', start);
    if (eq > start && eq < end) {
      final key = morph.substring(start, eq).trim();
      if (key.length == target.length && key.toLowerCase() == target) {
        return morph.substring(eq + 1, end).trim();
      }
    }
    start = end + 1;
  }
  return null;
}

/// Returns true if regex [pattern] contains an explicit uppercase character
/// (outside escape sequences like `\D`, `\S`, `\W`, `\P`, `\p{...}`), indicating
/// the user intends case-sensitive matching against the raw layer rather than
/// the lowercased folded companion layer.
bool hasUppercaseHint(String pattern) {
  for (var i = 0; i < pattern.length; i++) {
    final cu = pattern.codeUnitAt(i);
    if (cu == 0x5C && i + 1 < pattern.length) {
      // Skip regex escape like \D, \S, \W, \B, \p{Lu}.
      i++;
      if ((pattern.codeUnitAt(i) == 0x70 || pattern.codeUnitAt(i) == 0x50) &&
          i + 1 < pattern.length &&
          pattern.codeUnitAt(i + 1) == 0x7B) {
        final close = pattern.indexOf('}', i + 2);
        if (close > i) i = close;
      }
      continue;
    }
    final ch = pattern[i];
    if (ch != ch.toLowerCase() && ch == ch.toUpperCase()) return true;
  }
  return false;
}

bool _matchWildcard(String value, String pattern) {
  if (!pattern.contains('*') && !pattern.contains('?')) return value == pattern;
  final buf = StringBuffer('^');
  for (var i = 0; i < pattern.length; i++) {
    final c = pattern[i];
    if (c == '*') {
      buf.write('.*');
    } else if (c == '?') {
      buf.write('.');
    } else {
      buf.write(RegExp.escape(c));
    }
  }
  buf.write(r'$');
  return RegExp(buf.toString(), unicode: true, dotAll: true).hasMatch(value);
}

bool _matchWildcardCaseInsensitive(String value, String pattern) {
  if (!pattern.contains('*') && !pattern.contains('?')) {
    return value.toLowerCase() == pattern.toLowerCase();
  }
  final buf = StringBuffer('^');
  for (var i = 0; i < pattern.length; i++) {
    final c = pattern[i];
    if (c == '*') {
      buf.write('.*');
    } else if (c == '?') {
      buf.write('.');
    } else {
      buf.write(RegExp.escape(c));
    }
  }
  buf.write(r'$');
  return RegExp(buf.toString(), unicode: true, caseSensitive: false, dotAll: true).hasMatch(value);
}
