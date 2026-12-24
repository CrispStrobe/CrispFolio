/// Biblical books: USFM code, then other names in English and German usage and
/// the abbreviations of Latin editions, including the Septuagint books.
const _books = {
  'GEN': 'Gen Gn Genesis 1Mose',
  'EXO': 'Ex Exod Exodus 2Mose',
  'LEV': 'Lev Lv Leviticus 3Mose',
  'NUM': 'Num Nm Numbers Numeri 4Mose',
  'DEU': 'Deut Dtn Dt Deuteronomy Deuteronomium 5Mose',
  'JOS': 'Josh Jos Joshua Josua',
  'JDG': 'Judg Ri Judges Richter Jdc Idc',
  'RUT': 'Ruth Rut Ru Rt',
  '1SA': '1Sam 1Samuel 1Kgdms 1Sm 1Rg',
  '2SA': '2Sam 2Samuel 2Kgdms 2Sm 2Rg',
  '1KI': '1Kgs 1Kön 1Kings 1Könige 3Kgdms 3Rg',
  '2KI': '2Kgs 2Kön 2Kings 2Könige 4Kgdms 4Rg',
  '1CH': '1Chr 1Chronicles 1Chronik 1Par',
  '2CH': '2Chr 2Chronicles 2Chronik 2Par',
  'EZR': 'Ezra Esr Esra',
  'NEH': 'Neh Nehemiah Nehemia',
  'EST': 'Esth Est Esther Ester',
  'JOB': 'Job Ijob Hiob Hi Jb Iob',
  'PSA': 'Ps Pss Psalm Psalms Psalmen',
  'PRO': 'Prov Spr Proverbs Sprüche Prv',
  'ECC': 'Eccl Koh Qoh Ecclesiastes Kohelet Prediger Ecl',
  'SNG': 'Song Hld Cant Hoheslied Ct',
  'ISA': 'Isa Jes Isaiah Jesaja Is',
  'JER': 'Jer Jeremiah Jeremia Jr Ier',
  'LAM': 'Lam Klgl Lamentations Klagelieder',
  'EZK': 'Ezek Ez Ezekiel Ezechiel Hesekiel',
  'DAN': 'Dan Dn Daniel',
  'HOS': 'Hos Hosea Os',
  'JOL': 'Joel Jl Ioel',
  'AMO': 'Amos Am',
  'OBA': 'Obad Obd Obadiah Obadja Abd',
  'JON': 'Jonah Jona Ion',
  'MIC': 'Mic Mi Micah Micha',
  'NAM': 'Nah Nahum Na',
  'HAB': 'Hab Habakkuk Habakuk',
  'ZEP': 'Zeph Zef Zephaniah Zefanja So Soph',
  'HAG': 'Hag Haggai Agg',
  'ZEC': 'Zech Sach Zechariah Sacharja Za',
  'MAL': 'Mal Malachi Maleachi',
  'TOB': 'Tob Tobit Tb',
  'JDT': 'Jdt Judith Judit',
  'WIS': 'Wis Weish Wisdom Weisheit Sap',
  'SIR': 'Sir Sirach JesusSirach Ecclesiasticus',
  'BAR': 'Bar Baruch',
  'LJE': 'EpJer',
  'SUS': 'Sus Susanna',
  'BEL': 'Bel',
  '1MA': '1Macc 1Makk 1Makkabäer 1Maccabees 1Mcc',
  '2MA': '2Macc 2Makk 2Makkabäer 2Maccabees 2Mcc',
  '3MA': '3Macc 3Makk 3Makkabäer 3Maccabees',
  '4MA': '4Macc 4Makk 4Makkabäer 4Maccabees',
  '1ES': '1Esd 1Esdras',
  'ODA': 'Odes Oden',
  'PSS': 'PssSol',
  'MAT': 'Matt Mt Matthew Matthäus',
  'MRK': 'Mark Mk Mr Markus Mc',
  'LUK': 'Luke Lk Lukas Lc',
  'JHN': 'John Joh Jn Johannes Jo Io',
  'ACT': 'Acts Apg Apostelgeschichte',
  'ROM': 'Rom Röm Romans Römer Rm',
  '1CO': '1Cor 1Kor 1Corinthians 1Korinther',
  '2CO': '2Cor 2Kor 2Corinthians 2Korinther',
  'GAL': 'Gal Galatians Galater',
  'EPH': 'Eph Ephesians Epheser',
  'PHP': 'Phil Philippians Philipper',
  'COL': 'Col Kol Colossians Kolosser',
  '1TH': '1Thess 1Thessalonians 1Thessalonicher',
  '2TH': '2Thess 2Thessalonians 2Thessalonicher',
  '1TI': '1Tim 1Timothy 1Timotheus 1Tm',
  '2TI': '2Tim 2Timothy 2Timotheus 2Tm',
  'TIT': 'Titus Tit Tt',
  'PHM': 'Phlm Philemon',
  'HEB': 'Heb Hebr Hebrews Hebräer Hbr',
  'JAS': 'Jas Jak James Jakobus Jac Iac',
  '1PE': '1Pet 1Petr 1Peter 1Petrus 1Pt',
  '2PE': '2Pet 2Petr 2Peter 2Petrus 2Pt',
  '1JN': '1John 1Joh 1Johannes 1Jo 1Io',
  '2JN': '2John 2Joh 2Johannes 2Jo 2Io',
  '3JN': '3John 3Joh 3Johannes 3Jo 3Io',
  'JUD': 'Jude Jud Judas Iud',
  'REV': 'Rev Offb Apk Revelation Offenbarung Apc Apoc',
};

