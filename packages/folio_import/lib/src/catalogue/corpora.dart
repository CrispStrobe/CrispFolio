part of '../catalogue.dart';

// Built by tool/arabic_tatoeba.dart from the credited snapshot at this
// revision, so phones never have to fetch whole weekly language exports.
const _arabicTatoebaPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    'f6386aedea224dd6841c7654f9348eeb32c6523b/packs';

CatalogueEntry _arabicTatoeba(String language, String name, num size, int count) =>
    CatalogueEntry.made(
      size,
      () => PackInfo(
        id: 'tatoeba-ar-$language',
        title: 'Tatoeba Arabic and $name',
        edition: 'Tatoeba linked Arabic and $name sentences',
        language: 'ar',
        licence: Licence.parse('CC-BY-2.0-FR'),
        attribution:
            'Tatoeba contributors, CC BY 2.0 FR or CC0 1.0 per sentence, https://tatoeba.org',
        source: 'https://tatoeba.org/en/downloads',
        revision: '2026-12-26',
        notes: [
          '$count direct links, one $name translation per Arabic sentence. Text unchanged.',
          'Community contributions. Sentences and links may contain errors.',
          'Individual credits and terms are in the Tatoeba annotations.',
          'https://creativecommons.org/licenses/by/2.0/fr/',
          'https://creativecommons.org/publicdomain/zero/1.0/',
        ],
      ),
      madeAt: _arabicTatoebaPacks,
      madeSha256: switch (language) {
        'de' => 'a8fac816a597e7d3d57a3f05ac816a31bb67aa780f9783e4e5f19d9f7bd173cd',
        'en' => '00e4b487f4a79b628baaf02e359ddacd66b0f4cdbe8b8217ce8ab6aeda39ca19',
        _ => throw ArgumentError.value(language),
      },
    );

const _iahltKnessetRepo = 'IAHLT/UD_Hebrew-IAHLTKnesset';
const _iahltKnessetRevision = '604cb05eacc95e2fc83a5b7b888815f22953b829';

final CatalogueEntry _iahltKnesset = CatalogueEntry(
  3.3,
  () => PackInfo(
    id: 'iahlt-knesset',
    title: 'IAHLT Knesset Hebrew treebank',
    edition: 'Knesset protocols with syntax and named entities',
    language: 'he',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'The Israeli Association of Human Language Technologies (IAHLT), Emmanuelle Ko, '
        'Israel Landau, Nick Howell, Noam Ordan, Omer Strass, Shira Wigderson and '
        'Yifat Ben Moshe, CC BY 4.0',
    source: 'https://github.com/$_iahltKnessetRepo/tree/$_iahltKnessetRevision',
    notes: const [
      'Converted from the upstream CoNLL-U and BIOSE files to CrispFolio tokens.',
      'References start with the upstream train, dev or test split and keep the sentence ID.',
      'Use the upstream files for training. In the pack, a written word whose parts spell it '
          'differently is kept whole, and entity labels are left out where a span could change.',
      'Licence: https://creativecommons.org/licenses/by/4.0/',
    ],
  ),
  (info, fetch) async {
    const splits = ['train', 'dev', 'test'];
    final [conllu, biose] = await Future.wait([
      for (final extension in ['conllu', 'biose'])
        fetch.all([
          for (final split in splits)
            raw(
              '$_iahltKnessetRepo/$_iahltKnessetRevision/he_iahltknesset-ne-ud-$split.$extension',
            ),
        ]),
    ]);
    return importConllu(info, conllu, names: splits, preserveSentIds: true, biose: biose);
  },
);

final CatalogueEntry _tatoebaEnDe = CatalogueEntry(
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
    const exports = 'https://downloads.tatoeba.org/exports';
    const base = '$exports/per_language';
    final files = await Future.wait([
      fetch.bytes(Uri.parse('$base/eng/eng_sentences_detailed.tsv.bz2')),
      fetch.bytes(Uri.parse('$base/deu/deu_sentences_detailed.tsv.bz2')),
      fetch.bytes(Uri.parse('$base/deu/deu-eng_links.tsv.bz2')),
      fetch.bytes(Uri.parse('$exports/sentences_CC0.tsv.bz2')),
    ]);
    final [english, german, links, cc0] = [
      for (final file in files) utf8.decode(BZip2Decoder().decodeBytes(file)),
    ];
    return importTatoeba(
      info,
      source: english,
      translation: german,
      links: links,
      sourceLanguage: 'en',
      translationLanguage: 'de',
      cc0SentenceIds: parseTatoebaCc0Ids(cc0),
      requireAttribution: true,
    );
  },
);

