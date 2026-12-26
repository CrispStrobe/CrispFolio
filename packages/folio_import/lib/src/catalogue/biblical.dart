part of '../catalogue.dart';

const _cherith = 'Glosses © Cherith Analytics, by Andi Wu, CC BY 4.0';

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

final CatalogueEntry _sblgnt = CatalogueEntry(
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
);

final CatalogueEntry _nestle1904 = CatalogueEntry(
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
);

final CatalogueEntry _wlc = CatalogueEntry(
  17,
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
    await fetch.lines(
      Uri.parse(
        'https://media.githubusercontent.com/media/'
        'Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv',
      ),
    ),
    info,
  ),
  alsoMade: true,
);

final CatalogueEntry _mishnah = CatalogueEntry(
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
);

final CatalogueEntry _rashi = CatalogueEntry(
  2.8,
  () => PackInfo(
    id: 'rashi',
    title: 'Rashi on the Pentateuch',
    edition: 'with vowel points, M. Rosenbaum and A. M. Silbermann, London 1929-1934',
    language: 'he',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        "Pentateuch with Rashi's commentary by M. Rosenbaum and A. M. Silbermann, 1929-1934, "
        'digitized by Sefaria',
    source: 'https://github.com/Sefaria/Sefaria-Export',
    references: 'commentary',
    notes: const [
      'The words that Rashi explains are printed without points.',
      'Numbers has the points as corrected at Sefaria, which does not say by whom.',
    ],
  ),
  (info, fetch) async {
    const books = {
      'GEN': 'Genesis',
      'EXO': 'Exodus',
      'LEV': 'Leviticus',
      'NUM': 'Numbers',
      'DEU': 'Deuteronomy',
    };
    final files = await fetch.all([
      for (final book in books.values)
        Uri(
          scheme: 'https',
          host: 'storage.googleapis.com',
          pathSegments: [
            'sefaria-export', 'json', 'Tanakh', 'Rishonim on Tanakh', 'Rashi', 'Torah', //
            'Rashi on $book',
            'Hebrew',
            "Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. Silbermann"
                "${book == 'Numbers' ? ' -- corrected vocalization' : ', 1929-1934'}.json",
          ],
          // All have the same name.
          fragment: 'rashi-${book.toLowerCase()}.json',
        ),
    ]);
    return importVerseCommentary({
      for (final (i, code) in books.keys.indexed) code: files[i],
    }, info);
  },
  closedToBrowsers: true,
);

final CatalogueEntry _lxxSwete = CatalogueEntry(
  9.5,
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
  alsoMade: true,
);

final CatalogueEntry _bsb = CatalogueEntry(
  9,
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
  (info, fetch) async =>
      importBerean(await fetch.lines(Uri.parse('https://bereanbible.com/bsb_tables.tsv')), info),
  closedToBrowsers: true,
  alsoMade: true,
);

final List<CatalogueEntry> _bibles = [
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
  _bible('lxx-brenton', 'grcbrent', 'Septuaginta', 'L. C. L. Brenton, Greek text', 'grc', _greek),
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
];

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
