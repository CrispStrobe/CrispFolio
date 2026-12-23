import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'biblical.dart';
import 'conllu.dart';
import 'forms.dart';
import 'islamicate.dart';
import 'join.dart';
import 'lexicon.dart';
import 'report.dart';
import 'tatoeba.dart';
import 'tei.dart';
import 'translations.dart';
import 'ubs.dart';
import 'usfm.dart';
import 'words_lexicon.dart';

/// Loads the file at an address. The caller decides how: network, cache, disk.
typedef Fetch = Future<Uint8List> Function(Uri address);

class _Loader {
  _Loader(this._fetch);

  final Fetch _fetch;

  Future<String> call(Uri address) async => utf8.decode(await _fetch(address));

  /// The file at [address] as it is, for compressed or binary sources.
  Future<Uint8List> bytes(Uri address) => _fetch(address);

  /// The files of a ZIP archive whose names end in [ending], sorted by name.
  Future<List<String>> zip(Uri address, String ending) async {
    final files = ZipDecoder()
        .decodeBytes(await _fetch(address))
        .files
        .where((f) => f.isFile && f.name.endsWith(ending))
        .toList();
    files.sort((a, b) => a.name.compareTo(b.name));
    return [for (final f in files) utf8.decode(f.content)];
  }
}

/// The file beside the web app that stands in for the source at [address].
String mirrorName(Uri address) => '${address.pathSegments.last}${_isZip(address) ? '' : '.gz'}';

bool _isZip(Uri address) => address.path.endsWith('.zip');

/// The contents of such a file for the source [bytes], and back.
Uint8List toMirror(Uri address, Uint8List bytes) =>
    _isZip(address) ? bytes : GZipEncoder().encodeBytes(bytes);
Uint8List fromMirror(Uri address, Uint8List bytes) =>
    _isZip(address) ? bytes : GZipDecoder().decodeBytes(bytes);

/// The contents of a pack that was compressed for its way through the net.
Uint8List unpacked(Uint8List bytes) => GZipDecoder().decodeBytes(bytes);

/// A text the tools can download and turn into a pack.
class CatalogueEntry {
  CatalogueEntry(this.megabytes, this.info, this._build, {this.closedToBrowsers = false});

  /// A pack made beforehand, because its sources are too large for phones and
  /// browsers. `folio_tools/tool/dictionaries.dart` makes them.
  CatalogueEntry.made(this.megabytes, this.info) : _build = null, closedToBrowsers = false;

  /// Rough size of the download.
  final int megabytes;

  /// Whether the publisher's server refuses requests from web pages. The web
  /// app then needs a copy of the source beside it, see [mirrorName], which the
  /// licence must allow.
  final bool closedToBrowsers;

  /// Creates a fresh description, because each build records its own revision.
  final PackInfo Function() info;
  final Future<ImportResult> Function(PackInfo info, _Loader fetch)? _build;

  /// Where the finished pack is, if there is one.
  Uri? get made => _build == null
      ? Uri.parse('https://crispstrobe.github.io/CrispFolio/packs/${info().id}.folio.gz')
      : null;

  Future<ImportResult> build(Fetch fetch) => _build!(info(), _Loader(fetch));
}

Uri _raw(String path) => Uri.parse('https://raw.githubusercontent.com/$path');

/// Runs [load] on [items], a few at a time, and keeps their order.
Future<List<String>> _all(Iterable<Uri> items, _Loader load) async {
  final list = items.toList();
  final out = List.filled(list.length, '');
  var next = 0;
  await Future.wait([
    for (var worker = 0; worker < 8; worker++)
      () async {
        while (next < list.length) {
          final i = next++;
          out[i] = await load(list[i]);
        }
      }(),
  ]);
  return out;
}

String _two(int n) => '$n'.padLeft(2, '0');

const _cherith = 'Glosses © Cherith Analytics, by Andi Wu, CC BY 4.0';
const _step =
    'Data created by www.STEPBible.org based on work at Tyndale House Cambridge, CC BY 4.0';

