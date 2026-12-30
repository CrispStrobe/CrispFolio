import 'dart:async';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import '../pages/medieval_sources_page.dart'
    show MedievalReading, medievalReadings;
import '../words/words.dart';
import 'catalogue_cache.dart';
import 'shelf.dart';

/// Collections whose files this platform can fetch.
final List<Collection> collectionsHere = [
  if (kIsWeb && _readerRevision.isNotEmpty) datasetEtextCollection,
  for (final c in collections)
    if (!kIsWeb || c.inBrowsers) c,
];

// The Pages build emits one compressed reader index instead of requiring a
// separate deferred module download for every collection. Native/dev builds
// keep the generated collection readers as a fallback.
const _readerRevision = String.fromEnvironment('GIT_HASH_FULL');
const _datasetRevision = String.fromEnvironment('DATASET_REVISION');
Map<String, List<Work>>? _webWorks;
Future<Map<String, List<Work>>>? _loadingWebWorks;

Future<Map<String, List<Work>>> _loadWebWorks() async {
  final data = await rootBundle.load('reader-index.tsv.gz');
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final lines = const LineSplitter().convert(
    utf8.decode(GZipDecoder().decodeBytes(bytes)),
  );
  if (lines.isEmpty ||
      lines.first !=
          'crispfolio-reader-index-v2\t$_readerRevision\t$_datasetRevision') {
    throw const FormatException('Different reader index revision');
  }
  final result = <String, List<Work>>{};
  for (final line in lines.skip(1)) {
    final tab = line.indexOf('\t');
    if (tab < 1) throw const FormatException('Incomplete reader index');
    (result[line.substring(0, tab)] ??= []).add(Work(line.substring(tab + 1)));
  }
  return {
    for (final entry in result.entries)
      entry.key: List<Work>.unmodifiable(entry.value),
  };
}

/// Register the same current index for collection browsing and stable ID lookups.
void initializeWebReaderIndex() {
  if (kIsWeb && _readerRevision.isNotEmpty) {
    setReaderIndexLoader(_readWebWorks);
  }
}

Future<List<Work>?> _readWebWorks(String id) async {
  try {
    final rows = _webWorks ??= await (_loadingWebWorks ??= _loadWebWorks());
    return rows[id] ?? (id == datasetEtextCollection.id ? const <Work>[] : null);
  } catch (_) {
    // Older/offline assets may use deferred modules, but the additional dataset
    // must remain explicitly unavailable rather than looking like an empty corpus.
    if (id == datasetEtextCollection.id) rethrow;
    return null;
  } finally {
    _loadingWebWorks = null;
  }
}

Future<List<Work>> readCollectionWorks(Collection collection) => worksOf(collection);

/// A page-local snapshot. Keep successful indexes (including empty ones)
/// during a retry, but never share partial results with the global corpus.
class SourceIndexes {
  SourceIndexes._(this._entries, this._forStore, this._read);

  final Map<Collection, List<Work>?> _entries;
  final bool _forStore;
  final Future<List<Work>> Function(Collection) _read;

  late final available = [
    for (final entry in _entries.entries)
      if (entry.value case final works? when works.isNotEmpty)
        (entry.key, works),
  ];
  late final missing = [
    for (final e in _entries.entries)
      if (e.value == null) e.key,
  ];

  static Future<SourceIndexes> load(
    Iterable<Collection> sources, {
    required bool forStore,
    Future<List<Work>> Function(Collection) read = readCollectionWorks,
  }) => SourceIndexes._(
    {for (final c in sources) c: null},
    forStore,
    read,
  ).retry();

  Future<SourceIndexes> retry() async {
    final entries = Map.of(_entries);
    final admitted = <String, bool>{};
    bool allows(String licence) => admitted.putIfAbsent(
      licence,
      () => Licence.parse(licence).availableInCorpus(forStore: _forStore),
    );
    await Future.wait(
      missing.map((c) async {
        final List<Work> works;
        try {
          works = await _read(c);
        } on Object {
          // Deferred libraries on the web may throw an Error while offline.
          return;
        }
        entries[c] = [
          for (final w in works)
            if (allows(w.licence ?? c.licence)) w,
        ];
      }),
    );
    return SourceIndexes._(entries, _forStore, _read);
  }

