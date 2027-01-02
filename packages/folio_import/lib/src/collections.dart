import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'alto.dart';
import 'anthology.dart';
import 'aristotle.dart';
import 'ben_yehuda.dart';
import 'catalogue.dart';
import 'carried_speakers.dart';
import 'catena.dart';
import 'conllu.dart';
import 'diorisis.dart';
import 'epidoc.dart';
import 'fragments.dart';
import 'greek_edition.dart';
import 'gutenberg.dart';
import 'hadith.dart';
import 'hq_etext.dart';
import 'inscriptions.dart';
import 'islamicate.dart';
import 'loader.dart';
import 'lta.dart';
import 'mended.dart';
import 'mgh.dart';
import 'migne.dart';
import 'migne_greek.dart';
import 'mishneh_torah_gaps.g.dart';
import 'neoplatonic.dart';
import 'mtp.dart';
import 'ocr.dart';
import 'ocr_quality.dart';
import 'persian.dart';
import 'plato.dart';
import 'quotations.dart';
import 'reichenau_ground_truth.dart';
import 'report.dart';
import 'scta.dart';
import 'paged_tei.dart';
import 'sefaria.dart';
import 'talmud_lines.dart' show Beside;
import 'tei.dart';
import 'tokenise.dart' show addPassage;
import 'translators.dart';
import 'treebanks.dart';
import 'turns.dart';
import 'vetera_commentaries.dart';
import 'vetera_novis.dart';
import 'web_texts.dart';
import 'wikisource.dart';
import 'works/arabic_vocalized.g.dart' as vocalized;
import 'works/hadith.g.dart' as hadith;
import 'works/works.dart' as index;

/// A text of a collection, as a line of the index describes it.
/// `tool/generate_works.py` makes the index.
class Work {
  Work(this.row, {this.collection}) : _cells = row.split('\t');

  final String row;
  final List<String> _cells;

  /// The collection the row came from, when known. Used for collection-wide
  /// OCR-quality rules that are recorded on the collection record itself.
  final String? collection;

  String? _cell(int i) => switch (_cells.elementAtOrNull(i)) {
    null || '' => null,
    final text => text,
  };

  /// The id of the pack that comes of it, unique among all texts.
  String get id => _cells[0];
  String get language => _cells[1];

  /// Rough size of the download.
  int get kilobytes => int.parse(_cells[2]);
  String? get author => _cell(3);
  String get title => _cells[4];
  String? get edition => _cell(5);

  /// Where its files are, in a form that its collection knows.
  String get place => _cell(6) ?? '';

  /// Where these differ from the collection as a whole.
  String? get licence => _cell(7);
  String? get credit => _cell(8);

  /// How it is referred to, see [PackInfo.references].
  String get references => _cell(9) ?? 'plain';

  /// The book of the Bible that it is, such as `MAT`, if its files only have
  /// chapters and verses.
  String? get book => _cell(10);

  /// How its verses are counted, see [PackInfo.numbering].
  String? get numbering => _cell(11);

  /// A shelf or group in the collection, if the collection has them.
  String? get group => _cell(12);

  /// A short description of the work, if the collection has one.
  String? get description => _cell(13);
  String? get sourceUrl => _cell(14);
  String? get datasetParser => _cell(15);

  /// Whether this edition's machine transcription is of poor, unproofread
  /// quality. Uses the explicit release flag when present, then provenance,
  /// quality label and scan path.
  bool get poorOcr =>
      _cell(16) == 'poor-ocr' ||
      isPoorOcrWork(
        collection: collection,
        id: id,
        place: place,
        description: description,
        edition: edition,
        credit: credit,
      );

  // The searchable metadata is normalized once, not once per keystroke.
  late final String searchText = _workSearchText(this);
}

/// A corpus of many texts, each to be downloaded alone.
class Collection {
  const Collection({
    required this.id,
    required this.title,
    required this.about,
    required this.licence,
    required this.credit,
    required this.source,
    required this._build,
    this.notes = const [],
    this.licenceSummary,
    this.closedToBrowsers = false,
    this.alsoMade = false,
    this.madeAt = CatalogueEntry.ourPacks,
    this.packs,
  });

  final String id;
  final String title;

  /// What it holds, for someone who does not know it.
  final String about;

  /// The licence of its texts, unless a text has its own.
  final String licence;

  /// Display text for a collection with more than one rights classification.
  final String? licenceSummary;
  final String credit;
  final String source;
  final List<String> notes;
  final bool closedToBrowsers;

  /// Whether there are packs of its texts made beforehand, see [CatalogueEntry.alsoMade].
  final bool alsoMade;

  /// The folder of these packs, see [CatalogueEntry.madeAt].
  final String madeAt;

  /// Of the works that are only to be had as finished packs, whose place is
  /// `pack:` and the name of the scan in the Internet Archive that they come from:
  /// the folder of the packs, and what is to be known of them.
  final ({String at, List<String> notes})? packs;

  /// Whether a web page can download its texts, from their server or as packs.
  bool get inBrowsers => !closedToBrowsers || alsoMade;
  final Future<ImportResult> Function(PackInfo info, Work work, Loader fetch) _build;

  CatalogueEntry entry(Work work) => work.place.startsWith('pack:')
      ? CatalogueEntry.made(
          work.kilobytes / 1000,
          () => _info(
            work,
            source: work.sourceUrl ?? 'https://archive.org/details/${work.place.substring(5)}',
            notes: [
              for (final note in packs!.notes)
                if (note != _oneScriptNote)
                  note
                else if (work.credit?.contains('CLLG') ?? false)
                  _greekReadNote
                else if (work.place.startsWith(
                  'pack:migne-patrologiae-cursus-completus-series-graeca',
                ))
                  _allScriptsNote
                else if (work.place.endsWith('goog') || work.place.endsWith('uoft'))
                  _bothScriptsNote
                else
                  note,
              if (work.poorOcr &&
                  !packs!.notes.any(isPoorOcrNote) &&
                  !isPoorOcrText(packs!.notes.join(' ')))
                poorOcrNote,
            ],
          ),
          madeAt: packs!.at,
          ticket: '$id\t${work.row}',
        )
      : _entry(work);

  PackInfo _info(Work work, {required String source, required List<String> notes}) => PackInfo(
    id: work.id,
    title: work.title,
    author: work.author,
    edition: work.edition,
    translator: translatorOf(
      id: work.id,
      language: work.language,
      title: work.title,
      edition: work.edition,
      credit: work.credit,
    ),
    language: work.language,
    licence: Licence.parse(work.licence ?? licence),
    attribution: work.credit ?? credit,
    source: source,
    references: work.references,
    numbering: work.numbering,
    notes: notes,
  );

  CatalogueEntry _entry(Work work) => CatalogueEntry(
    work.kilobytes / 1000,
    () => _info(
      work,
      source: work.sourceUrl ?? source,
      notes:
          const {
            'medieval-ocr',
            'medieval-tei',
            'medieval-tei-research',
            'scholarly-etexts',
            'lta-annotated',
            'author-expansion',
            'ref-transcriptions',
            'zwingli-oll',
            'reichenau-ground-truth',
            'wroot-bonaventure',
            'scta',
            'arabic-vocalized',
            'historical-arabic-judaica',
            'dataset-etext',
            'tafsir',
            'quran-studies',
            'persian-translations',
            'vetera-commentaries-a',
            'vetera-commentaries-b',
            'judaica-etext-a',
            'judaica-etext-b',
            'vetera-library-a',
            'vetera-library-b',
            'reformed-library-a',
            'reformed-library-b',
            'early-modern-tcp',
            'creeds-and-councils',
            'christian-commentaries',
            'christian-sermons',
            'neoplatonic',
            'mtp-classics-a',
            'mtp-sanskrit-a',
            'mtp-sanskrit-b',
            'vn-independent-replacements',
            'vn-spanish-wikisource',
            'otzar-etext-a',
            'otzar-etext-b',
            'otzar-dicta',
            'speculative-philosophy-a',
            'speculative-philosophy-b',
          }.contains(id)
          ? [...notes, if (work.poorOcr) poorOcrNote, ?work.description]
          : [...notes, if (work.poorOcr) poorOcrNote, if (_isMended(work)) _mendedNote],
    ),
    (info, fetch) async {
      final result = await _build(info, work, fetch);
      if (work.book case final book?) result.pack.rename((ref) => '$book.$ref');
      return result;
    },
    closedToBrowsers: closedToBrowsers,
    alsoMade: alsoMade,
    madeAt: madeAt,
    ticket: '$id\t${work.row}',
  );
}

/// The texts of a collection.
final _loadedWorks = <String, List<Work>>{};
final _loadingWorks = <String, Future<List<Work>>>{};
Future<List<Work>?> Function(String)? _readerIndex;

/// Decode the release catalogue used by the Pages reader. A caller that only
/// needs the dataset supplements can avoid constructing all the other rows.
Map<String, List<Work>> decodeReaderIndex(
  Uint8List bytes, {
  String? commit,
  String? dataset,
  String? collection,
}) {
  final rows = const LineSplitter().convert(utf8.decode(unpacked(bytes)));
  final header = rows.firstOrNull?.split('\t');
  final sha = RegExp(r'^[a-f0-9]{40}$');
  if (header == null ||
      header.length != 3 ||
      header[0] != 'crispfolio-reader-index-v2' ||
      !sha.hasMatch(header[1]) ||
      !sha.hasMatch(header[2]) ||
      (commit != null && header[1] != commit) ||
      (dataset != null && header[2] != dataset)) {
    throw const FormatException('Different reader index revision');
  }
  final result = <String, List<Work>>{};
  for (final line in rows.skip(1)) {
    final tab = line.indexOf('\t');
    if (tab < 1) throw const FormatException('Incomplete reader index');
    final id = line.substring(0, tab);
    if (collection == null || collection == id) {
      (result[id] ??= []).add(Work(line.substring(tab + 1), collection: id));
    }
  }
  return {for (final entry in result.entries) entry.key: List<Work>.unmodifiable(entry.value)};
}

/// Dataset-only editions are present when a release index has been configured.
Future<List<Work>> datasetReaderWorks() =>
    _readerIndex == null ? Future.value(const []) : worksOf(datasetEtextCollection);

/// Supply an already validated release index before any collection lookups.
/// A null result allows generated collection modules as an offline fallback.
void setReaderIndexLoader(Future<List<Work>?> Function(String)? reader) {
  _readerIndex = reader;
  _loadedWorks.clear();
  _loadingWorks.clear();
  _worksByIdCache.clear();
}

Future<List<Work>> worksOf(Collection collection) async {
  final id = collection.id;
  if (_loadedWorks[id] case final cached?) return cached;
  final pending = _loadingWorks[id] ??= () async {
    if (await _readerIndex?.call(id) case final works?) {
      return _loadedWorks[id] = List<Work>.unmodifiable(works);
    }
    final rows = await index.rowsOf(id);
    return _loadedWorks[id] = List<Work>.unmodifiable([
      for (final row in const LineSplitter().convert(rows))
        if (row.isNotEmpty) Work(row, collection: id),
    ]);
  }();
  try {
    return await pending;
  } finally {
    if (identical(_loadingWorks[id], pending)) {
      unawaited(_loadingWorks.remove(id));
    }
  }
}

/// Only report collections belong in the Hadith browser. Other texts from
/// the same providers include sermons, letters, law and grammatical works.
bool isVocalizedHadith(String id) {
  final base = basePackId(id);
  return base.startsWith('arabic-vocalized.') &&
      (base.contains('.hadith-api.') ||
          base.startsWith('arabic-vocalized.al-saduq.sifat-al-shia.thaqalayn.') ||
          base.startsWith('arabic-vocalized.ibn-qulawayh.kamil-al-ziyarat.thaqalayn.') ||
          RegExp(
            r'^arabic-vocalized\.al-kulayni\.al-kafi(?:-vol-1-book-[1-3]|-vol-2-book-[2-4]|-vol-5-book-[23]|-vol-7-book-[12567])?\.thaqalayn\.',
          ).hasMatch(base) ||
          RegExp(
            r'^arabic-vocalized\.al-saduq\.uyun-akhbar-al-rida-vol-[12]\.thaqalayn\.',
          ).hasMatch(base) ||
          RegExp(
            r'^arabic-vocalized\.al-tusi\.tahdhib-al-ahkam(?:-vol-[2-5])?\.thaqalayn\.',
          ).hasMatch(base));
}

Iterable<CatalogueEntry> _sourceEntries(
  String id,
  String rows, {
  bool Function(String)? include,
}) sync* {
  final collection = collections.firstWhere((c) => c.id == id);
  for (final row in const LineSplitter().convert(rows)) {
    if (row.isEmpty) continue;
    final work = Work(row, collection: id);
    if (include == null || include(work.id)) yield collection.entry(work);
  }
}

/// Direct downloads use the same tickets as the collections. Callers must
/// apply the licence filter to each edition before presenting any offers.
final hadithEditions = List<CatalogueEntry>.unmodifiable([
  ..._sourceEntries('arabic-vocalized', vocalized.rows, include: isVocalizedHadith),
  ..._sourceEntries('hadith', hadith.rows),
]);

final Map<String, CatalogueEntry> _catalogueById = () {
  final out = <String, CatalogueEntry>{};
  for (final e in catalogue) {
    out.putIfAbsent(e.info().id, () => e);
  }
  // The XML importer and the prebuilt download used opposite ticket orders.
  if (out['elementary-lewis'] case final entry?) out['lewis-elementary'] = entry;
  return out;
}();

final Map<String, Collection> _collectionsById = {
  for (final c in collections) c.id: c,
  datasetEtextCollection.id: datasetEtextCollection,
};

final _worksByIdCache = <String, Future<Map<String, Work>>>{};

Future<Map<String, Work>> _worksById(Collection c) => _worksByIdCache[c.id] ??= () async {
  final out = <String, Work>{};
  for (final w in await worksOf(c)) {
    out.putIfAbsent(w.id, () => w);
  }
  return out;
}();

PackInfo _targetInfo(String id) => PackInfo(
  id: id,
  title: '',
  language: '',
  licence: Licence.known.first,
  attribution: '',
  source: '',
);

final _recensionSuffix = RegExp(r'-(?:first|second|third)-recension$');

List<CatalogueEntry>? _mishnahCommentaries;
Map<String, List<CatalogueEntry>>? _hebrewLawCommentaries;
Map<String, List<CatalogueEntry>>? _mishnehTorahCommentaries;
Map<String, List<CatalogueEntry>>? _yerushalmiCommentaries;
Map<String, List<CatalogueEntry>>? _bavliCommentaries;

Future<List<CatalogueEntry>> _loadMishnahCommentaries() async {
  if (_mishnahCommentaries case final cached?) return cached;
  final collection = _collectionsById['mishnah-commentaries']!;
  final target = _targetInfo('mishnah');
  final rows = await index.rowsOf('mishnah-commentaries');
  return _mishnahCommentaries = List<CatalogueEntry>.unmodifiable([
    for (final row in const LineSplitter().convert(rows))
      if (row.isNotEmpty)
        if (collection.entry(Work(row)) case final entry when explains(entry.info(), target)) entry,
  ]);
}

Future<Map<String, List<CatalogueEntry>>> _loadHebrewLawCommentaries() async {
  if (_hebrewLawCommentaries case final cached?) return cached;
  final collection = _collectionsById['hebrew-law']!;
  final targets = [
    for (final id in const [
      'sefaria-classics.orach-chayim',
      'sefaria-classics.yoreh-deah',
      'sefaria-classics.even-haezer',
      'sefaria-classics.choshen-mishpat',
      'hebrew-law.tur-orach-chayim',
      'hebrew-law.tur-yoreh-deah',
      'hebrew-law.tur-even-haezer',
      'hebrew-law.tur-choshen-mishpat',
    ])
      _targetInfo(id),
  ];
  final out = <String, List<CatalogueEntry>>{};
  final rows = await index.rowsOf('hebrew-law');
  for (final row in const LineSplitter().convert(rows)) {
    if (row.isEmpty) continue;
    final entry = collection.entry(Work(row));
    final info = entry.info();
    for (final target in targets) {
      if (explains(info, target)) {
        (out[target.id] ??= []).add(entry);
        break;
      }
    }
  }
  return _hebrewLawCommentaries = {
    for (final e in out.entries) e.key: List<CatalogueEntry>.unmodifiable(e.value),
  };
}

Future<Map<String, List<CatalogueEntry>>> _loadMishnehTorahCommentaries() async {
  if (_mishnehTorahCommentaries case final cached?) return cached;
  final collection = _collectionsById['mishneh-torah-commentaries']!;
  final out = <String, List<CatalogueEntry>>{};
  final rows = await index.rowsOf('mishneh-torah-commentaries');
  for (final row in const LineSplitter().convert(rows)) {
    if (row.isEmpty) continue;
    final work = Work(row);
    final baseId = basePackId(work.id);
    final dot = baseId.lastIndexOf('.');
    if (dot < 0) continue;
    final targetId = 'mishneh-torah.${baseId.substring(dot + 1)}';
    final entry = collection.entry(work);
    if (explains(entry.info(), _targetInfo(targetId))) {
      (out[targetId] ??= []).add(entry);
    }
  }
  return _mishnehTorahCommentaries = {
    for (final e in out.entries) e.key: List<CatalogueEntry>.unmodifiable(e.value),
  };
}

Future<Map<String, List<CatalogueEntry>>> _loadYerushalmiCommentaries() async {
  if (_yerushalmiCommentaries case final cached?) return cached;
  final collection = _collectionsById['yerushalmi-commentaries']!;
  final out = <String, List<CatalogueEntry>>{};
  final rows = await index.rowsOf('yerushalmi-commentaries');
  for (final row in const LineSplitter().convert(rows)) {
    if (row.isEmpty) continue;
    final work = Work(row);
    final baseId = basePackId(work.id);
    final first = baseId.indexOf('.');
    final second = first < 0 ? -1 : baseId.indexOf('.', first + 1);
    if (second < 0) continue;
    final targetId = 'sefaria.yerushalmi.${baseId.substring(second + 1)}';
    final entry = collection.entry(work);
    if (explains(entry.info(), _targetInfo(targetId))) {
      (out[targetId] ??= []).add(entry);
    }
  }
  return _yerushalmiCommentaries = {
    for (final e in out.entries) e.key: List<CatalogueEntry>.unmodifiable(e.value),
  };
}

Future<Map<String, List<CatalogueEntry>>> _loadBavliCommentaries() async {
  if (_bavliCommentaries case final cached?) return cached;
  final rowsList = await Future.wait([
    index.rowsOf('talmud-commentaries'),
    index.rowsOf('talmud-novellae'),
    index.rowsOf('talmud-acharonim'),
  ]);
  final out = <String, List<CatalogueEntry>>{};
  for (final (id, rows) in [
    ('talmud-commentaries', rowsList[0]),
    ('talmud-novellae', rowsList[1]),
    ('talmud-acharonim', rowsList[2]),
  ]) {
    final collection = _collectionsById[id]!;
    for (final row in const LineSplitter().convert(rows)) {
      if (row.isEmpty) continue;
      final work = Work(row);
      final baseId = basePackId(work.id);
      final first = baseId.indexOf('.');
      final second = first < 0 ? -1 : baseId.indexOf('.', first + 1);
      if (second < 0) continue;
      final tractate = baseId.substring(second + 1).replaceFirst(_recensionSuffix, '');
      final targetId = 'sefaria.bavli.$tractate';
      final entry = collection.entry(work);
      if (explains(entry.info(), _targetInfo(targetId))) {
        (out[targetId] ??= []).add(entry);
      }
    }
  }
  return _bavliCommentaries = {
    for (final e in out.entries) e.key: List<CatalogueEntry>.unmodifiable(e.value),
  };
}

/// Whether [text] belongs to a Judaica corpus whose commentary index is loaded
/// on demand from deferred work shards.
bool hasDeferredCommentaries(PackInfo text) {
  final base = basePackId(text.id);
  return base == 'mishnah' ||
      base.startsWith('sefaria-classics.') ||
      base.startsWith('hebrew-law.tur-') ||
      base.startsWith('mishneh-torah.') ||
      base.startsWith('sefaria.yerushalmi.') ||
      base.startsWith('sefaria.bavli.');
}

/// Loads (if needed) and returns the commentaries of the collections that
/// [explains] says are on [text]. Populates the cache used by [commentariesOn].
Future<List<CatalogueEntry>> commentariesFor(PackInfo text) async {
  final base = basePackId(text.id);
  if (base == 'mishnah') return _loadMishnahCommentaries();
  if (base.startsWith('sefaria-classics.') || base.startsWith('hebrew-law.tur-')) {
    return (await _loadHebrewLawCommentaries())[base] ?? const [];
  }
  if (base.startsWith('mishneh-torah.')) {
    return (await _loadMishnehTorahCommentaries())[base] ?? const [];
  }
  if (base.startsWith('sefaria.yerushalmi.')) {
    return (await _loadYerushalmiCommentaries())[base] ?? const [];
  }
  if (base.startsWith('sefaria.bavli.')) {
    return (await _loadBavliCommentaries())[base] ?? const [];
  }
  return const [];
}

/// The cached commentaries of the collections that [explains] says are on [text].
/// Call [commentariesFor] first to ensure the matching deferred shard is loaded.
List<CatalogueEntry> commentariesOn(PackInfo text) {
  final base = basePackId(text.id);
  if (base == 'mishnah') return _mishnahCommentaries ?? const [];
  if (base.startsWith('sefaria-classics.') || base.startsWith('hebrew-law.tur-')) {
    return _hebrewLawCommentaries?[base] ?? const [];
  }
  if (base.startsWith('mishneh-torah.')) {
    return _mishnehTorahCommentaries?[base] ?? const [];
  }
  if (base.startsWith('sefaria.yerushalmi.')) {
    return _yerushalmiCommentaries?[base] ?? const [];
  }
  if (base.startsWith('sefaria.bavli.')) {
    return _bavliCommentaries?[base] ?? const [];
  }
  return const [];
}