/// Files of nathans/lxx-swete and the names of the same books in
/// QuantForgeSoftware/lxx, which numbers them in this order.
const _swete = {
  '01.Genesis': 'Gen',
  '02.Exodus': 'Exod',
  '03.Leviticus': 'Lev',
  '04.Numeri': 'Num',
  '05.Deuteronomium': 'Deut',
  '06.Josue': 'Josh',
  '08.Judices': 'Judg',
  '10.Ruth': 'Ruth',
  '11.Regnorum_I': '1Kgdms',
  '12.Regnorum_II': '2Kgdms',
  '13.Regnorum_III': '3Kgdms',
  '14.Regnorum_IV': '4Kgdms',
  '15.Paralipomenon_I': '1Chr',
  '16.Paralipomenon_II': '2Chr',
  '17.Esdras_A': '1Esd',
  '18.Esdras_B': '2Esd',
  '19.Esther': 'Esth',
  '20.Judith': 'Jdt',
  '21.Tobias': 'Tob',
  '23.Machabaeorum_i': '1Macc',
  '24.Machabaeorum_ii': '2Macc',
  '25.Machabaeorum_iii': '3Macc',
  '26.Machabaeorum_iv': '4Macc',
  '27.Psalmi': 'Ps',
  '28.Odae': 'Odes',
  '29.Proverbia': 'Prov',
  '31.Canticum': 'Song',
  '32.Job': 'Job',
  '33.Sapientia_Salomonis': 'Wis',
  '34.Ecclesiasticus': 'Sir',
  '35.Psalmi_Salomonis': 'PssSol',
  '36.Osee': 'Hos',
  '37.Amos': 'Amos',
  '38.Michaeas': 'Mic',
  '39.Joel': 'Joel',
  '40.Abdias': 'Obad',
  '41.Jonas': 'Jonah',
  '42.Nahum': 'Nah',
  '43.Habacuc': 'Hab',
  '44.Sophonias': 'Zeph',
  '45.Aggaeus': 'Hag',
  '46.Zacharias': 'Zech',
  '47.Malachias': 'Mal',
  '48.Isaias': 'Isa',
  '49.Jeremias': 'Jer',
  '50.Baruch': 'Bar',
  '51.Threni_seu_Lamentationes': 'Lam',
  '52.Epistula_Jeremiae': 'EpJer',
  '53.Ezechiel': 'Ezek',
  '54.Susanna_translatio_Graeca': 'Sus',
  '55.Susanna_Theodotionis_versio': 'SusTh',
  '56.Daniel_translatio_Graeca': 'Dan',
  '57.Daniel_Theodotionis_versio': 'DanTh',
  '58.Bel_et_Draco_translatio_Graeca': 'Bel',
  '59.Bel_et_Draco_Theodotionis_versio': 'BelTh',
};

