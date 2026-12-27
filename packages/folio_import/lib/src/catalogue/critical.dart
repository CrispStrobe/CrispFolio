part of '../catalogue.dart';

final _critical = <CatalogueEntry>[
  _edition(
    'asv',
    'eng-asv',
    "American Standard Version (1901)",
    'en',
    'eng',
    2.9,
    '323a8ef3833dec79ecb06b00b51426224d3abb4251731bbb72d41588b5f939fc',
  ),
  _edition(
    'web',
    'eng-web',
    "World English Bible Classic",
    'en',
    'eng',
    3.2,
    'd0b30b78a6ebe969e9ff3c3d98fc1d8c1b8cc8857975e9655b7f9f555bde6fa1',
  ),
  _edition(
    'bbe',
    'engBBE',
    "Bible in Basic English",
    'en',
    'eng',
    2.9,
    'dbf6a8f322ef8c722d4534cbfe50f2bdb76fcb0de480127c4be5705be7ee9d70',
  ),
  _edition(
    'darby',
    'engDBY',
    "Darby Translation",
    'en',
    'eng',
    2.8,
    'db6fa9a0721ab53dc08e51d92cfded838c0f35587b48203d191582526e717e04',
  ),
  _edition(
    'geneva1599',
    'enggnv',
    "Geneva Bible (1599)",
    'en',
    'eng',
    1.4,
    '6aae30b11e5a907ec237fb6146471f2acae10017b052358599261db9604a8cec',
  ),
  _edition(
    'msb',
    'engmsb',
    "Majority Standard Bible",
    'en',
    'eng',
    2.8,
    '026ddd492d6f85da14f39c4566115f51036f2711a3f28e1f2d9330fce587f249',
  ),
  _edition(
    'rv',
    'eng-rv',
    "Revised Version with Apocrypha (1895)",
    'en',
    'eng',
    3.2,
    '835257d5521af992c6dcb01820b7778750fa7fb5e38ef71e113e8aa919a805e9',
  ),
  _edition(
    'webster',
    'engwebster',
    "Webster Bible (1833)",
    'en',
    'eng',
    1.4,
    '37bc5169dc822cb155ac8cb1474f52334ecd5aadbbc08a67f761def52b37c622',
  ),
  _edition(
    'wmb',
    'engwmb',
    "World Messianic Bible",
    'en',
    'eng',
    2.9,
    'a865c214ce3019ba6cbf6d92ad992932736f6620058b84fec816bcec9ec0a10d',
  ),
  _edition(
    'jps1917',
    'engjps',
    "Jewish Publication Society Tanakh (1917)",
    'en',
    'eng',
    1.1,
    '469d507afee4db9c089c2066d5e2328cdf0341d1bdf095993375708c9dcf1687',
  ),
  _edition(
    'leeser',
    'englee',
    "Isaac Leeser Tanakh",
    'en',
    'eng',
    1.1,
    '5b4072b1bf03c2bc7155d6c5739846fcf4102b52b21dff38b5af2a43b78d9475',
  ),
  _edition(
    'onkelos',
    'engoke',
    "Targum Onkelos · Etheridge",
    'en',
    'eng',
    0.3,
    'a3b3a27df04c0beffe21bc92f3db211a03f0137cc1d541155e438793e8397e67',
  ),
  _edition(
    'tyndale1534',
    'engtnt',
    "Tyndale New Testament (1534)",
    'en',
    'eng',
    0.4,
    'c0c09adb09c025acae7c78e0afd0580a0f55074e5e1612eddbd46a6de5e8a423',
  ),
  _edition(
    'wycliffe',
    'engWycliffe',
    "Wycliffe Bible · Pentateuch and Gospels",
    'en',
    'eng',
    0.4,
    'e6bbbdccadf8393b6e92a69b7c74f6f4e7a1857b80f609d9227502155a45361c',
  ),
  _edition(
    'tr',
    'grctr',
    "Textus Receptus · Stephanus, Elzevir, Scrivener",
    'grc',
    'eng',
    0.8,
    'ea9895fbf2131bc176d3aeb47d35e4cf34ae1b736f7f8fc935e13f252cb24a16',
  ),
  _edition(
    'byz',
    'grcmt',
    "Byzantine Textform · Robinson–Pierpont (2018)",
    'grc',
    'eng',
    0.9,
    'f30c99fdbf7ff7db031406474142e0cec31b689cd49f9bff5ab997c3937bca9b',
  ),
  _edition(
    'patriarchal',
    'grcbyz',
    "Patriarchal Greek New Testament (1904, corrected)",
    'grc',
    'eng',
    0.8,
    '5d92cf7f0de0bf55ed55384585e59b87a84a66c9e8bb070d8f730b44b9366933',
  ),
  _edition(
    'tischendorf',
    'grc-tisch',
    "Tischendorf VIII",
    'grc',
    'eng',
    1.2,
    'a9bda2d33cc096dda08f903d53cecffbdea3f1a34d7dd948b305f72371c1644f',
  ),
  _edition(
    'tcgnt',
    'grctcgnt',
    "Text-Critical Greek New Testament",
    'grc',
    'eng',
    1.0,
    'a122af3e160b08a488b0dde36185b0d4db0ce94e41275812d34e98ea0ee051ac',
  ),
  _edition(
    'tcent',
    'engtcent',
    "Text-Critical English New Testament",
    'en',
    'eng',
    0.8,
    'f05aae5cf2bb9af5fb0f6d6778d0fb7aaf33c6ca2b106fde01fccb9e7c776791',
  ),
  _edition(
    'fbv',
    'engfbv',
    "Free Bible Version",
    'en',
    'eng',
    3.1,
    '1df6c996ed7d09a1c7b9393ef5bf746dcff05b61aaac85cb6d04177a4c0c6de7',
  ),
  _edition(
    'ulb',
    'engULB',
    "Unlocked Literal Bible",
    'en',
    'eng',
    1.5,
    'ea772e7acaa52eb81dac2993c039a67f2c06600a07d5626d6fccb46952e696f1',
  ),
  _edition(
    'cuvs',
    'cmn-cu89s',
    "新标点和合本",
    'zh-Hans',
    'eng',
    1.4,
    '14fd2aeba297a18d4c80cb10c54d173b149d1cd0fab7f9061167975f15707f4d',
  ),
  _edition(
    'cuvt',
    'cmn-cu89t',
    "新標點和合本",
    'zh-Hant',
    'eng',
    1.4,
    'e4c54b52332e44808d812378729b814d0597ea32c0515347e001a9db764eab88',
  ),
  _edition(
    'bpm',
    'porbrbsl',
    "Bíblia Portuguesa Mundial",
    'pt',
    'eng',
    1.9,
    '2018bcd6b6f4661954baa1cbf1049750f18d087a2ebf8a8a1794d4f265f10a1e',
  ),
  _edition(
    'riveduta',
    'ita1927',
    "Riveduta (1927)",
    'it',
    'eng',
    1.5,
    'b27ccb5179c6c4cd1929c3f278e14d11d233c823faaf5f89cdcc269c3ee21cca',
  ),
  _edition(
    'synodal',
    'russyn',
    "Синодальный перевод",
    'ru',
    'eng;PSA=vul',
    1.6,
    '4bbcb125faab8447410d3d97092fa7c88cda7472e2326910ee4d0705452af8a6',
  ),
  _edition(
    'dutch1917',
    'nld',
    "De Heilige Schrift (1917)",
    'nl',
    'eng',
    1.5,
    '271e53d62a1cece553210149ee48e29becd265ad8b5671c63dea22c6e2bc5023',
  ),
  _edition(
    'korean1910',
    'kor',
    "한국어 성경 (1910)",
    'ko',
    'eng',
    1.4,
    'eabaf650db241985975e2e374e660d650c72d757ea03682fb5dd8decf9f9e7ec',
  ),
  _edition(
    'jpnm',
    'jpnm',
    "フリーダム・バイブル",
    'ja',
    'eng',
    1.6,
    '51a374046e3a9a859572400c882c792947e800bfbfa97abc090f6c2172ce1196',
  ),
  _edition(
    'vie1923',
    'vie1934',
    "Kinh Thánh (1923)",
    'vi',
    'eng',
    1.5,
    'c962dfcbbf0481f409d60dd830a52a7305c80e73c0abc81055d22d1df8251455',
  ),
  _edition(
    'thafb',
    'thafb',
    "พระคัมภีร์แห่งเสรีภาพ",
    'th',
    'eng',
    1.9,
    'd47d218f56a449efa244da61a5920ffc14f9ed5728d7982cb983add8b361ad66',
  ),
  _edition(
    'kulish',
    'ukr1871',
    "Біблія · Куліш і Пулюй",
    'uk',
    'eng',
    1.7,
    'a4444566803d9c01bcca83fd7e8f2a8f79d40368f35c92d97515398d9af616a4',
  ),
  _edition(
    'cornilescu',
    'ron1924',
    "Cornilescu (1924, Cyrillic)",
    'ro',
    'eng',
    1.7,
    '424b0035e59f1a870a6f7f51fdebf5484c7d3c6e417daf7eb795bf1203d626e9',
  ),
  _edition(
    'kralicka',
    'ces1613',
    "Bible Kralická (1613)",
    'cs',
    null,
    1.5,
    'f1317c9f1c48b2d1d95511cf70183f267ed3d06b0e837e99ef6089c2d2b43692',
  ),
  _edition(
    'srp1868',
    'srp1868',
    "Свето писмо (1868)",
    'sr',
    'eng',
    1.6,
    '6e87b61b2bcf21f73118fc9825adb2f6b06a03f68f5833f34e1e521c191accad',
  ),
  _edition(
    'londona',
    'epo',
    "Londona Biblio",
    'eo',
    'eng',
    1.3,
    '8462cf79ec1ee26d7185bc8eefbf3e38604810b413ac2a35bc9379d9c035146c',
  ),
  _edition(
    'haw1868',
    'haw1868',
    "Baibala Hemolele (1868)",
    'haw',
    'eng',
    1.4,
    'e1918ff7307b6e4f86bb80c5f4796c1322091e630abe9587c7a59881ded6546d',
  ),
  _edition(
    'bibla',
    'hat',
    "Bib La",
    'ht',
    'eng',
    1.4,
    '916ed104c3cd20537728f9af062a95388b9423d30d6dc4d5da62469298b8e8ab',
  ),
  ..._volumes(
    'mhc',
    'MHC',
    "Matthew Henry · Complete Commentary",
    '2.2',
    15.2,
    '6bcb936873ca144e317805e5c1677940fd86e2403f7c14517752e44f25c8882b',
  ),
  _commentaryModule(
    'mhcc',
    'MHCC',
    "Matthew Henry · Concise Commentary",
    '2.0',
    1.8,
    'ad1d89067e0270133bd708eaeb8d73c0554a176af8cdf75e13cdd5bd4a329b7e',
  ),
  _commentaryModule(
    'jfb',
    'JFB',
    "Jamieson–Fausset–Brown (1871)",
    '3.0',
    5.7,
    '6458362899c4021c5d27650e741dab8706f0afb26a5f0174a26dcc46d456b8aa',
  ),
  _commentaryModule(
    'scofield',
    'Scofield',
    "Scofield Reference Notes (1917)",
    '2.1',
    0.5,
    'a3dda2e08db778c6aa5e47805bba236f744cb1c521dd2a94ba6ea02b241cfe77',
  ),
  _commentaryModule(
    'lightfoot',
    'Lightfoot',
    "John Lightfoot · Talmud and Hebraica",
    '1.0',
    0.6,
    'bd33d7ca67cc4a829125e16282a6cd9898d41d13ec40f1e362692abbaa5f7d97',
  ),
  ..._volumes(
    'calvin',
    'CalvinCommentaries',
    "John Calvin · Commentaries",
    '1.1',
    20.9,
    'df66fc8c03537499ad006d069481d2c95b600887cdbd6ce75ec5d264b573192a',
  ),
  _commentaryModule(
    'geneva-notes',
    'sigeneva',
    "Geneva Bible Notes (1599)",
    '1.0',
    2.0,
    '243e52d14ea517236afe449d44a0da255a07e68abe2b7bd8fc78bf7002a85a15',
  ),
  ..._volumes(
    'gill',
    'sigill',
    "John Gill · Exposition of the Entire Bible",
    '1.0',
    17.8,
    '17eac460993aa95239d8c3a598c612b3ffcbc3e9e102a51a0335159fbbb03ea2',
  ),
  _tagnt(false),
  _tagnt(true),
  ..._ocpEntries,
  ..._churchEntries,
];

