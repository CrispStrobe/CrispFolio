part of '../catalogue.dart';

// The notice must accompany every copy, including converted articles.
const _hebrewWordNetNotice = '''Copyright: 2007 Noam Ordan and Shuly Wintner.

Hebrew Wordnet

This software and database is being provided to you, the LICENSEE, by
the University of Haifa under the following license.  By obtaining,
using and/or copying this software and database, you agree that you
have read, understood, and will comply with these terms and
conditions:

 Permission to use, copy, modify and distribute this software and
 database and its documentation for any purpose and without fee or
 royalty is hereby granted, provided that you agree to comply with
 the following copyright notice and statements, including the
 disclaimer, and that the same appear on ALL copies of the software,
 database and documentation, including modifications that you make
 for internal use or for distribution.

Hebrew WordNet Copyright 2007 by Noam Ordan and Shuly Wintner.  All rights
reserved.

THIS SOFTWARE AND DATABASE IS PROVIDED "AS IS" AND the University of
Haifa MAKES NO REPRESENTATIONS OR WARRANTIES, EXPRESS OR IMPLIED.  BY
WAY OF EXAMPLE, BUT NOT LIMITATION, the University of Haifa MAKES NO
REPRESENTATIONS OR WARRANTIES OF MERCHANTABILITY OR FITNESS FOR ANY
PARTICULAR PURPOSE OR THAT THE USE OF THE LICENSED SOFTWARE, DATABASE
OR DOCUMENTATION WILL NOT INFRINGE ANY THIRD PARTY PATENTS,
COPYRIGHTS, TRADEMARKS OR OTHER RIGHTS.

The name of the University of Haifa may not be used in advertising or
publicity pertaining to distribution of the software and/or database.
Title to copyright in this software, database and any associated
documentation shall at all times remain with University of Haifa and
LICENSEE agrees to preserve same.''';

const _wiktionaryPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/6bfb7f25d7852e341220b57376fa36ffdf01be46/packs';

const _sedraPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4731337372d91b04b891721489c12ff02657a477/packs';

/// Read from raw GitHub because its archive domain limits cross-origin requests.
Stream<String> _laneTei(Loader fetch) async* {
  const files = <String>[
    r'$0',
    '_0',
    '_A0',
    '_D0',
    '_E0',
    '_H0',
    '_S0',
    '_T0',
    '_Y0',
    '_Y1',
    '_Z0',
    'a0',
    'b0',
    'd0',
    'f0',
    'g0',
    'h0',
    'h1',
    'j0',
    'k0',
    'k1',
    'l0',
    'l1',
    'm0',
    'm1',
    'n0',
    'n1',
    'q0',
    'q1',
    'q2',
    'r0',
    's0',
    't0',
    'v0',
    'w0',
    'w1',
    'x0',
    'z0',
  ];
  const base = 'alpheios-project/lan/7dd04e1182c13a4b0883978867d2a3b04616542a/db/lexica/ara/lan';
  const groupSize = 4;
  for (var start = 0; start < files.length; start += groupSize) {
    for (final part in await fetch.all([
      for (final name in files.skip(start).take(groupSize)) raw('$base/u$name.xml'),
    ])) {
      yield part;
    }
  }
}

String _two(int n) => '$n'.padLeft(2, '0');

const _step =
    'Data created by www.STEPBible.org based on work at Tyndale House Cambridge, CC BY 4.0';