/// Texts and dictionaries whose terms have been reviewed for download.
final List<CatalogueEntry> catalogue = [
  CatalogueEntry(
    21,
    () => PackInfo(
      id: 'sblgnt',
      title: 'Novum Testamentum Graece',
      edition: 'SBL Greek New Testament, with MACULA Greek morphology and glosses',
      language: 'grc',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'SBLGNT © 2010 Society of Biblical Literature and Logos Bible Software, CC BY 4.0. '
          'MACULA Greek Linguistic Datasets © Biblica, Inc., available at https://github.com/Clear-Bible/macula-greek/, CC BY 4.0. '
          '$_cherith',
      source: 'https://github.com/Clear-Bible/macula-greek',
      references: 'bible',
      notes: const ['Semantic domains come with the UBS Dictionary of the Greek New Testament.'],
    ),
    (info, fetch) async => importMacula(
      const LineSplitter().convert(
        await fetch(_raw('Clear-Bible/macula-greek/main/SBLGNT/tsv/macula-greek-SBLGNT.tsv')),
      ),
      info,
    ),
  ),
  CatalogueEntry(
    84,
    () => PackInfo(
      id: 'wlc',
      title: 'Biblia Hebraica',
      edition: 'Westminster Leningrad Codex, with Open Scriptures morphology from MACULA Hebrew',
      language: 'hbo',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Westminster Leningrad Codex, tanach.us. Morphology: Open Scriptures Hebrew Bible Project, CC BY 4.0. '
          'MACULA Hebrew Linguistic Datasets © Biblica, Inc., available at https://github.com/Clear-Bible/macula-hebrew/, CC BY 4.0. '
          '$_cherith',
      source: 'https://github.com/Clear-Bible/macula-hebrew',
      references: 'bible',
      notes: const [
        'Semantic domains come with the UBS Dictionary of Biblical Hebrew.',
        'Articles that exist only as the vowel of a preposition are left out.',
      ],
    ),
    (info, fetch) async => importMacula(
      const LineSplitter().convert(
        await fetch(
          Uri.parse(
            'https://media.githubusercontent.com/media/'
            'Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv',
          ),
        ),
      ),
      info,
    ),
  ),
  CatalogueEntry(
    25,
    () => PackInfo(
      id: 'syriac',
      title: 'Syriac texts',
      edition: 'Digital Syriac Corpus',
      language: 'syc',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Digital Syriac Corpus, ed. Kristian S. Heal and David G. K. Taylor, CC BY 4.0',
      source: 'https://syriaccorpus.org',
      notes: const [
        'Passages are numbered by text, then as the edition numbers them.',
        'The corpus holds editions of many works, so the texts differ in kind and quality.',
      ],
    ),
    (info, fetch) async {
      final tree =
          jsonDecode(
                await fetch(
                  Uri.parse(
                    'https://api.github.com/repos/srophe/syriac-corpus/git/trees/main?recursive=1',
                  ),
                ),
              )
              as Map<String, Object?>;
      final paths =
          [
            for (final node in tree['tree'] as List<Object?>)
              if ((node as Map<String, Object?>)['path'] as String case final path
                  when path.startsWith('data/tei/') && path.endsWith('.xml'))
                path,
          ]..sort();
      if (paths.isEmpty) {
        throw const FormatException('The Digital Syriac Corpus lists no texts');
      }
      final texts = await _all([
        for (final path in paths) _raw('srophe/syriac-corpus/main/$path'),
      ], fetch);
      return joinPacks(info, [for (final text in texts) importTei(text, info)]);
    },
  ),
  CatalogueEntry(
    8,
    () => PackInfo(
      id: 'coptic-ap',
      title: 'Apophthegmata Patrum',
      edition: 'Coptic Scriptorium: the sayings of the desert fathers in Sahidic, annotated',
      language: 'cop',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Coptic Scriptorium, Caroline T. Schroeder and Amir Zeldes, CC BY 4.0. '
          'Source material from the project Coptic SCRIPTORIUM.',
      source: 'https://copticscriptorium.org',
      notes: const [
        'Annotated by hand for some texts and by a program for others.',
        'English translations are notes on each passage.',
      ],
    ),
    (info, fetch) async {
      final tree =
          jsonDecode(
                await fetch(
                  Uri.parse(
                    'https://api.github.com/repos/CopticScriptorium/corpora/git/trees/master?recursive=1',
                  ),
                ),
              )
              as Map<String, Object?>;
      final paths =
          [
            for (final node in tree['tree'] as List<Object?>)
              if ((node as Map<String, Object?>)['path'] as String case final path
                  when path.startsWith('AP/') && path.endsWith('.conllu'))
                path,
          ]..sort();
      if (paths.isEmpty) {
        throw const FormatException('Coptic Scriptorium lists no texts at its address');
      }
      final texts = await _all([
        for (final path in paths) _raw('CopticScriptorium/corpora/master/$path'),
      ], fetch);
      return importConllu(info, texts);
    },
  ),
  CatalogueEntry(
    40,
    () => PackInfo(
      id: 'tatoeba-en-de',
      title: 'Tatoeba English and German',
      edition: 'Tatoeba: linked English and German sentences',
      language: 'en',
      licence: Licence.parse('CC-BY-2.0-FR'),
      attribution: 'Tatoeba contributors, CC BY 2.0 FR, https://tatoeba.org',
      source: 'https://tatoeba.org',
      notes: const [
        'Every pair is two passages: the English sentence, then its German translation.',
        'At most 20,000 linked pairs are taken, in the order of the links file.',
        'The sentences are written by many people and not checked for correctness.',
      ],
    ),
    (info, fetch) async {
      const base = 'https://downloads.tatoeba.org/exports/per_language';
      final files = await Future.wait([
        fetch.bytes(Uri.parse('$base/eng/eng_sentences.tsv.bz2')),
        fetch.bytes(Uri.parse('$base/deu/deu_sentences.tsv.bz2')),
        fetch.bytes(Uri.parse('$base/deu/deu-eng_links.tsv.bz2')),
      ]);
      final [english, german, links] = [
        for (final file in files) utf8.decode(BZip2Decoder().decodeBytes(file)),
      ];
      return importTatoeba(
        info,
        source: english,
        translation: german,
        links: links,
        sourceLanguage: 'en',
        translationLanguage: 'de',
      );
    },
  ),
  CatalogueEntry(
    15,
    () => PackInfo(
      id: 'words-la',
      title: 'Latin dictionary',
      edition: "Whitaker's WORDS, dictionary of Latin",
      language: 'la',
      licence: Licence.parse('LicenseRef-WORDS'),
      attribution: "Whitaker's WORDS by William A. Whitaker, under its permissive notice",
      source: 'https://github.com/mk270/whitakers-words',
      references: 'lexicon',
      notes: const [
        'Headwords are the stems of the source. The inflection engine that would make dictionary forms of them is not ported yet.',
      ],
    ),
    (info, fetch) async => importWordsLexicon(
      await fetch(_raw('mk270/whitakers-words/master/DICTLINE.GEN')),
      info,
    ),
  ),
  CatalogueEntry.made(
    185,
    () => PackInfo(
      id: 'diorisis',
      title: 'Diorisis Ancient Greek Corpus',
      edition:
          'Diorisis: Greek texts from Homer to the fifth century AD, with lemmas and morphology',
      language: 'grc',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'The Diorisis Ancient Greek Corpus, A. Vatri and B. McGillivray, CC BY 4.0',
      source:
          'https://figshare.com/articles/dataset/The_Diorisis_Ancient_Greek_Corpus/6187256',
      notes: const [
        'Morphology is often ambiguous: every analysis of the source is kept, separated by "; ".',
        'Word forms were in Beta Code and are converted to Unicode.',
        '820 texts and about 10 million words, so the pack is made on a computer.',
      ],
    ),
  ),
  CatalogueEntry(
    58,
    () => PackInfo(
      id: 'lxx-swete',
      title: 'Septuaginta',
      edition: 'H. B. Swete, The Old Testament in Greek, with Morpheus morphology',
      language: 'grc',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Swete, transcribed by the Open Greek and Latin Project (First1KGreek), prepared by nathans/lxx-swete, CC BY-SA 4.0. '
          'Morphology: QuantForgeSoftware/lxx with Morpheus, CC BY-SA 4.0',
      source: 'https://github.com/nathans/lxx-swete',
      references: 'bible',
      // Found by comparing the length of every chapter with the usual ways.
      numbering: 'lxx;GEN,EXO,LEV,NUM,DEU,2SA,2KI,1CH,2CH,HOS,MIC,JOL,ZEC,MAL,EZK,ISA,DAN=eng',
      notes: const [
        'Morphology is automatic and not checked by hand; `guess:yes` finds words without an analysis of their own.',
        'The text has remaining recognition errors.',
        'Ecclesiastes is missing in the transcription.',
        'Chapter and verse numbers follow Swete and can differ from the Hebrew, above all in Psalms and Jeremiah. Titles of psalms are verse 0.',
      ],
    ),
    (info, fetch) async {
      final names = _swete.keys.toList();
      final files = await _all([
        for (final n in names) _raw('nathans/lxx-swete/master/data/$n.txt'),
        for (final (i, n) in names.indexed)
          _raw(
            'QuantForgeSoftware/lxx/main/data/morph-morpheus/'
            '${'${i + 1}'.padLeft(3, '0')}-${_swete[n]}.txt',
          ),
      ], fetch);
      return importLxx([
        for (final (i, n) in names.indexed)
          (name: _swete[n]!, text: files[i], analysis: files[names.length + i]),
      ], info);
    },
  ),
  _stepLexicon(
    5,
    'tbesg',
    'Brief lexicon of biblical Greek',
    'Translators Brief lexicon of Extended Strongs for Greek, based on Abbott-Smith',
    'grc',
    'TBESG - Translators Brief lexicon of Extended Strongs for Greek - STEPBible.org CC BY.txt',
  ),
  // STEPBible's brief Hebrew lexicon (TBESH) is left out on purpose: its
  // definitions come from Online Bible, whose permission it says is needed.
  CatalogueEntry(
    5,
    () => PackInfo(
      id: 'bdb',
      title: 'Hebrew and English Lexicon (Brown, Driver, Briggs)',
      edition: 'Open Scriptures Hebrew Lexicon',
      language: 'hbo',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Open Scriptures Hebrew Bible Project, CC BY 4.0. Text in the public domain',
      source: 'https://github.com/openscriptures/HebrewLexicon',
      references: 'lexicon',
      notes: const [
        'Work in progress: some articles are only outlines, and words in Arabic, Syriac and '
            'other scripts are often missing.',
      ],
    ),
    (info, fetch) async {
      const base = 'openscriptures/HebrewLexicon/master';
      return importBdb(
        await fetch(_raw('$base/BrownDriverBriggs.xml')),
        await fetch(_raw('$base/LexicalIndex.xml')),
        await fetch(_raw('$base/AugIndex.xml')),
        info,
      );
    },
  ),
  _stepLexicon(
    24,
    'lsj',
    'Greek-English Lexicon (Liddell, Scott, Jones)',
    'Translators Formatted full LSJ Bible lexicon: the full articles for biblical words',
    'grc',
    'TFLSJ  0-5624 - Translators Formatted full LSJ Bible lexicon - STEPBible.org CC BY.txt',
  ),
  _ubs(
    17,
    'ubs-greek',
    'UBS Dictionary of the Greek New Testament',
    'Meanings and semantic domains after Louw and Nida, with every place',
    'grc',
    'UBS Dictionary of New Testament Greek, © United Bible Societies, 2023. Adapted from Semantic '
        'Dictionary of Biblical Greek, © United Bible Societies 2018-2023, which is adapted from '
        'Greek-English Lexicon of the New Testament: Based on Semantic Domains, eds. J. P. Louw, '
        'Eugene Albert Nida, © United Bible Societies 1988, 1989. CC BY-SA 4.0',
    'greek/JSON/UBSGreekNTDic-v1.1-en.JSON',
    'greek/JSON/UBSGreekNTDicLexicalDomains-v1.1-en.JSON',
  ),
  _ubs(
    26,
    'ubs-hebrew',
    'UBS Dictionary of Biblical Hebrew',
    'Meanings and semantic domains, with every place',
    'hbo',
    'UBS Dictionary of Biblical Hebrew © United Bible Societies, 2026. Adapted from Semantic '
        'Dictionary of Biblical Hebrew © 2000-2026 United Bible Societies. CC BY-SA 4.0',
    'hebrew/JSON/UBSHebrewDic-v0.9.4-en.JSON',
    'hebrew/JSON/UBSHebrewDicLexicalDomains-v0.9.4-en.JSON',
  ),
  _wiktionary(5, 'wikt-grc', 'grc', 'Ancient Greek'),
  _wiktionary(1, 'wikt-grc-de', 'grc', 'Ancient Greek', german: true),
  _wiktionary(9, 'wikt-la', 'la', 'Latin'),
  _wiktionary(3, 'wikt-la-de', 'la', 'Latin', german: true),
  _wiktionary(3, 'wikt-he', 'he', 'Hebrew'),
  _wiktionary(1, 'wikt-arc', 'arc', 'Aramaic'),
  _wiktionary(1, 'wikt-syc', 'syc', 'Classical Syriac'),
  _wiktionary(5, 'wikt-ar', 'ar', 'Arabic'),
  _wiktionary(3, 'wikt-fa', 'fa', 'Persian'),
  _wiktionary(2, 'wikt-ota', 'ota', 'Ottoman Turkish'),
  _wiktionary(1, 'wikt-cop', 'cop', 'Coptic'),
  _wiktionary(1, 'wikt-gmh', 'gmh', 'Middle High German'),
  _wiktionary(1, 'wikt-goh', 'goh', 'Old High German'),
  _wiktionary(34, 'wikt-de', 'de', 'German', german: true),
  CatalogueEntry.made(
    16,
    () => PackInfo(
      id: 'odenet',
      title: 'OdeNet, Offenes Deutsches Wordnet',
      edition: 'Synonyms, wider and narrower terms, and English words with the same meaning',
      language: 'de',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Melanie Siegel and Francis Bond, OdeNet 1.4, Hochschule Darmstadt, CC BY-SA 4.0. '
          'English words from the Open English WordNet 2025, CC BY 4.0',
      source: 'https://github.com/hdaSprachtechnologie/odenet',
      references: 'lexicon',
      notes: const ['Many definitions were translated by a machine.'],
    ),
  ),
  CatalogueEntry.made(
    19,
    () => PackInfo(
      id: 'oewn',
      title: 'Open English WordNet',
      edition:
          'Meanings, synonyms, wider and narrower terms, and German words with the same meaning',
      language: 'en',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Open English WordNet 2025, English WordNet Community, CC BY 4.0, derived from Princeton '
          'WordNet. German words from OdeNet 1.4, CC BY-SA 4.0',
      source: 'https://en-word.net',
      references: 'lexicon',
    ),
  ),
  CatalogueEntry(
    22,
    () => PackInfo(
      id: 'aquifer-dictionary',
      title: 'Aquifer Open Bible Dictionary',
      language: 'en',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Mission Mutual, adapted from Tyndale Open Bible Dictionary © 2023 Tyndale House Publishers, CC BY-SA 4.0',
      source: 'https://github.com/BibleAquifer/AquiferOpenBibleDictionary',
      references: 'lexicon',
    ),
    (info, fetch) => _aquifer(info, fetch, 'AquiferOpenBibleDictionary', [
      for (var i = 1; i <= 26; i++) '$i'.padLeft(3, '0'),
    ]),
  ),
  CatalogueEntry(
    28,
    () => PackInfo(
      id: 'aquifer-notes',
      title: 'Aquifer Open Study Notes',
      language: 'en',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Mission Mutual, adapted from Tyndale Open Study Notes © 2023 Tyndale House Publishers, CC BY-SA 4.0',
      source: 'https://github.com/BibleAquifer/AquiferOpenStudyNotes',
      references: 'commentary',
      numbering: 'eng',
    ),
    (info, fetch) =>
        _aquifer(info, fetch, 'AquiferOpenStudyNotes', [for (var i = 1; i <= 66; i++) _two(i)]),
  ),
  CatalogueEntry(
    7,
    () => PackInfo(
      id: 'masnavi-1',
      title: 'Masnavi-ye Maʿnavi, book 1',
      author: 'Jalāl al-Dīn Rūmī',
      edition: 'Ganjoor',
      language: 'fa',
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution: 'Ganjoor, https://ganjoor.net, CC BY-NC-SA 4.0',
      source: 'https://github.com/ganjoor/ganjoor-data',
      notes: const ['Couplets are counted through the book and can differ from Nicholson.'],
    ),
    (info, fetch) async {
      const base = 'ganjoor/ganjoor-data/main/poets';
      final book = _object(await fetch(_raw('$base/moulavi/masnavi/daftar1/_cat.json')));
      final poems = (book['Poems'] as List<Object?>).cast<Map<String, Object?>>();
      final files = await _all([for (final p in poems) _raw('$base${p['FullUrl']}.json')], fetch);
      return importGanjoor(files.map(_object), info, book: '1');
    },
  ),
  CatalogueEntry(
    1,
    () => PackInfo(
      id: 'munqidh',
      title: 'al-Munqidh min al-ḍalāl',
      author: 'Abū Ḥāmid al-Ghazālī',
      edition: 'OpenITI 0505Ghazali.Munqidh.Shamela0009246',
      language: 'ar',
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution: 'OpenITI corpus, CC BY-NC-SA 4.0',
      source: 'https://github.com/OpenITI/0525AH',
    ),
    (info, fetch) async => importOpenIti(
      await fetch(
        _raw(
          'OpenITI/0525AH/master/data/0505Ghazali/0505Ghazali.Munqidh/'
          '0505Ghazali.Munqidh.Shamela0009246-ara1',
        ),
      ),
      info,
    ),
  ),
  CatalogueEntry(
    86,
    () => PackInfo(
      id: 'bsb',
      title: 'Berean Standard Bible',
      edition: 'With the translation tables, which link every word to the Hebrew and Greek',
      language: 'en',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution:
          'The Holy Bible, Berean Standard Bible, BSB is produced in cooperation with Bible Hub, '
          'Discovery Bible, unfoldingWord, Bible Aquifer, OpenBible.com, and the Berean Bible '
          'Translation Committee. Dedicated to the public domain',
      source: 'https://bereanbible.com',
      references: 'bible',
      numbering: 'eng',
      notes: const [
        'Words added for clarity can be found with `supplied:yes`.',
        'The translation follows its own choice of Greek readings, so a few words have no '
            'counterpart in other editions.',
      ],
    ),
    (info, fetch) async => importBerean(
      const LineSplitter().convert(
        await fetch(Uri.parse('https://bereanbible.com/bsb_tables.tsv')),
      ),
      info,
    ),
    closedToBrowsers: true,
  ),
  _bible(
    'luther',
    'deu1912',
    'Lutherbibel',
    'Revision von 1912, mit den Nummern von Strong',
    'de',
    'eng',
    strongs: true,
  ),
  _bible('elberfelder', 'deuelo', 'Elberfelder Bibel', 'Unrevidierte Fassung', 'de', 'eng'),
  _bible(
    'kautzsch',
    'deutkw',
    'Textbibel',
    'E. Kautzsch (Altes Testament), C. Weizsäcker (Neues Testament)',
    'de',
    null,
  ),
  _bible(
    'kjv',
    'eng-kjv',
    'King James Version',
    'With Apocrypha and Strong’s numbers',
    'en',
    'eng',
    strongs: true,
  ),
  _bible('ylt', 'engylt', 'Young’s Literal Translation', null, 'en', 'eng'),
  _bible('douay', 'engDRA', 'Douay-Rheims Bible', 'Challoner revision', 'en', 'vul'),
  _bible('vulgata', 'latVUC', 'Biblia Sacra Vulgata', 'Clementina', 'la', 'vul'),
  _bible('brenton', 'eng-Brenton', 'The Septuagint in English', 'L. C. L. Brenton', 'en', _greek),
  _bible('segond', 'fraLSG', 'La Sainte Bible', 'Louis Segond, 1910', 'fr', _segond),
  _bible(
    'reina-valera',
    'spaRV1909',
    'La Santa Biblia',
    'Reina-Valera 1909, con los números de Strong',
    'es',
    'eng',
    strongs: true,
  ),
  _bible('vandyck', 'arb-vd', 'الكتاب المقدس', 'Smith and Van Dyck', 'ar', 'eng'),
  _bible('persian-bible', 'pesOPV', 'کتاب مقدس', 'Old Persian Version', 'fa', 'eng'),
  CatalogueEntry(
    2,
    () => PackInfo(
      id: 'quran',
      title: 'القرآن الكريم',
      edition: 'Tanzil, simple text with vowel signs',
      language: 'ar',
      licence: Licence.parse('CC-BY-3.0'),
      attribution: 'Tanzil Quran Text, © 2007-2021 Tanzil Project, CC BY 3.0, https://tanzil.net',
      source: 'https://quran-json.risanb.com/text/simple/',
      references: 'plain',
      notes: const ['The text may be passed on only unchanged and with a link to tanzil.net.'],
    ),
    (info, fetch) async => importQuran(await fetch(_quran('text/simple')), info),
  ),
  _forms('latin-forms', 'Latin word forms', 'la', 58, 'CC-BY-NC-SA-3.0', {
    'Latin-ITTB': 'la_ittb',
    'Latin-PROIEL': 'la_proiel',
  }),
  _forms('greek-forms', 'Greek word forms', 'grc', 36, 'CC-BY-NC-SA-3.0', {
    'Ancient_Greek-PROIEL': 'grc_proiel',
    'Ancient_Greek-Perseus': 'grc_perseus',
  }),
  _forms('arabic-forms', 'Arabic word forms', 'ar', 41, 'CC-BY-NC-SA-3.0', {
    'Arabic-PADT': 'ar_padt',
  }),
  _forms('persian-forms', 'Persian word forms', 'fa', 13, 'CC-BY-SA-4.0', {
    'Persian-Seraji': 'fa_seraji',
  }),
  _forms('german-forms', 'German word forms', 'de', 20, 'CC-BY-SA-4.0', {'German-GSD': 'de_gsd'}),
  _koran('pickthall', 'en-pickthall', 'The Meaning of the Glorious Koran', 'Marmaduke Pickthall'),
  _koran('rodwell', 'en-rodwell', 'The Koran', 'J. M. Rodwell'),
  CatalogueEntry(
    2,
    () => PackInfo(
      id: 'bubenheim',
      title: 'Der edle Qur’an',
      author: 'Frank Bubenheim, Nadeem Elyas',
      language: 'de',
      licence: Licence.parse('LicenseRef-QuranEnc'),
      attribution: 'QuranEnc.com, translation of Frank Bubenheim and Dr. Nadeem Elyas',
      source: 'https://quranenc.com/en/browse/german_bubenheim',
      notes: const ['May be passed on only unchanged and with credit to QuranEnc.com.'],
    ),
    (info, fetch) async => importQuran(await fetch(_quran('translations/de-bubenheim')), info),
  ),
];