final CatalogueEntry _masnavi1 = CatalogueEntry(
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
);

final CatalogueEntry _munqidh = CatalogueEntry(
  1.22,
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
  alsoMade: true,
  madeAt: CatalogueEntry.arabicPacks,
);

final CatalogueEntry _edh = CatalogueEntry(
  11.5,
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
  alsoMade: true,
);

// File, translator, display title, publisher key, source version, SHA-256 and
// original byte count. Preserve the existing Bubenheim ticket on all devices.
// dart format off
const _quranEnc = [
  ('de-aburida', 'Abu Rida', 'Der Koran', 'german_aburida', '1.0.0', 'd611d46874b6702e87bcf481fdb37e63e56b4822830b221ffc095f3e5b0b6de8', 1097704),
  ('de-bubenheim', 'Frank Bubenheim, Nadeem Elyas', 'Der edle Qur’an', 'german_bubenheim', '1.1.4', 'd7c09e9aa42fe1d8b579c419972add2c0a368995f6ab3120d1eceaf86a4c6368', 1110364),
  ('de-rwwad', 'Rowwad Translation Center', 'Der Koran', 'german_rwwad', '1.0.15', '9e2908f65a488f32a009e321c7624747e5fa39d4a1121c80b43880ad7b93fed5', 1167459),
  ('es-montada-eu', 'Noor International Center (España)', 'El Corán', 'spanish_montada_eu', '1.0.1', '76d07569d69dbdf679eabeeb191474841b886130cb93ed0ae703070128577990', 1539110),
  ('es-montada-latin', 'Noor International (América Latina)', 'El Corán', 'spanish_montada_latin', '1.0.1', '87d50b940a323c7fbc9944b89e977e1edaacb601894d1a44841f6ae555b84513', 1561733),
  ('fa-ih', 'Rowwad Translation Center', 'قرآن کریم', 'persian_ih', '1.1.3', 'b0fe5c88deb7707739a3756a7ba35de03f8298c52a0b95b6eaa8688367ca48ed', 1738352),
  ('fr-hameedullah', 'Muhammad Hamidullah', 'Le Coran', 'french_hameedullah', '1.0.2', 'e7e7879cefd2981d1c7befa1c21f6221809943b4698bf8472322735bb5d23e11', 1264121),
  ('fr-montada', 'Noor International Center', 'Le Coran', 'french_montada', '1.0.0', '945f6496c323a4246e54c3b76a196edf20d6b9a6178bd1aeab7ec3bc0ca41bf1', 1272380),
  ('hi-omari', 'Azizul Haq Al-Omari', 'क़ुरआन', 'hindi_omari', '1.1.5', 'd77693d564b4485228990dede7fcb2f0a908ac730d1f1260ac024bf73415af8d', 3363749),
  ('id-affairs', 'Ministry of Religious Affairs', 'Al-Qur’an', 'indonesian_affairs', '1.0.1', '0e637f5115f4dde6bf5fa8a4bf5652982a3c98e0cdc90e5f177b0c281a72f340', 1412052),
  ('id-complex', 'The Complex', 'Al-Qur’an', 'indonesian_complex', '1.0.1', '37f1ba131664f84572adacd7e7217b63c41d57fec440a1061e644ff7e0c2878f', 1586412),
  ('id-sabiq', 'Sabiq Company', 'Al-Qur’an', 'indonesian_sabiq', '1.1.3', '3efc4b194d173a8e01d22c49d68eef886e35d3b88ca5c46ba2f1fc40a96f35eb', 1444072),
  ('pt-nasr', 'Helmi Nasr', 'O Alcorão', 'portuguese_nasr', '1.4.1', 'f8874922575b824b072be743bdb84489e568c3f28fea43f95488febabd11933c', 1331689),
  ('tr-rwwad', 'Rowwad Translation Center', 'Kur’an-ı Kerim', 'turkish_rwwad', '1.0.4', '8b0c96d473eeeb83b845a9674a5bc0be6d5b69dee5d8e53c45ce1c00bab103fa', 1048011),
  ('tr-shaban', 'Shaaban British', 'Kur’an-ı Kerim', 'turkish_shaban', '1.1.0', 'e197a7fb32b195325bb2562451c03ce79f068fa0e221372ec148fbeb94eecd12', 988984),
  ('ur-junagarhi', 'Muhammad Junagarhi', 'قرآن مجید', 'urdu_junagarhi', '1.1.3', '7d809efe8850f45c1893ff7dc25e2de3ad7a9352a08f5c705648ad110d677284', 6037562),
  ('zh-makin', 'Muhammad Makeen', '古兰经', 'chinese_makin', '1.0.2', '8a2ed98d8f8053ac7ff41a8aef51fa2996d85572462ed4d52f02e7d0a011a5b7', 905732),
  ('zh-suliman', 'Muhammad Suleiman', '古兰经', 'chinese_suliman', '1.0.8', 'ae85c5a8442bab4c1614849c1790875b2b268979592f13f494674e81b9e90a11', 914307),
  ('bs-rwwad', 'Rowwad Translation Centre', 'Kur’an', 'bosnian_rwwad', '2.0.4', 'd88fa76fa03d41acc6f521e22b1ea153f8ee8f6195b6b1aaea9a8823ba74a71e', 946113),
  ('hr-rwwad', 'Rowwad Translation Center', 'Kuran', 'croatian_rwwad', '1.0.1', '9a5f0eab39cb2162eb955fffcbe02c130febc5a46369cec471ebcd18b547721e', 940781),
  ('ja-saeedsato', 'Saeed Sato', 'クルアーン', 'japanese_saeedsato', '1.0.13', 'c49caedd94ebd1b000937386a9c3112f554729ff8066c6977ff678a939e29ff1', 2803062),
  ('nl-center', 'Rowwad Translation Center', 'De Koran', 'dutch_center', '2.0.10', 'c8336a44335472f2b63dad13007862bf3d8e077f8af07c32d2557d32ab1bdc1b', 1210092),
  ('sq-rwwad', 'Rowwad Translation Center', 'Kurani', 'albanian_rwwad', '1.0.5', '11d148bf43cbcd1eca21f9c7204a38b07aeb3349857bb0ca1733ad3f8bc166a7', 1066956),
  ('sr-rwwad', 'Rowwad Translation Center', 'Kuran', 'serbian_rwwad', '1.0.4', '548b45855f65777b48c6010573d48b926efcc579325f95c8106b757a47a8ed14', 1477649),
  ('sv-rwwad', 'Rowad Translation', 'Koranen', 'swedish_rwwad', '1.0.2', 'ef2bfe756395d58a9b904d3fc749d61ba13afac1e3127f55c57d0d93a7197f4c', 1019830),
  ('tl-rwwad', 'Rowwad Translation Center', 'Qur’an', 'tagalog_rwwad', '1.1.4', '5ead453afe485e1fd69324fb10fb5a645221da3efdbc92839ef4d74ffb95f28a', 1291189),
];
// dart format on

