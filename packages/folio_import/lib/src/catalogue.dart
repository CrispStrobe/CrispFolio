import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'biblical.dart';
import 'forms.dart';
import 'inscriptions.dart';
import 'islamicate.dart';
import 'lexicon.dart';
import 'loader.dart';
import 'report.dart';
import 'sefaria.dart';
import 'tatoeba.dart';
import 'translations.dart';
import 'ubs.dart';
import 'usfm.dart';
import 'words_lexicon.dart';

/// A text the tools can download and turn into a pack.
class CatalogueEntry {
  CatalogueEntry(
    this.megabytes,
    this.info,
    this._build, {
    this.closedToBrowsers = false,
    this._ticket,
  });

  /// A pack made beforehand, because its sources are too large for phones and
  /// browsers. `folio_tools/tool/dictionaries.dart` makes them.
  CatalogueEntry.made(this.megabytes, this.info)
    : _build = null,
      _ticket = null,
      closedToBrowsers = false;

  /// Rough size of the download.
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

  /// Creates a fresh description, because each build records its own revision.
  final PackInfo Function() info;
  final Future<ImportResult> Function(PackInfo info, Loader fetch)? _build;

  /// Where the finished pack is, if there is one.
  Uri? get made => _build == null
      ? Uri.parse('https://crispstrobe.github.io/CrispFolio/packs/${info().id}.folio.gz')
      : null;

