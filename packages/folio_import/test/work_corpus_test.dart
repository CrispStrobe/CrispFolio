@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/mgh_contents.dart';
import 'package:test/test.dart';

void main() {
  late final Uri root;
  setUpAll(() async {
    final here = await Isolate.resolvePackageUri(
      Uri.parse('package:folio_import/folio_import.dart'),
    );
    root = here!.resolve('../../../');
  });

  test('related-work navigation resolves reviewed corpus works exactly', () async {
    final corpus = corpusOf(
      await corpusTexts(
        collections.where(
          (c) => const {
            'perseus-greek',
            'perseus-latin',
            'first1k',
            'latin-library',
            'vetera-novis',
          }.contains(c.id),
        ),
      ),
    );
    final targets = [
      lookupScholarlyWork('work:aristotle/metaphysics')!,
      lookupScholarlyWork('work:thomas-aquinas/summa-contra-gentiles')!,
    ];
    for (final target in targets) {
      final matches = catalogueWorksForAuthority(corpus, target);
      expect(matches, isNotEmpty, reason: target.id);
      for (final work in matches) {
        expect(lookupScholarlyAuthor(work.author)?.id, target.authorId);
        expect(lookupScholarlyWork(work.title, author: work.author)?.id, target.id);
      }
    }
    const absent = ScholarlyWorkRecord(
      id: 'work:aristotle/absent',
      authorId: 'author:aristotle',
      preferredTitle: 'Metaphysics',
      originalLanguage: 'grc',
    );
    expect(catalogueWorksForAuthority(corpus, absent), isEmpty);
  });

  test('Islamicate authorities unite scripts without merging attributed authors', () async {
    const ids = {'alcorpus', 'dcgas', 'hq-arabic', 'scta', 'arabic-wikisource', 'latin-wikisource'};
    final sources = collections.where((c) => ids.contains(c.id));
    final corpus = corpusOf(await corpusTexts(sources));
    final farabi = corpus.authors.singleWhere((a) => a.author == 'Al-Farabi');
    final rushd = corpus.authors.singleWhere((a) => a.author == 'Ibn Rushd');
    for (final spelling in ['Alfarabi', 'al-Fārābī', 'Alpharabius', 'الفارابي']) {
      expect(farabi.matchesName(spelling), isTrue);
    }
    for (final spelling in ['Ibn Rusd', 'Ibn Rušd', 'Averroes', 'ابن رشد', 'אבן רשד']) {
      expect(rushd.matchesName(spelling), isTrue);
    }
    expect(
      farabi.works.expand((w) => w.variants).map((t) => t.id),
      containsAll([
        'hq-arabic.97152818',
        'alcorpus-fara-int.ar',
        'alcorpus-fara-int.la',
        'dcgas.dcgas-2025-farabi-arist-poetica-comm-qawanin-ar1',
        'arabic-wikisource.farabi-huruf',
        'latin-wikisource.alfarabi-de-intellectu',
      ]),
    );
    expect(
      rushd.works.expand((w) => w.variants).map((t) => t.id),
      containsAll(['alcorpus-aver-lcan.la', 'scta.cnag1q', 'arabic-wikisource.ibn-rushd-fasl']),
    );
    expect(knownAuthor('Abū Muḥammad ʿAbdallāh Ibn Rušd'), isNot('Ibn Rushd'));
    expect(knownAuthor('anonymous (perhaps al-Fārābī)'), isNot('Al-Farabi'));
    final farabiAuthority = catalogueSearchAuthority('الفارابي')!;
    final rushdAuthority = catalogueSearchAuthority('Ibn Rusd')!;
    expect(matchesCatalogueAuthority('Alpharabius', farabiAuthority), isTrue);
    expect(matchesCatalogueAuthority('anonymous (perhaps al-Fārābī)', farabiAuthority), isFalse);
    expect(matchesCatalogueAuthority('Averroes', rushdAuthority), isTrue);
    expect(matchesCatalogueAuthority('Abū Muḥammad ʿAbdallāh Ibn Rušd', rushdAuthority), isFalse);
    expect(catalogueSearchAuthority('Ibn Ezra'), isNull);
    final all = [for (final source in sources) ...await worksOf(source)];
    final search = WorkSearchIndex(all);
    for (final query in [
      'Alfarabi',
      'Ibn Rusd',
      'Averroes',
      'ابن رشد',
      'De intellectu',
      'Virtuous City',
      'الفارابي',
      'alcorpus-aver-mcanprio.ar',
    ]) {
      expect(
        search.search(query).map((w) => w.id),
        orderedEquals(worksWith(all, query).map((w) => w.id)),
      );
    }
    for (final aliases in [
      ['Alfarabi', 'al-Fārābī', 'Alpharabius', 'الفارابي', 'אלפאראבי'],
      ['Ibn Rusd', 'Ibn Rušd', 'Ibn Rushd', 'Averroes', 'ابن رشد', 'אבן רשד', 'אבן רושד'],
    ]) {
      final expected = search.search(aliases.first).map((w) => w.row).toList();
      expect(expected, isNotEmpty);
      for (final alias in aliases) {
        expect(search.search(alias).map((w) => w.row), orderedEquals(expected));
        expect(worksWith(all, alias).map((w) => w.row), orderedEquals(expected));
      }
    }
    expect(
      search.search('Alfarabi Virtuous City').map((w) => w.id),
      contains('hq-arabic.97152818'),
    );
  });

  test('commentaries lead back to the work without becoming translations', () async {
    const ids = {'sefaria-classics', 'hq-hebrew', 'sefaria-vocalized'};
    final corpus = corpusOf(await corpusTexts(collections.where((c) => ids.contains(c.id))));
    final byId = {
      for (final author in corpus.authors)
        for (final work in author.works)
          for (final text in work.variants) text.id: work,
    };
    expect(byId['sefaria-classics.guide-for-the-perplexed']!.relatedIds, hasLength(5));
    for (final pair in commentariesByText.entries) {
      for (final id in pair.value) {
        expect(byId[pair.key]!.relatedIds, contains(id));
        expect(byId[id]!.relatedIds, contains(pair.key));
        expect(byId[pair.key], isNot(same(byId[id])));
      }
    }
  });

  test('Greek commentaries lead to the primary work and do not become translations', () async {
    const ids = {
      'aristotle',
      'plato',
      'first1k',
      'vetera-novis',
      'vetera-novis-sa',
      'vetera-commentaries-a',
      'vetera-commentaries-b',
    };
    final corpus = corpusOf(await corpusTexts(collections.where((c) => ids.contains(c.id))));
    final byId = {
      for (final author in corpus.authors)
        for (final work in author.works)
          for (final text in work.variants) text.id: work,
    };
    final primary = byId['tlg0086.tlg002.reader-grc']!;
    for (final id in [
      'tlg4015.tlg008.1st1k-grc1',
      'tlg2001.tlg040.1st1k-grc1',
      'vetera-commentaries-b.philoponus-in-de-anima-grc',
      'vetera-commentaries-a.philoponus-in-de-anima-en',
    ]) {
      expect(primary.relatedIds, contains(id));
      expect(byId[id]!.relatedIds, contains('tlg0086.tlg002.reader-grc'));
      expect(primary, isNot(same(byId[id])));
    }
    expect(
      byId['tlg0059.tlg005.plato-grc']!.relatedIds,
      contains('vetera-novis.proclus-in-platonis-cratylum'),
    );
  });

  test('the books of an edition, in order', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    List<String> books(String id) => [
      for (final a in corpus.authors)
        for (final w in a.works) ...w.booksWith(id).map((t) => t.id),
    ];
    expect(books('latin-library.varro-ll9'), [
      for (var n = 5; n <= 10; n++) 'latin-library.varro-ll$n',
    ]);
    // Neither the fragments nor the edition that is one text.
    expect(books('latin-library.varro-frag'), isEmpty);
    expect(books('lacus-curtius.varro'), isEmpty);
    expect(books('pg57.hom-in-matthaeum-01'), hasLength(90));
  });

  test('the works in the collective volumes of the Monumenta are found by their names', () async {
    final texts = await corpusTexts(collections), byId = {for (final t in texts) t.id: t};
    final corpus = corpusOf(texts);
    for (final MapEntry(key: id, value: works) in mghContents.entries) {
      expect(byId, contains(id));
      expect({for (final w in works) w.place}, hasLength(works.length), reason: id);
      for (final w in works) {
        expect(w.language, byId[id]!.language, reason: id);
        if (w.work case final work?) expect(byId, contains(work));
        // Else the list of what our texts have in common has it already.
        final known = worksWithin[id] ?? const [];
        expect(known.any((k) => w.work?.startsWith(k) ?? false), isFalse, reason: '$id ${w.work}');
      }
    }
    WorkGroup<CorpusText> called(String author, String title) => corpus.authors
        .singleWhere((a) => a.author == author)
        .works
        .singleWhere((w) => w.title == title);
    final agnellus = called('Agnellus of Ravenna', 'Liber pontificalis ecclesiae Ravennatis');
    expect(agnellus.placeIn('openmgh.bsb00000858'), '265');
    // Lives of the same saint are other works, and one work can be in two volumes.
    expect(called('Anonymous', 'Vita S. Lupi episcopi Trecensis').variants, hasLength(2));
    expect(called('Adso of Montier-en-Der', 'Vita S. Frodoberti').variants, hasLength(2));
  });

  test('texts with a wrong number or title stand with their work', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> work(String id) => corpus.authors
        .expand((a) => a.works)
        .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));
    for (final MapEntry(key: id, value: title) in textTitles.entries) {
      expect(plainName(work(id).title), isNot(''), reason: title);
    }
    expect(work('stoa0040.stoa041.opp-lat2'), same(work('scta.augustineenchiridion')));
    expect(
      work('stoa0040.stoa041.opp-lat2'),
      isNot(same(work('migne-latin.augustinus-de-fide-et-operibus'))),
    );
    // Prosper wrote one of the two letters, Hilary the other.
    expect(work('tmp754.tmp754.opp-lat1'), same(work('stoa0237.stoa001.opp-lat1')));
    expect(work('tmp755.tmp755.opp-lat1'), isNot(same(work('stoa0237.stoa001.opp-lat1'))));
    // The third book on farming is not that on the Latin language.
    expect(work('lacus-curtius.varro'), same(work('lacus-curtius.varro-de-re-rustica')));
    expect(work('latin-library.sen-sen-hercules').title, 'Hercules Oetaeus');
    // By Ambrosiaster, though they stand among the works of Ambrose.
    for (final id in textAuthors.keys) {
      // A volume stands under each work in it, all by the same author.
      final authors = {
        for (final a in corpus.authors)
          for (final w in a.works)
            if (w.variants.any((t) => t.id == id)) w.author,
      };
      expect(authors, {textAuthors[id]}, reason: id);
    }
    expect(work('stoa0022.stoa055a.opp-lat1'), same(work('migne-fathers.ambrosiaster-ad-romanos')));
    expect(work('tmp1272.tmp1272.opp-lat1').variants, hasLength(2));
    // GLAUx has letters where the Thesaurus has one number, or two.
    expect(work('glaux.0007-084a'), same(work('tlg0007.tlg084a.perseus-grc3')));
    expect(work('glaux.0007-084b'), same(work('tlg0007.tlg084b.perseus-grc3')));
    expect(work('glaux.0007-052b'), same(work('tlg0007.tlg052.perseus-grc1')));
  });

  test('a text that holds several works stands under each of them', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    final works = [for (final a in corpus.authors) ...a.works];
    final ids = {
      for (final w in works)
        for (final t in w.variants) t.id,
    };
    List<WorkGroup<CorpusText>> having(String id) => [
      for (final w in works)
        if (w.variants.any((t) => t.id == id)) w,
    ];
    for (final MapEntry(key: id, value: held) in {...worksWithin, ...alsoWorks}.entries) {
      final under = having(id);
      expect(ids, contains(id));
      for (final work in held) {
        expect(
          under.where((w) => w.key == 'cts:$work' || w.variants.any((t) => t.id == work)),
          isNotEmpty,
          reason: '$id under $work',
        );
      }
      // Its own work comes to these, unless it is one of them, and authors without a numbered one,
      // and what its table of contents has.
      final places = {
        ...?authorsWithin[id]?.values,
        ...?speakersWithin[id]?.values,
        for (final w in mghContents[id] ?? const <WorkWithin>[]) w.place,
      };
      final others = under.where(
        (w) =>
            places.contains(w.placeIn(id)) &&
            !held.any((h) => w.key == 'cts:$h' || w.variants.any((t) => t.id == h)),
      );
      final own = under.length - held.length - others.length;
      expect(own, underWorksAlone.contains(id) ? 0 : inInclusiveRange(0, 1), reason: id);
    }
    expect({...worksWithin.keys, ...alsoWorks.keys}, containsAll(underWorksAlone));
    expect(corpus.authors.map((a) => a.author), isNot(contains('Adolfus Busse')));

    // A volume is no edition to set beside another one, page by page.
    final isagoge = having('ogl.commentaria-04-1').singleWhere((w) => w.title == 'Isagoge');
    expect(isagoge.holdsMore('ogl.commentaria-04-1'), isTrue);
    expect(isagoge.areApart('ogl.commentaria-04-1', 'tlg2034.tlg006.opp-grc1'), isTrue);
    expect(isagoge.areApart('tlg2034.tlg006.reader-grc', 'tlg2034.tlg006.opp-grc1'), isFalse);
    // Whoever looks for Chrysippus finds the collection that has him, and it stands with its
    // editor, too. That of Pindar's songs has nothing but these.
    final ethics = having('tlg1264.tlg002.1st1k-grc1').single;
    expect(ethics.placeIn('ogl.stoicorumveterum-3'), 'vol._iii.1.head1');
    final stoics = having('ogl.stoicorumveterum-3');
    expect(stoics, contains(ethics));
    expect(stoics.map((w) => w.author), containsAll(['Chrysippus', 'Hans von Arnim']));
    final songs = having('ogl.poetae-lyrici-graeci-1-pindari-carmina');
    expect({for (final w in songs) w.author}, {'Pindar'});
    expect(songs, hasLength(4));
    // One with a single work in it is simply an edition.
    final categories = having('ogl.commentaria-08').single;
    expect(categories, same(having('tlg4013.tlg003.1st1k-grc1').single));
    expect(categories.holdsMore('ogl.commentaria-08'), isFalse);
    // The dialogues called Alcibiades are no books of one work.
    expect(having('vetera-novis-sa.plato-alcibiades-2').single.key, 'cts:tlg0059.tlg014');
    // The speeches on the Son share their title, but not their number.
    expect(having('pg36.oratio-30').single.key, 'cts:tlg2022.tlg010');
    expect(
      having('public-domain.pg18755'),
      having('vetera-novis.summa-theologiae-secunda-secundae'),
    );
  });

  test('the volumes of the MGH stand with the other editions of what is in them', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> work(String author, String title) => corpus.authors
        .singleWhere((a) => a.author == author)
        .works
        .singleWhere((w) => w.title == title);
    List<String> ids(String author, String title) => [
      for (final t in work(author, title).variants) t.id,
    ];
    expect(
      ids('Einhard', 'Vita Caroli Magni'),
      containsAll(['openmgh.bsb00000728', 'latin-library.ein']),
    );
    expect(
      ids('Victor of Vita', 'Historia persecutionis Africanae provinciae'),
      containsAll(['openmgh.bsb00000788', 'stoa0292d.stoa001.opp-lat1']),
    );
    // The *Scriptores rerum Langobardicarum* have it, from page 47.
    final langobards = work('Paul the Deacon', 'Historia Langobardorum');
    expect(langobards.placeIn('openmgh.bsb00000858'), '47.2');
    expect(langobards.holdsMore('openmgh.bsb00000858'), isTrue);
    // Two lives of one emperor, by two authors.
    expect(ids('Thegan', 'Vita Hludowici Imperatoris'), contains('openmgh.bsb00000712'));
    expect(ids('The Astronomer', 'Vita Ludovici Pii'), contains('openmgh.bsb00000712'));
    expect(
      corpus.authors.map((a) => a.author).toSet().intersection({
        'Hincmarus Remensis',
        'Liudprand of Cremona',
        'Ruotger',
        'Salvian of Marseille', //
        'Theganus', 'Victor Vitensis',
      }),
      isEmpty,
    );
  });

  test(
    'Greek, Arabic and Latin versions of a work stand together, and prints with their authors',
    () async {
      final corpus = corpusOf(await corpusTexts(collections));
      final authors = {for (final a in corpus.authors) a.author: a};
      WorkGroup<CorpusText> work(String author, String title) =>
          authors[author]!.works.singleWhere((w) => w.title == title);
      List<String> ids(String author, String title) => [
        for (final t in work(author, title).variants) t.id,
      ];
      expect(
        ids('Aristotle', 'Parts of Animals'),
        containsAll([
          'alcorpus-aris-anim2.ar',
          'alcorpus-aris-anim2.la',
          'tlg0086.tlg030.1st1k-grc1', //
        ]),
      );
      // Called *On the Use of Breathing* there, but it is the book on the pulse.
      expect(
        ids('Galen', 'De usu pulsuum'),
        containsAll(['alcorpus-galen-pulsus.la', 'tlg0057.tlg031.1st1k-grc1']),
      );
      expect(ids('Galen', 'De symptomatum causis'), contains('alcorpus-galen-accidenti.la'));
      expect(
        work('Alexander of Aphrodisias', 'On the Senses').placeIn('tlg0732.tlg012.1st1k-grc1'),
        '3.3.head1',
      );
      expect(
        ids('Pseudo-Aristotle', 'Liber de causis'),
        containsAll(['alcorpus-ps-aris-caus.ar', 'vetera-novis.liber-de-causis']),
      );
      expect(
        ids('Gregory the Great', 'Homiliae in Ezechielem'),
        containsAll(['medieval-ocr.blb-7645855', 'migne-fathers.gregorius-in-ezechielem']),
      );
      expect(ids('Amerigo Vespucci', 'Mundus novus'), hasLength(2)); // Latin and German
      expect(
        authors.keys.toSet().intersection({
          'Reichenau (collection)',
          'Petrus Lombardus',
          'Bernardus Claraevallensis',
          'al-Ġazālī', //
          'Claudius Ptolemaeus',
          'Pseudo-Thomas',
          'Lotario dei Segni',
          'Vicentius Lerinensis',
        }),
        isEmpty,
      );
      expect(
        ids("Qur'an", "Qur'an"),
        unorderedEquals([
          'italian-thought.quran-calza',
          'quran-wikisource',
          'quran-uthmani',
          'quran-simple-clean',
          'quran-uthmani-min',
          'quran-de-rwwad',
          'quran-de-aburida',
          'quran-es-montada-eu',
          'quran-es-montada-latin',
          'quran-fa-ih',
          'quran-fr-montada',
          'quran-hi-omari',
          'quran-id-affairs',
          'quran-id-complex',
          'quran-id-sabiq',
          'quran-pt-nasr',
          'quran-tr-rwwad',
          'quran-tr-shaban',
          'quran-ur-junagarhi',
          'quran-zh-makin',
          'quran-zh-suliman',
          'quran-bs-rwwad',
          'quran-hr-rwwad',
          'quran-ja-saeedsato',
          'quran-nl-center',
          'quran-sq-rwwad',
          'quran-sr-rwwad',
          'quran-sv-rwwad',
          'quran-tl-rwwad',
          'quran-en-palmer',
          'quran-en-sale',
          'quran-en-yusuf-ali',
          'quran-ru-sablukov',
          'quran-ru-krachkovsky',
          'quran-ur-kanzuliman',
          'quran-ur-mahmudulhasan',
          'quran-nl-keyzer',
          'quran-fr-hameedullah',
          'bubenheim',
          'eebo.quran-ross',
          'pickthall',
          'quran',
          'rodwell',
          'wikisource-fr.quran-savary',
          'world-literature.pg2800', // Rodwell, Gutenberg edition
          'world-literature.pg7440', // Sale
        ]),
      );
      expect(
        ids('Testamentum Abrahae', 'Testamentum Abrahae (recensio B)'),
        containsAll(['ocp.testament-abraham-b-james', 'glaux.1701-002']),
      );
      // A Capuchin of the 17th century, not the bishop.
      expect(authors, contains('Gaudenzio da Brescia'));
    },
  );

  test('the places of works in volumes lead to these works', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    final works = [for (final a in corpus.authors) ...a.works];
    placesWithin.forEach((id, places) {
      expect(worksWithin[id], containsAll(places.keys), reason: id);
      expect(
        {for (final w in works) ?w.placeIn(id)},
        {
          ...places.values,
          ...?authorsWithin[id]?.values,
          for (final w in mghContents[id] ?? const <WorkWithin>[]) w.place,
        },
        reason: '$id: each work knows its place',
      );
    });
  });

  test('the Latin Fathers after Migne stand with their other editions', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> of(String id) =>
        corpus.authors.expand((a) => a.works).singleWhere((w) => w.variants.any((t) => t.id == id));
    for (final (migne, other) in [
      ('arnobius-adversus-gentes', 'stoa0034.stoa001.opp-lat1'),
      ('cassianus-collationes', 'stoa0076c.stoa001.opp-lat2'),
      ('cassiodorus-chronicon', 'tmp1181.tmp1181.opp-lat1'),
      ('cyprianus-de-idolorum-vanitate', 'stoa0104a.stoa006.opp-lat1'),
      ('gregorius-turonensis-historia-francorum', 'latin-library.gregorytours-gregorytours'),
      ('lactantius-divinae-institutiones', 'stoa0171.stoa009.opp-lat1'),
      ('orosius-de-arbitrii-libertate', 'stoa0215c.stoa002.opp-lat1'),
      ('vincentius-commonitoria', 'vetera-novis.commonitorium'),
    ]) {
      expect(of('migne-fathers.$migne'), same(of(other)), reason: migne);
    }
    // Two numbers for one work.
    expect(of('stoa0249a.stoa001.opp-lat1'), same(of('stoa0249a.stoa004.opp-lat1')));
    // Doubtful letters, not the three on Martin.
    expect(of('migne-fathers.sulpicius-epistolae'), isNot(same(of('stoa0270.stoa005.opp-lat1'))));
    // Another man, two hundred years later.
    expect(of('stoa0034a.stoa003.opp-lat1').author, 'Arnobius the Younger');
  });

  test('authors who are only in collections stand under their names, each once', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    final authors = {for (final a in corpus.authors) a.author: a};
    authorsWithin.forEach((id, places) {
      places.forEach((name, place) {
        final author = authors[knownAuthor(name)];
        expect(author, isNotNull, reason: '$name stands under another name');
        expect(
          // The epigrams of Xenophanes have a number of their own, and begin there, too.
          author!.works.where((w) => w.placeIn(id) == place && w.title.contains('Fragment')),
          hasLength(1),
          reason: '$name in $id',
        );
      });
    });
    final cratinus = authors['Cratinus']!.works.singleWhere((w) => w.title == 'Fragmenta');
    expect(authors['Cratinus']!.works.map((w) => w.title), ['Apud Athenaeum', 'Fragmenta']);
    expect(cratinus.variants.map((t) => t.id), ['ogl.comicorumatticorum-1', 'ogl.meineke-fcg2']);
    // As historian, poet and philosopher.
    final ion = authors['Ion Chius']!.works.singleWhere((w) => w.title == 'Fragmenta');
    expect(ion.variants, hasLength(5));
  });

  test('a Father stands with his extracts, and a poet with his epigrams', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    final authors = {for (final a in corpus.authors) a.author: a};
    speakersWithin.forEach((id, places) {
      places.forEach((name, place) {
        final works = authors[knownAuthor(name)]?.works.where((w) => w.placeIn(id) == place);
        expect(works, hasLength(1), reason: '$name in $id');
        final title = switch (id.split('.').first) {
          'tlg7000' => 'Epigram',
          'tlg0008' => 'Apud Athenaeum',
          'phi1254' => 'Apud Gellium',
          _ => 'Fragmenta in catenis',
        };
        expect(works!.single.title, startsWith(title), reason: name);
      });
    });
    // His poem is known from Athenaeus alone.
    expect(authors['Archestratus']!.works.single.variants.map((t) => t.id), [
      'tlg0008.tlg001.perseus-grc3',
      'tlg0008.tlg001.perseus-grc4',
    ]);
    expect(
      authors['Athenaeus of Naucratis']!.works.map((w) => w.title),
      contains('Deipnosophistae'),
    );
    // The catenae stay with the rest of their own, too.
    expect(
      authors['Severian of Gabala']!.works.first.variants.map((t) => t.collection?.id).toSet(),
      hasLength(1),
    );
    expect(authors['Catenae (Novum Testamentum)']!.works, hasLength(greaterThan(25)));
    // The volumes in their order, 10 after 9.
    expect(authors['Meleager']!.works.single.variants.map((t) => t.id), [
      for (var n = 6; n <= 10; n++) 'tlg7000.tlg001.perseus-grc$n',
    ]);
    // With the epigrams that are here on their own.
    final theodoridas = authors['Theodoridas']!.works
        .singleWhere((w) => w.title.startsWith('Epigram'))
        .variants
        .map((t) => t.id);
    expect(theodoridas, contains('glaux.1715-001'));
    expect(theodoridas.length, greaterThan(1));
    // Two poets have this name, and a historian.
    expect(authors['Antipater']!.works.map((w) => w.title), isNot(contains('Epigrammata')));
    expect(
      authors['Callimachus']!.works
          .where((w) => w.title.startsWith('Epigram'))
          .first
          .variants
          .map((t) => t.id),
      containsAll(['glaux.0533-003', 'tlg7000.tlg001.perseus-grc6']),
    );
  });

  test('every title of the list leads texts to their work', () async {
    final scans = File.fromUri(root.resolve('app/assets/medieval_sources.json'));
    final texts = await corpusTexts(collections);
    final corpus = Corpus.of(
      [
        for (final t in texts) t.facts,
        // Facsimiles have works, too.
        for (final w in (jsonDecode(scans.readAsStringSync()) as Map)['witnesses']! as List)
          for (final r in (w as Map)['readings'] as List? ?? const [])
            (
              id: 'facsimile.${w['id']}.${(r as Map)['title']}',
              author: (r['author'] ?? w['author']) as String?,
              title: r['title']! as String,
              language: r['language']! as String,
              references: 'plain',
              book: null,
            ),
      ],
      (facts) => facts,
      within: worksInGraeca([
        for (final t in texts)
          if (t.collection?.id == 'patrologia-graeca-works') (id: t.id, edition: t.work?.edition),
      ]),
    );
    final authors = {for (final a in corpus.authors) a.author: a};
    final problems = <String>[];
    for (final MapEntry(key: author, value: titles) in workTitles.entries) {
      final group = authors[author];
      if (group == null) {
        problems.add('No author $author');
        continue;
      }
      for (final MapEntry(key: title, value: others) in titles.entries) {
        final work = group.works
            .where(
              (w) => w.variants.any(
                (t) =>
                    plainName(_bare(_called(t))) == plainName(title) ||
                    // The tables of contents of the Patrologia Graeca name it.
                    w.holdsMore(t.id) && plainName(w.title) == plainName(title) ||
                    // A work whose texts are its parts, as the homilies in Migne, is named after them.
                    w.partOf(t.id) != null &&
                        plainName(workPartOf(_bare(_called(t)))!.whole) == plainName(title),
              ),
            )
            .toList();
        for (final other in others) {
          final found = [
            for (final w in group.works)
              for (final t in w.variants)
                if (plainName(_bare(_called(t))) == plainName(other) ||
                    w.partOf(t.id) != null &&
                        plainName(workPartOf(_bare(_called(t)))!.whole) == plainName(other))
                  (w, t),
          ];
          if (found.isEmpty) problems.add('$author: nobody has "$other"');
          for (final (w, t) in found) {
            if (w.variants.length < 2) problems.add('$author: "$other" (${t.id}) stays alone');
          }
        }
        if (work.isEmpty &&
            !const {
              'De Imitatione Christi',
              'De lingua Latina',
              'Periochae',
              'Orationes',
              'Declamationes',
            }.contains(title)) {
          problems.add('$author: no work is called "$title"');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test(
    'speculative philosophy works pair across scripts, collections and editions (PAIR-01)',
    () async {
      final corpus = corpusOf(await corpusTexts(collections));
      WorkGroup<CorpusText> work(String id) => corpus.authors
          .expand((a) => a.works)
          .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));

      // al-Ghazali: al-Munqidh min al-dalal (Arabic Wikisource + pack + Field 1909 English)
      expect(
        work('arabic-wikisource.ghazali-munqidh'),
        same(work('wikisource.al-ghazali-confessions')),
      );
      expect(work('arabic-wikisource.ghazali-munqidh'), same(work('munqidh')));
      expect(work('arabic-wikisource.ghazali-tahafut'), same(work('openiti-tahafut')));
      expect(work('arabic-wikisource.ghazali-mustasfa'), same(work('openiti-mustasfa')));
      expect(work('arabic-wikisource.ghazali-miyar'), same(work('openiti-miyar-ilm')));

      // Alcinous Didaskalikos (First1K Greek under TLG Albinus + Vetera Novis Greek/English)
      expect(
        work('tlg0693.tlg001.1st1k-grc1'),
        same(work('vetera-library-a.alcinous-didaskalikos-en')),
      );
      expect(work('tlg0693.tlg001.1st1k-grc1').author, 'Alcinous');
      expect(work('tlg0693.tlg002.1st1k-grc1').author, 'Albinus');

      // Anselm of Canterbury (SCTA + Vetera Novis + LTA)
      expect(work('scta.anselmmonologion'), same(work('vetera-library-a.anselm-monologion-en')));
      expect(work('scta.aqaa4a').author, 'Anselm of Canterbury');
      expect(work('author-expansion.lta-69460-158-3228').author, 'Anselm of Canterbury');

      // Maimonides Guide for the Perplexed (JRB + HE + FR + Latin Dux neutrorum)
      expect(
        work('sefaria-classics.guide-for-the-perplexed'),
        same(work('maimonides-dux-1520-bamberg')),
      );
      expect(
        work('otzar-etext-a.guide-munk-1856-jrb'),
        same(work('judaica-etext-a.sefaria-tc-b3d4934366b6-fr')),
      );

      // Pseudo-Aristotle Liber de causis (Neoplatonic + ALCorpus + DCGAS + Vetera Novis)
      expect(work('neoplatonic.causis-ar'), same(work('alcorpus-ps-aris-caus.ar')));
      expect(work('neoplatonic.causis-la'), same(work('vetera-library-a.liber-de-causis-en')));

      // Plotinus Enneades (Greek + English MacKenna + French Bouillet + Guthrie 4-vol English)
      expect(work('tlg2000.tlg001.1st1k-grc1'), same(work('wikisource.plotinus-enneads')));
      expect(work('tlg2000.tlg001.1st1k-grc1'), same(work('wikisource-fr.plotinus-enneades')));
      expect(work('tlg2000.tlg001.1st1k-grc1'), same(work('classical-history.pg42930')));

      // Proclus: Elements of Theology (GRC + EN + Arabic), Platonic Theology, In Cratylum
      expect(
        work('neoplatonic.elements-creuzer'),
        same(work('dcgas.dcgas-2025-procl-institutiotheologica-transl-ar1')),
      );
      expect(work('wikisource.proclus-platonic-theology'), same(work('classical-history.pg77393')));
      expect(
        work('vetera-novis.proclus-in-platonis-cratylum'),
        same(work('neoplatonic.cratylus-taylor')),
      );

      // Ibn Rushd: Bidaya, Prior Analytics, Parva naturalia
      expect(work('arabic-wikisource.ibn-rushd-bidaya'), same(work('openiti-bidaya')));
      expect(work('alcorpus-aver-mcanprio.la'), same(work('arabic-wikisource.ibn-rushd-qiyas')));
      expect(
        work('alcorpus-aver-epparv.la'),
        same(work('dcgas.dcgas-2025-ibnrushd-arist-desensuetsensib-comm-talkhis-ar1')),
      );

      // John of Damascus: On Holy Images (EN) + Orationes de imaginibus (GRC/LA)
      expect(work('pg94.orationes-de-imaginibus'), same(work('classical-history.pg49917')));
    },
  );

  test(
    'already-hosted HF speculative philosophy texts pair with existing witnesses (PAIR-02)',
    () async {
      final corpus = corpusOf(await corpusTexts(collections));
      WorkGroup<CorpusText> work(String id) => corpus.authors
          .expand((a) => a.works)
          .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));

      // Maimonides Guide for the Perplexed: Friedländer EN pairs with JRB, HE, FR, LA
      expect(
        work('speculative-philosophy-a.maimonides-guide-friedlander'),
        same(work('sefaria-classics.guide-for-the-perplexed')),
      );

      // Leibniz Monadologie: DE pairs with FR La Monadologie
      expect(
        work('speculative-philosophy-a.leibniz-monadologie-de'),
        same(work('french-thought.leibniz-monadologie')),
      );

      // Ibn Tufayl Hayy ibn Yaqzan: Ockley & Bronnle EN pair with Arabic & 1686 Ashwell EN
      expect(
        work('speculative-philosophy-a.ibn-tufayl-hayy-ockley'),
        same(work('speculative-philosophy-a.ibn-tufayl-hayy-bronnle')),
      );
      expect(
        work('speculative-philosophy-a.ibn-tufayl-hayy-ockley'),
        same(work('hq-arabic.90463596')),
      );
      expect(
        work('speculative-philosophy-a.ibn-tufayl-hayy-ockley'),
        same(work('eebo.ibn-tufayl-hayy')),
      );

      // Plotinus Enneades: Kiefer 1905 DE vols 1-2 pair with Greek & English Enneads
      expect(
        work('speculative-philosophy-b.plotinus-enneads-kiefer-1'),
        same(work('tlg2000.tlg001.1st1k-grc1')),
      );
      expect(
        work('speculative-philosophy-b.plotinus-enneads-kiefer-2'),
        same(work('tlg2000.tlg001.1st1k-grc1')),
      );

      // Philo BKV German translations pair with Greek & English originals
      expect(
        work('speculative-philosophy-a.philo-de-opificio-mundi-de'),
        same(work('tlg0018.tlg001.1st1k-grc1')),
      );
      expect(
        work('speculative-philosophy-a.philo-de-abrahamo-de'),
        same(work('tlg0018.tlg020.1st1k-grc1')),
      );

      // Pseudo-Dionysius BKV German translations pair with Greek/Latin/English
      expect(
        work('speculative-philosophy-a.dionysius-celestial-hierarchy-de'),
        same(work('wikisource.dionysius-areopagita-de-caelesti-hierarchia')),
      );
      expect(
        work('speculative-philosophy-a.dionysius-ecclesiastical-hierarchy-de'),
        same(work('pg3.de-ecclesiastica-hierarchia')),
      );
      expect(
        work('speculative-philosophy-a.dionysius-ecclesiastical-hierarchy-de'),
        same(work('scta.dionysiusecclesiastica')),
      );

      // Origen BKV German translations pair with existing Greek/English
      expect(
        work('speculative-philosophy-a.origen-contra-celsum-de'),
        same(work('tlg2042.tlg001.perseus-grc1')),
      );
      expect(
        work('speculative-philosophy-a.origen-de-principiis-de'),
        same(work('fathers.origen-first-principles')),
      );

      // Kant BBAW Latin-German pairs stand together
      expect(
        work('speculative-philosophy-b.kant-meditationes-de-igne-la'),
        same(work('speculative-philosophy-b.kant-meditationes-de-igne-de')),
      );
      expect(
        work('speculative-philosophy-b.kant-nova-dilucidatio-la'),
        same(work('speculative-philosophy-b.kant-nova-dilucidatio-de')),
      );
      expect(
        work('speculative-philosophy-b.kant-monadologia-physica-la'),
        same(work('speculative-philosophy-b.kant-monadologia-physica-de')),
      );

      // Ibn Rushd: Fasl al-maqal & Tahafut al-tahafut Arabic witnesses present
      expect(work('speculative-philosophy-b.averroes-fasl-ar-ws').author, 'Ibn Rushd');
      expect(work('speculative-philosophy-b.averroes-tahafut-ar-openiti').author, 'Ibn Rushd');
      expect(work('speculative-philosophy-a.averroes-poetics-la').author, 'Ibn Rushd');
    },
  );

  test('PAIR-03 Wave 3A published witnesses pair across languages and volumes', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> work(String id) => corpus.authors
        .expand((a) => a.works)
        .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));

    // Aquinas Summa contra Gentiles: Rickaby 1905 EN pairs with Latin Books I-IV
    expect(
      work('speculative-philosophy-a.aquinas-scg-rickaby-1905'),
      same(work('vetera-novis.summa-contra-gentiles-liber-primus')),
    );

    // Eriugena Periphyseon: Noack 1870 DE pairs with Migne PL 122 Latin
    expect(
      work('speculative-philosophy-a.eriugena-periphyseon-noack-1870'),
      same(work('migne-carolingian.eriugena-de-divisione-naturae')),
    );

    // Proclus Euclid Commentary: Vol. 2 (PG 79455) pairs with Vol. 1 (PG 74253)
    expect(
      work('speculative-philosophy-a.proclus-euclid-vol2-taylor'),
      same(work('classical-history.pg74253')),
    );

    // Leibniz Monadology: trilingual fr (Bertrand & Piat) + de (PG 39441) + en (Latta 1898)
    expect(
      work('speculative-philosophy-b.leibniz-monadology-latta-en'),
      same(work('french-thought.leibniz-monadologie')),
    );
    expect(
      work('speculative-philosophy-a.leibniz-monadologie-piat-fr'),
      same(work('speculative-philosophy-a.leibniz-monadologie-de')),
    );

    // Hegel multi-volume works group together cleanly
    expect(
      work('speculative-philosophy-a.hegel-wissenschaft-logik-1-de'),
      same(work('speculative-philosophy-a.hegel-wissenschaft-logik-2-de')),
    );
    expect(
      work('speculative-philosophy-a.hegel-history-philosophy-1-en'),
      same(work('speculative-philosophy-a.hegel-history-philosophy-3-en')),
    );

    // al-Ghazali: Ayyuha l-walad pairs with Arabic Wikisource 2023; Mishkat present
    expect(
      work('speculative-philosophy-b.ghazali-ayyuha-al-walad-ar'),
      same(work('arabic-wikisource.ghazali-walad')),
    );
    expect(work('speculative-philosophy-b.ghazali-mishkat-ar').author, 'Al-Ghazali');
  });

  test('PAIR-03 Wave 3B published witnesses pair across languages and volumes', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> work(String id) => corpus.authors
        .expand((a) => a.works)
        .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));

    // Leibniz Monadologie (Nolen 1881 FR) pairs 1:1 with Latta 1898 EN
    expect(
      work('speculative-philosophy-b.leibniz-monadologie-nolen-fr'),
      same(work('speculative-philosophy-b.leibniz-monadology-latta-en')),
    );

    // Spinoza Ethica (LA) and Tractatus de intellectus emendatione (LA) pair with Elwes EN
    expect(
      work('speculative-philosophy-b.spinoza-ethica-la'),
      same(work('philosophy-translations.pg3800')),
    );
    expect(
      work('speculative-philosophy-b.spinoza-tie-la'),
      same(work('philosophy-translations.pg1016')),
    );

    // Descartes Meditationes (Adam & Tannery LA) pairs with Molyneux 1680 EN
    expect(
      work('speculative-philosophy-b.descartes-meditationes-at-la'),
      same(work('eebo.descartes-meditations-molyneux')),
    );

    // Plotinus MacKenna Enneads I-V group together cleanly with Kiefer DE
    expect(
      work('speculative-philosophy-b.plotinus-ennead-1-mackenna-en'),
      same(work('speculative-philosophy-b.plotinus-ennead-5-mackenna-en')),
    );
    expect(
      work('speculative-philosophy-b.plotinus-ennead-1-mackenna-en'),
      same(work('speculative-philosophy-b.plotinus-enneads-kiefer-1')),
    );

    // Meister Eckhart Sermons (Field 1909 EN), al-Ghazali Alchemy of Happiness (Field 1909 EN),
    // and John Duns Scotus Quaestiones subtilissimae in Metaphysicen (LA) present under canonical authors
    expect(work('speculative-philosophy-b.eckhart-sermons-field-en').author, 'Meister Eckhart');
    expect(
      work('speculative-philosophy-b.ghazali-alchemy-of-happiness-field-en').author,
      'Al-Ghazali',
    );
    expect(
      work('speculative-philosophy-b.duns-scotus-quaestiones-metaphysicen-la').author,
      'John Duns Scotus',
    );
  });

  test(
    'PAIR-03 Wave 3C published originals pair across Greek, Latin, Arabic and English',
    () async {
      final corpus = corpusOf(await corpusTexts(collections));
      WorkGroup<CorpusText> work(String id) => corpus.authors
          .expand((a) => a.works)
          .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));

      // Plotinus Greek Enneads I-VI pair directly with MacKenna EN and Kiefer DE
      for (var i = 1; i <= 5; i++) {
        expect(
          work('speculative-philosophy-b.plotinus-ennead-$i-grc'),
          same(work('speculative-philosophy-b.plotinus-ennead-$i-mackenna-en')),
        );
      }
      expect(
        work('speculative-philosophy-b.plotinus-ennead-6-grc'),
        same(work('speculative-philosophy-b.plotinus-ennead-1-grc')),
      );

      // Boethius De Trinitate, Spinoza TTP, al-Ghazali al-Maqsad, Anselm De libertate arbitrii,
      // and John of Damascus Expositio fidei orthodoxae resolve under canonical authors
      expect(
        work('speculative-philosophy-b.boethius-de-trinitate-la'),
        same(work('lta-annotated.64690-064-6953')),
      );
      expect(work('speculative-philosophy-b.spinoza-ttp-la').author, 'Benedictus de Spinoza');
      expect(work('speculative-philosophy-b.ghazali-maqsad-al-asna-ar').author, 'Al-Ghazali');
      expect(
        work('speculative-philosophy-b.anselm-de-libertate-arbitrii-la').author,
        'Anselm of Canterbury',
      );
      expect(
        work('speculative-philosophy-b.john-of-damascus-de-fide-orthodoxa-grc').author,
        'John of Damascus',
      );
    },
  );

  test('PAIR-03 Wave 3D works pair across Greek, Latin, French, English and German', () async {
    final corpus = corpusOf(await corpusTexts(collections));
    WorkGroup<CorpusText> work(String id) => corpus.authors
        .expand((a) => a.works)
        .singleWhere((w) => w.variants.any((t) => t.id == id), orElse: () => fail('No text $id'));

    // Complete 5-work Corpus Dionysiacum pairs across grc, la, en, fr, de
    expect(
      work('speculative-philosophy-b.dionysius-celestial-hierarchy-darboy-fr'),
      same(work('pg3.de-caelesti-hierarchia')),
    );
    expect(
      work('speculative-philosophy-b.dionysius-ecclesiastical-hierarchy-parker-en'),
      same(work('pg3.de-ecclesiastica-hierarchia')),
    );
    expect(
      work('speculative-philosophy-b.dionysius-ecclesiastical-hierarchy-darboy-fr'),
      same(work('pg3.de-ecclesiastica-hierarchia')),
    );
    expect(
      work('speculative-philosophy-b.dionysius-divine-names-darboy-fr'),
      same(work('pg3.de-divinis-nominibus')),
    );
    expect(
      work('speculative-philosophy-b.dionysius-mystical-theology-darboy-fr'),
      same(work('pg3.de-mystica-theologia')),
    );
    expect(
      work('speculative-philosophy-b.dionysius-epistles-parker-en'),
      same(work('pg3.epistolae')),
    );
    expect(
      work('speculative-philosophy-b.dionysius-epistles-darboy-fr'),
      same(work('pg3.epistolae')),
    );

    // Descartes Meditations (Luynes FR) pairs directly with Adam & Tannery LA and Molyneux EN
    expect(
      work('speculative-philosophy-b.descartes-meditationes-luynes-fr'),
      same(work('speculative-philosophy-b.descartes-meditationes-at-la')),
    );
    expect(
      work('speculative-philosophy-b.descartes-meditationes-luynes-fr'),
      same(work('eebo.descartes-meditations-molyneux')),
    );

    // Anselm De veritate and Aquinas De unitate intellectus resolve under canonical authors
    expect(work('speculative-philosophy-b.anselm-de-veritate-la').author, 'Anselm of Canterbury');
    expect(
      work('speculative-philosophy-b.aquinas-de-unitate-intellectus-la').author,
      'Thomas Aquinas',
    );
  });
}

/// What a text is, if its title in our sources is wrong.
String _called(WorkFacts t) => textTitles[t.id] ?? t.title;

String _bare(String title) => title.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '');