final _codes = {
  for (final e in _books.entries) ...{
    e.key.toLowerCase(): e.key,
    for (final name in e.value.split(' ')) name.toLowerCase(): e.key,
  },
};

/// The USFM code of a biblical book under any known name, or null.
String? bookCode(String name) => _codes[name.replaceAll(RegExp(r'[\s.]'), '').toLowerCase()];

final _biblical = RegExp(
  r'^\s*((?:[1-5]\s*\.?\s*)?\p{L}[\p{L}\d]*|[1-4][A-Z]{2})\.?\s*(?:(\d+)(?:\s*[,.:]\s*(\d+\p{Ll}?))?)?\s*$',
  unicode: true,
);

final _secondEsdras = RegExp(r'^2\s*\.?\s*Esd(ras|r)?$', caseSensitive: false);

/// Turns what a reader writes into the form packs use: `Mk 1,1`, `Mark 1:1`
/// and `MRK.1.1` all give `MRK.1.1`. In other systems spaces, commas and
/// colons separate levels, and `§` is dropped.
String normaliseRef(String ref, String system) {
  if (system == 'bible') {
    final m = _biblical.firstMatch(ref);
    // The Septuagint counts Ezra and Nehemiah as one book, 2 Esdras.
    if (m?[1] case final name? when _secondEsdras.hasMatch(name)) {
      final chapter = int.tryParse(m![2] ?? '') ?? 1;
      return [
        chapter > 10 ? 'NEH' : 'EZR',
        if (m[2] != null) chapter > 10 ? chapter - 10 : chapter,
        ?m[3],
      ].join('.');
    }
    final book = m == null ? null : bookCode(m[1]!);
    if (book != null) return [book, ?m![2], ?m[3]].join('.');
  }
  return ref.replaceAll('§', '').trim().replaceAll(RegExp(r'[\s,:.]+'), '.');
}

const _beyondHebrewBible = {
  'TOB', 'JDT', 'WIS', 'SIR', 'BAR', 'LJE', 'SUS', 'BEL', '1MA', '2MA', '3MA', '4MA', //
  '1ES', 'ODA', 'PSS',
};

/// Books in the order of the common number codes: Genesis 1, Matthew 40.
final _numbered = [
  for (final code in _books.keys)
    if (!_beyondHebrewBible.contains(code)) code,
];

/// `43001018` for `JHN.1.18`. Null outside the 66 numbered books.
int? verseCode(String ref) {
  final parts = ref.split('.');
  final book = _numbered.indexOf(parts.first) + 1;
  if (book == 0 || parts.length != 3) return null;
  final chapter = int.tryParse(parts[1]), verse = int.tryParse(parts[2]);
  return chapter == null || verse == null ? null : book * 1000000 + chapter * 1000 + verse;
}

