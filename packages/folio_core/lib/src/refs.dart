import 'unicode.dart';

/// Biblical books: USFM code, then other names in English, German and French
/// usage and the abbreviations of Latin editions, including the Septuagint.
const _books = {
  'GEN': 'Gen Gn Genesis Genèse 1Mose',
  'EXO': 'Ex Exod Exodus Exode 2Mose',
  'LEV': 'Lev Lv Leviticus Lévitique 3Mose',
  'NUM': 'Num Nm Nb Numbers Numeri Nombres 4Mose',
  'DEU': 'Deut Dtn Dt Deuteronomy Deuteronomium Deutéronome 5Mose',
  'JOS': 'Josh Jos Joshua Josua Josué',
  'JDG': 'Judg Ri Judges Richter Juges Jdc Idc',
  'RUT': 'Ruth Rut Ru Rt',
  '1SA': '1Sam 1Samuel 1Kgdms 1Sm 1Rg',
  '2SA': '2Sam 2Samuel 2Kgdms 2Sm 2Rg',
  '1KI': '1Kgs 1Kön 1Kings 1Könige 1Rois 1R 3Kgdms 3Rg',
  '2KI': '2Kgs 2Kön 2Kings 2Könige 2Rois 2R 4Kgdms 4Rg',
  '1CH': '1Chr 1Chronicles 1Chronik 1Chroniques 1Par',
  '2CH': '2Chr 2Chronicles 2Chronik 2Chroniques 2Par',
  'EZR': 'Ezra Esr Esra Esdras',
  'NEH': 'Neh Nehemiah Nehemia Néhémie',
  'EST': 'Esth Est Esther Ester',
  'JOB': 'Job Ijob Hiob Hi Jb Iob',
  'PSA': 'Ps Pss Psalm Psalms Psalmen Psaumes',
  'PRO': 'Prov Spr Proverbs Sprüche Proverbes Prv',
  'ECC': 'Eccl Koh Qoh Ecclesiastes Kohelet Ecclésiaste Prediger Ecl',
  'SNG':
      'Song Hld Cant Cantique Hoheslied Ct SongofSongs SongofSolomon '
      'Cantiquedescantiques Canticumcanticorum',
  'ISA': 'Isa Jes Isaiah Jesaja Ésaïe Isaïe Is Es',
  'JER': 'Jer Jeremiah Jeremia Jérémie Jr Ier',
  'LAM': 'Lam Klgl Lamentations Klagelieder',
  'EZK': 'Ezek Ez Ezekiel Ezechiel Ézéchiel Hesekiel',
  'DAN': 'Dan Dn Daniel',
  'HOS': 'Hos Hosea Osée Os',
  'JOL': 'Joel Joël Jl Ioel',
  'AMO': 'Amos Am',
  'OBA': 'Obad Obd Obadiah Obadja Abdias Abd',
  'JON': 'Jonah Jona Jonas Ion',
  'MIC': 'Mic Mi Micah Micha Michée',
  'NAM': 'Nah Nahum Na',
  'HAB': 'Hab Habakkuk Habakuk Habacuc',
  'ZEP': 'Zeph Zef Zephaniah Zefanja Sophonie So Soph',
  'HAG': 'Hag Haggai Aggée Agg',
  'ZEC': 'Zech Sach Zechariah Sacharja Zacharie Za',
  'MAL': 'Mal Malachi Maleachi Malachie',
  'TOB': 'Tob Tobit Tobie Tb',
  'JDT': 'Jdt Judith Judit',
  'WIS': 'Wis Weish Wisdom Weisheit Sagesse Sg Sap',
  'SIR': 'Sir Sirach Siracide Si JesusSirach Ecclesiasticus',
  'BAR': 'Bar Baruch',
  'LJE': 'EpJer',
  'SUS': 'Sus Susanna Suzanne',
  'BEL': 'Bel',
  '1MA': '1Macc 1Makk 1Makkabäer 1Maccabees 1Maccabées 1Mcc',
  '2MA': '2Macc 2Makk 2Makkabäer 2Maccabees 2Maccabées 2Mcc',
  '3MA': '3Macc 3Makk 3Makkabäer 3Maccabees 3Maccabées',
  '4MA': '4Macc 4Makk 4Makkabäer 4Maccabees 4Maccabées',
  '1ES': '1Esd 1Esdras',
  'ODA': 'Odes Oden',
  'PSS': 'PssSol',
  'MAT': 'Matt Mt Matthew Matthäus Matthieu',
  'MRK': 'Mark Mk Mr Markus Marc Mc',
  'LUK': 'Luke Lk Lukas Luc Lc',
  'JHN': 'John Joh Jn Johannes Jean Jo Io',
  'ACT': 'Acts Actes Ac Apg Apostelgeschichte',
  'ROM': 'Rom Röm Romans Römer Romains Rm',
  '1CO': '1Cor 1Kor 1Corinthians 1Korinther 1Corinthiens',
  '2CO': '2Cor 2Kor 2Corinthians 2Korinther 2Corinthiens',
  'GAL': 'Gal Ga Galatians Galater Galates',
  'EPH': 'Eph Ep Ephesians Epheser Éphésiens',
  'PHP': 'Phil Ph Philippians Philipper Philippiens',
  'COL': 'Col Kol Colossians Kolosser Colossiens',
  '1TH': '1Thess 1Thessalonians 1Thessalonicher 1Thessaloniciens',
  '2TH': '2Thess 2Thessalonians 2Thessalonicher 2Thessaloniciens',
  '1TI': '1Tim 1Timothy 1Timotheus 1Timothée 1Tm',
  '2TI': '2Tim 2Timothy 2Timotheus 2Timothée 2Tm',
  'TIT': 'Titus Tite Tit Tt',
  'PHM': 'Phlm Philemon Philémon',
  'HEB': 'Heb Hebr Hebrews Hebräer Hébreux Hbr',
  'JAS': 'Jas Jak James Jakobus Jacques Jac Iac',
  '1PE': '1Pet 1Petr 1Peter 1Petrus 1Pierre 1Pt',
  '2PE': '2Pet 2Petr 2Peter 2Petrus 2Pierre 2Pt',
  '1JN': '1John 1Joh 1Johannes 1Jean 1Jn 1Jo 1Io',
  '2JN': '2John 2Joh 2Johannes 2Jean 2Jn 2Jo 2Io',
  '3JN': '3John 3Joh 3Johannes 3Jean 3Jn 3Jo 3Io',
  'JUD': 'Jude Jud Judas Iud',
  'REV': 'Rev Offb Apk Ap Revelation Offenbarung Apocalypse Apc Apoc',
};

