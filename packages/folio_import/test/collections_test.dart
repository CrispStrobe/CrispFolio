import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/works/works.dart' as generated_index;
import 'package:test/test.dart';

/// Gives files by the end of their address, and keeps what was asked for.
class Files {
  Files(this._files);

  final Map<String, Object> _files;
  final asked = <String>[];

  Future<Uint8List> call(Uri address, {(int, int)? range}) async {
    asked.add('$address${range == null ? '' : '#${range.$1}+${range.$2}'}');
    final name = _files.keys.firstWhere('$address'.endsWith, orElse: () => fail('$address'));
    final bytes = switch (_files[name]!) {
      final String s => utf8.encode(s),
      final Object b => b as Uint8List,
    };
    return range == null ? bytes : Uint8List.sublistView(bytes, range.$1, range.$1 + range.$2);
  }
}

Collection named(String id) => collections.firstWhere((c) => c.id == id);

/// A work of the index as it would be with another [place].
Work at(String place, {String language = 'grc'}) =>
    Work('t.1\t$language\t5\tHomer\tIliad\ted. Test\t$place');

List<String> refsOf(Pack p) => [for (var i = 0; i < p.passageCount; i++) p.refs[i]];

void main() {
  test('web dataset tickets are discoverable by stable pack ID', () async {
    const id = 'dataset-etext.test-edition';
    final work = Work('$id\tla\t5\tHomer\tIliad\ted. Test');
    setReaderIndexLoader((source) async => source == 'dataset-etext' ? [work] : null);
    try {
      expect((await worksOf(datasetEtextCollection)).single.id, id);
      expect((await findEntry(id))?.info().id, id);
    } finally {
      setReaderIndexLoader(null);
    }
  });

  test('Van Dyck dataset slices preserve pointing and resolve USFM Bible references', () async {
    Future<Pack> read(String code, String text) async {
      final path = 'authors/bible/works/van-dyck-${code.toLowerCase()}/ebible-van-dyck/ar-vpl.txt';
      final bytes = utf8.encode(text);
      final cells = [
        'dataset-etext.test-vpl',
        'ar',
        '1',
        'Bible',
        'Test',
        'Van Dyck',
        '$path|${'a' * 40}|${sha256.convert(bytes)}',
        'LicenseRef-Public-Domain',
        'eBible',
        'bible',
        '',
        'eng',
        'ebible-van-dyck',
        '',
        '',
        'vpl',
      ];
      final entry = entryOf('dataset-etext\t${cells.join('\t')}');
      return Pack.open((await entry.build(Files({path: bytes}).call)).pack.build());
    }

    for (final (source, usfm) in [
      ('GEN', 'GEN'),
      ('SOL', 'SNG'),
      ('EZE', 'EZK'),
      ('JOE', 'JOL'),
      ('NAH', 'NAM'),
      ('MAR', 'MRK'),
      ('JOH', 'JHN'),
      ('PHI', 'PHP'),
      ('JAM', 'JAS'),
      ('1JO', '1JN'),
      ('2JO', '2JN'),
      ('3JO', '3JN'),
    ]) {
      final pack = await read(source, '$source 1:1 فِي ٱلْبَدْءِ\r\n$source 1:3 كَلِمَة\r\n');
      expect(pack.info.references, 'bible');
      expect(pack.info.numbering, 'eng');
      expect(refsOf(pack), ['$usfm.1.1', '$usfm.1.3']);
      expect(pack.passageText(0), 'فِي ٱلْبَدْءِ');
    }
    for (final text in ['EXO 1:1 أ', 'GEN 1:1 أ\nGEN 1:1 ب', 'GEN 1:0 أ', '1:1 أ']) {
      await expectLater(read('GEN', text), throwsFormatException);
    }
  });

  test('web dataset tickets verify bytes and open both text and TEI', () async {
    const revision = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    for (final (name, text) in [
      ('reading.txt', 'A historical reading.'),
      ('reading-tei.xml', '<TEI><text><body><p>Verbum bonum.</p></body></text></TEI>'),
      ('reading-tei.xml.gz', '<TEI><text><body><p>Verbum bonum.</p></body></text></TEI>'),
    ]) {
      final path = 'authors/sample/works/book/edition/$name';
      final bytes = name.endsWith('.gz')
          ? Uint8List.fromList(gzip.encode(utf8.encode(text)))
          : utf8.encode(text);
      final digest = sha256.convert(bytes);
      final work = at('$path|$revision|$digest', language: 'la');
      final entry = entryOf('dataset-etext\t${work.row}');
      final files = Files({path: bytes});
      final imported = await entry.build(files.call);
      expect(imported.pack.tokenCount, greaterThan(0));
      expect(files.asked.single, endsWith('/resolve/$revision/$path'));
      await expectLater(entry.build(Files({path: 'corrupt'}).call), throwsFormatException);
    }
  });

  test('dataset tickets reuse source-specific historical text importers', () async {
    const revision = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    for (final (parser, name, text) in [
      ('bkv', 'de-txt.txt', 'Source: Bibliothek der Kirchenväter\nI. Kapitel\nEin Text.'),
      (
        'tei-cited',
        'en-a12345.xml',
        '<TEI><text><body><p>A printed passage.</p></body></text></TEI>',
      ),
      (
        'alto',
        'la-alto.xml',
        '<alto><Layout><Page PHYSICAL_IMG_NR="1"><PrintSpace>'
            '<TextBlock ID="b1"><TextLine ID="l1"><String CONTENT="Verbum" WC="0.9"/>'
            '<SP/><String CONTENT="bonum" WC="0.9"/></TextLine></TextBlock>'
            '</PrintSpace></Page></Layout></alto>',
      ),
      ('sefaria', 'he-json.json', '{"text":[["שלום עולם"]],"sectionNames":["Chapter","Verse"]}'),
      (
        'openiti',
        'ar-openiti-markdown.txt',
        '######OpenITI#\n#META# 020.BookTITLE :: Test\n#META#Header#End#\n'
            '### | مقدمة\n# هذا نص عربي.\n~~ من كتاب الحكمة. PageV01P003',
      ),
      (
        'gutenberg',
        'en-pg123.txt',
        '*** START OF THE PROJECT GUTENBERG EBOOK TEST ***\n\n'
            'A historical reading.\n\n*** END OF THE PROJECT GUTENBERG EBOOK TEST ***',
      ),
    ]) {
      final path = 'authors/sample/works/book/edition/$name';
      final bytes = utf8.encode(text);
      final digest = sha256.convert(bytes);
      final cells = at(
        '$path|$revision|$digest',
        language: parser == 'openiti' ? 'ar' : 'la',
      ).row.split('\t');
      while (cells.length < 15) {
        cells.add('');
      }
      cells.add(parser);
      if (parser == 'openiti') cells[7] = 'CC-BY-NC-SA-4.0';
      final entry = entryOf('dataset-etext\t${cells.join('\t')}');
      final imported = await entry.build(Files({path: bytes}).call);
      expect(imported.pack.tokenCount, greaterThan(0), reason: parser);
      if (parser == 'bkv') {
        expect(Pack.open(imported.pack.build()).passageText(0), 'I. Kapitel');
      }
      if (parser == 'openiti') {
        expect(entry.info().licence.availableInCorpus(forStore: true), isFalse);
        expect(entry.info().licence.availableInCorpus(forStore: false), isTrue);
      }
      await expectLater(entry.build(Files({path: 'corrupt'}).call), throwsFormatException);
    }
  });

  test('scholarly e-text shelf is activated only by verified pins', () async {
    if (!generated_index.hasScholarlyEtexts) {
      expect(collections.where((c) => c.id == 'scholarly-etexts'), isEmpty);
      return;
    }
    final collection = named('scholarly-etexts');
    expect(collection.title, 'Scholarly historical e-texts');
    expect(collection.about, contains('labelled historical translations'));
    final works = await worksOf(collection);
    expect(works, hasLength(677));
    expect(works.map((w) => w.id).toSet(), hasLength(works.length));
    final ilias = works.singleWhere((w) => w.id == 'scholarly-etexts.croala-kunic-r-ilias-libri');
    expect(ilias.language, 'la');
    expect(ilias.edition, contains('Cunichius'));
    expect(works.map((w) => w.language).toSet(), {'la', 'dum', 'enm', 'gml', 'nld'});
    expect(works.where((w) => w.language == 'la'), hasLength(146));
    expect(works.where((w) => w.language == 'dum'), hasLength(58));
    expect(works.where((w) => w.language == 'enm'), hasLength(391));
    expect(works.where((w) => w.language == 'gml'), hasLength(81));
    expect(works.where((w) => w.language == 'nld'), hasLength(1));
    for (final work in works) {
      final [path, revision, digest] = work.place.split('|');
      final entry = collection.entry(work);
      expect(entry.info().licence.availableInCorpus(forStore: true), isTrue);
      expect(entry.info().notes, contains(work.description));
      expect(path, endsWith('/${work.language}-tei.xml.gz'));
      expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
      expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
      final files = Files({path: 'corrupt'});
      await expectLater(entry.build(files.call), throwsFormatException);
      expect(files.asked.single, endsWith('/resolve/$revision/$path'));
    }
    final w = works.first;
    final [path, revision, _] = w.place.split('|');
    final sample = Uint8List.fromList(
      gzip.encode(utf8.encode('<TEI><text><body><p>Verbum bonum.</p></body></text></TEI>')),
    );
    final cells = w.row.split('\t');
    cells[6] = '$path|$revision|${sha256.convert(sample)}';
    final files = Files({path: sample});
    final imported = await collection.entry(Work(cells.join('\t'))).build(files.call);
    expect(imported.pack.tokenCount, greaterThan(0));
    expect(files.asked.single, endsWith('/resolve/$revision/$path'));
  });

  test('Gutenberg sermons and commentaries open the pinned text and retain its source', () async {
    for (final (id, count) in const [('christian-commentaries', 116), ('christian-sermons', 150)]) {
      final collection = named(id);
      final works = await worksOf(collection);
      expect(works, hasLength(count));
      expect(works.map((work) => work.id).toSet(), hasLength(count));
      for (final work in works) {
        final [path, revision, digest] = work.place.split('|');
        final entry = collection.entry(work);
        expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
        expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        expect(
          entry.info().source,
          'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
        );
        expect(
          entry.info().notes.any((note) => note.contains('Project Gutenberg License')),
          isTrue,
        );
        final files = Files({path: 'corrupted'});
        await expectLater(entry.build(files.call), throwsFormatException);
        expect(files.asked.single, entry.info().source);
      }

      final work = works.first;
      final fields = work.row.split('\t');
      final [path, revision, _] = work.place.split('|');
      const sample =
          '*** START OF THE PROJECT GUTENBERG EBOOK FIXTURE ***\n\n'
          'CHAPTER I\n\nThis paragraph belongs to the edition.\n\n'
          '*** END OF THE PROJECT GUTENBERG EBOOK FIXTURE ***';
      fields[6] = '$path|$revision|${sha256.convert(utf8.encode(sample))}';
      final result = await collection
          .entry(Work(fields.join('\t')))
          .build(Files({path: sample}).call);
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, greaterThan(0));
      expect(pack.info.revision, revision);
      expect(pack.info.source, work.sourceUrl);
    }
  });

  test('a Greek commentary cannot be relabelled as a human translation', () async {
    final collection = named('vetera-commentaries-b');
    final fields = (await worksOf(collection)).first.row.split('\t');
    fields[5] = 'Historical human translation';
    final files = Files({});
    await expectLater(
      collection.entry(Work(fields.join('\t'))).build(files.call),
      throwsFormatException,
    );
    expect(files.asked, isEmpty);
  });

  test('commentaries preserve both edition pins, translator status and store limits', () async {
    final pairs = <String, Map<String, PackInfo>>{};
    final kinds = <String>[];
    for (final tier in ['a', 'b']) {
      final collection = named('vetera-commentaries-$tier');
      final works = await worksOf(collection);
      expect(works, hasLength(tier == 'a' ? 20 : 19));
      for (final work in works) {
        final entry = collection.entry(work);
        final info = entry.info();
        final [path, revision, digest] = work.place.split('|');
        expect(info.licence.availableInCorpus(forStore: true), tier == 'a');
        expect(info.notes, contains(work.description));
        expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
        expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        final slug = path.split('/')[3];
        (pairs[slug] ??= {})[info.language] = info;
        if (info.language == 'en') kinds.add(info.edition!);
        final files = Files({path: 'corrupt'});
        await expectLater(entry.build(files.call), throwsFormatException);
        expect(files.asked.single, endsWith('/resolve/$revision/$path'));
      }
    }
    expect(pairs, hasLength(20));
    expect(pairs['proclus-in-platonis-cratylum']!.keys, ['grc']);
    for (final pair in pairs.values.where((p) => p.containsKey('en'))) {
      expect(isSameWork(pair['grc']!, pair['en']!), isTrue, reason: pair['en']!.title);
    }
    expect(kinds.where((s) => s.startsWith('Historical human')), hasLength(1));
    expect(kinds.where((s) => s.startsWith('Provisional AI')), hasLength(18));
  });

  test(
    'Reformed library enforces Tier A/B separation, witness pins and fail-closed digests',
    () async {
      for (final (tier, expectedCount) in [('a', 350), ('b', 7)]) {
        final collection = named('reformed-library-$tier');
        final works = await worksOf(collection);
        expect(works, hasLength(expectedCount), reason: collection.id);
        for (final work in works) {
          final entry = collection.entry(work);
          final info = entry.info();
          final [path, revision, digest] = work.place.split('|');
          expect(info.licence.availableInCorpus(forStore: true), tier == 'a', reason: work.id);
          expect(info.licence.availableInCorpus(forStore: false), isTrue, reason: work.id);
          if (tier == 'b') {
            expect(info.licence.id, 'CC-BY-SA-4.0');
          }
          expect(info.notes, contains(work.description));
          expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
          expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
          final files = Files({path: 'corrupt'});
          await expectLater(entry.build(files.call), throwsFormatException);
          expect(files.asked.single, endsWith('/resolve/$revision/$path'));
        }
      }
    },
  );

  test(
    'Early Modern Philosophy TCP and Creeds & Conciliar Sources enforce Tier A pins and Wikisource expansions are indexed',
    () async {
      final collection = named('early-modern-tcp');
      final works = await worksOf(collection);
      expect(works, hasLength(271));
      expect(works.where((w) => w.language == 'la'), hasLength(10));
      for (final work in works) {
        final entry = collection.entry(work);
        final info = entry.info();
        final [path, revision, digest] = work.place.split('|');
        expect(info.licence.id, 'CC0-1.0', reason: work.id);
        expect(info.licence.availableInCorpus(forStore: true), isTrue, reason: work.id);
        expect(info.notes, contains(work.description));
        expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
        expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        final files = Files({path: 'corrupt'});
        await expectLater(entry.build(files.call), throwsFormatException);
        expect(files.asked.single, endsWith('/resolve/$revision/$path'));
      }
      final creeds = named('creeds-and-councils');
      final creedWorks = await worksOf(creeds);
      expect(creedWorks, hasLength(12));
      expect(creedWorks.where((w) => w.language == 'la'), hasLength(1));
      for (final work in creedWorks) {
        final entry = creeds.entry(work);
        final info = entry.info();
        final [path, revision, digest] = work.place.split('|');
        expect(info.licence.id, anyOf('CC0-1.0', 'LicenseRef-Public-Domain'), reason: work.id);
        expect(info.licence.availableInCorpus(forStore: true), isTrue, reason: work.id);
        expect(info.notes, contains(work.description));
        expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
        expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        final files = Files({path: 'corrupt'});
        await expectLater(entry.build(files.call), throwsFormatException);
        expect(files.asked.single, endsWith('/resolve/$revision/$path'));
      }
      expect(await worksOf(named('persian-wikisource')), hasLength(13));
      expect(await worksOf(named('latin-wikisource')), hasLength(115));
      expect(await worksOf(named('hebrew-wikisource')), hasLength(59));
      final greekWorks = await worksOf(named('greek-wikisource'));
      expect(greekWorks, hasLength(62));
      expect(greekWorks.where((w) => w.language == 'grc'), hasLength(7));
      expect(await worksOf(named('arabic-wikisource')), hasLength(259));
    },
  );

  test('Persian translation provenance and Hafis tiers follow the edition', () async {
    final collection = named('persian-translations');
    final works = await worksOf(collection);
    expect(collection.licenceSummary, contains('CC BY-SA 3.0 US'));
    for (final (id, suffix) in [
      ('persian-en.hafez-divan-clarke', 'hafez.divan.perseus-eng1.xml'),
      ('persian-de.hafez-divan-hammer', 'hafez.divan.perseus-ger1.xml'),
    ]) {
      final info = collection.entry(works.singleWhere((w) => w.id == id)).info();
      expect(info.licence.id, 'CC-BY-SA-3.0-US');
      expect(info.licence.availableInCorpus(forStore: true), isFalse);
      expect(info.licence.availableInCorpus(forStore: false), isTrue);
      expect(info.attribution, contains('Maryam Foradi and Saeed Majidi'));
      expect(info.source, endsWith(suffix));
    }
    final bell = collection
        .entry(works.singleWhere((w) => w.id == 'persian-en.hafez-poems-bell'))
        .info();
    expect(bell.licence.storeSafe, isTrue);
    expect(bell.source, 'https://www.gutenberg.org/ebooks/74883');
    expect(bell.attribution, contains('https://www.gutenberg.org/license'));
  });

  test('independent Hafis print OCR verifies bytes and never borrows aligned references', () async {
    final collection = named('persian-translations');
    const path = 'authors/hafez/works/divan/test/en-ocr.txt';
    const revision = '0123456789012345678901234567890123456789';
    final raw = Uint8List.fromList(utf8.encode('First paragraph.\n\nSecond paragraph.'));
    final fields = [
      'persian-en.hafez-divan-clarke-ocr-test',
      'en',
      '1',
      'Hafez',
      'The Dīvān (Clarke, raw OCR)',
      'Clarke 1891',
      '$path|$revision|${sha256.convert(raw)}',
      'LicenseRef-Public-Domain',
      'Toronto',
    ];
    final entry = collection.entry(Work(fields.join('\t')));
    expect(entry.info().licence.storeSafe, isTrue);
    final files = Files({path: raw});
    final result = await entry.build(files.call);
    expect(files.asked.single, contains('/resolve/$revision/$path'));
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(refsOf(pack).every((ref) => ref.startsWith('ocr.${entry.info().id}.')), isTrue);
    final corrupt = Files({path: 'corrupted'});
    await expectLater(entry.build(corrupt.call), throwsFormatException);
  });