const _wordsRevision = 'e958a5bbc17327884dacfcfe8ec5df789a30eaa4';
final CatalogueEntry _whitakerLa = CatalogueEntry(
  6.1,
  () => PackInfo(
    id: 'whitaker-la',
    title: 'Latin dictionary',
    edition: "Whitaker's WORDS, dictionary of Latin",
    language: 'la',
    licence: Licence.parse('LicenseRef-WORDS'),
    attribution: "Whitaker's WORDS by William A. Whitaker, under its permissive notice",
    source: 'https://github.com/mk270/whitakers-words/tree/$_wordsRevision',
    // The pinned source is unchanged. The importer now creates additional
    // articles for related forms and fixes two transposed definitions.
    revision: '$_wordsRevision+articles2',
    references: 'lexicon',
    notes: const ['Headwords are made from the stems and inflection numbers of the source.'],
  ),
  (info, fetch) async {
    final bytes = await fetch.bytes(raw('mk270/whitakers-words/$_wordsRevision/DICTLINE.GEN'));
    if (sha256.convert(bytes).toString() !=
        '8f6c0fc84d12859abc863eac84ddd49b7e039503855ca34c1d44a6e78abf7569') {
      throw FormatException('The text differs from the verified copy of ${info.title}');
    }
    return importWordsLexicon(ascii.decode(bytes), info);
  },
);

const _neuu = 'neuu-org/bible-dictionary-dataset';
const _neuuRevision = 'b8e82aa7ca847f4d97fb432cd965e398a111333c';
const _nave = 'bradystephenson/bible-data';
const _naveRevision = '720a8da6d220ff676e424c468069c7d67be2ca49';

CatalogueEntry _bibleDictionary(String work, String title, String source, int count, num size) {
  final letters = work == 'hitchcock' ? 'abcdefghijklmnopqrstuvz' : 'abcdefghijklmnopqrstuvwyz';
  final folder = 'data/02_sources/$work';
  return CatalogueEntry(
    size,
    () => PackInfo(
      id: 'bible-$work',
      title: title,
      language: 'en',
      licence: Licence.parse('CC-BY-4.0'),
      references: 'lexicon',
      source: 'https://github.com/$_neuu/tree/$_neuuRevision/$folder',
      revision: _neuuRevision,
      attribution:
          '$title · NEUU, Bible Dictionary Dataset (2026), CC BY 4.0. '
          'Converted to CrispFolio from source-specific definitions.',
    ),
    (info, fetch) async {
      final files = await fetch.all([
        for (final letter in letters.split('')) raw('$_neuu/$_neuuRevision/$folder/$letter.json'),
      ]);
      return importBibleDictionary(info, files, source, count, empty: work == 'smith' ? 73 : 0);
    },
  );
}

final _naveTopics = CatalogueEntry(
  1.5,
  () => PackInfo(
    id: 'bible-nave',
    title: 'Nave’s Topical Bible',
    language: 'en',
    licence: Licence.parse('CC-BY-4.0'),
    references: 'lexicon',
    source: 'https://github.com/$_nave/blob/$_naveRevision/NavesTopicalDictionary.csv',
    revision: _naveRevision,
    attribution:
        'Nave’s Topical Bible · Brady Stephenson, BibleData, CC BY 4.0. '
        'Converted to CrispFolio from NavesTopicalDictionary.csv.',
  ),
  (info, fetch) async {
    final url = raw('$_nave/$_naveRevision/NavesTopicalDictionary.csv');
    return importNave(info, await fetch.lines(url));
  },
);

