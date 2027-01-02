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

/// Restricted editions stay outside corpus downloads. A reader can open a
/// matching local file with the publisher's credits and numbering intact.
final _localQuranFiles = {
  'quran-fr-hameedullah': (
    _quran('translations/fr-hameedullah'),
    'e7e7879cefd2981d1c7befa1c21f6221809943b4698bf8472322735bb5d23e11',
  ),
  'quran-de-aburida': (
    _quran('translations/de-aburida'),
    'd611d46874b6702e87bcf481fdb37e63e56b4822830b221ffc095f3e5b0b6de8',
  ),
  'quran-de-rwwad': (
    _quran('translations/de-rwwad'),
    '9e2908f65a488f32a009e321c7624747e5fa39d4a1121c80b43880ad7b93fed5',
  ),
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
  'bubenheim': (
    _quran('translations/de-bubenheim'),
    'd7c09e9aa42fe1d8b579c419972add2c0a368995f6ab3120d1eceaf86a4c6368',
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
  (info, fetch) async => _completeQuran(await fetch(_quran('text/$file')), info),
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
    source: 'https://ar.wikisource.org/wiki/%D8%A7%D9%84%D9%82%D8%B1%D8%A2%D9%86_%D8%A7%D9%84%D9%83%D8%B1%D9%8A%D9%85',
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
  CatalogueEntry(
    2,
    () => PackInfo(
      id: 'quran-de-rwwad',
      title: 'Der Koran',
      author: 'Rowwad Translation Center',
      language: 'de',
      licence: Licence.parse('LicenseRef-QuranEnc'),
      attribution: 'QuranEnc.com, German Translation - Rowwad Translation Center, version 1.0.15',
      source: 'https://quranenc.com/en/browse/german_rwwad/',
      notes: const ['May be passed on only unchanged and with credit to QuranEnc.com.'],
    ),
    (info, fetch) async => _completeQuran(await fetch(_quran('translations/de-rwwad')), info),
  ),
  CatalogueEntry(
    2,
    () => PackInfo(
      id: 'quran-de-aburida',
      title: 'Der Koran',
      author: 'Abu Rida',
      language: 'de',
      licence: Licence.parse('LicenseRef-QuranEnc'),
      attribution: 'QuranEnc.com, German Translation - Abu Rida, version 1.0.0',
      source: 'https://quranenc.com/en/browse/german_aburida/',
      notes: const ['May be passed on only unchanged and with credit to QuranEnc.com.'],
    ),
    (info, fetch) async => _completeQuran(await fetch(_quran('translations/de-aburida')), info),
  ),
  _koran('quran-en-palmer', 'en-palmer', 'The Koran', 'E. H. Palmer'),
  _koran('quran-en-sale', 'en-sale', 'The Koran', 'George Sale'),
  _koran('quran-en-yusuf-ali', 'en-yusuf-ali', 'The Holy Qur’an', 'Abdullah Yusuf Ali'),
  _koran('quran-ru-sablukov', 'ru-sablukov', 'Коран', 'Gordy Semyonovich Sablukov'),
  _koran('quran-ru-krachkovsky', 'ru-krachkovsky', 'Коран', 'Ignaty Yulianovich Krachkovsky'),
  _koran('quran-ur-kanzuliman', 'ur-kanzuliman', 'کنز الایمان', 'Ahmed Raza Khan'),
  _koran('quran-ur-mahmudulhasan', 'ur-mahmudulhasan', 'قرآن مجید', 'Mahmud ul Hasan'),
  _koran('quran-nl-keyzer', 'nl-keyzer', 'De Koran', 'Salomo Keyzer'),
  CatalogueEntry(
    2,
    () => PackInfo(
      id: 'quran-fr-hameedullah',
      title: 'Le Coran',
      author: 'Muhammad Hamidullah',
      language: 'fr',
      licence: Licence.parse('LicenseRef-QuranEnc'),
      attribution: 'QuranEnc.com, French Translation - Muhammad Hamidullah, version 1.0.2',
      source: 'https://quranenc.com/en/browse/french_hameedullah/',
      notes: const ['May be passed on only unchanged and with credit to QuranEnc.com.'],
    ),
    (info, fetch) async => _completeQuran(await fetch(_quran('translations/fr-hameedullah')), info),
  ),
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
  _koranHf(
    id: 'yusuf-ali',
    title: "The Holy Qur'an",
    author: 'Abdullah Yusuf Ali',
    edition: '1934 original edition · Public Domain',
    path: 'quran/tier-a/yusuf-ali/quran-yusuf-ali-1934/public-domain-quran-api/en.json',
    digest: 'e76698a76e221cc1fdef51bdeba67ae48054a4c10538a1bebee73e3bc50f6f9b',
    notes: const ['Original 1934 public-domain edition (distinct from later copyrighted revisions).'],
  ),
  _koranHf(
    id: 'palmer',
    title: "The Qur'ân",
    author: 'E. H. Palmer',
    edition: '1880 · Sacred Books of the East · Public Domain',
    path: 'quran/tier-a/palmer/quran-palmer-1880/public-domain-quran-api/en.json',
    digest: '70d2b5605e26787a7f5f77f8ff5399b98d882c89760247517eddfe141279fa70',
    notes: const ['Aligned to Kufan 6,236 ayahs; original 1880 print uses Flügel numbering.'],
  ),
  _koranHf(
    id: 'sale',
    title: 'The Koran',
    author: 'George Sale',
    edition: '1734 · Public Domain',
    path: 'quran/tier-a/sale/quran-sale-1734/public-domain-quran-api/en.json',
    digest: 'd0a9334776d6bf78746b2beb739261b30221b253d0a4d315f5ab0baff8631ff7',
  ),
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
    (info, fetch) async => _completeQuran(await fetch(_quran('translations/de-bubenheim')), info),
  ),
];

/// Complete verse-numbered editions. Some require an unchanged local file.
final quranEditions = List<CatalogueEntry>.unmodifiable([_quranEntry, ..._quranTranslations]);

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
  return importQuran(text, info);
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
    source: 'https://quran.datatins.com/translations/$file/',
  ),
  (info, fetch) async => _completeQuran(await fetch(_quran('translations/$file')), info),
);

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