  test('provider gap labels stay visible but have no lexical tokens', () {
    final info = quranEditions.singleWhere((e) => e.info().id == 'quran-en-palmer').info();
    final imported = importQuran(
      '[{"id":1,"verses":[{"id":1,"text":"missing"},{"id":2,"text":"Not identifiable"},{"id":3,"text":"Mercy"}]}]',
      info,
    );
    final pack = Pack.open(imported.pack.build());
    expect(pack.passageText(1), '[Not identifiable]');
    expect(pack.start(0), pack.start(2));
    expect(pack.tokenCount, 1);
    expect(imported.warnings['Missing ayah text'], 2);
    expect(info.notes, isNotEmpty);
  });

  test('collated QuranEnc editions retain the publisher notice and private import route', () {
    const sources = {
      'bs-rwwad': 'bosnian_rwwad',
      'hr-rwwad': 'croatian_rwwad',
      'ja-saeedsato': 'japanese_saeedsato',
      'nl-center': 'dutch_center',
      'sq-rwwad': 'albanian_rwwad',
      'sr-rwwad': 'serbian_rwwad',
      'sv-rwwad': 'swedish_rwwad',
      'tl-rwwad': 'tagalog_rwwad',
    };
    for (final MapEntry(key: file, value: key) in sources.entries) {
      final id = 'quran-$file';
      final info = quranEditions.singleWhere((entry) => entry.info().id == id).info();
      expect(info.licence.corpusTier, CorpusTier.excluded);
      expect(info.language, file.split('-').first);
      expect(info.source, 'https://quranenc.com/en/browse/$key/');
      expect(localQuranSource(id)?.path, '/translations/$file/quran.json');
      final version = info.attribution.split('version ').last;
      final notice = info.notes.first;
      expect(notice, contains('# Translation ID: $key\r\n'));
      expect(notice, contains('https://quranenc.com/check/$key/v$version-csv.1\r\n'));
      expect(notice, contains("PLEASE DON'T REMOVE THIS IMPORTANT INFORMATION!"));
    }
  });

  test('private Quran files are checked and stay outside corpus downloads', () async {
    final private = quranEditions.where((e) => !e.info().licence.openCorpus);
    expect(private, hasLength(30));
    expect(
      private.map((e) => e.info().language),
      containsAll(['de', 'fr', 'es', 'fa', 'tr', 'zh', 'pt', 'ur', 'hi', 'id']),
    );
    for (final entry in private) {
      final info = entry.info(), id = info.id;
      if (info.licence.id == 'LicenseRef-QuranEnc') {
        expect(info.attribution, contains('version'));
        expect(info.translator, isNotEmpty);
      }
      expect(localQuranSource(id)?.path, endsWith('/quran.json'));
      expect(catalogue.singleWhere((e) => e.info().id == id).info().licence.openCorpus, isFalse);
      expect(() => importLocalQuran(id, utf8.encode('[]')), throwsFormatException);
      final corrupt = Files({localQuranSource(id)!.path: 'corrupted'});
      await expectLater(entry.build(corrupt.call), throwsFormatException);
    }
    expect(localQuranSource('pickthall'), isNull);
  });

  test('Hadith offers retain their edition tickets and exclude sermons and prose', () {
    final ids = hadithEditions.map((e) => e.info().id).toSet();
    expect(ids, hasLength(39));
    expect(ids.where(isVocalizedHadith), hasLength(30));
    expect(hadithEditions.where((e) => !e.info().licence.storeSafe), hasLength(9));
    expect(ids.where((id) => id.contains('.hadith-api.')), hasLength(7));
    expect(ids.where((id) => id.contains('.al-tusi.')), hasLength(5));
    expect(ids.where((id) => id.contains('.al-kulayni.')), hasLength(14));
    expect(ids.where((id) => id.contains('.uyun-akhbar-al-rida-')), hasLength(2));
    expect(ids.any((id) => id.contains('.nahj-al-balagha.')), isFalse);
    expect(isVocalizedHadith('other.al-tusi.tahdhib-al-ahkam.thaqalayn.ar'), isFalse);
    for (final e in hadithEditions) {
      expect(entryOf(e.ticket).info().id, e.info().id);
    }
  });

  test('tafsīr and studies preserve references and restrict every OpenITI download', () async {
    for (final (id, safe) in [('tafsir', 14), ('quran-studies', 2)]) {
      final c = named(id);
      final works = await worksOf(c);
      expect(works.where((w) => c.entry(w).info().licence.storeSafe), hasLength(safe));
      for (final w in works) {
        expect(w.place.split('|').last, matches(RegExp(r'^[a-f0-9]{40}$')));
        expect(c.entry(w).info().licence.storeSafe, w.group == 'tafsir-center');
      }
    }
    final data = utf8.encode('"2.1-3","قَالَ, نَعَمْ"\n"2.5","تفسير"\n');
    final work = Work(
      'tafsir.test\tar\t1\tA\tB\tC\tauthors/a/works/b/c/ar.csv|${sha256.convert(data)}',
    );
    final result = await named('tafsir').entry(work).build((uri, {range}) async => data);
    final pack = Pack.open(result.pack.build());
    expect(pack.resolve('2:2'), [0]);
    expect(pack.resolve('2:4'), isEmpty);
    expect(pack.passageText(0), 'قَالَ, نَعَمْ');
  });

  test('edited and vocalized collections pin every file and reject corrupt downloads', () async {
    for (final (name, count) in [
      ('hq-arabic', 140 + 1449 + 4),
      ('dcgas', 330),
      ('hq-hebrew', 13),
      ('arabic-vocalized', 52),
      ('tafsir', 70),
      ('quran-studies', 50),
    ]) {
      final collection = named(name);
      final works = await worksOf(collection);
      expect(works, hasLength(count), reason: name);
      if (name == 'dcgas') {
        expect(works.map((w) => w.id).toSet(), hasLength(330));
        expect(works.where((w) => w.language == 'grc'), hasLength(220));
        expect(works.where((w) => w.language == 'ar'), hasLength(110));
        expect(works.where((w) => w.licence == 'CC-BY-4.0'), hasLength(1));
        expect(
          works.where((w) => w.place.endsWith('|7780b56659e0eac7a17d02d2bcab84089e188b96')),
          hasLength(15),
        );
        expect(
          works.where((w) => w.place.endsWith('|c6459f543b665bd194b032e5097f57e5444a57a6')),
          hasLength(308),
        );
        expect(
          works.where((w) => w.place.endsWith('|28097b188caa1bbda270974d8320280b7fda93f0')),
          hasLength(7),
        );
      }
      for (final work in works) {
        final fields = work.place.split('|');
        final path = fields[0], digest = fields[1];
        final revision = fields.length == 3
            ? fields[2]
            : '76acb123673ed714576ae4ca84b9eb70591af9f9';
        expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        final entry = collection.entry(work);
        expect(entry.info().attribution, isNotEmpty);
        expect(entry.info().licence.id, work.licence);
        if (name == 'dcgas') {
          expect(fields, hasLength(3));
          const additions = {
            'dcgas.dcgas-2025-arist-deinterpret-transl-ar1',
            'dcgas.dcgas-2025-arist-poetica-transl-ar1',
            'dcgas.dcgas-2025-gal-decris-orig-gr1',
            'dcgas.dcgas-2025-gal-deelem-orig-gr1',
            'dcgas.dcgas-2025-gal-deelem-transl-ar1',
            'dcgas.dcgas-2025-gal-desimplmedtempetfac-orig-gr1',
            'dcgas.dcgas-2025-gal-detemp-orig-gr1',
          };
          expect(
            revision,
            additions.contains(work.id)
                ? '28097b188caa1bbda270974d8320280b7fda93f0'
                : revision == '7780b56659e0eac7a17d02d2bcab84089e188b96'
                ? revision
                : 'c6459f543b665bd194b032e5097f57e5444a57a6',
            reason: work.id,
          );
          expect(work.language, anyOf('grc', 'ar'));
          expect(path, endsWith('/${work.language}-tei.xml'));
          final isTierA = work.id == 'dcgas.dcgas-2025-gal-inhippaphor-transl-ar1';
          expect(entry.info().licence.corpusTier, isTierA ? CorpusTier.a : CorpusTier.b);
          expect(entry.info().licence.storeSafe, isTierA);
        }
        if (name == 'arabic-vocalized' &&
            (path.startsWith('authors/al-tusi/works/') ||
                path.startsWith('authors/al-kulayni/works/al-kafi-vol-1-book-') ||
                path.startsWith('authors/al-kulayni/works/al-kafi-vol-2-book-') ||
                path.startsWith('authors/al-kulayni/works/al-kafi-vol-5-book-') ||
                path.startsWith('authors/al-kulayni/works/al-kafi-vol-7-book-') ||
                path.startsWith('authors/ibn-qulawayh/works/kamil-al-ziyarat/thaqalayn/') ||
                path.startsWith('authors/al-saduq/works/uyun-akhbar-al-rida-vol-'))) {
          expect(fields, hasLength(3));
          expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
          expect(entry.info().licence.corpusTier, CorpusTier.a);
        }
        if (work.group == 'openiti-tafsir' ||
            work.group == 'tashkeela' ||
            work.group == 'arabic-wikisource') {
          expect(fields, hasLength(3));
          expect(entry.info().licence.corpusTier, CorpusTier.b);
          expect(entry.info().licence.storeSafe, isFalse);
        }
        var requested = false;
        await expectLater(
          entry.build((uri, {range}) async {
            requested = true;
            expect(
              uri.toString(),
              'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
              '$revision/$path',
            );
            return utf8.encode('different bytes');
          }),
          throwsFormatException,
        );
        expect(requested, isTrue, reason: work.id);
      }
    }
  });

  test('vocalized CSV keeps segment references, marks and quoted commas', () async {
    final collection = named('arabic-vocalized');
    final bytes = utf8.encode(
      '"42","قَالَ, نَعَمْ"\n"https://thaqalayn.com/hadith/32/1/1/1","الْعِلْمُ"\n',
    );
    final work = at(
      'authors/a/works/w/clartts/ar-test.csv|${sha256.convert(bytes)}',
      language: 'ar',
    );
    final result = await collection.entry(work).build((uri, {range}) async => bytes);
    final pack = Pack.open(result.pack.build());
    expect(refsOf(pack), ['42', 'https://thaqalayn.com/hadith/32/1/1/1']);
    expect(pack.passageText(0), 'قَالَ, نَعَمْ');
    expect(pack.passageText(1), 'الْعِلْمُ');
  });