  final _search = <Collection, WorkSearchIndex>{};

  Iterable<Work> search(Collection source, List<Work> works, String query) {
    if (query.trim().isEmpty) return works;
    return (_search[source] ??= WorkSearchIndex(works)).search(query);
  }

  /// Browsing authors should not trigger another download of missing indexes.
  late final partialCorpus = corpusOf([
    for (final e in catalogue)
      if (const {'bible', 'plain'}.contains(cachedEntryInfo(e).references) &&
          cachedEntryInfo(e).licence.availableInCorpus(forStore: _forStore))
        CorpusText.single(e),
    for (final (source, works) in available)
      for (final work in works) CorpusText.of(source, work),
  ]);
}

typedef CorpusWork = WorkGroup<CorpusText>;

/// By whether only texts for the store are in it. What is loaded is kept, not its future: one from
/// an earlier widget test never completes in the next.
final _made = <bool, Corpus<CorpusText>>{};

/// Facsimiles that open at a work, by the id that they have in the corpus.
final _scans = <String, MedievalReading>{};

final _making = <bool, Future<Corpus<CorpusText>>>{};

/// Every text that can be downloaded here, by author, work and language. It is
/// made once, when somebody first asks: the lists of the collections are long.
Future<Corpus<CorpusText>> corpusFor(Shelf shelf) async {
  final forStore = storeBuild || shelf.forStore;
  if (_made[forStore] case final corpus?) return corpus;
  try {
    return await (_making[forStore] ??= () async {
      final (texts, readings) = await (
        corpusTexts(collectionsHere, read: readCollectionWorks),
        medievalReadings(),
      ).wait;
      _scans.addAll({for (final r in readings) r.info.id: r});
      return _made[forStore] = corpusOf([
        for (final t in [
          ...texts,
          for (final r in readings) CorpusText.scan(r.info),
        ])
          if (t.licence.availableInCorpus(forStore: forStore)) t,
      ]);
    }());
  } finally {
    // After a failure, such as a lost connection, the next one tries again.
    unawaited(_making.remove(forStore));
  }
}

/// The work that [info] is a text of, with all its texts, or null.
Future<CorpusWork?> workWith(Shelf shelf, PackInfo info) async =>
    (await corpusFor(shelf)).workOf(factsOf(info));

List<PackInfo>? _localCorpusPacks;
Corpus<PackInfo>? _localCorpus;

/// The books on this device of the work that [info] is a book of, in order, if
/// books are texts of their own: `Lingua Latina V` to `X`.
({String title, List<String> ids})? booksHere(Shelf shelf, PackInfo info) {
  // The corpus is made of all texts here, so first a look at the title alone.
  if (workPartOf(info.title) == null) return null;
  final packs = shelf.packs;
  final corpus = identical(_localCorpusPacks, packs) && _localCorpus != null
      ? _localCorpus!
      : (_localCorpus = Corpus.of(
          (_localCorpusPacks = packs).where(
            (p) => const {'bible', 'plain'}.contains(p.references),
          ),
          factsOf,
        ));
  final work = corpus.workOf(factsOf(info));
  if (work == null || work.partOf(info.id) == null) return null;
  final dash = info.language.indexOf('-');
  final language = dash < 0 ? info.language : info.language.substring(0, dash);
  final ids = [
    for (final p in work.variants)
      if ((p.language.contains('-')
                  ? p.language.split('-').first
                  : p.language) ==
              language &&
          work.partOf(p.id) != null)
        p.id,
  ];
  return ids.length < 2 ? null : (title: trTitle(work.title), ids: ids);
}