/// The entry that [CatalogueEntry.ticket] stands for.
CatalogueEntry entryOf(String ticket) {
  final tab = ticket.indexOf('\t');
  if (tab < 0) {
    return _catalogueById[ticket] ??
        (throw StateError('This edition is missing from the catalogue.'));
  }
  final colId = ticket.substring(0, tab);
  final collection =
      _collectionsById[colId] ?? (throw StateError('This edition is missing from the catalogue.'));
  return collection.entry(Work(ticket.substring(tab + 1), collection: colId));
}

/// The entry of the catalogue or of a collection that gives the pack [id].
Future<CatalogueEntry?> findEntry(String id) async {
  if (_catalogueById[id] case final single?) return single;
  final dot = id.indexOf('.');
  Collection? first;
  if (dot > 0) {
    first = _collectionsById[id.substring(0, dot)];
    if (first != null) {
      if ((await _worksById(first))[id] case final work?) return first.entry(work);
    }
  }
  for (final c in collections) {
    if (identical(c, first)) continue;
    if ((await _worksById(c))[id] case final work?) return c.entry(work);
  }
  return null;
}

/// Maps each installed pack in [infos] to the named [Collection] it belongs to,
/// omitting standalone catalogue or user-imported texts.
Future<Map<String, Collection>> collectionsOf(Iterable<PackInfo> infos) async {
  final bySource = <String, List<Collection>>{};
  for (final c in collections) {
    (bySource[c.source] ??= []).add(c);
  }
  final out = <String, Collection>{};
  final unresolved = <PackInfo>[];
  for (final info in infos) {
    final sameSource = bySource[info.source];
    if (sameSource != null && sameSource.length == 1) {
      out[info.id] = sameSource.single;
    } else {
      unresolved.add(info);
    }
  }
  if (unresolved.isEmpty) return out;
  final wanted = {for (final info in unresolved) info.id};
  final candidates = <Collection>[];
  final seen = <String>{};
  for (final info in unresolved) {
    final list = bySource[info.source] ?? collections;
    for (final c in list) {
      if (seen.add(c.id)) candidates.add(c);
    }
  }
  for (final c in candidates) {
    if (wanted.isEmpty) break;
    for (final w in await worksOf(c)) {
      if (wanted.remove(w.id)) out[w.id] = c;
    }
  }
  return out;
}

/// The named [Collection] that [info] belongs to, or null for standalone texts.
Future<Collection?> collectionOf(PackInfo info) async => (await collectionsOf([info]))[info.id];

/// What there is to download of a [work] that a dictionary for words of [language]
/// cites, `tlg0012.tlg001`: editions in this language first, then translations.
Future<List<CatalogueEntry>> editionsOf(String work, String language) async {
  final isNew = work.startsWith('tlg0031.');
  if (isNew || work.startsWith('tlg0527.')) {
    // Whole Bibles are of more use than single books.
    if (language == 'la') return [?await findEntry('vulgata')];
    if (isNew) return [?await findEntry('sblgnt')];
    return [?await findEntry('lxx-brenton'), ?await findEntry('lxx-swete')];
  }
  final ids = work.startsWith('phi')
      ? const ['perseus-latin']
      : const ['aristotle', 'perseus-greek', 'plato', 'first1k', 'glaux'];
  final found = <(Work, Collection)>[
    for (final c in collections)
      if (ids.contains(c.id))
        for (final w in await worksOf(c))
          if (idHoldsWork(w.id, work)) (w, c),
  ];
  final (own, others) = (
    found.where((f) => f.$1.language == language),
    found.where((f) => f.$1.language != language),
  );
  return [for (final (w, c) in own.followedBy(others)) c.entry(w)];
}

// Reviewed work-level relationships in ALCorpus 0.4.0. A shared prefix is
// insufficient: the Latin logic section of Maqasid is only a partial witness.
// Preserve the separate IDs of translations and never infer passage numbers.
const _arabicToLatin = <String, List<String>>{
  'abeng-simplmed': ['abeng-simplmed'],
  'albat-stellarum': ['albat-stellarum'],
  'albu-abbr': ['albu-abbr'],
  'albu-coni': ['albu-coni'],
  'albu-intro': ['albu-intro-her', 'albu-intro-js'],
  'albucasis-chirurgia': ['albucasis-chirurgia'],
  'alcab-intro': ['alcab-intro'],
  'alex-sens': ['alex-sens'],
  'algorismi-algebra': ['algorismi-algebra-gc', 'algorismi-algebra-rc'],
  'alhaz-conf': ['alhaz-conf'],
  'alhaz-opt': ['alhaz-opt'],
  'alpet-celorum': ['alpet-celorum'],
  'aris-anpost': ['aris-anpost'],
  'aris-anim2': ['aris-anim2'],
  'aris-anim3': ['aris-anim3'],
  'aris-meteora': ['aris-meteora'],
  'averiunior-int': ['averiunior-int'],
  'aver-colliget': ['aver-colliget'],
  'aver-epparv': ['aver-epparv'],
  'aver-mcanprio': ['aver-mcanprio'],
  'aver-mcint': ['aver-mcint'],
  'avic-an': ['avic-an'],
  'avic-caelo': ['avic-caelo'],
  'avic-canon': ['avic-canon'],
  'avic-cantica': ['avic-cantica'],
  'avic-gen': ['avic-gen'],
  'avic-log': ['avic-log'],
  'avic-met': ['avic-met'],
  'avic-qual': ['avic-qual'],
  'avic-vircord': ['avic-vircord'],
  'fara-int': ['fara-int'],
  'fara-scien': ['fara-scien-gc'],
  'gazali-maqasid': ['gazali-maqasid'],
  'ibntum-unione': ['ibntum-unione'],
  'jazzar-obl': ['jazzar-obl'],
  'juzjani-prol': ['juzjani-prol'],
  'kindi-grad': ['kindi-grad'],
  'kindi-int': ['kindi-int-dg', 'kindi-int-gc'],
  'kindi-som': ['kindi-som'],
  'mesue-aph': ['mesue-aph-a', 'mesue-aph-b'],
  'nico-plan': ['nico-plan'],
  'ps-aris-caus': ['ps-aris-caus'],
  'ps-fara-flos': ['ps-fara-flos'],
  'rhaz-alman': ['rhaz-alman-b'],
  'rhaz-aph': ['rhaz-aph'],
  'rhaz-intro': ['rhaz-intro'],
  'saffar-astrolab': ['saffar-astrolab-js', 'saffar-astrolab-pt'],
  'thab-almag': ['thab-almag'],
  'thab-ann': ['thab-ann'],
  'theod-habit': ['theod-habit'],
  'zahel-elect': ['zahel-elect'],
};

final _relatedEditions = <String, List<String>>{
  for (final entry in _arabicToLatin.entries)
    for (final id in _editionIds(entry)) id: _editionIds(entry),
};

List<String> _editionIds(MapEntry<String, List<String>> entry) => [
  'alcorpus-${entry.key}.ar',
  for (final latin in entry.value) 'alcorpus-$latin.la',
];

/// Find works by author, title, translator, edition or ID, ignoring case and accents.
/// In ALCorpus, an exact edition ID also finds its reviewed counterparts.
/// Contributor searches apply to the individual credited edition.
Iterable<Work> worksWith(Iterable<Work> works, String query) {
  final id = query.trim().toLowerCase();
  if (id.startsWith('alcorpus-') && (id.endsWith('.ar') || id.endsWith('.la'))) {
    final related = _relatedEditions[id] ?? [id];
    return works.where((w) => related.contains(w.id));
  }
  final authority = _searchAuthority(query);
  if (authority != null) {
    return works.where((w) => _sourceAuthority(w.author ?? '')?.id == authority.id);
  }
  final words = _searchWords(query);
  if (words.isEmpty) return works;
  return works.where((w) => words.every((word) => w.searchText.contains(' $word')));
}

List<String> _searchWords(String query) =>
    plainName(query).split(' ').where((word) => word.isNotEmpty).toList(growable: false);

// Cache authority lookups and repeated normalized labels by credited source
// name. User queries still use the uncached authority lookup. No fuzzy merges.
final _searchAuthors = <String, String>{};
final _searchTitles = <(String, String), String>{};
final _sourceAuthorities = <String, ScholarlyAuthorRecord?>{};
final _searchAuthorities = <String, ScholarlyAuthorRecord>{
  for (final record in canonicalScholarlyAuthors)
    for (final name in record.allNames)
      if (!isAmbiguousShortAuthorName(name)) plainName(name): record,
};
ScholarlyAuthorRecord? _searchAuthority(String name) => isAmbiguousShortAuthorName(name)
    ? null
    : _searchAuthorities[plainName(knownAuthor(name))] ?? _searchAuthorities[plainName(name)];

ScholarlyAuthorRecord? _sourceAuthority(String name) =>
    _sourceAuthorities.putIfAbsent(name, () => _searchAuthority(name));

/// Resolve only a reviewed, unambiguous exact author query. Shared with
/// standalone catalogue offers and grouped author/work browsing.
ScholarlyAuthorRecord? catalogueSearchAuthority(String query) => _searchAuthority(query);

/// Match the credited author, never title text, translator or disputed names.
bool matchesCatalogueAuthority(String name, ScholarlyAuthorRecord authority) =>
    _sourceAuthority(name)?.id == authority.id;

String _authorSearchText(String name) => _searchAuthors.putIfAbsent(name, () {
  final authority = _sourceAuthority(name);
  return plainName(
    [
      name,
      knownAuthor(name),
      ...authorAliases(name),
      if (authority != null) ...authority.allNames,
    ].join(' '),
  );
});

String _titleSearchText(String name, String title) => _searchTitles.putIfAbsent(
  (name, title),
  () => plainName(
    [title, if (_sourceAuthority(name) != null) ...allWorkSearchVariants(name, title)].join(' '),
  ),
);

String _workSearchText(Work w) {
  final name = w.author ?? '';
  final translator = translatorOf(
    id: w.id,
    language: w.language,
    title: w.title,
    edition: w.edition,
    credit: w.credit,
  );
  // All fields were previously joined with spaces before normalization.
  // Normalizing them independently allows frequent names, editions and titles
  // to reuse the existing plainName cache; joining nonempty fields preserves
  // the exact word boundaries, order and prefix matching semantics.
  final fields = [
    _authorSearchText(name),
    _titleSearchText(name, w.title),
    plainName(w.edition ?? ''),
    plainName(w.id),
    plainName(translator ?? ''),
    if (w.id.startsWith('alcorpus-')) plainName(w.credit ?? ''),
  ];
  return ' ${fields.where((s) => s.isNotEmpty).join(' ')}';
}

/// A page-local inverted prefix index. The small authority postings are
/// available immediately. Build the much larger keyword index only for the
/// first non-author query; exact author searches need no title normalization
/// or translator extraction. Preserve source order and subsequent warm speed.
class WorkSearchIndex {
  WorkSearchIndex(Iterable<Work> works) : _works = List<Work>.unmodifiable(works) {
    for (final (i, work) in _works.indexed) {
      if (_sourceAuthority(work.author ?? '') case final authority?) {
        (_authorPostings[authority.id] ??= []).add(i);
      }
    }
  }

  final List<Work> _works;
  final _postings = <String, List<int>>{};
  final _authorPostings = <String, List<int>>{};
  late final List<String> _vocabulary = _buildKeywordIndex();

  List<String> _buildKeywordIndex() {
    for (final (i, work) in _works.indexed) {
      for (final word in work.searchText.split(' ').where((s) => s.isNotEmpty).toSet()) {
        (_postings[word] ??= []).add(i);
      }
    }
    return _postings.keys.toList()..sort();
  }

  Iterable<Work> search(String query) {
    final id = query.trim().toLowerCase();
    if (id.startsWith('alcorpus-') && (id.endsWith('.ar') || id.endsWith('.la'))) {
      return worksWith(_works, query);
    }
    // An exact reviewed author name is an identity lookup, not a keyword hit
    // in the title or translator. All scripts and aliases return the same rows.
    if (_searchAuthority(query) case final authority?) {
      return (_authorPostings[authority.id] ?? const <int>[]).map((i) => _works[i]);
    }
    final words = _searchWords(query);
    if (words.isEmpty) return _works;
    Set<int>? hits;
    for (final word in words) {
      var low = 0, high = _vocabulary.length;
      while (low < high) {
        final mid = (low + high) ~/ 2;
        if (_vocabulary[mid].compareTo(word) < 0) {
          low = mid + 1;
        } else {
          high = mid;
        }
      }
      final matches = <int>{};
      for (var i = low; i < _vocabulary.length && _vocabulary[i].startsWith(word); i++) {
        matches.addAll(_postings[_vocabulary[i]]!);
      }
      hits = hits == null ? matches : hits.intersection(matches);
      if (hits.isEmpty) return const [];
    }
    final ordered = hits!.toList()..sort();
    return ordered.map((i) => _works[i]);
  }
}

/// Editions with canonical references, in repositories that keep the text
/// `tlg0059.tlg030.perseus-grc2` at `data/tlg0059/tlg030/`.
Future<ImportResult> Function(PackInfo, Work, Loader) _cts(String repository) =>
    (info, work, fetch) async {
      final file = work.id.replaceAll('1st1k', '1st1K'), parts = file.split('.');
      final path = work.place.isNotEmpty
          ? work.place
          : '$repository/data/${parts[0]}/${parts[1]}/$file.xml';
      final source = await fetch(raw(path));
      // The Catenae Graecorum Patrum in Novum Testamentum.
      if (work.id.startsWith('tlg4102.')) return importCatena(source, info);
      if (work.id.startsWith('tlg7000.')) return importAnthology(source, info);
      return importQuotations(source, info) ?? importTei(source, info, cited: true);
    };

/// The numbers in `7 20-23`, which may also be `1234a`.
Iterable<String> _numbers(String ranges) sync* {
  for (final r in ranges.split(' ')) {
    final ends = r.split('-');
    if (ends.length == 1) {
      yield r;
    } else {
      for (var n = int.parse(ends[0]); n <= int.parse(ends[1]); n++) {
        yield '$n';
      }
    }
  }
}

int _number(String s) => int.parse(RegExp(r'^\d+').stringMatch(s)!);

const _perseusGreek = 'PerseusDL/canonical-greekLit/7d430e754771db61a4ae6dc3e79965bf937623e9';

/// The edition in Perseus that tells who speaks in the work `0006-003` of GLAUx, which leaves the names
/// out, or null. Narrated dialogues such as the *Republic* have no names there either. Two of Plutarch's
/// lives and the Homeric epigrams have them only at a verse or two and are left out.
String? _spokenIn(String place) {
  final [author, work] = place.split('-');
  if (!_numbers(_spoken[author] ?? '').contains('${int.parse(work)}')) return null;
  final version = switch (place) {
    '0008-001' => 'grc4',
    '0059-001' => 'grc1',
    _ => 'grc2',
  };
  return 'tlg$author.tlg$work.perseus-$version';
}

/// Works with speakers by the number of their author in the Thesaurus Linguae Graecae.
const _spoken = {
  // Thucydides for the Melian dialogue, Theocritus, Euripides, and what Plutarch wrote as dialogues.
  '0003': '1',
  '0005': '1',
  '0006': '1-19',
  '0007': '77 91 95 113 129 130 138',
  // Athenaeus and whom he quotes, Sophocles, Aristophanes, Bion.
  '0008': '1',
  '0011': '1-8',
  '0019': '1-11',
  '0036': '2 3',
  // Plato, Lucian, Aeschylus, Bacchylides, Philostratus.
  '0059': '1 3-8 10-15 17 19-29 31-35',
  '0062': '15-26 30-32 34 35 39 40 43-47 50 55 61 63 65-71',
  '0085': '1-7',
  '0199': '2',
  '0638': '4 5',
};

const _perseus =
    'Perseus Digital Library, Tufts University, with funding from the National Endowment for the '
    'Humanities and others, CC BY-SA 4.0';
const _opened = 'Open Greek and Latin Project, University of Leipzig, CC BY-SA 4.0';
const _papyri = 'papyri/idp.data/1697e2b850fbe1d5abf9a27efc38c1ef70d31348';

/// A file of our own mirror, at a fixed commit: its folders have been rearranged since, and texts that
/// were already offered must stay where they are.
const _correctedNote =
    'Printed text read by a program (OCR). Then a program corrected many of the misread words by '
    'other Latin texts; others remain, above all in names, numbers and Greek. No person has '
    'proofread it.';

/// Finished packs of scans whose misread words `folio_tools/tool/corrected.dart` corrected.
const _correctedPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/5548ba48f4e478774f2b653d4da217c8554c94e6/packs';

const _lettersNote =
    'The letters A to D that were not recognised stand where the others leave room for them, so a part may begin a few lines too early or too late.';

const _oneScriptNote =
    'The program that read the scan knew the letters of only one language, mostly the Latin ones. The columns in the other language were illegible and are left out; its words within the legible columns are wrong.';

/// Instead of [_oneScriptNote], of a volume whose Greek `tool/read_greek.py` read from the pictures of the scan.
const _greekReadNote =
    'The Greek columns were read from the pictures of the scan by a model for printed polytonic Greek (CLLG). The Latin columns are left out here; of most volumes they are a text of their own.';

/// Instead of [_oneScriptNote], of the volumes of Origen of which the Internet Archive has a scan that it read as Greek,
/// Latin and Hebrew.
const _allScriptsNote =
    'The program that read the scan knew Greek, Latin and Hebrew letters. The columns in the other language are a text of their own. Many words in the tables of the Hexapla are out of order, and its Hebrew is unreliable.';

/// Instead of [_oneScriptNote], of the scans of the books at universities that the Internet Archive read as Greek and Latin.
const _bothScriptsNote =
    'The program that read the scan knew Greek and Latin letters. The columns in the other language are a text of their own.';

/// The same for later ones: Migne read column by column, with the letters A to D (of the Patrologia Graeca the legible
/// columns of the volumes that `clement315` does not have), and Cusanus with abbreviations written out.
const _scannedPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/d57006d73c886b170af41bedff3602e9aa481dfe/packs';

Uri _additionalSource(String place) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
  'fbc832544d963068299f954c716c6456fe219aa9/$place',
);

Uri _mirrored(String place) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
  'ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2/$place',
);

Future<ImportResult> _commentaryPair(PackInfo info, Work work, Loader fetch) async {
  // The edition label carries the review status of this particular witness.
  // Never present a provisional translation as a historical or Greek text.
  final valid = switch (info.language) {
    'en' => const {'Provisional AI working translation', 'Historical human translation'},
    'grc' => const {
      'Corrected digital Greek edition',
      'Greek edition; digitization review required',
    },
    _ => const <String>{},
  };
  if (!valid.contains(info.edition)) {
    throw const FormatException('Missing or inconsistent commentary edition label');
  }
  final source = await _verifiedWitness(work, fetch);
  info.revision = work.place.split('|')[1];
  return importVeteraCommentary(source, info);
}

Future<ImportResult> _veteraLibrary(PackInfo info, Work work, Loader fetch) async {
  final label = info.edition ?? '';
  final kind = switch (label) {
    'Historical digital edition; transcription unreviewed' ||
    'Historical digital edition; transcription unreviewed (section view)' => 'edition',
    'Provisional AI working translation' ||
    'Provisional AI working translation (partial)' ||
    // Download tickets from the first release used the shorter labels.
    'Provisional working translation' ||
    'Provisional working translation (partial)' ||
    'Historical translation with separately credited additions' ||
    'Historical translation with separately credited additions (partial)' ||
    'Historical translation; transcription unreviewed' ||
    'Historical translation; transcription unreviewed (partial)' => 'translation',
    _ => throw const FormatException('Unknown VN language witness label'),
  };
  final source = await _verifiedWitness(work, fetch);
  info.revision = work.place.split('|')[1];
  return importVeteraSections(source, info, kind: kind);
}

Future<ImportResult> _veteraNovis(PackInfo info, Work work, Loader fetch) async =>
    importVeteraNovis(
      await fetch(
        work.id.endsWith('.la')
            ? Uri.https(
                'huggingface.co',
                '/datasets/cstr/crispfolio-sources/resolve/$_historicalCorpusCommit/${work.place}',
              )
            : _mirrored(work.place),
      ),
      info,
    );

// Edition payloads are hash-verified at publication. The source dataset
// preserves the original TEI and each readable volume separately.
const _medievalCommit = 'e6c5dbef2dc885a0c6ec7813aecfd86548ace6d3';
const _medievalTeiCommit = 'e68d8c753a50a6882c79d26522cb3b8cf94a6ed3';

Future<String> _medievalSource(Work work, Loader fetch, [String revision = _medievalCommit]) =>
    fetch(
      Uri.https(
        'huggingface.co',
        '/datasets/cstr/crispfolio-sources/resolve/$revision/${work.place}',
      ),
    );

