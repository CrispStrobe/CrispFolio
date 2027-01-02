/// Biblical canon, tradition, book-order, and Psalm-numbering metadata (`BIB-07`).
/// Pure Dart, no `dart:io`.
library;

import 'pack.dart';
import 'refs.dart';

/// Major historical biblical canon traditions (`BIB-07`).
enum BibleCanon {
  tanakh('Hebrew Bible (Tanakh)'),
  protestant('Protestant (66 books)'),
  catholic('Catholic (73 books)'),
  orthodox('Eastern Orthodox / Septuagint'),
  syriacPeshitta('Syriac Peshitta');

  const BibleCanon(this.label);

  final String label;
}

/// Canonical division / literary section of a biblical book (`BIB-07`).
enum BibleSection {
  torah('Torah / Pentateuch'),
  neviim('Nevi’im (Prophets)'),
  ketuvim('Ketuvim (Writings)'),
  historical('Historical Books'),
  wisdom('Wisdom & Poetry'),
  prophets('Prophetic Books'),
  deuterocanon('Deuterocanonical Books'),
  orthodoxAnagignoskomena('Orthodox / Septuagint Extras'),
  gospels('Gospels'),
  acts('Acts'),
  paulineEpistles('Pauline Epistles'),
  catholicEpistles('Catholic Epistles'),
  apocalypse('Apocalypse'),
  other('Other');

  const BibleSection(this.label);

  final String label;
}

/// Psalm chapter-numbering tradition (`BIB-07`).
enum PsalmNumberingTradition {
  hebrewMasoretic('Hebrew / Masoretic'),
  septuagintVulgate('Septuagint / Vulgate'),
  unknown('Unknown');

  const PsalmNumberingTradition(this.label);

  final String label;
}

/// Five books of the Torah / Pentateuch.
const Set<String> pentateuchBooks = {'GEN', 'EXO', 'LEV', 'NUM', 'DEU'};

/// The 39 books of the Hebrew Bible / Protestant Old Testament (USFM codes).
const List<String> hebrewBibleOrder = [
  // Torah
  'GEN', 'EXO', 'LEV', 'NUM', 'DEU',
  // Nevi'im (Former & Latter Prophets)
  'JOS', 'JDG', '1SA', '2SA', '1KI', '2KI',
  'ISA', 'JER', 'EZK',
  'HOS', 'JOL', 'AMO', 'OBA', 'JON', 'MIC', 'NAM', 'HAB', 'ZEP', 'HAG', 'ZEC', 'MAL',
  // Ketuvim (Writings)
  'PSA', 'PRO', 'JOB', 'SNG', 'RUT', 'LAM', 'ECC', 'EST', 'DAN', 'EZR', 'NEH', '1CH', '2CH',
];

/// The 39 Hebrew Bible books in Christian Old Testament order.
const List<String> protestantOtOrder = [
  'GEN',
  'EXO',
  'LEV',
  'NUM',
  'DEU',
  'JOS',
  'JDG',
  'RUT',
  '1SA',
  '2SA',
  '1KI',
  '2KI',
  '1CH',
  '2CH',
  'EZR',
  'NEH',
  'EST',
  'JOB',
  'PSA',
  'PRO',
  'ECC',
  'SNG',
  'ISA',
  'JER',
  'LAM',
  'EZK',
  'DAN',
  'HOS',
  'JOL',
  'AMO',
  'OBA',
  'JON',
  'MIC',
  'NAM',
  'HAB',
  'ZEP',
  'HAG',
  'ZEC',
  'MAL',
];

/// The 27 books of the New Testament in standard canonical order.
const List<String> newTestamentOrder = [
  'MAT',
  'MRK',
  'LUK',
  'JHN',
  'ACT',
  'ROM',
  '1CO',
  '2CO',
  'GAL',
  'EPH',
  'PHP',
  'COL',
  '1TH',
  '2TH',
  '1TI',
  '2TI',
  'TIT',
  'PHM',
  'HEB',
  'JAS',
  '1PE',
  '2PE',
  '1JN',
  '2JN',
  '3JN',
  'JUD',
  'REV',
];

/// The 22 books of the classical Syriac Peshitta New Testament
/// (excluding 2 Peter, 2–3 John, Jude, and Revelation).
const List<String> peshittaNtOrder = [
  'MAT',
  'MRK',
  'LUK',
  'JHN',
  'ACT',
  'JAS',
  '1PE',
  '1JN',
  'ROM',
  '1CO',
  '2CO',
  'GAL',
  'EPH',
  'PHP',
  'COL',
  '1TH',
  '2TH',
  '1TI',
  '2TI',
  'TIT',
  'PHM',
  'HEB',
];