Uri _quran(String path) => Uri.parse('https://quran-json.risanb.com/$path/quran.json');

/// Word forms from treebanks of Universal Dependencies, of a fixed version.
CatalogueEntry _forms(
  String id,
  String title,
  String language,
  int megabytes,
  String licence,
  Map<String, String> treebanks,
) => CatalogueEntry(
  megabytes,
  () => PackInfo(
    id: id,
    title: title,
    edition: 'For finding dictionary forms',
    language: language,
    licence: Licence.parse(licence),
    attribution:
        'Universal Dependencies 2.16: ${treebanks.keys.map((t) => 'UD_$t').join(', ')}, '
        '${licence.replaceAll('-', ' ').replaceFirst('CC BY NC SA', 'CC BY-NC-SA').replaceFirst('CC BY SA', 'CC BY-SA')}',
    source: 'https://universaldependencies.org/',
    references: 'forms',
  ),
  (info, fetch) async => importForms(info, [
    for (final MapEntry(key: name, value: file) in treebanks.entries)
      await fetch(
        Uri.parse(
          'https://raw.githubusercontent.com/UniversalDependencies/UD_$name/r2.16/'
          '$file-ud-train.conllu',
        ),
      ),
  ]),
);

CatalogueEntry _koran(String id, String file, String title, String author) => CatalogueEntry(
  1,
  () => PackInfo(
    id: id,
    title: title,
    author: author,
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: 'Public domain, from risan/quran-json',
    source: 'https://quran-json.risanb.com/translations/$file/',
  ),
  (info, fetch) async => importQuran(await fetch(_quran('translations/$file')), info),
);

