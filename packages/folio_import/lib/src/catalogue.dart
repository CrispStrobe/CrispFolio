import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'abbott_smith.dart';
import 'autenrieth.dart';
import 'biblical.dart';
import 'church.dart';
import 'conllu.dart';
import 'cross_references.dart';
import 'dictionary.dart';
import 'elyot.dart';
import 'forms.dart';
import 'hebrew_strong.dart';
import 'inscriptions.dart';
import 'intertext_corpora.dart';
import 'islamicate.dart';
import 'lexicon.dart';
import 'loader.dart';
import 'ocp.dart';
import 'perseus_lexicon.dart';
import 'ramminger.dart';
import 'report.dart';
import 'sedra.dart';
import 'sefaria.dart';
import 'sophocles.dart';
import 'sword.dart';
import 'thayer.dart';
import 'tatoeba.dart';
import 'tei.dart';
import 'tokenise.dart' show addPassage;
import 'translations.dart';
import 'ubs.dart';
import 'usfm.dart';
import 'words_lexicon.dart';
import 'wroot_evidence.dart';

part 'catalogue/biblical.dart';
part 'catalogue/church.dart';
part 'catalogue/critical.dart';
part 'catalogue/dodson.dart';
part 'catalogue/lexicons.dart';
part 'catalogue/scripture_dictionaries.dart';
part 'catalogue/corpora.dart';
part 'catalogue/openiti.dart';
part 'catalogue/eiw.dart';
part 'catalogue/eiw_openiti.g.dart';
part 'catalogue/transmission.dart';
part 'catalogue/ocp.dart';
part 'catalogue/ocp.g.dart';
part 'catalogue/learning.dart';
part 'catalogue/teaching_readers.dart';
part 'catalogue/dux_witnesses.dart';
part 'catalogue/guide_weiss.dart';

/// A text the tools can download and turn into a pack.
class CatalogueEntry {
  CatalogueEntry(
    this.megabytes,
    this.info,
    this._build, {
    this.closedToBrowsers = false,
    this.verifiedArchive,
    this.alsoMade = false,
    this.madeAt = ourPacks,
    this.madeSha256,
    this._ticket,
  });

  /// Where our finished packs, models and directions for the search by meaning
  /// are. They are too large for the site of the web app, which may have 1 GB. The
  /// address names a commit, so the files of an older app stay as they were;
  /// `tool/publish_assets.py` adds files and prints the next one.
  static const ourFiles =
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
      'b19dc9ccff504b28c79f89829f382187a2774fc9';
  static const ourPacks = '$ourFiles/packs';

  /// Optional, versioned downloads served separately from the app.
  static const readingPacks = 'https://crispstrobe.github.io/CrispFolio/readings/v1';
  static const arabicPacks = readingPacks;

  /// A pack made beforehand, because its sources are too large for phones and
  /// browsers. `folio_tools/tool/dictionaries.dart` makes them.
  CatalogueEntry.made(
    this.megabytes,
    this.info, {
    this.madeAt = ourPacks,
    this.madeSha256,
    this._ticket,
  }) : _build = null,
       alsoMade = true,
       verifiedArchive = null,
       closedToBrowsers = false;

  /// Whether there is a pack made beforehand. Where [canBuild], the sources
  /// still serve if it is not to be had.
  final bool alsoMade;

  /// The folder of that pack: [ourPacks], or the same at another commit.
  final String madeAt;

  /// When present, authenticate the compressed file before decoding it.
  final String? madeSha256;

  /// Whether [build] can make the pack here.
  bool get canBuild => _build != null;

  /// Rough size of the download: of the finished pack, if there is one.
  final num megabytes;

  /// [megabytes] for people.
  String get size => sizeOf(megabytes);

  static String sizeOf(num megabytes) => switch (megabytes) {
    < 1 => '${(megabytes * 1000).round()} kB',
    < 10 => '${megabytes.toStringAsFixed(megabytes is int ? 0 : 1)} MB',
    _ => '${megabytes.round()} MB',
  };

  /// What `entryOf` makes the same entry of elsewhere, such as in a worker.
  String get ticket => _ticket ?? info().id;
  final String? _ticket;

  /// Whether the publisher's server refuses requests from web pages. The web
  /// app then needs a copy of the source beside it, see [mirrorName], which the
  /// licence must allow.
  final bool closedToBrowsers;

  /// Single publisher ZIP whose contents the builder authenticates against
  /// a pinned digest. Readers can supply it locally if direct downloads fail.
  final Uri? verifiedArchive;

  /// Creates a fresh description, because each build records its own revision.
  final PackInfo Function() info;
  final Future<ImportResult> Function(PackInfo info, Loader fetch)? _build;

  /// Where the finished pack is, if there is one.
  Uri? get made => alsoMade ? Uri.parse('$madeAt/${info().id}.folio.gz') : null;

  Future<ImportResult> build(Fetch fetch) => _build!(info(), Loader(fetch));
}

/// The languages in which the United Bible Societies explain words. The
/// dictionary in English has the plain id, the others end in `-fr` and so on.
const ubsLanguages = {'en': 'English', 'fr': 'French', 'es': 'Spanish', 'pt': 'Portuguese'};

