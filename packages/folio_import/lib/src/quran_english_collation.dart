part of 'translations.dart';

// Diplomatic readings with spacing regularized. See docs/QURAN_COLLATION.md.
// Never derive one translator's initials from another or from modern Arabic.
// In particular Palmer XIV has M and Sale XLII has K.
const _palmer = 'E. H. Palmer, The Qur’ân (Oxford, 1880)';
const _sale = 'George Sale, The Koran (Project Gutenberg 7440)';
const _ali =
    'Abdullah Yusuf Ali, The Meanings of the Holy Qur’an (Islamic Computing Centre, London)';
const _aliUrl = 'https://www.biharanjuman.org/Quran/Quran-yusufali.pdf';
const _saleUrl = 'https://www.gutenberg.org/ebooks/7440';
const _palmerUrl = 'https://en.wikisource.org/wiki/Index:Sacred_Books_of_the_East_-_Volume_';

const _palmerGaps = {
  '16.85': (6, 259),
  '23.95': (9, 71),
  '24.42': (9, 79),
  '30.1': (9, 124),
  '54.16': (9, 256),
  '54.17': (9, 256),
  '54.21': (9, 256),
};

// Match the complete fragment for a stand-alone initial. If prose follows,
// require the observed beginning and keep the provider's prose verbatim.
typedef _Opening = ({String fragment, String reading, String prose});
_Opening _initials(String fragment, String reading, [String prose = '']) =>
    (fragment: fragment, reading: reading, prose: prose);

final _palmerOpenings = {
  '7.1': _initials('S', 'A. L. M. S.'),
  '10.1': _initials('R', 'A. L. R.'),
  '11.1': _initials('', 'A. L. R.', 'A book whose signs'),
  '12.1': _initials('', 'A. L. R.', 'Those are the signs'),
  '13.1': _initials('R. ', 'A. L. M. R.', 'Those are the signs'),
  '14.1': _initials('', 'A. L. M.', 'A book which we'),
  '15.1': _initials('', 'A. L. R.', 'Those are the signs'),
  '19.1': _initials('H. Z', 'K. H. Y. ʿH. Z.'),
  '20.1': _initials('H', 'T. H.'),
  '26.1': _initials('M', 'T. S. M.'),
  '27.1': _initials('', 'T. S.', 'Those are the signs'),
  '28.1': _initials('M', 'T. S. M.'),
  for (final n in [29, 31, 32]) '$n.1': _initials('M', 'A. L. M.'),
  '36.1': _initials('S', 'Y. S.'),
  '38.1': _initials('', 'S.', "By the Qur'an"),
  for (var n = 40; n <= 46; n++) '$n.1': _initials('M', 'ʿH. M.'),
  '42.2': _initials('Q', '’H. S. Q.'),
  '50.1': _initials('', 'Q.', "By the glorious Qur'an"),
  '68.1': _initials('', 'N.', 'By the pen'),
};

final _saleOpenings = {
  for (final n in [2, 29, 30, 31, 32]) '$n.1': _initials('M', 'A. L. M.'),
  '3.1': _initials('M', 'AL. M.'),
  '7.1': _initials('S', 'AL. M. S.'),
  '10.1': _initials('', 'AL. R.', 'These are the signs'),
  '11.1': _initials('', 'AL. R.', 'This book, the verses'),
  '12.1': _initials('', 'AL. R.', 'These are the signs'),
  '13.1': _initials('', 'AL. M. R.', 'These are the signs'),
  '14.1': _initials('', 'AL. R.', 'This book have We'),
  '15.1': _initials('', 'A. L. R.', 'These are the signs'),
  '19.1': _initials('S', 'C. H. Y. A. S.'),
  '20.1': _initials('H', 'T. H.'),
  '26.1': _initials('M', 'T. S. M.'),
  '27.1': _initials('', 'T. S.', 'These are the signs'),
  '28.1': _initials('M', 'T. S. M.'),
  '36.1': _initials('S', 'Y. S.'),
  '38.1': _initials('', 'S.', 'By the Koran'),
  for (var n = 40; n <= 46; n++) '$n.1': _initials('M', 'H. M.'),
  '42.2': _initials('K', 'A. S. K.'),
  '50.1': _initials('', 'K.', 'By the glorious Koran'),
  '68.1': _initials('', 'N.', 'By the pen'),
};

final _aliOpenings = {
  for (final n in [2, 3, 29, 30, 31, 32]) '$n.1': _initials('L. M', 'A. L. M.'),
  '10.1': _initials('L. R. ', 'A. L. R.', 'These are the ayats'),
  '11.1': _initials('L. R. ', 'A. L. R.', '(This is) a Book'),
  '12.1': _initials('L. R. ', 'A. L. R.', 'These are the symbols'),
  '13.1': _initials('L. M. R. ', 'A. L. M. R.', 'These are the signs'),
  '14.1': _initials('L. R. ', 'A. L. R.', 'A Book which We'),
  '15.1': _initials('L. R. ', 'A. L. R.', 'These are the Ayats'),
};

typedef _Collation = ({String? replacement, Map<String, String> note});

_Collation? _collateOpening(PackInfo info, String ref, String original, bool gap) {
  if (!info.id.startsWith('quran-en-') ||
      info.source != 'https://quran.datatins.com/translations/${info.id.substring(6)}/') {
    return null;
  }
  final chapter = int.parse(ref.split('.').first);
  final volume = chapter <= 16 ? 6 : 9;
  final (_Opening? opening, String witness, String url) = switch (info.id) {
    'quran-en-palmer' => (_palmerOpenings[ref], '$_palmer, SBE $volume', '$_palmerUrl$volume.djvu'),
    'quran-en-sale' => (_saleOpenings[ref], _sale, _saleUrl),
    'quran-en-yusuf-ali' => (_aliOpenings[ref], _ali, _aliUrl),
    _ => (null, '', ''),
  };
  final text = original.trim();
  _Collation record(String label, String citation, String link, [String? replacement]) => (
    replacement: replacement,
    note: {
      'in': ref,
      'original': original,
      'witness': citation,
      'url': link,
      'text': '$label Feed: “$text”. $citation. $link',
    },
  );
  if (gap && info.id == 'quran-en-palmer') {
    final at = _palmerGaps[ref];
    if (at == null) return null;
    final (book, page) = at;
    final leaf = page + (book == 6 ? 126 : 16);
    return record(
      'No separate wording for Q $ref in the checked edition.',
      '$witness, p. $page',
      'https://commons.wikimedia.org/wiki/File:Sacred_Books_of_the_East_-_Volume_$book.djvu?page=$leaf',
    );
  }
  if (ref == '27.1' && info.id == 'quran-en-yusuf-ali' && text.startsWith('These are verses')) {
    return record(
      'Opening initials absent in both witnesses. No insertion.',
      '$witness, Q $ref',
      url,
    );
  }
  if (opening == null) return null;
  final standalone = opening.prose.isEmpty;
  if (standalone ? text != opening.fragment : !text.startsWith(opening.fragment + opening.prose)) {
    return null;
  }
  final suffix = standalone ? '' : ' ${text.substring(opening.fragment.length)}';
  return record(
    'Restored opening “${opening.reading}”.',
    '$witness, chapter $chapter, opening',
    url,
    opening.reading + suffix,
  );
}