// Hash each uncompressed USFM file in filename order. Daily ZIP timestamps,
// publisher landing pages and compression changes do not change the text.
CatalogueEntry _edition(
  String id,
  String file,
  String title,
  String language,
  String? numbering,
  num size,
  String digest,
) {
  final url = Uri.parse('https://ebible.org/Scriptures/${file}_usfm.zip');
  final (licence, credit) = switch (id) {
    'tcent' => ('CC-BY-4.0', '© 2022 Robert Adam Boyd'),
    'fbv' => ('CC-BY-SA-4.0', '© 2018 Dr. Jonathan Gallagher'),
    'ulb' => ('CC-BY-SA-4.0', '© 2017 Door43 World Missions Community'),
    _ => ('LicenseRef-Public-Domain', 'Public domain'),
  };
  return CatalogueEntry(
    size,
    () => PackInfo(
      id: id,
      title: title,
      language: language,
      licence: Licence.parse(licence),
      source: 'https://ebible.org/details.php?id=$file',
      attribution: '$credit · $licence · eBible.org ($file). Converted from USFM to CrispFolio.',
      references: 'bible',
      numbering: numbering,
    ),
    (info, fetch) async {
      final data = await fetch.bytes(url);
      final archive = ZipDecoder().decodeBytes(data);
      if (archive.files.fold<int>(0, (n, f) => n + f.size) > 128 * 1024 * 1024) {
        throw FormatException('The text differs from the verified copy of ${info.title}');
      }
      final books = archive.files.where((f) => f.isFile && f.name.endsWith('.usfm')).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      final hash = sha256
          .convert(ascii.encode(books.map((f) => sha256.convert(f.content)).join()))
          .toString();
      if (hash != digest) {
        throw FormatException('The text differs from the verified copy of ${info.title}');
      }
      info.revision = digest;
      // Keep the Greek tags. English alignments generated by eBible are
      // deliberately not treated as original-language lexical evidence.
      return importUsfm(
        books.map((f) => utf8.decode(f.content)),
        info,
        strongs: language == 'grc',
        lemmas: language == 'grc',
      );
    },
    verifiedArchive: url,
    closedToBrowsers: licence == 'LicenseRef-Public-Domain',
  );
}

