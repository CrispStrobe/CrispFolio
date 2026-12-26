/// `Liber II` of a work, if its [title] ends like that: `Contra Eunomium, liber II`,
/// `Nisibis 4`, `Patrologia Graeca, vol. 86, pars 2`. The numbers lead from the
/// largest part to the smallest.
///
/// A title alone does not prove it, `Henricus VIII` is a king. So a `Corpus`
/// believes it only if an author has two or more parts of a whole.
({String whole, List<int> part})? workPartOf(String title) {
  final part = <int>[];
  var whole = title.trim();
  while (true) {
    final m = _numbered.firstMatch(whole);
    final number = m == null ? null : int.tryParse(m[2]!) ?? _roman(m[2]!);
    // A year is no part, and `libri V` are five.
    if (number == null || number > 999 || _several.hasMatch(m![1]!)) break;
    part.insert(0, number);
    whole = m[1]!;
    final labelled = whole.replaceFirst(_label, '');
    if (labelled == whole) break;
    whole = labelled;
  }
  whole = whole.replaceFirst(_loose, '');
  return part.isEmpty || whole.isEmpty ? null : (whole: whole, part: part);
}

final _numbered = RegExp(r'^(.*\S)\s+(\d+|[IVXLCDM]+)$');
final _several = RegExp(r'(?:^|\s)libri$', caseSensitive: false);

/// A word after a comma or colon, and those that stand without them.
final _label = RegExp(
  r'(?:\s*[,:]\s*(?:\p{L}|\p{M})+\.?|\s+(?:book|liber|part|pars|vol\.|tom\.|tomus|sermo))$',
  caseSensitive: false,
  unicode: true,
);
final _loose = RegExp(r'[\s,:;]+$');

final _romanForm = RegExp(r'^M*(?:CM|CD|D?C{0,4})(?:XC|XL|L?X{0,4})(?:IX|IV|V?I{0,4})$');
const _romanValues = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100, 'D': 500, 'M': 1000};

/// The value of a Roman number, also of `IIII`, or null.
int? _roman(String s) {
  if (s.isEmpty || !_romanForm.hasMatch(s)) return null;
  var sum = 0;
  for (var i = 0; i < s.length; i++) {
    final value = _romanValues[s[i]]!;
    sum += i + 1 < s.length && value < _romanValues[s[i + 1]]! ? -value : value;
  }
  return sum;
}