// DataTins includes the verse text and footnotes but omits the first CSV
// record. Restore that publisher notice verbatim for collated releases.
const _quranEncHeaders = {
  'bosnian_rwwad': ('Bosnian', '2025-03-04 04:17:23'),
  'croatian_rwwad': ('Croatian', '2025-05-25 00:18:31'),
  'japanese_saeedsato': ('Japanese', '2026-06-24 16:33:37'),
  'dutch_center': ('Dutch', '2025-11-19 16:43:23'),
  'albanian_rwwad': ('Albanian', '2026-05-25 09:36:32'),
  'serbian_rwwad': ('Serbian', '2024-04-01 02:44:42'),
  'swedish_rwwad': ('Swedish', '2026-06-28 14:50:39'),
  'tagalog_rwwad': ('Tagalog', '2025-02-05 01:31:34'),
};

String? _quranEncNotice(String source, String version) {
  final header = _quranEncHeaders[source];
  if (header == null) return null;
  final (language, updated) = header;
  final release = 'v$version-csv.1';
  return [
    'Translation Info:',
    '#---------------------------',
    "# Translation of the meanings of the Noble Qur'an",
    '# Language: $language',
    '# Translation ID: $source',
    '# Source: https://quranenc.com',
    '# URL: https://quranenc.com/en/browse/$source',
    '# Last update: $updated ($release)',
    '# Check for updates: https://quranenc.com/check/$source/$release',
    "# PLEASE DON'T REMOVE THIS IMPORTANT INFORMATION!",
    '#---------------------------',
  ].join('\r\n');
}

