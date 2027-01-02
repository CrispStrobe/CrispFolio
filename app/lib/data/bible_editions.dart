import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart'
    show CatalogueEntry, catalogue, localQuranSource, quranEditions;

import '../words/words.dart';
import 'catalogue_cache.dart';
import 'shelf.dart';

final _bibles = {
  for (final entry in catalogue)
    if (cachedEntryInfo(entry) case final info when info.references == 'bible') info.id: entry,
};

/// Book inventories of partial editions and the additional USFM books in
/// the mirrored archives. Exact verse coverage is checked after installation.
bool _hasBook(String id, String book) {
  final nt = inNewTestament(book);
  final ot = hebrewBibleBooks.contains(book);
  if (const {
    'sblgnt',
    'nestle1904',
    'tagnt',
    'tyndale1534',
    'tr',
    'byz',
    'patriarchal',
    'tischendorf',
    'tcgnt',
    'tcent',
  }.contains(id)) {
    return nt;
  }
  if (id == 'onkelos') return pentateuchBooks.contains(book);
  if (id == 'wycliffe') {
    return pentateuchBooks.contains(book) || const {'MAT', 'MRK', 'LUK', 'JHN'}.contains(book);
  }
  if (const {'wlc', 'jps1917', 'leeser'}.contains(id)) return ot;
  final extra = deuterocanonicalBooks.contains(book);
  if (id == 'lxx-swete') {
    return ot && book != 'ECC' ||
        extra ||
        const {
          '1ES',
          '3MA',
          '4MA',
          'ODA',
          'PSS',
          'LJE',
          'SUS',
          'BEL',
          'DanTh',
          'SusTh',
          'BelTh',
        }.contains(book);
  }
  if (id == 'lxx-brenton' || id == 'brenton') {
    return ot && book != 'NEH' && book != 'EST' && book != 'DAN' ||
        extra ||
        const {'ESG', 'LJE', 'SUS', 'BEL', '1ES', 'MAN', '3MA', '4MA', 'DAG'}.contains(book);
  }
  if (ot || nt) return true;
  return switch (id) {
    'vulgata' || 'douay' => extra,
    'rv' ||
    'kjv' => extra || const {'ESG', 'S3Y', 'SUS', 'BEL', '1ES', 'MAN', '2ES'}.contains(book),
    'web' ||
    'bpm' => extra || const {'ESG', '1ES', 'MAN', 'PS2', '3MA', '2ES', '4MA', 'DAG'}.contains(book),
    _ => false,
  };
}

/// Both scripture browsers use the same choices as passage study.
List<CatalogueEntry> scriptureEditions(Shelf shelf, Pack pack, String ref) {
  if (!isQuran(pack)) return bibleDownloads(shelf, pack.info, ref);
  return availableQuranEditions(shelf, pack.info);
}

List<CatalogueEntry> availableQuranEditions(Shelf shelf, PackInfo source) {
  return _ordered([
    for (final entry in quranEditions)
      if (cachedEntryInfo(entry) case final info
          when info.id != source.id &&
              !shelf.has(info.id) &&
              (info.licence.availableInCorpus(forStore: shelf.forStore || storeBuild) ||
                  (!(shelf.forStore || storeBuild) && localQuranSource(info.id) != null)))
        entry,
  ]);
}

/// Shared by the column menus and passage study. A reader's language affects
/// ordering only. Never fetch a text just to populate the comparison list.
List<CatalogueEntry> bibleDownloads(Shelf shelf, PackInfo source, String ref) {
  if (source.references != 'bible') return const [];
  final entries = [
    for (final MapEntry(key: id, value: entry) in _bibles.entries)
      if (id != source.id && !shelf.has(id))
        if (cachedEntryInfo(entry) case final info
            when info.licence.availableInCorpus(forStore: shelf.forStore || storeBuild) &&
                correspondingRefs(ref, source, info).any((r) => _hasBook(id, r.split('.').first)))
          entry,
  ];
  return _ordered(entries);
}

List<CatalogueEntry> _ordered(List<CatalogueEntry> entries) {
  int rank(String code) => code == appLanguage ? -1 : variantLanguageRank(code);
  entries.sort((a, b) {
    final x = cachedEntryInfo(a), y = cachedEntryInfo(b);
    final byRank = rank(x.language).compareTo(rank(y.language));
    if (byRank != 0) return byRank;
    final byLanguage = x.language.compareTo(y.language);
    return byLanguage != 0 ? byLanguage : x.shownTitle.compareTo(y.shownTitle);
  });
  return entries;
}