  test('published Wroot collection has 57 bilingual TEI pairs outside store builds', () async {
    final collection = named('wroot-bonaventure');
    final works = await worksOf(collection);
    expect(works, hasLength(114));
    expect(works.where((work) => work.language == 'la'), hasLength(57));
    expect(works.where((work) => work.language == 'en'), hasLength(57));
    expect(
      works.map((work) => work.id.replaceFirst(RegExp(r'-(en|la)$'), '')).toSet(),
      hasLength(57),
    );
    for (final work in works) {
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('/${work.language}-tei.xml'));
      expect(revision, 'dc2ae49383a88bda77b5db70f6cead340bc9e7cd');
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      final licence = collection.entry(work).info().licence;
      expect(licence.id, 'CC-BY-NC-4.0');
      expect(licence.availableInCorpus(forStore: false), isTrue);
      expect(licence.availableInCorpus(forStore: true), isFalse);
    }
  });

  test('Wroot reader holds matching chunk addresses and respects Tier B', () async {
    final c = named('wroot-bonaventure');
    final xml = utf8.encode(
      '<TEI><text><body><ab n="bon-test-1"><pb n="12"/>A word '
      '<note n="1" type="apparatus">A variant</note> here.</ab></body></text></TEI>',
    );
    final path = 'authors/bonaventure/works/wroot-test/wroot-test/en-tei.xml';
    final revision = '1234567890' * 4;
    final digest = sha256.convert(xml);
    final work = Work(
      'wroot-bonaventure.test-en\ten\t1\tBonaventure\tTest\tWorking draft\t$path|$revision|$digest\tCC-BY-NC-4.0',
    );
    final entry = c.entry(work);
    expect(entry.info().licence.openCorpus, isTrue);
    expect(entry.info().licence.storeSafe, isFalse);
    expect(entry.info().translator, 'Wilson Pruitt');
    final result = await entry.build((uri, {range}) async {
      expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
      return xml;
    });
    final pack = Pack.open(result.pack.build());
    expect(refsOf(pack), ['bon-test-1']);
    expect(pack.passageText(0), 'A word here.');
    expect(pack.annotationsOf(0).any((a) => a.type == 'note'), isTrue);
  });

  test('historical OCR keeps each edition and resolves its own Archive record', () async {
    final collection = named('medieval-ocr');
    final works = await worksOf(collection);
    expect(works, hasLength(299));
    expect(works.map((w) => w.place).toSet(), hasLength(297));
    final prints = works.where((w) => w.id.startsWith('medieval-ocr.blb-'));
    expect(prints, hasLength(237));
    for (final work in prints) {
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('-ocr.txt'));
      expect(digest, hasLength(64));
      if (work.id == 'medieval-ocr.blb-7621173') {
        expect(revision, '82fa6be7c03ec5cadd94d5034b4cdb7829e852d1');
        expect(path, endsWith('/sentences-commentary-book-1/blb-7621173/la-ocr.txt'));
      }
      if (work.id == 'medieval-ocr.blb-7694151') {
        expect(revision, '2b3bd0b3bd6cbb8c57bfe3ec7ba4685383a8e353');
        expect(path, endsWith('/blb-7694151/und-ocr.txt'));
      }
      final entry = collection.entry(work);
      expect(entry.info().source, startsWith('https://digital.blb-karlsruhe.de/'));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.host, 'huggingface.co');
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('Different scan');
        }),
        throwsFormatException,
      );
    }
    for (final witness in ['cgsyeo2ovmac', 'r8njpc49ky8c']) {
      final albert = works.where((w) => w.id.startsWith('medieval-ocr.ia-bub-gb-$witness'));
      final volume = corpusOf([
        for (final w in albert) CorpusText.of(collection, w),
      ]).authors.single.works.single;
      expect(volume.languages.single.variants, hasLength(2));
      final revised = collection.entry(albert.singleWhere((w) => w.id.endsWith('-headings')));
      await expectLater(
        revised.build((uri, {range}) async => utf8.encode('Different scan')),
        throwsFormatException,
      );
    }
    final durand = works.where((w) => w.author == 'Durand of Saint-Pourçain');
    final group = corpusOf([
      for (final w in durand) CorpusText.of(collection, w),
    ]).authors.single.works.single;
    expect({for (final t in group.variants) t.info.source}, hasLength(3));
    final entry = collection.entry(durand.first);
    expect(entryOf(entry.ticket).info().source, startsWith('https://archive.org/details/'));
    expect(entry.info().licence.id, 'LicenseRef-Public-Domain');
    final built = await entry.build((uri, {range}) async {
      expect(uri.host, 'huggingface.co');
      expect(
        uri.path,
        '/datasets/cstr/crispfolio-sources/resolve/66d7ade7dfa9a2a1c9a4dc119eae75a3b9d42579/${durand.first.place}',
      );
      return utf8.encode('Quaestio prima. Utrum sit.\n\nRespondeo dicendum.');
    });
    expect(Pack.open(built.pack.build()).passageCount, greaterThan(0));
  });

  test('web pages offer closed collections that have packs', () {
    for (final id in [
      'migne-latin',
      'migne-fathers',
      'migne-carolingian',
      'migne-popes',
      'migne-councils',
    ]) {
      expect(named(id).closedToBrowsers, isTrue);
      expect(named(id).inBrowsers, isTrue);
    }
    expect(collections.where((c) => !c.inBrowsers), isNotEmpty);
  });

  test('every work of the index can be described, and no two have the same id', () async {
    final ids = {for (final e in catalogue) e.info().id};
    expect(ids, hasLength(catalogue.length));
    var count = 0;
    for (final c in collections) {
      final works = await worksOf(c);
      expect(works, isNotEmpty, reason: c.id);
      for (final w in works) {
        final info = c.entry(w).info();
        expect(ids.add(info.id), isTrue, reason: '${info.id} is there twice');
        expect(info.title.trim(), isNotEmpty, reason: info.id);
        expect(info.id, matches(RegExp(r'^[a-z0-9][a-z0-9._-]*$')));
        expect(info.licence.id, isNot('LicenseRef-Unknown'), reason: info.id);
        expect(w.kilobytes, isPositive);
        count++;
      }
    }
    expect(count, greaterThan(11000));
  });

  test('a ticket gives the same entry elsewhere, without the index', () async {
    final work = (await worksOf(named('perseus-greek'))).first;
    final entry = named('perseus-greek').entry(work), again = entryOf(entry.ticket);
    expect(again.info().toJson(), entry.info().toJson());
    expect(entryOf(catalogue.first.ticket), same(catalogue.first));
    expect((await findEntry(work.id))!.info().title, work.title);
    expect(await findEntry('no-such-text'), isNull);
  });

  test('works are found by author, title and edition, without accents', () {
    final works = [
      Work('a.1\tgrc\t5\tGalen\tDe usu partium\ted. Kühn'),
      Work('a.2\tla\t5\t\tCarmina\tLeipzig'),
    ];
    List<String> ids(String query) => [for (final w in worksWith(works, query)) w.id];
    expect(ids('GALEN kuhn'), ['a.1']);
    expect(ids('carm'), ['a.2']);
    expect(ids(''), ['a.1', 'a.2']);
    expect(ids('galen carmina'), isEmpty);
    expect(ids('mina'), isEmpty, reason: 'words count from their beginning');
  });

  test('editions with CTS addresses are cited by chapter', () async {
    final files = Files({
      'data/tlg0012/tlg001/tlg0012.tlg001.1st1K-grc1.xml':
          '<TEI><text><body><div type="edition" n="urn:cts:greekLit:x">'
          '<div type="textpart" n="1"><div><l n="1">μῆνιν ἄειδε</l><l n="tr">θεά</l></div></div>'
          '<sp><speaker n="#x">Χορός</speaker><p>λόγος</p></sp>'
          '</div></body></text></TEI>',
    });
    final work = Work('tlg0012.tlg001.1st1k-grc1\tgrc\t5\tHomer\tIliad');
    final r = await named('first1k').entry(work).build(files.call);
    expect(refsOf(Pack.open(r.pack.build())), ['1.1', '1.l1', 'speaker1', 'p1']);
    expect(files.asked.single, startsWith('https://raw.githubusercontent.com/OpenGreekAndLatin/'));
  });

  test('speakers in prose begin a line, and marks stay where they are', () async {
    final files = Files({
      'data/tlg0059/tlg001/tlg0059.tlg001.perseus-grc1.xml':
          '<TEI><text><body><div type="edition" n="urn:cts:greekLit:x"><div type="textpart" n="2">'
          '<p><said who="#a"><milestone n="2a" unit="section"/><label>ΕΥΘ.</label> τί νεώτερον;</said></p>'
          '<p><said who="#b"><label>ΣΩ.</label> οὔτοι <note>δή</note>γε.</said></p>'
          '<sp><speaker>ΕΥΘ.</speaker><p>τί <milestone n="2b" unit="section"/>φῄς;</p></sp>'
          '</div></div></body></text></TEI>',
    });
    final work = Work('tlg0059.tlg001.perseus-grc1\tgrc\t5\tPlato\tEuthyphro');
    final r = await named('perseus-greek').entry(work).build(files.call);
    final pack = Pack.open(r.pack.build());
    expect(pack.passageText(0), 'ΕΥΘ. τί νεώτερον;\nΣΩ. οὔτοι γε.\nΕΥΘ. τί φῄς;');
    expect(
      {
        for (final a in pack.annotations)
          if (a.type != teiStructureType) a.data['n'] ?? a.type: pack.token(a.start)['text'],
      },
      {'2a': 'ΕΥΘ', 'note': 'γε', '2b': 'φῄς'},
    );
    expect(StructureIndex.of(pack).byTag('said').map((s) => s.attributes['who']), ['#a', '#b']);
  });

  test('a table of contents does not take the numbers of the text', () {
    final r = importTei(
      '<TEI><text><body><div type="edition"><div type="textpart" n="1">'
      '<div type="textpart" subtype="toc"><div type="textpart" n="1"><p>De monacho</p></div></div>'
      '<div type="textpart" subtype="toc"><div type="textpart" n="1"><p>De fine</p></div></div>'
      '<div type="textpart" n="1"><p>Cum in heremo</p></div></div></div></body></text></TEI>',
      named('csel').entry(at('')).info(),
      cited: true,
    );
    expect(refsOf(Pack.open(r.pack.build())), ['1.toc.1', '1.toc2.1', '1.1']);
  });

  test('a numbered part that is too long for one passage is divided into its paragraphs', () {
    Pack read(int words) {
      final long = List.filled(words, 'λόγος').join(' ');
      return Pack.open(
        importTei(
          '<TEI><text><body><div type="textpart" n="2"><head>ΑΝΤΙΦΑΝΗΣ</head><head>ΑΓΡΟΙΚΟΣ</head>'
          '<p>1 $long</p><lg><l>καὶ πρῶτα μὲν</l><l>αἴρω</l></lg><p>. . .</p><p>2 λόγος</p></div>'
          '<div type="textpart" n="3"><head>ΑΛΕΞΙΣ</head><p>α</p><p>β</p></div></body></text></TEI>',
          named('csel').entry(at('')).info(),
          cited: true,
        ).pack.build(),
      );
    }

    final long = read(5000);
    expect(refsOf(long), ['2.head1', '2.head2', '2.p1', '2.l1', '2.l2', '2.p2', '2.p3', '3.head1']);
    // What has no word is there, too.
    expect(long.passageText(5), '. . .');
    expect(refsOf(read(100)), ['2.head1', '2.head2', '3.head1']);
  });

  test('a file that has its end twice is read to the first', () {
    final r = importTei(
      '<TEI><text><body><p n="1">Encolpius</p></body></text></TEI>\n</body></text></TEI>',
      named('perseus-latin').entry(at('')).info(),
      cited: true,
    );
    expect(r.pack.passageCount, 1);
  });

  test('papyri: a volume is one text with places and dates, in the order of its numbers', () async {
    String papyrus(String number, String hgv, String text) =>
        '<TEI><teiHeader><idno type="ddb-hybrid">p.test;2;$number</idno><idno type="HGV">$hgv</idno>'
        '</teiHeader><text><body><div type="edition"><head>SB 1</head><ab>'
        '<lb n="1"/>$text</ab></div></body></text></TEI>';
    final files = Files({
      'DDbDP/0/12.xml': papyrus('10', '12', 'χαίρειν <gap reason="lost"/>'),
      'DDbDP/0/13.xml': papyrus('9', '13', '<expan>ἔτ<ex>ους</ex></expan> α'),
      'DDbDP/1/1000a.xml': papyrus('11', '1000a', ''),
      'HGV1/12.xml': '<TEI><title>Brief</title><origPlace>Theben</origPlace></TEI>',
      'HGV1/13.xml': '<TEI><title>unbekannt</title><origDate when="1">I n.Chr.</origDate></TEI>',
    });
    final r = await named('papyri').entry(at('DDbDP/whole/12-13 1000a!')).build(files.call);
    final p = Pack.open(r.pack.build());
    expect(refsOf(p), ['9', '10']);
    expect(p.passageText(0), 'ἔτους α');
    expect(
      [
        for (var i = 0; i < 2; i++)
          for (final a in p.annotationsOf(i))
            if (a.type == 'head') a.data['text'],
      ],
      ['I n.Chr.', 'Brief · Theben'],
    );
    expect(r.warnings, {'document without legible words': 1});
  });

  test('Diorisis: only the text itself is taken out of the archive', () async {
    final text = utf8.encode('<sentence location="1"><word form="lo/gos"/></sentence>');
    final packed = Uint8List.fromList(ZLibCodec(raw: true).encode(text));
    final archive = Uint8List.fromList([...List.filled(7, 0), ...packed, 0, 0]);
    final files = Files({'files/11296247': archive});
    final r = await named('diorisis').entry(at('7+${packed.length}')).build(files.call);
    expect(Pack.open(r.pack.build()).passageText(0), 'λόγος');
    expect(files.asked, ['https://ndownloader.figshare.com/files/11296247#7+${packed.length}']);
  });

  test('large sources come in pieces', () async {
    final asked = <(int, int)?>[];
    final entry = named('edcs').entry(at('100+40000000', language: 'la'));
    await entry.build((address, {range}) async {
      asked.add(range);
      return Uint8List(0);
    });
    expect(asked, [(100, 16000000), (16000100, 16000000), (32000100, 8000000)]);
  });

  test('the Talmud is cited by leaf, side and line, the Mishnah by chapter', () {
    PackInfo info() => named('sefaria').entry(at('', language: 'he')).info();
    final daf = importSefaria(
      '{"sectionNames":["Daf","Line"],"text":[[],[],["<b>מאימתי</b> קורין",""],["תנא<sup>1</sup>"]]}',
      info(),
    );
    final p = Pack.open(daf.pack.build());
    expect(refsOf(p), ['2a.1', '2b.1']);
    expect([p.passageText(0), p.passageText(1)], ['מאימתי קורין', 'תנא']);
    final rashi = importSefaria(
      '{"sectionNames":["Daf","Line","Comment"],"text":[[],[],[["<b>מאימתי</b> קורין:","עד"],[]],'
      '[[],["תנא <img src=\\"data:x\\"> היכא"," ","***"]]]}',
      info(),
    );
    final comments = Pack.open(rashi.pack.build());
    expect(refsOf(comments), ['2a.1', '2b.2']);
    expect([comments.passageText(0), comments.passageText(1)], ['מאימתי קורין:\nעד', 'תנא היכא']);
    expect(rashi.warnings, {'picture left out': 1, 'part without words left out': 1});
    final mishnah = importSefaria(
      '{"sectionNames":["Chapter","Mishnah"],"text":[["אור"],["כל","שעה"]]}',
      info(),
    );
    expect(refsOf(Pack.open(mishnah.pack.build())), ['1.1', '2.1', '2.2']);
    final whole = Pack.open(
      importMishnah({
        'Berakhot': '{"text":[["<small>א</small>\\nמֵאֵמָּתַי קוֹרִין"]]}',
        'Moed Katan': '{"text":[["מַשְׁקִין"]]}',
      }, info()).pack.build(),
    );
    expect(refsOf(whole), ['Berakhot.1.1', 'Moed-Katan.1.1']);
    expect(whole.passageText(0), 'מֵאֵמָּתַי קוֹרִין');
  });

  test('the texts of Sefaria have their headings, footnotes and words in small letters', () {
    PackInfo info() => named('sefaria').entry(at('', language: 'he')).info();
    final result = importSefaria(
      '{"text":{"Introduction":["אמר <small>שם</small> <sup class=\\"footnote-marker\\">1</sup>'
      '<i class=\\"footnote\\">עיין <i>שם</i> היטב<sup class=\\"footnote-marker\\">2</sup><i class=\\"footnote\\">כן</i></i> המחבר\u200f<br>ועוד"],'
      '"":[["אור"]],"Part":{"One":["סוף"],"Two":[]}},'
      '"schema":{"nodes":[{"enTitle":"Introduction","heTitle":"הקדמה"},{"enTitle":"","heTitle":""},'
      '{"enTitle":"Part","heTitle":"חלק","nodes":[{"enTitle":"One","heTitle":"שער א"},'
      '{"enTitle":"Two","heTitle":"שער ב"}]}]}}',
      info(),
    );
    final pack = Pack.open(result.pack.build());
    expect(refsOf(pack), ['Introduction.1', '1.1', 'Part.One.1']);
    expect(pack.passageText(0), 'אמר שם המחבר\nועוד');
    expect(result.warnings, isEmpty);
    expect(
      [for (final a in result.pack.annotations) (a.type, a.start, a.data['text'])],
      [
        ('head', 0, 'הקדמה'),
        ('note', 2, 'עיין שם היטב [2 כן]'),
        ('head', 5, 'חלק'),
        ('head', 5, 'שער א'),
      ],
    );
    final comments = importMishnah(
      {'Peah': '{"heTitle":"על פאה","text":{"":[[],[["אלו","דברים"],["הפאה"]]]}}'},
      info(),
      comments: 2,
    );
    final mishnah = Pack.open(comments.pack.build());
    expect(refsOf(mishnah), ['Peah.2.1', 'Peah.2.2']);
    expect(mishnah.passageText(0), 'אלו\nדברים');
    expect(comments.pack.annotations.single.data, {'text': 'על פאה'});
  });

  test('the library of Sefaria has works of one file or of many', () async {
    final law = await worksOf(named('hebrew-law'));
    expect(law, hasLength(180));
    // Keep editions pending rights review out of the reader and commentary list.
    const held = {
      'hebrew-law.ben-ish-hai-laws',
      'hebrew-law.biur-halacha',
      'hebrew-law.mateh-efrayim',
      'hebrew-law.shev-shmateta',
    };
    expect(law.map((work) => work.id).where(held.contains), isEmpty);
    final tur = law.singleWhere((w) => w.id == 'hebrew-law.tur-orach-chayim');
    final one = await named('hebrew-law').entry(tur).build((uri, {range}) async {
      expect(uri.path, contains('/Tur/Hebrew/Orach%20Chaim'));
      return utf8.encode('{"text":{"Orach Chayim":{"":[["יהודה"]]}}}');
    });
    expect(refsOf(Pack.open(one.pack.build())), ['Orach Chayim.1.1']);
    final rosh = law.singleWhere((w) => w.id == 'hebrew-law.rosh');
    final many = await named(
      'hebrew-law',
    ).entry(rosh).build((uri, {range}) async => utf8.encode('{"text":[[["מאימתי"]]]}'));
    final refs = refsOf(Pack.open(many.pack.build()));
    expect(refs, hasLength(27));
    expect(refs.take(2), ['Berakhot.1.1.1', 'Shabbat.1.1.1']);

    final mishnah = catalogue.singleWhere((e) => e.info().id == 'mishnah').info();
    final comments = await commentariesFor(mishnah);
    expect(comments, hasLength(18));
    final avot = comments.singleWhere((e) => e.info().id == 'mishnah-commentaries.gra-on-avot');
    final gra = await avot.build((uri, {range}) async => utf8.encode('{"text":[[["משה","קבל"]]]}'));
    final pack = Pack.open(gra.pack.build());
    final jerusalem = await commentariesFor(
      [
        for (final w in await worksOf(named('sefaria')))
          if (w.id == 'sefaria.yerushalmi.berakhot') named('sefaria').entry(w).info(),
      ].single,
    );
    expect(jerusalem, hasLength(10));
    final moshe = jerusalem.singleWhere(
      (e) => e.info().id == 'yerushalmi-commentaries.penei-moshe.berakhot',
    );
    final lines = await moshe.build(
      (uri, {range}) async => utf8.encode('{"text":[[[["מאימתי","קורין"],["תני"]]]]}'),
    );
    expect(refsOf(Pack.open(lines.pack.build())), ['1.1.1', '1.1.2']);
    expect(
      [refsOf(pack), pack.passageText(0)],
      [
        ['Avot.1.1'],
        'משה\nקבל',
      ],
    );
  });

  test('a comment of Karo has the halakhah whose words it quotes', () async {
    const code = {
      'text': [
        [
          'אחד הנודר מפי עצמו או שהדירו חבירו',
          'סתם נדרים להחמיר ופירושן להקל',
          'האומר לחבירו הרי עלי קרבן',
        ],
        ['ארבעה דברים יש בין נדרים לשבועות'],
      ],
    };
    const page = '''
פרק א
אחד הנודר מפי עצמו וכו'. משנה שם (דף ח':):

ועוד יש לומר דבר אחר:

ומ"ש סתם נדרים להחמיר וכו'. בפרק ב' דנדרים :

פרק ב
הלכה א
שם במשנה:
סליקו הלכות נדרים

נדרים
''';
    final problems = ImportResult(PackBuilder(catalogue.first.info()));
    final comments = jsonDecode(commentsByWords(page, jsonEncode(code), problems)) as Map;
    expect(comments['text'], [
      [
        ["אחד הנודר מפי עצמו וכו'. משנה שם (דף ח':):", 'ועוד יש לומר דבר אחר:'],
        ['ומ"ש סתם נדרים להחמיר וכו\'. בפרק ב\' דנדרים :'],
      ],
      [
        ['שם במשנה:', 'סליקו הלכות נדרים'],
      ],
    ]);
    expect(problems.warnings, {'reference that the source lacks': 1, 'category left out': 1});

    // Maggid Mishneh has the numbers of some of the halakhot.
    const chapter = '''
פרק 1
הלכות ב-ג
- זה פשוט:
ג'- שם בגמרא:
"הלכה א - ב
שם:
''';
    expect((jsonDecode(commentsByWords(chapter, jsonEncode(code), problems)) as Map)['text'], [
      [
        ['שם:'],
        ['- זה פשוט:'],
        ["ג'- שם בגמרא:"],
      ],
      <Object?>[],
    ]);
    final maggid = (await worksOf(
      named('mishneh-torah-commentaries'),
    )).singleWhere((w) => w.id == 'mishneh-torah-commentaries.maggid-mishneh.nashim');
    expect(
      maggid.place,
      matches(RegExp(r'^Marriage=\d+\*1:[0-9a-f]{64}:.*\|Divorce=\d+\*1\+\d+\*13:')),
    );

    final karo = (await worksOf(
      named('mishneh-torah-commentaries'),
    )).singleWhere((w) => w.id == 'mishneh-torah-commentaries.kessef-mishneh.haflaah');
    final asked = <Uri>[];
    await expectLater(
      named('mishneh-torah-commentaries').entry(karo).build((uri, {range}) async {
        asked.add(uri);
        return utf8.encode(
          jsonEncode(
            uri.host.startsWith('datasets')
                ? {
                    'rows': [
                      {
                        'row_idx': 55840,
                        'row': {'title': '', 'text': page},
                      },
                    ],
                  }
                : code,
          ),
        );
      }),
      throwsFormatException,
    );
    // One request for the four pages, and one for each treatise.
    expect(asked, hasLength(5));
  });

  test('sections that the Mishneh Torah of Sefaria lacks are from Wikisource', () async {
    final torts = (await worksOf(
      named('mishneh-torah'),
    )).singleWhere((w) => w.id == 'mishneh-torah.nezikim');
    final result = await named('mishneh-torah')
        .entry(torts)
        .build(
          (uri, {range}) async => utf8.encode(
            jsonEncode({
              'text': [
                ['כל נפש חיה', 'כמה משלם'],
                if (uri.path.contains('Damages')) ...[for (var i = 2; i < 8; i++) <String>[]],
              ],
            }),
          ),
        );
    final pack = Pack.open(result.pack.build());
    final refs = refsOf(pack);
    expect(refs.where((r) => r.startsWith('Damages-to-Property.8.')), hasLength(14));
    expect(refs.take(3), [
      'Damages-to-Property.1.1',
      'Damages-to-Property.1.2',
      'Damages-to-Property.8.1',
    ]);
    expect(pack.passageText(2), startsWith('שור של ישראל שנגח שור של הקדש'));
    expect(refs, containsAll(['Theft.1.1', 'One-Who-Injures-a-Person-or-Property.5.8']));

    // Where some sections stand, the others go between them, unless these are all of the chapter.
    List<Object?> fill(List<int> sections) =>
        (jsonDecode(
                  withSections('{"text":[["א","","ג"]]}', [
                    for (final n in sections) (chapter: 1, section: n, text: '$n'),
                  ]),
                )
                as Map)['text']
            as List;
    expect(fill([2, 3, 5]), [
      ['א', '2', 'ג', '', '5'],
    ]);
    expect(fill([1, 2, 3, 4]), [
      ['1', '2', '3', '4'],
    ]);
  });

  test('a comment on the Mishneh Torah has the place that it explains', () async {
    final all = await worksOf(named('mishneh-torah-commentaries'));
    var beside = 0;
    late List<CatalogueEntry> onWomen;
    for (final w in await worksOf(named('mishneh-torah'))) {
      final comments = await commentariesFor(named('mishneh-torah').entry(w).info());
      beside += comments.length;
      if (w.id == 'mishneh-torah.nashim') onWomen = comments;
    }
    expect(beside, all.length);
    final oz = onWomen.singleWhere(
      (e) => e.info().id == 'mishneh-torah-commentaries.migdal-oz.nashim',
    );
    final result = await oz.build(
      (uri, {range}) async => utf8.encode(
        jsonEncode({
          'text': [
            <Object>[],
            [
              <String>[],
              ['קודם מתן תורה', 'כיון שנתנה תורה'],
            ],
          ],
        }),
      ),
    );
    final pack = Pack.open(result.pack.build());
    expect(refsOf(pack), [
      for (final treatise in [
        'Marriage',
        'Divorce',
        'Levirate-Marriage-and-Release',
        'Virgin-Maiden',
      ])
        '$treatise.2.2',
      'Woman-Suspected-of-Infidelity.2.2',
    ]);
    expect(pack.passageText(0), 'קודם מתן תורה\nכיון שנתנה תורה');
  });

  test('a comment on the Shulchan Arukh has the section where its mark stands', () async {
    final law = await worksOf(named('hebrew-law'));
    expect(
      [
        for (final part in ['orach-chayim', 'yoreh-deah', 'even-haezer', 'choshen-mishpat'])
          (await commentariesFor(
            [
              for (final w in await worksOf(named('sefaria-classics')))
                if (w.id == 'sefaria-classics.$part') named('sefaria-classics').entry(w).info(),
            ].single,
          )).length,
      ],
      [15, 14, 8, 16],
    );
    // Those that are placed by the text beside them stand beside it, and no others.
    final parts = [
      for (final id in ['sefaria-classics', 'hebrew-law'])
        for (final w in await worksOf(named(id)))
          if (id == 'sefaria-classics' || w.id.startsWith('hebrew-law.tur-'))
            named(id).entry(w).info(),
    ];
    expect(
      {
        for (final w in law)
          if (parts.any((text) => explains(named('hebrew-law').entry(w).info(), text))) w.id,
      },
      {
        for (final w in law)
          if (RegExp(r'^=.*\|[^=|]+=Halakhah/(?:Shulchan%20Arukh|Tur)/').hasMatch(w.place) ||
              // These have the numbers of the sections themselves.
              RegExp(
                r'^hebrew-law\.(?:bach|beit-yosef|drisha|prisha)-choshen-mishpat$',
              ).hasMatch(w.id) ||
              w.id == 'hebrew-law.beur-hagra-on-shulchan-arukh-orach-chayim')
            w.id,
      },
    );

    String mark(String attributes) => '<i data-commentator=$attributes></i>';
    final text = {
      '': [
        [
          'א${mark('"Magen Avraham" data-order="1"')}',
          'ב${mark('"Magen Avraham" data-order="2"')}${mark('"Turei Zahav" data-order="4"')}',
          'ג${mark('"Magen Avraham" data-order="4"')}${mark('"Magen Avraham" data-order="6"')}',
        ],
        ['ד'],
      ],
      'Seder': ['ה', 'ו${mark('"Magen Avraham" data-order="1"')}'],
    };
    final comments = {
      'Introduction': ['הקדמה'],
      '': [
        ['אחד', 'שנים', 'שלשה', 'ארבעה', 'חמשה', 'ששה'],
        ['אחד'],
      ],
      'Seder': ['אחד'],
    };
    final magen = law.singleWhere((w) => w.id == 'hebrew-law.magen-avraham');
    final result = await named('hebrew-law')
        .entry(magen)
        .build(
          (uri, {range}) async => utf8.encode(
            jsonEncode({'text': uri.path.contains('/Magen%20Avraham/') ? comments : text}),
          ),
        );
    // Nothing tells whether the third belongs to the second section or the third.
    expect(refsOf(Pack.open(result.pack.build())), [
      ...['Introduction.1', '1.1.1', '1.2.2', '1.0.3', '1.3.4', '1.3.5', '1.3.6', '2.1.1'],
      'Seder.2.1',
    ]);
    expect(result.warnings, {'comment without a mark in the text that it explains': 1});

    // The Tur has its parts by name, and the paragraph of the comment in the mark, too.
    final bach = await named('hebrew-law')
        .entry(law.singleWhere((w) => w.id == 'hebrew-law.bach-orach-chayim'))
        .build(
          (uri, {range}) async => utf8.encode(
            jsonEncode({
              'text': {
                'Orach Chayim': uri.path.contains('/Bach/')
                    ? [
                        [
                          ['אחד', 'ועוד'],
                        ],
                      ]
                    : {
                        'Introduction': ['הקדמה'],
                        '': [
                          ['א', 'ב<i data-commentator="Bach" data-order="1.1"></i>'],
                        ],
                      },
              },
            }),
          ),
        );
    expect(refsOf(Pack.open(bach.pack.build())), ['Orach Chayim.1.2.1.1', 'Orach Chayim.1.2.1.2']);
    List<String> onTur(String part) => [
      for (final e in commentariesOn(
        named('hebrew-law').entry(law.singleWhere((w) => w.id == 'hebrew-law.tur-$part')).info(),
      ))
        e.info().id,
    ];
    expect(
      onTur('orach-chayim'),
      unorderedEquals([
        for (final who in ['bach', 'beit-yosef', 'darkhei-moshe', 'drisha', 'prisha'])
          'hebrew-law.$who-orach-chayim',
      ]),
    );
    expect(
      onTur('choshen-mishpat'),
      unorderedEquals([
        for (final who in ['bach', 'beit-yosef', 'drisha', 'prisha'])
          'hebrew-law.$who-choshen-mishpat',
      ]),
    );

    // Mishnah Berurah counts with letters, and the first quotation mark is missing.
    final berurah = importMarkedCommentary(
      '{"text":[["אחד","שנים"]]}',
      jsonEncode({
        'text': [
          [
            'א',
            'ב${mark('Mishnah Berurah" data-label="א"')}${mark('Mishnah Berurah" data-label="ב"')}',
          ],
        ],
      }),
      'Mishnah Berurah',
      named('hebrew-law').entry(magen).info(),
    );
    expect(refsOf(Pack.open(berurah.pack.build())), ['1.2.1', '1.2.2']);
  });

  test('a gloss on the Shulchan Arukh has the section that it names', () async {
    String mark(String name, int number) => '<i data-commentator="$name" data-order="$number"></i>';
    final code = [
      [
        'יתגבר כארי לעמוד בבוקר לעבודת בוראו',
        'המשכים להתחנן לפני בוראו יכוון לשעות${mark('Magen Avraham', 1)}${mark('Magen Avraham', 2)}',
        'ראוי לכל ירא שמים שיהא מיצר${mark('Turei Zahav', 2)}',
        'טוב מעט תחנונים בכוונה מהרבות${mark('Magen Avraham', 4)}',
      ],
      ['לא ילבש חלוקו מיושב'],
    ];
    final glosses = [
      [
        '(מג"א סק"ב) בשעות. נ"ב עיין לקמן',
        'שם בא"ד. כצ"ל:',
        'סעיף ג\' בהגה ובלילה. נ"ב סעיף א\'',
        'ט"ז ס"ק ב\' ועוד',
        // By its words, between the third and the fourth.
        '[שו"ע] תחנונים בכוונה. נ"ב עיין',
        // The section after the note is what it quotes.
        'במ"א ס"ק ד\' ס"א שם',
        'נראה לי',
        // Magen Avraham has no such note.
        'מ"א סק"ט',
      ],
      ['שם'],
    ];
    final work = (await worksOf(
      named('hebrew-law'),
    )).singleWhere((w) => w.id == 'hebrew-law.rabbi-akiva-eiger-on-shulchan-arukh-orach-chayim');
    final result = await named('hebrew-law')
        .entry(work)
        .build(
          (uri, {range}) async =>
              utf8.encode(jsonEncode({'text': uri.path.contains('Eiger') ? glosses : code})),
        );
    expect(refsOf(Pack.open(result.pack.build())), [
      ...['1.2.1', '1.2.2', '1.3.3', '1.3.4', '1.4.5', '1.4.6', '1.0.7', '1.0.8'],
      '2.1.1',
    ]);
    expect(result.warnings, {'comment that does not tell its place in the text': 2});
  });

  test('a commentary has a passage for each verse, and a line for each comment', () {
    final pack = Pack.open(
      importVerseCommentary({
        'EXO': '{"text":[[["<b>ואלה</b> כֵּן (שם):","<b>שמות.</b> לֹא"],[],["אוֹר"]],[]]}',
        'LEV': '{"text":[[[" "]],[["וְכֵן"]]]}',
      }, named('sefaria').entry(at('', language: 'he')).info()).pack.build(),
    );
    expect(refsOf(pack), ['EXO.1.1', 'EXO.1.3', 'LEV.2.1']);
    expect(pack.passageText(0), 'ואלה כֵּן (שם):\nשמות. לֹא');
  });

  test('a commentary can have introductions, and several books in one file', () {
    ImportResult read(Map<String, String> files) => importVerseCommentary(
      files,
      named('bible-commentaries').entry(at('', language: 'he')).info(),
    );
    final whole = Pack.open(
      read({
        '':
            '{"text":{"Introduction":[["פתיחה"],"",["עוד"]],"Bereshit":[["תרגום"],[["פירוש","אחר"]]],'
            '"Exodus":[[[["עמוק"]]]],"Leviticus":[]}}',
      }).pack.build(),
    );
    expect(refsOf(whole), ['GEN.0.1', 'GEN.0.2', 'GEN.1.1', 'GEN.2.1', 'EXO.1.1']);
    expect(whole.passageText(3), 'פירוש\nאחר');
    expect(whole.annotations.single.data, {'text': 'Introduction'});
    final noted = Pack.open(
      read({
        'GEN':
            '{"text":[[["<b>ברא</b> אלהים <sup class=\\"footnote-marker\\">א</sup>'
            '<i class=\\"footnote\\"> הערה <b>אחת</b></i> את","סוף'
            '<sup class=\\"footnote-marker\\">ב</sup><i class=\\"footnote\\">שתים</i>"]]]}',
      }).pack.build(),
    );
    expect(noted.passageText(0), 'ברא אלהים את\nסוף');
    expect(
      [for (final a in noted.annotationsOf(0)) (a.type, a.start, a.data['n'], a.data['text'])],
      [('note', 2, 'א', 'הערה אחת'), ('note', 4, 'ב', 'שתים')],
    );
    final book = Pack.open(
      read({
        'ISA': '{"text":{"Prelude":["ראשון"],"Foreword":["שני"],"":[[["פירוש"]]]}}',
      }).pack.build(),
    );
    expect(refsOf(book), ['ISA.0.1', 'ISA.0.2', 'ISA.1.1']);
  });

  test(
    'commentaries on the Talmud belong to a tractate, books of the code have treatises',
    () async {
      final talmud = [
        for (final w in await worksOf(named('sefaria')))
          if (w.id.startsWith('sefaria.bavli.')) named('sefaria').entry(w).info(),
      ];
      final works = await worksOf(named('talmud-commentaries'));
      expect(works, hasLength(77));
      for (final work in works) {
        final info = named('talmud-commentaries').entry(work).info();
        expect(talmud.where((t) => explains(info, t)), hasLength(1), reason: work.id);
        expect(work.place, matches(r'^=Talmud/Bavli/.*/Hebrew/.*\.json$'));
      }
      PackInfo tractate(String name) => talmud.firstWhere((t) => t.id == 'sefaria.bavli.$name');
      await commentariesFor(tractate('bava-batra'));
      List<String> on(String name) => [
        for (final e in commentariesOn(tractate(name))) e.info().id.split('.').skip(1).join('.'),
      ];
      expect(on('bava-batra'), [
        for (final who in [
          'rashi',
          'rashbam',
          'tosafot',
          'gershom',
          'ramban',
          'rid',
          'migash',
          'agadot',
          'shita',
          'chokhmat-shlomo',
          'halachot',
          'maharam',
          'schiff',
          'gilyon-hashas',
          'eiger',
          'chatam-sofer',
          'rashash',
        ])
          '$who.bava-batra',
      ]);
      expect(on('megillah'), [
        for (final who in ['rashi', 'tosafot', 'chananel', 'ramban', 'ritva']) '$who.megillah',
        'rid.megillah-first-recension',
        'rid.megillah-second-recension',
        'agadot.megillah',
        for (final who in [
          'halachot',
          'penei-yehoshua',
          'gilyon-hashas',
          'eiger',
          'chatam-sofer',
          'rashash',
        ])
          '$who.megillah',
      ]);
      final novellae = await worksOf(named('talmud-novellae'));
      expect(novellae, hasLength(140));
      for (final work in novellae) {
        final info = named('talmud-novellae').entry(work).info();
        final text = talmud.singleWhere((t) => explains(info, t)).id;
        // Its lines are those of the text that it stands beside.
        expect(work.place.split('|Talmud=').skip(1), [
          if (work.id != 'talmud-novellae.gershom.makkot')
            (await worksOf(named('sefaria'))).singleWhere((w) => w.id == text).place,
        ]);
      }
      final later = await worksOf(named('talmud-acharonim'));
      expect(later, hasLength(227));
      for (final work in later) {
        final info = named('talmud-acharonim').entry(work).info();
        final text = talmud.singleWhere((t) => explains(info, t)).id;
        // This one has the lines.
        if (work.id == 'talmud-acharonim.shita.berakhot') {
          expect(work.place, isNot(contains('|')));
          continue;
        }
        final [_, tractate, ...beside] = work.place.split('|');
        final place = (await worksOf(named('sefaria'))).singleWhere((w) => w.id == text).place;
        expect(tractate, 'Talmud=$place');
        // Rashi and others on the same tractate.
        for (final file in beside) {
          final [who, path] = file.split('=');
          expect(works.singleWhere((w) => w.place == '=$path').id, endsWith(text.split('.').last));
          expect(who, isIn(['rashi', 'rashbam', 'tosafot']));
        }
      }
      expect(commentariesOn(named('sefaria').entry(at('', language: 'he')).info()), isEmpty);

      final books = await worksOf(named('mishneh-torah'));
      expect(books, hasLength(15));
      expect({for (final b in books) ...b.place.split('|')}, hasLength(88));
      final knowledge = await named('mishneh-torah')
          .entry(books.singleWhere((b) => b.id == 'mishneh-torah.madda'))
          .build((uri, {range}) async => utf8.encode('{"text":[["יסוד"],["דרך"]]}'));
      expect(refsOf(Pack.open(knowledge.pack.build())), [
        for (final treatise in [
          'Foundations-of-the-Torah',
          'Human-Dispositions',
          'Torah-Study',
          'Foreign-Worship-and-Customs-of-the-Nations',
          'Repentance',
        ]) ...['$treatise.1.1', '$treatise.2.1'],
      ]);
    },
  );

  test('the line of a comment is found by its first words', () {
    const talmud =
        '{"text":[[],[],["מאימתי קורין את שמע בערבין משעה שהכהנים נכנסים לאכול בתרומתן",'
        '"עד סוף האשמורה הראשונה דברי רבי אליעזר","וחכמים אומרים עד חצות רבן גמליאל אומר",'
        '"מעשה שבאו בניו מבית המשתה אמרו לו לא קרינו את שמע"],["תנא היכא קאי דקתני מאימתי"]]}';
    final result = importTalmudCommentary(
      jsonEncode({
        'sectionNames': ['Daf', 'Comment'],
        'text': [
          <Object?>[],
          <Object?>[],
          [
            // Another spelling, headings, and one without words of the Talmud.
            "<b>מאימתי קורין</b> את שמע וכו' ביאור",
            'גמרא: סוף האשמרה הראשונה. ביאור',
            'ועוד נראה לפרש בדרך אחרת',
            "תוס' בד\"ה באו בניו מבית המשתה כו' קשה",
            'לא קרינו את שמע – ביאור',
          ],
          ['היכא קאי דקתני. פירוש', '...'],
          // The tractate does not have this page.
          ['עוד'],
        ],
      }),
      talmud,
      named('talmud-novellae').entry(at('', language: 'he')).info(),
    );
    final pack = Pack.open(result.pack.build());
    expect(refsOf(pack), ['2a.1', '2a.2', '2a.4', '2b.1', '3a.1']);
    expect(pack.passageText(1), 'גמרא: סוף האשמרה הראשונה. ביאור\nועוד נראה לפרש בדרך אחרת');
    expect(pack.passageText(2).split('\n'), hasLength(2));
    expect(result.warnings, {
      'comment whose line was not found put after the one before': 2,
      'part without words left out': 1,
    });
  });

  test('a comment on Rashi or the Tosafists stands where they do', () async {
    final files = {
      'c': {
        'text': {
          '': [
            <Object?>[],
            <Object?>[],
            [
              "תוס' בד\"ה מאימתי קורין כו' ביאור",
              'בא"ד ותנא היכא קאי דקתני. ביאור',
              // Back to the first line, as Rashi is explained after the Tosafists.
              'רש"י ד"ה משעה שהכהנים נכנסים. ביאור',
              // Words that only Rashi has.
              "בד\"ה מיד בצאת הכוכבים כו' ביאור",
            ],
          ],
          'Mahadurah Tanina': [
            <Object?>[],
            <Object?>[],
            ["גמ' וחכמים אומרים עד חצות. ביאור"],
          ],
        },
      },
      't': {
        'text': [
          <Object?>[],
          <Object?>[],
          [
            'משעה שהכהנים נכנסים לאכול בתרומתן',
            'סוף האשמורה הראשונה',
            'וחכמים אומרים עד חצות',
            'מאימתי קורין את שמע',
          ],
        ],
      },
      'r': {
        'text': [
          <Object?>[],
          <Object?>[],
          [
            ['משעה שהכהנים נכנסים. כהנים שנטמאו וטבלו'],
            ['סוף האשמורה. מיד בצאת הכוכבים'],
          ],
        ],
      },
      'o': {
        'text': [
          <Object?>[],
          <Object?>[],
          [
            <Object?>[],
            <Object?>[],
            <Object?>[],
            ['מאימתי קורין את שמע. תימה דהוה ליה למתני ברישא'],
          ],
        ],
      },
    };
    final entry = named('talmud-acharonim').entry(at('=c|Talmud=t|rashi=r|tosafot=o'));
    final result = await entry.build(
      (uri, {range}) async => utf8.encode(jsonEncode(files[uri.pathSegments.last])),
    );
    final pack = Pack.open(result.pack.build());
    expect(refsOf(pack), ['2a.1', '2a.2', '2a.4', 'Mahadurah Tanina.2a.3']);
    expect(pack.passageText(2).split('\n'), hasLength(2));
    expect(result.warnings, isEmpty);
  });

  test('Targums and commentaries name a file for each book', () async {
    for (final (id, count, references) in [
      ('targums', 4, 'bible'),
      ('bible-commentaries', 33, 'commentary'),
      ('sefaria-pointed', 10, 'plain'),
    ]) {
      final works = await worksOf(named(id));
      expect(works, hasLength(count));
      for (final work in works) {
        expect(work.references, references, reason: work.id);
        for (final file in work.place.split('|')) {
          expect(file, matches(r'^([A-Z1-3]{3})?=\w.*/Hebrew/.*\.json$'), reason: work.id);
        }
      }
    }
    final onkelos = (await worksOf(named('targums'))).first;
    final asked = <Uri>[];
    final result = await named('targums').entry(onkelos).build((uri, {range}) async {
      asked.add(uri);
      return utf8.encode('{"text":[["בְּקַדְמִין"]]}');
    });
    expect(asked.map((u) => u.toString()).toSet(), hasLength(5));
    expect(refsOf(Pack.open(result.pack.build())), [
      for (final book in ['GEN', 'EXO', 'LEV', 'NUM', 'DEU']) '$book.1.1',
    ]);
  });

  test('sources with the same name have different copies', () async {
    final names = <String>{};
    await expectLater(
      catalogue.firstWhere((e) => e.info().id == 'mishnah').build((address, {range}) async {
        names.add(mirrorName(address));
        return utf8.encode('{"text":[["מַשְׁקִין"]]}');
      }),
      completes,
    );
    expect(names, hasLength(63));
    expect(names, contains('mishnah-taanit.json.gz'));
  });

  test('Augustine comes from fixed pages of Wikisource, and as a pack for browsers', () async {
    final collection = named('migne-latin'), works = await worksOf(collection);
    expect(works, hasLength(97));
    final books = works.firstWhere((w) => w.id.endsWith('de-civitate-dei'));
    expect(books.place, startsWith('LIBER,CAPUT,#;'));
    expect(books.place.split('|'), hasLength(22));

    final entry = collection.entry(
      Work(
        'migne-latin.x\tla\t5\tAugustinus\tDe re\tMigne, Patrologia Latina 43\tLIBER,CAPUT,#;7=1|8=2',
      ),
    );
    expect(entry.closedToBrowsers, isTrue);
    expect('${entry.made}', endsWith('/packs/migne-latin.x.folio.gz'));
    expect(entry.info().licence.id, 'CC-BY-SA-4.0');
    final files = Files({
      'oldid=7&action=raw': 'CAPUT I. 1. (0391)Unum.',
      'oldid=8&action=raw': 'CAPUT I. 1. Duo.',
    });
    final pack = Pack.open((await entry.build(files.call)).pack.build());
    expect(files.asked.first, startsWith('https://la.wikisource.org/w/index.php?'));
    expect(refsOf(pack), ['1.1.1', '2.1.1']);
    // The column goes on to the end.
    expect(pack.resolve('43.391'), [0, 1]);
  });

  test('the Latin fathers have their packs in our mirror', () async {
    final collection = named('migne-fathers'), works = await worksOf(collection);
    expect(works, hasLength(429));
    expect(
      {for (final w in works) w.author},
      {
        'Ambrosius Mediolanensis',
        'Hieronymus Stridonensis',
        'Beda Venerabilis',
        'Gregorius Magnus',
        'Leo Magnus',
        'Isidorus Hispalensis',
        'Boethius',
        'Hilarius Pictaviensis',
        'Marius Victorinus',
        'Fulgentius Ruspensis',
        'Rufinus Aquileiensis',
        'Cassiodorus Vivariensis',
        'Cyprianus Carthaginensis',
        'Pontius diaconus',
        'Novatianus',
        'Minucius Felix',
        'Arnobius',
        'Lactantius',
        'Sulpicius Severus',
        'Joannes Cassianus',
        'Prosper Tiro Aquitanus',
        'Eucherius Lugdunensis',
        'Vincentius Lirinensis',
        'Petrus Chrysologus',
        'Maximus Taurinensis',
        'Salvianus Massiliensis',
        'Paulinus Nolanus',
        'Sidonius Apollinaris',
        'Gregorius Turonensis',
        'Caesarius Arelatensis',
        'Paulus Orosius',
        'Venantius Fortunatus',
        'Adamnanus Hiiensis',
        'Aldhelmus Schireburnensis',
        'Ambrosiaster',
        'Arnobius Iunior',
        'Bonifacius Moguntinus',
        'Braulio Caesaraugustanus',
        'Chromatius Aquileiensis',
        'Columbanus',
        'Defensor Locociagensis',
        'Dracontius',
        'Ennodius Ticinensis',
        'Eugippius',
        'Facundus Hermianensis',
        'Faustus Rhegiensis',
        'Gaudentius Brixiensis',
        'Hildefonsus Toletanus',
        'Jonas Bobiensis',
        'Julianus Toletanus',
        'Justus Urgellensis',
        'Vettius Aquilinus Juvencus',
        'Liberatus Carthaginensis',
        'Mamertus Claudianus',
        'Optatus Milevitanus',
        'Pacianus Barcilonensis',
        'Paulus Vinfridus',
        'Philastrius Brixiensis',
        'Phoebadius Aginnensis',
        'Iulianus Pomerius',
        'Possidius Calamensis',
        'Primasius Adrumetanus',
        'Ruricius',
        'Salonius Viennensis',
        'Coelius Sedulius',
        'Taio Caesaraugustanus',
        'Tichonius',
        'Valerianus Cemeliensis',
        'Vigilius Tapsensis',
        'Athanasius Alexandrinus',
        'Pelagius Diaconus',
        'Iohannes Subdiaconus',
        'Paschasius Dumiensis',
        'Auctor incertus',
        'Palladius Helenopolitanus',
        'Theodoretus Cyrensis',
        'Iohannes Moschus',
        'Martinus Bracarensis',
        'Iohannes Damascenus',
        'Leontius Neapolitanus',
        'Dionysius Exiguus',
        'Amphilochius Iconiensis',
        'Antonius Simeonis Discipulus',
        'Ephraem Syrus',
        'Sophronius Hierosolymitanus',
        'Iacobus Diaconus',
        'Paphnutius',
        'Theophilus',
        'Basilius Caesariensis',
        'Audoenus Rothomagensis',
        'Eligius Noviomensis',
        'Donatus Vesontionensis',
        'Marculfus Parisiensis',
        'Valerius Bergidensis',
        'Willibaldus',
        'Pirminius',
        'Cogitosus',
        'Egbertus Eboracensis',
        'Chrodegangus Metensis',
        'Cummianus Hibernus',
        'Ambrosius Autpertus',
        'Isidorus Pacensis',
        'Elipandus Toletanus',
        'Lullus Moguntinus',
        'Wicbodus',
        'Crisconius Africanus',
        'Fructuosus Bracarensis',
        'Desiderius Cadurcensis',
        'Petrus archidiaconus',
        'Orsiesius',
        'Guillelmus de Conchis',
        'Sextus Pompeius Festus',
        'Turgotus Dunelmensis',
      },
    );
    final entry = collection.entry(works.firstWhere((w) => w.id.endsWith('beda-de-templo')));
    expect(
      '${entry.made}',
      matches(
        r'^https://huggingface\.co/datasets/cstr/crispfolio-sources/resolve/[0-9a-f]{40}/packs/'
        r'migne-fathers\.beda-de-templo\.folio\.gz$',
      ),
    );
  });

  test('the Carolingian writers have their packs in our mirror', () async {
    final collection = named('migne-carolingian'), works = await worksOf(collection);
    expect(works, hasLength(424));
    expect(
      {for (final w in works) w.author},
      {
        'Iohannes Scotus Eriugena',
        'Alcuinus',
        'Rabanus Maurus',
        'Paschasius Radbertus',
        'Ratramnus Corbeiensis',
        'Prudentius Trecensis',
        'Florus Lugdunensis',
        'Hincmarus Remensis',
        'Gerbertus Aureliacensis (Silvester II)',
        'Lupus Ferrariensis',
        'Agobardus Lugdunensis',
        'Remigius Antissiodorensis',
        'Remigius Lugdunensis',
        'Odo Cluniacensis',
        'Haymo Halberstatensis',
        'Smaragdus',
        'Atto Vercellensis',
        'Flodoardus Remensis',
        'Angelomus Luxovensis',
        'Amalarius Metensis',
        'Walafridus Strabo',
        'Sedulius Scotus',
        'Ratherius Veronensis',
        'Regino Prumiensis',
        'Freculphus Lexoviensis',
        'Christianus Stabulensis',
        'Einhardus',
        'Theodulfus Aurelianensis',
        'Benedictus Anianensis',
        'Notkerus Balbulus',
        'Liutprandus Cremonensis',
        'Thietmarus Merseburgensis',
        'Widukindus Corbeiensis',
        'Nithardus',
        'Hucbaldus S. Amandi',
        'Amulo Lugdunensis',
        'Heterius Uxamensis',
        'Dungalus Reclusus',
        'Hrotsvitha Gandeshemensis',
        'Abbo Sangermanensis',
        'Abbo Floriacensis',
        'Aimoinus Floriacensis',
        'Grimlaicus',
        'Rembertus Hamburgensis',
        'Hericus Antissiodorensis',
        'Ruotgerus Coloniensis',
        'Johannes Hymmonides',
        'Joannes Italus',
        'Carolus Magnus',
        'Astronomus',
        'Poeta Saxo',
        'Paulinus Aquileiensis',
        'Pseudo-Alcuinus',
        'Ardo',
        'Claudius Taurinensis',
        'Candidus Fuldensis',
        'Eigil Fuldensis',
        'Dhuoda',
        'Rudolfus Fuldensis',
        'Eulogius Cordubensis',
        'Paulus Alvarus Cordubensis',
        'Aeneas Parisiensis',
        'Gotteschalcus Orbacensis',
        'Milo S. Amandi',
        'Ado Viennensis',
        'Usuardus Sangermanensis',
        'Adrevaldus Floriacensis',
        'Auxilius Francus',
        'Dulcidius Salmanticensis',
        'Gerardus Augustanus',
        'Gezo Dertonensis',
        'Folcuinus Laubiensis',
        'Syrus Cluniacensis',
        'Iohannes Canaparius',
        'Iohannes Sancti Arnulfi',
        'Iohannes Venetus',
        'Heregerius Lobiensis',
        'Ludgerus Mimigardefordensis',
        'Altfridus Monasteriensis',
        'Leidradus Lugdunensis',
        'Ethelwolfus',
        'Benedictus diaconus',
        'Frotharius Tullensis',
        'Adalhardus Corbeiensis',
        'Josephus sacerdos',
        'Aimoinus Sangermanensis',
        'Wandalbertus Prumiensis',
        'Iso Sangallensis',
        'Carolus II Calvus',
        'Hincmarus Laudunensis',
        'Isaacus Lingonensis',
        'Anastasius Bibliothecarius',
        'Wolfhardus Hasenrietanus',
        'Hebernus Turonensis',
        'Sebastianus Salmanticensis',
        'Odilo Suessionensis',
        'Salomon Constantiensis',
        'Stephanus Leodiensis',
        'Auctor incertus',
        'Nalgodus Cluniacensis',
        'Osbernus Cantuariensis',
        'Fridegodus',
        'Adalgerus episcopus',
        'Gumpoldus Mantuanus',
        'Helpericus Sangallensis',
        'Bernerus Humolariensis',
        'Wolstanus Wintoniensis',
        'Adalbero Remensis',
        'Letaldus Miciacensis',
        'Agius presbyter',
        'Adso Dervensis',
        'Purchardus Augiensis',
        'Benedictus Sancti Andreae',
        'Rorico Moissiacensis',
        'Constantinus Sancti Symphoriani',
        'Notgerus Leodiensis',
        'Bridfertus Ramesiensis',
        'Gerardus S. Medardi',
        'Adelboldus Traiectensis',
        'Theodorus Cantuariensis',
        'Jonas Aurelianensis',
        'Hilduinus Sandionysianus',
      },
    );
    final entry = collection.entry(works.firstWhere((w) => w.id.endsWith('eriugena-versus')));
    expect('${entry.made}', endsWith('/packs/migne-carolingian.eriugena-versus.folio.gz'));
  });

  test('damaged pages come mended from our mirror, and say so', () async {
    final collection = named('migne-fathers'), works = await worksOf(collection);
    final homilies = works.firstWhere((w) => w.id.endsWith('beda-homiliae'));
    expect(homilies.place, 'LIBER,HOMILIA,¶;m227785=1|m227786=2');
    final entry = collection.entry(homilies);
    final files = Files({
      '/mended/227785.txt': 'HOMILIA PRIMA. 94.0009A| Unum.',
      '/mended/227786.txt': 'HOMILIA PRIMA. Duo ex his erant.\n\nHOMILIA II. Tria.',
      '/mended/changes/227785.tsv': 'word\tbefore\tWikisource\tmended\n',
      '/mended/changes/227786.tsv':
          'word\tbefore\tWikisource\tmended\n2\tHOMILIA PRIMA\tDue\tDuo\n',
    });
    final pack = Pack.open((await entry.build(files.call)).pack.build());
    expect(files.asked.first, matches(r'crispfolio-sources/resolve/[0-9a-f]{40}/mended/227785'));
    expect(refsOf(pack), ['1.1.1', '2.1.1', '2.2.1']);
    expect(stateText(TextStates.of(pack).textOf(pack, 1, 'Wikisource')), 'Due ex his erant.');
    expect(entry.info().notes.last, contains('damaged by an automatic translation'));
    // The others do not.
    final other = works.firstWhere((w) => w.id.endsWith('beda-de-templo'));
    expect(collection.entry(other).info().notes, isNot(contains(contains('automatic'))));
  });

  test('the letters of the popes have their packs in our mirror', () async {
    final collection = named('migne-popes'), works = await worksOf(collection);
    expect(works, hasLength(79));
    final authors = {for (final w in works) w.author};
    expect(authors.where((a) => RegExp(r' (?:anti)?papa$').hasMatch('$a')), hasLength(56));
    expect(authors.where((a) => !RegExp(r' (?:anti)?papa$').hasMatch('$a')), {
      'Gerbertus Aureliacensis (Silvester II)',
      'Eckbertus Schonaugiensis',
      'Bernardus Cluniacensis',
    });
    final letters = works.firstWhere((w) => w.id.endsWith('nicolaus-i-epistolae'));
    expect(
      '${collection.entry(letters).made}',
      endsWith('/packs/migne-popes.nicolaus-i-epistolae.folio.gz'),
    );
  });

  test('councils and liturgy have their packs in our mirror', () async {
    final collection = named('migne-councils'), works = await worksOf(collection);
    expect(works, hasLength(47));
    expect(
      works.map((w) => w.id.split('.').last),
      containsAll(['hispana-concilia', 'missale-mixtum', 'breviarium-gothicum', 'ordines-romani']),
    );
    final councils = works.firstWhere((w) => w.id.endsWith('hispana-concilia'));
    expect(
      '${collection.entry(councils).made}',
      endsWith('/packs/migne-councils.hispana-concilia.folio.gz'),
    );
  });

  test('sizes are for people', () {
    expect(
      [
        for (final n in [0.0432, 3.14, 7, 260.4]) CatalogueEntry.sizeOf(n),
      ],
      ['43 kB', '3.1 MB', '7 MB', '260 MB'],
    );
  });
  test(
    'Bonaventure, public-domain and SCTA collections are indexed and hold back excluded works',
    () async {
      final bonaventure = await worksOf(named('bonaventure'));
      expect(bonaventure, hasLength(24));
      expect(bonaventure.any((w) => w.id == 'bonaventure.sentences-scta'), isTrue);
      final life = bonaventure.where((w) => w.title.contains('Life of Christ')).single;
      expect(life.author, 'Pseudo-Bonaventure');
      final publicDomain = await worksOf(named('public-domain'));
      expect(publicDomain, hasLength(210));
      expect(publicDomain.any((w) => w.id == 'public-domain.cusanus-opera-1514'), isTrue);
      expect(publicDomain.any((w) => w.id == 'public-domain.bkv-ambr-virg-bkv'), isTrue);
      expect(publicDomain.any((w) => w.id == 'public-domain.bkv-gegen-die-heiden-bkv'), isFalse);
      final scta = await worksOf(named('scta'));
      expect(scta, hasLength(210 + 9));
      final additions = scta.where((work) => work.id.startsWith('scta.research-'));
      expect(additions, hasLength(9));
      for (final work in additions) {
        final [path, revision, digest] = work.place.split('|');
        expect(path, endsWith('/scta-research-reading/${work.language}-tei.xml'));
        expect(revision, '63167d63524d9b3913e9d940604723d6752b368c');
        expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
        expect(named('scta').entry(work).info().licence.storeSafe, isFalse);
      }
      final ids = scta.map((w) => w.id).toSet();
      expect(ids, hasLength(scta.length));
      for (final held in const [
        'scta.wodehamlectura',
        'scta.qda',
        'scta.anconacommentary',
        'scta.turrettinusinstitutio',
        'scta.gilesromaquodlibeta',
        'scta.mirecourtcommentary',
        'scta.picoapologia',
        'scta.melanderdeanima',
      ]) {
        expect(ids, isNot(contains(held)));
      }
      for (final pair in const {
        'scta.gd13aa': '1/3',
        'scta.hispanusdeanima': '45/215',
        'scta.rothwellcommentary': '49/99',
      }.entries) {
        expect(
          scta.singleWhere((w) => w.id == pair.key).edition,
          contains('(${pair.value} components,'),
        );
      }
      expect(scta.any((w) => w.id == 'scta.dinkelsbuhllectura'), isFalse);
      final partial = scta.singleWhere((w) => w.id == 'scta.hiltalingencommentary');
      expect(partial.edition, contains('27/35'));
      expect(partial.place, startsWith('authors/'));
      final alias = bonaventure.singleWhere((w) => w.id == 'bonaventure.sentences-scta');
      final witness = scta.singleWhere((w) => w.id == 'scta.bonaventurecommentary');
      expect(alias.place, witness.place);
      await expectLater(
        named('bonaventure').entry(alias).build((uri, {range}) async {
          expect(uri.host, 'huggingface.co');
          return utf8.encode('Different TEI');
        }),
        throwsFormatException,
      );
      expect(ids, isNot(contains('scta.summahalensis')));
      expect(named('scta').entry(scta.first).info().licence.id, 'CC-BY-NC-SA-4.0');
      expect(
        named('bonaventure').entry(bonaventure.first).info().licence.id,
        'LicenseRef-Public-Domain',
      );
    },
  );
  test('Political philosophy collection holds its thirteen Project Gutenberg works', () async {
    final works = await worksOf(named('political-philosophy'));
    expect(works, hasLength(13));
    expect(
      works.map((w) => w.id),
      containsAll([
        'political-philosophy.pg1232',
        'political-philosophy.pg3207',
        'political-philosophy.pg7370',
        'political-philosophy.pg3300',
        'political-philosophy.pg34901',
        'political-philosophy.pg61',
        'political-philosophy.pg147',
        'political-philosophy.pg3420',
        'political-philosophy.pg10827',
        'political-philosophy.pg62757',
        'political-philosophy.pg11224',
        'political-philosophy.pg67363',
        'political-philosophy.pg3742',
      ]),
    );
    expect(works.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(
      named('political-philosophy').entry(works.first).info().licence.id,
      'LicenseRef-Public-Domain',
    );
    expect(works.first.place, contains('/project-gutenberg/'));
  });
  test('French Wikisource includes Porete and La Coche from Chantilly manuscripts', () async {
    final collection = named('wikisource-french');
    final works = await worksOf(collection);
    expect(works, hasLength(234));
    final porete = works.singleWhere((w) => w.id.endsWith('.porete-mirouer-des-simples-ames'));
    expect(porete.author, 'Marguerite Porete');
    expect(porete.language, 'fr');
    expect(porete.title, 'Le Mirouer des simples ames anienties');
    expect(porete.place, 'wikisource-fr/porete-mirouer-des-simples-ames.xml');
    expect(collection.entry(porete).info().licence.id, 'LicenseRef-Public-Domain');
    final coche = works.singleWhere((w) => w.id.endsWith('.la-coche-manuscrit-1542'));
    expect(coche.author, 'Marguerite de Navarre');
    expect(coche.language, 'fr');
    expect(coche.title, 'La Coche (manuscrit 1542)');
    expect(coche.place, 'wikisource-fr/la-coche-manuscrit-1542.xml');
    expect(collection.entry(coche).info().licence.id, 'LicenseRef-Public-Domain');
    final esperitz = works.singleWhere((w) => w.id.endsWith('.livre-des-esperitz'));
    expect(esperitz.author, 'Anonymous');
    expect(esperitz.language, 'fr');
    expect(esperitz.title, 'Le Livre des esperitz');
    expect(esperitz.place, 'wikisource-fr/livre-des-esperitz.xml');
    expect(collection.entry(esperitz).info().licence.id, 'LicenseRef-Public-Domain');
    final roland = works.singleWhere((w) => w.id.endsWith('.chanson-de-roland-oxford'));
    expect(roland.author, 'Turold');
    expect(roland.title, 'La Chanson de Roland (manuscrit d’Oxford)');
    expect(roland.place, 'wikisource-fr/chanson-de-roland-oxford.xml');
    final grivoise = works.singleWhere((w) => w.id.endsWith('.grivoise-du-temps-charoloise'));
    expect(grivoise.language, 'fr');
    expect(grivoise.title, 'La Grivoise du temps ou la Charoloise (manuscrit 1747)');
    expect(grivoise.place, 'wikisource-fr/grivoise-du-temps-charoloise.xml');
    expect(collection.entry(grivoise).info().licence.id, 'LicenseRef-Public-Domain');
    final villard = works.singleWhere((w) => w.id.endsWith('.villard-de-honnecourt-planches'));
    expect(villard.author, 'Villard de Honnecourt');
    expect(villard.place, 'wikisource-fr/villard-de-honnecourt-planches.xml');
    final vitae = works.singleWhere((w) => w.id.endsWith('.vitae-sanctorum-ms149'));
    expect(vitae.language, 'la');
    expect(vitae.title, 'Vitae sanctorum (MS 149, partial)');
    expect(vitae.place, 'wikisource-fr/vitae-sanctorum-ms149.xml');
    final bresil = works.singleWhere((w) => w.id.endsWith('.langaige-du-bresil'));
    expect(bresil.language, 'fr');
    expect(bresil.title, 'Le langaige du Bresil');
    expect(bresil.place, 'wikisource-fr/langaige-du-bresil.xml');
  });
  test('Early modern collection holds 4553 works across Project Gutenberg and EEBO-TCP', () async {
    final works = await worksOf(named('early-modern-thought'));
    expect(works, hasLength(4553));
    expect(
      works.map((w) => w.id),
      containsAll([
        'early-modern-thought.pg3600',
        'early-modern-thought.pg23306',
        'early-modern-thought.pg70091',
        'early-modern-thought.pg4650',
        'early-modern-thought.pg14913',
        'early-modern-thought.pg9105',
        'early-modern-thought.pg46921',
        'early-modern-thought.pg45001',
        'early-modern-thought.pg64392',
        'early-modern-thought.pg19690',
        'early-modern-thought.pg35110',
        'early-modern-thought.pg24526',
        'early-modern-thought.pg1911',
        'early-modern-thought.pg274',
        'early-modern-thought.eebo-a62548',
        'early-modern-thought.eebo-b01212',
        'early-modern-thought.eebo-a37083',
        'early-modern-thought.eebo-a17698',
        'early-modern-thought.eebo-a20958',
        'early-modern-thought.eebo-a20950',
        'early-modern-thought.eebo-a20943',
        'early-modern-thought.eebo-a57095',
        'early-modern-thought.eebo-a36867',
        'early-modern-thought.eebo-a36878',
        'early-modern-thought.eebo-b21445',
        'early-modern-thought.eebo-a36877',
        'early-modern-thought.eebo-a47576',
        'early-modern-thought.eebo-a40293',
        'early-modern-thought.eebo-b23173',
        'early-modern-thought.eebo-a40215',
        'early-modern-thought.eebo-a40324',
        'early-modern-thought.eebo-b23126',
        'early-modern-thought.eebo-a40236',
        'early-modern-thought.eebo-a40146',
      ]),
    );
    final pg = works.where((w) => w.id.startsWith('early-modern-thought.pg'));
    expect(pg, hasLength(35));
    expect(pg.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    final eebo = works.where((w) => w.id.startsWith('early-modern-thought.eebo-'));
    expect(eebo, hasLength(4518));
    expect(eebo.every((w) => w.licence == 'CC0-1.0'), isTrue);
    expect(
      named('early-modern-thought').entry(works.first).info().licence.id,
      'LicenseRef-Public-Domain',
    );
  });

  test('scans whose misread words are corrected are finished packs', () async {
    final corrected = {
      for (final name in ['bonaventure', 'public-domain', 'patrologia-latina-migne'])
        for (final w in await worksOf(named(name)))
          if (w.place.startsWith('pack:')) w.id: named(name).entry(w),
    };
    expect(corrected, hasLength(14 + 221));
    for (final MapEntry(key: id, value: entry) in corrected.entries) {
      expect(entry.canBuild, isFalse);
      expect('${entry.made}', matches(RegExp('/resolve/[0-9a-f]{40}/packs/$id.folio.gz\$')));
      expect(entry.megabytes, greaterThan(.5));
      final info = entry.info();
      expect(info.language, 'la');
      expect(info.source, startsWith('https://archive.org/details/'));
      expect(info.notes.first, contains('No person has proofread it'));
    }
    final cusanus = corrected['public-domain.cusanus-opera-1514']!.info();
    expect(cusanus.notes, hasLength(2));
  });
  test('full Migne Patrologia Latina and Graeca cover every volume', () async {
    final latin = await worksOf(named('patrologia-latina-migne'));
    expect(latin, hasLength(221));
    expect({for (final w in latin) w.id}, {for (var n = 1; n <= 221; n++) 'migne-latina.$n'});
    expect(latin.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    final greek = await worksOf(named('patrologia-graeca-migne'));
    expect(greek, hasLength(312));
    expect(
      {for (final w in greek) int.parse(w.id.split('.')[1])},
      {for (var n = 1; n <= 161; n++) n},
    );
    final clement = greek.firstWhere((w) => w.id == 'migne-graeca.1');
    expect(named('patrologia-graeca-migne').entry(clement).info().licence.id, 'CC-BY-4.0');
    final archive = greek.firstWhere((w) => w.id == 'migne-graeca.10');
    expect(
      named('patrologia-graeca-migne').entry(archive).info().licence.id,
      'LicenseRef-Public-Domain',
    );
    // Its Greek was read by a model that has to be named, and has a note of its own.
    final read = named(
      'patrologia-graeca-migne',
    ).entry(greek.firstWhere((w) => w.id == 'migne-graeca.10.grc')).info();
    expect(read.attribution, contains('CLLG Polytonic Greek Model'));
    expect(read.notes, contains(contains('read from the pictures')));
    expect(read.notes, isNot(contains(contains('were illegible'))));
    expect(
      named('patrologia-graeca-migne').entry(archive).info().notes,
      contains(contains('were illegible')),
    );
  });
  test('the works of the Patrologia Graeca have authors and columns', () async {
    final works = await worksOf(named('patrologia-graeca-works'));
    expect(works, hasLength(1985));
    Work work(String id) => works.firstWhere((w) => w.id == id);
    final names = work('pg3.de-divinis-nominibus');
    expect((names.author, names.title), ('Dionysius Areopagita', 'De divinis nominibus'));
    expect(names.edition, 'PG 3, 585–998');
    // Named by the volume only, and of another author in such a volume.
    expect(work('pg26.vita-antonii').author, 'Athanasius Alexandrinus');
    expect(work('pg47.palladii-dialogus').author, 'Palladius');
    // By nobody known.
    expect(work('pg92.chronicon-paschale').author, isNull);

    Uri? fetched;
    final entry = named('patrologia-graeca-works').entry(names);
    expect(entry.info().licence.storeSafe, isTrue);
    final made = await entry.build((address, {range}) async {
      fetched = address;
      return utf8.encode('# T\n\nMigne\n\n[col. 585] Ἀλλ´ ὅπως\n');
    });
    expect('$fetched', endsWith('/texts/PG003/works/de_divinis_nominibus.md'));
    expect(Pack.open(made.pack.build()).passageText(0), 'Ἀλλ᾽ ὅπως');
  });
  test('SCTA verified reading texts preserve grants and pinned URLs', () async {
    final collection = named('scta');
    final works = await worksOf(collection);
    const storeIds = {
      'scta.ans3av',
      'scta.augustinedecivitatedei',
      'scta.augustinedetrinitate',
      'scta.ctd99a',
      'scta.dionysiusangelica',
      'scta.dionysiusecclesiastica',
      'scta.faw3vv',
      'scta.gd13aa',
      'scta.gratiandecretum',
      'scta.hispanusangelica',
      'scta.hispanusecclesiastica',
      'scta.liberextra',
      'scta.lombardsententia-by',
      'scta.lombardsententia-pd',
      'scta.olivicommentary-pd',
      'scta.vargasdeanima',
    };
    expect(works.map((w) => w.id), containsAll(storeIds));
    for (final work in works) {
      final entry = collection.entry(work);
      expect(entry.info().licence.openCorpus, isTrue);
      final permissive = storeIds.contains(work.id);
      expect(entry.info().licence.storeSafe, permissive);
      expect(work.place, startsWith('authors/'));
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('/${work.language}-tei.xml'));
      expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(digest, hasLength(64));
      expect(
        entry.info().licence.id,
        permissive
            ? anyOf('LicenseRef-Public-Domain', 'CC-BY-4.0')
            : anyOf('CC-BY-NC-SA-4.0', 'CC-BY-SA-4.0'),
      );
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.host, 'huggingface.co');
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('Different TEI');
        }),
        throwsFormatException,
      );
    }
  });

  test('Independent historical translations require immutable verified bytes', () async {
    final entries = collections.where((c) => c.id == 'vn-independent-replacements').toList();
    expect(entries.length, generated_index.hasVnIndependentReplacements ? 1 : 0);
    if (!generated_index.hasVnIndependentReplacements) return;
    final works = await worksOf(entries.single);
    final davidson = works.singleWhere(
      (w) => w.id == 'vn-independent-replacements.davidson-1887-adfontes',
    );
    final entry = entries.single.entry(davidson);
    expect(entry.info().licence.storeSafe, isTrue);
    expect(entry.info().licence.id, 'LicenseRef-Public-Domain');
    final [path, revision, digest] = davidson.place.split('|');
    expect(path, endsWith('/davidson-1887-adfontes/en-tei.xml'));
    expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
    expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
    await expectLater(
      entry.build((uri, {range}) async {
        expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
        return utf8.encode('not the pinned file');
      }),
      throwsFormatException,
    );
  });

  test('author expansion is hidden until complete immutable publication', () async {
    final entries = collections.where((c) => c.id == 'author-expansion').toList();
    expect(entries.length, generated_index.hasAuthorExpansion ? 1 : 0);
    if (!generated_index.hasAuthorExpansion) return;
    final works = await worksOf(entries.single);
    expect(works.length, 97);
    expect(works.where((w) => w.id.startsWith('author-expansion.letter-')).length, 80);
    expect(works.where((w) => w.id.startsWith('author-expansion.lta-')).length, 17);
    for (final work in works) {
      final entry = entries.single.entry(work);
      expect(entry.info().licence.id, 'CC-BY-NC-4.0');
      expect(entry.info().licence.storeSafe, isFalse);
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('-tei.xml'));
      expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('wrong source');
        }),
        throwsFormatException,
      );
    }
  });

  test('ReF diplomatic collection requires verified immutable receipt', () async {
    final entries = collections.where((c) => c.id == 'ref-transcriptions').toList();
    expect(entries.length, generated_index.hasRefTranscriptions ? 1 : 0);
    if (!generated_index.hasRefTranscriptions) return;
    final works = await worksOf(entries.single);
    expect(works.length, 17);
    for (final work in works) {
      final entry = entries.single.entry(work);
      expect(entry.info().licence.id, 'CC-BY-SA-4.0');
      expect(entry.info().licence.storeSafe, isFalse);
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('-tei.xml'));
      expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('wrong source');
        }),
        throwsFormatException,
      );
    }
  });

  test('Zwingli historical translation requires verified immutable receipt', () async {
    final entries = collections.where((c) => c.id == 'zwingli-oll').toList();
    expect(entries.length, generated_index.hasZwingliOll ? 1 : 0);
    if (!generated_index.hasZwingliOll) return;
    final works = await worksOf(entries.single);
    expect(works.length, 5);
    for (final work in works) {
      final entry = entries.single.entry(work);
      expect(entry.info().licence.storeSafe, isTrue);
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('-tei.xml'));
      expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('wrong source');
        }),
        throwsFormatException,
      );
    }
  });

  test('Reichenau ground truth is pinned, separately labelled and Tier B only', () async {
    final collection = named('reichenau-ground-truth');
    final works = await worksOf(collection);
    expect(works.map((w) => w.language), unorderedEquals(['la', 'de', 'mul']));
    for (final work in works) {
      final entry = collection.entry(work);
      expect(entry.info().author, isNull);
      expect(entry.info().licence.id, 'CC-BY-SA-4.0');
      expect(entry.info().licence.storeSafe, isFalse);
      expect(entry.info().licence.openCorpus, isTrue);
      expect(entry.info().notes.join(' '), contains('not complete works'));
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('/${work.language}-tei.xml'));
      expect(revision, '3337cd0b839c113415574d74e00b3faf8e927a68');
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('Different transcription');
        }),
        throwsFormatException,
      );
    }
  });

  test('Reichenau preserves source lines, page IDs and punctuation without joining', () async {
    final collection = named('reichenau-ground-truth');
    const revision = '3337cd0b839c113415574d74e00b3faf8e927a68';
    const path = 'test/la-tei.xml';
    const raw =
        '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'
        '<note>Not continuous text.</note>'
        '<div type="page-excerpt" xml:id="p-one"><pb n="scan.jpg"/>'
        '<l xml:id="l-one" n="l1">  In princi-</l>'
        '<l xml:id="l-two" n="l2">pio, erat.  </l><l xml:id="l-punct" n="l3">…</l></div>'
        '<div type="page-excerpt" xml:id="p-two"><pb n="scan.jpg"/>'
        '<l xml:id="l-three" n="l1">Ein Wort.</l></div></body></text></TEI>';
    final bytes = utf8.encode(raw);
    final work = Work(
      [
        'reichenau-ground-truth.la',
        'la',
        '1',
        'BLB',
        'Training excerpt',
        'v1',
        '$path|$revision|${sha256.convert(bytes)}',
        'CC-BY-SA-4.0',
      ].join('\t'),
    );
    final entry = collection.entry(work);
    final result = await entry.build(Files({path: raw}).call);
    final pack = Pack.open(result.pack.build());
    expect(pack.info.revision, revision);
    expect(refsOf(pack), ['1.1', '1.2', '1.3', '2.1']);
    expect(
      [for (var i = 0; i < 4; i++) pack.passageText(i)],
      ['  In princi-', 'pio, erat.', '…', 'Ein Wort.'],
    );
    expect(pack.annotations.where((a) => a.type == 'page').map((a) => a.data['id']), [
      'p-one',
      'p-two',
    ]);
    expect(pack.annotations.where((a) => a.type == 'line').map((a) => a.data['id']), [
      'l-one',
      'l-two',
      'l-punct',
      'l-three',
    ]);
    expect(pack.layer('after')!.value(pack.end(1) - 1), '.  ');
    expect(pack.annotationsOf(2).singleWhere((a) => a.type == 'line').data['id'], 'l-punct');
  });

  test('LTA expansion catalogue appears only after verified reader pins are generated', () async {
    final available = collections.where((c) => c.id == 'lta-annotated').toList();
    expect(available.length, generated_index.hasLtaExpansion ? 1 : 0);
    if (!generated_index.hasLtaExpansion) return;
    final collection = available.single;
    final works = await worksOf(collection);
    expect(works, hasLength(142));
    for (final work in works) {
      final entry = collection.entry(work);
      expect(entry.info().licence.id, 'CC-BY-NC-4.0');
      expect(entry.info().licence.storeSafe, isFalse);
      expect(entry.info().licence.openCorpus, isTrue);
      final [path, revision, digest] = work.place.split('|');
      expect(path, endsWith('/la-tei.xml'));
      expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return utf8.encode('Different edition');
        }),
        throwsFormatException,
      );
    }
    expect(
      works.map((w) => w.id),
      isNot(
        contains(
          anyOf(
            'lta-annotated.50508-al-inpol',
            'lta-annotated.50509-aq-sente',
            'lta-annotated.5905-aq-dereg',
          ),
        ),
      ),
    );
  });

  test('priority TEI preserves the published revision and distribution tiers', () async {
    for (final id in ['medieval-tei', 'medieval-tei-research']) {
      final collection = named(id);
      final works = await worksOf(collection);
      final store = id == 'medieval-tei';
      final textorCount = works
          .where((w) => w.id.startsWith('medieval-tei-research.textor-'))
          .length;
      expect(textorCount, store ? 0 : 144);
      final digilibCount = works
          .where((w) => w.id.startsWith('medieval-tei-research.digiliblt-'))
          .length;
      expect(digilibCount, store ? 0 : 349);
      expect(works, hasLength(store ? 13 : 193 + digilibCount));
      for (final work in works) {
        final entry = collection.entry(work);
        expect(entry.info().licence.storeSafe, store);
        expect(entry.info().licence.openCorpus, isTrue);
        final textor = work.id.startsWith('medieval-tei-research.textor-');
        final digilib = work.id.startsWith('medieval-tei-research.digiliblt-');
        if (textor || digilib) {
          expect(work.place, contains('|'));
        }
        if (work.place.contains('|')) {
          final [path, revision, digest] = work.place.split('|');
          if (work.id.startsWith('medieval-tei.leipzig-')) {
            expect(revision, '31db3a44cca6cb67ec70dcf44bc4764a37eeac01');
          }
          expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
          expect(digest, hasLength(64));
          expect(path, endsWith(textor || digilib ? '-tei.xml.gz' : '-tei.xml'));
          if (textor) {
            expect(
              revision,
              const {
                    'medieval-tei-research.textor-anonymus-de-philosophia-et-de-partibus-eius',
                    'medieval-tei-research.textor-anthimus-ad-theodoricum-regem-francorum-epi',
                    'medieval-tei-research.textor-bartholomaeus-de-neocastro-historia-sicula',
                    'medieval-tei-research.textor-boethius-anicius-manli-analytica-priora-aristotelis-latin',
                    'medieval-tei-research.textor-boethius-anicius-manli-analytica-priora-aristotelis-latin-2',
                    'medieval-tei-research.textor-boethius-anicius-manli-categoriae-aristotelis-latine-uers',
                    'medieval-tei-research.textor-boethius-anicius-manli-categoriae-aristotelis-latine-uers-2',
                    'medieval-tei-research.textor-boethius-anicius-manli-de-differentiis-topicis',
                    'medieval-tei-research.textor-boethius-anicius-manli-de-sophisticis-elenchis-liber-aris',
                    'medieval-tei-research.textor-boethius-anicius-manli-de-syllogismo-categorico',
                    'medieval-tei-research.textor-boethius-anicius-manli-in-categorias-aristotelis-commenta',
                    'medieval-tei-research.textor-boethius-anicius-manli-introductio-ad-syllogismos-cathego',
                    'medieval-tei-research.textor-boethius-anicius-manli-peri-hermeneias-liber-aristotelis',
                    'medieval-tei-research.textor-boethius-de-hypotheticis-syllogismis',
                    'medieval-tei-research.textor-boethius-porphyrii-isagoge-e-graeco-uersa',
                    'medieval-tei-research.textor-calcidius-timaeus-a-calcidio-translatus-comm',
                    'medieval-tei-research.textor-cassiodorus-anecdoton-holderi-quod-dicitur-sci',
                    'medieval-tei-research.textor-coluccio-salutati-epistolario',
                    'medieval-tei-research.textor-coluccio-salutati-epistolario-iv',
                    'medieval-tei-research.textor-domenico-di-gravina-chronicon-sorbelli',
                    'medieval-tei-research.textor-enrico-da-isernia-formelbuch-voigt',
                    'medieval-tei-research.textor-enrico-da-isernia-libri-formarum-petrov',
                    'medieval-tei-research.textor-gesta-romanorum-oesterley',
                    'medieval-tei-research.textor-guarino-veronese-epistolario',
                    'medieval-tei-research.textor-hippocrates-latinus-aphorismi',
                    'medieval-tei-research.textor-iohannes-antonius-campanus-de-vita-et-gestis-braccii',
                    'medieval-tei-research.textor-johannes-bassianus-libellus-de-ordine-iudiciorum',
                    'medieval-tei-research.textor-lorenzo-bonincontri-annales',
                    'medieval-tei-research.textor-marius-victorinus-de-definitionibus',
                    'medieval-tei-research.textor-matthaeus-de-griffonibus-memoriale-historicum',
                    'medieval-tei-research.textor-niccolo-da-calvi-vita-innocentii-iv',
                    'medieval-tei-research.textor-panormita-lettere-inedite-sabbadini',
                    'medieval-tei-research.textor-pietro-da-eboli-liber-ad-honorem-augusti-siragusa',
                    'medieval-tei-research.textor-ps-augustinus-paraphrasis-themistiana',
                    'medieval-tei-research.textor-quaestiones-dominorum-bononiensium',
                    'medieval-tei-research.textor-questiones-in-schola-bulgari',
                    'medieval-tei-research.textor-reuchlin-epistolae',
                    'medieval-tei-research.textor-robertus-ursus-de-obsidione-tiphernatum',
                    'medieval-tei-research.textor-versus-de-verona',
                    'medieval-tei-research.textor-vita-gregorii-ix-fabre-duchesne',
                    'medieval-tei-research.textor-walter-map-de-nugis-curialium',
                  }.contains(work.id)
                  ? '5afcad242b111270e3e2e35490fd12c4bbb246cd'
                  : const {
                      'medieval-tei-research.textor-acta-imperii-inedita-1-winkelmann-acta-sicula',
                      'medieval-tei-research.textor-acta-imperii-inedita-1-winkelmann-kaiser-koenige',
                      'medieval-tei-research.textor-acta-imperii-inedita-1-winkelmann-reichssachen',
                      'medieval-tei-research.textor-acta-imperii-inedita-2-winkelmann-ludwig',
                      'medieval-tei-research.textor-acta-imperii-inedita-2-winkelmann-philipp-friedrich',
                      'medieval-tei-research.textor-adamo-di-brema-gesta-hammaburgensis',
                      'medieval-tei-research.textor-alberto-da-gandino-quaestiones-statutorum',
                      'medieval-tei-research.textor-anselmus-de-orto-iuris-civilis-instrumentum',
                      'medieval-tei-research.textor-authenticarum-collectio-antiqua',
                      'medieval-tei-research.textor-autperto-vita-paldonis-tatonis-tasonis',
                      'medieval-tei-research.textor-catalogi-regum-langobardorum-et-italicorum',
                      'medieval-tei-research.textor-chronicon-patriarcharum-gradensium',
                      'medieval-tei-research.textor-enrico-di-livonia-chronicon-livoniae',
                      'medieval-tei-research.textor-ex-miraculis-sancti-antonini-surrentini',
                      'medieval-tei-research.textor-ex-vitis-sanctorum-sabini-et-pardi',
                      'medieval-tei-research.textor-facio-de-viris-illustribus',
                      'medieval-tei-research.textor-fundatio-monasterii-sancti-salvatoris-montis-amiati',
                      'medieval-tei-research.textor-gesta-abbatum-fontanellensium',
                      'medieval-tei-research.textor-gesta-episcoporum-neapolitanorum',
                      'medieval-tei-research.textor-giovanni-da-viterbo-liber-de-regimine-civitatum',
                      'medieval-tei-research.textor-giovanni-porta-de-coronatione-karoli-iv',
                      'medieval-tei-research.textor-giovanni-viktring-liber-certarum-historiarum',
                      'medieval-tei-research.textor-historiae-langobardorum-fabulosae',
                      'medieval-tei-research.textor-hugo-de-porta-ravennate-summula-de-pugna',
                      'medieval-tei-research.textor-hugolinus-summa-super-usibus-feudorum',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-i-1',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-i-2',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-ii-1',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-ii-2',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-iii',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-iv-1',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-iv-2',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-v-1',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-v-2',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-vi-1',
                      'medieval-tei-research.textor-huillard-historia-diplomatica-vi-2',
                      'medieval-tei-research.textor-irnerio-formularium-tabellionum',
                      'medieval-tei-research.textor-jacopo-bertaldo-splendor-venetorum-consuetudinum',
                      'medieval-tei-research.textor-liber-de-apparitione-sancti-michaelis',
                      'medieval-tei-research.textor-orfino-da-lodi-de-regimine-et-sapientia-potestatis',
                      'medieval-tei-research.textor-pauli-historiae-langobardorum-continuationes',
                      'medieval-tei-research.textor-pillio-da-medicina-libellus-de-preparatoriis-litium',
                      'medieval-tei-research.textor-roffredus-beneventanus-summula-de-pugna',
                      'medieval-tei-research.textor-summa-de-actionibus',
                      'medieval-tei-research.textor-summa-notariae-aretina',
                      'medieval-tei-research.textor-summa-notariae-bellunese',
                      'medieval-tei-research.textor-translationes-beneventi-factae',
                      'medieval-tei-research.textor-vaccella-argumenta-et-contraria-ad-lombardam',
                      'medieval-tei-research.textor-vita-barbati-episcopi-beneventani',
                    }.contains(work.id)
                  ? 'ccb2b3bcd1be9980beeaa55f290e594f3383810c'
                  : const {
                      'medieval-tei-research.textor-einardo-vita-karoli-magni',
                      'medieval-tei-research.textor-vita-ottonis-babenbergensis-prueningensis',
                    }.contains(work.id)
                  ? '9772ace90617b4035abc137215760517485fa674'
                  : const {
                      'medieval-tei-research.textor-arnolfo-milano-liber-gestorum-recentium',
                      'medieval-tei-research.textor-cosma-di-praga-chronica-boemorum',
                      'medieval-tei-research.textor-eugippio-vita-severini',
                      'medieval-tei-research.textor-gregorio-di-tours-libri-historiarum',
                      'medieval-tei-research.textor-koelner-weltchronik',
                      'medieval-tei-research.textor-ratperto-casus-sancti-galli',
                      'medieval-tei-research.textor-ruotgero-vita-brunonis',
                      'medieval-tei-research.textor-vita-sancti-heinrici-regis',
                      'medieval-tei-research.textor-wipone-gesta-chuonradi',
                    }.contains(work.id)
                  ? '74c68449a87dbbed515f0a9394afa4a4224fdfea'
                  : const {
                      'medieval-tei-research.textor-annales-mettenses-priores',
                      'medieval-tei-research.textor-annales-quedlinburgenses',
                      'medieval-tei-research.textor-annales-xantenses-et-vedastini',
                      'medieval-tei-research.textor-carmen-de-bello-saxonico',
                      'medieval-tei-research.textor-ebendorfer-chronica-austriae',
                      'medieval-tei-research.textor-ebendorfer-chronica-pontificum-romanorum',
                      'medieval-tei-research.textor-enrico-taube-chronica',
                      'medieval-tei-research.textor-giovanni-di-winterthur-chronica',
                      'medieval-tei-research.textor-levold-northof-chronica-comitum-de-marka',
                      'medieval-tei-research.textor-liutprando-cremona-opera',
                      'medieval-tei-research.textor-lorenzo-amalfi-opera',
                      'medieval-tei-research.textor-ottone-frisinga-gesta-friderici',
                      'medieval-tei-research.textor-thietmar-merseburg-chronicon',
                    }.contains(work.id)
                  ? '404b428d970a667676d0bf4b6fe56fef23f729d7'
                  : const {
                      'medieval-tei-research.textor-alberto-de-bezanis-cronica',
                      'medieval-tei-research.textor-annales-fuldenses',
                      'medieval-tei-research.textor-annales-regni-francorum',
                      'medieval-tei-research.textor-benzone-alba-ad-heinricum',
                      'medieval-tei-research.textor-boncompagno-da-signa-boncompagnus-i-basso',
                      'medieval-tei-research.textor-boncompagno-da-signa-boncompagnus-iv-piavento',
                      'medieval-tei-research.textor-boncompagno-da-signa-liber-x-tabularum',
                      'medieval-tei-research.textor-boncompagno-da-signa-notule-auree',
                      'medieval-tei-research.textor-boncompagno-da-signa-palma',
                      'medieval-tei-research.textor-boncompagno-da-signa-tractatus-virtutum-siena',
                      'medieval-tei-research.textor-codagnello-annales-placentini',
                      'medieval-tei-research.textor-cronache-bavaresi-del-xiv-secolo',
                      'medieval-tei-research.textor-erchemperto-historia-langobardorum-beneventanorum',
                      'medieval-tei-research.textor-grassis-oratio',
                      'medieval-tei-research.textor-mattia-di-neuenburg-chronica',
                      'medieval-tei-research.textor-ottone-frisinga-chronica',
                      'medieval-tei-research.textor-ottone-san-biagio-chronica',
                      'medieval-tei-research.textor-patrizi-de-gerendo-magistratu',
                    }.contains(work.id)
                  ? 'f8b561983712ce52f11e0f7c4c0444aaeae9e581'
                  : work.id == 'medieval-tei-research.textor-castellano-venetiane-pacis'
                  ? 'a9875db4059a596cf291aedd8eb2df94b96674ed'
                  : 'b301fcce3887a985ce3d57c1ee50253cd07c84cd',
            );
            expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
            expect(
              entry.info().licence.id,
              const {
                    'medieval-tei-research.textor-acta-imperii-inedita-1-winkelmann-acta-sicula',
                    'medieval-tei-research.textor-acta-imperii-inedita-1-winkelmann-kaiser-koenige',
                    'medieval-tei-research.textor-acta-imperii-inedita-1-winkelmann-reichssachen',
                    'medieval-tei-research.textor-acta-imperii-inedita-2-winkelmann-ludwig',
                    'medieval-tei-research.textor-acta-imperii-inedita-2-winkelmann-philipp-friedrich',
                    'medieval-tei-research.textor-alberto-da-gandino-quaestiones-statutorum',
                    'medieval-tei-research.textor-coluccio-salutati-epistolario-iv',
                    'medieval-tei-research.textor-domenico-di-gravina-chronicon-sorbelli',
                    'medieval-tei-research.textor-enrico-da-isernia-formelbuch-voigt',
                    'medieval-tei-research.textor-enrico-da-isernia-libri-formarum-petrov',
                    'medieval-tei-research.textor-giovanni-da-viterbo-liber-de-regimine-civitatum',
                    'medieval-tei-research.textor-jacopo-bertaldo-splendor-venetorum-consuetudinum',
                    'medieval-tei-research.textor-lorenzo-bonincontri-annales',
                    'medieval-tei-research.textor-orfino-da-lodi-de-regimine-et-sapientia-potestatis',
                    'medieval-tei-research.textor-panormita-lettere-inedite-sabbadini',
                    'medieval-tei-research.textor-pietro-da-eboli-liber-ad-honorem-augusti-siragusa',
                    'medieval-tei-research.textor-vita-gregorii-ix-fabre-duchesne',
                  }.contains(work.id)
                  ? 'CC-BY-SA-4.0'
                  : 'CC-BY-NC-SA-4.0',
            );
            expect(work.language, 'la');
          } else if (digilib) {
            expect(
              entry.info().licence.id,
              anyOf('LicenseRef-CC-BY-NC-SA-2.5-IT', 'LicenseRef-CC-BY-NC-SA-3.0-IT'),
            );
            expect(work.language, 'la');
            expect(entry.info().licence.nonCommercial, isTrue);
            expect(entry.info().licence.shareAlike, isTrue);
          } else if (work.id.startsWith('medieval-tei-research.lta-')) {
            expect(entry.info().licence.id, 'CC-BY-NC-4.0');
            expect(revision, 'e68d8c753a50a6882c79d26522cb3b8cf94a6ed3');
          } else {
            expect(entry.info().licence.id, 'CC0-1.0');
          }
          await expectLater(
            entry.build((uri, {range}) async {
              expect(uri.host, 'huggingface.co');
              expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
              return utf8.encode('Different transcription');
            }),
            throwsFormatException,
          );
          continue;
        }
        await entry.build((uri, {range}) async {
          expect(uri.host, 'huggingface.co');
          expect(uri.pathSegments[4], 'e68d8c753a50a6882c79d26522cb3b8cf94a6ed3');
          expect(uri.path, endsWith(work.place));
          return utf8.encode('<TEI><text><body><p>De fide.</p></body></text></TEI>');
        });
      }
    }
  });
  test('Textor verifies compressed bytes and separates original documents', () async {
    final collection = named('medieval-tei-research');
    final work = (await worksOf(
      collection,
    )).singleWhere((w) => w.id == 'medieval-tei-research.textor-dante-epistole');
    final [path, revision, _] = work.place.split('|');
    const xml =
        '<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">'
        '<TEI><text><body><div n="1"><p>Prima epistola.</p></div></body></text></TEI>'
        '<TEI><text><body><div n="1"><p>Secunda epistola.</p></div></body></text></TEI>'
        '</teiCorpus>';
    final bytes = Uint8List.fromList(gzip.encode(utf8.encode(xml)));
    final cells = work.row.split('\t');
    cells[6] = '$path|$revision|${sha256.convert(bytes)}';
    final entry = collection.entry(Work(cells.join('\t')));
    final pack = Pack.open(
      (await entry.build((uri, {range}) async {
        expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
        return bytes;
      })).pack.build(),
    );
    expect(pack.info.revision, revision);
    expect(pack.passageCount, 2);
    expect(refsOf(pack).toSet(), hasLength(2));
    // A different, well-formed gzip edition still fails the compressed hash.
    await expectLater(
      entry.build(
        (uri, {range}) async =>
            Uint8List.fromList(gzip.encode(utf8.encode(xml.replaceFirst('Prima', 'Alia')))),
      ),
      throwsFormatException,
    );
  });

  test('Salamanca individual editions open as three store-safe Latin volumes', () async {
    final collection = named('salamanca');
    final works = await worksOf(collection);
    const files = {
      'salamanca.w0012': 'francisco-suarez/works/salamanca-w0012/salamanca/la-tei.xml',
      'salamanca.w0027-v01': 'augustinus-barbosa/works/salamanca-w0027/salamanca/la-tei-v01.xml',
      'salamanca.w0027-v02': 'augustinus-barbosa/works/salamanca-w0027/salamanca/la-tei-v02.xml',
    };
    for (final item in files.entries) {
      final work = works.singleWhere((w) => w.id == item.key);
      expect(work.language, 'la');
      final entry = collection.entry(work);
      expect(entry.info().licence.storeSafe, isTrue);
      final source = Files({
        'f71cfd75bf5f66f731f166dbcfc8e7bc6e6dd3bc/authors/${item.value}':
            '<TEI><text><body><p>De legibus.</p></body></text></TEI>',
      });
      final built = await entry.build(source.call);
      expect(Pack.open(built.pack.build()).passageText(0), 'De legibus.');
    }
  });

  test('openMGH and Salamanca licensed TEI volumes are downloadable', () async {
    for (final id in ['openmgh', 'salamanca']) {
      final collection = named(id);
      final works = await worksOf(collection);
      expect(works, isNotEmpty);
      expect(works.every((w) => w.licence == 'CC-BY-4.0'), isTrue);
      final added = id == 'openmgh'
          ? ['openmgh.bsb00066349', 'openmgh.bsb00002026', 'openmgh.bsb00002027']
          : ['salamanca.w0004'];
      for (final workId in added) {
        final newWork = works.singleWhere((w) => w.id == workId);
        Uri? newUrl;
        await collection.entry(newWork).build((uri, {range}) async {
          newUrl = uri;
          return utf8.encode('<TEI><text><body><p>De fide.</p></body></text></TEI>');
        });
        expect(newUrl?.pathSegments[4], 'e6c5dbef2dc885a0c6ec7813aecfd86548ace6d3');
        expect(newUrl?.path, endsWith(newWork.place));
        expect(newWork.language, id == 'openmgh' ? 'la' : 'es');
      }
      final w = works.first;
      final entry = collection.entry(w);
      expect(entry.info().licence.storeSafe, isTrue);
      Uri? fetched;
      final built = await entry.build((uri, {range}) async {
        fetched = uri;
        return utf8.encode(
          '<TEI><text><body><div n="1">'
          '<ab><pb n="4"/>De fide et spe.</ab>'
          '</div></body></text></TEI>',
        );
      });
      expect(fetched?.host, 'huggingface.co');
      expect(fetched?.pathSegments[4], 'e6c5dbef2dc885a0c6ec7813aecfd86548ace6d3');
      expect(fetched?.path, endsWith(w.place));
      expect(Pack.open(built.pack.build()).passageText(0), 'De fide et spe.');
    }
  });

  test('Vetera Novis collections mirror the licensed work sets', () async {
    final safe = await worksOf(named('vetera-novis'));
    expect(safe, hasLength(240));
    expect(safe.any((w) => w.id == 'vetera-novis.elementatio-theologica-proclus'), isFalse);
    // There in English only, so that the Latin has headings and no text.
    expect(safe.any((w) => w.id == 'vetera-novis.confessions'), isFalse);
    expect(safe.any((w) => w.id == 'vetera-novis.abdias'), isTrue);
    expect(named('vetera-novis').entry(safe.first).info().licence.storeSafe, isTrue);
    final sa = await worksOf(named('vetera-novis-sa'));
    expect(sa, hasLength(80));
    expect(sa.any((w) => w.id == 'vetera-novis-sa.plato-apology'), isTrue);
    expect(named('vetera-novis-sa').entry(sa.first).info().licence.id, 'CC-BY-SA-4.0');
    expect(named('vetera-novis-sa').entry(sa.first).info().licence.storeSafe, isFalse);

    // Building a Vetera Novis work fetches from cstr/crispfolio-sources and
    // imports TEI body text with footnotes and citations intact.
    final brev = safe.firstWhere((w) => w.id == 'vetera-novis.bonaventure-breviloquium');
    Uri? fetched;
    const tei = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:lang="la">
  <text><body>
    <div type="prologus" n="1">
      <head>Prologus</head>
      <div type="edition" xml:lang="la">
        <p>Flecto genua mea ad Patrem.<note place="foot" n="1">Ephes. 3, 14.</note></p>
      </div>
    </div>
  </body></text>
</TEI>''';
    final built = await named('vetera-novis').entry(brev).build((uri, {range}) async {
      fetched = uri;
      return utf8.encode(tei);
    });
    expect(
      '$fetched',
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
          'ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2/'
          'authors/bonaventure/works/bonaventure-breviloquium/vetera-novis/la-tei.xml',
    );
    final pack = Pack.open(built.pack.build());
    expect(pack.refs[0], 'prologus.1');
    expect(pack.passageText(0).trim(), 'Flecto genua mea ad Patrem.');
    expect(brev.credit, contains('veteranovis.org'));
    expect(pack.annotations.where((a) => a.type == 'note'), hasLength(1));
  });
  test('Idealism Edition collection has 305 German TEI volumes', () async {
    final works = await worksOf(named('idealism-edition'));
    expect(works, hasLength(305));
    expect(works.every((w) => w.language == 'de'), isTrue);
    expect(works.every((w) => w.licence == 'CC-BY-4.0'), isTrue);
    final entry = named('idealism-edition').entry(works.first).info();
    expect(entry.licence.id, 'CC-BY-4.0');
    expect(entry.licence.storeSafe, isTrue);
  });
  test('unvocalized Byzantine Greek and Project Ben-Yehuda collections', () async {
    final greek = await worksOf(named('byzantine-nt'));
    expect(greek, hasLength(27));
    expect(greek.every((w) => w.language == 'grc'), isTrue);
    expect(greek.every((w) => w.licence == 'CC0-1.0'), isTrue);
    expect(greek.any((w) => w.id == 'byzantine-nt.matthew'), isTrue);
    final gEntry = named('byzantine-nt').entry(greek.first).info();
    expect(gEntry.licence.storeSafe, isTrue);

    final hebrew = await worksOf(named('ben-yehuda'));
    expect(hebrew, hasLength(715));
    expect(hebrew.every((w) => w.language == 'he'), isTrue);
    expect(hebrew.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    final hEntry = named('ben-yehuda').entry(hebrew.first).info();
    expect(hEntry.licence.storeSafe, isTrue);

    final plain = importBenYehuda(
      'כותרת\n\t\n\n1\n\nשלום עולם\n\nשורה שנייה',
      PackInfo(
        id: 'pby-test',
        title: 'Test',
        language: 'he',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Test',
        source: 'Test',
      ),
    );
    final pack = Pack.open(plain.pack.build());
    expect(refsOf(pack), ['1', '2']);
    expect(pack.passageText(0), 'שלום עולם');
  });
  test('pointed works of Project Ben-Yehuda, checked against their digest', () async {
    final collection = named('ben-yehuda-pointed');
    final works = await worksOf(collection);
    expect(works, hasLength(392));
    for (final w in works) {
      expect(w.place, matches(RegExp(r'^txt/p\d+/m\d+\.txt\|[0-9a-f]{64}$')), reason: w.id);
      expect(w.edition, isNotNull, reason: w.id);
    }
    expect(collection.entry(works.first).info().licence.storeSafe, isTrue);
    expect(works.where((w) => w.author!.contains('Ravnicky')), hasLength(6));

    const text = 'כּוֹתֶרֶת\n\t\nשָׁלוֹם\n\n\n את הטקסט: https://benyehuda.org/read/1';
    final work = Work(
      'ben-yehuda-pointed.test\the\t1\tA\tT\tE\t'
      'txt/p1/m1.txt|${sha256.convert(utf8.encode(text))}',
    );
    Future<Pack> open(String body) async => Pack.open(
      (await collection.entry(work).build((uri, {range}) async {
        expect(uri.host, 'raw.githubusercontent.com');
        expect(uri.path, endsWith('/txt/p1/m1.txt'));
        return Uint8List.fromList(utf8.encode(body));
      })).pack.build(),
    );
    expect((await open(text)).passageText(0), 'שָׁלוֹם');
    await expectLater(open('$text '), throwsFormatException);
  });
  test('authors who died by 1925: a text for each longer work, one for the shorter ones', () async {
    final collection = named('ben-yehuda-classics');
    final works = await worksOf(collection);
    expect(works, hasLength(401));
    final mevaqqesh = works.singleWhere((w) => w.id == 'ben-yehuda-classics.pby-33347');
    expect(
      mevaqqesh.place,
      'p1460/m33347|7e8747f50e8597e660264cf9083dca6576a51a4566a355d131336b0bccaeb608',
    );
    expect(collection.entry(mevaqqesh).info().licence.storeSafe, isTrue);
    final taken = {
      for (final id in ['ben-yehuda', 'ben-yehuda-pointed'])
        for (final w in await worksOf(named(id))) w.id.split('.').last,
    };
    final paths = [for (final w in works) ...w.place.split('|').first.split(',')];
    expect(paths, hasLength(1282));
    expect({...paths}, hasLength(1282));
    expect(paths.where((p) => taken.contains('pby-${p.split('/m').last}')), isEmpty);
    for (final w in works) {
      expect(w.place, matches(RegExp(r'^p\d+/m\d+(,p\d+/m\d+)*\|[0-9a-f]{64}$')), reason: w.id);
    }

    const texts = {
      // The sign at the beginning of a file is not part of the text.
      'm1':
          '\uFEFFשִׁיר\n\t\nאחת1 שתים\n\n\n שלש\n\n\n\n\n\nהערה &nbsp;↩︎\n\n\n\n'
          'את הטקסט: https://benyehuda.org/read/1',
      'm2': 'מכתב\n\t\nארבע\n\n\n את הטקסט: https://benyehuda.org/read/2',
    };
    final digest = sha256.convert(utf8.encode(texts.values.join().substring(1)));
    Future<Pack> open(String digest) async => Pack.open(
      (await collection
              .entry(Work('ben-yehuda-classics.a\the\t1\tA\tPoems\tE\tp1/m1,p2/m2|$digest'))
              .build((uri, {range}) async {
                expect(uri.path, contains('/public_domain_dump/'));
                return Uint8List.fromList(
                  utf8.encode(texts[uri.pathSegments.last.replaceAll('.txt', '')]!),
                );
              }))
          .pack
          .build(),
    );
    final pack = await open('$digest');
    expect(refsOf(pack), ['1.1', '1.2', '2.1']);
    expect(pack.passageText(2), 'ארבע');
    expect([
      for (final a in pack.annotations) (a.type, a.start, a.data['text']),
    ], unorderedEquals([('head', 0, 'שִׁיר'), ('note', 1, 'הערה'), ('head', 3, 'מכתב')]));
    await expectLater(open('0' * 64), throwsFormatException);
  });
  test('a note number between two words parts them', () {
    final pack = Pack.open(
      importBenYehuda(
        'שיר\n\t\nקבול1בארמון על־2העיר\n\n\n\n\n\nא &nbsp;↩︎\n\n\n\nב &nbsp;↩︎\n\n\n\nסוף',
        named('ben-yehuda-pointed').entry(at('', language: 'he')).info(),
      ).pack.build(),
    );
    expect(pack.passageText(0), 'קבול בארמון על־העיר');
  });
  test('notes of Project Ben-Yehuda stand at their words', () {
    final result = importBenYehuda(
      'שִׁיר1\n\t\n\n\n\nאָמַר2 לוֹ בִּשְׁנַת 1902.\n\n\nעֲקִיבָא 4\nנִחַמְתָּנוּ\n\n\n* * *\n\n\n'
      'סוֹף\n\n\n\n\n\n\nשם&nbsp;השיר &nbsp;↩︎\n\n\n\nרבי\nעקיבא &nbsp;↩︎\n\n\n\n'
      'אבוד &nbsp;↩︎\n\n\n\nשני &nbsp;↩︎\n\n\n\nאת הטקסט https://benyehuda.org/read/1\n',
      PackInfo(
        id: 'pby-notes',
        title: 'Test',
        language: 'he',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Test',
        source: 'Test',
      ),
    );
    final pack = Pack.open(result.pack.build());
    expect(
      [for (var p = 0; p < pack.passageCount; p++) pack.passageText(p)],
      ['אָמַר לוֹ בִּשְׁנַת 1902.', 'עֲקִיבָא נִחַמְתָּנוּ', 'סוֹף'],
    );
    expect(
      [
        for (var p = 0; p < pack.passageCount; p++)
          for (final a in pack.annotationsOf(p)) (p, a.start, a.data['n'], a.data['text']),
      ],
      [(0, 0, '1', 'שם השיר'), (0, 1, '2', 'רבי עקיבא'), (1, 5, '4', 'שני'), (2, 7, '3', 'אבוד')],
    );
    expect(result.warnings, {
      'part without words left out': 1,
      'note whose place in the text is not found': 1,
    });
  });
  test('additional Greek NT editions and Sefaria Hebrew collections', () async {
    final greek = await worksOf(named('greek-nt-editions'));
    expect(greek, hasLength(135));
    expect(greek.every((w) => w.language == 'grc'), isTrue);
    expect(greek.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(greek.any((w) => w.id == 'greek-nt-editions.westcott-hort.matthew'), isTrue);
    expect(named('greek-nt-editions').entry(greek.first).info().licence.storeSafe, isTrue);
    final ge = importGreekEdition(
      '1:1 [ΤΟ ΚΑΤΑ ΜΑΤΘΑΙΟΝ]\n\n βιβλος γενεσεως\n ιησου χριστου\n1:2 [ο ιησους] αβρααμ\n',
      PackInfo(
        id: 'gnt-test',
        title: 'Test',
        language: 'grc',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Test',
        source: 'Test',
      ),
    );
    final gp = Pack.open(ge.pack.build());
    expect(refsOf(gp), ['1.1', '1.2']);
    expect(gp.passageText(0), 'βιβλος γενεσεως ιησου χριστου');
    expect(gp.passageText(1), '[ο ιησους] αβρααμ');

    final tosefta = await worksOf(named('tosefta'));
    expect(tosefta, hasLength(33));
    expect(tosefta.every((w) => w.language == 'he'), isTrue);
    expect(tosefta.every((w) => w.licence == 'CC-BY-4.0'), isTrue);
    expect(named('tosefta').entry(tosefta.first).info().licence.storeSafe, isTrue);
    final classics = await worksOf(named('sefaria-classics'));
    expect(classics, hasLength(9));
    expect(classics.map((w) => w.id), isNot(contains('sefaria-classics.eight-chapters')));
    expect(classics.every((w) => w.language == 'he'), isTrue);
    expect(classics.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(named('sefaria-classics').entry(classics.first).info().licence.storeSafe, isTrue);
    final dict = importSefaria(
      '{"text":{"Introduction":["פתיחה"],"Chapter":["דבר"]}}',
      PackInfo(
        id: 'sef-test',
        title: 'Test',
        language: 'he',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Test',
        source: 'Test',
      ),
    );
    final dp = Pack.open(dict.pack.build());
    expect(refsOf(dp), ['Introduction.1', 'Chapter.1']);
    expect(dp.passageText(0), 'פתיחה');
  });
  test('Midrash and minor tractates collections are complete and store-safe', () async {
    final midrash = await worksOf(named('midrash'));
    expect(midrash, hasLength(21));
    expect(midrash.every((w) => w.language == 'he'), isTrue);
    final pesikta = midrash.firstWhere((w) => w.id == 'midrash.pesikta-derav-kahana');
    expect(named('midrash').entry(pesikta).info().licence.id, 'CC-BY-4.0');
    expect(named('midrash').entry(pesikta).info().licence.storeSafe, isTrue);
    final bereshit = midrash.firstWhere((w) => w.id == 'midrash.bereshit-rabbah');
    expect(named('midrash').entry(bereshit).info().licence.id, 'LicenseRef-Public-Domain');
    final minor = await worksOf(named('minor-tractates'));
    expect(minor, hasLength(13));
    expect(minor.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(minor.any((w) => w.id == 'minor-tractates.soferim'), isTrue);
    expect(named('minor-tractates').entry(minor.first).info().licence.storeSafe, isTrue);
  });
  test('Hadith collection mirrors nine unvocalized Arabic books under ODbL', () async {
    final hadith = await worksOf(named('hadith'));
    expect(hadith, hasLength(9));
    expect(hadith.every((w) => w.language == 'ar'), isTrue);
    expect(hadith.every((w) => w.licence == 'LicenseRef-ODbL-1.0'), isTrue);
    expect(hadith.any((w) => w.id == 'hadith.bukhari.sahih'), isTrue);
    expect(named('hadith').entry(hadith.first).info().licence.storeSafe, isFalse);
    final r = importHadith(
      '"1"," حدثنا الحميدي قال حدثنا سفيان "\n"2","قال رسول الله إنما الأعمال بالنيات"\n',
      PackInfo(
        id: 'hadith-test',
        title: 'Test',
        language: 'ar',
        licence: Licence.parse('LicenseRef-ODbL-1.0'),
        attribution: 'Test',
        source: 'Test',
      ),
    );
    final pack = Pack.open(r.pack.build());
    expect(refsOf(pack), ['1', '2']);
    expect(pack.passageText(0), 'حدثنا الحميدي قال حدثنا سفيان');
  });

  test('single books of the Bible are cited as in whole Bibles', () async {
    final byzantine = (await worksOf(named('byzantine-nt')))[1];
    final editions = await worksOf(named('greek-nt-editions'));
    final latin = [
      for (final w in await worksOf(named('vetera-novis')))
        if (w.author == 'Sacred Scripture') w,
    ];
    expect(editions.map((w) => w.book).toSet(), hasLength(27));
    expect(latin.map((w) => w.book).toSet(), hasLength(73));
    expect([
      for (final w in [...editions, ...latin])
        if (w.references != 'bible') w.id,
    ], isEmpty);

    Future<Pack> made(String collection, Work work, String source) async {
      final entry = named(collection).entry(work);
      expect(entry.info().references, 'bible');
      return Pack.open((await entry.build((_, {range}) async => utf8.encode(source))).pack.build());
    }

    final mark = await made(
      'byzantine-nt',
      byzantine,
      '<TEI><text><body><div type="book" n="B02">'
          '<div type="chapter" n="B02K1"><ab n="B02K1V1"><w>αρχη</w></ab><ab n="B02K1V2"><w>ως</w></ab></div>'
          '<div type="chapter" n="B02K2"><ab n="B02K2V1"><w>και</w></ab></div>'
          '</div></body></text></TEI>',
    );
    expect(refsOf(mark), ['MRK.1.1', 'MRK.1.2', 'MRK.2.1']);

    final jude = editions.firstWhere((w) => w.book == 'JUD');
    expect(refsOf(await made('greek-nt-editions', jude, '1:1 ιουδας\n1:2 ελεος')), [
      'JUD.1.1',
      'JUD.1.2',
    ]);

    // A title before the first verse is part of it.
    final song = await made(
      'vetera-novis',
      latin.firstWhere((w) => w.book == 'SNG'),
      '<TEI><text><body><div type="chapter" n="0"><head>Caput 1</head>'
          '<div type="edition"><p><hi rend="italic">Sponsa.</hi> <milestone unit="verse" n="1:1"/>Osculetur me. '
          '<milestone unit="verse" n="1:2"/>Fragrantia.</p></div></div></body></text></TEI>',
    );
    expect(song.info.numbering, 'vul');
    expect(refsOf(song).where((r) => !r.contains('head')), ['SNG.1.1', 'SNG.1.2']);
    expect(song.passageText(song.find('SNG.1.1').single), 'Sponsa. Osculetur me.');
  });

  test('Greek Brenton is a separate public-domain edition', () async {
    final greek = (await findEntry('lxx-brenton'))!.info();
    final english = (await findEntry('brenton'))!.info();
    expect(greek.language, 'grc');
    expect(english.language, 'en');
    expect(greek.source, 'https://ebible.org/details.php?id=grcbrent');
    expect(greek.licence.id, 'LicenseRef-Public-Domain');
    expect(greek.numbering, english.numbering);
  });

  test('the works that dictionaries cite can be downloaded', () async {
    Future<List<String>> ids(String work, [String language = 'grc']) async => [
      for (final e in await editionsOf(work, language)) e.info().id,
    ];
    final iliad = await ids('tlg0012.tlg001');
    expect(iliad.first, 'tlg0012.tlg001.perseus-grc2');
    expect(iliad, contains('glaux.0012-001'));
    // Aristotle is cited by lines, which this edition has.
    expect((await ids('tlg0086.tlg025')).first, 'tlg0086.tlg025.reader-grc');
    // Translations come after all editions.
    final republic = await ids('tlg0059.tlg030');
    expect(republic.last, contains('eng'));
    expect(republic.indexWhere((i) => i.contains('eng')), greaterThan(1));
    expect(await ids('phi0690.phi003', 'la'), contains('phi0690.phi003.perseus-lat2'));
    expect(await ids('phi1348.phi011', 'la'), contains('phi1348.abo011.perseus-lat2'));
    expect(await ids('tlg0031.tlg004'), ['sblgnt']);
    expect(await ids('tlg0527.tlg001'), ['lxx-brenton', 'lxx-swete']);
    expect(await ids('tlg0031.tlg004', 'la'), ['vulgata']);
    expect(await ids('tlg4083.tlg001'), isEmpty);
  });

  test('collectionsOf maps installed packs to their named collections', () async {
    final platoWork = (await worksOf(named('plato'))).first;
    final aristotleWork = (await worksOf(named('aristotle'))).first;
    final platoInfo = named('plato').entry(platoWork).info();
    final aristotleInfo = named('aristotle').entry(aristotleWork).info();
    final standalone = PackInfo(
      id: 'user-note',
      title: 'User Note',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'user',
      source: 'local',
    );
    final map = await collectionsOf([platoInfo, aristotleInfo, standalone]);
    expect(map[platoInfo.id]?.id, 'plato');
    expect(map[aristotleInfo.id]?.id, 'aristotle');
    expect(map.containsKey('user-note'), isFalse);
    expect((await collectionOf(platoInfo))?.id, 'plato');
    expect(await collectionOf(standalone), isNull);
  });
}