/// Found by comparing the length of every chapter with the usual ways.
const _segond = 'eng;PSA,HOS,LEV,SNG,NAM,2CO,ISA,MIC,JON,EZK,EXO,ECC,ACT=original;1SA,1KI=vul';
const _greek = 'original;EXO,JOS,1SA,1KI,EZR,PSA,PRO,ISA,JER,ESG,DAG=lxx;JDT,1ES,LJE,TOB,WIS=eng';

/// A Bible in the public domain from eBible.org.
CatalogueEntry _bible(
  String id,
  String file,
  String title,
  String? edition,
  String language,
  String? numbering, {
  bool strongs = false,
}) => CatalogueEntry(
  3,
  () => PackInfo(
    id: id,
    title: title,
    edition: edition,
    language: language,
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: 'Public domain, from eBible.org',
    source: 'https://ebible.org/details.php?id=$file',
    references: 'bible',
    numbering: numbering,
  ),
  (info, fetch) async => importUsfm(
    await fetch.zip(Uri.parse('https://ebible.org/Scriptures/${file}_usfm.zip'), '.usfm'),
    info,
    strongs: strongs,
  ),
  closedToBrowsers: true,
);

CatalogueEntry _stepLexicon(
  int megabytes,
  String id,
  String title,
  String edition,
  String language,
  String file,
) => CatalogueEntry(
  megabytes,
  () => PackInfo(
    id: id,
    title: title,
    edition: edition,
    language: language,
    licence: Licence.parse('CC-BY-4.0'),
    attribution: _step,
    source: 'https://github.com/STEPBible/STEPBible-Data',
    references: 'lexicon',
  ),
  (info, fetch) async => importStepLexicon(
    await fetch(_raw('STEPBible/STEPBible-Data/master/Lexicons/${Uri.encodeComponent(file)}')),
    info,
  ),
);

