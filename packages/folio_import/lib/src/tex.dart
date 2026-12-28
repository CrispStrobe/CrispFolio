/// Writes a formula in TeX as a line of text: `\frac{m}{c + v}` is `m/(c + v)`, and `x^2` is `x²`.
///
/// The German editions have few signs in their formulas: fractions, roots, small numbers above and
/// below and some letters. Null for a formula with anything else, which has to stay as it is.
String? plainFormula(String tex) {
  final reader = _Formula(tex.replaceAll(RegExp(r'\s+'), ' ').trim());
  final text = reader.read();
  return reader.failed || reader.at < reader.source.length ? null : text.trim();
}

const _signs = {
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'eta': 'η',
  'zeta': 'ζ',
  'chi': 'χ',
  'tau': 'τ',
  'varphi': 'φ', //
  'cdot': '·', 'cdotp': '·', 'cdots': '⋯', 'ldots': '…', 'infty': '∞', 'prime': '′', 'times': '×',
  'log': 'log', 'cos': 'cos', 'sin': 'sin', 'll': '≪', 'pm': '±', //
};

const _above = {
  '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', //
  '9': '⁹', '+': '⁺', '-': '⁻', 'n': 'ⁿ', 'm': 'ᵐ', '′': '′', ' ': ' ',
};
const _below = {
  '0': '₀', '1': '₁', '2': '₂', '3': '₃', '4': '₄', '5': '₅', '6': '₆', '7': '₇', '8': '₈', //
  '9': '₉', '+': '₊', '-': '₋',
};

/// Two words behind one brace: Marx divides W into A and Pm.
final _pair = RegExp(r'\{(\w+) \\atop (\w+)\}');

class _Formula {
  _Formula(this.source);

  final String source;
  var at = 0;
  var failed = false;

  String read({bool group = false}) {
    final out = StringBuffer();
    while (at < source.length && !failed) {
      final c = source[at];
      if (c == '}') {
        if (!group) failed = true;
        return '$out';
      }
      if (c == r'\') {
        _command(out);
      } else if (_pair.matchAsPrefix(source, at) case final pair?) {
        out.write('{${pair[1]}, ${pair[2]}}');
        at = pair.end;
      } else if (c == '{') {
        out.write(_group());
      } else if (c == '^' || c == '_') {
        at++;
        final small = _argument(), signs = c == '^' ? _above : _below;
        out.write(
          small.split('').every(signs.containsKey)
              ? small.split('').map((s) => signs[s]).join()
              : '$c${_one(small)}',
        );
      } else {
        out.write(c);
        at++;
      }
    }
    if (group) failed = true;
    return '$out';
  }

  void _command(StringBuffer out) {
    final name = RegExp(r'[A-Za-z]+').matchAsPrefix(source, at + 1)?[0];
    if (name == null) {
      failed = true;
      return;
    }
    at += name.length + 1;
    switch (name) {
      case 'frac' || 'nicefrac' || 'tfrac':
        final above = _one(_argument()), below = _one(_argument()), before = '$out';
        // Twenty-six and 6/19 is not 266/19.
        if (RegExp(r'\d$').hasMatch(before)) out.write(' ');
        out.write('$above/$below');
        // And 6/19 of v is not 6/(19 v).
        if (at < source.length && RegExp(r'[A-Za-z0-9]').hasMatch(source[at])) out.write(' ');
      case 'sqrt':
        out.write('√${_one(_argument())}');
      case 'mathrm' || 'mathit' || 'text':
        out.write(_argument());
      default:
        // Some formulas lack the space after the name.
        final sign = _signs[name] ?? _signs[name.startsWith('cdot') ? 'cdot' : ''];
        if (sign == '·') at -= name.length - RegExp('cdotp?').matchAsPrefix(name)![0]!.length;
        if (sign == null) {
          failed = true;
          return;
        }
        out.write(sign);
    }
  }

  String _argument() {
    while (at < source.length && source[at] == ' ') {
      at++;
    }
    if (at == source.length) {
      failed = true;
      return '';
    }
    if (source[at] == '{') return _group();
    if (source[at] == r'\') {
      final out = StringBuffer();
      _command(out);
      return '$out';
    }
    return source[at++];
  }

  String _group() {
    at++;
    final inner = read(group: true);
    if (failed) return '';
    at++;
    return inner.trim();
  }

  /// [term] in brackets if it has more than one part.
  static String _one(String term) =>
      RegExp(r'^[\p{L}\p{N}.,½¼¾%′₀-₉⁰¹²³⁴-⁹]+$', unicode: true).hasMatch(term) ||
          term.startsWith('(') && term.indexOf(')') == term.length - 1
      ? term
      : '($term)';
}
