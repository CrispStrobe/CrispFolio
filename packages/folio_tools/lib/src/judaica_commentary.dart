part of 'parallel_navigation.dart';

// These editions retain native reader addresses (including comment numbers).
// Project to Bible verses only in the study index, keeping bookmarks stable.
const _verseEditions = {
  'judaica-etext-a.sefaria-tc-ebf0d9aea84b-he': 'Torah', // Nachal Kedumim
  'judaica-etext-a.sefaria-tc-b60393b88be8-en': 'Torah',
  'judaica-etext-a.sefaria-tc-4e83c429fe1d-he': 'Torah', // Vilna Gaon only
  'judaica-etext-a.sefaria-tc-785a61ce74df-en': 'Torah',
  'judaica-etext-a.sefaria-tc-25f11832b1f3-en': 'Torah',
  'judaica-etext-a.sefaria-tc-a55c1213faa7-en': 'Torah', // Lekach Tov
  'judaica-etext-a.sefaria-tc-dd801e08eb14-en': 'Torah', // Chomat Anakh
  'judaica-etext-a.sefaria-tc-bfc5e1db770b-en': 'JOS',
  'judaica-etext-a.sefaria-tc-de6ca108c85a-en': '2SA',
  'judaica-etext-a.sefaria-tc-1f1f1c3fb888-en': 'ISA',
  'judaica-etext-a.sefaria-tc-d5a33643fcf1-en': 'EST',
  'judaica-etext-a.sefaria-tc-70d5f5eeb458-en': 'DAN',
  'judaica-etext-b.wiki-he-chomat-anakh': 'Chomat',
  'judaica-etext-b.wiki-he-yalkut-reuveni': 'Yalkut',
  'judaica-etext-a.sefaria-tc-8ca85931dc9e-en': 'Paaneach',
};

const _torahBooks = {
  'Genesis': 'GEN',
  'Exodus': 'EXO',
  'Leviticus': 'LEV',
  'Numbers': 'NUM',
  'Deuteronomy': 'DEU',
};

const _chomatVerses = {
  'I Samuel 21:1': '1SA.21.1',
  'I Samuel 21:2': '1SA.21.2',
  'I Samuel 21:5': '1SA.21.5',
  'I Samuel 21:9': '1SA.21.9',
  'I Samuel 21:10': '1SA.21.10',
  'I Samuel 21:11': '1SA.21.11',
  'I Samuel 21:14': '1SA.21.14',
  'Song of Songs 5:1': 'SNG.5.1',
  'Song of Songs 5:2': 'SNG.5.2',
  'Song of Songs 5:10': 'SNG.5.10',
  'Song of Songs 5:14': 'SNG.5.14',
  'Song of Songs 6:3': 'SNG.6.3',
};

String? _verseShape(PackInfo info) {
  final otzar = _otzarBibleLinks[info.id];
  if (otzar != null && info.source != otzar.$2) return null;
  final shape = _verseEditions[info.id] ?? otzar?.$1;
  if (shape == null || info.references != 'plain' || info.numbering != null) return null;
  final edition = _judaicaEditions[info.id];
  if (edition == null || info.edition != edition.$2 || info.language != edition.$3) return null;
  return shape;
}

bool hasBibleNotes(PackInfo info) => info.references == 'commentary' || _verseShape(info) != null;

final _addressNumber = RegExp(r'^[1-9][0-9]{0,2}$');

/// The original-numbering Bible verse explained by a native Judaica address.
/// The Shifrah lemma is the only content-based identification here. Other
/// sections of Paaneach Raza are numbered by parashah, not chapter and verse.
String? judaicaVerse(PackInfo info, String ref) {
  final shape = _verseShape(info);
  if (shape == null) return null;
  if (shape == 'Paaneach') return ref == 'Shemot.15' ? 'EXO.1.15' : null;
  if (shape == 'Yalkut') {
    return const {
          'Leviticus.1.1.1',
          'Leviticus.1.1.2',
          'Leviticus.1.1.3',
          'Leviticus.1.1.4',
        }.contains(ref)
        ? 'LEV.1.1'
        : null;
  }
  final parts = ref.split('.');
  if (shape == 'Chomat') {
    if (parts.length != 3 || parts.first != parts[1]) return null;
    if (parts.last != '1' &&
        !(parts.last == '2' &&
            const {'I Samuel 21:5', 'Song of Songs 5:1'}.contains(parts.first))) {
      return null;
    }
    return _chomatVerses[parts.first];
  }
  final book = shape == 'Torah' ? _torahBooks[parts.removeAt(0)] : shape;
  if (book == null || parts.length != 3 || !parts.every(_addressNumber.hasMatch)) return null;
  final address = '$book.${parts[0]}.${parts[1]}';
  if (_otzarBibleLinks[info.id]?.$3.split(' ').contains(address) ?? false) return null;
  return address;
}
