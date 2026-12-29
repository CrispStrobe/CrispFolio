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

ImportResult importLocalQuran(String id, List<int> bytes) {
  final info = catalogue.singleWhere((e) => e.info().id == id).info();
  final file = _localQuranFiles[id];
  if (file == null || sha256.convert(bytes).toString() != file.$2) {
    throw FormatException('The text differs from the verified copy of ${info.title}');
  }
  final json = utf8.decode(bytes);
  final notice = (jsonDecode(json) as List).first['notice'] as String?;
  return importQuran(
    json,
    PackInfo.fromJson({
      ...info.toJson(),
      'revision': file.$2,
      'notes': [...info.notes, ?notice],
    }),
  );
}

final CatalogueEntry _quranEntry = CatalogueEntry(
  2,
  () => PackInfo(
    id: 'quran',
    title: 'القرآن الكريم',
    edition: 'Tanzil, simple text with vowel signs',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Tanzil-Verbatim'),
    attribution: 'Tanzil Quran Text, © 2007-2021 Tanzil Project, CC BY 3.0, https://tanzil.net',
    source: 'https://quran-json.risanb.com/text/simple/',
    references: 'plain',
    notes: const ['The text may be passed on only unchanged and with a link to tanzil.net.'],
  ),
  (info, fetch) async => importQuran(await fetch(_quran('text/simple')), info),
);

final List<CatalogueEntry> _quranTranslations = [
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