  Future<ImportResult> build(Fetch fetch) => _build!(info(), Loader(fetch));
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

const _sblApparatus =
    'Matt Mark Luke John Acts Rom 1Cor 2Cor Gal Eph Phil Col 1Thess 2Thess 1Tim 2Tim Titus Phlm '
    'Heb Jas 1Pet 2Pet 1John 2John 3John Jude Rev';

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
      notes: const [
        'Semantic domains come with the UBS Dictionary of the Greek New Testament.',
        'The apparatus compares other editions: WH Westcott and Hort 1881, Treg Tregelles 1857–1879, '
            'NA28 Nestle-Aland, RP Robinson and Pierpont 2005, NIV the text behind the '
            'New International Version, TR the Textus Receptus.',
      ],
    ),
    (info, fetch) async {
      final [text, ...apparatus] = await fetch.all([
        raw('Clear-Bible/macula-greek/main/SBLGNT/tsv/macula-greek-SBLGNT.tsv'),
        for (final book in _sblApparatus.split(' '))
          raw(
            'Faithlife/SBLGNT/489e9591fcb25c7d13c953247376aec4e3b5f431/'
            'data/sblgntapp/text/$book.txt',
          ),
      ]);
      final result = importMacula(const LineSplitter().convert(text), info);
      addSblApparatus(result, apparatus);
      return result;
    },
  ),
  CatalogueEntry(
    9.6,
    () => PackInfo(
      id: 'nestle1904',
      title: 'Novum Testamentum Graece 1904',
      edition: 'Eberhard Nestle, British and Foreign Bible Society 1904, with morphology',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution:
          'Nestle 1904: text by Diego Santos, morphology by Ulrik Sandborg-Petersen, markup by Jonathan Robie',
      source: 'https://github.com/biblicalhumanities/Nestle1904',
      references: 'bible',
    ),
    (info, fetch) async => importNestle(
      const LineSplitter().convert(
        await fetch(
          raw(
            'biblicalhumanities/Nestle1904/713f28a3b7d4d66132f5aa809fa223fe79762e5d/morph/Nestle1904.csv',
          ),
        ),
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
    3.4,
    () => PackInfo(
      id: 'mishnah',
      title: 'Mishnah',
      edition: "after the Kaufmann manuscript, with vowel points, edited by Dan Be'eri",
      language: 'he',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: "Mishnah after the Kaufmann manuscript, edited by Dan Be'eri, from Sefaria",
      source: 'https://github.com/Sefaria/Sefaria-Export',
      references: 'plain',
      notes: const [
        'Chapters and paragraphs are counted as at Sefaria. The small letters with which the '
            'edition counts the sentences are left out.',
      ],
    ),
    (info, fetch) async {
      final names = {
        for (final MapEntry(key: order, value: tractates) in _tractates.entries)
          for (final t in tractates.split(',')) t: order,
      };
      final files = await fetch.all([
        for (final MapEntry(key: t, value: order) in names.entries)
          Uri(
            scheme: 'https',
            host: 'storage.googleapis.com',
            pathSegments: [
              'sefaria-export', 'json', 'Mishnah', 'Seder $order', //
              switch (t) {
                'Avot' => 'Pirkei Avot',
                'Taanit' => "Mishnah Ta'anit",
                _ => 'Mishnah $t',
              },
              'Hebrew',
              "Mishnah based on the Kaufmann manuscript, edited by Dan Be'eri.json",
            ],
            // All have the same name.
            fragment: 'mishnah-${t.toLowerCase().replaceAll(' ', '-')}.json',
          ),
      ]);
      return importMishnah({for (final (i, t) in names.keys.indexed) t: files[i]}, info);
    },
    closedToBrowsers: true,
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
        'Each English sentence is followed by its German translations: 1276.en, 1276.de.',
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
      id: 'whitaker-la',
      title: 'Latin dictionary',
      edition: "Whitaker's WORDS, dictionary of Latin",
      language: 'la',
      licence: Licence.parse('LicenseRef-WORDS'),
      attribution: "Whitaker's WORDS by William A. Whitaker, under its permissive notice",
      source: 'https://github.com/mk270/whitakers-words',
      references: 'lexicon',
      notes: const ['Headwords are made from the stems and inflection numbers of the source.'],
    ),
    (info, fetch) async =>
        importWordsLexicon(await fetch(raw('mk270/whitakers-words/master/DICTLINE.GEN')), info),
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
      numbering:
          'lxx;GEN,EXO,LEV,NUM,DEU,2SA,2KI,1CH,2CH,HOS,MIC,JOL,ZEC,MAL,EZK,ISA,DAN=eng;EZR,NEH=original',
      notes: const [
        'Morphology is automatic and not checked by hand; `guess:yes` finds words without an analysis of their own.',
        'The text has remaining recognition errors.',
        'Ecclesiastes is missing in the transcription.',
        'Swete prints Ezra and Nehemiah as one book, 2 Esdras 1–10 and 11–23.',
        'Chapter and verse numbers follow Swete and can differ from the Hebrew, above all in Psalms and Jeremiah. Titles of psalms are verse 0.',
      ],
    ),
    (info, fetch) async {
      final names = _swete.keys.toList();
      final files = await fetch.all([
        for (final n in names) raw('nathans/lxx-swete/master/data/$n.txt'),
        for (final (i, n) in names.indexed)
          raw(
            'QuantForgeSoftware/lxx/main/data/morph-morpheus/'
            '${'${i + 1}'.padLeft(3, '0')}-${_swete[n]}.txt',
          ),
      ]);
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
        await fetch(raw('$base/BrownDriverBriggs.xml')),
        await fetch(raw('$base/LexicalIndex.xml')),
        await fetch(raw('$base/AugIndex.xml')),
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
  for (final language in ubsLanguages.keys) ...[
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
      'greek/JSON/UBSGreekNTDic-v1.1',
      'greek/JSON/UBSGreekNTDicLexicalDomains-v1.1',
      language,
    ),
    _ubs(
      26,
      'ubs-hebrew',
      'UBS Dictionary of Biblical Hebrew',
      'Meanings and semantic domains, with every place',
      'hbo',
      'UBS Dictionary of Biblical Hebrew © United Bible Societies, 2026. Adapted from Semantic '
          'Dictionary of Biblical Hebrew © 2000-2026 United Bible Societies. CC BY-SA 4.0',
      'hebrew/JSON/UBSHebrewDic-v0.9.4',
      'hebrew/JSON/UBSHebrewDicLexicalDomains-v0.9.4',
      language,
    ),
  ],
  _handbooks('ubs-things-greek', 'grc', 'Greek'),
  _handbooks('ubs-things-hebrew', 'hbo', 'Hebrew'),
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
  for (final (language, dictionary, notes) in const [
    ('en', 26, null),
    ('fr', 24, null),
    // Some books have no notes in Spanish yet.
    ('es', 27, _spanishNotes),
    ('pt', 27, null),
  ]) ...[
    _aquifer(
      language == 'en' ? 22 : 18,
      language,
      'aquifer-dictionary',
      'Aquifer Open Bible Dictionary',
      'Tyndale Open Bible Dictionary',
      'lexicon',
      [for (var i = 1; i <= dictionary; i++) '$i'.padLeft(3, '0')],
    ),
    _aquifer(
      language == 'es' ? 24 : 28,
      language,
      'aquifer-notes',
      'Aquifer Open Study Notes',
      'Tyndale Open Study Notes',
      'commentary',
      [
        for (var i = 1; i <= 66; i++)
          if (notes?.contains(i) ?? true) _two(i),
      ],
    ),
    CatalogueEntry.made(
      3,
      () => PackInfo(
        id: language == 'en' ? 'acai' : 'acai-$language',
        title:
            'People, places and things of the Bible (ACAI)'
            '${language == 'en' ? '' : ', in ${ubsLanguages[language]}'}',
        edition: 'Who and what is named in each verse, with a short description',
        language: language,
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'ACAI © 2025 Mission Mutual, 2024 BiblioNexus, CC BY-SA 4.0',
        source: 'https://github.com/BibleAquifer/ACAI',
        references: 'commentary',
      ),
    ),
  ],
  _hottp('en'),
  _hottp('fr'),
  CatalogueEntry(
    1,
    () => PackInfo(
      id: 'parallel-passages',
      title: 'Parallel passages of the Bible',
      edition: 'Parallel accounts and quotations in both Testaments, from Paratext',
      language: 'en',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'UBS Parallel Passage Database © 2023 United Bible Societies. CC BY-SA 4.0',
      source: 'https://github.com/ubsicap/ubs-open-license',
      references: 'commentary',
    ),
    (info, fetch) async => importParallels(
      await fetch(raw('$_ubsFiles/parallel passages/ParallelPassages.xml')),
      info,
    ),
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
      final book = _object(await fetch(raw('$base/moulavi/masnavi/daftar1/_cat.json')));
      final poems = (book['Poems'] as List<Object?>).cast<Map<String, Object?>>();
      final files = await fetch.all([for (final p in poems) raw('$base${p['FullUrl']}.json')]);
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
        raw(
          'OpenITI/0525AH/master/data/0505Ghazali/0505Ghazali.Munqidh/'
          '0505Ghazali.Munqidh.Shamela0009246-ara1',
        ),
      ),
      info,
    ),
  ),
  CatalogueEntry(
    260,
    () => PackInfo(
      id: 'edh',
      title: 'Epigraphic Database Heidelberg',
      edition: '81,883 Latin and Greek inscriptions of the Roman empire, by province',
      language: 'la',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Epigraphic Database Heidelberg; prepared by the Social Dynamics project, '
          'Aarhus University (P. Heřmánková), CC BY 4.0',
      source: 'https://doi.org/10.5281/zenodo.7303886',
      notes: const [
        'Abbreviations are resolved. A slash ends a line, and […] is a gap.',
        '`supplied:yes` finds what the editor restored.',
      ],
    ),
    (info, fetch) async {
      final reader = ObjectReader(), all = <Inscription>[];
      await for (final piece in fetch.pieces(
        Uri.parse(
          'https://zenodo.org/api/records/7303886/files/EDH_text_cleaned_2022-11-03.json/content',
        ),
        0,
        260361018,
      )) {
        for (final o in reader.add(piece)) {
          if (edhInscription(o) case final i?) all.add(i);
        }
      }
      return importInscriptions(all..sort((a, b) => a.ref.compareTo(b.ref)), info);
    },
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
  _inflection(24, 'grc', 'Ancient Greek'),
  _inflection(21, 'la', 'Latin'),
  _inflection(21, 'ar', 'Arabic'),
  _inflection(0.8, 'fa', 'Persian'),
  _inflection(12, 'de', 'German'),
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

/// The inflection tables of Wiktionary, to know more forms than the treebanks
/// have.
CatalogueEntry _inflection(num megabytes, String language, String name) => CatalogueEntry.made(
  megabytes,
  () => PackInfo(
    id: 'inflection-$language',
    title: '$name inflection',
    edition: 'More word forms for finding dictionary forms, as of December 2026',
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Contributors of the English Wiktionary, CC BY-SA 4.0. Read out by Wiktextract '
        '(Tatu Ylonen, LREC 2022), kaikki.org',
    source: 'https://en.wiktionary.org',
    references: 'forms',
  ),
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
    await fetch(raw('STEPBible/STEPBible-Data/master/Lexicons/${Uri.encodeComponent(file)}')),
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

/// The languages in which the United Bible Societies explain words. The
/// dictionary in English has the plain id, the others end in `-fr` and so on.
const ubsLanguages = {'en': 'English', 'fr': 'French', 'es': 'Spanish', 'pt': 'Portuguese'};

/// The books that have Aquifer Open Study Notes in Spanish.
const _spanishNotes = {
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  11,
  12,
  13,
  18,
  19,
  20,
  23,
  40,
  41,
  42,
  43,
  44,
  45,
  46,
  47,
  48,
  49, //
  50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66,
};

const _ubsFiles = 'ubsicap/ubs-open-license/cead258c2b143966d9890bbe8e38d375b5fff6a7';

CatalogueEntry _handbooks(String id, String language, String name) => CatalogueEntry(
  5,
  () => PackInfo(
    id: id,
    title: 'Animals, plants and things of the Bible, by their $name words',
    edition: 'UBS handbooks on fauna, flora and realia: 760 articles with advice for translators',
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Animals in the Bible; Plants and Trees in the Bible; Human-made Things in the Bible © '
        'United Bible Societies, 2025. Adapted from books by Edward R. Hope © 2005, Robert Koops '
        '© 2012 and Ray Pritz © 2009 United Bible Societies. CC BY-SA 4.0',
    source: 'https://github.com/ubsicap/ubs-open-license',
    references: 'lexicon',
    notes: const ['The pictures of the handbooks are left out.'],
  ),
  (info, fetch) async => importHandbooks(
    await fetch.all([
      for (final f in ['FAUNA', 'FLORA', 'REALIA'])
        raw('$_ubsFiles/flora-fauna-realia/XML/${f}_1.1_en.xml'),
    ]),
    info,
  ),
);

CatalogueEntry _hottp(String language) => CatalogueEntry(
  9,
  () => PackInfo(
    id: language == 'en' ? 'hottp' : 'hottp-$language',
    title: language == 'en'
        ? 'Hebrew Old Testament Text Project'
        : 'Hebrew Old Testament Text Project, in French',
    edition: 'Preliminary and Interim Report: 4,515 places where the Hebrew text is in doubt',
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Preliminary and Interim Report on the Hebrew Old Testament Text Project © United Bible '
        'Societies 1973-1980, 2003-2023. CC BY-SA 4.0',
    source: 'https://github.com/ubsicap/ubs-open-license',
    references: 'commentary',
    notes: const [
      'The letters say how likely the committee thought its reading: A very high probability, '
          'B some doubt, C considerable doubt, D highly uncertain.',
      'Square brackets: no Hebrew witness has this reading, it was inferred.',
    ],
  ),
  (info, fetch) async => importHottp(await fetch(raw('$_ubsFiles/HOTTP/HOTTP.XML')), info),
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
  String explainedIn,
) => CatalogueEntry(
  megabytes,
  () => PackInfo(
    id: explainedIn == 'en' ? id : '$id-$explainedIn',
    title: explainedIn == 'en' ? title : '$title, in ${ubsLanguages[explainedIn]}',
    edition: edition,
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution: attribution,
    source: 'https://github.com/ubsicap/ubs-open-license',
    references: 'lexicon',
  ),
  (info, fetch) async {
    const base = '$_ubsFiles/dictionaries';
    return importUbs(
      await fetch(raw('$base/$entries-$explainedIn.JSON')),
      await fetch(raw('$base/$domains-$explainedIn.JSON')),
      info,
    );
  },
);

Map<String, Object?> _object(String json) => jsonDecode(json) as Map<String, Object?>;

/// A work of the Bible Aquifer, whose [files] are in one folder for each
/// language.
CatalogueEntry _aquifer(
  num megabytes,
  String language,
  String id,
  String title,
  String original,
  String references,
  List<String> files,
) => CatalogueEntry(
  megabytes,
  () => PackInfo(
    id: language == 'en' ? id : '$id-$language',
    title: language == 'en' ? title : '$title, in ${ubsLanguages[language]}',
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Mission Mutual, adapted from $original © 2023 Tyndale House Publishers, CC BY-SA 4.0',
    source: 'https://github.com/BibleAquifer/${title.replaceAll(' ', '')}',
    references: references,
    numbering: references == 'commentary' ? 'eng' : null,
  ),
  (info, fetch) async {
    const folders = {'en': 'eng', 'fr': 'fra', 'es': 'spa', 'pt': 'por'};
    final base = 'BibleAquifer/${title.replaceAll(' ', '')}/main/${folders[language]}/json';
    final result = ImportResult(PackBuilder(info));
    for (final c in await fetch.all([for (final f in files) raw('$base/$f.content.json')])) {
      importAquifer(jsonDecode(c) as List<Object?>, result);
    }
    return result;
  },
);

/// The tractates of the Mishnah in each of its six orders.
const _tractates = {
  'Zeraim':
      'Berakhot,Peah,Demai,Kilayim,Sheviit,Terumot,Maasrot,Maaser Sheni,Challah,Orlah,Bikkurim',
  'Moed':
      'Shabbat,Eruvin,Pesachim,Shekalim,Yoma,Sukkah,Beitzah,Rosh Hashanah,Taanit,Megillah,Moed Katan,Chagigah',
  'Nashim': 'Yevamot,Ketubot,Nedarim,Nazir,Sotah,Gittin,Kiddushin',
  'Nezikin':
      'Bava Kamma,Bava Metzia,Bava Batra,Sanhedrin,Makkot,Shevuot,Eduyot,Avodah Zarah,Avot,Horayot',
  'Kodashim':
      'Zevachim,Menachot,Chullin,Bekhorot,Arakhin,Temurah,Keritot,Meilah,Tamid,Middot,Kinnim',
  'Tahorot':
      'Kelim,Oholot,Negaim,Parah,Tahorot,Mikvaot,Niddah,Makhshirin,Zavim,Tevul Yom,Yadayim,Oktzin',
};
