import 'dart:math';

import 'fold.dart';

/// Finds words that a scribe or an early printer may have written in place of
/// [word]: `michi` and `mihi`, `iusticia` and `iustitia`, `vnnd` and `und`,
/// `ειμη` and `ειμι`. Both sides are folded forms.
///
/// Beyond such habits up to [errors] letters may be wrong, missing or added, as
/// after text recognition.
bool Function(String form) similarTo(String word, String language, {int errors = 0}) {
  final rules = _rules[familyOf(language)] ?? _otherRules;
  final wanted = _key(word, rules);
  return (form) {
    // No rule makes a word more than twice as short.
    if (form.length > 2 * wanted.length + 4) return false;
    return _within(wanted, _key(form, rules), errors);
  };
}

String _key(String form, List<(RegExp, String)> rules) {
  var key = form;
  for (final (pattern, to) in rules) {
    key = key.replaceAllMapped(pattern, (m) => m.groupCount > 0 ? m[1]! : to);
  }
  return key.isEmpty ? form : key;
}

/// Whether at most [limit] letters have to be changed, added or left out.
bool _within(String a, String b, int limit) {
  if ((a.length - b.length).abs() > limit) return false;
  if (limit == 0) return a == b;
  var row = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final next = List.filled(b.length + 1, i);
    var best = i;
    for (var j = 1; j <= b.length; j++) {
      final same = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1);
      next[j] = min(row[j - 1] + (same ? 0 : 1), 1 + min(row[j], next[j - 1]));
      best = min(best, next[j]);
    }
    if (best > limit) return false;
    row = next;
  }
  return row.last <= limit;
}

List<(RegExp, String)> _compile(List<(String, String)> rules) => [
  for (final (pattern, to) in rules) (RegExp(pattern, unicode: true), to),
];

/// Double letters are the least stable part of any spelling.
const _double = (r'(\p{L})\1+', '');

final _otherRules = _compile(const [_double]);

/// Spelling habits, applied in this order to folded forms.
final _rules = {
  'latin': _compile(const [
    _double,
    ('(?<=i)ch(?=i)', 'h'), // michi, nichil
    ('ae|oe', 'e'), // celum, pena
    ('w', 'uu'),
    ('y', 'i'),
    ('ph', 'f'),
    ('h', ''),
    ('t(?=i[aeou])', 'c'), // iusticia
    ('k', 'c'),
    ('mp(?=[nst])', 'm'), // sumpsit, sollempnis
    ('n(?=[mpb])', 'm'), // inpius
    ('^ad(?=[cfglnprst])', 'a'), // adfero
    ('^in(?=[lr])', 'i'), // inlustris
    ('^con(?=[lr])', 'co'),
    ('xs', 'x'), // exsisto
  ]),
  'german': _compile(const [
    _double,
    ('th', 't'),
    ('dt', 't'),
    ('ck|c(?!h)', 'k'),
    ('tz', 'z'),
    ('y', 'i'),
    ('j(?=[^aeiou])', 'i'), // jhm
    ('^v(?=[^aeiou])', 'u'), // vnd
    ('(?<=[aeiou])w', 'u'), // frawen
    ('(?<=[aeiou])h', ''),
    ('ie', 'i'),
  ]),
  'greek': _compile(const [
    ('ττ', 'σ'), // Attic
    _double,
    ('ει|οι|υι|η|υ', 'ι'), // sound alike since late antiquity
    ('αι', 'ε'),
    ('ω', 'ο'),
    ('ι{2,}', 'ι'),
  ]),
  // Vowel letters inside a word are often written or left out.
  'hebrew': _compile(const [('(?<=.)[וי]', '')]),
  'arabic': _compile(const [('ء', ''), ('(?<=.)ا', '')]),
};