final List<CatalogueEntry> _lexiconsAndCommentaries = [
  _bibleDictionary('easton', 'Easton’s Bible Dictionary', 'EAS', 3962, 5.8),
  _bibleDictionary('smith', 'Smith’s Bible Dictionary', 'SMI', 4561, 5),
  _bibleDictionary('hitchcock', 'Hitchcock’s Bible Names Dictionary', 'HIT', 2619, 0.7),
  _bibleDictionary('hastings', 'Hastings’ Dictionary of the Bible', 'HAS', 5033, 6.3),
  _bibleDictionary('schaff', 'Schaff’s Dictionary of the Bible', 'SCH', 4725, 5.9),
  _naveTopics,
  _abbottSmith,
  CatalogueEntry(
    1,
    () => PackInfo(
      id: 'hebrew-wordnet',
      title: 'Hebrew WordNet',
      edition: 'Modern Hebrew definitions and synonyms from Open Multilingual WordNet',
      language: 'he',
      licence: Licence.parse('LicenseRef-Hebrew-WordNet'),
      attribution: _hebrewWordNetNotice,
      source:
          'https://github.com/omwn/omw-data/tree/406bf83b3c507a3d1f26e88252d5d66893fd36bf/wns/heb',
      references: 'lexicon',
    ),
    (info, fetch) async => importHebrewWordNet(
      await fetch(
        raw('omwn/omw-data/406bf83b3c507a3d1f26e88252d5d66893fd36bf/wns/heb/wn-data-heb.tab'),
      ),
      info,
    ),
  ),
  _hebrewStrong,
  _jastrow,
  _radakShorashim,
  _seferHeArukh,
  _fuerstEn,
  _bdbUnabridged,
  _geseniusBuhlIndexDe,
  _geseniusHebrewEn,
  _geseniusTregellesEn,
  _geseniusBuhlDe,
  _geseniusBuhlEn,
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
  _thayerGrc,
  _autenrieth,
  _strongsGreek,
  _sophocles,
  _dodsonLexicon,
  _perseusLexicon(
    31,
    'lsj-full',
    'Greek-English Lexicon (Liddell, Scott, Jones), complete',
    'Ninth edition, 1940: 116,000 words with their places, from Homer to late antiquity',
    'grc',
    'Henry George Liddell and Robert Scott, A Greek-English Lexicon, revised by Sir Henry Stuart '
        'Jones with the assistance of Roderick McKenzie, Oxford 1940',
  ),
  _perseusLexicon(
    20,
    'lewis-short',
    'A Latin Dictionary (Lewis and Short)',
    'Edition of 1879: 51,000 words with their places, from the beginnings to the Church Fathers',
    'la',
    'Charlton T. Lewis and Charles Short, A Latin Dictionary, Oxford 1879',
  ),
  CatalogueEntry(
    4.9,
    () => PackInfo(
      id: 'elementary-lewis',
      title: 'An Elementary Latin Dictionary',
      author: 'Charlton T. Lewis',
      edition: 'Elementary Lewis 1890 · Perseus TEI',
      language: 'la',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution:
          'Charlton T. Lewis, An Elementary Latin Dictionary (New York 1890). Text provided by '
          'Perseus Digital Library, http://www.perseus.tufts.edu, CC BY-SA 4.0. Converted for '
          'CrispFolio. Corrections: https://github.com/PerseusDL/lexica',
      source: 'https://github.com/PerseusDL/lexica',
      revision: '1c34cdf756c63cf37db61bd366d733431dbd7aa0',
      references: 'lexicon',
      notes: const [
        'Pinned XML SHA-256 f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e.',
        'Digitised from the printed book, with some errors in numbers and capitals.',
      ],
    ),
    (info, fetch) async {
      final bytes = await fetch.bytes(
        raw(
          'PerseusDL/lexica/${info.revision}/CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml',
        ),
      );
      if (bytes.length != 14537285 ||
          sha256.convert(bytes).toString() !=
              'f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e') {
        throw FormatException('Dictionary verification failed: ${info.id}');
      }
      final result = importElementaryLewis(utf8.decode(bytes), info);
      if (result.pack.passageCount != 17582) {
        throw FormatException('Incomplete dictionary: ${info.id}');
      }
      return result;
    },
    alsoMade: true,
    madeAt: _elementaryLewisPacks,
  ),
  _elyot,
  _ramminger,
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
  _wiktionary(10, 'wikt-grc', 'grc', 'Ancient Greek', madeAt: _wiktionaryPacks),
  _wiktionary(1, 'wikt-grc-de', 'grc', 'Ancient Greek', german: true, madeAt: _wiktionaryPacks),
  _pape1864Ocr,
  _bretschneider1840Ocr,
  _alexandre1861Ocr,
  _wiktionary(9, 'wikt-la', 'la', 'Latin'),
  _wiktionary(5, 'wikt-la-de', 'la', 'Latin', german: true, madeAt: _wiktionaryPacks),
  _freeDictLatDeu,
  _freeDictLatEng,
  _ingerslevDe,
  _georges1843,
  _doederleinSynonymes,
  _doederleinSynonymesFr,
  _quicherat1892Ocr,
  _latinWordNet,
  _horaeLatinae,
  _camenaGesner1749,
  _camenaNolte1744,
  _camenaJunius1606,
  _camenaDausque1677,
  _camenaHackspan1664,
  _camenaKahl1612,
  _camenaHofmannNomenclator1698,
  _camenaDuCange1710,
  _camenaTixier1607,
  _camenaWeinrich1677,
  _camenaKoenig1678,
  _camenaManutiusAdagia1603,
  _camenaTeissier1686,
  _camenaAlegambe1643,
  _camenaLycosthenes1602,
  _camenaPenaLobel1571,
  _camenaGiovio1596,
  _camenaLycosthenesParabolae1602,
  _camenaRossi1645,
  _camenaLonitzer1551,
  _camenaCartari1581,
  _camenaDupuy1634,
  _camenaPexenfelderJuridica1704,
  _camenaPexenfelderDeLa1704,
  _camenaLauterbachCompendium,
  _camenaLotichius1625,
  _camenaBeze1580,
  _camenaReusner1719,
  _camenaJuniusAppendix1606,
  _camenaKahlAppendix1612,
  _camenaJonston1650,
  _camenaSjPrivilegia1615,
  _camenaBartholin1660,
  _camenaPexenfelderApparatus1670,
  _camenaZwinger1724,
  _duCange1736Ocr,
  _forcelliniDeVitOcr,
  _smithHall1871Ocr,
  _smithHallEnLa,
  _steingass1882EnArOcr,
  _forcellini1828,
  _wiktionary(5, 'wikt-he', 'he', 'Hebrew', madeAt: _wiktionaryPacks),
  _wiktionary(1, 'wikt-arc', 'arc', 'Aramaic', madeAt: _wiktionaryPacks),
  _wiktionary(1, 'wikt-syc', 'syc', 'Classical Syriac', madeAt: _wiktionaryPacks),
  _payneSmith1903Ocr,
  CatalogueEntry(
    14.6,
    () => PackInfo(
      id: 'sedra-syriac',
      title: 'Sedra Syriac Lexicon',
      author: 'George A. Kiraz & James Bennett (eds.)',
      edition: 'Sedra V · release 5.0 (2026)',
      language: 'syc',
      licence: Licence.parse('CC-BY-NC-4.0'),
      attribution:
          'Sedra, edited by George A. Kiraz and James Bennett. Beth Mardutho: The Syriac '
          'Institute. Data release 5.0 (2026). https://sedra.bethmardutho.org/releases/v5.0/ · '
          'CC BY-NC 4.0 (incorporating lexical citations to Payne Smith, Margoliouth, Brock & '
          'Kiraz, Brockelmann, Bar Bahlul, Costaz, Audo, and Manna).',
      source: 'https://sedra.bethmardutho.org/releases/v5.0/',
      revision: 'v5.0',
      references: 'lexicon',
      notes: const [
        'Tier B CC BY-NC 4.0: opt-in download only, excluded from store builds.',
        '33,445 verified non-merged Syriac lexemes with 57,724 distinct senses, vocalized headwords, '
            'consonantal lemmas, 3,465 roots, 67,692 multilingual glosses, and 3,078 etymologies.',
      ],
    ),
    (info, fetch) async {
      const base = 'https://sedra.bethmardutho.org/releases/v5.0';
      const tables = <String, (int bytes, String sha256)>{
        'sources': (1550, '08b5cef1e004a8f527878a4d816fcd062dd001b00bcde1388c2d45b9b5cd9eaf'),
        'category_types': (303, '74620eb39e08ef65cc06efcf1e0996c66e9e8b2fe6292666f8d21f37a41859e5'),
        'languages': (332, '28661c78e5982ded713069490875c2cb4581483a4ddebd8418b9d04286669c22'),
        'roots': (138518, 'c17f39771522b5ded20b086f65424d1fc7a7bc390548f132fd21f174ae8bd905'),
        'lexemes': (2274532, '43b40090c642cc4b8baf147c095f0f37452663c0b86e283ecbaba0652b34802d'),
        'glosses': (1500772, 'e533ea9b5d089ee20b8ebaeca4941a8cc49bea77dedd1d07fa8317b36f5575cb'),
        'etymologies': (49146, '53f5c308e110dc6a96c087503a723fa15dd3b26e4f3f9727fc0caddb71cf698a'),
      };
      final decoded = <String, String>{};
      for (final entry in tables.entries) {
        final bytes = await fetch.bytes(Uri.parse('$base/${entry.key}.jsonl.gz'));
        final (expectedBytes, expectedSha) = entry.value;
        if (bytes.length != expectedBytes || sha256.convert(bytes).toString() != expectedSha) {
          throw FormatException('Dictionary verification failed: ${info.id}');
        }
        decoded[entry.key] = utf8.decode(const GZipDecoder().decodeBytes(bytes));
      }
      final result = importSedraV(
        lexemesJsonl: decoded['lexemes']!,
        glossesJsonl: decoded['glosses']!,
        rootsJsonl: decoded['roots']!,
        sourcesJsonl: decoded['sources']!,
        categoryTypesJsonl: decoded['category_types']!,
        languagesJsonl: decoded['languages']!,
        etymologiesJsonl: decoded['etymologies']!,
        info: info,
      );
      if (result.pack.passageCount != 33445) {
        throw FormatException('Incomplete dictionary: ${info.id}');
      }
      return result;
    },
    madeAt: _sedraPacks,
    madeSha256: '639c65ceccfa2de972082236151f9c1f8ffdb632e0e76e65a3ed416a81ad72d8',
    alsoMade: true,
  ),
  CatalogueEntry(
    58,
    () => PackInfo(
      id: 'lane-ar',
      title: 'Lane’s Arabic–English Lexicon',
      edition: 'Alpheios TEI edition, articles by headword',
      language: 'ar',
      licence: Licence.parse('CC-BY-SA-3.0-US'),
      attribution:
          'Edward William Lane, An Arabic-English Lexicon (Williams and Norgate, 1863). '
          'Digitized by the Perseus Digital Library at Tufts University and corrected by '
          'the Alpheios Project. CC BY-SA 3.0 US '
          '(https://creativecommons.org/licenses/by-sa/3.0/us/). '
          'CrispFolio extracts headwords, root headings and plain-text senses from the TEI.',
      source: 'https://github.com/alpheios-project/lan',
      references: 'lexicon',
    ),
    (info, fetch) => importLane(_laneTei(fetch), info),
    madeAt: CatalogueEntry.arabicPacks,
    alsoMade: true,
  ),
  CatalogueEntry.made(
    4.2,
    qamusInfo,
    madeAt: '${CatalogueEntry.readingPacks}/qamus-1',
    madeSha256: '16c78352d756bd7ef14d1a915f3590de90798f9b5f8e60362b032018917e0b72',
  ),
  CatalogueEntry(
    31,
    () => PackInfo(
      id: 'lisan-ar',
      title: 'Lisān al-ʿArab',
      edition: 'Dār Ṣādir via OpenITI, marked root articles',
      language: 'ar',
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution:
          'Ibn Manẓūr, Lisān al-ʿArab, Dār Ṣādir. OpenITI Shamela0001687-ara1, '
          'annotated by SP Loynes and reviewed by HRH. CC BY-NC-SA 4.0 '
          '(https://creativecommons.org/licenses/by-nc-sa/4.0/). '
          'CrispFolio extracts marked root articles and removes OpenITI editorial markup.',
      source:
          'https://github.com/OpenITI/0725AH/tree/1c14df8ff4ca37622d678a3a7e76f915848f3f88/'
          'data/0711IbnManzurIfriqi/0711IbnManzurIfriqi.LisanCarab',
      references: 'lexicon',
    ),
    (info, fetch) async => importLisanOpenIti(
      await fetch.lines(
        raw(
          'OpenITI/0725AH/1c14df8ff4ca37622d678a3a7e76f915848f3f88/'
          'data/0711IbnManzurIfriqi/0711IbnManzurIfriqi.LisanCarab/'
          '0711IbnManzurIfriqi.LisanCarab.Shamela0001687-ara1.mARkdown',
        ),
      ),
      info,
    ),
    madeAt: CatalogueEntry.arabicPacks,
    alsoMade: true,
  ),
  CatalogueEntry(
    5.1,
    () => PackInfo(
      id: 'arabic-chainbank',
      title: 'Arabic ChainBank',
      edition: 'Version 1.3, derivational word families',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Reham Marzouk, Sondos Krouna and Nizar Habash, Arabic ChainBank, CC BY 4.0. '
          'Grouped by headword and formatted as dictionary articles by CrispFolio.',
      source: 'https://github.com/CAMeL-Lab/ArabicChainBank',
      references: 'lexicon',
    ),
    (info, fetch) async => importArabicChainBank(
      await fetch(
        raw(
          'CAMeL-Lab/ArabicChainBank/d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5/'
          'chainbank/chainbank_v1.3.csv',
        ),
      ),
      info,
    ),
    madeAt: CatalogueEntry.arabicPacks,
    alsoMade: true,
  ),
  CatalogueEntry(
    2,
    () => PackInfo(
      id: 'arabic-wordnet',
      title: 'Arabic WordNet',
      edition: 'Arabic synonym groups from Open Multilingual WordNet',
      language: 'ar',
      licence: Licence.parse('CC-BY-SA-3.0'),
      attribution:
          'Abouenour Lahsen, Karim Bouzoubaa and Paolo Rosso © 2015. '
          'Musa Alkhalifa and Sabri Elkateb © 2007. CC BY-SA 3.0. '
          'Open Multilingual WordNet data grouped into articles by CrispFolio.',
      source: 'https://omwn.org/omw1.html',
      references: 'lexicon',
    ),
    (info, fetch) async => importArabicWordNet(
      await fetch(
        raw(
          'omwn/omw-data/406bf83b3c507a3d1f26e88252d5d66893fd36bf/'
          'wns/arb/wn-data-arb.tab',
        ),
      ),
      info,
    ),
    madeAt: CatalogueEntry.arabicPacks,
    alsoMade: true,
  ),
  CatalogueEntry(
    4,
    () => PackInfo(
      id: 'arabic-verb-tables',
      title: 'Arabic Verb Tables',
      edition: 'Attested verb patterns and transitivity by root',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'Marwan Bawwab and Yahya Mir Alam, tables prepared for publication by Michel '
          'Bakni and Wael Tellat, CC BY 4.0. Grouped by root with English labels by CrispFolio.',
      source: 'https://github.com/M-Bakni/arabic-morphology',
      references: 'lexicon',
    ),
    (info, fetch) async => importArabicVerbTables(
      await fetch.all([
        for (final form in const [
          'الثلاثية المجردة',
          'الثلاثية المزيدة',
          'الرباعية المجردة',
          'الرباعية المزيدة',
        ])
          raw(
            'M-Bakni/arabic-morphology/1ec1d8e2bb36e7c1c850d733d784587b61859071/'
            'data/json/جدول الأفعال $form.json',
          ),
      ]),
      info,
    ),
    madeAt: CatalogueEntry.arabicPacks,
    alsoMade: true,
  ),
  _qamus,
  _freeDictAraEng,
  _wiktionary(10, 'wikt-ar', 'ar', 'Arabic', madeAt: _wiktionaryPacks),
  _steingass1884Ocr,
  _kazimirski1860Ocr,
  _wahrmundArDe,
  _freytag1837Ocr,
  _wahrmund1887ArDeOcr,
  _wiktionary(6, 'wikt-fa', 'fa', 'Persian', madeAt: _wiktionaryPacks),
  _dehkhodaFaEn,
  _steingass1892FaOcr,
  _steingass1892Ocr,
  _sen1841Ocr,
  _barb1886Ocr,
  _senFaEn,
  _zenker1866Ocr,
  _vullers1855Ocr,
  _vullers1864Vol2Ocr,
  _freeDictTurEng,
  _freeDictTurDeu,
  _wiktionary(4, 'wikt-ota', 'ota', 'Ottoman Turkish', madeAt: _wiktionaryPacks),
  _redhouseOtaEn,
  _wiktionary(10, 'wikt-tr', 'tr', 'Turkish', madeAt: _wiktionaryPacks),
  _wiktionary(1, 'wikt-tr-de', 'tr', 'Turkish', german: true, madeAt: _turkishPacks),
  _wiktionary(1, 'wikt-ar-de', 'ar', 'Arabic', german: true, madeAt: _turkishPacks),
  _wiktionary(6, 'wikt-sa', 'sa', 'Sanskrit', madeAt: _sanskritPacks),
  _wiktionary(4, 'wikt-enm', 'enm', 'Middle English', madeAt: _middleEnglishPacks),
  _wiktionary(1, 'wikt-dum', 'dum', 'Middle Dutch', madeAt: _middleEnglishPacks),
  _wiktionary(10, 'wikt-el', 'el', 'Greek', madeAt: _modernGreekPacks),
  _wiktionary(1, 'wikt-el-de', 'el', 'Greek', german: true, madeAt: _modernGreekPacks),
  _freeDictEllLat,
  _freeDictEllDeu,
  _freeDictEllEng,
  _freeDictDeuLat,
  _freeDictEngLat,
  _wiktionary(1, 'wikt-pi', 'pi', 'Pali', madeAt: _paliPacks),
  _wiktionary(1, 'wikt-got', 'got', 'Gothic', madeAt: _ancientPacks),
  _wiktionary(2, 'wikt-non', 'non', 'Old Norse', madeAt: _ancientPacks),
  _wiktionary(2, 'wikt-fro', 'fro', 'Old French', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-frm', 'frm', 'Middle French', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-akk', 'akk', 'Akkadian', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-sux', 'sux', 'Sumerian', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-uga', 'uga', 'Ugaritic', madeAt: _ancientPacks),
  _wiktionary(5, 'wikt-ang', 'ang', 'Old English', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-egy', 'egy', 'Egyptian', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-peo', 'peo', 'Old Persian', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-hit', 'hit', 'Hittite', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-sga', 'sga', 'Old Irish', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-osx', 'osx', 'Old Saxon', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-cu', 'cu', 'Old Church Slavonic', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-orv', 'orv', 'Old East Slavic', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-pro', 'pro', 'Old Occitan', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-mga', 'mga', 'Middle Irish', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-wlm', 'wlm', 'Middle Welsh', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-nci', 'nci', 'Classical Nahuatl', madeAt: _ancientPacks),
  _wiktionary(1, 'wikt-cop', 'cop', 'Coptic', madeAt: _wiktionaryPacks),
  _wiktionary(1, 'wikt-gmh', 'gmh', 'Middle High German', madeAt: _wiktionaryPacks),
  _wiktionary(1, 'wikt-goh', 'goh', 'Old High German', madeAt: _wiktionaryPacks),
  _wiktionary(34, 'wikt-de', 'de', 'German', german: true),
  CatalogueEntry.made(
    25,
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
    madeAt: 'https://crispstrobe.github.io/CrispFolio/readings/wordnet-ili-v1',
    madeSha256: 'b64602467cf8a53368461570fcfcf2fa0ab0347d2e17c5435af57c93fe3bf9b9',
  ),
  _wahrmund1870Ocr,
  CatalogueEntry.made(
    33,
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
    madeAt: 'https://crispstrobe.github.io/CrispFolio/readings/wordnet-ili-v1',
    madeSha256: 'd11996d751792b650cac2434d46f6fb022cb2bda978c05a9805f30a0f95ce802',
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
  // The server of the source does not give it to web pages.
  CatalogueEntry(
    4.4,
    () => PackInfo(
      id: 'cross-references',
      title: 'Cross-references of the Bible',
      edition:
          '340,000 places that belong together, most from the Treasury of Scripture Knowledge, '
          'with the votes of readers',
      language: 'en',
      licence: Licence.parse('CC-BY-4.0'),
      attribution:
          'OpenBible.info, CC BY, drawing on the Treasury of Scripture Knowledge. Places that most '
          'readers found wrong are left out',
      source: 'https://www.openbible.info/labs/cross-references/',
      references: crossReferences,
      numbering: 'eng',
    ),
    (info, fetch) async => importCrossReferences(
      const LineSplitter().convert(
        (await fetch.zip(
          Uri.parse('https://a.openbible.info/data/cross-references.zip'),
          '.txt',
        )).single,
      ),
      info,
    ),
    alsoMade: true,
  ),
];

final List<CatalogueEntry> _formsAndInflections = [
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
];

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
  (info, fetch) async =>
      importStepLexicon(await fetch(raw('STEPBible/STEPBible-Data/master/Lexicons/$file')), info),
);

/// The commit of `PerseusDL/lexica` that the packs of its dictionaries are made of.
const perseusLexica = '1c34cdf756c63cf37db61bd366d733431dbd7aa0';

CatalogueEntry _perseusLexicon(
  int megabytes,
  String id,
  String title,
  String edition,
  String language,
  String book,
) => CatalogueEntry.made(
  megabytes,
  () => PackInfo(
    id: id,
    title: title,
    edition: edition,
    language: language,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        '$book. Text provided by Perseus Digital Library, http://www.perseus.tufts.edu, with '
        'funding from The National Endowment for the Humanities, CC BY-SA 4.0. Converted for '
        'CrispFolio: one line for each meaning, other spellings lead to their article',
    source: 'https://github.com/PerseusDL/lexica',
    references: 'lexicon',
    notes: const ['Digitised from the printed book, with some errors in numbers and capitals.'],
  ),
  madeAt: _perseusPacks,
);

const _perseusPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/b50996a73ef3451db3fa59fe619ed6ab05d25beb/packs';
const _elementaryLewisPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/443344e24bcd844c3385c53c80ffa0c16099b994/packs';
const _turkishPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/bb8c70692e325b0396517d2f18b19879a1e98b92/packs';
const _sanskritPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/bb8c70692e325b0396517d2f18b19879a1e98b92/packs';
const _middleEnglishPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/bb8c70692e325b0396517d2f18b19879a1e98b92/packs';
const _modernGreekPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/bb8c70692e325b0396517d2f18b19879a1e98b92/packs';
const _paliPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/bb8c70692e325b0396517d2f18b19879a1e98b92/packs';
const _ancientPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/bb8c70692e325b0396517d2f18b19879a1e98b92/packs';

CatalogueEntry _wiktionary(
  int megabytes,
  String id,
  String language,
  String name, {
  bool german = false,
  String? madeAt,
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
  madeAt: madeAt ?? CatalogueEntry.ourPacks,
);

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

/// Optional attributed excerpts, distributed separately under share-alike.
PackInfo qamusInfo() => PackInfo(
  id: 'qamus-ar',
  title: 'al-Qāmūs al-muḥīṭ · القاموس المحيط',
  edition: 'ILC4CLARIN · selected Arabic articles from 26 sections',
  language: 'ar',
  licence: Licence.parse('CC-BY-SA-4.0'),
  attribution:
      'Al-Fīrūzābādī. Digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi. '
      'ILC4CLARIN ILC-98, ILC-101 and ILC-105 through ILC-128. Selected Arabic articles '
      'reformatted by CrispFolio, without the automatic translation links. '
      'CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/',
  source: 'https://hdl.handle.net/20.500.11752/ILC-97',
  references: 'lexicon',
);