/// `JHN.1.18` for `43001018`, or null.
String? verseRef(int code) {
  final book = code ~/ 1000000;
  if (book < 1 || book > _numbered.length) return null;
  return '${_numbered[book - 1]}.${code ~/ 1000 % 1000}.${code % 1000}';
}

const _names = {
  'GEN': 'Genesis',
  'EXO': 'Exodus',
  'LEV': 'Leviticus',
  'NUM': 'Numbers',
  'DEU': 'Deuteronomy',
  'JOS': 'Joshua',
  'JDG': 'Judges',
  'RUT': 'Ruth',
  '1SA': '1 Samuel',
  '2SA': '2 Samuel',
  '1KI': '1 Kings',
  '2KI': '2 Kings',
  '1CH': '1 Chronicles',
  '2CH': '2 Chronicles',
  'EZR': 'Ezra',
  'NEH': 'Nehemiah',
  'EST': 'Esther',
  'JOB': 'Job',
  'PSA': 'Psalms',
  'PRO': 'Proverbs',
  'ECC': 'Ecclesiastes',
  'SNG': 'Song of Songs',
  'ISA': 'Isaiah',
  'JER': 'Jeremiah',
  'LAM': 'Lamentations',
  'EZK': 'Ezekiel',
  'DAN': 'Daniel',
  'HOS': 'Hosea',
  'JOL': 'Joel',
  'AMO': 'Amos',
  'OBA': 'Obadiah',
  'JON': 'Jonah',
  'MIC': 'Micah',
  'NAM': 'Nahum',
  'HAB': 'Habakkuk',
  'ZEP': 'Zephaniah',
  'HAG': 'Haggai',
  'ZEC': 'Zechariah',
  'MAL': 'Malachi',
  'TOB': 'Tobit',
  'JDT': 'Judith',
  'WIS': 'Wisdom',
  'SIR': 'Sirach',
  'BAR': 'Baruch',
  'LJE': 'Letter of Jeremiah',
  'SUS': 'Susanna',
  'BEL': 'Bel and the Dragon',
  '1MA': '1 Maccabees',
  '2MA': '2 Maccabees',
  '3MA': '3 Maccabees',
  '4MA': '4 Maccabees',
  '1ES': '1 Esdras',
  'ODA': 'Odes Oden',
  'PSS': 'Psalms of Solomon',
  'SusTh': 'Susanna (Theodotion)',
  'DanTh': 'Daniel (Theodotion)',
  'BelTh': 'Bel (Theodotion)',
  'MAT': 'Matthew',
  'MRK': 'Mark',
  'LUK': 'Luke',
  'JHN': 'John',
  'ACT': 'Acts',
  'ROM': 'Romans',
  '1CO': '1 Corinthians',
  '2CO': '2 Corinthians',
  'GAL': 'Galatians',
  'EPH': 'Ephesians',
  'PHP': 'Philippians',
  'COL': 'Colossians',
  '1TH': '1 Thessalonians',
  '2TH': '2 Thessalonians',
  '1TI': '1 Timothy',
  '2TI': '2 Timothy',
  'TIT': 'Titus',
  'PHM': 'Philemon',
  'HEB': 'Hebrews',
  'JAS': 'James',
  '1PE': '1 Peter',
  '2PE': '2 Peter',
  '1JN': '1 John',
  '2JN': '2 John',
  '3JN': '3 John',
  'JUD': 'Jude',
  'REV': 'Revelation',
};