Future<ImportResult> _medievalEtext(PackInfo info, Work work, Loader fetch) async {
  if (work.id.startsWith('medieval-tei-research.textor-') ||
      work.id.startsWith('medieval-tei-research.digiliblt-')) {
    final [path, revision, digest] = work.place.split('|');
    final uri = Uri.https(
      'huggingface.co',
      '/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
    );
    final bytes = await fetch.bytes(uri);
    if (sha256.convert(bytes).toString() != digest) {
      throw FormatException('Edition differs from the verified copy of ${work.title}');
    }
    info.revision = revision;
    var document = 0;
    return importTei(
      utf8.decode(unpacked(bytes)),
      info,
      paragraphs: true,
      // Original letters are distinct TEI documents; their local numbering
      // starts at one, so prefix it with the original component order.
      prepare: (text) => text.setAttribute('n', '${++document}'),
    );
  }
  if (work.id.startsWith('medieval-tei-research.lta-')) {
    final source = await _verifiedWitness(work, fetch);
    info.revision = work.place.split('|')[1];
    return importLta(source, info);
  }
  if (work.id.startsWith('medieval-tei.leipzig-') || work.id.startsWith('medieval-tei.berlin-')) {
    return importTei(await _verifiedWitness(work, fetch), info);
  }
  // These editions are distributed separately from Salamanca's original bulk archive.
  final revision = switch (work.id) {
    'salamanca.w0012' ||
    'salamanca.w0027-v01' ||
    'salamanca.w0027-v02' => 'f71cfd75bf5f66f731f166dbcfc8e7bc6e6dd3bc',
    _ => work.id.startsWith('medieval-tei') ? _medievalTeiCommit : _medievalCommit,
  };
  var document = 0;
  return importTei(
    await _medievalSource(work, fetch, revision),
    info,
    paragraphs: true,
    // Charter corpora may omit numbering on sibling TEI texts. Use unique
    // document-order references without altering the mirrored source.
    prepare: (text) {
      document++;
      if (text.getAttribute('n') == null) text.setAttribute('n', '$document');
    },
  );
}

/// A file of our own catalog mirror at a fixed commit. The catalog was reorganized
/// by author/work/source/variant; older pinned addresses above remain valid.
const _catalogCommit = 'aabb2d4e5ef00da2888be1506d99a02be19cdc37';
Uri _catalog(String place) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$_catalogCommit/$place',
);

Future<ImportResult> _idealismEdition(PackInfo info, Work work, Loader fetch) async =>
    importPaged(await fetch(_catalog(work.place)), info);

/// A volume of the Deutsches Textarchiv, or a book of Luther's New Testament of 1522 in verses.
Future<ImportResult> _germanThought(PackInfo info, Work work, Loader fetch) async {
  final text = await _verifiedWitness(work, fetch);
  return work.book == null
      ? importPaged(text, info)
      : importTei(text, info, prepare: notesBeforeWords);
}

/// A printed volume from French, Italian or Spanish Wikisource, as tool/french_thought.py, italian_thought.py and
/// spanish_thought.py make it.
Future<ImportResult> _wikisourceVolume(PackInfo info, Work work, Loader fetch) async =>
    importPaged(await _verifiedWitness(work, fetch), info);

Future<ImportResult> _greekEdition(PackInfo info, Work work, Loader fetch) async =>
    importGreekEdition(await fetch(_catalog(work.place)), info);

Future<ImportResult> _sefariaWork(PackInfo info, Work work, Loader fetch) async =>
    importSefaria(await fetch(_catalog(work.place)), info);

// Original Sefaria exports and Dicta page-indexed JSON, each pinned by digest.
Future<ImportResult> _otzarEdition(PackInfo info, Work work, Loader fetch) async {
  final fields = work.place.split('|');
  if (!info.licence.openCorpus ||
      fields.length != 3 ||
      !RegExp(
        r'^authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9-]+/[a-z0-9-]+\.json$',
      ).hasMatch(fields[0]) ||
      !RegExp(r'^[a-f0-9]{40}$').hasMatch(fields[1]) ||
      !RegExp(r'^[a-f0-9]{64}$').hasMatch(fields[2])) {
    throw const FormatException('Unverified Judaica edition');
  }
  return importSefaria(await _verifiedWitness(work, fetch), info);
}

/// Where the Church Fathers in English are, as tool/fathers_tei.py makes them.
const _fathersCommit = '4a701d2e73bade7de82eb7f96dc2437e05d3f60a';

/// Where the older translations are, as tool/early_tei.py makes them.
const _earlyCommit = '0413d676b0af4fae0eb3368f0ed01cd016fb62a5';

/// Where the Persian works from Ganjoor and the translations of Persian poets are, as tool/ganjoor_tei.py
/// and tool/persian_tei.py make them.
const _persianCommit = '7cfe14e1a87f25040ec07ea7c34d0eb0196bd148';

/// Where the translations from Wikisource are, as tool/wikisource_tei.py makes them.
const _wikisourceCommit = 'e44c6ef81fdf5fd3e9e8394f27f9f99262d08dee';

/// Where the translations printed before 1701 are, as tool/early_english_tei.py makes them.
const _earlyEnglishCommit = '7e4deaf21308e4ab47d0ad98e5f48a643f8f9f1c';

/// Where the French translations from Wikisource are.
const _wikisourceFrenchCommit = '418596adaf98666472e4ffce1ecfe0dd752ce095';
const _wikisourceGermanCommit = 'b99645e3e9f14801fa5747924788b5a9cad5fba1';

/// Where the German translations are, as tool/german_fathers_tei.py makes them.
const _germanFathersCommit = 'c44e74ccf621bd2145ad1a9178f2115e14e41c0a';
const _germanScansCommit = 'e571fac5fbf465462367e78c22221da1a7b3fd60';

// Pointed Sefaria editions and historical witnesses share a verified snapshot.
const _historicalCorpusCommit = 'd11db1a9ffda71abe68f26daa5afb88e03022364';

Future<ImportResult> _mtpWitness(PackInfo info, Work work, Loader fetch) async {
  final source = await _verifiedWitness(work, fetch);
  info.revision = work.place.split('|')[1];
  return importMtp(source, info);
}

Future<String> _verifiedWitness(Work work, Loader fetch) {
  final [path, revision, digest] = work.place.split('|');
  return _checkedText(work, fetch, path, revision, digest);
}

Future<String> _verifiedHistoricalText(Work work, Loader fetch) {
  final [path, digest, ...] = work.place.split('|');
  return _checkedText(work, fetch, path, _historicalCorpusCommit, digest);
}

Future<String> _checkedText(
  Work work,
  Loader fetch,
  String path,
  String revision,
  String digest,
) async {
  final uri = Uri.https(
    'huggingface.co',
    '/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
  );
  final bytes = await fetch.bytes(uri);
  if (sha256.convert(bytes).toString() != digest) {
    throw FormatException('Edition differs from the verified copy of ${work.title}');
  }
  return utf8.decode(bytes);
}

Future<ImportResult> _speculativeWitness(PackInfo info, Work work, Loader fetch) async {
  final source = await _verifiedWitness(work, fetch);
  info.revision = work.place.split('|')[1];
  final result = switch (work.datasetParser) {
    'gutenberg' => importGutenberg(source, info),
    'bkv' => importBkv(source, info),
    'tei' => importTei(source, info, paragraphs: true),
    'openiti' => importOpenIti(source, info),
    _ => importOcr(source, info),
  };
  if (result.pack.tokenCount == 0) {
    throw const FormatException('The source has no readable text');
  }
  return result;
}

Future<ImportResult> _sefariaVocalized(PackInfo info, Work work, Loader fetch) async =>
    importSefaria(await _verifiedHistoricalText(work, fetch), info);

/// The place can begin with `=`, as of works in one file among those with several.
Future<ImportResult> _sefariaFile(PackInfo info, Work work, Loader fetch) async => importSefaria(
  await fetch(
    Uri.parse(
      'https://storage.googleapis.com/sefaria-export/json/${work.place.replaceFirst('=', '')}',
    ),
  ),
  info,
);

/// A file for each book of the Bible, `GEN=path`, or one for several, `=path`.
Future<ImportResult> _sefariaBible(PackInfo info, Work work, Loader fetch) async =>
    importVerseCommentary(await _sefariaParts(work, fetch), info);

/// A commentary on the Talmud, `=path`, and the tractate by which its lines are found, `Talmud=path`.
/// If it explains Rashi and others, too, also those, `Rashi=path`.
Future<ImportResult> _sefariaNovellae(PackInfo info, Work work, Loader fetch) async {
  final parts = await _sefariaParts(work, fetch);
  final {'': source!, 'Talmud': talmud} = {'Talmud': null, ...parts};
  return talmud == null
      ? importSefaria(source, info)
      : importTalmudCommentary(
          source,
          talmud,
          info,
          beside: {for (final text in Beside.values) text: ?parts[text.name]},
        );
}

/// A file for each treatise, `Repentance=path`.
Future<ImportResult> _sefariaTreatises(PackInfo info, Work work, Loader fetch) async =>
    importMishnah((await _sefariaParts(work, fetch)).map(_withoutGaps), info);

/// The [source] of a [treatise] of the Mishneh Torah, with the sections that Sefaria lacks.
MapEntry<String, String> _withoutGaps(String treatise, String source) {
  final sections = [
    for (final row in const LineSplitter().convert(mishnehTorahGaps))
      if (row.split('\t') case [
        final name,
        final chapter,
        final section,
        final text,
      ] when name == treatise)
        (chapter: int.parse(chapter), section: int.parse(section), text: text),
  ];
  return MapEntry(treatise, sections.isEmpty ? source : withSections(source, sections));
}

/// A commentary on the Mishneh Torah. *Kessef Mishneh* and *Maggid Mishneh* come from Wikisource,
/// `Vows=55875:digest:path` or `Fasts=7*1+9*2:digest:path`: the row in Wikimedia's dump, or a row for each chapter, the
/// SHA-256 of their text, and the file with the text that they explain.
Future<ImportResult> _maimonidesComments(PackInfo info, Work work, Loader fetch) async {
  final treatises = [
    for (final part in work.place.split('|'))
      if (RegExp(r'^(.+?)=([\d*+]+):([0-9a-f]+):(.+)$').firstMatch(part) case final m?)
        (
          name: m[1]!,
          rows: [
            for (final row in m[2]!.split('+'))
              if ([...row.split('*').map(int.parse)] case [final row, ...final rest])
                (row: row, chapter: rest.firstOrNull),
          ],
          digest: m[3]!,
          path: m[4]!,
        ),
  ];
  if (treatises.isEmpty) return _mishnahComments(info, work, fetch);
  final book = work.id.split('.').last;
  final addresses = wikisourceAddresses(treatises.expand((t) => t.rows.map((r) => r.row)));
  final sources = await fetch.all([
    ...addresses,
    for (final (:name, rows: _, digest: _, :path) in treatises)
      Uri.parse(
        'https://storage.googleapis.com/sefaria-export/json/$path',
      ).replace(fragment: 'mishneh-torah.$book-${name.toLowerCase().replaceAll(' ', '-')}.json'),
  ]);
  final pages = wikisourceTexts(sources.take(addresses.length));
  final problems = ImportResult(PackBuilder(info));
  final result = importMishnah(
    {
      for (final (i, (:name, :rows, :digest, path: _)) in treatises.indexed)
        name: () {
          final parts = [
            for (final r in rows) (chapter: r.chapter, text: pages[r.row]?.text ?? ''),
          ];
          final text = parts.map((part) => part.text).join('\n');
          if (sha256.convert(utf8.encode(text)).toString() != digest) {
            throw FormatException('The text differs from the verified copy of ${work.title}');
          }
          final page = [
            for (final (:chapter, :text) in parts) ...[if (chapter != null) 'פרק $chapter', text],
          ].join('\n');
          return commentsByWords(
            page,
            _withoutGaps(name, sources[addresses.length + i]).value,
            problems,
          );
        }(),
    },
    info,
    comments: 2,
  );
  problems.warnings.forEach(result.warn);
  return result;
}

/// One file, `=path`, or one for each part, `Berakhot=path`. Beside a commentary on the Shulchan
/// Arukh or the Tur, `Magen Avraham=path` is the text that has the marks of its places, and beside glosses
/// on it, `Glosses=path` or, if they are on one of its commentaries, `Glosses on Magen Avraham=path`.
Future<ImportResult> _sefariaLibrary(PackInfo info, Work work, Loader fetch) async =>
    switch (await _sefariaParts(work, fetch)) {
      {'': final source} && final files => switch (files.entries.where((f) => f.key != '')) {
        Iterable(isEmpty: true) => importSefaria(source, info),
        final texts => switch (texts.single) {
          MapEntry(key: 'Glosses', value: final text) => importGlosses(source, text, info),
          MapEntry(:final key, value: final text) when key.startsWith('Glosses on ') =>
            importGlosses(source, text, info, on: key.substring('Glosses on '.length)),
          MapEntry(:final key, value: final text) => importMarkedCommentary(
            source,
            text,
            key,
            info,
          ),
        },
      },
      final parts => importMishnah(parts, info),
    };

Future<ImportResult> _jerusalemComments(PackInfo info, Work work, Loader fetch) async =>
    importSefaria((await _sefariaParts(work, fetch))['']!, info, comments: 3);

Future<ImportResult> _mishnahComments(PackInfo info, Work work, Loader fetch) async =>
    importMishnah(await _sefariaParts(work, fetch), info, comments: 2);

/// What the files of [work] have, by the names before their places.
Future<Map<String, String>> _sefariaParts(Work work, Loader fetch) async {
  final files = {
    for (final file in work.place.split('|'))
      file.substring(0, file.indexOf('=')): file.substring(file.indexOf('=') + 1),
  };
  final sources = await fetch.all([
    for (final MapEntry(key: code, value: path) in files.entries)
      // Many have the same name.
      Uri.parse(
        'https://storage.googleapis.com/sefaria-export/json/$path',
      ).replace(fragment: '${work.id}-${code.toLowerCase().replaceAll(' ', '-')}.json'),
  ]);
  return {for (final (i, code) in files.keys.indexed) code: sources[i]};
}

Future<ImportResult> _byztxt(PackInfo info, Work work, Loader fetch) async =>
    importByzantine(await fetch(_catalog(work.place)), info);

Future<ImportResult> _benYehuda(PackInfo info, Work work, Loader fetch) async =>
    importBenYehuda(await fetch(_catalog(work.place)), info);

/// Straight from the public-domain dump of the project, checked against its digest.
Future<ImportResult> _benYehudaPointed(PackInfo info, Work work, Loader fetch) async {
  final [path, digest] = work.place.split('|');
  final bytes = await fetch.bytes(
    Uri.parse(
      'https://raw.githubusercontent.com/projectbenyehuda/public_domain_dump/'
      '5e4277fead7b565f32cc4b352abd3565023a77d8/$path',
    ),
  );
  if (sha256.convert(bytes).toString() != digest) {
    throw FormatException('The text differs from the verified copy of ${work.title}');
  }
  return importBenYehuda(utf8.decode(bytes), info);
}

/// One work or several, `p23/m10,p23/m11`, and the digest of all of them.
Future<ImportResult> _benYehudaClassics(PackInfo info, Work work, Loader fetch) async {
  final [paths, digest] = work.place.split('|');
  final texts = await fetch.all([
    for (final path in paths.split(','))
      raw(
        'projectbenyehuda/public_domain_dump/5e4277fead7b565f32cc4b352abd3565023a77d8/'
        'txt/$path.txt',
      ),
  ]);
  if (sha256.convert(utf8.encode(texts.join())).toString() != digest) {
    throw FormatException('The text differs from the verified copy of ${work.title}');
  }
  return texts.length == 1
      ? importBenYehuda(texts.single, info)
      : importBenYehudaWorks(texts, info);
}

const _hqRevision = '76acb123673ed714576ae4ca84b9eb70591af9f9';

Future<ImportResult> _hqEdition(PackInfo info, Work work, Loader fetch) {
  final fields = work.place.split('|');
  return fields.length == 3
      ? importHqEtext(info, fields.take(2).join('|'), fetch, fields[2])
      : importHqEtext(info, work.place, fetch, _hqRevision);
}

Future<ImportResult> _hadith(PackInfo info, Work work, Loader fetch) async =>
    importHadith(await fetch(_catalog(work.place)), info);

Future<ImportResult> _aristotle(PackInfo info, Work work, Loader fetch) async {
  if (!info.licence.openCorpus) throw const FormatException('Aristotle edition rights unresolved');
  if (work.place.startsWith('peters-tei|')) {
    final fields = work.place.split('|');
    if (fields.length != 4 ||
        !RegExp(r'^[0-9a-f]{40}$').hasMatch(fields[1]) ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(fields[2]) ||
        fields[3] != 'authors/aristotle/works/en/oll-peters-1893/en-tei.xml') {
      throw const FormatException('Invalid Peters edition pin');
    }
    final [_, revision, digest, path] = fields;
    final bytes = await fetch.bytes(
      Uri.parse('https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path'),
    );
    if (sha256.convert(bytes).toString() != digest) {
      throw const FormatException('Peters edition differs from the verified copy');
    }
    info.revision = revision;
    return importPetersEthics(utf8.decode(bytes), info);
  }
  final source = await fetch(_catalog(work.place));
  info.revision = _catalogCommit;
  return importAristotle(source, info);
}

Future<ImportResult> _plato(PackInfo info, Work work, Loader fetch) async =>
    importPlato(await fetch(_catalog(work.place)), info);

Future<ImportResult> _philosophy(PackInfo info, Work work, Loader fetch) async =>
    work.place.contains('/project-gutenberg/')
    ? importGutenberg(await fetch(_catalog(work.place)), info)
    : importOcr(await fetch(_catalog(work.place)), info);

Future<ImportResult> _earlyModern(PackInfo info, Work work, Loader fetch) async =>
    work.place.endsWith('.xml')
    ? importTei(await fetch(_catalog(work.place)), info, cited: true, headingsAbove: true)
    : importGutenberg(await fetch(_catalog(work.place)), info);

Future<ImportResult> _gutenbergWitness(PackInfo info, Work work, Loader fetch) async {
  final text = await _verifiedWitness(work, fetch);
  info.revision = work.place.split('|')[1];
  return importGutenberg(text, info);
}

/// Pages of Wikisource that an automatic translation into Italian has damaged, with their words and
/// sentences restored after the scan of the volume. The README there says how.
const _mendedPages =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/b9fbb38eef7e64e36f9b6f9665e7f7a92ac2deb3/mended';

/// What a reader of such a page should know.
const _mendedNote =
    'The text on Wikisource was damaged by an automatic translation. Its words and lost sentences '
    'were restored with the help of a scan of the edition, read by a program; some errors remain. '
    'Each place shows what stood there, except in headings.';

bool _isMended(Work work) =>
    work.id.startsWith('migne-') && work.place.contains(RegExp(r'[;|]m\d'));

/// The place is the division of the work, a semicolon, and the versions of its
/// pages as in [_pages], with `m` before those that are [_mendedPages].
Future<ImportResult> _migneLatin(PackInfo info, Work work, Loader fetch) async {
  final [division, versions] = work.place.split(';');
  final pages = [for (final v in versions.split('|')) v.split('=')];
  final mended = [
    for (final (i, p) in pages.indexed)
      if (p.first.startsWith('m')) (page: i, version: p.first.substring(1)),
  ];
  final texts = await fetch.all([
    for (final p in pages)
      p.first.startsWith('m')
          ? Uri.parse('$_mendedPages/${p.first.substring(1)}.txt')
          : Uri.https('la.wikisource.org', '/w/index.php', {'oldid': p.first, 'action': 'raw'}),
    for (final m in mended) Uri.parse('$_mendedPages/changes/${m.version}.tsv'),
  ]);
  final result = importMigne(
    [for (final (i, p) in pages.indexed) (part: p.elementAtOrNull(1), text: texts[i])],
    info,
    division: division,
    // The edition may be in two volumes: `Migne, Patrologia Latina 36–37`.
    volume: RegExp(r' (\d+)$').firstMatch(work.edition!)?[1],
  );
  if (mended.isNotEmpty) {
    addDamage(result, witness: 'Wikisource', [
      for (final (i, m) in mended.indexed)
        (version: m.version, text: texts[m.page], changes: texts[pages.length + i]),
    ]);
  }
  return result;
}

Future<ImportResult> _migneVolume(PackInfo info, Work work, Loader fetch) async {
  final place = work.place;
  if (place.startsWith('gh:')) {
    final parts = place.split(':');
    final path = parts.skip(2).join(':');
    return importOcr(
      await fetch(
        Uri.parse(
          'https://raw.githubusercontent.com/clement315/Patrologiae-Graecae-Patris-Migne/'
          '${parts[1]}/$path',
        ),
      ),
      info,
    );
  }
  final identifier = place.startsWith('ia:') ? place.substring(3) : place;
  return importOcr(
    await fetch(Uri.parse('https://archive.org/download/$identifier/${identifier}_djvu.txt')),
    info,
  );
}

Future<ImportResult> _papyrusVolume(PackInfo info, Work work, Loader fetch) async {
  final [corpus, volumes, files] = work.place.split('/');
  final listed = _numbers(files).toList();
  final sources = await fetch.all([
    for (final n in listed)
      raw('$_papyri/$corpus/${_number(n) ~/ 1000}/${n.replaceAll('!', '')}.xml'),
  ]);
  final numbers = [for (final s in sources) papyrusNumber(s, volumes: volumes == 'volumes')];
  // The index of Heidelberg knows what the documents are, except those with `!`.
  final described = {
    for (final (i, n) in numbers.indexed)
      if (!listed[i].endsWith('!')) ?n.described,
  }.toList();
  final descriptions = Map.fromIterables(
    described,
    await fetch.all([
      for (final d in described)
        raw('$_papyri/HGV_meta_EpiDoc/HGV${_number(d) ~/ 1000 + 1}/$d.xml'),
    ]),
  );
  return importEpidoc(
    inOrder([
      for (final (i, s) in sources.indexed)
        (
          ref: numbers[i].number,
          source: s,
          heading: papyrusHeading(s, descriptions[numbers[i].described]),
        ),
    ]),
    info,
  );
}

/// The files `a|b=2`: names, and the part of the work that a file is.
Future<List<TextPage>> _pages(String base, Work work, Loader fetch) async {
  final files = [
    for (final f in work.place.split('|'))
      if (f.split('=') case [final name, ...final part]) (name: name, part: part.firstOrNull),
  ];
  final texts = await fetch.all([for (final f in files) raw('$base/${f.name}')]);
  return [for (final (i, f) in files.indexed) (part: f.part, text: texts[i])];
}

