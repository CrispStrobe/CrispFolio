import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'anthology.dart';
import 'athenaeus.dart';
import 'aristotle.dart';
import 'ben_yehuda.dart';
import 'catalogue.dart';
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
import 'loader.dart';
import 'mended.dart';
import 'mgh.dart';
import 'migne.dart';
import 'migne_greek.dart';
import 'ocr.dart';
import 'persian.dart';
import 'plato.dart';
import 'report.dart';
import 'scta.dart';
import 'paged_tei.dart';
import 'sefaria.dart';
import 'tei.dart';
import 'translators.dart';
import 'treebanks.dart';
import 'vetera_novis.dart';
import 'web_texts.dart';
import 'works/arabic_vocalized.g.dart' as vocalized;
import 'works/hadith.g.dart' as hadith;
import 'works/mishnah_commentaries.g.dart' as on_mishnah;
import 'works/talmud_commentaries.g.dart' as on_talmud;
import 'works/yerushalmi_commentaries.g.dart' as on_jerusalem;
import 'works/talmud_novellae.g.dart' as more_on_talmud;
import 'works/works.dart' as index;

/// A text of a collection, as a line of the index describes it.
/// `tool/generate_works.py` makes the index.
class Work {
  Work(this.row) : _cells = row.split('\t');

  final String row;
  final List<String> _cells;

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
                note == _oneScriptNote && (work.credit?.contains('CLLG') ?? false)
                    ? _greekReadNote
                    : note,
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
            'wroot-bonaventure',
            'scta',
            'arabic-vocalized',
            'historical-arabic-judaica',
            'tafsir',
            'quran-studies',
          }.contains(id)
          ? [...notes, ?work.description]
          : [...notes, if (_isMended(work)) _mendedNote],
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
Future<List<Work>> worksOf(Collection collection) async => [
  for (final row in const LineSplitter().convert(await index.rowsOf(collection.id)))
    if (row.isNotEmpty) Work(row),
];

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
    final work = Work(row);
    if (include == null || include(work.id)) yield collection.entry(work);
  }
}

/// Direct downloads use the same tickets as the collections. Callers must
/// apply the licence filter to each edition before presenting any offers.
final hadithEditions = List<CatalogueEntry>.unmodifiable([
  ..._sourceEntries('arabic-vocalized', vocalized.rows, include: isVocalizedHadith),
  ..._sourceEntries('hadith', hadith.rows),
]);

/// The commentaries of the collections that [explains] says are on [text].
List<CatalogueEntry> commentariesOn(PackInfo text) {
  final base = basePackId(text.id);
  return [
    for (final (id, rows) in [
      if (base == 'mishnah') ('mishnah-commentaries', on_mishnah.rows),
      if (base.startsWith('sefaria.yerushalmi.')) ('yerushalmi-commentaries', on_jerusalem.rows),
      if (base.startsWith('sefaria.bavli.')) ...const [
        ('talmud-commentaries', on_talmud.rows),
        ('talmud-novellae', more_on_talmud.rows),
      ],
    ])
      if (collections.firstWhere((c) => c.id == id) case final collection)
        for (final row in const LineSplitter().convert(rows))
          if (row.isNotEmpty)
            if (collection.entry(Work(row)) case final entry when explains(entry.info(), text))
              entry,
  ];
}

/// The entry that [CatalogueEntry.ticket] stands for.
CatalogueEntry entryOf(String ticket) {
  final tab = ticket.indexOf('\t');
  if (tab < 0) return catalogue.firstWhere((e) => e.info().id == ticket);
  return collections
      .firstWhere((c) => c.id == ticket.substring(0, tab))
      .entry(Work(ticket.substring(tab + 1)));
}

/// The entry of the catalogue or of a collection that gives the pack [id].
Future<CatalogueEntry?> findEntry(String id) async {
  final single = catalogue.where((e) => e.info().id == id).firstOrNull;
  if (single != null) return single;
  for (final c in collections) {
    final work = (await worksOf(c)).where((w) => w.id == id).firstOrNull;
    if (work != null) return c.entry(work);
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
  final sign = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  String plain(String s) => ' ${fold(s, 'la').replaceAll(sign, ' ')}';
  final words = [
    for (final w in plain(query).split(' '))
      if (w.isNotEmpty) ' $w',
  ];
  return works.where((w) {
    final all = plain('${w.author ?? ''} ${w.title} ${w.edition ?? ''} ${w.id}');
    if (words.every(all.contains)) return true;
    final translator = translatorOf(
      id: w.id,
      language: w.language,
      title: w.title,
      edition: w.edition,
      credit: w.credit,
    );
    if (translator != null && words.every('$all${plain(translator)}'.contains)) return true;
    if (!w.id.startsWith('alcorpus-') || w.credit == null) return false;
    final credits = plain(w.credit!);
    return words.every((word) => all.contains(word) || credits.contains(word));
  });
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
      if (work.id.startsWith('tlg0008.tlg001.')) return importAthenaeus(source, info);
      return importTei(source, info, cited: true);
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
    'The program that read the scan knew the letters of only one language: the Latin ones, or in volumes 41 to 43 the Greek ones. The columns in the other language were illegible and are left out; its words within the legible columns are wrong.';

/// Instead of [_oneScriptNote], of a volume whose Greek `tool/read_greek.py` read from the pictures of the scan.
const _greekReadNote =
    'The Greek columns were read from the pictures of the scan by a model for printed polytonic Greek (CLLG). The Latin columns are left out here; they are a text of their own.';

/// The same for later ones: Migne read column by column, with the letters A to D (of the Patrologia Graeca the legible
/// columns of the volumes that `clement315` does not have), and Cusanus with abbreviations written out.
const _scannedPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/427bca8d025ac62a22b736523ddac4ee9fc695c8/packs';

Uri _mirrored(String place) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
  '7440b7ea4558fa940815a134eae2671ed7df4e11/$place',
);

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
  if (work.id.startsWith('medieval-tei.leipzig-') || work.id.startsWith('medieval-tei.berlin-')) {
    return importTei(await _verifiedWitness(work, fetch), info);
  }
  final revision = work.id.startsWith('medieval-tei') ? _medievalTeiCommit : _medievalCommit;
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
const _catalogCommit = '7440b7ea4558fa940815a134eae2671ed7df4e11';
Uri _catalog(String place) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$_catalogCommit/$place',
);