String _quranId(String file) => file == 'de-bubenheim' ? 'bubenheim' : 'quran-$file';

/// Restricted editions stay outside corpus downloads. A reader can open a
/// matching local file with the publisher's credits and numbering intact.
final _localQuranFiles = {
  for (final (file, _, _, _, _, digest, _) in _quranEnc)
    _quranId(file): (_quran('translations/$file'), digest),
  'quran-uthmani-min': (
    _quran('text/uthmani-min'),
    '1583f28b4e484ad21655bf3349e0e822bb0f27e49574b5aca1957daaec84a077',
  ),
  'quran-simple-clean': (
    _quran('text/simple-clean'),
    'a4282c3708c086026f135bab1afbb03b6128c5aa7c8e4a20edf2a59b86cae50a',
  ),
  'quran-uthmani': (
    _quran('text/uthmani'),
    '572be0ab4af19599b34bfc55bc558f21fd90ba95483e8962da6e78041c9cf610',
  ),
  'quran': (
    _quran('text/simple'),
    '077f4c7deca5ddc07d93981a97ace763c2548025a1cab1284ddd6055d9e886cf',
  ),
};

Uri? localQuranSource(String id) => _localQuranFiles[id]?.$1;

ImportResult _completeQuran(String json, PackInfo info) =>
    importQuran(json, info, requireComplete: true);

ImportResult importLocalQuran(String id, List<int> bytes) {
  final info = catalogue.singleWhere((e) => e.info().id == id).info();
  final file = _localQuranFiles[id];
  if (file == null || sha256.convert(bytes).toString() != file.$2) {
    throw FormatException('The text differs from the verified copy of ${info.title}');
  }
  final json = utf8.decode(bytes);
  final notice = (jsonDecode(json) as List).first['notice'] as String?;
  return _completeQuran(
    json,
    PackInfo.fromJson({
      ...info.toJson(),
      'revision': file.$2,
      'notes': [...info.notes, ?notice],
    }),
  );
}

final _quranEntry = _tanzil('quran', 'simple', 'simple text with vowel signs');

CatalogueEntry _tanzil(String id, String file, String style) => CatalogueEntry(
  2,
  () => PackInfo(
    id: id,
    title: 'القرآن الكريم',
    edition: 'Tanzil, $style',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Tanzil-Verbatim'),
    attribution: 'Tanzil Quran Text, © 2007-2021 Tanzil Project, CC BY 3.0, https://tanzil.net',
    source: 'https://quran.datatins.com/text/$file/',
    references: 'plain',
    notes: const ['The text may be passed on only unchanged and with a link to tanzil.net.'],
  ),
  (info, fetch) async => importLocalQuran(info.id, await fetch.bytes(localQuranSource(info.id)!)),
);

const _quranHfRevision = '65d952e7b152198e5d6c92500a4ae48bc09086ef';

Uri _quranHf(String path) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$_quranHfRevision/$path',
);