(int, int) _range(String place) {
  final [from, length] = place.split('+');
  return (int.parse(from), int.parse(length));
}

// The eBible VPL IDs differ from USFM in eleven books. Keep the printed
// coordinates so each passage resolves in the full Van Dyck edition too.
ImportResult _vanDyckBook(String text, String path, PackInfo info) {
  const aliases = {
    'SOL': 'SNG',
    'EZE': 'EZK',
    'JOE': 'JOL',
    'NAH': 'NAM',
    'MAR': 'MRK',
    'JOH': 'JHN',
    'PHI': 'PHP',
    'JAM': 'JAS',
    '1JO': '1JN',
    '2JO': '2JN',
    '3JO': '3JN',
  };
  final book = RegExp(
    r'^authors/bible/works/van-dyck-([a-z0-9]{3})/ebible-van-dyck/ar-vpl\.txt$',
  ).firstMatch(path)?[1]?.toUpperCase();
  final usfm = aliases[book] ?? book;
  if (book == null || (!protestantOtOrder.contains(usfm) && !newTestamentOrder.contains(usfm))) {
    throw const FormatException('Unsupported dataset e-text');
  }
  final result = ImportResult(PackBuilder(info));
  final verse = RegExp(r'^([A-Z0-9]{3}) ([1-9]\d*):([1-9]\d*) (.+)$');
  final seen = <String>{};
  for (final line in const LineSplitter().convert(text)) {
    final m = verse.firstMatch(line);
    if (m == null || m[1] != book || m[4]!.trim().isEmpty) {
      throw const FormatException('Unsupported dataset e-text');
    }
    final ref = '$usfm.${m[2]}.${m[3]}';
    if (!seen.add(ref)) throw const FormatException('Unsupported dataset e-text');
    addPassage(result.pack, ref, m[4]!);
  }
  return result;
}

/// The current Pages build supplies these rows separately from the native index.
final datasetEtextCollection = Collection(
  id: 'dataset-etext',
  title: 'Additional dataset e-texts',
  about: 'Rights-cleared electronic editions from the current web build',
  licence: 'LicenseRef-Public-Domain',
  licenceSummary: 'See the licence and attribution of each edition',
  credit: 'CrispFolio source dataset and contributing editions',
  source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
  notes: const ['Generic reader. Citation structure and OCR quality vary by edition.'],
  build: (info, work, fetch) async {
    final [path, revision, digest] = work.place.split('|');
    info.revision = revision;
    final parser =
        work.datasetParser ??
        (RegExp(r'[.-]tei\.xml(?:\.gz)?$').hasMatch(path)
            ? 'tei'
            : path.endsWith('.txt')
            ? 'plain'
            : '');
    if (!const {
      'plain',
      'tei',
      'tei-cited',
      'alto',
      'sefaria',
      'gutenberg',
      'openiti',
      'vpl',
      'bkv',
    }.contains(parser)) {
      throw const FormatException('Unsupported dataset e-text');
    }
    final uri = Uri.https(
      'huggingface.co',
      '/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
    );
    final bytes = await fetch.bytes(uri);
    if (sha256.convert(bytes).toString() != digest) {
      throw FormatException('Edition differs from the verified copy of ${work.title}');
    }
    final source = utf8.decode(path.endsWith('.gz') ? unpacked(bytes) : bytes);
    if (parser == 'openiti' &&
        (!source.startsWith('######OpenITI#') || !source.contains('#META#Header#End#'))) {
      throw const FormatException('Incomplete OpenITI header');
    }
    final result = switch (parser) {
      'tei' => importTei(source, info, paragraphs: true),
      'tei-cited' => importTei(source, info, cited: true, headingsAbove: true),
      'alto' => importAlto(source, info),
      'sefaria' => importSefaria(source, info),
      'gutenberg' => importGutenberg(source, info),
      'openiti' => importOpenIti(source, info),
      'bkv' => importBkv(source, info),
      'vpl' => _vanDyckBook(source, path, info),
      _ => importOcr(source, info),
    };
    if (result.pack.tokenCount == 0) {
      throw const FormatException('The source has no readable text');
    }
    return result;
  },
);