final _codes = {
  for (final e in _books.entries) ...{
    e.key.toLowerCase(): e.key,
    for (final name in e.value.split(' ')) name.toLowerCase(): e.key,
  },
};

/// The names without accents, as many write them: `Esaie`, `Ezechiel`, `Romer`.
final _plainCodes = () {
  final out = <String, String>{};
  _codes.forEach((name, code) => out.putIfAbsent(_withoutMarks(name), () => code));
  return out;
}();

/// The names that [bookName] gives. Whatever is shown can be typed, too.
final _shownCodes = {
  for (final names in [_names, _germanNames, _frenchNames])
    for (final e in names.entries) _withoutMarks(_nameKey(e.value)): e.key,
};

final _nameKeyStrip = RegExp(r'[\s.]');

String _nameKey(String name) => compose(name.replaceAll(_nameKeyStrip, '').toLowerCase());

String _withoutMarks(String s) => String.fromCharCodes(decompose(s).where((r) => !isMark(r)));

/// The USFM code of a biblical book under any known name, or null.
String? bookCode(String name) {
  final key = _nameKey(name), plain = _withoutMarks(key);
  return _codes[key] ?? _plainCodes[plain] ?? _shownCodes[plain];
}

final _biblical = RegExp(
  r'^\s*((?:[1-5]\s*\.?\s*)?\p{L}[\p{L}\p{M}\d]*(?:\s+\p{L}[\p{L}\p{M}]*){0,3}(?:\s*\(\p{L}[\p{L}\p{M}]*\))?|[1-4][A-Z]{2})\.?\s*(?:(\d+)(?:\s*[,.:]\s*(\d+\p{Ll}?))?)?\s*$',
  unicode: true,
);