const _germanNames = {
  'GEN': 'Genesis',
  'EXO': 'Exodus',
  'LEV': 'Levitikus',
  'NUM': 'Numeri',
  'DEU': 'Deuteronomium',
  'JOS': 'Josua',
  'JDG': 'Richter',
  'RUT': 'Rut',
  '1SA': '1 Samuel',
  '2SA': '2 Samuel',
  '1KI': '1 Könige',
  '2KI': '2 Könige',
  '1CH': '1 Chronik',
  '2CH': '2 Chronik',
  'EZR': 'Esra',
  'NEH': 'Nehemia',
  'EST': 'Ester',
  'JOB': 'Ijob',
  'PSA': 'Psalmen',
  'PRO': 'Sprüche',
  'ECC': 'Kohelet',
  'SNG': 'Hoheslied',
  'ISA': 'Jesaja',
  'JER': 'Jeremia',
  'LAM': 'Klagelieder',
  'EZK': 'Ezechiel',
  'DAN': 'Daniel',
  'HOS': 'Hosea',
  'JOL': 'Joel',
  'AMO': 'Amos',
  'OBA': 'Obadja',
  'JON': 'Jona',
  'MIC': 'Micha',
  'NAM': 'Nahum',
  'HAB': 'Habakuk',
  'ZEP': 'Zefanja',
  'HAG': 'Haggai',
  'ZEC': 'Sacharja',
  'MAL': 'Maleachi',
  'TOB': 'Tobit',
  'JDT': 'Judit',
  'WIS': 'Weisheit',
  'SIR': 'Jesus Sirach',
  'BAR': 'Baruch',
  'LJE': 'Brief des Jeremia',
  'SUS': 'Susanna',
  'BEL': 'Bel und der Drache',
  '1MA': '1 Makkabäer',
  '2MA': '2 Makkabäer',
  '3MA': '3 Makkabäer',
  '4MA': '4 Makkabäer',
  '1ES': '1 Esdras',
  'ODA': 'Oden',
  'PSS': 'Psalmen Salomos',
  'SusTh': 'Susanna (Theodotion)',
  'DanTh': 'Daniel (Theodotion)',
  'BelTh': 'Bel (Theodotion)',
  'MAT': 'Matthäus',
  'MRK': 'Markus',
  'LUK': 'Lukas',
  'JHN': 'Johannes',
  'ACT': 'Apostelgeschichte',
  'ROM': 'Römer',
  '1CO': '1 Korinther',
  '2CO': '2 Korinther',
  'GAL': 'Galater',
  'EPH': 'Epheser',
  'PHP': 'Philipper',
  'COL': 'Kolosser',
  '1TH': '1 Thessalonicher',
  '2TH': '2 Thessalonicher',
  '1TI': '1 Timotheus',
  '2TI': '2 Timotheus',
  'TIT': 'Titus',
  'PHM': 'Philemon',
  'HEB': 'Hebräer',
  'JAS': 'Jakobus',
  '1PE': '1 Petrus',
  '2PE': '2 Petrus',
  '1JN': '1 Johannes',
  '2JN': '2 Johannes',
  '3JN': '3 Johannes',
  'JUD': 'Judas',
  'REV': 'Offenbarung',
};

/// The English name of a biblical book, or the German one, or [code] itself.
String bookName(String code, {String language = 'en'}) =>
    (language == 'de' ? _germanNames : _names)[code] ?? code;

/// A reference for readers: `John 1:1` for `JHN.1.1`, `John 1:1–18` for a
/// range, and in German `Johannes 1,1–18`. Other systems keep their numbers;
/// headings are named as such.
String displayRef(String ref, String system, {String language = 'en'}) {
  final german = language == 'de';
  if (system != 'bible' && system != 'commentary') {
    return ref.replaceAllMapped(
      RegExp(r'\.?\bhead\d*$'),
      (m) => '${m.start == 0 ? '' : ', '}${german ? 'Überschrift' : 'heading'}',
    );
  }
  final colon = german ? ',' : ':';
  String one(String r) {
    final parts = r.split('.');
    return [
      bookName(parts.first, language: language),
      if (parts.length > 1) parts.skip(1).join(colon),
    ].join(' ');
  }

  final ends = ref.split('-');
  if (ends.length != 2) return one(ref);
  final from = ends[0].split('.'), to = ends[1].split('.');
  var shared = 0;
  while (shared < to.length - 1 && shared < from.length && from[shared] == to[shared]) {
    shared++;
  }
  return '${one(ends[0])}–${shared == 0 ? one(ends[1]) : to.skip(shared).join(colon)}';
}