/// The collections, whose terms have been reviewed for each of their texts.
final List<Collection> collections = [
  Collection(
    id: 'plato',
    title: 'Plato: complete works',
    about:
        'The 36 works of the Thrasyllan Plato in Burnet’s Greek, with English Loeb translations '
        'and Jowett’s alternate version for twelve works, and in German by Schleiermacher for 31, '
        'cited by Stephanus section',
    licence: 'CC-BY-SA-4.0',
    credit:
        'The Plato Reader, John H. Boyer (code MIT), https://github.com/johnhboyer-sys/plato-reader; '
        'Greek: John Burnet, Opera (OCT 1900–07), released CC0 1.0; English: public-domain Loeb '
        'translations via Perseus TEI (CC BY-SA 4.0); Jowett (3rd ed. 1892, public domain); '
        'Schleiermacher (1804–1809, the Republic from an edition of 1870; public domain)',
    source: 'https://plato.johnhboyer.com',
    notes: const [
      'Greek text: Burnet’s Oxford edition, released CC0 1.0 by The Plato Reader; rows follow the '
          'Stephanus sections (for example 17a) and carry the printed Greek speaker sigla.',
      'English translations: Fowler, Lamb, Bury and Shorey (Loeb Classical Library, public domain), '
          'with Perseus TEI encoding CC BY-SA 4.0. These rows are download-only and omitted from '
          'store builds.',
      'Jowett’s public-domain third edition (1892) is offered for twelve works; the aligned rows '
          'are CC BY-SA 4.0 and download-only. The reader’s morphology and LSJ data are not included.',
      'For word-by-word analysis, add the GLAUx edition of the same work as an aid to the Greek text.',
    ],
    build: _plato,
    packs: (
      at: 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/f3eebb63b9d06259b1a764ec6292b8cfcdf96638/packs',
      notes: const [
        'Friedrich Schleiermacher’s translation as a computer read it from the printed volumes. A '
            'program corrected many misread words, and each keeps what had been read. No person has '
            'proofread it: some words are still wrong, and some headings stand in the text.',
      ],
    ),
  ),
  Collection(
    id: 'philosophy-translations',
    title: 'Philosophy in translation',
    about:
        'Public-domain translations of Plato in German by Schleiermacher, and of Aristotle, '
        'Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume and Nietzsche',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain translations from Project Gutenberg (PG License retained verbatim) and '
        'Internet Archive OCR of Schleiermacher’s Platons Werke; provenance and clearance per work',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying translations are public domain. Their paragraph references are editorial, '
          'not aligned to the Greek or Latin.',
      'Plato in German is Friedrich Schleiermacher’s translation (1804–1828) from Internet '
          'Archive OCR: six volume-level works, not proofread, without Stephanus alignment. '
          'OCR errors and page headers remain.',
      'All translations here are public domain in the US and EU/UK; see '
          'cstr/crispfolio-sources/audit/philosophy_works.json.',
    ],
    build: _philosophy,
  ),
  Collection(
    id: 'political-philosophy',
    title: 'Political philosophy in English',
    about:
        'Public-domain political thought from Machiavelli, Hobbes, Locke, Smith, Mill, Marx and '
        'Engels, Paine and Wollstonecraft',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain texts from Project Gutenberg (PG License retained verbatim); provenance '
        'and clearance per work',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying works and translations are public domain.',
      'Introductions and editorial notes in the PG editions remain as printed; references are '
          'editorial, not aligned to modern critical editions.',
      'All texts here are public domain in the US and EU/UK; see '
          'cstr/crispfolio-sources/audit/political_philosophy_works.json.',
    ],
    build: (info, work, fetch) async =>
        importGutenberg(await fetch(_additionalSource(work.place)), info),
  ),
  Collection(
    id: 'christian-commentaries',
    title: 'Biblical commentaries and expositions',
    about: 'Historical English commentaries on books of the Bible',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Gutenberg, with the full licence retained in each source file',
    source: 'https://www.gutenberg.org',
    notes: const ['Reader references follow the headings and paragraphs of each edition.'],
    build: _gutenbergWitness,
  ),
  Collection(
    id: 'christian-sermons',
    title: 'Christian sermons and addresses',
    about: 'Historical sermons, homilies and addresses in English',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Gutenberg, with the full licence retained in each source file',
    source: 'https://www.gutenberg.org',
    notes: const ['Reader references follow the headings and paragraphs of each edition.'],
    build: _gutenbergWitness,
  ),
  Collection(
    id: 'early-modern-thought',
    title: 'Early modern philosophy and theology',
    about:
        'Montaigne, Descartes, Voltaire, La Rochefoucauld, Pascal, Calvin, Newman and Luther '
        'from Project Gutenberg, plus 4518 early modern English theology and philosophy works '
        'from EEBO-TCP',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain texts and translations from Project Gutenberg (PG License retained '
        'verbatim) and EEBO-TCP TEI transcriptions from the Text Creation Partnership '
        '(CC0 1.0); provenance and clearance per work',
    source: 'https://www.gutenberg.org and https://github.com/textcreationpartnership',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying works and translations are public domain.',
      '4518 early modern English books come from EEBO-TCP (Text Creation Partnership) '
          'TEI P5 files under CC0 1.0; no OCL copy is mirrored. TEI headers, old spelling and '
          'transcription errors remain; original page images are not mirrored.',
      'The collection mixes original-language texts (French, Latin, English) with English '
          'translations; each work states its source edition, tradition, subject and translator.',
      'All texts here are public domain or CC0 in the US and EU/UK; see '
          'cstr/crispfolio-sources/audit/early_modern_works.json.',
    ],
    build: _earlyModern,
  ),
  Collection(
    id: 'aristotle',
    title: 'Aristotle: complete works',
    about:
        'The Aristotelian corpus in Greek from The Aristotle Reader, with English translations '
        'facing it by Bekker column and German Project Gutenberg translations aligned to the same '
        'Bekker columns and lines, plus Porphyry’s Isagoge',
    licence: 'CC-BY-SA-4.0',
    credit:
        'The Aristotle Reader, John H. Boyer (code MIT), https://github.com/johnhboyer-sys/aristotle-reader; '
        'Greek line corpus CC0 1.0 with separately licensed exceptions; English translations public domain or Perseus TEI CC BY-SA 4.0; '
        'German translations from Project Gutenberg, public domain',
    source: 'https://aristotle.johnhboyer.com',
    notes: const [
      'Greek: The Aristotle Reader’s line corpus (CC0 1.0), except De Plantis (CC BY-SA 4.0); '
          'Rhetorica ad Alexandrum Greek redistribution is held pending clearance. '
          'One passage per Bekker column (for example 1094a), with milestone annotations for the '
          'printed Bekker lines (1094a1, 1094a2, …). The synthetic columns of the Athenian '
          'Constitution (chapter 1a, 1b, …) and other non-Bekker works follow the Reader’s scheme.',
      'English: all 47 works have an English facing translation: the Reader’s primary translations '
          'where worldwide public-domain clearance was verified; Perseus TEI translations under '
          'CC BY-SA 4.0 for Metaphysics, Politics and other non-public-domain primaries; and the '
          'Reader’s column-aligned public-domain secondary translations (Owen for Categories, De '
          'Interpretatione and Posterior Analytics; Wallace for De Anima). Each licence governs '
          'its own edition; share-alike editions are Tier B.',
      'German: Project Gutenberg public-domain translations by Eugen Rolfes (Topik, Erste '
          'Analytik) and Alfred Gudemann (Poetik), split at the printed Bekker marginalia and '
          'aligned to the Greek by Bekker column. These are store-safe.',
      'Peters (1893) is a separate public-domain English edition with its own book, chapter '
          'and paragraph addresses, printed pages and notes, not Bekker coordinates.',
      'Line milestones are exact for the Greek printed lines and approximate for translations. '
          'For morphology or lemmata, add the matching GLAUx or Perseus edition as an aid.',
    ],
    build: _aristotle,
  ),
  Collection(
    id: 'classical-history',
    title: 'Greek and Roman history and literature in English',
    about:
        'Public-domain English translations of Greek, Roman, late-antique and early medieval '
        'history, literature, philosophy, medicine and theology from Project Gutenberg',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Gutenberg; Project Gutenberg License retained verbatim in each source file',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Each text is a historical public-domain English translation; the raw Project Gutenberg '
          'file and its licence are kept verbatim.',
      'Translators were checked individually for death dates; see '
          'cstr/crispfolio-sources/audit/classical_history_works.json.',
    ],
    build: (info, work, fetch) async => importGutenberg(await fetch(_catalog(work.place)), info),
  ),
  Collection(
    id: 'world-literature',
    title: 'World literature in English',
    about:
        'Public-domain English translations of medieval and world classics, epics, romances and '
        'travel literature from Project Gutenberg',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Gutenberg; Project Gutenberg License retained verbatim in each source file',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Each text is a historical public-domain English translation; the raw Project Gutenberg '
          'file and its licence are kept verbatim.',
      'Translators were checked individually for death dates; see '
          'cstr/crispfolio-sources/audit/world_literature_works.json.',
    ],
    build: (info, work, fetch) async => importGutenberg(await fetch(_catalog(work.place)), info),
  ),
  Collection(
    id: 'perseus-greek',
    title: 'Perseus: Greek',
    about: 'Greek authors from Homer to late antiquity, many with an English translation',
    licence: 'CC-BY-SA-4.0',
    credit: _perseus,
    source: 'https://github.com/PerseusDL/canonical-greekLit',
    build: _cts(_perseusGreek),
  ),
  Collection(
    id: 'perseus-latin',
    title: 'Perseus: Latin',
    about: 'Latin authors of the republic and the empire, many with an English translation',
    licence: 'CC-BY-SA-4.0',
    credit: _perseus,
    source: 'https://github.com/PerseusDL/canonical-latinLit',
    build: _cts('PerseusDL/canonical-latinLit/b90cd90b1721c76bbf692540a9d006a2373c1e8a'),
  ),
  Collection(
    id: 'first1k',
    title: 'First Thousand Years of Greek',
    about:
        'Greek works to AD 1000 that Perseus does not have: medicine, philosophy, church fathers',
    licence: 'CC-BY-SA-4.0',
    credit: 'First Thousand Years of Greek, $_opened',
    source: 'https://github.com/OpenGreekAndLatin/First1KGreek',
    notes: const ['The text was recognised by a program and corrected, and still has errors.'],
    build: _cts('OpenGreekAndLatin/First1KGreek/7d1ceb0a8849a07f79705836bd573917432bd173'),
  ),
  Collection(
    id: 'glaux',
    title: 'GLAUx',
    about: 'Greek texts from Homer to late antiquity with lemma, form and syntax of every word',
    licence: 'CC-BY-SA-4.0',
    credit: 'GLAUx, Alek Keersmaekers, KU Leuven, CC BY-SA 4.0',
    source: 'https://github.com/alekkeersmaekers/glaux',
    notes: const [
      'The analysis was made by a program, unless the edition names a treebank.',
      'Who speaks in plays and dialogues is taken from the edition of the same work in Perseus.',
    ],
    build: (info, work, fetch) async {
      final result = importGlaux(
        await fetch(
          raw(
            'alekkeersmaekers/glaux/b077d8f6ff429a5c7245954bc16bb7d1d7948823/xml/${work.place}.xml',
          ),
        ),
        info,
      );
      if (_spokenIn(work.place) case final id?) {
        final about = PackInfo(
          id: id,
          title: work.title,
          language: work.language,
          licence: info.licence,
          attribution: _perseus,
          source: 'https://github.com/$_perseusGreek',
        );
        final row = [id, work.language, work.kilobytes, '', work.title].join('\t');
        final other = await _cts(_perseusGreek)(about, Work(row), fetch);
        carrySpeakers(result, Pack.open(other.pack.build()));
      }
      return result;
    },
  ),
  Collection(
    id: 'diorisis',
    title: 'Diorisis',
    about: 'Greek texts from Homer to the fifth century with lemmas and morphology',
    licence: 'CC-BY-SA-3.0',
    credit: 'The Diorisis Ancient Greek Corpus, A. Vatri and B. McGillivray, CC BY-SA 3.0',
    source: 'https://doi.org/10.6084/m9.figshare.6187256',
    notes: const [
      'The analysis was made by a program. Where the form allows several, all are given.',
    ],
    // Figshare asks web pages to prove that they are not robots.
    closedToBrowsers: true,
    build: (info, work, fetch) async => importDiorisis(
      await fetch.unzipped(
        Uri.parse('https://ndownloader.figshare.com/files/11296247'),
        _range(work.place),
      ),
      info,
    ),
  ),
  Collection(
    id: 'patrologia-graeca',
    title: 'Patrologia Graeca, analysed',
    about: 'Volumes of Migne that no other corpus has, with lemma and class of every word',
    licence: 'CC-BY-4.0',
    credit: 'Calfa GREgORI Patrologia Graeca, J.-M. Auwers (UCLouvain) and Calfa, CC BY 4.0',
    source: 'https://doi.org/10.5281/zenodo.19915273',
    notes: const [
      'Recognised and analysed by a program, without correction.',
      'The numbers are the page of the scan and the line, not the columns of Migne.',
    ],
    packs: (
      at: _scannedPacks,
      notes: const [
        'Recognised and analysed by a program, without correction.',
        'The numbers are the page of the scan and the line. The columns of Migne are marks beside them, so that “PG 124, 501 B” can be found.',
        'We found the columns by another scan of the same volume, in which the lengths of the words are the same. The beginning of a column or of a part A to D can be off by a line or two, and a few pages have none.',
      ],
    ),
    build: (info, work, fetch) async => importCalfa(
      const LineSplitter().convert(
        await fetch.unzipped(
          Uri.parse('https://zenodo.org/api/records/19915273/files/PG.zip/content'),
          _range(work.place),
        ),
      ),
      info,
    ),
  ),
  Collection(
    id: 'csel',
    title: 'Corpus scriptorum ecclesiasticorum Latinorum',
    about: 'Latin church fathers in the Vienna editions',
    licence: 'CC-BY-SA-4.0',
    credit: _opened,
    source: 'https://github.com/OpenGreekAndLatin/csel-dev',
    notes: const ['The text was recognised by a program and corrected in part.'],
    build: _cts('OpenGreekAndLatin/csel-dev/2813e3a52b4206df0324299e5110e5bd0d95cee4'),
  ),
  Collection(
    id: 'patrologia-latina',
    title: 'Patrologia Latina, corrected selections',
    about: 'Machine-corrected selections from Migne’s Patrologia Latina',
    licence: 'CC-BY-SA-4.0',
    credit: _opened,
    source: 'https://github.com/OpenGreekAndLatin/patrologia_latina-dev',
    notes: const ['The text was recognised by a program and has many errors.'],
    build: _cts('OpenGreekAndLatin/patrologia_latina-dev/8c651f859f821f0868755596f1a513946ca25350'),
  ),
  Collection(
    id: 'migne-latin',
    title: 'Augustine, after Migne',
    about:
        'Works of Augustine in Latin by book, chapter and paragraph: Confessions, City of God, '
        'On the Trinity, sermons on the Psalms and on John, letters and about ninety more',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Latin Wikisource contributors, CC BY-SA 4.0, https://la.wikisource.org; text encoded by '
        'Corpus Corporum, University of Zurich',
    source: 'https://la.wikisource.org',
    notes: const [
      'The edition of J.-P. Migne (Paris 1841), a reprint of that of the Maurists: critical '
          'editions differ. Introductions before the first chapter are by the editors.',
    ],
    // The server does not let web pages read its answers.
    closedToBrowsers: true,
    alsoMade: true,
    madeAt:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/28782981fdaacea1d42ba2afddc70af72d47b53d/packs',
    build: _migneLatin,
  ),
  Collection(
    id: 'migne-fathers',
    title: 'Latin church fathers, after Migne',
    about:
        'Works of 112 writers in Latin, from Cyprian, Minucius Felix and Lactantius to Bede: '
        'Ambrose, Jerome, Rufinus, Hilary, Leo and Gregory the Great on the Bible, on '
        'doctrine and in sermons and letters, John Cassian on the monks, Prosper and '
        'Fulgentius on grace, Sulpicius Severus and Gregory of Tours on history, poems of '
        'Sidonius and Venantius Fortunatus, Boethius on logic, music and arithmetic, '
        'Cassiodorus with his letters of state, Isidore of Seville with his Etymologies, the '
        'Lives and Sayings of the desert fathers (Vitae patrum), the homilies for the church year '
        'under the name of Paul the Deacon, and Festus on words',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Latin Wikisource contributors, CC BY-SA 4.0, https://la.wikisource.org; text encoded by '
        'Corpus Corporum, University of Zurich',
    source: 'https://la.wikisource.org',
    notes: const [
      'The editions reprinted by J.-P. Migne (Paris 1844–1865): critical editions differ. '
          'Introductions before the first chapter are by the editors.',
      'Where Migne has no numbers below the chapter, the paragraphs are counted, and those of more '
          'than 500 words divided.',
    ],
    closedToBrowsers: true,
    alsoMade: true,
    madeAt:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/47dde702cf7897746825e4b699817fc8d2ee28d5/packs',
    build: _migneLatin,
  ),
  Collection(
    id: 'migne-carolingian',
    title: 'Carolingian writers, after Migne',
    about:
        'Works of 120 writers from the 8th to the early 11th century in Latin: John Scotus '
        'Eriugena with his Periphyseon and his translation of Dionysius the Areopagite, his '
        'opponents Prudentius, Florus and Hincmar, Alcuin, Rabanus Maurus, Walafrid Strabo, '
        'Jonas of Orléans on lay life, kings and images, '
        'Paschasius Radbertus, Ratramnus, Haymo, Remigius of Auxerre, Smaragdus, Amalarius and '
        'Sedulius Scotus, the historians Einhard, Nithard, Flodoard, Regino, Liutprand, '
        'Widukind and Thietmar, Hrotsvitha’s plays, Notker’s sequences, Odo of Cluny, Gerbert, '
        'the Libri Carolini, Dhuoda, Eulogius and Alvarus of Córdoba, the councils of Nicaea (787) '
        'and Constantinople (869) in the Latin of Anastasius, and many lives of saints',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Latin Wikisource contributors, CC BY-SA 4.0, https://la.wikisource.org; text encoded by '
        'Corpus Corporum, University of Zurich',
    source: 'https://la.wikisource.org',
    notes: const [
      'The editions reprinted by J.-P. Migne (Paris 1851–1864): critical editions differ. '
          'Introductions before the first chapter are by the editors.',
      'Where Migne has no numbers below the chapter, the paragraphs are counted, and those of more '
          'than 500 words divided.',
    ],
    closedToBrowsers: true,
    alsoMade: true,
    madeAt:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/47dde702cf7897746825e4b699817fc8d2ee28d5/packs',
    build: _migneLatin,
  ),
  Collection(
    id: 'migne-popes',
    title: 'Popes and later writers, after Migne',
    about:
        'The letters and decrees of 57 popes from the 7th to the early 13th century in Latin, with '
        'the numbers of the letters: Martin I, Leo III, Nicholas I, John VIII, the councils of '
        'Gregory VII, Urban II, Paschal II, Calixtus II, Innocent II, Eugenius III, Adrian IV and '
        'Innocent III with his works on the misery of man and on the mass; and Eckbert of '
        'Schönau’s sermons against the Cathars',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Latin Wikisource contributors, CC BY-SA 4.0, https://la.wikisource.org; text encoded by '
        'Corpus Corporum, University of Zurich',
    source: 'https://la.wikisource.org',
    notes: const [
      'The editions reprinted by J.-P. Migne (Paris 1851–1864): critical editions differ. '
          'Introductions before the first chapter are by the editors.',
      'Where Migne has no numbers below the chapter, the paragraphs are counted, and those of more '
          'than 500 words divided.',
    ],
    closedToBrowsers: true,
    alsoMade: true,
    madeAt:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/f5c48516e252e26f6bde4f3fdca5e7ea53501357/packs',
    build: _migneLatin,
  ),
  Collection(
    id: 'migne-councils',
    title: 'Councils and liturgy, after Migne',
    about:
        'Canon law and liturgy of the early Middle Ages in Latin: the Spanish collection of 73 '
        'councils and 103 decretals with their canons, the Codex canonum of Quesnel, Irish canons, '
        'the Liber diurnus and formularies, monastic rules, the Mozarabic missal and breviary with '
        'its psalter and hymns, the Ordines Romani and the prayers of Grimald',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Latin Wikisource contributors, CC BY-SA 4.0, https://la.wikisource.org; text encoded by '
        'Corpus Corporum, University of Zurich',
    source: 'https://la.wikisource.org',
    notes: const [
      'The editions reprinted by J.-P. Migne (Paris 1851–1864): critical editions differ. '
          'Introductions before the first chapter are by the editors.',
      'Where Migne has no numbers below the chapter, the paragraphs are counted, and those of more '
          'than 500 words divided.',
    ],
    closedToBrowsers: true,
    alsoMade: true,
    madeAt:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/f5c48516e252e26f6bde4f3fdca5e7ea53501357/packs',
    build: _migneLatin,
  ),
  Collection(
    id: 'patrologia-latina-migne',
    title: 'Patrologia Latina (Migne), all volumes',
    about:
        'All 221 volumes of J.-P. Migne’s Patrologia Latina (1844–1864), from public-domain '
        'scans, one volume at a time',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'J.-P. Migne, Patrologiae cursus completus, Series Latina (public domain); '
        'OCR from Internet Archive',
    source: 'https://archive.org/details/pub_patrologia-latina',
    packs: (
      at: _scannedPacks,
      notes: const [
        _correctedNote,
        'A program read the columns of each page one after the other. Their numbers are marks, so that “PL 199, 823 B” can be found; a few are missing.',
        _lettersNote,
        'Volumes 22, 32 to 46 and the indices 218 to 221 have no letters in print, and parts of volumes 12, 18 and 192 have none either.',
        'Volumes 43, 76 and 86 come from other public-domain Internet Archive copies of the same Migne volumes. The scans of volumes 42 and 75 also have 43 and 76; that of volume 136 lacks columns 355 to 550.',
      ],
    ),
    build: _migneVolume,
  ),
  Collection(
    id: 'patrologia-graeca-migne',
    title: 'Patrologia Graeca (Migne), all volumes',
    about:
        'All 161 volumes of J.-P. Migne’s Patrologia Graeca (1857–1866), from public-domain OCR '
        'and clement315’s CC BY 4.0 Greek text, with the Latin of all volumes',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'J.-P. Migne, Patrologiae cursus completus, Series Graeca (public domain); '
        'OCR from Internet Archive',
    source: 'https://archive.org/details/pub_patrologia-graeca',
    notes: const [
      'The Greek text as clement315 offers it under CC BY 4.0, read by a program and not proofread; '
          'page markers remain.',
      'The same Greek texts are in patrologia-graeca-works, one by one and with the columns.',
    ],
    packs: (
      at: _scannedPacks,
      notes: const [
        'Printed text read by a program (OCR). Then a program corrected many of the misread words by other texts in the same language; others remain, above all in names and numbers. No person has proofread it.',
        _oneScriptNote,
        'A program read the columns of each page one after the other. Their numbers are marks, so that “PG 160, 346 C” can be found; the number of a column that is left out leads to the one beside it.',
        _lettersNote,
        'In volumes 15 and 16, the Hexapla, there are hardly any letters.',
      ],
    ),
    build: _migneVolume,
  ),
  Collection(
    id: 'patrologia-graeca-works',
    title: 'Patrologia Graeca (Migne), single works',
    about:
        'Works of the Greek fathers and of Byzantine authors from 102 volumes and parts, in Greek, '
        'cited by the columns of Migne',
    licence: 'CC-BY-4.0',
    credit: 'clement315, Patrologiae Graecae Patris Migne, CC BY 4.0',
    source: 'https://github.com/clement315/Patrologiae-Graecae-Patris-Migne',
    notes: const [
      'A program read the printed pages, with an error in every 100 to 200 letters, and more on bad '
          'pages. Only volume 9 was corrected by hand. Lines that the program was unsure of are marked.',
      'The Latin translation, the prefaces and the notes of Migne are left out.',
      'The files count the columns of some works wrongly. CrispFolio gives them the numbers of the print.',
    ],
    build: (info, work, fetch) async => importMigneGreek(
      await fetch(
        raw(
          'clement315/Patrologiae-Graecae-Patris-Migne/7f6462d77cbb67756fee7e4bb5bbf5ea41ce65c5/'
          'texts/${work.place}',
        ),
      ),
      info,
    ),
  ),
  Collection(
    id: 'editions',
    title: 'Further editions',
    about:
        'Commentaries on Aristotle, fragments of poets and philosophers, Philo, Libanius, catenae',
    licence: 'CC-BY-SA-4.0',
    credit: _opened,
    source: 'https://github.com/OpenGreekAndLatin',
    notes: const ['Most were recognised by a program and corrected in part.'],
    build: _cts('OpenGreekAndLatin/Latin/260baf3e528ad97733f25801a32524d4a47bbc21'),
  ),
  Collection(
    id: 'dfhg',
    title: 'Fragments of the Greek historians',
    about: 'Karl Müller’s collection of lost historians, with his Latin translation',
    licence: 'CC-BY-SA-4.0',
    credit: 'Digital Fragmenta Historicorum Graecorum, Monica Berti, CC BY-SA 4.0',
    source: 'https://www.dfhg-project.org',
    build: (info, work, fetch) async {
      final [volume, commit, author, ...latin] = work.place.split('/');
      return importDfhg(
        await fetch(raw('DFHG-project/$volume/$commit/data/xml/$author.xml')),
        info,
        translation: latin.isNotEmpty,
      );
    },
  ),
  Collection(
    id: 'lacus-curtius',
    title: 'LacusCurtius',
    about: 'Greek and Latin texts from Bill Thayer’s site, corrected with care',
    licence: 'LicenseRef-Public-Domain',
    credit: 'LacusCurtius, Bill Thayer, by way of the Classical Language Toolkit',
    source: 'https://penelope.uchicago.edu/Thayer/E/Roman/home.html',
    build: (info, work, fetch) async {
      final result = importLacusCurtius(
        await _pages(
          work.language == 'grc'
              ? 'cltk/greek_text_lacus_curtius/40e5bf04c3697f371952a27fa86b54fc88025b73/html'
              : 'cltk/latin_text_lacus_curtius/b00b7b44ee10398e31ed11967bf98d5725cdfd9b/html',
          work,
          fetch,
        ),
        info,
      );
      nameTurns(result, info.id);
      return result;
    },
  ),
  Collection(
    id: 'latin-library',
    title: 'The Latin Library',
    about: 'Latin from the Twelve Tables to the humanists, with much that others do not have',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The Latin Library, by way of the Classical Language Toolkit',
    source: 'https://www.thelatinlibrary.com',
    notes: const ['For reading, not for citing: the site does not name its editions.'],
    build: (info, work, fetch) async => importLatinLibrary(
      await _pages(
        'cltk/lat_text_latin_library/76229acaf02efd1964ac32009408a90b6f279758',
        work,
        fetch,
      ),
      info,
    ),
  ),
  const Collection(
    id: 'papyri',
    title: 'Papyri and ostraca',
    about: 'The documents and literary papyri of papyri.info, by volume, with place and date',
    licence: 'CC-BY-3.0',
    credit:
        'Duke Databank of Documentary Papyri, Digital Corpus of Literary Papyri and '
        'Heidelberger Gesamtverzeichnis, papyri.info, CC BY 3.0',
    source: 'https://papyri.info',
    notes: ['`supplied:yes` finds what the editor restored.'],
    build: _papyrusVolume,
  ),
  Collection(
    id: 'persian',
    title: 'Persian Digital Library',
    about: 'Persian poetry and prose from Rudaki and Ferdowsi to Hafez, Jami and Iqbal',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Persian Digital Library, Roshan Institute, University of Maryland, from texts of Ganjoor '
        '(ganjoor.net), CC BY-SA 4.0',
    source: 'https://github.com/PersDigUMD/PDL',
    notes: const [
      'The source does not say which printed editions the texts follow.',
      'Sections and chapters are those of Ganjoor. The titles of single poems are not in the source.',
    ],
    build: (info, work, fetch) async {
      final [file, ...rest] = work.place.split('|');
      return importPersian(
        await fetch(raw('PersDigUMD/PDL/1d9ec2450d62874f60dc5fd9e6c55c7048c5a36c/data/$file')),
        info,
        through: rest.contains('+'),
        chapters: [
          for (final c in rest)
            if (c.split('=') case [final code, final number, final title])
              (code: code, number: number, title: title),
        ],
      );
    },
  ),
  Collection(
    id: 'ganjoor',
    title: 'Persian Classics from Ganjoor',
    about:
        'Persian classics that the Persian Digital Library lacks: the whole Golestan, Khayyam, the Conference of '
        'the Birds, the Alchemy of Happiness, Beyhaqi’s history, mystics and philosophers',
    licence: 'CC-BY-NC-SA-4.0',
    credit: 'Ganjoor, https://ganjoor.net, CC BY-NC-SA 4.0',
    source: 'https://github.com/ganjoor/ganjoor-data',
    notes: const [
      'Sections and chapters are those of Ganjoor. Paragraphs and couplets are counted within them.',
      'The source seldom says which printed edition a text follows. The files name who gave it to Ganjoor.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_persianCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'persian-translations',
    title: 'Persian Poets in English and German',
    about:
        'Older translations that stand beside the Persian text: Rumi’s Masnavi, the first book and selections from '
        'all six, Khayyam’s quatrains, Attar’s Conference of the Birds, Saadi’s Golestan and Bustan, Iqbal, '
        'Ghazali’s Alchemy of Happiness, and Hafez; the Bustan and Hafez also in German',
    licence: 'LicenseRef-Public-Domain',
    licenceSummary: 'Public domain and CC BY-SA 3.0 US, depending on the edition',
    credit:
        'Project Gutenberg, Internet Archive and Perseus Digital Library. Each edition lists its source and licence.',
    source:
        'https://github.com/CrispStrobe/CrispFolio/blob/main/docs/SOURCES.md#persian-poets-in-english-and-german',
    notes: const [
      'The historical Hafez translations are in the public domain. The Perseus editions of Clarke and Hammer-Purgstall use CC BY-SA 3.0 US. Downloads of these editions are unavailable in store versions.',
      'The numbers are those of the Persian Digital Library, not of the books. They were found by comparing the '
          'texts: some may be one couplet off.',
      'Where a translator has more couplets than the Persian text, they stand with the one before.',
      'Clarke and Hammer-Purgstall have the whole Divan of Hafez, Bell renders 43 poems freely. In these two and in '
          'the Bustan, w1, w2 are verses and poems that the Persian edition lacks.',
      'Programs read the Bustan of Clarke and that of Rückert from scans; a word may still be misread. '
          'The footnotes are left out.',
      'Rückert, who worked from the first printed Persian text, lacks 351 of the couplets, among '
          'them the praise of the Prophet.',
      'The English Golestan lacks sixty of the tales and Saadi’s preface.',
      'Of Whinfield’s 500 quatrains, 109 are in the Persian text; the others follow them.',
      'Whinfield translated about an eighth of the Masnavi and tells in prose what happens between; s1, s2 are '
          'these summaries.',
      'FitzGerald rendered Khayyam very freely; 41 of his 101 stanzas stand beside a Persian quatrain.',
      'His Bird-Parliament retells about a quarter of Attar’s poem in an order of its own. Each passage has the '
          'number of the tale or of the couplets that it retells, such as 7.2 or 19.2.38-47.',
      'Field’s Alchemy of Happiness, made from a Hindustani version, has something for one in eight of Ghazali’s '
          'paragraphs. Each passage has the number of the Persian paragraphs that it renders or sums up.',
    ],
    build: (info, work, fetch) async {
      if (work.place.split('|').first.endsWith('-ocr.txt')) {
        final result = importOcr(await _verifiedWitness(work, fetch), info);
        // Independent, unaligned print OCR must not acquire the Persian couplet IDs.
        result.pack.rename((ref) => 'ocr.${work.id}.$ref');
        return result;
      }
      return importTei(
        await fetch(
          Uri.https(
            'huggingface.co',
            '/datasets/cstr/crispfolio-sources/resolve/$_persianCommit/${work.place}',
          ),
        ),
        info,
        cited: true,
        headingsAbove: true,
      );
    },
  ),
  Collection(
    id: 'church-fathers',
    title: 'Church Fathers in English',
    about:
        'From Clement of Rome to Gregory the Great, in the translations that Philip Schaff and others edited',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Christian Classics Ethereal Library, by way of Kyle Mirich’s copy; divided and numbered for this program',
    source: 'https://ccel.org/fathers',
    notes: const [
      'Introductions, essays and indexes of the editors are left out, and letters of Jerome of which they only '
          'give a summary.',
      'Where the translators count chapters differently, the numbers are those of the Latin or Greek text, as in '
          'Augustine on the Psalms.',
      'p1, p2 are paragraphs of chapters without sections, counted by the program.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_fathersCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'early-writings',
    title: 'Early Christian and Jewish Writings in English',
    about:
        'Older translations of pseudepigrapha, apocryphal acts, lives of saints, chronicles, church orders and liturgies, '
        'many from Syriac, Coptic and Ethiopic',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'SermonIndex (Early Church Fathers), Roger Pearse (tertullian.org), Project Gutenberg and others; divided and '
        'numbered for this program',
    source: 'https://sermonindex.net',
    notes: const [
      'Most were read from the printed pages by a program and not compared with them again: letters and numbers of verses '
          'can be wrong or missing.',
      'Introductions and notes of the editors are left out.',
      'p1, p2 are paragraphs, counted by the program; 38b, 38c are the parts of a long passage 38.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_earlyCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'early-english-books',
    title: 'English Translations Printed before 1701',
    about:
        'Pliny, Livy, Suetonius, Plutarch, Homer, Ovid, Lucretius, Lucan, Tacitus, Thucydides, Josephus, Seneca, '
        'Diodorus Siculus, Procopius, Martial, Heliodorus, the Hermetica and others, in the words and the spelling of the 14th to 17th centuries',
    licence: 'CC0-1.0',
    credit:
        'Early English Books Online Text Creation Partnership; divided and numbered for this program',
    source: 'https://textcreationpartnership.org',
    notes: const [
      'Typed by hand from the prints. The spelling is theirs; the long s, vv for w and most abbreviations are written out. '
          'A dot (•) is a letter that could not be read, […] a word or more.',
      'The old translators often shorten, add or work from a French or Latin version: read them beside the original, not in its place.',
      'Prefaces, summaries and notes of the translators are left out. Jones prints his histories between the verses of the Ibis; they are kept.',
      'Not whole: Diodorus (books 6–10 and 21–40 are lost; their fragments are a text of their own), Statius’ Thebaid (books 1–5), Philostratus (1–2), Martial (a choice), Theodoret (extracts), Polybius (1–5 and extracts), Surrey’s Aeneid (2 and 4). Grotius and Polydore Vergil are shortened by their translators.',
      'p1, p2 are paragraphs or groups of verses, counted by the program; 38b, 38c are the parts of a long passage 38; c1, c2 '
          'are chapters of the translation where the original is cited by other numbers.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_earlyEnglishCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'wikisource-translations',
    title: 'Ancient and Medieval Works in English (Wikisource)',
    about:
        'Older translations of Plotinus, Proclus, Julian, Virgil, Horace, Cicero, Pindar, Arrian, the Greek dramatists, '
        'Seneca’s tragedies, Dionysius the Areopagite, al-Ghazali, the Kalevala and others',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of Wikisource; divided and numbered for this program',
    source: 'https://en.wikisource.org',
    notes: const [
      'The volunteers compared 83 of the 121 works with the printed pages, but only half of the Anabasis. The others can '
          'have more mistakes.',
      'Introductions and notes of the editors are left out. McCrindle translated only chapters 1 to 17 of the Indica. The fragments of Megasthenes have the numbers of Müller; S57 is one that only Schwanbeck has.',
      'p1, p2 are paragraphs, counted by the program; 38b, 38c are the parts of a long passage 38; c1, c2 are chapters of '
          'the translation where the original is cited by other numbers.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_wikisourceCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'wikisource-french',
    title: 'Ancient and Medieval Works in French (Wikisource)',
    about:
        'Older translations of Plato, Aristotle, Xenophon, Plutarch’s Lives, Herodotus, Homer, the Greek dramatists, Plotinus, '
        'Galen, Virgil, Ovid, Horace, Lucretius, Tacitus, the Qur’an, Ibn Battuta, the Rigveda, the Edda and others, with '
        'manuscript transcriptions and editions including Porete’s Mirouer des simples ames, La Coche, the Livre des esperitz, '
        'the Chanson de Roland and La Grivoise du temps',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of the French Wikisource; divided and numbered for this program',
    source: 'https://fr.wikisource.org',
    notes: const [
      'The volunteers compared the texts with the printed pages.',
      'Introductions and notes of the translators are left out.',
      'p1, p2 are paragraphs, counted by the program; 38b, 38c are the parts of a long passage 38; c1, c2 are chapters of '
          'the translation where the original is cited by other numbers.',
      'Of Couat’s Marcus Aurelius only the first ten books are here: nobody has yet compared the last two with the print.',
      'Marguerite Porete’s Mirouer des simples ames is the Middle French original, from Chantilly, Musée Condé, Ms 157; '
          'its table of contents and chapter rubrics are kept, while modern editorial comments and marginal notes are left out.',
      'Marguerite de Navarre’s La Coche is from Chantilly, Musée Condé, Ms 522 (1542); its sections are the manuscript folios '
          '2r–45v and verse lines are kept with line breaks.',
      'The anonymous Livre des esperitz is from Cambridge, Trinity College, MS O.8.29 (mid-15th century); its eight sections '
          'are the scan pages p1–p8.',
      'The Chanson de Roland (MS Oxford) has mixed Wikisource proofreading: 65 pages at level 3 and 78 pages at level 1; '
          'errors and unverified readings remain.',
      'La Grivoise du temps ou la Charoloise is an 18th-century manuscript dated 1747, added for manuscript coverage; '
          'its transcription is at Wikisource level 3 throughout.',
      'Villard de Honnecourt’s Carnet is only a plate-list finding aid: 66 modern editorial captions are included, but the '
          'manuscript drawings and Old French captions are not transcribed.',
      'Vitae sanctorum (Clermont MS 149) is partial: only pages 9–19 transcribed on Latin Wikisource are included '
          '(11 of 402 pages); the rest is untranscribed.',
      'Le langaige du Bresil (BnF fr. 24269, c. 1540) is a short French-Tupi vocabulary; its three sections are folios 53r–54r.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_wikisourceFrenchCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'wikisource-german',
    title: 'Ancient and Medieval Works in German (Wikisource)',
    about:
        'Older translations: all of Lucian, Dante’s Divine Comedy and Latin works, both Eddas, Einhard, Aphrahat, Isaac of Nineveh, '
        'Schiller’s Virgil and Euripides',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of the German Wikisource; divided and numbered for this program',
    source: 'https://de.wikisource.org',
    notes: const [
      'The volunteers compared the texts with the printed pages. Einhard’s Life of Charlemagne has no scan there and still contains a few misread letters.',
      'Introductions and notes of the translators are left out.',
      'p1, p2 are paragraphs, counted by the program; 38b, 38c are the parts of a long passage 38; s1, s2 are the stanzas of Schiller’s Virgil.',
      'Schiller translated the second and fourth books of the Aeneid and the first part of the Phoenissae.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_wikisourceGermanCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'german-fathers',
    title: 'Church Fathers in German',
    about:
        'Translations of the earliest Fathers from the Bibliothek der Kirchenväter: Clement of Rome, Ignatius, Hermas, Justin and other apologists',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Gregor Emmenegger and the Bibliothek der Kirchenväter, University of Fribourg; Sachariy Mark, etgladium.de',
    source: 'https://www.etgladium.de',
    notes: const [
      'The proofread text of the Bibliothek der Kirchenväter, from the PDF files of etgladium.de, whose editor revised it lightly.',
      'Introductions and notes are left out.',
      'The last chapter of the First Epistle of Clement, 65, is missing in the file.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_germanFathersCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'german-fathers-scans',
    title: 'Church Fathers in German, from Scans',
    about:
        'Translations from the Bibliothek der Kirchenväter (1869–1888 and 1911–1928), read by machine: the Apostolic Fathers, Tatian, Theophilus, Minucius Felix, Irenaeus, Clement of Alexandria, Tertullian, Origen, Cyprian, Lactantius, Hilary, Eusebius, Epiphanius, Athanasius, Cyril of Jerusalem, Macarius of Egypt, Basil, Gregory of Nazianzus, Gregory of Nyssa, John Chrysostom, Ambrose, Jerome, Rufinus, Sulpicius Severus, Augustine, John Cassian, Cyril of Alexandria, Vincent of Lérins, Theodoret, Salvian, Zeno of Verona, Peter Chrysologus, Leo the Great and other popes, Gregory the Great, John of Damascus, Dionysius the Areopagite, Ephrem and other Syrian poets, the Persian martyrs, and seven old liturgies',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Page images: Internet Archive, Claremont School of Theology; type model frak2021: Mannheim University Library',
    source: 'https://archive.org',
    notes: const [
      'Read by machine from the page images and not proofread. About one word in a hundred is misread, and now and then a note has slipped into the text.',
      'Introductions and notes are left out.',
      'p1, p2 are paragraphs, counted by the program; 38b, 38c are the parts of a long passage 38.',
    ],
    build: (info, work, fetch) async => importTei(
      await fetch(
        Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$_germanScansCommit/${work.place}',
        ),
      ),
      info,
      cited: true,
      headingsAbove: true,
    ),
  ),
  Collection(
    id: 'isicily',
    title: 'I.Sicily',
    about: 'The inscriptions of ancient Sicily in all languages, by place',
    licence: 'CC-BY-4.0',
    credit: 'I.Sicily, Jonathan Prag and others, University of Oxford, CC BY 4.0',
    source: 'https://isicily.org',
    notes: const ['`supplied:yes` finds what the editor restored.'],
    build: (info, work, fetch) async {
      const base = 'ISicily/ISicily/baab6679196e9281716de86af73a26c43d681041/inscriptions';
      final numbers = _numbers(work.place).toList();
      final sources = await fetch.all([
        for (final n in numbers) raw('$base/ISic${n.padLeft(6, '0')}.xml'),
      ]);
      return importEpidoc([
        for (final (i, n) in numbers.indexed)
          (ref: n, source: sources[i], heading: inscriptionHeading(sources[i])),
      ], info);
    },
  ),
  Collection(
    id: 'edcs',
    title: 'Latin inscriptions',
    about: 'Half a million inscriptions of the Clauss/Slaby database, by province',
    licence: 'CC-BY-4.0',
    credit:
        'Epigraphik-Datenbank Clauss/Slaby, M. Clauss, A. Kolb, W. A. Slaby and B. Woitas; '
        'prepared by the Social Dynamics project, Aarhus University (P. Heřmánková), CC BY 4.0',
    source: 'https://doi.org/10.5281/zenodo.7072337',
    notes: const ['`supplied:yes` finds what the editor restored.'],
    build: (info, work, fetch) async {
      final (from, length) = _range(work.place);
      final reader = ObjectReader();
      final pieces = fetch.pieces(
        Uri.parse(
          'https://zenodo.org/api/records/7072337/files/EDCS_text_cleaned_2022-09-12.json/content',
        ),
        from,
        length,
      );
      return importInscriptions([
        await for (final p in pieces)
          for (final o in reader.add(p)) ?edcsInscription(o),
      ], info);
    },
  ),
  Collection(
    id: 'syriac',
    title: 'Digital Syriac Corpus',
    about: 'Syriac works from the Odes of Solomon to the Middle Ages, and the Peshitta gospels',
    licence: 'CC-BY-4.0',
    credit: 'Digital Syriac Corpus, ed. Kristian S. Heal and David G. K. Taylor, CC BY 4.0',
    source: 'https://syriaccorpus.org',
    build: (info, work, fetch) async => importTei(
      await fetch(
        raw(
          'srophe/syriac-corpus/833adc148cc356a6c70c16f81b22df9188df717a/data/tei/${work.place}.xml',
        ),
      ),
      info,
      cited: true,
    ),
  ),
  Collection(
    id: 'coptic',
    title: 'Coptic Scriptorium',
    about: 'Sahidic and Bohairic texts with lemma, class and syntax of every word',
    licence: 'CC-BY-4.0',
    credit: 'Coptic Scriptorium, Caroline T. Schroeder and Amir Zeldes, CC BY 4.0',
    source: 'https://copticscriptorium.org',
    notes: const [
      'Annotated by hand for some texts and by a program for others.',
      'English translations are notes on each sentence.',
    ],
    build: (info, work, fetch) async {
      final [folder, ...files] = work.place.split('|');
      final names = [for (final f in files) f.split('=')];
      return importConllu(
        info,
        await fetch.all([
          for (final n in names)
            raw(
              'CopticScriptorium/corpora/6fb51458e7156dd5387c2b2dca207aac1692e4d0/'
              '$folder/${n[0]}.conllu',
            ),
        ]),
        names: [for (final n in names) n.elementAtOrNull(1) ?? n[0]],
      );
    },
  ),
  Collection(
    id: 'sefaria',
    title: 'Mishnah and Talmud',
    about: 'The Mishnah and both Talmuds, from Sefaria',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _sefariaFile,
  ),
  Collection(
    id: 'bonaventure',
    title: 'Bonaventure in four languages',
    about: 'Bonaventure in Latin, French, German and English, from audited public-domain editions',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Audited public-domain editions: Archive.org scans and the Bibliothek der Kirchenväter; '
        'provenance and rights in cstr/crispfolio-sources',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'OCR transcriptions of old editions: quality varies and the text is not proofread.',
      'Pseudo-Bonaventuran works are marked as such: the Life of Christ, the German Betrachtungen '
          'and the Meditations in the first French volume; the Psalter is a traditional attribution.',
      'French volume 4 is not digitised; titles in the mixed French volumes are attributed per treatise.',
      'The Sentences commentary comes from SCTA under CC BY-NC-SA 4.0 and is omitted in store builds.',
    ],
    packs: (at: _correctedPacks, notes: const [_correctedNote]),
    build: (info, work, fetch) async {
      if (work.id == 'bonaventure.sentences-scta') {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return importScta(source, info);
      }
      return importOcr(await fetch(_mirrored(work.place)), info);
    },
  ),
  Collection(
    id: 'wroot-bonaventure',
    title: 'Bonaventure: Wroot Latin and English working draft',
    about:
        'Quaracchi Latin reading texts and Wilson Pruitt’s English draft translation; source chunk addresses and apparatus',
    licence: 'CC-BY-NC-4.0',
    credit: 'Wilson Pruitt (Wroot Press), CC BY-NC 4.0; Latin: Quaracchi Opera Omnia',
    source: 'https://bonaventure.wrootpress.com/',
    notes: const [
      'Noncommercial only, excluded in store builds. Working draft, not a critical edition.',
      'Matched source chunk references, not verified paragraph-level or word-level alignment.',
      'Source page markers and linked apparatus notes are kept; consult the original Markdown for complete editorial material.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importTei(source, info);
    },
  ),
  Collection(
    id: 'public-domain',
    title: 'Public-domain theology and classics',
    about:
        'Aquinas, Boethius, Bernard of Clairvaux, Thomas à Kempis, Julian of Norwich, Benedict, '
        'Jacobus de Voragine, Nicholas of Cusa and Church Fathers from the Bibliothek der '
        'Kirchenväter (Ambrose, Athanasius, Augustine and others) in audited public-domain editions',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Audited public-domain editions: Archive.org scans, Bibliothek der Kirchenväter and '
        'Project Gutenberg; provenance and rights in cstr/crispfolio-sources',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying translations and editions are public domain.',
      'BKV texts are converted from the BKV EPUB; BKV asks users to cite the source. Page numbers, '
          'chapter headings and endnotes are kept as marks.',
      'OCR transcriptions and older translations: quality varies and the text is not proofread.',
    ],
    packs: (
      at: _scannedPacks,
      notes: const [
        _correctedNote,
        'The Paris 1514 Opera of Nicholas of Cusa, volumes 1 and 3, with De docta ignorantia, De '
            'coniecturis, De visione Dei and De concordantia catholica. The scan lacks volume 2 (sermons, mathematics). Abbreviations that are clear are '
            'written out in the edition text; the others stay as printed, and many of those are misread. The leaves are marks: “vol. 1, fol. 23v”.',
      ],
    ),
    build: (info, work, fetch) async {
      final bkv = work.id.startsWith('public-domain.bkv-');
      final added =
          bkv &&
          !const {
            'public-domain.bkv-benedict-de-1914',
            'public-domain.bkv-jacobus-fr-1902',
          }.contains(work.id);
      final source = await fetch(added ? _additionalSource(work.place) : _mirrored(work.place));
      return (bkv ? importBkv : importOcr)(source, info);
    },
  ),
  Collection(
    id: 'medieval-ocr',
    title: 'Medieval historical prints',
    about: 'OCR of early editions, sermons and Sentences commentaries',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Internet Archive, Badische Landesbibliothek and contributing libraries',
    source: 'https://archive.org',
    build: (info, work, fetch) async {
      if (work.id.startsWith('medieval-ocr.blb-')) {
        return importOcr(await _verifiedWitness(work, fetch), info);
      }
      final uri = Uri.https(
        'huggingface.co',
        '/datasets/cstr/crispfolio-sources/resolve/66d7ade7dfa9a2a1c9a4dc119eae75a3b9d42579/${work.place}',
      );
      return importOcr(await fetch(uri), info);
    },
  ),
  Collection(
    id: 'historical-arabic-judaica',
    title: 'Historical Arabic and Judaica OCR',
    about: '35 OCR witnesses of Arabic prints and historical Judaica catalogues',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Internet Archive and contributing libraries',
    source:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/tree/'
        'd11db1a9ffda71abe68f26daa5afb88e03022364',
    notes: const ['Uncorrected OCR. Text and scripts may be incomplete.'],
    build: (info, work, fetch) async => importOcr(await _verifiedHistoricalText(work, fetch), info),
  ),
  Collection(
    id: 'medieval-tei',
    title: 'Medieval editions and manuscript excerpts',
    about: 'Proice omnia ista and partial transcriptions of Berlin and Leipzig manuscripts',
    licence: 'CC-BY-4.0',
    credit: 'Petra Mutlová and Zuzana Čermáková Lukšová, Masaryk University',
    source: 'https://zenodo.org/records/18331542',
    build: _medievalEtext,
  ),
  Collection(
    id: 'medieval-tei-research',
    title: 'Medieval Latin editions and manuscript transcriptions',
    about:
        'Latin Text Archive, Peter Gracilis, CESURA Textor and digilibLT editions and provisional historical OCR',
    licence: 'CC-BY-NC-SA-4.0',
    credit: 'Latin Text Archive and Digital Latin Library',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources/tree/$_medievalTeiCommit',
    notes: const [
      'Noncommercial use. See each edition for attribution, licence and revision status.',
      'The original XML preserves the apparatus. Draft readings require verification.',
      'LTA lemma links are source-declared automatic analyses, not manually verified readings.',
      'digilibLT preserves source-proofread original Latin TEI under the exact Italian 2.5/3.0 CC BY-NC-SA grant. No independent collation claim.',
      'Textor includes original provider-labelled Latin reading tracks (some mixed-language documents), with source inline editorial notes and apparatus. Check each edition quality label; provisional OCR is not independently collated.',
    ],
    build: _medievalEtext,
  ),
  if (index.hasLtaExpansion)
    Collection(
      id: 'lta-annotated',
      title: 'Latin Text Archive: annotated medieval editions',
      about: 'Scholastic, political and theological texts with LTA lexical analysis',
      licence: 'CC-BY-NC-4.0',
      credit: 'Latin Text Archive, Berlin-Brandenburg Academy of Sciences and Humanities',
      source: 'https://lta.bbaw.de/',
      notes: const [
        'Noncommercial only, Tier B. The source TEI and editor credits are preserved.',
        'Automatic lexical links are not manually verified. Ambiguous links remain in the source.',
        'PL-derived analytical main readings omit some printed punctuation; not diplomatic or full critical editions.',
      ],
      build: (info, work, fetch) async {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return importLta(source, info);
      },
    ),
  if (index.hasAuthorExpansion)
    Collection(
      id: 'author-expansion',
      title: 'Scholarly correspondence and medieval Latin editions',
      about:
          'Hammer-Purgstall correspondence, Anselm of Canterbury, Fulbert of Chartres, Gilbert of Poitiers',
      licence: 'CC-BY-NC-4.0',
      credit: 'GAMS, University of Graz; Latin Text Archive, BBAW',
      source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
      notes: const [
        'Noncommercial only, Tier B. Original editorial TEI and credits are preserved.',
        'LTA lexical links are automatic or source-declared, not independently corrected.',
        'Patrologia Latina source readings are analytical, not modern critical editions.',
      ],
      build: (info, work, fetch) async {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return work.id.startsWith('author-expansion.lta-')
            ? importLta(source, info)
            : importTei(source, info, paragraphs: true);
      },
    ),
  if (index.hasRefTranscriptions)
    Collection(
      id: 'ref-transcriptions',
      title: 'ReF: diplomatic German theology and mysticism excerpts',
      about:
          'Historical manuscript and early print readings, including Seuse, Tauler, Merswin, Bucer and Luther',
      licence: 'CC-BY-SA-4.0',
      credit: 'Referenzkorpus Frühneuhochdeutsch (ReF), v1.0.1',
      source: 'https://linguistics.rub.de/ref/',
      notes: const [
        'Tier B: CC BY-SA 4.0. Diplomatic reading-text PDF exports, not OCR or complete works.',
        'Source reference blocks retained in order; repeated references have occurrence suffixes.',
        'PDF text-layer extraction and whitespace normalization; glyph mapping has not been manually proofread.',
      ],
      build: (info, work, fetch) async {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return importTei(source, info);
      },
    ),
  if (index.hasScholarlyEtexts)
    Collection(
      id: 'scholarly-etexts',
      title: 'Scholarly historical e-texts',
      about:
          'Latin, Middle Dutch, Middle Low German and Middle English texts, '
          'including labelled historical translations',
      licence: 'LicenseRef-Public-Domain',
      credit: 'CroALa, DBNL, the University of Michigan Corpus of Middle English and ReN-Team',
      source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
      notes: const [
        'Edition-specific public domain, CC0 or CC BY terms; see individual credits.',
        'Historical transcriptions and selected reading divisions; not independently collated critical editions.',
      ],
      build: (info, work, fetch) async {
        final [path, revision, digest] = work.place.split('|');
        final uri = Uri.https(
          'huggingface.co',
          '/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
        );
        final bytes = await fetch.bytes(uri);
        if (sha256.convert(bytes).toString() != digest) {
          throw FormatException('Edition differs from the verified copy of ${work.title}');
        }
        info.revision = revision;
        return importTei(utf8.decode(unpacked(bytes)), info, paragraphs: true);
      },
    ),
  if (index.hasZwingliOll)
    Collection(
      id: 'zwingli-oll',
      title: 'Zwingli and Swiss Reformation: selected historical translations',
      about:
          '1901 English translations, including the Sixty-Seven Articles, letters and disputation',
      licence: 'LicenseRef-Public-Domain',
      credit: 'Online Library of Liberty, Liberty Fund; Samuel Macauley Jackson (ed., 1901)',
      source: 'https://oll.libertyfund.org/titles/zwingli-selected-works-of-huldrich-zwingli',
      notes: const [
        'Public-domain historical text and notes; the 1972 introduction and publisher materials are not included.',
        'Collective and recorded proceedings have distinct attribution; not all are solely by Zwingli.',
      ],
      build: (info, work, fetch) async {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return importTei(source, info);
      },
    ),
  Collection(
    id: 'reichenau-ground-truth',
    title: 'Reichenau incunabula: corrected training excerpts',
    about: 'BLB human-corrected PAGE transcriptions in Latin, German and mixed-language partitions',
    licence: 'CC-BY-SA-4.0',
    credit: 'Badische Landesbibliothek; Katharina Ost; Annika Stello; Gerrit Heim (2024)',
    source: 'https://zenodo.org/records/11046062',
    notes: const [
      'Training excerpts, not complete works or continuous editions. Not independent evaluation data.',
      'Page and line references follow the source archive order, not a reconstruction of reading order.',
      'CC BY-SA 4.0 (Tier B); omitted from store-safe distribution. Original PAGE XML is kept separately.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importReichenauGroundTruth(source, info);
    },
  ),
  Collection(
    id: 'openmgh',
    title: 'openMGH: medieval edition texts',
    about: 'Medieval theological, political and historical texts in scholarly TEI editions',
    licence: 'CC-BY-4.0',
    credit: 'Monumenta Germaniae Historica (MGH) and Bayerische Staatsbibliothek (BSB)',
    source: 'https://www.mgh.de/en/digital-mgh/openmgh',
    notes: const [
      'Publisher-supplied TEI edition texts; not raw OCR. Collections are indexed by printed volume.',
      'The original TEI retains the editorial structure, page markers and annotations.',
    ],
    build: (info, work, fetch) async => importMgh(await _medievalSource(work, fetch), info),
  ),
  Collection(
    id: 'salamanca',
    title: 'School of Salamanca',
    about: 'Approved or revised early modern scholastic editions in Latin and other languages',
    licence: 'CC-BY-4.0',
    credit: 'The School of Salamanca, Akademie der Wissenschaften und der Literatur Mainz',
    source: 'https://www.salamanca.school/works.html',
    notes: const [
      'Only explicitly CC BY 4.0 editions with approved or revised transcription status.',
      'Multivolume works are divided into individual printed volumes for reading. '
          'Original TEI remains in the source dataset.',
    ],
    build: _medievalEtext,
  ),
  Collection(
    id: 'neoplatonic',
    title: 'Proclus and the Liber de causis',
    about:
        'Greek, Arabic and Latin selections with historical English translations by Thomas Taylor',
    licence: 'CC-BY-4.0',
    licenceSummary: 'Public domain or CC BY 4.0 by edition',
    credit: 'Plato Scroll and Wilson Pruitt / Wroot Press',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importNeoplatonic(source, info);
    },
  ),
  if (index.hasMtpClassicsA)
    Collection(
      id: 'mtp-classics-a',
      title: 'Herodotus · Macaulay',
      about: 'Historical English translation with section references and translator’s notes.',
      licence: 'CC0-1.0',
      credit: 'G. C. Macaulay and Standard Ebooks contributors',
      source: 'https://standardebooks.org',
      build: _mtpWitness,
    ),
  if (index.hasMtpSanskritA)
    Collection(
      id: 'mtp-sanskrit-a',
      title: 'Sanskrit philosophy · Ambuda',
      about: 'Devanagari texts from historical editions. First proofing pass.',
      licence: 'CC0-1.0',
      credit: 'Ambuda contributors and credited print editors',
      source: 'https://ambuda.org/texts/downloads/',
      build: _mtpWitness,
    ),
  if (index.hasMtpSanskritB && !storeBuild)
    Collection(
      id: 'mtp-sanskrit-b',
      title: 'Sanskrit philosophy and poetry · SARIT and Ancient Buddhist Texts',
      about: 'IAST editions, commentaries and Cowell’s English Buddhacarita. Optional Tier B.',
      licenceSummary: 'CC BY-SA 3.0 or 4.0 per edition',
      licence: 'CC-BY-SA-3.0',
      credit: 'SARIT, Ancient Buddhist Texts and per-edition editors',
      source: 'https://github.com/sarit/SARIT-corpus',
      build: _mtpWitness,
    ),
  if (index.hasVnIndependentReplacements)
    Collection(
      id: 'vn-independent-replacements',
      title: 'Independent historical translations',
      about: 'Historical translations sourced independently of Vetera Novis',
      licence: 'LicenseRef-Public-Domain',
      credit: 'Per-edition translator and digital-source credits',
      source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
      notes: const [
        'Historical body texts; edition and coverage limits are stated separately. Not word-alignment gold.',
      ],
      build: (info, work, fetch) async {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return importTei(source, info, paragraphs: true);
      },
    ),
  if (index.hasSpiritualTexts)
    Collection(
      id: 'spiritual-texts',
      title: 'Theology, letters and spiritual writings',
      about: 'Latin and French editions, historical English translations and selections.',
      licence: 'LicenseRef-Public-Domain',
      credit: 'Project Gutenberg, with the full licence retained in each source file',
      source: 'https://www.gutenberg.org',
      notes: const [
        'The historical work is public domain. The complete downloaded file retains the '
            'Project Gutenberg terms at https://www.gutenberg.org/license.',
      ],
      build: (info, work, fetch) async {
        final [path, revision, digest] = work.place.split('|');
        if (path == 'pg') {
          if (!RegExp(r'^[1-9][0-9]+$').hasMatch(revision) ||
              work.id != 'spiritual-texts.pg$revision') {
            throw const FormatException('Unexpected Gutenberg identifier');
          }
          final url = Uri.https('www.gutenberg.org', '/cache/epub/$revision/pg$revision.txt');
          final bytes = await fetch.bytes(url);
          if (sha256.convert(bytes).toString() != digest) {
            throw FormatException('Edition differs from the verified copy of ${work.title}');
          }
          return importGutenberg(utf8.decode(bytes), info);
        }
        final source = await _verifiedWitness(work, fetch);
        info.revision = revision;
        return importGutenberg(source, info);
      },
    ),
  if (index.hasVnSpanishWikisource)
    Collection(
      id: 'vn-spanish-wikisource',
      title: 'Plato · Spanish Wikisource',
      about: 'Historical translations by Patricio de Azcárate, optional Tier B.',
      licence: 'CC-BY-SA-4.0',
      credit: 'Patricio de Azcárate; Spanish Wikisource contributors, exact revision credits',
      source: 'https://es.wikisource.org',
      notes: const [
        'Historical Spanish body, including notes and print-page locators where supplied. '
            'Not independent translation or alignment gold. CC BY-SA digital witness.',
      ],
      build: (info, work, fetch) async {
        final source = await _verifiedWitness(work, fetch);
        info.revision = work.place.split('|')[1];
        return importTei(source, info, paragraphs: true);
      },
    ),
  Collection(
    id: 'vetera-library-a',
    title: 'Vetera Novis · multilingual editions',
    about: 'Individually licensed multilingual editions and source section views (Tier A).',
    licence: 'CC-BY-4.0',
    licenceSummary: 'Public domain, CC0 or CC BY by edition',
    credit: 'Vetera Novis; attribution is recorded for each witness',
    source: 'https://veteranovis.org',
    notes: const [
      'Provisional translations are reader aids, not independently reviewed scholarship. Exact section references are not lexical alignments.',
    ],
    build: _veteraLibrary,
  ),
  Collection(
    id: 'vetera-library-b',
    title: 'Vetera Novis · multilingual editions (restricted open)',
    about: 'Separately cleared optional witnesses, omitted from store builds (Tier B).',
    licence: 'CC-BY-SA-4.0',
    licenceSummary: 'Per-edition open licences with additional restrictions',
    credit: 'Vetera Novis; attribution is recorded for each witness',
    source: 'https://veteranovis.org',
    notes: const [
      'Respect the exact per-edition licence, including share-alike or noncommercial restrictions.',
    ],
    build: _veteraLibrary,
  ),
  Collection(
    id: 'reformed-library-a',
    title: 'Reformed & Puritan Library',
    about:
        'Individually cleared Reformed Books Online exclusives and 331 EEBO/Evans/ECCO-TCP classics (Tier A).',
    licence: 'LicenseRef-Public-Domain',
    licenceSummary: 'Public domain, CC0 or CC BY by edition',
    credit:
        'Reformed Books Online and Early English Books Online / Evans / ECCO Text Creation Partnership; '
        'attribution is recorded for each edition',
    source: 'https://reformedbooksonline.com',
    notes: const [
      'Every edition was individually rights-verified; CC BY-ND editions are excluded.',
      'TCP editions preserve original historical spelling with long s and end-of-line hyphens normalized.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importTei(source, info, cited: true, headingsAbove: true);
    },
  ),
  Collection(
    id: 'reformed-library-b',
    title: 'Cotton Mather · Biblia Americana',
    about:
        'Seven Mohr Siebeck Open Access volumes of Mather’s biblical commentary (CC BY-SA 4.0, Tier B).',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Cotton Mather (1693–1728), eds. Reiner Smolinski, Jan Stievermann, Kenneth P. Minkema, '
        'Harry Clark Maddux and Robert E. Brown; Mohr Siebeck, CC BY-SA 4.0',
    source: 'https://reformedbooksonline.com/exclusive-books-to-rbo/',
    notes: const [
      'Optional Tier B downloads under CC BY-SA 4.0 (licensed since 05/2026); omitted from store builds.',
      'Part 2 (Mather’s commentary text and scholarly notes), segmented by publisher chapter bookmarks. '
          'Publisher reserves text and data mining under § 44b UrhG.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importTei(source, info, cited: true, headingsAbove: true);
    },
  ),
  Collection(
    id: 'early-modern-tcp',
    title: 'Early Modern Philosophy & Natural Philosophy',
    about:
        '271 CC0 EEBO/ECCO/Evans-TCP classics: Bradwardine, Ockham, Julian of Norwich, Hilton, More, Tyndale, Hooker, Bacon, Donne, Andrewes, Herbert, Traherne, Galileo, Hobbes, Locke, Boyle, Newton’s Principia, Berkeley, Hume, Adam Smith, Gibbon, Samuel Johnson, Boswell, Wesley, Law and more (Tier A).',
    licence: 'CC0-1.0',
    credit:
        'Early English Books Online, Eighteenth Century Collections Online, and Evans Text Creation Partnership (CC0 1.0)',
    source: 'https://github.com/textcreationpartnership',
    notes: const [
      'TCP editions preserve original historical spelling with long s and end-of-line hyphens normalized.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importTei(source, info, cited: true, headingsAbove: true);
    },
  ),
  Collection(
    id: 'creeds-and-councils',
    title: 'Creeds, Catechisms & Conciliar Sources',
    about:
        'Denzinger–Bannwart Enchiridion Symbolorum (1911, public domain), the Roman Catechism (1687), Sarpi’s Council of Trent (1629), Harmony of the Confessions (1586), Augsburg Confession (1536), Zwingli’s Fidei Ratio (1548), 1549 Book of Common Prayer, Thirty-Nine Articles, Books of Homilies and Synod of Dort (Tier A).',
    licence: 'LicenseRef-Public-Domain',
    licenceSummary: 'Public domain or CC0 1.0 by edition',
    credit:
        'Internet Archive (1911 Denzinger–Bannwart public-domain scan) and Early English Books Online Text Creation Partnership (CC0 1.0)',
    source: 'https://archive.org/details/enchiridionsymbo00denz',
    notes: const [
      'Denzinger–Bannwart (11th ed., Herder, 1911) is unproofread Internet Archive DjVu OCR; post-1963 Schönmetzer (DS) additions are excluded.',
      'TCP editions preserve original historical spelling with long s and end-of-line hyphens normalized.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importTei(source, info, cited: true, headingsAbove: true);
    },
  ),
  Collection(
    id: 'vetera-commentaries-a',
    title: 'Vetera Novis · Greek philosophy in English',
    about:
        '19 English witnesses and one Greek text. One historical translation and 18 provisional AI translations.',
    licence: 'CC-BY-4.0',
    licenceSummary: 'Public domain or CC BY 4.0 by edition',
    credit: 'Vetera Novis',
    source: 'https://veteranovis.org',
    build: _commentaryPair,
  ),
  Collection(
    id: 'vetera-commentaries-b',
    title: 'Vetera Novis · Greek commentaries',
    about:
        '19 Greek editions with matching English section references. Optional downloads outside store builds.',
    licence: 'CC-BY-SA-4.0',
    credit: 'Vetera Novis',
    source: 'https://veteranovis.org',
    build: _commentaryPair,
  ),
  Collection(
    id: 'vetera-novis',
    title: 'Vetera Novis: scholastic texts',
    about:
        'Complete works from Vetera Novis (veteranovis.org) with public-domain, CC0 or CC BY 4.0 '
        'sources: Cajetan, Salmanticenses, John of St. Thomas, Billuart, Alan of Lille, Aquinas, '
        'Bonaventure and more',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Vetera Novis (veteranovis.org); transcriptions under CC BY 4.0, CC0 or public-domain '
        'terms; full source attribution in each work credit and TEI header',
    source: 'https://veteranovis.org',
    notes: const [
      'Original-language TEI and selected public-domain Latin translations.',
      'Only complete works whose source and transcription components are public domain, CC0 or '
          'CC BY 4.0 are included.',
      'Each work carries its own licence and attribution from its TEI header.',
    ],
    build: _veteraNovis,
  ),
  Collection(
    id: 'vetera-novis-sa',
    title: 'Vetera Novis: share-alike works',
    about:
        'CC BY-SA 4.0 works from Vetera Novis, mostly Greek philosophical texts; downloadable '
        'only and omitted from store builds',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Vetera Novis (veteranovis.org), CC BY-SA 4.0; full source attribution in each work '
        'credit and TEI header',
    source: 'https://veteranovis.org',
    notes: const [
      'These works include CC BY-SA 4.0 source or transcription components and are omitted from '
          'store builds.',
      'Mirrored TEI exports in the original language; translations remain on veteranovis.org.',
    ],
    build: _veteraNovis,
  ),
  Collection(
    id: 'idealism-edition',
    title: 'Edition Deutscher Idealismus',
    about:
        'Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe and Schiller '
        'in the Edition Deutscher Idealismus: 305 German TEI volumes',
    licence: 'CC-BY-4.0',
    credit:
        'Edition Deutscher Idealismus, Giuliano Infantino, https://www.idealismedition.com, CC BY 4.0; '
        'each work names its edition and version',
    source: 'https://www.idealismedition.com',
    notes: const [
      'Public-domain texts; transcription, markup and TEI by Giuliano Infantino under CC BY 4.0.',
      'TEI in the DTA base format (DTABf), mirrored from the ten edition sites.',
      'Cited by the pages of the printed edition: 91.2 is the second paragraph that begins on page 91.',
      'Only the TEI volumes are mirrored; the site’s analysis tools are not included.',
    ],
    build: _idealismEdition,
  ),
  Collection(
    id: 'german-thought',
    title: 'German philosophy and theology before 1901',
    about:
        'Luther, Arndt, Spener, Thomasius, Wolff, Kant, Lambert, Tetens, Mendelssohn, Feuerbach, Marx, '
        'Nietzsche, Dilthey, Simmel and others in the prints of their time, and Luther’s New Testament of 1522',
    licence: 'CC-BY-SA-4.0',
    licenceSummary: 'CC BY-SA 4.0, 3.0 or 2.0, CC BY 4.0 or CC0',
    credit:
        'Deutsches Textarchiv, Berlin-Brandenburgische Akademie der Wissenschaften, '
        'https://www.deutschestextarchiv.de; each work names its page there',
    source: 'https://www.deutschestextarchiv.de',
    notes: const [
      'The spelling, the letters and the errors are those of the prints.',
      'Cited by the pages of the printed edition: 91.2 is the second paragraph that begins on page 91.',
      'The prints of 1522 have no verses: the Deutsches Textarchiv says where they begin.',
      'Fractions stand in a line, as m/(c + v). Formulas that the source does not have are marked as gaps.',
    ],
    build: _germanThought,
  ),
  Collection(
    id: 'french-thought',
    title: 'French philosophy and theology before 1901',
    about:
        'Port-Royal, Pascal, Malebranche, Montesquieu, Rousseau, Diderot, Helvétius, Tocqueville, Proudhon, Renan, Guyau, Durkheim, Bergson and others, with Spinoza, Locke, Hume, Kant, Hegel, Schopenhauer, Marx, Nietzsche and Church Fathers in older translations',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of the French Wikisource; each work names its page there',
    source: 'https://fr.wikisource.org',
    notes: const [
      'The volunteers transcribed the scans of the prints and compared them page by page. Nine pages have not been compared yet.',
      'Cited by the pages of the printed edition: 91.2 is the second paragraph that begins on page 91.',
      'Notes and introductions of the old editors and translators are here too; running heads, pictures and tables of contents are left out.',
      'Some sets are not complete: only the volumes that the volunteers have finished are here.',
    ],
    build: _wikisourceVolume,
  ),
  Collection(
    id: 'italian-thought',
    title: 'Italian philosophy and theology before 1901',
    about:
        'Fioretti, Brunetto Latini, Bernardino and Catherine of Siena, Castiglione, Bruno, Campanella, Galileo, Sarpi, Vico, Beccaria, Verri, Leopardi’s Zibaldone, Rosmini, Gioberti, Mazzini, Mamiani and others, with Plato, Diogenes Laertius, Lucretius, Boethius, Erasmus, Spinoza, Nietzsche and the Quran in older translations',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of the Italian Wikisource; each work names its page there',
    source: 'https://it.wikisource.org',
    notes: const [
      'The volunteers transcribed the scans of the prints and compared them page by page.',
      'Cited by the pages of the printed edition: 91.2 is the second paragraph that begins on page 91.',
      'Notes and introductions of the old editors and translators are here too; running heads, pictures, tables of contents, and what editors of the twentieth century added to Vico, Alfieri and others are left out.',
      'Some sets are not complete: only the volumes that the volunteers have finished are here.',
      'Three pages are marked [pagina mancante]: the transcription has the words of another page there.',
    ],
    build: _wikisourceVolume,
  ),
  Collection(
    id: 'spanish-thought',
    title: 'Spanish philosophy and theology before 1901',
    about:
        'The Life of Teresa of Ávila, the Gospels, Acts, the Catholic Epistles and Revelation in the version of Torres Amat, Pi y Margall, Salmerón and Rizal, with Plato, Xenophon, Aristotle’s Poetics, Confucius, Leonardo, Machiavelli, Voltaire, Rousseau, Darwin and Engels in older translations',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of the Spanish Wikisource; each work names its page there',
    source: 'https://es.wikisource.org',
    notes: const [
      'The volunteers transcribed the scans of the prints and compared them page by page.',
      'Cited by the pages of the printed edition: 91.2 is the second paragraph that begins on page 91.',
      'Notes and introductions of the old editors and translators are here too; running heads, pictures and tables of contents are left out.',
      'Some sets are not complete: only the volumes that the volunteers have finished are here.',
      'Eleven pages of notes to Plato’s Republic that nobody has corrected are marked [página no corregida], and the translator’s notes to Aristotle’s Poetics are missing.',
      'On some pages of Rousseau’s discourse on inequality and of the Prince the volunteers wrote the accents of today.',
    ],
    build: _wikisourceVolume,
  ),
  Collection(
    id: 'byzantine-nt',
    title: 'Byzantine Greek New Testament (unaccented)',
    about:
        'The Robinson–Pierpont Byzantine Textform in unaccented, unaspirated Greek: all 27 books',
    licence: 'CC0-1.0',
    credit:
        'Maurice A. Robinson and William G. Pierpont, The New Testament in the Original Greek: '
        'Byzantine Textform (RP2018 with 2023 adjustments), public domain / CC0 1.0',
    source: 'https://github.com/byztxt/byzantine-majority-text',
    notes: const [
      'Unaccented and unaspirated Greek TEI of the Byzantine Textform (RP2018 with 2023 adjustments).',
      'Each book is one unaccented text from the byztxt repository; the font test reads these without accents.',
    ],
    build: _byztxt,
  ),
  Collection(
    id: 'ben-yehuda',
    title: 'Project Ben-Yehuda: unpointed Hebrew',
    about: 'Public-domain Hebrew works from Project Ben-Yehuda, unpointed and without niqqud',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Ben-Yehuda volunteers, https://benyehuda.org',
    source: 'https://github.com/projectbenyehuda/public_domain_dump',
    notes: const [
      'Unpointed (txt_stripped) texts from the Project Ben-Yehuda public-domain dump.',
      'All authors and translators died by 1955; source editions are dated 1856–1930; public domain in Israel and the US.',
      'No niqqud is present: read with the auto-diacritic font or add marks later.',
    ],
    build: _benYehuda,
  ),
  Collection(
    id: 'ben-yehuda-pointed',
    title: 'Project Ben-Yehuda: pointed Hebrew',
    about:
        'Hebrew works with vowel points: Sefer HaAggadah by Bialik and Ravnitzky, legends, fables, '
        'poetry and plays, from Berechiah ha-Nakdan to the Haskalah and after',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Ben-Yehuda volunteers, https://benyehuda.org',
    source: 'https://github.com/projectbenyehuda/public_domain_dump',
    notes: const [
      'Points and text are those of the printed edition, as typed by the volunteers.',
      'All authors and translators died by 1955; public domain in Israel. In the United States: '
          'authors and translators died by 1925, or the edition is of 1930 or earlier. '
          'Sefer HaAggadah first came out in Odessa in 1908–1911.',
      'Notes stand at the word that they belong to. Those of Sefer HaAggadah have no points.',
    ],
    build: _benYehudaPointed,
  ),
  Collection(
    id: 'ben-yehuda-classics',
    title: 'Project Ben-Yehuda: authors who died by 1925',
    about:
        'Novels, histories, essays and poems from the Haskalah to Brenner, Milton, Shakespeare and '
        'George Eliot in Hebrew, and poems by Abraham ibn Ezra',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Project Ben-Yehuda volunteers, https://benyehuda.org',
    source: 'https://github.com/projectbenyehuda/public_domain_dump',
    notes: const [
      'Text and points are those of the printed edition, as typed by the volunteers. Most works '
          'have points on a few words only.',
      'All authors and translators died by 1925; public domain in Israel since before 1996, and '
          'therefore in the United States.',
      'The shorter works of an author stand together in one text.',
    ],
    build: _benYehudaClassics,
  ),
  Collection(
    id: 'greek-nt-editions',
    title: 'Unaccented Greek New Testament editions',
    about:
        'Five public-domain Greek New Testament editions, unaccented: Westcott–Hort, Elzevir, '
        'Stephanus, Scrivener and Antoniades (27 books each)',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Maurice A. Robinson transcriptions of Westcott–Hort, Elzevir, Stephanus, Scrivener '
        'and Antoniades New Testament editions; public domain; https://github.com/byztxt',
    source: 'https://github.com/byztxt',
    notes: const [
      'Converted from the public-domain byztxt textonly Beta Code files to Unicode Greek; no accents were added.',
      'Antoniades retains its printed punctuation and bracketed readings; the other editions are unpunctuated.',
      'These are text-only transcriptions; the Byzantine RP2018-2023 edition is in its own collection.',
    ],
    build: _greekEdition,
  ),
  Collection(
    id: 'tosefta',
    title: 'Tosefta (Lieberman Edition)',
    about: '33 tractates of the Tosefta in unpointed Hebrew, Lieberman edition, via Sefaria',
    licence: 'CC-BY-4.0',
    credit:
        'Saul Lieberman (ed.), The Tosefta according to Codex Vienna, Third Augmented Edition, '
        'JTS 2001; via Sefaria, CC BY 4.0, https://www.sefaria.org',
    source: 'https://www.sefaria.org',
    notes: const [
      'Unpointed Hebrew; Lieberman edition main text as exported by Sefaria.',
      'CC BY 4.0: attribution to Saul Lieberman, JTS and Sefaria is required.',
    ],
    build: _sefariaWork,
  ),
  Collection(
    id: 'sefaria-classics',
    title: 'Sefaria: Halakhah and Jewish Thought',
    about:
        'Ten public-domain unpointed Hebrew classics: Shulchan Arukh, Guide for the Perplexed, '
        'Eight Chapters, Akeidat Yitzchak, The Wars of the Lord, HaEmunot veHaDeot and Ohr Hashem',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Joseph Karo, Moses Maimonides (tr. Samuel ibn Tibbon), Isaac Arama, Levi ben Gerson, '
        'Saadia Gaon and Hasdai Crescas; via Sefaria, public domain, https://www.sefaria.org',
    source: 'https://www.sefaria.org',
    notes: const [
      'Unpointed Hebrew editions mirrored from Sefaria-Export; source editions and credits are in each work.',
      'The Guide for the Perplexed is Samuel ibn Tibbon’s Hebrew translation; Eight Chapters is the Wikisource transcription.',
    ],
    build: _sefariaWork,
  ),
  Collection(
    id: 'sefaria-vocalized',
    title: 'Pointed Hebrew from Sefaria',
    about:
        '37 pointed Hebrew editions including Judah ibn Tibbon’s Duties of the Heart, '
        'Bible commentaries, midrashim, liturgical poetry and the Wisdom of Solomon',
    licence: 'CC0-1.0',
    credit: 'Sefaria and the individual contributors named in each record.',
    source: 'https://www.sefaria.org',
    notes: const [
      'The points belong to the supplied edition. Their accuracy may vary.',
      'Sefaria identifies each edition as CC0 or public domain. See the individual credits.',
    ],
    build: _sefariaVocalized,
  ),
  Collection(
    id: 'targums',
    title: 'Aramaic Targums',
    about:
        'The Aramaic translations of the Hebrew Bible with vowel points: Onkelos, Jonathan on the '
        'Prophets, fragments of the Yerushalmi, and those on the Writings',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _sefariaBible,
  ),
  Collection(
    id: 'bible-commentaries',
    title: 'Hebrew commentaries on the Bible',
    about:
        'From Rashi, Ibn Ezra and Ramban to Malbim, verse by verse; those of Rashi, Ramban, Sforno, '
        'Kli Yakar and Or HaChaim with vowel points',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    notes: const ['Sefaria does not say who added the vowel points.'],
    closedToBrowsers: true,
    build: _sefariaBible,
  ),
  Collection(
    id: 'sefaria-pointed',
    title: 'More pointed Hebrew from Sefaria',
    about:
        'Ben Sira, Ein Yaakov, the Kuzari in the translation of Judah ibn Tibbon, Orchot Tzadikim, '
        'Kav HaYashar, tales of Nachman of Breslov, prayers and laments, with vowel points',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _sefariaFile,
  ),
  Collection(
    id: 'talmud-commentaries',
    title: 'Commentaries on the Babylonian Talmud',
    about:
        'Rashi, Rashbam, Tosafot and others as printed around the Talmud of Vilna, line by line, '
        'to read beside the tractate',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    notes: const ['Passages have the numbers of the lines of the Talmud that they explain.'],
    closedToBrowsers: true,
    build: _sefariaFile,
  ),
  Collection(
    id: 'talmud-novellae',
    title: 'Novellae and further commentaries on the Talmud',
    about:
        'Rabbeinu Chananel, Ramban, Ritva, Tosafot Rid, Maharsha on the legends and others, '
        'to read beside the tractate',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    notes: const [
      'Where the edition only gives the page of the Talmud, a program found the line, by the words '
          'that a comment begins with. In a test with Rashi and the Tosafists, 95 of 100 were right. '
          'A comment whose words were not found stands with the one before it.',
    ],
    closedToBrowsers: true,
    build: _sefariaNovellae,
  ),
  Collection(
    id: 'talmud-acharonim',
    title: 'Later commentaries on the Babylonian Talmud',
    about:
        'Maharsha on the laws, Maharam, Penei Yehoshua, Akiva Eiger, Chatam Sofer, Rashash and others, '
        'who also explain Rashi and the Tosafists, to read beside the tractate',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    notes: const [
      'The editions only give the page of the Talmud. A program found the line, by the words that a '
          'comment begins with, in the Talmud, Rashi or the Tosafists. Beside the places that '
          'Sefaria gives, 93 of 100 were at most one line off. A comment whose words were not '
          'found stands with the one before it.',
    ],
    closedToBrowsers: true,
    build: _sefariaNovellae,
  ),
  Collection(
    id: 'yerushalmi-commentaries',
    title: 'Commentaries on the Jerusalem Talmud',
    about:
        'Penei Moshe, Korban HaEdah, Ridbaz, the Vilna Gaon and others from the edition of Piotrków, '
        'to read beside the tractate',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _jerusalemComments,
  ),
  Collection(
    id: 'mishneh-torah',
    title: 'Mishneh Torah',
    about: 'The code of Maimonides in its fourteen books, with the introduction, unpointed Hebrew',
    licence: 'CC-BY-SA-4.0',
    credit: 'Hebrew Wikisource, by way of Sefaria, CC BY-SA 4.0',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    notes: const [
      'Sefaria’s copy lacks some sections, such as chapter 8 of Damages to Property. They come from '
          'Hebrew Wikisource itself.',
    ],
    build: _sefariaTreatises,
  ),
  Collection(
    id: 'mishneh-torah-commentaries',
    title: 'Commentaries on the Mishneh Torah',
    about:
        'Kessef Mishneh, Maggid Mishneh, Migdal Oz, Kiryat Sefer, Mishneh LaMelech, Sha’ar HaMelekh, Ohr Sameach '
        'and others, to read beside the book',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org, and Hebrew Wikisource',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    notes: const [
      'Kessef Mishneh and Maggid Mishneh are from Hebrew Wikisource (CC BY-SA). Of Maggid Mishneh it has only '
          'some chapters. Where the numbers of the halakhot are missing, a program found them by the words '
          'that each comment quotes; in a test, 93 of 100 were right, and 98 at most one off. Some '
          'references to pages of the Talmud are missing in our source.',
    ],
    build: _maimonidesComments,
  ),
  Collection(
    id: 'mishnah-commentaries',
    title: 'Commentaries on the Mishnah',
    about:
        'Maimonides, Bartenura, Tosafot Yom Tov, Melekhet Shelomoh, Tiferet Yisrael and others, '
        'to read beside the Mishnah',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _mishnahComments,
  ),
  Collection(
    id: 'hebrew-law',
    title: 'Jewish law',
    about:
        'The Rif and the Rosh, the Tur, commentaries on the Shulchan Arukh, and codes from Halakhot '
        'Gedolot to Mishnah Berurah',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    notes: const [
      'Akiva Eiger and other glosses on the Shulchan Arukh say at their beginning what they explain. '
          'A program found the section by that, or by the words that they quote; a test had 96 of '
          '100 of the latter right. Where it found none, the place has a 0.',
    ],
    closedToBrowsers: true,
    build: _sefariaLibrary,
  ),
  Collection(
    id: 'hebrew-responsa',
    title: 'Responsa',
    about:
        'Answers of rabbis to questions of law, from the Geonim and Maimonides to the 19th century',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _sefariaLibrary,
  ),
  Collection(
    id: 'hebrew-thought',
    title: 'Jewish thought and learning',
    about:
        'Philosophy, ethics, commentaries on the Midrash and the Haggadah, grammar and prayers, '
        'from the Middle Ages to the early 20th century',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _sefariaLibrary,
  ),
  Collection(
    id: 'hebrew-mysticism',
    title: 'Kabbalah and Hasidism',
    about:
        'Sefer Yetzirah, Gikatilla, Cordovero, the writings of Chaim Vital, commentaries on the '
        'Zohar, and the masters of Hasidism',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria, https://www.sefaria.org',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    closedToBrowsers: true,
    build: _sefariaLibrary,
  ),
  Collection(
    id: 'hebrew-wikisource',
    title: 'Hebrew books from Wikisource',
    about:
        'Yalkut Shimoni, Menorat HaMaor, the Maharal, Nefesh HaChayim, Meshekh Chokhmah, Kedushat Levi, '
        'the Rashba’s Torat HaBayit, poems of the Middle Ages and others',
    licence: 'CC-BY-SA-4.0',
    credit: 'Hebrew Wikisource contributors, CC BY-SA 4.0, https://he.wikisource.org',
    source: 'https://huggingface.co/datasets/wikimedia/wikisource',
    build: (info, work, fetch) async {
      final pages = WikisourcePages(work.place, poems: work.id.contains('.poems-'));
      return pages.read(await fetch.all(pages.addresses), info);
    },
    notes: const [
      'This is Hebrew Wikisource of December 2023. Volunteers typed the books, and not all pages are proofread. '
          'Some references, such as those to pages of the Talmud, are missing in our source.',
      'Of the poems, only the lines with vowel points are taken. The notes and links around them are left out.',
    ],
  ),
  Collection(
    id: 'arabic-wikisource',
    title: 'Arabic books from Wikisource',
    about:
        'al-Ṭabarī’s and Ibn Kathīr’s histories, Ibn Khaldūn’s Muqaddima, the Fihrist, Sībawayh’s Kitāb, Kalīla wa-Dimna, '
        'al-Idrīsī, al-Ghazālī, al-Sarakhsī, Avicenna, al-Bīrūnī and others',
    licence: 'CC-BY-SA-4.0',
    credit: 'Arabic Wikisource contributors, CC BY-SA 4.0, https://ar.wikisource.org',
    source: 'https://huggingface.co/datasets/wikimedia/wikisource',
    build: (info, work, fetch) async {
      final pages = WikisourcePages(work.place, language: 'ar');
      return pages.read(await fetch.all(pages.addresses), info);
    },
    notes: const [
      'This is Arabic Wikisource of December 2023. Volunteers put the books there, mostly without naming the printed edition, '
          'and not all pages are proofread. A program marks the headings.',
      'The blessings after the names of the Prophet and his companions are often missing, because this copy lacks what '
          'Wikisource fills in by itself.',
    ],
  ),
  Collection(
    id: 'persian-wikisource',
    title: 'Persian books from Wikisource',
    about:
        'ʿAttar’s Tadhkirat al-Awliyaʾ, Nasrallah Monshi’s Kalila wa Dimna, Tafsir-e Qurʾan-e Pak, Narshakhi’s Tarikh-e Bokhara, Zinat al-Majales, Shah Waliallah, Shah ʿAbd al-ʿAziz, Shaykh Ahmad al-Ahsaʾi, Nasafi and classical histories',
    licence: 'CC-BY-SA-4.0',
    credit: 'Persian Wikisource contributors, CC BY-SA 4.0, https://fa.wikisource.org',
    source: 'https://huggingface.co/datasets/wikimedia/wikisource',
    build: (info, work, fetch) async {
      final pages = WikisourcePages(work.place, language: 'fa');
      return pages.read(await fetch.all(pages.addresses), info);
    },
    notes: const [
      'This is Persian Wikisource of December 2023. Volunteers put the books there without naming the printed edition, and not all pages are proofread. A program marks the headings.',
      'The two works from Delhi are polemics of Sunni scholars of the 18th century against the Shia.',
      'The blessings after the names of the Prophet and his companions are often missing, because this copy lacks what '
          'Wikisource fills in by itself.',
    ],
  ),
  Collection(
    id: 'greek-wikisource',
    title: 'Modern Greek works from Wikisource',
    about:
        'Homer in the verses of Polylas and Eftaliotis, Aeschylus, Virgil’s Georgics, the Gospels, Shakespeare and Molière in modern Greek, and works of Makrygiannis, Papadiamantis, Vizyinos, Roidis, Psycharis, Penelope Delta, Palamas and others',
    licence: 'CC-BY-SA-4.0',
    credit: 'Greek Wikisource contributors, CC BY-SA 4.0, https://el.wikisource.org',
    source: 'https://huggingface.co/datasets/wikimedia/wikisource',
    build: (info, work, fetch) async {
      final pages = WikisourcePages(work.place, language: 'el');
      return pages.read(await fetch.all(pages.addresses), info);
    },
    notes: const [
      'This is Greek Wikisource of December 2023. Volunteers put the works there, most without naming the printed edition and many with one accent instead of the older marks, and not all pages are proofread. A program marks the headings and the speakers.',
      'The verses of the Iliad and the Odyssey have the numbers of the ancient ones. Where a translator has fewer or more lines than Homer, a program found out which.',
    ],
  ),
  Collection(
    id: 'latin-wikisource',
    title: 'Latin works from Wikisource',
    about:
        'Servius on the Aeneid, Hyginus’ Fabulae, Ockham’s Summa logicae, Geoffrey of Monmouth, Peter Comestor, Petrarch, '
        'Boccaccio, Nicholas of Cusa, Alberti, Pontano, Spinoza and others',
    licence: 'CC-BY-SA-4.0',
    credit: 'Latin Wikisource contributors, CC BY-SA 4.0, https://la.wikisource.org',
    source: 'https://huggingface.co/datasets/wikimedia/wikisource',
    build: (info, work, fetch) async {
      final pages = WikisourcePages(
        work.place,
        language: 'la',
        poems: work.group == 'Poetry and drama',
      );
      return pages.read(await fetch.all(pages.addresses), info);
    },
    notes: const [
      'This is Latin Wikisource of December 2023. Volunteers put the works there, mostly without naming the printed edition, '
          'and not all pages are proofread. A program marks the headings.',
      'Words in angle or square brackets are mostly additions of an editor.',
    ],
  ),
  Collection(
    id: 'midrash',
    title: 'Midrash (Sefaria)',
    about:
        'Twenty-one unpointed midrashim, from Bereshit Rabbah and Midrash Tanchuma to Pesikta Rabbati, via Sefaria',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Midrashim and editions via Sefaria, https://www.sefaria.org; individual editions and credits '
        'are listed per work. Pesikta DeRav Kahana (Dov Mandelbaum ed.) is CC BY 4.0; the rest are public domain.',
    source: 'https://www.sefaria.org',
    notes: const [
      'Unpointed Hebrew editions mirrored from Sefaria-Export; source editions are named on each work.',
      'Most works are public domain; Pesikta DeRav Kahana (Mandelbaum edition) is CC BY 4.0.',
    ],
    build: _sefariaWork,
  ),
  Collection(
    id: 'minor-tractates',
    title: 'Talmud: Minor Tractates',
    about:
        'Thirteen minor tractates of the Babylonian Talmud in unpointed Hebrew and Aramaic, Vilna 1883 edition, via Sefaria',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Talmud Bavli, Vilna 1883 ed.; via Sefaria, public domain, https://www.sefaria.org',
    source: 'https://www.sefaria.org',
    notes: const [
      'Unpointed Hebrew/Aramaic text of the thirteen minor tractates from the Vilna Talmud, via Sefaria.',
      'Public domain; includes Avadim, Derekh Eretz, Gerim, Kallah, Kutim, Mezuzah, Sefer Torah, Semachot, Soferim, Tefillin and Tzitzit.',
    ],
    build: _sefariaWork,
  ),
  Collection(
    id: 'arabic-vocalized',
    title: 'Vocalized Arabic texts',
    about: 'Classical Arabic prose, law, hadith, sermons and letters with supplied vowel marks',
    licence: 'CC-BY-4.0',
    credit: 'Hadith API, ClArTTS, Stichting Thaqalayn, Tashkeela and individual contributors',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'Marks come from the supplied sources. The Hadith API does not identify its underlying vocalized editions.',
      'Tier B includes GPL-licensed witnesses, not available in store builds.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'tafsir',
    title: 'Arabic tafsīr',
    about: 'Verse commentaries, syntax, roots, readings and occasions of revelation',
    licence: 'CC-BY-4.0',
    credit: 'Tafsir Center for Quranic Studies and OpenITI',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    build: _hqEdition,
  ),
  Collection(
    id: 'quran-studies',
    title: 'Qurʾānic studies',
    about: 'Arabic grammar, rhetoric, theology, lexicography and comparative religion',
    licence: 'CC-BY-NC-SA-4.0',
    credit: 'Tafsir Center for Quranic Studies and OpenITI',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    build: _hqEdition,
  ),
  Collection(
    id: 'hq-arabic',
    title: 'Edited Arabic e-texts',
    about:
        'Philosophy, history, theology, poetry and prose from Hindawi, Thaqalayn and Graeco-Arabic Studies',
    licence: 'CC-BY-4.0',
    credit:
        'Hindawi Foundation, Andreas Hallberg, Stichting Thaqalayn and the University of Manchester. See each edition.',
    source: 'https://doi.org/10.5878/7rbh-gy93',
    notes: const ['Vowel marks vary by edition. Some books include modern introductions.'],
    build: _hqEdition,
  ),
  Collection(
    id: 'humarec',
    title: 'HumaReC trilingual Pauline letters',
    about:
        'Arabic, Greek and Latin manuscript readings; four letters, including partial Romans and 1 Corinthians',
    licence: 'CC-BY-4.0',
    credit: 'Sara Schulthess, HumaReC, Claire Clivaz and SIB',
    source: 'https://github.com/humarec/humarec-tei',
    notes: const [
      'Original supplied verse references; notes and facsimiles omitted. Missing verses are not filled.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'ayn-nazar',
    title: 'ʿAyn al-Naẓar (CERES)',
    about: 'Arabic dialectical logic and aligned English translation; 56 numbered segments',
    licence: 'CC-BY-SA-4.0',
    credit: 'Walter Edward Young, Frederik Elwert and Center for Religious Studies, Bochum (2019)',
    source: 'https://git.noc.ruhr-uni-bochum.de/elwerfkp/ayn-al-nazar',
    notes: const [
      'Optional Tier B downloads; not offered in store builds. Arabic pointing is partial.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'dcgas',
    title: 'Graeco-Arabic Studies',
    about:
        '330 scholarly TEI editions (110 Arabic, 220 Greek): philosophy, medicine, mathematics and historical translations',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Digital Corpus for Graeco-Arabic Studies (2025); edition-specific editors and contributors',
    source: 'https://www.graeco-arabic-studies.org/texts',
    notes: const [
      'Edition-specific licences: one CC BY 4.0 Tier A witness; 329 optional CC BY-SA 4.0 Tier B witnesses.',
      'Original TEI, including editions with deliberately removed pointing.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'alcorpus',
    title: 'Arabic and Latin Corpus',
    about: '53 Arabic and 156 Latin scholarly TEI editions of historical texts',
    licence: 'CC-BY-SA-4.0',
    credit: 'Arabic and Latin Corpus v0.4.0, University of Würzburg; CC BY-SA 4.0',
    source: 'https://doi.org/10.5281/zenodo.21065898',
    notes: const [
      'Optional Tier B downloads; not offered in store builds.',
      'Original scholarly TEI with edition-specific credits. Arabic vowel marks are partial.',
      'Philosophy, medicine, mathematics and other historical texts.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'otzar-etext-a',
    title: 'Independent Judaica e-texts',
    about: 'Historical philosophy, lexicography, mystical and rabbinic works',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria and edition contributors; individual edition rights and attribution.',
    source: 'https://www.sefaria.org',
    notes: const ['Only immutable, verified edition files are listed.'],
    build: _otzarEdition,
  ),
  Collection(
    id: 'otzar-etext-b',
    title: 'Independent Judaica e-texts (Tier B)',
    about: 'Separately downloadable editions with share-alike or non-commercial terms',
    licence: 'CC-BY-SA-3.0',
    credit: 'Sefaria and edition contributors; individual edition rights and attribution.',
    source: 'https://www.sefaria.org',
    notes: const ['Optional Tier B downloads; not offered in store builds.'],
    build: _otzarEdition,
  ),
  Collection(
    id: 'otzar-dicta',
    title: 'Dicta rabbinic texts (OCR)',
    about: 'Page-matched unpointed and automatically pointed historical Hebrew OCR',
    licence: 'CC-BY-SA-4.0',
    credit: 'Dicta – Israel Center for Text Analysis, CC BY-SA 4.0.',
    source: 'https://library.dicta.org.il',
    notes: const [
      'Optional Tier B downloads; machine-generated marks, not independently proofread.',
    ],
    build: _otzarEdition,
  ),
  Collection(
    id: 'judaica-etext-a',
    title: 'Jewish classics: independently sourced e-texts',
    about: 'Historical Hebrew, Midrash, Jewish thought, mysticism and translations',
    licence: 'CC-BY-4.0',
    credit: 'Sefaria, Hebrew Wikisource, Dan Be’eri and the contributors named per edition.',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'Tier A; edition-level credits and rights. Source sections retained; completeness and alignments not independently reviewed.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'judaica-etext-b',
    title: 'Jewish classics: optional restricted e-texts',
    about: 'Hebrew e-texts with non-commercial or share-alike grants',
    licence: 'CC-BY-NC-4.0',
    credit: 'Sefaria, Hebrew Wikisource, Dan Be’eri and the contributors named per edition.',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'Tier B only; excluded from store builds. Respect each individual edition licence.',
    ],
    build: _hqEdition,
  ),
  Collection(
    id: 'hq-hebrew',
    title: 'Medieval Hebrew and Aramaic e-texts',
    about: 'Commentaries on the Guide for the Perplexed, Sefer Yetzirah, Jewish law and mysticism',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Sefaria and the individual contributors named in each edition.',
    source: 'https://www.sefaria.org',
    notes: const ['Zohar Chadash and Tikkunei Zohar are primarily Aramaic, with Hebrew passages.'],
    build: _hqEdition,
  ),
  Collection(
    id: 'hadith',
    title: 'Hadith: the nine books (unvocalized Arabic)',
    about:
        'The Six Books plus Muwatta Malik, Musnad Ahmad ibn Hanbal and Sunan al-Darimi in '
        'unvocalized Arabic, from Open-Hadith-Data',
    licence: 'LicenseRef-ODbL-1.0',
    credit:
        'Open-Hadith-Data Project (mhashim6), https://github.com/mhashim6/Open-Hadith-Data, '
        'ODbL 1.0 / DbCL 1.0; original CSV from IslamWare via ceefour/hadith-islamware; '
        'Arabic hadith texts are public domain',
    source: 'https://github.com/mhashim6/Open-Hadith-Data',
    notes: const [
      'Database licence ODbL 1.0 with DbCL 1.0 contents: download-only and share-alike; omitted from store builds.',
      'Arabic hadith texts are public domain; these are the clean unvocalized CSVs, one passage per hadith.',
      'The same upstream project also has vocalized texts with commentary; those are not mirrored here.',
    ],
    build: _hadith,
  ),
  Collection(
    id: 'scta',
    title: 'SCTA: scholastic commentaries',
    about:
        'Scholastic commentaries, questions and treatises in Latin, Spanish and German from the Scholastic Commentaries '
        'and Texts Archive (SCTA)',
    licence: 'CC-BY-NC-SA-4.0',
    licenceSummary: 'Public domain, CC BY, CC BY-SA or CC BY-NC-SA by selection',
    credit: 'Scholastic Commentaries and Texts Archive (SCTA), https://scta.info, CC BY-NC-SA 4.0',
    source: 'https://scta.info',
    notes: const [
      'Each selection uses a verified TEI snapshot. Partial editions list the included and total component counts.',
      'Summa Halensis is held back until its older CC BY-NC-ND 3.0 file notice is settled against '
          'the corpus CC BY-NC-SA 4.0 notice.',
      'The text is the SCTA reading text; earlier transcription and OCR errors may remain.',
    ],
    build: (info, work, fetch) async {
      final source = await _verifiedWitness(work, fetch);
      info.revision = work.place.split('|')[1];
      return importScta(source, info);
    },
  ),
  Collection(
    id: 'speculative-philosophy-a',
    title: 'Speculative Philosophy & Theology (Public Domain)',
    about:
        'Public-domain parallel witnesses of Maimonides, Philo, Pseudo-Dionysius, Origen, Leibniz, Ibn Sīnā, Ibn Ṭufayl and Ibn Rushd (Tier A).',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Project Gutenberg, Bibliothek der Kirchenväter and Ad Fontes Library; individual public-domain editions and translators named per work.',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'Each edition is hash-verified against its pinned snapshot in cstr/crispfolio-sources.',
    ],
    build: _speculativeWitness,
  ),
  Collection(
    id: 'speculative-philosophy-b',
    title: 'Speculative Philosophy & Theology (Open Licences)',
    about:
        'CC BY-SA and CC BY-NC-SA parallel witnesses of Plotinus (Kiefer 1905), Kant (BBAW Latin–German), and Ibn Rushd (Tier B).',
    licence: 'CC-BY-NC-SA-4.0',
    licenceSummary: 'CC BY-SA 4.0 or CC BY-NC-SA 4.0 by edition',
    credit:
        'Open Greek and Latin (Leipzig), BBAW Digitale Kant-Edition, Arabic Wikisource and OpenITI; individual edition licences retained verbatim.',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
    notes: const [
      'Optional Tier B downloads under CC BY-SA 4.0 or CC BY-NC-SA 4.0; omitted from store builds.',
      'Each edition is hash-verified against its pinned snapshot in cstr/crispfolio-sources.',
    ],
    build: _speculativeWitness,
  ),
];