Future<ImportResult> _idealismEdition(PackInfo info, Work work, Loader fetch) async =>
    importPaged(await fetch(_catalog(work.place)), info);

Future<ImportResult> _greekEdition(PackInfo info, Work work, Loader fetch) async =>
    importGreekEdition(await fetch(_catalog(work.place)), info);

Future<ImportResult> _sefariaWork(PackInfo info, Work work, Loader fetch) async =>
    importSefaria(await fetch(_catalog(work.place)), info);

/// Where the Church Fathers in English are, as tool/fathers_tei.py makes them.
const _fathersCommit = '4a701d2e73bade7de82eb7f96dc2437e05d3f60a';

/// Where the older translations are, as tool/early_tei.py makes them.
const _earlyCommit = '0413d676b0af4fae0eb3368f0ed01cd016fb62a5';

/// Inscriptions of Aphrodisias deposit mirrored in cstr/crispfolio-sources.
const _aphrodisiasCommit = '2bad8847665253b6f98a8196359650604e5768e8';

String _aphrodisiasRef(String filename) {
  final match = RegExp(r'^iAph(\d{2})(\d+)\.xml$').firstMatch(filename)!;
  return '${int.parse(match[1]!)}.${int.parse(match[2]!)}';
}

/// Where the translations from Wikisource are, as tool/wikisource_tei.py makes them.
const _wikisourceCommit = '796a786921ee2cb6b55fd770e817606bccf7ab8a';

/// Where the French translations from Wikisource are.
const _wikisourceFrenchCommit = '7440b7ea4558fa940815a134eae2671ed7df4e11';

// Pointed Sefaria editions and historical witnesses share a verified snapshot.
const _historicalCorpusCommit = 'd11db1a9ffda71abe68f26daa5afb88e03022364';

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
Future<ImportResult> _sefariaNovellae(PackInfo info, Work work, Loader fetch) async {
  final {'': source!, 'Talmud': talmud} = {'Talmud': null, ...await _sefariaParts(work, fetch)};
  return talmud == null
      ? importSefaria(source, info)
      : importTalmudCommentary(source, talmud, info);
}

/// A file for each treatise, `Repentance=path`.
Future<ImportResult> _sefariaTreatises(PackInfo info, Work work, Loader fetch) async =>
    importMishnah(await _sefariaParts(work, fetch), info);