CatalogueEntry _wiktionary(
  int megabytes,
  String id,
  String language,
  String name, {
  bool german = false,
}) => CatalogueEntry.made(
  megabytes,
  () => PackInfo(
    id: id,
    title: german
        ? 'Wiktionary: $name, with German definitions'
        : 'Wiktionary: $name, with English definitions',
    edition: 'Meanings, etymology and related words, as of December 2026',
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Contributors of the ${german ? 'German' : 'English'} Wiktionary, CC BY-SA 4.0. Read out by '
        'Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org',
    source: 'https://${german ? 'de' : 'en'}.wiktionary.org',
    references: 'lexicon',
  ),
);

CatalogueEntry _ubs(
  int megabytes,
  String id,
  String title,
  String edition,
  String language,
  String attribution,
  String entries,
  String domains,
) => CatalogueEntry(
  megabytes,
  () => PackInfo(
    id: id,
    title: title,
    edition: edition,
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution: attribution,
    source: 'https://github.com/ubsicap/ubs-open-license',
    references: 'lexicon',
  ),
  (info, fetch) async {
    const base = 'ubsicap/ubs-open-license/main/dictionaries';
    return importUbs(
      await fetch(_raw('$base/$entries')),
      await fetch(_raw('$base/$domains')),
      info,
    );
  },
);

Map<String, Object?> _object(String json) => jsonDecode(json) as Map<String, Object?>;

Future<ImportResult> _aquifer(
  PackInfo info,
  _Loader fetch,
  String repository,
  List<String> files,
) async {
  final result = ImportResult(PackBuilder(info));
  final contents = await _all([
    for (final f in files) _raw('BibleAquifer/$repository/main/eng/json/$f.content.json'),
  ], fetch);
  for (final c in contents) {
    importAquifer(jsonDecode(c) as List<Object?>, result);
  }
  return result;
}