/// Keep the largest commentaries searchable word by word without building
/// a single index for millions of tokens. The source archive stays intact.
Iterable<CatalogueEntry> _volumes(
  String id,
  String module,
  String title,
  String version,
  num size,
  String digest,
) sync* {
  for (final (start, end) in const [
    (1, 5),
    (6, 17),
    (18, 22),
    (23, 24),
    (25, 39),
    (40, 44),
    (45, 66),
  ]) {
    final books = {
      for (var n = start; n <= end; n++) verseRef(n * 1000000 + 1001)!.split('.').first,
    };
    yield _commentaryModule(
      '$id-${books.first.toLowerCase()}',
      module,
      title,
      version,
      size,
      digest,
      books: books,
    );
  }
}

CatalogueEntry _commentaryModule(
  String id,
  String module,
  String title,
  String version,
  num size,
  String digest, {
  Set<String>? books,
}) {
  final sermon = module.startsWith('si');
  final host = sermon
      ? 'https://www.sermonindex.net/modules/sword'
      : 'https://www.crosswire.org/ftpmirror/pub/sword/packages/rawzip';
  final url = '$host/$module.zip';
  return CatalogueEntry(
    size,
    () => PackInfo(
      id: id,
      title: title,
      edition: books == null ? null : '${books.first}–${books.last}',
      language: 'en',
      references: 'commentary',
      numbering: 'eng',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      source: url,
      attribution:
          '$title · ${sermon ? "SermonIndex" : "CrossWire"} SWORD $module $version · Public domain',
    ),
    (info, fetch) async {
      final data = await fetch.bytes(Uri.parse(url));
      if (sha256.convert(data).toString() != digest) {
        throw FormatException('The text differs from the verified copy of ${info.title}');
      }
      info.revision = digest;
      final (build, _) = readSword({
        for (final f in ZipDecoder().decodeBytes(data).files)
          if (f.isFile) f.name: f.content,
      }, commentaryBooks: books);
      return build(info);
    },
    verifiedArchive: Uri.parse(url),
    closedToBrowsers: !sermon,
  );
}

