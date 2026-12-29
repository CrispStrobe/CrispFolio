part of 'citations.dart';

// A Hebrew book name plus two explicit canonical numbers is required.
// Never carry the previous book across "שם", or treat a daf as a verse.
const _booksHe = {
  'בראשית': 'GEN',
  'שמות': 'EXO',
  'ויקרא': 'LEV',
  'במדבר': 'NUM',
  'דברים': 'DEU',
  'יהושע': 'JOS',
  'שופטים': 'JDG',
  'רות': 'RUT',
  'שמואל א': '1SA',
  'שמואל ב': '2SA',
  'מלכים א': '1KI',
  'מלכים ב': '2KI',
  'דברי הימים א': '1CH',
  'דברי הימים ב': '2CH',
  'עזרא': 'EZR',
  'נחמיה': 'NEH',
  'אסתר': 'EST',
  'איוב': 'JOB',
  'תהלים': 'PSA',
  'תהילים': 'PSA',
  'משלי': 'PRO',
  'קהלת': 'ECC',
  'שיר השירים': 'SNG',
  'שה"ש': 'SNG',
  'ישעיהו': 'ISA',
  'ישעיה': 'ISA',
  "ישעי'": 'ISA',
  'ירמיהו': 'JER',
  'ירמיה': 'JER',
  "ירמי'": 'JER',
  'איכה': 'LAM',
  'יחזקאל': 'EZK',
  'דניאל': 'DAN',
  'הושע': 'HOS',
  'יואל': 'JOL',
  'עמוס': 'AMO',
  'עובדיה': 'OBA',
  'יונה': 'JON',
  'מיכה': 'MIC',
  'נחום': 'NAM',
  'חבקוק': 'HAB',
  'צפניה': 'ZEP',
  'חגי': 'HAG',
  'זכריה': 'ZEC',
  "זכרי'": 'ZEC',
  'מלאכי': 'MAL',
};

String _numeral(int n) {
  const ones = ' אבגדהוזחט', tens = ' יכלמנסעפצ';
  final rest = n % 100;
  final prefix = n >= 100 ? 'ק' : '';
  if (rest == 15 || rest == 16) return prefix + (rest == 15 ? 'טו' : 'טז');
  return prefix + (rest < 10 ? '' : tens[rest ~/ 10]) + (rest % 10 == 0 ? '' : ones[rest % 10]);
}

final _numbersHe = {for (var i = 1; i <= 176; i++) _numeral(i): i};
const _numberHe = r"""([א-ת]'?|[א-ת]{1,2}"?[א-ת])""";
final _biblicalCitation = RegExp(
  r'(?:^|[^א-ת])((' +
      _booksHe.keys.map(RegExp.escape).join('|') +
      r')\s+' +
      _numberHe +
      r'\s*,\s*' +
      _numberHe +
      r""")(?![א-ת'"0-9])""",
);

final _marksHe = RegExp(r'[\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4\u05c5\u05c7]');
final _lettersHe = RegExp('[א-ת]');

/// Keep original UTF-16 offsets even when the displayed text has vowel points.
Iterable<InlineCitation> _hebrewCitations(String text) sync* {
  if (!text.contains(',') || !_lettersHe.hasMatch(text)) return;
  var clean = text.replaceAll('״', '"').replaceAll('׳', "'").replaceAll('’', "'");
  List<int>? offsets;
  if (_marksHe.hasMatch(clean)) {
    offsets = [
      for (var i = 0; i < clean.length; i++)
        if (!_marksHe.hasMatch(clean[i])) i,
      clean.length,
    ];
    clean = clean.replaceAll(_marksHe, '');
  }
  int? number(String s) => _numbersHe[s.replaceAll('"', '').replaceAll("'", "")];
  for (final m in _biblicalCitation.allMatches(clean)) {
    final chapter = number(m[3]!), verse = number(m[4]!);
    if (chapter == null || chapter > 150 || verse == null) continue;
    final code = _booksHe[m[2]]!;
    final startClean = m.end - m[1]!.length;
    final start = offsets?[startClean] ?? startClean;
    final end = offsets?[m.end] ?? m.end;
    yield InlineCitation(
      start: start,
      end: end,
      display: text.substring(start, end),
      kind: CitationKind.scripture,
      bookCode: code,
      targetRef: '$code.$chapter.$verse',
    );
  }
}

/// Direct citations only. Availability is checked against an installed Bible.
Set<String> hebrewBibleCitations(String text) => {
  for (final c in _hebrewCitations(text)) c.targetRef,
};