/// Whose the notes in the text [id] are, where they are not those of the edition
/// itself. The publisher says it on a page of its own and not in the notes, so a
/// reader could not know it; it holds for copies made of the text, too.
String? noteSourceOf(String id) => _noteSources[basePackId(id)];

const _noteSources = {
  // eBible.org: "with Glossa Ordinaria Migne edition 1880 in Latin".
  'vulgata': 'Glossa ordinaria, ed. J.-P. Migne (1880)',
};

/// Texts and dictionaries whose terms have been reviewed for download.
final List<CatalogueEntry> catalogue = [
  _sblgnt,
  _nestle1904,
  _wlc,
  _mishnah,
  _rashi,
  _iahltKnesset,
  _tatoebaEnDe,
  _arabicTatoeba('en', 'English', 4.4, 20000),
  _arabicTatoeba('de', 'German', 0.69, 2730),
  _drey1819(true),
  _drey1819(false),
  ..._duxWitnesses,
  _guideWeiss,
  _guideArabicDraft,
  _whitakerLa,
  _lxxSwete,
  ..._lexiconsAndCommentaries,
  _masnavi1,
  _munqidh,
  ..._openItiReadings,
  _eiwCatalogueIndex,
  ..._eiwHistoricalTranslations,
  ..._transmission,
  _edh,
  _bsb,
  ..._bibles,
  for (final entry in _critical)
    if (entry.info().licence.availableInCorpus(forStore: storeBuild)) entry,
  if (!storeBuild) _wrootEvidence,
  if (!storeBuild) _mossLearningReader,
  if (!storeBuild) ..._teachingReaders,
  if (!storeBuild) ..._learningGltp,
  _quranEntry,
  if (!storeBuild) _quranWikisourceEntry,
  ..._formsAndInflections,
  ..._quranTranslations,
  ..._syriacCrossTraditionEntries,
];

// Derived on demand from the already published source archive. The archive
// itself is not a reading edition and never receives a work catalogue row.
final _wrootEvidence = CatalogueEntry(
  wrootEvidenceBytes / 1000000,
  () => PackInfo(
    id: wrootEvidenceId,
    title: 'Bonaventure: Wroot citation and authority index',
    author: 'Bonaventure',
    edition: 'Wroot source ledger (unverified editorial evidence)',
    language: 'mul',
    licence: Licence.parse('CC-BY-NC-4.0'),
    attribution: 'Wilson Pruitt (Wroot Press), CC BY-NC 4.0',
    source: wrootEvidenceArchive.toString(),
    revision: wrootEvidenceRevision,
    references: 'index',
    notes: const [
      'Source index, not verified historical citations or a reading edition.',
      'Exact admitted chunk destinations are source suggestions; all unresolved rows are retained.',
    ],
  ),
  (info, fetch) async => importVerifiedWrootEvidence(await fetch.bytes(wrootEvidenceArchive), info),
  verifiedArchive: wrootEvidenceArchive,
);

// Optional NC reading witness, never offered by store builds.
const _mossRevision = 'f307b7141fc9544b30aa4a0b83b2613ecd8e5ab0';
const _mossSource =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '$_mossRevision/learning/tier-b/moss-first-greek-reader';
final _mossLearningReader = CatalogueEntry(
  0.191,
  () => PackInfo(
    id: 'moss-first-greek-reader-exocortex',
    title: 'A First Greek Reader (readings)',
    author: 'Charles Melville Moss',
    edition: 'Exocortex transcription; exact print impression unconfirmed',
    language: 'grc',
    licence: Licence.parse('CC-BY-NC-4.0'),
    attribution: 'Charles Melville Moss; Exocortex Ancient Greek transcription, CC BY-NC 4.0',
    source: '$_mossSource/source.json',
    revision: _mossRevision,
    notes: const [
      'Optional noncommercial reading edition, not for store builds.',
      '145 sections; 2,060 source-numbered lines, double OCR with manual collation.',
      'References are section.global line. Readings only; no notes or vocabulary appendix.',
      'No lemma or gloss evidence is supplied; this is not linguistic gold.',
      'Original source: https://github.com/exocortex-ancientgreek/exocortex-greek-readers',
      'Licence: https://creativecommons.org/licenses/by-nc/4.0/',
    ],
  ),
  (info, fetch) async {
    final bytes = await fetch.bytes(Uri.parse('$_mossSource/readings.tsv'));
    if (bytes.length != 191045 ||
        sha256.convert(bytes).toString() !=
            '2da604c635f890ad91bb1dc54245ebc7d669370de1eaa71f2e1b62010bff7811') {
      throw const FormatException('Moss reader payload differs from the verified edition');
    }
    final pack = PackBuilder(info);
    final lines = const LineSplitter().convert(utf8.decode(bytes));
    final seen = <String>{};
    for (final (i, line) in lines.indexed) {
      final fields = line.split('\t');
      if (fields.length != 2 ||
          !fields[0].endsWith('.${i + 1}') ||
          fields[1].isEmpty ||
          !seen.add(fields[0])) {
        throw const FormatException('Unexpected Moss reading row');
      }
      addPassage(pack, fields[0], fields[1]);
    }
    if (pack.passageCount != 2060) throw const FormatException('Incomplete Moss reader');
    return ImportResult(pack);
  },
);