final _secondEsdras = RegExp(r'^2\s*\.?\s*Esd(ras|r)?$', caseSensitive: false);

final _refSep = RegExp(r'[\s,:.]+');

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
  return ref.replaceAll('§', '').trim().replaceAll(_refSep, '.');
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

final Map<String, int> _bookNumber = {
  for (var i = 0; i < _numbered.length; i++) _numbered[i]: i + 1,
};

/// `43001018` for `JHN.1.18`. Null outside the 66 numbered books.
int? verseCode(String ref) {
  final dot1 = ref.indexOf('.');
  if (dot1 <= 0) return null;
  final book = _bookNumber[ref.substring(0, dot1)];
  if (book == null) return null;
  final dot2 = ref.indexOf('.', dot1 + 1);
  if (dot2 < 0 || ref.indexOf('.', dot2 + 1) >= 0) return null;
  final chapter = int.tryParse(ref.substring(dot1 + 1, dot2));
  final verse = int.tryParse(ref.substring(dot2 + 1));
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
  'ODA': 'Odes',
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

const _frenchNames = {
  'GEN': 'Genèse',
  'EXO': 'Exode',
  'LEV': 'Lévitique',
  'NUM': 'Nombres',
  'DEU': 'Deutéronome',
  'JOS': 'Josué',
  'JDG': 'Juges',
  'RUT': 'Ruth',
  '1SA': '1 Samuel',
  '2SA': '2 Samuel',
  '1KI': '1 Rois',
  '2KI': '2 Rois',
  '1CH': '1 Chroniques',
  '2CH': '2 Chroniques',
  'EZR': 'Esdras',
  'NEH': 'Néhémie',
  'EST': 'Esther',
  'JOB': 'Job',
  'PSA': 'Psaumes',
  'PRO': 'Proverbes',
  'ECC': 'Ecclésiaste',
  'SNG': 'Cantique des cantiques',
  'ISA': 'Ésaïe',
  'JER': 'Jérémie',
  'LAM': 'Lamentations',
  'EZK': 'Ézéchiel',
  'DAN': 'Daniel',
  'HOS': 'Osée',
  'JOL': 'Joël',
  'AMO': 'Amos',
  'OBA': 'Abdias',
  'JON': 'Jonas',
  'MIC': 'Michée',
  'NAM': 'Nahum',
  'HAB': 'Habacuc',
  'ZEP': 'Sophonie',
  'HAG': 'Aggée',
  'ZEC': 'Zacharie',
  'MAL': 'Malachie',
  'TOB': 'Tobie',
  'JDT': 'Judith',
  'WIS': 'Sagesse',
  'SIR': 'Siracide',
  'BAR': 'Baruch',
  'LJE': 'Lettre de Jérémie',
  'SUS': 'Suzanne',
  'BEL': 'Bel et le Dragon',
  '1MA': '1 Maccabées',
  '2MA': '2 Maccabées',
  '3MA': '3 Maccabées',
  '4MA': '4 Maccabées',
  '1ES': '1 Esdras',
  'ODA': 'Odes',
  'PSS': 'Psaumes de Salomon',
  'SusTh': 'Suzanne (Théodotion)',
  'DanTh': 'Daniel (Théodotion)',
  'BelTh': 'Bel (Théodotion)',
  'MAT': 'Matthieu',
  'MRK': 'Marc',
  'LUK': 'Luc',
  'JHN': 'Jean',
  'ACT': 'Actes',
  'ROM': 'Romains',
  '1CO': '1 Corinthiens',
  '2CO': '2 Corinthiens',
  'GAL': 'Galates',
  'EPH': 'Éphésiens',
  'PHP': 'Philippiens',
  'COL': 'Colossiens',
  '1TH': '1 Thessaloniciens',
  '2TH': '2 Thessaloniciens',
  '1TI': '1 Timothée',
  '2TI': '2 Timothée',
  'TIT': 'Tite',
  'PHM': 'Philémon',
  'HEB': 'Hébreux',
  'JAS': 'Jacques',
  '1PE': '1 Pierre',
  '2PE': '2 Pierre',
  '1JN': '1 Jean',
  '2JN': '2 Jean',
  '3JN': '3 Jean',
  'JUD': 'Jude',
  'REV': 'Apocalypse',
};

/// The codes of all books, in the order of printed Bibles.
Iterable<String> get bookCodes => _books.keys;

/// The books of the New Testament. They come last in the list above.
final newTestament = _books.keys.skipWhile((code) => code != 'MAT').toSet();

/// Whether [code] is a book of the New Testament.
bool inNewTestament(String code) => newTestament.contains(code);

/// The name of a biblical book in [language] (`en`, `de`, `fr`), or [code] itself.
String bookName(String code, {String language = 'en'}) =>
    switch (language) {
      'de' => _germanNames[code],
      'fr' => _frenchNames[code],
      _ => _names[code],
    } ??
    code;

final _shownHeading = RegExp(
  r'^(.*?)\s*,?\s*(?:heading|überschrift|titre)$',
  caseSensitive: false,
  unicode: true,
);

/// The part of the text whose heading [ref] means, as [displayRef] writes it:
/// `1.2` for `1.2, heading`, and nothing for `heading` alone. Null if [ref] is
/// not a heading.
String? headingOf(String ref) => _shownHeading.firstMatch(ref.trim())?[1];

final _headTail = RegExp(r'\.?\bhead\d*$');

/// A reference for readers: `John 1:1` for `JHN.1.1`, `John 1:1–18` for a
/// range, in German `Johannes 1,1–18`, in French `Jean 1,1–18`. Other systems
/// keep their numbers; headings are named as such.
String displayRef(String ref, String system, {String language = 'en'}) {
  if (!const {'bible', 'commentary', 'crossrefs'}.contains(system)) {
    if (!ref.contains('head')) return ref;
    final heading = switch (language) {
      'de' => 'Überschrift',
      'fr' => 'titre',
      _ => 'heading',
    };
    return ref.replaceAllMapped(_headTail, (m) => '${m.start == 0 ? '' : ', '}$heading');
  }
  final colon = language == 'de' || language == 'fr' ? ',' : ':';
  if (!ref.contains('-')) {
    final dot1 = ref.indexOf('.');
    if (dot1 < 0) return bookName(ref, language: language);
    final book = bookName(ref.substring(0, dot1), language: language);
    final dot2 = ref.indexOf('.', dot1 + 1);
    if (dot2 < 0) return '$book ${ref.substring(dot1 + 1)}';
    final dot3 = ref.indexOf('.', dot2 + 1);
    if (dot3 < 0) {
      return '$book ${ref.substring(dot1 + 1, dot2)}$colon${ref.substring(dot2 + 1)}';
    }
  }
  String formatParts(List<String> parts) => parts.length == 1
      ? bookName(parts.first, language: language)
      : '${bookName(parts.first, language: language)} ${parts.skip(1).join(colon)}';

  final ends = ref.split('-');
  if (ends.length != 2) return formatParts(ref.split('.'));
  final from = ends[0].split('.'), to = ends[1].split('.');
  var shared = 0;
  while (shared < to.length - 1 && shared < from.length && from[shared] == to[shared]) {
    shared++;
  }
  return '${formatParts(from)}–${shared == 0 ? formatParts(to) : to.skip(shared).join(colon)}';
}
