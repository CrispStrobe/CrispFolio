import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(
  String id,
  String title, {
  String? author,
  String language = 'grc',
  String references = 'plain',
}) => PackInfo(
  id: id,
  title: title,
  author: author,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'test',
  source: 'test',
  references: references,
);

void main() {
  test('reviewed work aliases connect scripts without matching unrelated authors', () {
    final a = _info('a', 'Metaphysik', author: 'Aristoteles', language: 'de');
    final b = _info('b', 'ما بعد الطبيعة', author: 'أرسطو', language: 'ar');
    final c = _info('c', 'Metaphysik', author: 'Kant', language: 'de');
    expect(reviewedEditions.identify(b.author, b.title)?.id, 'work:aristotle/metaphysics');
    expect(isSameWork(a, b), isTrue);
    expect(isSameWork(a, c), isFalse);
    final corpus = Corpus.of([a, b, c], factsOf);
    expect(corpus.workOf(factsOf(a))!.variants, unorderedEquals([a, b]));
    expect(corpus.workOf(factsOf(b)), same(corpus.workOf(factsOf(a))));
  });

  test('a dataset bridge cannot collapse distinct CTS works', () {
    final a = _info('tlg0059.tlg001.test', 'A', author: 'Plato');
    final b = _info('tlg0059.tlg002.test', 'B', author: 'Plato');
    final c = _info('c', 'C', author: 'Plato');
    final joined = Corpus.of([a, c], factsOf, datasetWork: (_) => 'author/work');
    expect(joined.workOf(factsOf(a))!.variants, unorderedEquals([a, c]));
    final conflict = Corpus.of([a, b, c], factsOf, datasetWork: (_) => 'author/work');
    expect(conflict.workOf(factsOf(a))!.variants, [a]);
    expect(conflict.workOf(factsOf(b))!.variants, [b]);
  });

  test('language precedes source and variants survive canonical author matching', () {
    PackInfo entry(String id, String author, String title, String lang, String source) =>
        PackInfo.fromJson({
          ..._info(id, title, author: author, language: lang).toJson(),
          'source': source,
        });
    final items = [
      entry('gr-b', 'Dionysius Areopagita', 'De divinis nominibus', 'grc', 'PG'),
      entry('latin', 'Dionysius the Areopagite', 'On the Divine Names', 'la', 'VN'),
      entry('gr-a', 'Dionysius Areopagita', 'De divinis nominibus', 'grc', 'PG'),
      entry('gr-c', 'Dionysius the Areopagite', 'On the Divine Names', 'grc', 'VN'),
      entry('other', 'Denis the Carthusian', 'On the Divine Names', 'la', 'VN'),
    ];
    final authors = Corpus.of(items, factsOf).authors;
    expect(authors, hasLength(2));
    final work = authors.singleWhere((a) => a.author == 'Pseudo-Dionysius').works.single;
    expect(work.title, 'De divinis nominibus');
    expect(work.languages.map((l) => l.language), ['grc', 'la']);
    expect(work.languages.first.variants.map((v) => v.id), ['gr-a', 'gr-b', 'gr-c']);
    expect(work.languages.last.variants.single.id, 'latin');
    expect(isParallelCandidate(items[0], items[1]), isTrue);
    expect(isParallelCandidate(items[1], items.last), isFalse);
  });

  test('a text without a number finds its work under another title', () {
    final items = [
      _info('phi0893.phi001.perseus-lat2', 'Carmina', author: 'Horace', language: 'la'),
      _info('phi0893.phi003.perseus-lat2', 'Epodi', author: 'Horace', language: 'la'),
      _info('latin-library.odes', 'Odes', author: 'Horace', language: 'la'),
      // The same title of somebody else says nothing.
      _info('odes', 'Odes', author: 'Pindar'),
    ];
    final corpus = Corpus.of(items, factsOf);
    expect(corpus.workOf(factsOf(items[2]))!.key, 'cts:phi0893.phi001');
    expect(corpus.workOf(factsOf(items[2]))!.title, 'Carmina');
    expect(corpus.workOf(factsOf(items[3]))!.title, 'Odes');
    expect(isSameWork(items[0], items[2]), isTrue);
    expect(isSameWork(items[2], items[0]), isTrue);
    expect(isSameWork(items[1], items[2]), isFalse);
  });

  test('titles that name a part', () {
    for (final (title, whole, part) in [
      ('Contra Eunomium, liber II', 'Contra Eunomium', [2]),
      ('Natural History, Book IV', 'Natural History', [4]),
      ('Nisibis 73', 'Nisibis', [73]),
      ('Historia ecclesiastica VIIII', 'Historia ecclesiastica', [9]),
      ('Homiliae in Epistolam I ad Corinthios IX', 'Homiliae in Epistolam I ad Corinthios', [9]),
      ('Patrologia Graeca, vol. 86, pars 2', 'Patrologia Graeca', [86, 2]),
      ('Mitologiarum Liber III', 'Mitologiarum', [3]),
      ('Homiliae in illud: Vidi Dominum I', 'Homiliae in illud: Vidi Dominum', [1]),
    ]) {
      final found = workPartOf(title)!;
      expect((found.whole, found.part.join('.')), (whole, part.join('.')), reason: title);
    }
    for (final title in [
      'Ad Monimum libri III',
      'Musen-Almanach für das Jahr 1796',
      'IV',
      'De VIX',
    ]) {
      expect(workPartOf(title), isNull, reason: title);
    }
  });

  test('books that are texts of their own stand below their work', () {
    final items = [
      _info('tlg2018.tlg002.1st1k-grc1', 'Historia Ecclesiastica', author: 'Eusebius of Caesarea'),
      for (final n in ['X', 'II', 'I'])
        _info('pg.$n', 'Historia ecclesiastica $n', author: 'Eusebius of Caesarea'),
      for (final n in [1, 2])
        _info(
          'syc.$n',
          'Ecclesiastical History, Book $n',
          author: 'Eusebius of Caesarea',
          language: 'syc',
        ),
      // One alone may be called so.
      _info('xii', 'Ad Marinum XII', author: 'Eusebius of Caesarea'),
    ];
    final corpus = Corpus.of(items, factsOf);
    final [other, history] = corpus.authors.single.works;
    expect(other.title, 'Ad Marinum XII');
    expect(history.title, 'Historia Ecclesiastica');
    expect(history.languages.map((l) => l.variants.map((t) => t.id).join(' ')), [
      'tlg2018.tlg002.1st1k-grc1 pg.I pg.II pg.X',
      'syc.1 syc.2',
    ]);
    expect(history.partOf('pg.X'), [10]);
    expect(history.areApart('pg.I', 'syc.2'), isTrue);
    expect(history.areApart('pg.II', 'syc.2'), isFalse);
    expect(history.areApart('pg.II', 'tlg2018.tlg002.1st1k-grc1'), isFalse);
    // Two books are not two editions.
    expect(isSameWork(items[1], items[2]), isFalse);
  });

  test('books of the Bible belong to it, whoever is named as their author', () {
    final corpus = Corpus.of([
      _info('gnt', 'Greek New Testament', references: 'bible'),
      _info('syriac.100', 'Gospel of Matthew', author: 'Matthew the Evangelist', language: 'syc'),
      _info('syriac.122', 'Acts of the Apostles', author: 'Luke the Evangelist', language: 'syc'),
      _info('syriac.137', 'Hebrews (Peshitta Version)', language: 'syc'),
      _info('coptic.bohairic-ot', 'Old Testament, Bohairic', language: 'cop'),
      // Not these, though.
      _info('coptic.thomas-gospel', 'Gospel of Thomas', language: 'cop'),
      _info('acts', 'Acts of Judas Thomas', author: 'Thomas', language: 'syc'),
    ], factsOf);
    expect(
      {for (final w in corpus.authors.first.works) w.book: w.variants.length},
      {null: 2, 'MAT': 1, 'ACT': 1, 'HEB': 1},
    );
    expect(corpus.authors.map((a) => a.author), ['Bible', 'Thomas', '']);
  });

  test('of two works with one title, the one with nothing in parentheses is the work', () {
    final items = [
      _info('tlg0086.tlg002.1st1k-grc1', 'De anima', author: 'Aristotle'),
      _info('tlg0086.tlg052.1st1k-grc1', 'De anima (codicis E fragmenta)', author: 'Aristotle'),
      _info('glaux.0086-052', 'De anima', author: 'Aristotle'),
      _info('scta.aristotledeanima', 'De Anima', author: 'Aristotle', language: 'la'),
      _info('stoa0114a.stoa001.opp-lat1', 'Benedictio Cerei (I)', author: 'Ennodius'),
      _info('stoa0114a.stoa002.opp-lat1', 'Benedictio Cerei (II)', author: 'Ennodius'),
      _info('other', 'Benedictio Cerei', author: 'Ennodius', language: 'la'),
    ];
    final corpus = Corpus.of(items, factsOf);
    expect(corpus.workOf(factsOf(items[3]))!.key, 'cts:tlg0086.tlg002');
    expect(corpus.workOf(factsOf(items.last))!.key, 'id:other');
    expect(
      [
        for (final a in corpus.authors)
          for (final w in a.works) w.title,
      ],
      [
        'De anima',
        'De anima (codicis E fragmenta)',
        'Benedictio Cerei',
        'Benedictio Cerei (I)',
        'Benedictio Cerei (II)',
      ],
    );
  });

  test('one author under many names, and people who only look alike', () {
    for (final (names, one) in [
      (['AA VV', 'AA VV (Auctores Varii)', 'Auctores Varii'], 'Various authors'),
      (['Severus, Sulpicius', 'Sulpicius Severus'], 'Sulpicius Severus'),
      (['Fulgentius Ruspensis Episcopus', 'Fulgentius of Ruspe'], 'Fulgentius of Ruspe'),
      (['Anonymus', 'Auctor Incertus'], 'Anonymous'),
      (['Theodorus Bergk.'], 'Theodor Bergk'),
    ]) {
      expect({for (final n in names) knownAuthor(n)}, {one});
    }
    for (final (a, b) in [
      ('Simplicius', 'SS Simplicius'),
      ('Eutropius', 'Eutropius Episcopus'),
      ('Gorgias', 'Gorgias Atheniensis'),
      ('Pseudo-Dionysius', 'SS Dionysius'),
      ('Augustine', 'Pseudo-Augustinus'),
    ]) {
      expect(knownAuthor(a), isNot(knownAuthor(b)));
    }
  });

  test('authorGroupOf normalises classical authors, Bible, and Quran', () {
    expect(
      authorGroupOf(_info('luther', 'Lutherbibel', language: 'de', references: 'bible')),
      'Bible',
    );
    expect(authorGroupOf(_info('quran-ar', 'Al-Quran', language: 'ar')), "Qur'an");
    // A book about the Qur'an is not the Qur'an.
    expect(
      authorGroupOf(
        _info(
          'quran-studies.itqan',
          'al-Itqān fī ʿulūm al-Qurʾān',
          author: 'al-Suyūṭī',
          language: 'ar',
        ),
      ),
      'al-Suyūṭī',
    );
    expect(authorGroupOf(_info('p1', 'Symposium', author: 'Platon')), 'Plato');
    expect(authorGroupOf(_info('p2', 'Symposium', author: 'Plato')), 'Plato');
    expect(authorGroupOf(_info('a1', 'Confessiones', author: 'Aurelius Augustinus')), 'Augustine');
    expect(authorGroupOf(_info('g1', 'al-Munqidh', author: 'al-Ghazali')), 'Al-Ghazali');
  });

  test('Latin writers have one name in the lists, whatever a collection calls them', () {
    for (final (one, other) in [
      ('Rufinus Aquileiensis', 'Rufinus, of Aquileia'),
      ('Remigius Antissiodorensis', 'Remigius, of Auxerre'),
      ('Hilarius Pictaviensis', 'Hilary, Saint, Bishop of Poitiers'),
      ('Fulgentius Ruspensis Episcopus', 'Fulgentius of Ruspe'),
      ('Cyprianus Carthaginensis', 'Cyprian Saint, Bishop of Carthage'),
      ('Joannes Cassianus', 'Cassian, John'),
      ('Prosper Tiro Aquitanus', 'St. Prosperus of Aquitaine'),
      ('Optatus Milevitanus', 'Optatus, Saint, Bishop of Mileve'),
      ('Paulus Vinfridus', 'Paul the Deacon'),
    ]) {
      expect(knownAuthor(one), knownAuthor(other));
    }
    // Other people.
    expect(knownAuthor('Arnobius Iunior'), 'Arnobius the Younger');
    expect(knownAuthor('Paulinus Mediolanensis'), 'Paulinus Mediolanensis');
    expect(knownAuthor('Remigius Lugdunensis'), 'Remigius Lugdunensis');
    expect(knownAuthor('Hilarius Arelatensis Episcopus'), 'Hilarius Arelatensis Episcopus');
    expect(knownAuthor('Fulgentius'), 'Fulgentius');
  });

  test(
    'isSameWork and isParallelCandidate match same-work editions and reject unrelated works',
    () {
      final platoGrc = _info(
        'tlg0059.tlg009.plato-grc',
        'Symposium',
        author: 'Plato',
        language: 'grc',
      );
      final platoLoeb = _info(
        'tlg0059.tlg009.plato-eng',
        'Symposium',
        author: 'Plato',
        language: 'en',
      );
      final platoJowett = _info(
        'tlg0059.tlg009.plato-jowett',
        'Symposium',
        author: 'Plato',
        language: 'en',
      );
      final platoMach = _info(
        'tlg0059.tlg009.plato-grc-de-machine',
        'Symposium (machine translation)',
        author: 'Plato',
        language: 'de',
      );
      final kant = _info('kant-krv', 'Kritik der reinen Vernunft', author: 'Kant', language: 'de');
      final augustine = _info('aug-conf', 'Confessiones', author: 'Augustine', language: 'la');
      final munqidh = _info(
        'munqidh',
        'al-Munqidh min al-dalal',
        author: 'Al-Ghazali',
        language: 'ar',
      );
      final munqidhDe = _info(
        'munqidh-de-machine',
        'al-Munqidh min al-dalal',
        author: 'Al-Ghazali',
        language: 'de',
      );

      expect(isSameWork(platoGrc, platoLoeb), isTrue);
      expect(isSameWork(platoGrc, platoJowett), isTrue);
      expect(isSameWork(platoGrc, platoMach), isTrue);
      expect(isSameWork(munqidh, munqidhDe), isTrue);

      // Unrelated works must NEVER be treated as the same work or offered for alignment!
      expect(isSameWork(platoGrc, kant), isFalse);
      expect(isParallelCandidate(platoGrc, kant), isFalse);
      expect(isParallelCandidate(augustine, kant), isFalse);
      expect(isParallelCandidate(munqidh, platoGrc), isFalse);
      expect(isParallelCandidate(munqidh, kant), isFalse);

      // Two unattributed ad-hoc user imports can still be paired for matching.
      final rawLa = _info('la', 'Title of la', language: 'la');
      final rawDe = _info('de', 'Title of de', language: 'de');
      expect(isParallelCandidate(rawLa, rawDe), isTrue);
    },
  );

  Corpus<PackInfo> corpus(List<PackInfo> texts) => Corpus.of(texts, factsOf);

  test('an id prefix is not an edition or an attribution', () {
    final text = _info('ethics', 'Ethics', author: 'Aristotle');
    final notes = _info('ethics-notes', 'Commentary', author: 'Anonymous');
    expect(isParallelCandidate(text, notes), isFalse);
    expect(isSameWork(notes, text), isFalse);
    expect(isSameWork(text, _info('ethics-de-machine', 'Ethik')), isTrue);
    expect(isSameWork(text, _info('aligned-as-ethics', 'Ethik')), isTrue);
  });

  test('a commentary on the Talmud goes with its tractate', () {
    final text = _info('sefaria.bavli.bava-batra', 'Babylonian Talmud, Bava Batra');
    final rashi = _info(
      'talmud-commentaries.rashi.bava-batra',
      'Rashi on Bava Batra',
      author: 'Rashi',
    );
    final other = _info('talmud-commentaries.rashi.berakhot', 'Rashi on Berakhot', author: 'Rashi');
    expect(
      [explains(rashi, text), explains(text, rashi), explains(other, text)],
      [true, false, false],
    );
    expect(isParallelCandidate(text, rashi), isTrue);
    expect(isParallelCandidate(rashi, text), isTrue);
    expect(isParallelCandidate(text, other), isFalse);
    expect(isSameWork(text, rashi), isFalse);
  });

  test('a commentary on the Mishnah goes with it, if it counts as the Mishnah does', () {
    final text = _info('mishnah', 'Mishnah');
    final [bartenura, yachin, rif] = [
      for (final id in [
        'mishnah-commentaries.bartenura',
        'mishnah-commentaries.yachin',
        'hebrew-law.rif',
      ])
        _info(id, 'On the Mishnah', author: 'A'),
    ];
    expect(
      [
        for (final i in [bartenura, yachin, rif]) explains(i, text),
      ],
      [true, false, false],
    );
    expect(isParallelCandidate(text, bartenura), isTrue);
    expect(isParallelCandidate(text, yachin), isFalse);

    final moshe = _info('yerushalmi-commentaries.penei-moshe.peah', 'Penei Moshe', author: 'M');
    expect(explains(moshe, _info('sefaria.yerushalmi.peah', 'Jerusalem Talmud, Peah')), isTrue);
    expect(explains(moshe, _info('sefaria.yerushalmi.demai', 'Jerusalem Talmud, Demai')), isFalse);
  });

  test('a commentary on the Mishneh Torah goes with its book', () {
    final migdal = _info('mishneh-torah-commentaries.migdal-oz.nashim', 'Migdal Oz', author: 'S');
    expect(
      [
        for (final book in ['nashim', 'nezikim'])
          explains(migdal, _info('mishneh-torah.$book', 'Mishneh Torah')),
        explains(migdal, _info('mishnah', 'Mishnah')),
      ],
      [true, false, false],
    );
  });

  test('a commentary on the Tur goes with its part', () {
    final tur = _info('hebrew-law.tur-yoreh-deah', 'Tur');
    expect(
      [
        for (final id in ['bach-yoreh-deah', 'bach-orach-chayim', 'darkhei-moshe-yoreh-deah'])
          explains(_info('hebrew-law.$id', 'On it'), tur),
      ],
      [true, false, true],
    );
    // The numbers of its comments are not those of the marks there.
    final last = _info('hebrew-law.tur-choshen-mishpat', 'Tur');
    expect(
      [
        for (final id in ['beit-yosef-choshen-mishpat', 'darkhei-moshe-choshen-mishpat'])
          explains(_info('hebrew-law.$id', 'On it'), last),
      ],
      [true, false],
    );
  });

  test('a commentary on the Shulchan Arukh goes with its part, if its places are known', () {
    PackInfo part(String name) => _info('sefaria-classics.$name', 'Shulchan Arukh');
    bool on(String id, String name) => explains(_info('hebrew-law.$id', 'On it'), part(name));
    expect([
      on('magen-avraham', 'orach-chayim'),
      on('biur-halacha', 'orach-chayim'),
      on('turei-zahav-on-shulchan-arukh-yoreh-deah', 'yoreh-deah'),
      on('beit-shmuel', 'even-haezer'),
      on('urim-vetumim-tumim-volume-2', 'choshen-mishpat'),
    ], everyElement(isTrue));
    expect([
      on('magen-avraham', 'yoreh-deah'),
      on('turei-zahav-on-shulchan-arukh-yoreh-deah', 'orach-chayim'),
      // Its comments have no marks.
      on('turei-zahav-on-shulchan-arukh-choshen-mishpat', 'choshen-mishpat'),
      on('tur-orach-chayim', 'orach-chayim'),
    ], everyElement(isFalse));
  });

  test('anonymous works and ambiguous unnumbered titles stay distinct', () {
    final a = _info('a', 'Sermones', author: 'Anonymous');
    final b = _info('b', 'Sermones', author: 'Anonymous');
    expect(isSameWork(a, b), isFalse);
    expect(corpus([a, b]).authors.single.works, hasLength(2));
    final texts = [
      for (final id in ['tlg0059.tlg001.grc', 'tlg0059.tlg002.grc', 'one', 'two'])
        _info(id, 'Dialogue', author: 'Plato'),
    ];
    final index = corpus(texts);
    expect(index.authors.single.works, hasLength(4));
    expect(index.workOf(factsOf(_info('third', 'Dialogue', author: 'Plato'))), isNull);
  });

  test('author lookup includes aliases and attested alternate spellings', () {
    final index = corpus([
      _info('a', 'De docta ignorantia', author: 'Nicholas of Cusa'),
      _info('tlg0062.tlg001.grc', 'Phalaris', author: 'Lucian of Samosata'),
      _info('tlg0062.tlg002.grc', 'Hippias', author: 'Lucianus Samosatenus'),
    ]);
    expect(
      index.authors.where((a) => a.matchesName('NICOLAUS CUSANUS')).single.author,
      'Nicholas of Cusa',
    );
    expect(
      index.authors.where((a) => a.matchesName('samosatenus')).single.author,
      'Lucian of Samosata',
    );
    expect(index.authors.where((a) => a.matchesName('Eckhart')), isEmpty);
    final names = corpus([
      _info('plato', 'Ion', author: 'Plato'),
      _info('elias', 'Commentary', author: 'Elias Neoplatonicus'),
    ]).authors;
    expect(names.where((a) => a.matchesName('Platon')).single.author, 'Plato');
    expect(names.where((a) => a.matchesName('neoplat')).single.author, 'Elias Neoplatonicus');
  });

  test('a corpus has authors, works, languages and texts', () {
    final authors = corpus([
      _info('tlg0059.tlg001.plato-eng', 'Euthyphro', author: 'Plato', language: 'en'),
      _info('tlg0059.tlg001.plato-grc', 'Euthyphro', author: 'Plato'),
      _info('tlg0059.tlg001.schleiermacher-deu', 'Euthyphron', author: 'Plato', language: 'de'),
      _info('luther', 'Lutherbibel', language: 'de', references: 'bible'),
      _info('sblgnt', 'SBLGNT', language: 'grc', references: 'bible'),
      _info('mine', 'Notes of mine', language: 'en'),
      _info('kant-krv', 'Kritik der reinen Vernunft', author: 'Immanuel Kant', language: 'de'),
    ]).authors;
    expect(authors.map((a) => a.author), ['Bible', 'Immanuel Kant', 'Plato', '']);
    // Editions of the original come before translations.
    expect(authors.first.works.single.variants.map((v) => v.id), ['sblgnt', 'luther']);
    final euthyphro = authors[2].works.single;
    expect(euthyphro.languages.map((l) => l.language), ['grc', 'de', 'en']);
    expect(authors[2].variantCount, 3);
  });

  test('between a language and its texts stand the translators', () {
    final texts = [
      _info('grc', 'Euthyphro', author: 'Plato'),
      _info('en-a', 'Euthyphro', author: 'Plato', language: 'en'),
      _info('en-b', 'Euthyphro', author: 'Plato', language: 'en'),
      _info('en-c', 'Euthyphro', author: 'Plato', language: 'en'),
      _info('en-d', 'Euthyphro', author: 'Plato', language: 'en'),
      _info('volume', 'Opera', author: 'Plato', language: 'la'),
    ];
    const names = {'en-b': 'Fowler', 'en-c': 'Jowett', 'en-d': 'Fowler'};
    final work = Corpus.of(
      texts,
      factsOf,
      translatorOf: (t) => names[t.id],
      within: {
        'volume': const [
          WorkWithin(work: 'grc', place: '3', translator: 'Ficinus', language: 'grc'),
          WorkWithin(author: 'Plato', title: 'Sisyphus', place: '7', language: 'grc'),
        ],
      },
    ).authors.single.works;
    final euthyphro = work.singleWhere((w) => w.title == 'Euthyphro');
    expect(
      [
        for (final l in euthyphro.languages)
          (
            l.language,
            l.original,
            [
              for (final t in l.translators)
                '${t.translator}: ${t.variants.map((v) => v.id).join(' ')}',
            ],
          ).toString(),
      ],
      [
        '(grc, true, [null: grc])',
        '(la, false, [Ficinus: volume])',
        '(en, false, [Fowler: en-b en-d, Jowett: en-c, null: en-a])',
      ],
    );
    expect(euthyphro.translators, {'Ficinus', 'Fowler', 'Jowett'});
    expect(euthyphro.placeIn('volume'), '3');
    // There is no Greek text of this one, but its Latin is a translation all the same.
    final sisyphus = work.singleWhere((w) => w.title == 'Sisyphus').languages.single;
    expect((sisyphus.original, sisyphus.translators.single.translator), (false, null));
  });

  test('works in volumes by nobody known are told apart by their titles', () {
    final works = Corpus.of(
      [
        for (final id in ['a', 'b'])
          _info(id, 'Passiones', author: 'Various authors', language: 'la'),
      ],
      factsOf,
      within: {
        'a': const [
          WorkWithin(author: 'Anonymous', title: 'Vita S. Lupi', place: '7', language: 'la'),
          WorkWithin(author: 'Anonymous', title: 'Vita S. Afrae', place: '9', language: 'la'),
        ],
        'b': const [
          WorkWithin(author: 'Anonymous', title: 'Vita S. Lupi', place: '3', language: 'la'),
        ],
      },
    ).authors.singleWhere((a) => a.author == 'Anonymous').works;
    expect(
      {
        for (final w in works) w.title: [for (final t in w.variants) '${t.id} ${w.placeIn(t.id)}'],
      },
      {
        'Vita S. Lupi': ['a 7', 'b 3'],
        'Vita S. Afrae': ['a 9'],
      },
    );
  });

  test('one work has different numbers, spellings and titles in the collections', () {
    final all = corpus([
      _info('tlg0059.tlg001.perseus-grc1', 'Euthyphro', author: 'Plato'),
      _info('glaux.0059-001', 'Euthyphro', author: 'Plato'),
      _info('diorisis.0059-001', 'Euthyphro', author: 'Plato'),
      _info('vetera-novis-sa.plato-euthyphro', 'Euthyphro', author: 'Plato'),
      _info('tlg0062.tlg001.perseus-grc1', 'Phalaris', author: 'Lucian of Samosata'),
      _info('tlg0062.tlg002.1st1k-grc1', 'Hippias', author: 'Lucianus Samosatenus'),
      _info('other.hippias', 'Hippias', author: 'Lucianus Samosatenus', language: 'la'),
      _info('g1', 'al-Munqidh', author: 'Abū Ḥāmid al-Ghazālī', language: 'ar'),
      _info('g2', 'al-Munqidh', author: 'al-Ghazali', language: 'en'),
    ]);
    expect(all.authors.map((a) => a.author), ['Al-Ghazali', 'Lucian of Samosata', 'Plato']);
    expect(all.authors[0].works.single.variants, hasLength(2));
    expect(all.authors[1].works.map((w) => w.variants.length), [2, 1]);
    expect(all.authors[2].works.single.variants, hasLength(4));
    // A text that is not in the corpus itself finds its work, too.
    final made = factsOf(_info('tlg0059.tlg001.plato-grc-de-machine', 'x', language: 'de'));
    expect(all.workOf(made)?.title, 'Euthyphro');
    expect(all.workOf(factsOf(_info('unknown', 'Unknown'))), isNull);
  });

  test('the three dialogues with wrong numbers stand with the right ones', () {
    final works = corpus([
      _info('tlg0059.tlg010.plato-grc', 'Parmenides', author: 'Plato'),
      _info('tlg0059.tlg009.perseus-grc2', 'Parmenides', author: 'Plato'),
      _info('tlg0059.tlg011.plato-eng', 'Philebus', author: 'Plato', language: 'en'),
      _info('tlg0059.tlg010.perseus-grc2', 'Philebus', author: 'Plato'),
      _info('tlg0059.tlg009.schleiermacher-deu', 'Gastmahl', author: 'Plato', language: 'de'),
      _info('tlg0059.tlg011.perseus-grc2', 'Symposium', author: 'Plato'),
    ]).authors.single.works;
    expect(works, hasLength(3));
    for (final w in works) {
      expect(w.variants, hasLength(2), reason: w.title);
    }
  });

  test('books of the Bible are works of their own, in their order, after whole Bibles', () {
    final works = corpus([
      _info('coptic.bohairic-mark', 'Mark, Bohairic', language: 'cop', references: 'bible'),
      _info('tlg0031.tlg001.perseus-grc2', 'Matthew'),
      _info('nt.matthew', 'Matthew (Stephanus)', references: 'bible'),
      _info('vetera-novis.genesis', 'Genesis', language: 'la', references: 'bible'),
      _info('luther', 'Lutherbibel', language: 'de', references: 'bible'),
      _info('quran', 'القرآن', language: 'ar'),
      _info('bubenheim', 'Der edle Qurʾān', language: 'de'),
    ]).authors;
    expect(works.map((a) => a.author), ['Bible', "Qur'an"]);
    expect(works.first.works.map((w) => w.book), [null, 'GEN', 'MAT', 'MRK']);
    expect(works.first.works[2].variants, hasLength(2));
    expect(works.last.works.single.variants, hasLength(2));
  });

  test('a volume stands under the works that it holds, and once in a list of what is here', () {
    final texts = [
      _info('tlg0018.tlg020.1st1k-grc1', 'De Abrahamo', author: 'Philo'),
      _info('tlg0018.tlg021.1st1k-grc1', 'De Josepho', author: 'Philo'),
      _info('ogl.philo-4', 'De Abrahamo; De Iosepho; De Decalogo', author: 'Philo'),
      _info('tlg2034.tlg006.opp-grc1', 'Isagoge', author: 'Porphyrius'),
      _info('ogl.commentaria-04-1', 'Commentaria 04, 1', author: 'Adolfus Busse'),
    ];
    final all = corpus(texts);
    expect(all.authors.map((a) => a.author), hasLength(2));
    final philo = all.authors.singleWhere((a) => a.author.startsWith('Philo'));
    expect(philo.works, hasLength(3));
    expect(philo.variantCount, 3);
    final abraham = philo.works.first;
    expect(abraham.variants.map((t) => t.id), ['tlg0018.tlg020.1st1k-grc1', 'ogl.philo-4']);
    expect(abraham.holdsMore('ogl.philo-4'), isTrue);
    expect(abraham.areApart('tlg0018.tlg020.1st1k-grc1', 'ogl.philo-4'), isTrue);
    // Who opens the volume itself is not led to one of its works.
    expect(all.workOf(factsOf(texts[2]))!.variants, hasLength(1));
    expect(all.workOf(factsOf(texts[4]))!.title, 'Isagoge');

    final once = Corpus.of(texts, factsOf, once: true);
    expect(once.authors, hasLength(3));
    expect(once.authors.expand((a) => a.works), everyElement(hasLengthOne));
    // Without the works that it holds, a volume stays with its editor.
    expect(corpus([texts.last]).authors.single.author, 'Adolfus Busse');
  });

  test('a Latin translation that says so in its title stands beside the original', () {
    final greek = _info('dfhg.abydenus', 'Fragmenta', author: 'Abydenus');
    final latin = _info(
      'dfhg.abydenus.la',
      'Fragmenta in Latin',
      author: 'Abydenus',
      language: 'la',
    );
    final work = corpus([latin, greek]).authors.single.works.single;
    expect(work.title, 'Fragmenta');
    expect({for (final l in work.languages) l.language}, {'grc', 'la'});
    expect(isSameWork(greek, latin), isTrue);
    expect(work.areApart(greek.id, latin.id), isFalse);
  });

  test('a volume opens where the work begins in it, or was left', () {
    const id = 'tlg0358.tlg001.1st1k-grc1';
    final all = corpus([
      _info(id, 'Introductio arithmetica', author: 'Nicomachus'),
      _info('tlg0358.tlg005.1st1k-grc1', 'Problemata', author: 'Nicomachus'),
      _info('ogl.philo-4', 'De Abrahamo; De Iosepho', author: 'Philo'),
      _info('tlg0018.tlg020.1st1k-grc1', 'De Abrahamo', author: 'Philo'),
      _info('tlg0018.tlg021.1st1k-grc1', 'De Josepho', author: 'Philo'),
    ]);
    WorkGroup<PackInfo> work(String title) =>
        all.authors.expand((a) => a.works).singleWhere((w) => w.title == title);
    Pack volume(String id, List<String> refs) {
      final b = PackBuilder(_info(id, 'Volume'));
      for (final ref in refs) {
        b
          ..passage(ref)
          ..token('λόγος');
      }
      return Pack.open(b.build());
    }

    final [abraham, joseph] = [work('De Abrahamo'), work('De Josepho')];
    final philo = volume('ogl.philo-4', [
      'p1',
      'VOL._IV..1.head1',
      'VOL._IV..1.1',
      'VOL._IV..2.head1',
      'VOL._IV..2.1',
      'VOL._IV..3.head1',
    ]);
    expect(joseph.placeIn('ogl.philo-4'), 'VOL._IV..2.head1');
    expect(joseph.placeIn('tlg0018.tlg021.1st1k-grc1'), isNull);
    expect(joseph.readingPlaceIn(philo), 'VOL._IV..2.head1');
    expect(joseph.readingPlaceIn(philo, last: 'VOL._IV..2.1'), 'VOL._IV..2.1');
    for (final elsewhere in ['p1', 'VOL._IV..1.1', 'VOL._IV..3.head1', 'gone']) {
      expect(joseph.readingPlaceIn(philo, last: elsewhere), 'VOL._IV..2.head1');
    }
    expect(abraham.readingPlaceIn(philo, last: 'VOL._IV..1.1'), 'VOL._IV..1.1');
    // Another version of the volume may count otherwise.
    expect(joseph.readingPlaceIn(volume('ogl.philo-4', ['1', '2']), last: '2'), isNull);
    // The work that the volume is called after has no place in the list.
    expect(work('Problemata').placeIn(id), '3.head1');
  });

  test('an author of whom only collections of fragments have something stands under the name', () {
    final texts = [
      _info('ogl.fragmentevorsokratiker-1', 'Vorsokratiker, vol. 1', author: 'Hermann Diels'),
      _info('ogl.fragmentevorsokratiker-2', 'Vorsokratiker, vol. 2', author: 'Hermann Diels'),
      _info('ogl.poetaelyrici-2', 'Poetae Lyrici Graeci, vol. 2', author: 'Theodor Bergk'),
      _info('dfhg.ion-chius', 'Fragmenta', author: 'Ion Chius'),
      _info('tlg0593.1st1k001.1st1k-grc1', 'Encomium of Helen', author: 'Gorgias of Leontini'),
      _info('glaux.0593-001', 'Testimonium', author: 'Gorgias'),
    ];
    final all = Corpus.of(texts, factsOf);
    List<WorkGroup<PackInfo>> of(String author) =>
        all.authors.singleWhere((a) => a.author == author).works;
    final hippon = of('Hippon').single;
    expect(hippon.title, 'Fragmenta');
    expect(hippon.variants.map((t) => t.id), {
      'ogl.fragmentevorsokratiker-1',
      'ogl.poetaelyrici-2',
    });
    expect(hippon.variants.every((t) => hippon.holdsMore(t.id)), isTrue);
    expect(hippon.placeIn('ogl.fragmentevorsokratiker-1'), 'VOL..26.head1');
    // Beside the fragments that others have of him.
    final ion = of('Ion Chius').single;
    expect(ion.variants.first.id, 'dfhg.ion-chius');
    expect(ion.variants, hasLength(3));
    // The volume itself stays where it was, and is not counted among the works of a poet.
    expect(all.workOf(factsOf(texts[2]))!.author, 'Theodor Bergk');
    // A list in which each text stands once does not name them.
    final once = Corpus.of(texts, factsOf, once: true);
    expect(once.authors.map((a) => a.author), isNot(contains('Hippon')));
    // GLAUx has no title for it.
    final helen = of('Gorgias').singleWhere((w) => w.variants.any((t) => t.id == 'glaux.0593-001'));
    expect(helen.title, 'Encomium of Helen');

    // A copy from before the long parts were divided opens at the part.
    Pack volume(List<String> refs) {
      final b = PackBuilder(texts[1]);
      for (final ref in refs) {
        b
          ..passage(ref)
          ..token('λόγος');
      }
      return Pack.open(b.build());
    }

    expect(helen.placeIn('ogl.fragmentevorsokratiker-2'), 'vol..14.p66');
    expect(helen.readingPlaceIn(volume(['vol..14.head1', 'vol..14.p66'])), 'vol..14.p66');
    expect(helen.readingPlaceIn(volume(['vol..13', 'vol..14.head1'])), 'vol..14');
  });
}

final hasLengthOne = predicate<WorkGroup<PackInfo>>((w) => w.variants.length == 1);