/// One file, `=path`, or one for each part, `Berakhot=path`.
Future<ImportResult> _sefariaLibrary(PackInfo info, Work work, Loader fetch) async =>
    switch (await _sefariaParts(work, fetch)) {
      {'': final source} => importSefaria(source, info),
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

Future<ImportResult> _germanThought(PackInfo info, Work work, Loader fetch) async =>
    work.place.endsWith('.xml')
    ? importTei(await fetch(_catalog(work.place)), info, cited: true, headingsAbove: true)
    : work.place.contains('/schleiermacher-ocr/') ||
          work.place.contains('/schleiermacher-ocr-clean/')
    ? importOcr(await fetch(_catalog(work.place)), info)
    : importGutenberg(await fetch(_catalog(work.place)), info);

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
      at: 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/066d5d9515562025b5a72de3976db9941b8fbd29/packs',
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
    build: _philosophy,
  ),
  Collection(
    id: 'german-thought',
    title: 'German thought, poetry and Middle High German',
    about:
        'German philosophy, poetry and theology: Kant, Schopenhauer, Nietzsche, Hartmann, Eucken, '
        'Fechner, Wundt, Leibniz, Fichte, Schelling, Hegel, Herder, Schiller, Pufendorf, Dannhauer, '
        'Bullinger, Brenz, Treviranus, Bucer, Selnecker, Hesshus, Goethe, Heine, Droste-Hülshoff, '
        'Hölderlin, Mörike, Klopstock, Rückert, Storm, Fontane, Lessing, Marcus Aurelius, Descartes, Spengler, Tagore, Kandinsky, Hippel, Blumenbach, Bugenhagen, Herbart, Natorp, Wundt, Breuer, Freud, Bleuler, Kraepelin, Wernicke, Lipps, Hanslick, Haeckel, Scheffler, Liebermann, Deri, Andreas-Salomé, Bölsche, Garve, Humboldt, Funke, Max Weber, Tönnies, Steinthal, Mendelssohn, Mach, Helmholtz, Wilhelm von Humboldt, Diesterweg, Crosner, Omar al Raschid Bey, Huxley, Bode, Marx, Engels, Campe, Guts Muths, Jahn, Eiselen, Olearius, Algermann, Egger, Cramer, Koch, Heinroth, Hug, Oest, Ideler, Cundisius, Tuckermann, Machiavelli, Gomperz, Neumann, Hauff, Feuerbach, Mathilde Weber, Marbach, Kirchner, Selnecker, Rathenau, Anton Ulrich, Rochholz, Busch, Soldan, Heppe, Gurlitt, Wurzer, Huhnhäuser, Fabricius, Sonnemann, Günther, Niviandts, Bunyan, Barmführ, Blumauer, Krier, Bremscheid, Lindworsky, Kemmerich, Zell, Schröder, Gall, Johannes Müller, Busoni, Hedwig Dohm, Helene Lange, Henriette Goldschmidt, Kepler, Seiler, Fabricius, Schönaich, Schmidt, Modestinus, Wengeroff, Buschan, Dannemann, Moritz, Knigge, Einstein, Schubart, Rolfes, Hasak, Daniel Hofmann, Lippmann, Gräbner, Bücher, Göhre, Wettstein-Adelt, Houben, Holitscher, Diesel, Grimm, Mogk, Volz, Wustmann, Saltarino, Carus, Max Simon, Faraday, Meyer, Steinhausen, Burckhardt, Haupt, Andree, Sybel, Spiess, Hertwig, Hirschfeld, Bloch, Lyon, Oldenbourg, Kotz, Schultze, Nansen, Pahl, Darwin, Bronn, Mathilde Mann, Hedin, Maeterlinck, Oppeln-Bronikowski, Lütkemann, Emil Fischer, Bergmann, Cohn-Wiener, Lotze, Hamann, '
        'Schleiermacher, Feuerbach, Strauß, Dilthey, Thomasius, Wolff, Lambert, Tetens, Spener, '
        'Arndt, Scriver, Abraham a Sancta Clara, Löhe, Lavater, Swedenborg, Haeckel, Simmel, '
        'Vischer, Humboldt, Fessler, Novalis, Angelus Silesius, Martin Luther and Middle High '
        'German songbooks',
    licence: 'CC-BY-NC-SA-4.0',
    credit:
        'Project Gutenberg e-texts (PG License retained verbatim), Deutsches Textarchiv TEI '
        'editions (CC BY-SA 4.0, CC BY-SA 3.0, CC BY-SA 2.0, CC BY 4.0, CC BY-NC 3.0 DE, CC0 1.0 or public domain), BBAW/TELOTA Kant-Edition '
        'Abt. I, Bd. 1 TEI (CC BY-NC-SA 4.0, Tier B), BBAW schleiermacher digital TEI '
        '(CC BY-SA 4.0, Tier B), German Wikisource TEI editions and Internet Archive OCR '
        'editions of Friedrich Schleiermacher (public-domain 19th-century editions, including '
        'the located Dialektik and Glaubenslehre editions); provenance and clearance per work',
    source:
        'https://www.gutenberg.org, https://www.deutschestextarchiv.de, '
        'https://github.com/telota/kant, https://schleiermacher-digital.de, '
        'https://de.wikisource.org and https://archive.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying texts and editions are public domain.',
      'Kant’s Kritik der reinen Vernunft is offered in its 1781 and 1787 editions, with his '
          'Kritik der Urteilskraft, Kritik der praktischen Vernunft, Religion innerhalb der Grenzen '
          'der bloßen Vernunft, the DTA first editions of the Allgemeine Naturgeschichte (1755) and '
          'Über Pädagogik (1803), and shorter essays.',
      'The Deutsches Textarchiv TEI files are kept verbatim with their DTA headers and '
          'attribution. The DTA asks to be named as the creator of the electronic version and '
          'states that pure plain-text versions are public domain; the TEI XML files are '
          'CC BY-SA 4.0, CC BY-SA 3.0, CC BY-SA 2.0, CC BY 4.0, CC BY-NC 3.0 DE, CC0 1.0 or public domain per work.',
      'Fourteen BBAW Kant-Edition TEI files from Abteilung I, Band 1 (11 works, including 3 '
          'German translations of Latin dissertations) are mirrored from github.com/telota/kant '
          'at commit 1ff6cc0 under CC BY-NC-SA 4.0. These are Tier B, download-only, and omitted '
          'from store builds; the separate editorial apparatus files are not mirrored.',
      'Forty-two BBAW schleiermacher digital TEI files — 22 lecture/transcript documents '
          '(Aesthetics, Ethics 1805/06, Practical Theology 1821/22, Christian Ethics, Church '
          'Statistics) and all 20 surviving Tageskalender years (1808–1811, 1817 travel report, '
          '1820–1834) — are mirrored verbatim from schleiermacher-digital.de under CC BY-SA 4.0. '
          'They are Tier B, share-alike, and omitted from store builds. Facsimile images are not '
          'mirrored: the Tageskalender facsimiles are separately CC BY-NC-SA 3.0.',
      'DTA first-edition TEI files for Fichte, Schelling, Hegel, Herder, Schiller and additional '
          'Kant works are separate witnesses alongside the complete editions in idealism-edition '
          'and Project Gutenberg.',
      'Bullinger’s Haußbuoch and Leibniz’s language essay are DTA works under CC BY-NC 3.0 DE '
          '(Tier B, non-commercial), kept as separate editions with attribution.',
      'The Novalis PG volume contains Hymnen an die Nacht and the short prose essay Die '
          'Christenheit oder Europa. No German prose fiction is included; Nietzsche’s Also sprach '
          'Zarathustra is included as DTA-classified philosophy in literary prose.',
      'Die alte Heidelberger Liederhandschrift is a complete German Wikisource transcription of '
          'Franz Pfeiffer’s 1844 edition of the Middle High German songbook Cod. Pal. germ. 357.',
      'The Codex Manesse selection contains 201 German Wikisource poem pages labelled '
          '“(Mit aufgelösten Abbreviaturen)”; a second Codex Manesse work adds 1,210 further '
          'expanded-letter poem pages marked “Mit aufgelösten Lettern” (1,411 distinct poems in '
          'total). It is not the whole manuscript.',
      'Thirty-three Friedrich Schleiermacher works are OCR of public-domain 19th-century editions '
          'from the Internet Archive, including the 1799 Reden, the Hermeneutik und Kritik from '
          'DTA, Monologen, Kurze Darstellung, Christliche Sitte, Praktische Theologie, Leben Jesu, '
          'Psychologie, Aesthetik, Lehre vom Staat, Erziehungslehre and other philosophical works. '
          'Seventeen keep raw OCR; sixteen added editions — all located Dialektik and '
          'Glaubenslehre editions, including the 1839 Jonas Dialektik, the 1903 Halpern '
          'Dialektik, the 1821/22 first Glaubenslehre, the 1828 Reutlingen reprint, the 1830/31 '
          'second edition (Bd. 1 only), the 1835/36 third, 1842/43 fourth, 1861 fifth, 1884 '
          'sixth and 1889 four-part editions, and the 1897 Hendel reprint — use a deterministic '
          'reading-layer cleanup (modern umlauts/long s, Fraktur hyphen normalisation, removal of '
          'page numbers and running headers). No OCR text is proofread and Fraktur errors remain.',
    ],
    build: _germanThought,
  ),
  Collection(
    id: 'early-modern-thought',
    title: 'Early modern philosophy and theology',
    about:
        'Montaigne, Descartes, Voltaire, La Rochefoucauld, Pascal, Calvin, Newman and Luther '
        'from Project Gutenberg, plus 3605 early modern English theology and philosophy works '
        'from EEBO-TCP (Hooker, Jewel, Andrewes, Perkins, Sibbes, Owen, Baxter, Bunyan, '
        'Rutherford, Calvin, Bullinger, Bèze, Du Moulin, Knox, Penn, Fox, Harding, Luther, '
        'Böhme, Bacon, Hobbes, Locke, Robert Leighton, Robert Rollock, Robert Southwell, '
        'Francis de Sales, Edward Pococke, Hugh Binning, Ignatius of Loyola, Jean Taffin, '
        'George Rust, John Trapp, Joseph Mede, Lewis Bayly, Juan de Valdés, Mary Cary, '
        'Meric Casaubon, Thomas More, Robert Barclay, Ralph Cudworth, Richard Gilpin, '
        'Pierre Viret, Pietro Martire Vermigli, Walter Marshall, William Dewsbury, Thomas Wilcox, '
        'Zacharias Ursinus, John Howes, Matthew Mead, Richard Gardiner, Richard James, '
        'Thomas Jekyll, John Floyd, John Gaule, Richard Cosin, Cipriano de Valera, '
        'William Lucy, Charles Stanley Derby, Daniel Whitby, Edward Knott, Edward Norris '
        'James Morice, James Owen, James Picton, Jean Gailhard, Joannes Fabricius and '
        'Heinrich Cornelius Agrippa von Nettesheim, Leonardus Lessius, Pierre Charron, '
        'Francis Boyle Shannon, Miguel de Luna, Anne Wyndham, Antonio Daza, Arthur Browne '
        'Reginald Scot, Richard Culmer, Robert Abbot, Robert Butterfield, Alexander '
        'Henderson, Edward Elton, William Morgan and many others), plus 21 additional public-domain '
        'Project Gutenberg editions of Bunyan, Donne, Butler, Barclay, Derham, James I, '
        'Frith, Campion, Carey, Doddridge, Duché, Berkeley, Hume, Spinoza, Hobbes and '
        'Adam Smith',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain texts and translations from Project Gutenberg (PG License retained '
        'verbatim) and EEBO-TCP TEI transcriptions from the Text Creation Partnership '
        '(CC0 1.0); provenance and clearance per work',
    source: 'https://www.gutenberg.org and https://github.com/textcreationpartnership',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying works and translations are public domain.',
      '3605 early modern English books come from EEBO-TCP (Text Creation Partnership) '
          'TEI P5 files under CC0 1.0. They were discovered through the Christian Open Library '
          'catalogue but fetched from the original Text Creation Partnership repositories; no '
          'OCL copy is mirrored. The TEI headers, old spelling and transcription errors remain; '
          'original page images are not mirrored.',
      'The collection mixes original-language texts (French, Latin, English) with English '
          'translations; each work states its source edition, tradition, subject and translator.',
      'All texts here are public domain or CC0 in the US and EU/UK; see '
          'cstr/crispfolio-sources/audit/early_modern_works.json.',
    ],
    build: _earlyModern,
  ),
  Collection(
    id: 'camena',
    title: 'CAMENA Neo-Latin texts',
    about:
        '1,508 Latin works from the CAMENA project (Heidelberg / Mannheim): poetry, history, '
        'politics, letters, dictionaries and handbooks of the 15th–18th centuries',
    licence: 'CC-BY-SA-4.0',
    credit:
        'CAMENA – Corpus Automatum Multiplex Electorum Neolatinitatis Auctorum, Heidelberg '
        'University and University of Mannheim; XML archive by Neven Jovanović; CC BY-SA 4.0',
    source: 'https://github.com/nevenjovanovic/camena-neolatinlit',
    notes: const [
      'Tier B (share-alike): downloadable only, omitted from store builds.',
      '1,508 substantive texts from 1,751 TEI P4 XML files; front/back/index fragments and '
          'files under 300 words are left out. Original spelling and transcription errors remain.',
      'The TEI P4 XML files are mirrored verbatim in cstr/crispfolio-sources; the source page '
          'images and the original CAMENA web interface are not mirrored. Attribution and '
          'share-alike terms from the repository LICENSE.md apply.',
    ],
    build: (info, work, fetch) async =>
        importTei(await fetch.xml(_catalog(work.place)), info, cited: true, headingsAbove: true),
  ),
  Collection(
    id: 'ittb',
    title: 'Index Thomisticus Treebank',
    about:
        'Annotated Latin of Thomas Aquinas: 26,977 sentences and 450,517 tokens from the '
        'Index Thomisticus Treebank, with lemmas, morphology, syntax and dependency heads',
    licence: 'CC-BY-NC-SA-3.0',
    credit:
        'Index Thomisticus Treebank, CIRCSE, Università Cattolica del Sacro Cuore (Marco '
        'Passarotti, Daniel Zeman, Berta González Saavedra, Flavio Massimiliano Cecchini); '
        'Universal Dependencies release r2.19; CC BY-NC-SA 3.0',
    source: 'https://github.com/UniversalDependencies/UD_Latin-ITTB',
    notes: const [
      'Tier B (non-commercial share-alike): download-only, omitted from store builds.',
      'Three official UD files: development and test sets (first 4,202 sentences of the Summa '
          'contra Gentiles) and the training set (remaining Summa contra Gentiles and the '
          'concordances of forma).',
      'Annotated treebank text, not a critical edition; UD conversion conventions and occasional '
          'annotation errors remain.',
      'All three CoNLL-U source files are mirrored verbatim in cstr/crispfolio-sources.',
    ],
    build: (info, work, fetch) async => importConllu(
      info,
      [await fetch(_catalog(work.place))],
      names: const ['ittb'],
      preserveSentIds: true,
    ),
  ),
  Collection(
    id: 'ud',
    title: 'Universal Dependencies: Latin and Greek treebanks',
    about:
        'Seven annotated treebanks from the Universal Dependencies r2.19 release: Perseus, '
        'PROIEL and late-antique Latin, Dante Latin, Perseus and PROIEL Greek, and PTNK New '
        'Testament Greek, with lemmas, morphology, syntax and dependency heads',
    licence: 'CC-BY-NC-SA-3.0',
    credit:
        'Universal Dependencies r2.19 (Perseus, PROIEL, LLCT, UDante and PTNK projects); '
        'individual work licences are CC BY-NC-SA 2.5/3.0 or CC BY-SA 4.0',
    source: 'https://github.com/UniversalDependencies',
    notes: const [
      'Tier B (non-commercial and/or share-alike): download-only, omitted from store builds.',
      'Seven official UD r2.19 treebanks; all files preserve lemmas, part of speech, morphology, '
          'syntax and dependency heads, with the release annotation conventions.',
      'Classical and late-antique literary texts; the CoNLL-U files are mirrored verbatim in '
          'cstr/crispfolio-sources under ud/<repository>/<file>.',
    ],
    build: (info, work, fetch) async {
      final parts = work.place.split('|');
      final repo = parts[0];
      final files = parts[2].split(',');
      final texts = await fetch.all([for (final file in files) _catalog('ud/$repo/$file')]);
      return importConllu(
        info,
        texts,
        names: [for (final file in files) file.split('-ud-').last.replaceAll('.conllu', '')],
      );
    },
  ),
  Collection(
    id: 'classical-history',
    title: 'Greek and Roman history in English',
    about:
        'Public-domain English translations of Josephus, Ammianus Marcellinus, Polybius, '
        'Strabo, Livy and Tacitus from Project Gutenberg',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Project Gutenberg e-texts, with translations by William Whiston, C. D. Yonge, '
        'Evelyn S. Shuckburgh, H. C. Hamilton and W. Falconer, Daniel Spillan, Cyrus R. '
        'Edmonds and Thomas Gordon; PG License retained verbatim',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with the Project Gutenberg License; the '
          'underlying translations are public domain in the US and EU/UK (translators died '
          'before 1956; editions appeared before 1931).',
      'The 14 texts are mirrored in cstr/crispfolio-sources; see '
          'audit/classical_history_works.json.',
    ],
    build: (info, work, fetch) async => importGutenberg(await fetch(_catalog(work.place)), info),
  ),
  Collection(
    id: 'christian-commentaries',
    title: 'Biblical commentaries and expositions',
    about:
        'Public-domain English expositions of Scripture: 116 works — Expositor’s Bible volumes, '
        'classic commentaries and biblical-history studies by Dods, Blaikie, Chadwick, Findlay, '
        'Farrar, Bennett, Ball, Cox, Denney, Edwards, Gibson, Burton, Gore, Alexander, Maclaren, '
        'Horton, Kellogg, Maclear, Maurice, Meyer, Milligan, Moule, Plummer, Rainy, Skinner, '
        'George Adam Smith, Stokes, Watson, Lightfoot, Newton, Tyndale, Wellhausen, Spurgeon, '
        'MacRory, Mackintosh, Luther, Machen, Barton, Cheyne, Conway, Cowles, Oesterley, '
        'Hurlbut, Hodges, Gordon, Pullan, Robertson, Maunder, Pinches, George Smith, Stanton, '
        'Hudson Taylor, Bacon, A. L. O. E., Gaebelein, Johns, Tweedie, Macduff, Lyman Abbott, '
        'Thomas Pelham Dale, John Boys, Andrew Harper, George Foot Moore, Louis Ginzberg, '
        'Robert Cleaver Chapman, S. Baring-Gould, Sylvester Bliss, Walter Richard Cassels, '
        'John Edgar McFadyen, Isaac Landman and William E. Barton',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain English biblical commentaries from Project Gutenberg (PG License '
        'retained verbatim); provenance and clearance per work',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying commentaries are public domain in the US and EU/UK (authors died before '
          '1956; selected editions appeared before 1931).',
      'The collection is chiefly the Expositor’s Bible series (1880s–1900s), with additional '
          'commentaries and expositions by Andrew Harper, George Foot Moore, Louis Ginzberg, Robert '
          'Cleaver Chapman, S. Baring-Gould, Sylvester Bliss, John Edgar McFadyen, Isaac Landman '
          'and William E. Barton.',
      'The commentary text is historical exposition, not a modern critical edition; references '
          'and notes are those of the printed PG source editions.',
      'See cstr/crispfolio-sources/audit/commentary_works.json.',
    ],
    build: _philosophy,
  ),
  Collection(
    id: 'christian-sermons',
    title: 'Christian sermons and addresses',
    about:
        'Public-domain English sermons and addresses: 150 works from Project Gutenberg by '
        'Charles Kingsley, C. H. Spurgeon, D. L. Moody, Alexander Whyte, George MacDonald, '
        'John Henry Newman, J. B. Lightfoot, Isaac Barrow, Hugh Latimer, Martin Luther, '
        'John Wesley, Richard Hurd, W. G. T. Shedd, Phillips Brooks, Thomas Arnold, Joseph '
        'Butler, John Keble, J. H. Jowett, Hugh Binning, John Bunyan, George Whitefield, '
        'Henry Drummond, Henry Van Dyke, Henry Ward Beecher, Henry Alford, Edward Hoare, '
        'C. J. Vaughan, S. Baring-Gould, T. De Witt Talmage, Thomas Guthrie, Theodore Parker, '
        'Aelfric, the Paulist Fathers, Francis Asbury Baker, Frederick Temple, George Jackson, '
        'Henry Wace, J. Wilbur Chapman, James Stalker, John Percival, John William Burgon, '
        'Robert Hugh Benson, Andrew Snape, Daniel Defoe, E. H. Chapin, Francis Greenwood '
        'Peabody, Francis J. Grimké, Henry Benjamin Whipple, Isaac Watts, James Baldwin '
        'Brown, James Slade, James Walker, John Brown, John Stoughton, John Tulloch, Lyman '
        'Hotchkiss Atwater, Mark Hopkins, Minot J. Savage, Nathan Perkins, Newell Dwight '
        'Hillis, Robert Cushman, Robert Louis Stevenson, William Bengo\' Collyer, William '
        'Dealtry, William Jennings Bryan, William Morley Punshon, William Osler, William Penn, '
        'H. J. Wilmot-Buxton, Arthur F. Winnington Ingram, Charles Beard, Frederic Rowland '
        'Marvin, Charles Edward Jefferson, Charles Reynolds Brown, Daniel Alexander Payne, '
        'Edward Meyrick Goulburn, Francis Aidan Gasquet, H. C. Beeching, John Codman, John '
        'Bovee Dods, Joseph Holden Pott, Norman Maclean, Philip H. Wicksteed, Ezra S. Gannett, '
        'C. A. Bartol, William Henry Furness, George Tybout Purves, Joseph F. Smith, Mary Baker '
        'Eddy, B. H. Roberts, Booker T. Washington, Albert Parker Fitch, Emilius Bayley, John '
        'Philip Newman and Richard De Courcy',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain English sermons and addresses from Project Gutenberg (PG License '
        'retained verbatim); provenance and clearance per work',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying sermons and addresses are public domain in the US and EU/UK (authors, '
          'translators and editors died before 1956; selected editions appeared before 1931).',
      'The collection spans Anglican, Puritan, Presbyterian, Methodist, Lutheran, Reformed, '
          'Baptist and Congregational preaching from the sixteenth to the early twentieth '
          'century.',
      'The sermon text is historical, not a modern critical edition; introductions, notes and '
          'references are those of the printed PG source editions.',
      'See cstr/crispfolio-sources/audit/sermon_works.json.',
    ],
    build: _philosophy,
  ),
  Collection(
    id: 'christian-theology',
    title: 'Christian theology and devotion',
    about:
        'Public-domain Christian theology, devotion and church history: 184 Project Gutenberg '
        'works by cleared authors including B. H. Roberts, Charles Henry Mackintosh, Daniel '
        'Defoe, Edward Hoare, Henry Drummond, John Wesley, Mary Baker Eddy, S. Baring-Gould, '
        'Walter Richard Cassels, Booker T. Washington, Charles Kingsley, Francis Aidan Gasquet, '
        'Jesse Lyman Hurlbut, John Stoughton and John Henry Newman',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain Christian theology and devotion from Project Gutenberg (PG License '
        'retained verbatim); provenance and clearance per work',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying works are public domain in the US and EU/UK (authors died before 1956; '
          'selected editions appeared before 1931).',
      'Works were discovered through the Christian Open Library catalogue but fetched from '
          'Project Gutenberg; no OCL files or catalogue rows are mirrored.',
      'Authors were restricted to authors already verified in existing CrispFolio PG '
          'snapshots; each PG header was checked and any translator, editor or contributor '
          'credit had to name a person with a verified death date of 1955 or earlier.',
      'See cstr/crispfolio-sources/audit/theology_works.json.',
    ],
    build: _philosophy,
  ),
  Collection(
    id: 'philosophy-gutenberg',
    title: 'Philosophy and moral thought from Project Gutenberg',
    about:
        'Public-domain philosophy, moral and political thought: 30 Project Gutenberg works by '
        'Francis Bacon, George Berkeley, René Descartes, Richard Hurd, David Hume, John Locke, '
        'John Stuart Mill, Adam Smith, Thomas Hobbes, Voltaire, Robert Louis Stevenson, '
        'John Brown and Charles Kingsley',
    licence: 'LicenseRef-Public-Domain',
    credit:
        'Public-domain philosophy and moral thought from Project Gutenberg (PG License retained '
        'verbatim); provenance and clearance per work',
    source: 'https://www.gutenberg.org',
    notes: const [
      'Project Gutenberg e-texts are kept verbatim with their Project Gutenberg License; the '
          'underlying works and translations are public domain in the US and EU/UK (authors died '
          'before 1956; selected editions appeared before 1931).',
      'Works were discovered through the Christian Open Library catalogue but fetched from '
          'Project Gutenberg; no OCL files or catalogue rows are mirrored.',
      'Authors were restricted to authors already verified in existing CrispFolio PG snapshots; '
          'editor, translator and contributor credits were accepted only for named people with a '
          'verified death date of 1955 or earlier. Duplicate Mill editions were skipped.',
      'See cstr/crispfolio-sources/audit/philosophy_gutenberg_works.json.',
    ],
    build: _philosophy,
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
      'Line milestones are exact for the Greek printed lines and approximate for translations. '
          'For morphology or lemmata, add the matching GLAUx or Perseus edition as an aid.',
    ],
    build: _aristotle,
  ),
  Collection(
    id: 'perseus-greek',
    title: 'Perseus: Greek',
    about: 'Greek authors from Homer to late antiquity, many with an English translation',
    licence: 'CC-BY-SA-4.0',
    credit: _perseus,
    source: 'https://github.com/PerseusDL/canonical-greekLit',
    build: _cts('PerseusDL/canonical-greekLit/7d430e754771db61a4ae6dc3e79965bf937623e9'),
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
    notes: const ['The analysis was made by a program, unless the edition names a treebank.'],
    build: (info, work, fetch) async => importGlaux(
      await fetch(
        raw(
          'alekkeersmaekers/glaux/b077d8f6ff429a5c7245954bc16bb7d1d7948823/xml/${work.place}.xml',
        ),
      ),
      info,
    ),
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
        'and clement315’s CC BY 4.0 Greek text, with the Latin of most volumes',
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
    build: (info, work, fetch) async => importLacusCurtius(
      await _pages(
        work.language == 'grc'
            ? 'cltk/greek_text_lacus_curtius/40e5bf04c3697f371952a27fa86b54fc88025b73/html'
            : 'cltk/latin_text_lacus_curtius/b00b7b44ee10398e31ed11967bf98d5725cdfd9b/html',
        work,
        fetch,
      ),
      info,
    ),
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
    id: 'wikisource-translations',
    title: 'Ancient and Medieval Works in English (Wikisource)',
    about:
        'Older translations of Plotinus, Proclus, Julian, Virgil, Horace, Cicero, Pindar, Arrian, the Greek dramatists, '
        'Seneca’s tragedies, Dionysius the Areopagite, al-Ghazali, the Kalevala and others',
    licence: 'LicenseRef-Public-Domain',
    credit: 'The volunteers of Wikisource; divided and numbered for this program',
    source: 'https://en.wikisource.org',
    notes: const [
      'The volunteers compared 80 of the 118 works with the printed pages, but only half of the Anabasis. The others can '
          'have more mistakes.',
      'Introductions and notes of the editors are left out.',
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
    id: 'aphrodisias',
    title: 'Inscriptions of Aphrodisias',
    about:
        '1,505 Greek and Latin inscriptions from Aphrodisias in Caria (IAph2007), with the '
        'EpiDoc editions of Joyce Reynolds, Charlotte Roueché and Gabriel Bodard',
    licence: 'CC-BY-4.0',
    credit:
        'Joyce Reynolds, Charlotte Roueché and Gabriel Bodard, Inscriptions of Aphrodisias '
        '(2007), King’s College London; CC BY 4.0 deposit / CC BY 2.5 XML notices',
    source: 'https://doi.org/10.18742/28256156',
    notes: const [
      '`supplied:yes` finds text that the editors restored.',
      'The corpus has 1,505 EpiDoc files; files without legible words are skipped by the importer.',
    ],
    build: (info, work, fetch) async {
      final entries = await fetch.zipEntries(
        Uri.parse(
          'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$_aphrodisiasCommit/aphrodisias/IAph2007inscriptionsXML.zip',
        ),
        '.xml',
      );
      return importEpidoc([
        for (final (name, source) in entries)
          if (RegExp(r'^iAph\d+\.xml$').hasMatch(name))
            (ref: _aphrodisiasRef(name), source: source, heading: inscriptionHeading(source)),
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
      if (work.place == 'scta:bonaventurecommentary') {
        return importScta(
          await fetch(
            Uri.https('scta.info', '/api/corpus/v1/texts/bonaventurecommentary', {'format': 'xml'}),
          ),
          info,
        );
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
    build: (info, work, fetch) async => (work.id.startsWith('public-domain.bkv-')
        ? importBkv
        : importOcr)(await fetch(_mirrored(work.place)), info),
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
    about: 'Latin Text Archive editions and critical and diplomatic texts of Peter Gracilis',
    licence: 'CC-BY-NC-SA-4.0',
    credit: 'Latin Text Archive and Digital Latin Library',
    source: 'https://huggingface.co/datasets/cstr/crispfolio-sources/tree/$_medievalTeiCommit',
    notes: const [
      'Noncommercial use. See each edition for attribution, licence and revision status.',
      'The original XML preserves the apparatus. Draft readings require verification.',
    ],
    build: _medievalEtext,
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
    build: _sefariaTreatises,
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
        'Latin scholastic commentaries, questions and treatises from the Scholastic Commentaries '
        'and Texts Archive (SCTA)',
    licence: 'CC-BY-NC-SA-4.0',
    credit: 'Scholastic Commentaries and Texts Archive (SCTA), https://scta.info, CC BY-NC-SA 4.0',
    source: 'https://scta.info',
    notes: const [
      'Only works that SCTA marks for offline reading are offered; works marked download:false are left out.',
      'Summa Halensis is held back until its older CC BY-NC-ND 3.0 file notice is settled against '
          'the corpus CC BY-NC-SA 4.0 notice.',
      'The text is the SCTA reading text; earlier transcription and OCR errors may remain.',
    ],
    build: (info, work, fetch) async => importScta(
      work.place.startsWith('authors/')
          ? await _verifiedWitness(work, fetch)
          : await fetch(
              Uri.https('scta.info', '/api/corpus/v1/texts/${work.place}', {'format': 'xml'}),
            ),
      info,
    ),
  ),
];