/// A direct link to a standalone reading needs no deferred collection indexes.
/// Keep the same reading types and distribution checks as [corpusFor]. The
/// shared lookup also contains hadith entries outside the standalone list.
CorpusText? standaloneReading(Shelf shelf, String id) {
  final hit = catalogueLookup()[id];
  if (hit == null ||
      !catalogue.contains(hit.entry) ||
      !const {'bible', 'plain'}.contains(hit.info.references) ||
      !hit.info.licence.availableInCorpus(
        forStore: storeBuild || shelf.forStore,
      )) {
    return null;
  }
  return CorpusText.single(hit.entry);
}

/// What is known of the text with [id], which is not installed: its work and,
/// if it can be downloaded, the text. An id with the numbers of a work tells
/// that much even where nobody offers the edition.
Future<(CorpusWork, CorpusText?)?> knownText(Shelf shelf, String id) async {
  final work = (await corpusFor(shelf)).workOf((
    id: id,
    author: null,
    title: '',
    language: '',
    references: 'plain',
    book: null,
  ));
  return work == null
      ? null
      : (work, work.variants.where((t) => t.id == id && !t.isScan).firstOrNull);
}

extension ShownWork on CorpusWork {
  String get shownTitle => switch (book) {
    final book? => bookName(book, language: appLanguage),
    null =>
      title == bibleAuthor || title == quranAuthor
          ? shownAuthor(title)
          : trTitle(title),
  };

  /// The next book of the edition that [id] is a book of, if books are texts of their own.
  CorpusText? after(String id) {
    final part = partOf(id);
    return booksWith(id)
        .where((t) => WorkGroup.compareParts(partOf(t.id)!, part!) > 0)
        .firstOrNull;
  }

  /// Its languages in the order of use: those that the reader reads first, and
  /// [last], which is that of the text on the page, at the end.
  List<LanguageGroup<CorpusText>> languagesFor(Shelf shelf, {String? last}) {
    // Who has chosen a language for the app wants that one before all.
    final reads = [
      if (shelf.language != null) shelf.activeLanguage,
      ...shelf.readers,
      shelf.activeLanguage,
    ];
    int rank(String language) {
      if (language == last) return 100;
      final at = reads.indexOf(language);
      return at < 0 ? 50 : at;
    }

    final ranked = [
      for (final (i, l) in languages.indexed) (rank(l.language), i, l),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final r in ranked) r.$3];
  }
}

/// `Bernadotte Perrin`, `Gerard of Cremona (attributed)`, `Translator unknown`.
String shownTranslator(String? translator) => translator == null
    ? tr('No translator named')
    : translator == unknownTranslator
    ? tr('Translator unknown')
    : translator
          .replaceAll(attributedTranslator, ' (${tr('attributed')})')
          .replaceAll(' and others', ' ${tr('and others')}');

/// `Bible` and `Qur'an` have names of their own in each language; the names of
/// authors stay. Texts of unknown authors have an empty one.
String shownAuthor(String author) => switch (author) {
  '' => tr('Without an author'),
  bibleAuthor => tr('Bible'),
  quranAuthor => tr("Qur'an"),
  'Anonymous' => tr('Anonymous'),
  'Various authors' => tr('Various authors'),
  _ => author,
};

extension ShownText on CorpusText {
  /// Whether a volume of Migne has the numbers of its columns. The whole Greek volumes of clement315 have none.
  bool get hasColumns => work?.place.startsWith('gh:') != true;

  /// The facsimile, for a text that [isScan].
  MedievalReading? get facsimile => _scans[id];

  /// Where it comes from.
  String get shownSource => switch (collection) {
    final c? when c.id == 'medieval-ocr' =>
      '${trMessage(c.title)} · ${info.source.split('/').last}',
    final c? => trMessage(c.title),
    null when isScan => tr('Facsimiles'),
    null => tr('Catalogue'),
  };

  /// What tells it from other texts of the same work and language.
  String get shownVariant => info.shownEdition ?? info.shownTitle;
}