const _stepRevision = '5de0a47f35f0fc13dfe1430d104e5db8a4285f9c';
CatalogueEntry _tagnt(bool apparatus) => CatalogueEntry(
  30,
  () => PackInfo(
    id: apparatus ? 'tagnt-notes' : 'tagnt',
    title: apparatus
        ? 'STEPBible · TAGNT apparatus'
        : 'Translators Amalgamated Greek New Testament',
    language: 'grc',
    references: apparatus ? 'commentary' : 'bible',
    numbering: 'eng',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0). CrispFolio conversion, N-row text and separate variant evidence.',
    source: 'https://github.com/STEPBible/STEPBible-Data/tree/$_stepRevision',
    revision: _stepRevision,
  ),
  (info, fetch) async {
    final files = await fetch.all([
      for (final part in ['Mat-Jhn', 'Act-Rev'])
        Uri.parse(
          'https://raw.githubusercontent.com/STEPBible/STEPBible-Data/$_stepRevision/Translators%20Amalgamated%20OT%2BNT/TAGNT%20$part%20-%20Translators%20Amalgamated%20Greek%20NT%20-%20STEPBible.org%20CC-BY.txt',
        ),
    ]);
    return importTagnt(files.expand(const LineSplitter().convert), info, apparatus: apparatus);
  },
);