/// Core 7 Catholic deuterocanonical books.
const Set<String> deuterocanonicalBooks = {'TOB', 'JDT', 'WIS', 'SIR', 'BAR', '1MA', '2MA'};

/// Additional Septuagint / Eastern Orthodox / Apocrypha USFM book codes.
const Set<String> orthodoxExtraBooks = {
  '1ES',
  '2ES',
  '3MA',
  '4MA',
  'MAN',
  'PS2',
  'ODA',
  'PSS',
  'LJE',
  'SUS',
  'BEL',
  'ESG',
  'DAG',
  'S3Y',
  'DanTh',
  'SusTh',
  'BelTh',
};

const Set<String> _neviimBooks = {
  'JOS',
  'JDG',
  '1SA',
  '2SA',
  '1KI',
  '2KI',
  'ISA',
  'JER',
  'EZK',
  'HOS',
  'JOL',
  'AMO',
  'OBA',
  'JON',
  'MIC',
  'NAM',
  'HAB',
  'ZEP',
  'HAG',
  'ZEC',
  'MAL',
};

const Set<String> _ketuvimBooks = {
  'PSA',
  'PRO',
  'JOB',
  'SNG',
  'RUT',
  'LAM',
  'ECC',
  'EST',
  'DAN',
  'EZR',
  'NEH',
  '1CH',
  '2CH',
};

const Set<String> _historicalBooks = {
  'JOS',
  'JDG',
  'RUT',
  '1SA',
  '2SA',
  '1KI',
  '2KI',
  '1CH',
  '2CH',
  'EZR',
  'NEH',
  'EST',
};

const Set<String> _wisdomBooks = {'JOB', 'PSA', 'PRO', 'ECC', 'SNG'};

const Set<String> _propheticBooks = {
  'ISA',
  'JER',
  'LAM',
  'EZK',
  'DAN',
  'HOS',
  'JOL',
  'AMO',
  'OBA',
  'JON',
  'MIC',
  'NAM',
  'HAB',
  'ZEP',
  'HAG',
  'ZEC',
  'MAL',
};

const Set<String> _gospelBooks = {'MAT', 'MRK', 'LUK', 'JHN'};
const Set<String> _paulineBooks = {
  'ROM',
  '1CO',
  '2CO',
  'GAL',
  'EPH',
  'PHP',
  'COL',
  '1TH',
  '2TH',
  '1TI',
  '2TI',
  'TIT',
  'PHM',
  'HEB',
};
const Set<String> _catholicEpistleBooks = {'JAS', '1PE', '2PE', '1JN', '2JN', '3JN', 'JUD'};

final Set<String> hebrewBibleBooks = Set<String>.unmodifiable(hebrewBibleOrder);

/// Canonical ordered book list for [canon].
List<String> canonBookOrder(BibleCanon canon) => switch (canon) {
  BibleCanon.tanakh => hebrewBibleOrder,
  BibleCanon.protestant => const [...protestantOtOrder, ...newTestamentOrder],
  BibleCanon.catholic => const [
    'GEN',
    'EXO',
    'LEV',
    'NUM',
    'DEU',
    'JOS',
    'JDG',
    'RUT',
    '1SA',
    '2SA',
    '1KI',
    '2KI',
    '1CH',
    '2CH',
    'EZR',
    'NEH',
    'TOB',
    'JDT',
    'EST',
    '1MA',
    '2MA',
    'JOB',
    'PSA',
    'PRO',
    'ECC',
    'SNG',
    'WIS',
    'SIR',
    'ISA',
    'JER',
    'LAM',
    'BAR',
    'EZK',
    'DAN',
    'HOS',
    'JOL',
    'AMO',
    'OBA',
    'JON',
    'MIC',
    'NAM',
    'HAB',
    'ZEP',
    'HAG',
    'ZEC',
    'MAL',
    ...newTestamentOrder,
  ],
  BibleCanon.orthodox => const [
    'GEN',
    'EXO',
    'LEV',
    'NUM',
    'DEU',
    'JOS',
    'JDG',
    'RUT',
    '1SA',
    '2SA',
    '1KI',
    '2KI',
    '1CH',
    '2CH',
    '1ES',
    'EZR',
    'NEH',
    'TOB',
    'JDT',
    'EST',
    '1MA',
    '2MA',
    '3MA',
    '4MA',
    'PSA',
    'PS2',
    'MAN',
    'JOB',
    'PRO',
    'ECC',
    'SNG',
    'WIS',
    'SIR',
    'ODA',
    'PSS',
    'HOS',
    'AMO',
    'MIC',
    'JOL',
    'OBA',
    'JON',
    'NAM',
    'HAB',
    'ZEP',
    'HAG',
    'ZEC',
    'MAL',
    'ISA',
    'JER',
    'BAR',
    'LAM',
    'LJE',
    'EZK',
    'SUS',
    'DAN',
    'BEL',
    ...newTestamentOrder,
  ],
  BibleCanon.syriacPeshitta => const [
    ...protestantOtOrder,
    'TOB',
    'JDT',
    'WIS',
    'SIR',
    'BAR',
    'LJE',
    '1MA',
    '2MA',
    ...peshittaNtOrder,
  ],
};