final CatalogueEntry _quranWikisourceEntry = CatalogueEntry(
  1.4,
  () => PackInfo(
    id: 'quran-wikisource',
    title: 'القرآن الكريم · Arabic Wikisource',
    edition: 'Vocalized Arabic · Tier B (CC BY-SA 4.0)',
    language: 'ar',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Arabic Wikisource (https://ar.wikisource.org/wiki/القرآن_الكريم), CC BY-SA 4.0; '
        'mirrored in cstr/crispfolio-sources @ $_quranHfRevision.',
    source:
        'https://ar.wikisource.org/wiki/%D8%A7%D9%84%D9%82%D8%B1%D8%A2%D9%86_%D8%A7%D9%84%D9%83%D8%B1%D9%8A%D9%85',
    references: 'plain',
    revision: _quranHfRevision,
    notes: const [
      'Optional Tier B (CC BY-SA 4.0) download; excluded from store builds.',
      '6,236 vocalized verses aligned to Kufan numbering.',
    ],
  ),
  (info, fetch) async => _importVerifiedQuranHf(
    fetch,
    'quran/tier-b/quran/quran-arabic-wikisource/arabic-wikisource/ar.json',
    '0e84ee65323d3c7fda65ed0c6ea8917bbff9b5ea367c5392755b2b25139db2a8',
    info,
  ),
);

final List<CatalogueEntry> _quranTranslations = [
  _tanzil('quran-uthmani', 'uthmani', 'Uthmani'),
  _tanzil('quran-simple-clean', 'simple-clean', 'Simple clean'),
  _tanzil('quran-uthmani-min', 'uthmani-min', 'Uthmani minimal'),
  for (final (file, author, title, source, version, _, bytes) in _quranEnc)
    CatalogueEntry(
      bytes / 1e6,
      () => PackInfo(
        id: _quranId(file),
        title: title,
        author: author,
        translator: author,
        language: file.split('-').first,
        licence: Licence.parse('LicenseRef-QuranEnc'),
        attribution: 'QuranEnc.com, $author, version $version',
        source: 'https://quranenc.com/en/browse/$source/',
        notes: [
          ?_quranEncNotice(source, version),
          'Keep the translation, version and publisher credits unchanged. See https://quranenc.com/en/home/about/publishing',
        ],
      ),
      (info, fetch) async =>
          importLocalQuran(info.id, await fetch.bytes(localQuranSource(info.id)!)),
    ),
  _koran('quran-en-palmer', 'en-palmer', 'The Koran', 'E. H. Palmer'),
  _koran('quran-en-sale', 'en-sale', 'The Koran', 'George Sale'),
  _koran('quran-en-yusuf-ali', 'en-yusuf-ali', 'The Holy Qur’an', 'Abdullah Yusuf Ali'),
  _koran('quran-ru-sablukov', 'ru-sablukov', 'Коран', 'Gordy Semyonovich Sablukov'),
  _koran('quran-ru-krachkovsky', 'ru-krachkovsky', 'Коран', 'Ignaty Yulianovich Krachkovsky'),
  _koran('quran-ur-kanzuliman', 'ur-kanzuliman', 'کنز الایمان', 'Ahmed Raza Khan'),
  _koran('quran-ur-mahmudulhasan', 'ur-mahmudulhasan', 'قرآن مجید', 'Mahmud ul Hasan'),
  _koran('quran-nl-keyzer', 'nl-keyzer', 'De Koran', 'Salomo Keyzer'),
  _koranHf(
    id: 'pickthall',
    title: 'The Meaning of the Glorious Koran',
    author: 'Marmaduke Pickthall',
    edition: '1930 · Public Domain · Kufan numbering',
    path: 'quran/tier-a/pickthall/quran-pickthall-1930/public-domain-quran-api/en.json',
    digest: 'eca25973d4f35d39dfc9fa525bde90168e462b572a6fae42fc70078b9a43726f',
  ),
  _koranHf(
    id: 'rodwell',
    title: 'The Koran',
    author: 'J. M. Rodwell',
    edition: '1861/1876 · Public Domain · Kufan-aligned (Flügel original)',
    path: 'quran/tier-a/rodwell/quran-rodwell-1861/public-domain-quran-api/en.json',
    digest: 'fc1281897eedf557e7f9f46b8ef0e2f5afc345e8f53dc41e8329c9b059119f11',
    notes: const ['Original 1861 print used chronological sura order and Flügel verse numbering.'],
  ),
];

/// Complete verse-numbered editions. Some require an unchanged local file.
final quranEditions = List<CatalogueEntry>.unmodifiable([
  _quranEntry,
  if (!storeBuild) _quranWikisourceEntry,
  ..._quranTranslations,
]);

Uri _quran(String path) => Uri.parse('https://quran.datatins.com/$path/quran.json');

Future<ImportResult> _importVerifiedQuranHf(
  Loader fetch,
  String path,
  String expectedSha256,
  PackInfo info,
) async {
  final text = await fetch(_quranHf(path));
  final actual = sha256.convert(utf8.encode(text)).toString();
  if (actual != expectedSha256) {
    throw FormatException('Digest mismatch for ${info.id}: $actual != $expectedSha256');
  }
  return _completeQuran(text, info);
}

CatalogueEntry _koranHf({
  required String id,
  required String title,
  required String author,
  required String edition,
  required String path,
  required String digest,
  List<String> notes = const [],
}) => CatalogueEntry(
  1,
  () => PackInfo(
    id: id,
    title: title,
    author: author,
    edition: edition,
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        '$author, worldwide Public Domain; mirrored in cstr/crispfolio-sources @ $_quranHfRevision.',
    source: _quranHf(path).toString(),
    references: 'plain',
    revision: _quranHfRevision,
    notes: notes,
  ),
  (info, fetch) => _importVerifiedQuranHf(fetch, path, digest, info),
);

CatalogueEntry _koran(String id, String file, String title, String author) => CatalogueEntry(
  1,
  () => PackInfo(
    id: id,
    title: title,
    author: author,
    language: file.split('-').first,
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: 'Public domain, from risan/quran-json',
    notes: [
      if (file == 'en-palmer')
        'The 1880 Palmer edition has no separate wording for seven ayahs (16:85, 23:95, 24:42, 30:1, 54:16, 54:17, 54:21).',
      if (const {'en-palmer', 'en-sale', 'en-yusuf-ali'}.contains(file))
        'Opening letters restored only where independently attested. Verse notes preserve original readings and sources.',
      if (file == 'en-yusuf-ali')
        'The checked Yusuf Ali transcription also lacks the initials of 27:1. No letters were supplied.',
    ],
    source: 'https://quran.datatins.com/translations/$file/',
  ),
  (info, fetch) async => _completeQuran(await fetch(_quran('translations/$file')), info),
);

/// Pinned immutable Hugging Face revision for CrispFolio's Tier A (`CC-BY-4.0`)
/// Oxford–BYU Digital Syriac Corpus landmark cross-tradition witnesses
/// (`tool/cross_tradition_release_receipt.json`, independently read-back verified).
const _syriacHfRevision = '72188f7c0ea240887ba5bc413cbd70577e3e393d';

Uri _syriacHf(String path) => Uri.parse(
  'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$_syriacHfRevision/$path',
);

Future<ImportResult> _importVerifiedSyriacHf(
  Loader fetch,
  String path,
  String expectedSha256,
  PackInfo info,
) async {
  final xml = await fetch(_syriacHf(path));
  final actual = sha256.convert(utf8.encode(xml)).toString();
  if (actual != expectedSha256) {
    throw FormatException('Digest mismatch for ${info.id}: $actual != $expectedSha256');
  }
  return importSyriacaTei(xml, info);
}

CatalogueEntry _syriacHfEntry({
  required String id,
  required String title,
  required String author,
  required String syriacaUri,
  required String path,
  required String digest,
  double megabytes = 0.08,
}) => CatalogueEntry(
  megabytes,
  () => PackInfo(
    id: id,
    title: title,
    author: author,
    edition: 'Oxford–BYU Digital Syriac Corpus · $syriacaUri',
    language: 'syr',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Oxford–BYU Digital Syriac Corpus (CC BY 4.0), $syriacaUri; mirrored in cstr/crispfolio-sources @ $_syriacHfRevision.',
    source: _syriacHf(path).toString(),
    references: 'plain',
    revision: _syriacHfRevision,
  ),
  (info, fetch) => _importVerifiedSyriacHf(fetch, path, digest, info),
);

/// 15 Tier A (`CC-BY-4.0`, store-safe) late-antique Syriac patristic & biblical
/// witnesses mirrored from `srophe/syriac-corpus` @ `833adc148c`.
final List<CatalogueEntry> _syriacCrossTraditionEntries = [
  _syriacHfEntry(
    id: 'syriac-aphrahat-demo-1',
    title: 'Demonstration 1: On Faith (Syriac)',
    author: 'Aphrahat',
    syriacaUri: 'http://syriaca.org/work/8503',
    path: 'quran/tier-a/aphrahat/demonstration-1/oxford-byu-syriac-corpus/tei.xml',
    digest: '2a4f9aa70ecd10a51dea3a9a625b0ad5e1f0d15e29123cd2e153861225ae1b1d',
  ),
  _syriacHfEntry(
    id: 'syriac-aphrahat-demo-3',
    title: 'Demonstration 3: On Fasting (Syriac)',
    author: 'Aphrahat',
    syriacaUri: 'http://syriaca.org/work/8505',
    path: 'quran/tier-a/aphrahat/demonstration-3/oxford-byu-syriac-corpus/tei.xml',
    digest: '25a454cdaf7e98d16715dede044704757e7363e909580e41f99f9610401cf8e3',
  ),
  _syriacHfEntry(
    id: 'syriac-aphrahat-demo-17',
    title: 'Demonstration 17: On the Messiah (Syriac)',
    author: 'Aphrahat',
    syriacaUri: 'http://syriaca.org/work/8519',
    path: 'quran/tier-a/aphrahat/demonstration-17/oxford-byu-syriac-corpus/tei.xml',
    digest: '7139a3813129fe7c1b78dea4860e280e2049c9aa627a6474d305c2ea45fdc584',
  ),
  _syriacHfEntry(
    id: 'syriac-aphrahat-demo-22',
    title: 'Demonstration 22: On Death and the Last Times (Syriac)',
    author: 'Aphrahat',
    syriacaUri: 'http://syriaca.org/work/8524',
    path: 'quran/tier-a/aphrahat/demonstration-22/oxford-byu-syriac-corpus/tei.xml',
    digest: 'acf70fc0a22879851333c864873b75023c20c9755036c58e8db35b5c9b5afb99',
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-jonah',
    title: 'Narsai: Homily on Jonah (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8542',
    path: 'quran/tier-a/narsai/on-jonah/oxford-byu-syriac-corpus/tei.xml',
    digest: 'f7664aafd31202df8c949e496b7129459e4a1c44e65f677840fe2838d1d1a78f',
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-creation-1',
    title: 'Narsai: Homily on Creation I (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8592',
    path: 'quran/tier-a/narsai/on-creation-1/oxford-byu-syriac-corpus/tei.xml',
    digest: '0c091dcf577a9421f97bbef775d09ec241ce58fc008a59b5d355d24be906abb8',
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-flood',
    title: 'Narsai: Homily on the Flood (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8600',
    path: 'quran/tier-a/narsai/on-the-flood/oxford-byu-syriac-corpus/tei.xml',
    digest: '2e50c49d6de74c0a435b372bcf6b5bbef53612f36d802334c43cbca0a0e24ba5',
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-moses',
    title: 'Narsai: Homily on the Miracles of Moses (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8601',
    path: 'quran/tier-a/narsai/on-miracles-of-moses/oxford-byu-syriac-corpus/tei.xml',
    digest: '52eab4142832c6316ff04b23eca2744e829d753bf126b93ae6259bb4775cd34e',
  ),
  _syriacHfEntry(
    id: 'syriac-peshitta-matthew',
    title: 'Peshitta Gospel of Matthew (Syriac)',
    author: 'Peshitta',
    syriacaUri: 'http://syriaca.org/work/72',
    path: 'quran/tier-a/peshitta/gospel-of-matthew/oxford-byu-syriac-corpus/tei.xml',
    digest: '1233556a4bc22bf03185dbf6d1b1f44327498729a9a99da3cb638d17f75cc0db',
    megabytes: 0.30,
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-david-saul',
    title: 'Narsai: Homily on David and Saul (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8603',
    path: 'quran/tier-a/narsai/on-david-and-saul/oxford-byu-syriac-corpus/tei.xml',
    digest: '8e4ca8bdc3e7ba1fcec7ad5edb5c6c1de13619182df106a2410023a8278eb2e0',
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-solomon',
    title: 'Narsai: Homily on Solomon (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8604',
    path: 'quran/tier-a/narsai/on-solomon/oxford-byu-syriac-corpus/tei.xml',
    digest: '058a690ba1250de81c4cbbf1a54be9d1ec24595f6a48cd790142b6dd4a6177ed',
  ),
  _syriacHfEntry(
    id: 'syriac-narsai-three-children',
    title: 'Narsai: Homily on the Three Children (Syriac)',
    author: 'Narsai',
    syriacaUri: 'http://syriaca.org/work/8606',
    path: 'quran/tier-a/narsai/on-three-children/oxford-byu-syriac-corpus/tei.xml',
    digest: 'c348d1a05ca029db930e31988909644c43219d2d75099bc8ce1ae33071c75fb9',
  ),
  _syriacHfEntry(
    id: 'syriac-peshitta-luke',
    title: 'Peshitta Gospel of Luke (Syriac)',
    author: 'Peshitta',
    syriacaUri: 'http://syriaca.org/work/74',
    path: 'quran/tier-a/peshitta/gospel-of-luke/oxford-byu-syriac-corpus/tei.xml',
    digest: '1ad850fc12c6ac6b8b82c998c59095bb26798774297059ad0454ecfe916d62d1',
    megabytes: 0.34,
  ),
  _syriacHfEntry(
    id: 'syriac-ephrem-nisibis-46',
    title: 'Ephrem the Syrian: Hymns on Nisibis 46 (Syriac)',
    author: 'Ephrem the Syrian',
    syriacaUri: 'http://syriaca.org/work/8779',
    path: 'quran/tier-a/ephrem/nisibis-46/oxford-byu-syriac-corpus/tei.xml',
    digest: 'f0c16726851e87b5427eacadcd5989a84ecba8665043f048f563b492c94c66a2',
  ),
  _syriacHfEntry(
    id: 'syriac-ephrem-nativity-2',
    title: 'Ephrem the Syrian: Hymns on the Nativity 2 (Syriac)',
    author: 'Ephrem the Syrian',
    syriacaUri: 'http://syriaca.org/work/9043',
    path: 'quran/tier-a/ephrem/nativity-2/oxford-byu-syriac-corpus/tei.xml',
    digest: 'a90bacb96f5cb5dad044eedc2456a2de76f3e4d7b0d9883639983d1f9d75543a',
  ),
];

Map<String, Object?> _object(String json) => jsonDecode(json) as Map<String, Object?>;

CatalogueEntry _drey1819(bool reading) => CatalogueEntry.made(
  reading ? 0.466 : 0.617,
  () => PackInfo(
    id: 'drey-1819-unified-${reading ? "reading" : "diplomatic"}',
    title:
        'Kurze Einleitung in das Studium der Theologie · 1819 · ${reading ? "Lesetext" : "Diplomatisch"}',
    author: 'Johann Sebastian Drey',
    language: 'de',
    edition: 'Tübingen, Heinrich Laupp, 1819 · Harvard und Bern',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    source: 'https://archive.org/details/kurzeeinleitung00dreygoog',
    attribution: 'Harvard Divinity School Library und Universitätsbibliothek Bern',
    notes: [
      'KI-gestützte Transkription ohne menschliche Schlusskorrektur. Zitate am Druck prüfen.',
      'S. 14–15, 18–19, 96, 99, 206–207, 216–217 und 226–227 aus Bern (https://books.google.com/books?id=akhIz-PHtqwC).',
      '§ 264 ist zweimal gedruckt (S. 175 und 177).',
      if (reading) 'Langes ſ als s. Anmerkungen sind dem vorangehenden Absatz zugeordnet.',
    ],
  ),
  madeAt: CatalogueEntry.readingPacks,
);