/// Returns the literary/canonical section for [bookCode] in [canon].
BibleSection bibleSectionOf(String bookCode, {BibleCanon canon = BibleCanon.catholic}) {
  if (pentateuchBooks.contains(bookCode)) return BibleSection.torah;
  if (canon == BibleCanon.tanakh) {
    if (_neviimBooks.contains(bookCode)) return BibleSection.neviim;
    if (_ketuvimBooks.contains(bookCode)) return BibleSection.ketuvim;
  }
  if (_historicalBooks.contains(bookCode)) return BibleSection.historical;
  if (_wisdomBooks.contains(bookCode)) return BibleSection.wisdom;
  if (_propheticBooks.contains(bookCode)) return BibleSection.prophets;
  if (deuterocanonicalBooks.contains(bookCode)) return BibleSection.deuterocanon;
  if (orthodoxExtraBooks.contains(bookCode)) return BibleSection.orthodoxAnagignoskomena;
  if (_gospelBooks.contains(bookCode)) return BibleSection.gospels;
  if (bookCode == 'ACT') return BibleSection.acts;
  if (_paulineBooks.contains(bookCode)) return BibleSection.paulineEpistles;
  if (_catholicEpistleBooks.contains(bookCode)) return BibleSection.catholicEpistles;
  if (bookCode == 'REV') return BibleSection.apocalypse;
  return BibleSection.other;
}

/// Canon and tradition classification for a biblical edition (`BIB-07`).
class BibleCanonProfile {
  const BibleCanonProfile({
    required this.books,
    required this.primaryCanon,
    required this.hasOldTestament,
    required this.hasNewTestament,
    required this.hasDeuterocanon,
    required this.hasOrthodoxExtras,
    required this.psalmNumbering,
  });

  final Set<String> books;
  final BibleCanon? primaryCanon;
  final bool hasOldTestament;
  final bool hasNewTestament;
  final bool hasDeuterocanon;
  final bool hasOrthodoxExtras;
  final PsalmNumberingTradition psalmNumbering;

  /// Canonical books of [canon] absent from [books].
  List<String> missingFor(BibleCanon canon) => [
    for (final code in canonBookOrder(canon))
      if (!books.contains(code)) code,
  ];

  /// Books present in [books] sorted according to [canon]'s traditional order
  /// (with any extra books appended in standard USFM order).
  List<String> orderedBooks(BibleCanon canon) {
    final rank = <String, int>{};
    for (final (i, code) in canonBookOrder(canon).indexed) {
      rank[code] = i;
    }
    final fallback = <String, int>{};
    for (final (i, code) in bookCodes.indexed) {
      fallback[code] = i;
    }
    final out = books.toList();
    out.sort((a, b) {
      final ra = rank[a], rb = rank[b];
      if (ra != null && rb != null) return ra.compareTo(rb);
      if (ra != null) return -1;
      if (rb != null) return 1;
      return (fallback[a] ?? 9999).compareTo(fallback[b] ?? 9999);
    });
    return out;
  }

  Map<String, Object?> toJson() => {
    'bookCount': books.length,
    'primaryCanon': primaryCanon?.name,
    'hasOldTestament': hasOldTestament,
    'hasNewTestament': hasNewTestament,
    'hasDeuterocanon': hasDeuterocanon,
    'hasOrthodoxExtras': hasOrthodoxExtras,
    'psalmNumbering': psalmNumbering.name,
  };
}

const _lxxVulgateEditionIds = {
  'lxx',
  'lxx-swete',
  'lxx-brenton',
  'brenton',
  'vulgata',
  'vulgate',
  'douay',
  'clementine',
};

/// Classifies a set of USFM [bookCodes] into a [BibleCanonProfile].
BibleCanonProfile classifyBibleBooks(
  Iterable<String> bookCodes, {
  String editionId = '',
  Iterable<String> notes = const [],
}) {
  final books = {
    for (final raw in bookCodes)
      if (raw.trim().isNotEmpty) raw.trim(),
  };
  final hasOt = books.any(hebrewBibleBooks.contains);
  final hasNt = books.any(inNewTestament);
  final hasDeut = books.any(deuterocanonicalBooks.contains);
  final hasOrthodox = books.any(orthodoxExtraBooks.contains);
  final idLower = editionId.toLowerCase();
  final noteText = notes.join(' ').toLowerCase();

  final BibleCanon? primary;
  if (books.isEmpty) {
    primary = null;
  } else if (idLower.contains('peshitta') ||
      (hasNt &&
          !books.contains('REV') &&
          !books.contains('2PE') &&
          !books.contains('2JN') &&
          !books.contains('3JN') &&
          !books.contains('JUD') &&
          books.contains('MAT') &&
          books.contains('HEB'))) {
    primary = BibleCanon.syriacPeshitta;
  } else if (hasOrthodox || idLower.startsWith('lxx') || idLower.contains('brenton')) {
    primary = BibleCanon.orthodox;
  } else if (hasDeut || idLower.contains('vulgat') || idLower.contains('douay')) {
    primary = BibleCanon.catholic;
  } else if (hasOt && !hasNt) {
    primary = BibleCanon.tanakh;
  } else if (hasNt) {
    primary = BibleCanon.protestant;
  } else {
    primary = null;
  }

  final PsalmNumberingTradition psalmNumbering;
  if (!books.contains('PSA')) {
    psalmNumbering = PsalmNumberingTradition.unknown;
  } else if (_lxxVulgateEditionIds.contains(idLower) ||
      idLower.startsWith('lxx') ||
      idLower.contains('vulgat') ||
      idLower.contains('douay') ||
      noteText.contains('septuagint') ||
      noteText.contains('vulgate')) {
    psalmNumbering = PsalmNumberingTradition.septuagintVulgate;
  } else {
    psalmNumbering = PsalmNumberingTradition.hebrewMasoretic;
  }

  return BibleCanonProfile(
    books: Set<String>.unmodifiable(books),
    primaryCanon: primary,
    hasOldTestament: hasOt,
    hasNewTestament: hasNt,
    hasDeuterocanon: hasDeut,
    hasOrthodoxExtras: hasOrthodox,
    psalmNumbering: psalmNumbering,
  );
}

/// Derives a [BibleCanonProfile] directly from an installed biblical [Pack].
BibleCanonProfile classifyBiblePack(Pack pack) {
  final books = <String>{};
  var psa9MaxVerse = 0;
  var hasPsa151 = false;
  for (var i = 0; i < pack.passageCount; i++) {
    final ref = pack.refs[i];
    final dot = ref.indexOf('.');
    final code = dot > 0 ? ref.substring(0, dot) : ref;
    if (code.isNotEmpty) books.add(code);
    if (code == 'PS2' || ref.startsWith('PSA.151.')) hasPsa151 = true;
    if (ref.startsWith('PSA.9.')) {
      final verse = int.tryParse(ref.substring(6).split('-').first) ?? 0;
      if (verse > psa9MaxVerse) psa9MaxVerse = verse;
    }
  }
  if (hasPsa151) books.add('PS2');
  final base = classifyBibleBooks(books, editionId: pack.info.id, notes: pack.info.notes);
  // In LXX/Vulgate numbering, Hebrew Psalms 9 + 10 are merged into Psalm 9 (39 verses).
  if (books.contains('PSA') && psa9MaxVerse >= 22) {
    return BibleCanonProfile(
      books: base.books,
      primaryCanon: base.primaryCanon,
      hasOldTestament: base.hasOldTestament,
      hasNewTestament: base.hasNewTestament,
      hasDeuterocanon: base.hasDeuterocanon,
      hasOrthodoxExtras: base.hasOrthodoxExtras,
      psalmNumbering: PsalmNumberingTradition.septuagintVulgate,
    );
  }
  return base;
}
