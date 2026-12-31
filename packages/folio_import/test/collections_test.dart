import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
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
  test('private Quran files are checked and stay outside corpus downloads', () {
    for (final id in ['quran', 'bubenheim']) {
      expect(localQuranSource(id)?.path, endsWith('/quran.json'));
      expect(catalogue.singleWhere((e) => e.info().id == id).info().licence.openCorpus, isFalse);
      expect(() => importLocalQuran(id, utf8.encode('[]')), throwsFormatException);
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
      ('hq-arabic', 128),
      ('hq-hebrew', 14),
      ('arabic-vocalized', 45),
      ('tafsir', 70),
      ('quran-studies', 50),
    ]) {
      final collection = named(name);
      final works = await worksOf(collection);
      expect(works, hasLength(count));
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
      {for (final a in pack.annotations) a.data['n'] ?? a.type: pack.token(a.start)['text']},
      {'2a': 'ΕΥΘ', 'note': 'γε', '2b': 'φῄς'},
    );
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
    expect(law, hasLength(184));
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
    final comments = commentariesOn(mishnah);
    expect(comments, hasLength(18));
    final avot = comments.singleWhere((e) => e.info().id == 'mishnah-commentaries.gra-on-avot');
    final gra = await avot.build((uri, {range}) async => utf8.encode('{"text":[[["משה","קבל"]]]}'));
    final pack = Pack.open(gra.pack.build());
    final jerusalem = commentariesOn(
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
        ])
          '$who.bava-batra',
      ]);
      expect(on('megillah'), [
        for (final who in ['rashi', 'tosafot', 'chananel', 'ramban', 'ritva']) '$who.megillah',
        'rid.megillah-first-recension',
        'rid.megillah-second-recension',
        'agadot.megillah',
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
      expect(publicDomain, hasLength(520));
      expect(publicDomain.any((w) => w.id == 'public-domain.cusanus-opera-1514'), isTrue);
      expect(publicDomain.any((w) => w.id == 'public-domain.bkv-ambr-virg-bkv'), isTrue);
      expect(publicDomain.any((w) => w.id == 'public-domain.bkv-gegen-die-heiden-bkv'), isFalse);
      expect(
        publicDomain.any(
          (w) => w.id == 'public-domain.bkv-einleitung-die-griechische-markusliturgie',
        ),
        isTrue,
      );
      expect(
        publicDomain.any((w) => w.id == 'public-domain.bkv-die-griechische-markusliturgie-bkv'),
        isFalse,
      );
      final scta = await worksOf(named('scta'));
      expect(scta, hasLength(222));
      expect(scta.any((w) => w.id == 'scta.summahalensis'), isTrue);
      expect(scta.any((w) => w.id == 'scta.x53goz'), isTrue);
      expect(scta.any((w) => w.id == 'scta.guqs8x'), isFalse);
      expect(scta.any((w) => w.id == 'scta.glossaordinaria'), isTrue);
      expect(scta.any((w) => w.id == 'scta.ud1xh4.de'), isTrue);
      expect(named('scta').entry(scta.first).info().licence.id, 'CC-BY-NC-SA-4.0');
      expect(
        named('scta').entry(scta.singleWhere((w) => w.id == 'scta.da-3')).info().licence.id,
        'CC-BY-SA-4.0',
      );
      expect(
        named('bonaventure').entry(bonaventure.first).info().licence.id,
        'LicenseRef-Public-Domain',
      );
    },
  );
  test('CAMENA is Tier B and reads ISO-8859-1 TEI.2', () async {
    final collection = named('camena');
    final works = await worksOf(collection);
    expect(works, hasLength(1508));
    final work = works.firstWhere((w) => w.id == 'camena.cera-acidalius-epistolae');
    expect(work.language, 'la');
    expect(collection.entry(work).info().licence.id, 'CC-BY-SA-4.0');
    expect(collection.entry(work).info().licence.storeSafe, isFalse);
    expect(work.group, 'CERA');
    final sample = latin1.encode(
      "<?xml version='1.0' encoding='ISO-8859-1'?>\n"
      "<TEI.2><teiHeader><fileDesc><titleStmt><title>Carmina</title></titleStmt>"
      "</fileDesc></teiHeader><text><body><div><head>I</head><p>caf\xe9</p>"
      "</div></body></text></TEI.2>",
    );
    Uri? asked;
    final result = await collection.entry(work).build((uri, {range}) async {
      asked = uri;
      return sample;
    });
    expect(asked.toString(), contains('huggingface.co/datasets/cstr/crispfolio-sources'));
    final pack = Pack.open(result.pack.build());
    expect(pack.passageText(0), contains('café'));
  });

  test('Inscriptions of Aphrodisias is Tier A and reads its EpiDoc ZIP', () async {
    final collection = named('aphrodisias');
    final works = await worksOf(collection);
    expect(works, hasLength(1));
    final work = works.single;
    expect(work.id, 'aphrodisias.inscriptions');
    expect(collection.entry(work).info().licence.id, 'CC-BY-4.0');
    expect(collection.entry(work).info().licence.storeSafe, isTrue);
    final archive = Archive();
    archive.addFile(
      ArchiveFile.string(
        'iAph010001.xml',
        "<?xml version='1.0' encoding='UTF-8'?><TEI.2 id='iAph010001'>"
            "<teiHeader><fileDesc><titleStmt><title>Boundary marker</title></titleStmt>"
            "</fileDesc></teiHeader><text><body>"
            "<div type='description' n='date'><p><date>Roman</date></p></div>"
            "<div type='edition' lang='grc'><ab><w>λόγος</w></ab></div>"
            "</body></text></TEI.2>",
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        'iAph150364.xml',
        "<?xml version='1.0' encoding='UTF-8'?><TEI.2 id='iAph150364'>"
            "<teiHeader><fileDesc><titleStmt><title>Epitaph</title></titleStmt>"
            "</fileDesc></teiHeader><text><body>"
            "<div type='edition' lang='grc'><ab><w>μνῆμα</w></ab></div>"
            "</body></text></TEI.2>",
      ),
    );
    final zip = Uint8List.fromList(ZipEncoder().encode(archive));
    final result = await collection.entry(work).build((uri, {range}) async => zip);
    final pack = Pack.open(result.pack.build());
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['1.1', '15.364']);
    expect(pack.passageText(0), 'λόγος');
    expect(pack.passageText(1), 'μνῆμα');
  });

  test('Index Thomisticus Treebank is Tier B and reads UD Latin', () async {
    final collection = named('ittb');
    final works = await worksOf(collection);
    expect(works, hasLength(3));
    final work = works.firstWhere((w) => w.id == 'ittb.ud-dev');
    expect(collection.entry(work).info().licence.id, 'CC-BY-NC-SA-3.0');
    expect(collection.entry(work).info().licence.storeSafe, isFalse);
    final sample =
        '# sent_id = dev-s1\n'
        '# text = quod sit\n'
        '1\tquod\tqui\tPRON\tF1\tCase=Nom|Number=Sing\t2\tnsubj\t_\t_\n'
        '2\tsit\tsum\tAUX\tN3\tMood=Sub|Number=Sing\t0\troot\t_\t_\n'
        '\n';
    Uri? asked;
    final result = await collection.entry(work).build((uri, {range}) async {
      asked = uri;
      return utf8.encode(sample);
    });
    expect(asked.toString(), contains('huggingface.co/datasets/cstr/crispfolio-sources'));
    final pack = Pack.open(result.pack.build());
    expect(pack.refs[0], 'ittb.dev-s1');
    expect(pack.passageText(0), 'quod sit');
    expect(pack.token(0)['text'], 'quod');
    expect(pack.token(0)['lemma'], 'qui');
    expect(pack.token(0)['morph'], 'Case=Nom|Number=Sing');
  });

  test('Universal Dependencies Latin and Greek treebanks are Tier B', () async {
    final collection = named('ud');
    final works = await worksOf(collection);
    expect(works, hasLength(7));
    final latin = works.firstWhere((w) => w.id == 'ud.latin-perseus');
    final llct = works.firstWhere((w) => w.id == 'ud.latin-llct');
    expect(collection.entry(latin).info().licence.id, 'CC-BY-NC-SA-2.5');
    expect(collection.entry(latin).info().licence.storeSafe, isFalse);
    expect(collection.entry(llct).info().licence.id, 'CC-BY-SA-4.0');
    final sample =
        '# sent_id = train-s1\n'
        '# text = arma virumque\n'
        '1\tarma\tarma\tNOUN\tF1\tCase=Nom|Number=Plur\t2\tnsubj\t_\t_\n'
        '2\tvirumque\tvir\tNOUN\tF1\tCase=Acc|Number=Sing\t0\troot\t_\t_\n'
        '\n';
    final result = await collection.entry(latin).build((uri, {range}) async {
      expect(
        uri.pathSegments.last,
        anyOf('la_perseus-ud-train.conllu', 'la_perseus-ud-test.conllu'),
      );
      return utf8.encode(sample);
    });
    final pack = Pack.open(result.pack.build());
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['train.1', 'test.1']);
    expect(pack.token(0)['lemma'], 'arma');
  });

  test('Classical history translations are public domain and complete', () async {
    final collection = named('classical-history');
    final works = await worksOf(collection);
    expect(works, hasLength(150));
    final josephus = works.firstWhere((w) => w.id == 'classical-history.pg2848');
    final livy = works.firstWhere((w) => w.id == 'classical-history.pg10907');
    expect(collection.entry(josephus).info().licence.id, 'LicenseRef-Public-Domain');
    expect(collection.entry(josephus).info().licence.storeSafe, isTrue);
    expect(collection.entry(livy).info().translator, contains('Edmonds'));
    expect(josephus.place, contains('authors/flavius-josephus/'));
  });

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
  test(
    'German thought collection holds its 797 works across PG, DTA, BBAW, Wikisource and Schleiermacher OCR',
    () async {
      final collection = named('german-thought');
      final works = await worksOf(collection);
      expect(works, hasLength(797));
      expect(
        works.map((w) => w.id),
        containsAll([
          'german-thought.pg43821',
          'german-thought.pg6342',
          'german-thought.pg6343',
          'german-thought.pg48210',
          'german-thought.pg47861',
          'german-thought.pg55925',
          'german-thought.pg49543',
          'german-thought.pg56182',
          'german-thought.dta-kant-naturgeschichte-1755',
          'german-thought.dta-kant-paedagogik-1803',
          'german-thought.dta-schleiermacher-hermeneutik-1838',
          'german-thought.dta-bogatzky-gueldenes-1739',
          'german-thought.dta-jung-lebensgeschichte-1835',
          'german-thought.dta-feuerbach-christentum-1841',
          'german-thought.dta-wolff-voelckerrecht-1754',
          'german-thought.dta-moritz-nachahmung-1788',
          'german-thought.dta-lavater-fragmente01-1775',
          'german-thought.dta-swedenborg-schriften01-1776',
          'german-thought.dta-simmel-george-1898',
          'german-thought.dta-luther-enchiridion-1524',
          'german-thought.dta-fessler-eleusinien01-1802',
          'german-thought.dta-nietzsche-zarathustra01-1883',
          'german-thought.dta-vischer-aesthetik01-1846',
          'german-thought.dta-humboldt-kosmos01-1845',
          'german-thought.dta-fichte-wissenschaftslehre-1794',
          'german-thought.dta-hegel-phaenomenologie-1807',
          'german-thought.dta-herder-geschichte01-1784',
          'german-thought.dta-schiller-erziehung01-1795',
          'german-thought.dta-kant-rvernunft-1781',
          'german-thought.dta-nietzsche-homer-1869',
          'german-thought.dta-spener-bedencken01-1700',
          'german-thought.dta-luther-thesen-1557',
          'german-thought.dta-luther-betbuechlein-1604',
          'german-thought.dta-loehe-predigt-1873',
          'german-thought.dta-santa-judas02-1689',
          'german-thought.dta-goethe-divan-1819',
          'german-thought.dta-heine-lieder-1827',
          'german-thought.dta-droste-gedichte-1844',
          'german-thought.dta-moerike-gedichte-1838',
          'german-thought.dta-fleming-poemata-1642',
          'german-thought.dta-rueckert-brahmane01-1836',
          'german-thought.dta-arnim-wunderhorn01-1806',
          'german-thought.pg47406',
          'german-thought.dta-pufendorf-einleitung-1691',
          'german-thought.dta-dannhauer-catechismus04-1653',
          'german-thought.dta-bullinger-haussbuoch-1558',
          'german-thought.dta-luther-septembertestament-1522',
          'german-thought.dta-bengel-abriss01-1751',
          'german-thought.dta-benner-herrnhuterey01-1746',
          'german-thought.pg6889',
          'german-thought.pg9326',
          'german-thought.pg9950',
          'german-thought.pg15028',
          'german-thought.pg15070',
          'german-thought.pg27532',
          'german-thought.pg45163',
          'german-thought.pg46203',
          'german-thought.pg64440',
          'german-thought.pg65541',
          'german-thought.pg77042',
          'german-thought.pg75055',
          'german-thought.pg71601',
          'german-thought.pg76878',
          'german-thought.pg68262',
          'german-thought.pg68263',
          'german-thought.pg68258',
          'german-thought.schleiermacher-reden-ueber-die-religion-1799',
          'german-thought.schleiermacher-der-christliche-glaube-1821-01',
          'german-thought.schleiermacher-dialektik-1839',
          'german-thought.schleiermacher-die-christliche-sitte-1843',
          'german-thought.schleiermacher-der-christliche-glaube-1828-01',
          'german-thought.schleiermacher-der-christliche-glaube-1828-02',
          'german-thought.schleiermacher-der-christliche-glaube-1830-01',
          'german-thought.schleiermacher-der-christliche-glaube-1835-01',
          'german-thought.schleiermacher-der-christliche-glaube-1836-02',
          'german-thought.schleiermacher-der-christliche-glaube-1842-01',
          'german-thought.schleiermacher-der-christliche-glaube-1843-02',
          'german-thought.schleiermacher-der-christliche-glaube-1861',
          'german-thought.schleiermacher-der-christliche-glaube-1884-01',
          'german-thought.schleiermacher-der-christliche-glaube-1884-02',
          'german-thought.schleiermacher-der-christliche-glaube-1889-01',
          'german-thought.schleiermacher-der-christliche-glaube-1889-04',
          'german-thought.schleiermacher-der-christliche-glaube-1897',
          'german-thought.schleiermacher-dialektik-1903',
          'german-thought.bbaw-schleiermacher-aesthetik-1819-kollegheft',
          'german-thought.bbaw-schleiermacher-ethik-1805-boeckh',
          'german-thought.bbaw-schleiermacher-praktische-theologie-1821-klamroth',
          'german-thought.bbaw-schleiermacher-christliche-sittenlehre-1822-beerbaum',
          'german-thought.bbaw-schleiermacher-christliche-sitte-jonas',
          'german-thought.bbaw-schleiermacher-tageskalender-1808',
          'german-thought.bbaw-schleiermacher-tageskalender-1817-reisebericht',
          'german-thought.bbaw-schleiermacher-tageskalender-1834',
          'german-thought.pg69172',
          'german-thought.pg71354',
          'german-thought.pg71355',
          'german-thought.pg68402',
          'german-thought.pg68403',
          'german-thought.pg61584',
          'german-thought.pg69320',
          'german-thought.pg77678',
          'german-thought.pg77679',
          'german-thought.pg62772',
          'german-thought.pg68400',
          'german-thought.pg60306',
          'german-thought.pg64698',
          'german-thought.pg77152',
          'german-thought.pg79821',
          'german-thought.pg78886',
          'german-thought.pg79067',
          'german-thought.pg77226',
          'german-thought.pg62131',
          'german-thought.pg70687',
          'german-thought.pg72163',
          'german-thought.pg73374',
          'german-thought.pg74299',
          'german-thought.pg75891',
          'german-thought.pg76335',
          'german-thought.pg79605',
          'german-thought.pg79837',
          'german-thought.pg67261',
          'german-thought.pg77700',
          'german-thought.pg75841',
          'german-thought.pg60062',
          'german-thought.pg60357',
          'german-thought.pg66573',
          'german-thought.pg63744',
          'german-thought.pg66501',
          'german-thought.pg58351',
          'german-thought.pg76558',
          'german-thought.pg79513',
          'german-thought.pg63800',
          'german-thought.pg63801',
          'german-thought.pg77888',
          'german-thought.pg68838',
          'german-thought.pg69894',
          'german-thought.pg64204',
          'german-thought.pg77701',
          'german-thought.pg77850',
          'german-thought.pg79254',
          'german-thought.pg78423',
          'german-thought.pg78739',
          'german-thought.pg45488',
          'german-thought.pg46307',
          'german-thought.pg67262',
          'german-thought.pg67289',
          'german-thought.pg67666',
          'german-thought.pg53428',
          'german-thought.pg54127',
          'german-thought.pg57952',
          'german-thought.pg59493',
          'german-thought.pg79332',
          'german-thought.pg79333',
          'german-thought.pg79334',
          'german-thought.pg76196',
          'german-thought.pg76968',
          'german-thought.pg74123',
          'german-thought.pg70845',
          'german-thought.pg76423',
          'german-thought.pg30762',
          'german-thought.pg24017',
          'german-thought.pg55559',
          'german-thought.pg35939',
          'german-thought.pg79972',
          'german-thought.pg21801',
          'german-thought.pg12012',
          'german-thought.pg46308',
          'german-thought.pg25048',
          'german-thought.pg50691',
          'german-thought.pg53483',
          'german-thought.pg49085',
          'german-thought.pg23396',
          'german-thought.pg64327',
          'german-thought.pg39816',
          'german-thought.pg78140',
          'german-thought.pg50081',
          'german-thought.pg6110',
          'german-thought.pg59838',
          'german-thought.pg20613',
          'german-thought.pg10055',
          'german-thought.pg75352',
          'german-thought.pg40739',
          'german-thought.pg8298',
          'german-thought.pg8375',
          'german-thought.pg40920',
          'german-thought.pg59547',
          'german-thought.pg26949',
          'german-thought.pg35636',
          'german-thought.pg7202',
          'german-thought.pg60360',
          'german-thought.pg55014',
          'german-thought.pg48765',
          'german-thought.pg44575',
          'german-thought.pg60879',
          'german-thought.pg39441',
          'german-thought.pg77203',
          'german-thought.dta-pufendorf-einleitung-1682',
          'german-thought.dta-leibniz-sprache-1717',
          'german-thought.dta-treviranus-biologie01-1802',
          'german-thought.dta-zeiller-centuria01-1658',
          'german-thought.dta-bucer-dialogus-1521',
          'german-thought.dta-thomasius-ernsthaffte01-1723',
          'german-thought.pg18255',
          'german-thought.pg51359',
          'german-thought.pg6728',
          'german-thought.pg49428',
          'german-thought.pg51119',
          'german-thought.pg45191',
          'german-thought.dta-lambert-organon02-1764',
          'german-thought.dta-hesshus-bekendtnus-1578',
          'german-thought.dta-kirchner-histori-1591',
          'german-thought.dta-magirus-widerlegung-1580',
          'german-thought.dta-sattler-auslegung-1582',
          'german-thought.dta-haeckel-schoepfungsgeschichte-1868',
          'german-thought.dta-dilthey-poetik-1887',
          'german-thought.dta-schelling-kunst-1859',
          'german-thought.dta-schiller-naive01-1795',
          'german-thought.dta-tuckermann-predigt-1613',
          'german-thought.dta-tuckermann-leichpredigt-1621',
          'german-thought.dta-tuckermann-huldigungspredigt-1616',
          'german-thought.dta-luetkemann-vermaehlung-1652',
          'german-thought.dta-luetkemann-dunst-1647',
          'german-thought.dta-pahl-philosophen-1796',
          'german-thought.dta-tuckermann-predigt-1616',
          'german-thought.dta-tuckermann-predigt-1617',
          'german-thought.dta-heinroth-seelenzustaende-1847',
          'german-thought.dta-tuckermann-predigt-1622',
          'german-thought.dta-tuckermann-predigt-1619',
          'german-thought.dta-hasak-predigtkirche-1893',
          'german-thought.dta-hofmann-anzeigungen-1597',
          'german-thought.dta-moritz-erfahrungsseelenkunde01-1783',
          'german-thought.dta-moritz-erfahrungsseelenkunde0903-1792',
          'german-thought.dta-wsge-vampyr-1732',
          'german-thought.dta-schmidt-rockenphilosophia01-1705',
          'german-thought.dta-modestinus-unterredungen-1737',
          'german-thought.dta-tuckermann-antwort-1619',
          'german-thought.dta-schroeder-logik01-1890',
          'german-thought.dta-gall-untersuchungen-1791',
          'german-thought.dta-busoni-entwurf-1916',
          'german-thought.dta-dohm-erziehung-1910',
          'german-thought.dta-keppler-tertius-1610',
          'german-thought.dta-bremscheid-mann-1901',
          'german-thought.dta-zeller-turnkunst-1817',
          'german-thought.dta-braunschweig-kirchenordnung-1569',
          'german-thought.dta-fabricius-bericht-1711',
          'german-thought.dta-sonnemann-ablehnung-1709',
          'german-thought.dta-guenther-sendschreiben-1711',
          'german-thought.dta-niviandts-schwerd-1708',
          'german-thought.dta-braunschweig-kirchenordnung01-1709',
          'german-thought.dta-anonym-fuehrer-1921',
          'german-thought.dta-nn-schulgebete-1792',
          'german-thought.dta-wuerttemberg-landtsordnung-1552',
          'german-thought.dta-humboldt-aequinoktial01-1859',
          'german-thought.dta-feuerbach-recht-1801',
          'german-thought.dta-weber-besuch-1888',
          'german-thought.dta-marbach-refutatio-1583',
          'german-thought.dta-hug-familie-1896',
          'german-thought.dta-oest-kinder-1787',
          'german-thought.dta-nn-erklaerung-1586',
          'german-thought.dta-ideler-auswahl-1854',
          'german-thought.dta-marx-manifestws-1848',
          'german-thought.dta-marx-kapital01-1867',
          'german-thought.dta-egger-mutter-1914',
          'german-thought.dta-weber-wissenschaft-1919',
          'german-thought.dta-toennies-gemeinschaft-1887',
          'german-thought.dta-mendelssohn-aufklaeren-1784',
          'german-thought.dta-humboldt-grenzen-1851',
          'german-thought.dta-crosner-sermon-1531',
          'german-thought.dta-wundt-grundriss-1896',
          'german-thought.dta-herbart-psychologie01-1824',
          'german-thought.dta-natorp-sozialpaedagogik-1899',
          'german-thought.dta-freud-hysterie-1895',
          'german-thought.dta-becher-psychosophia-1683',
          'german-thought.bbaw-b01p01-text',
          'german-thought.bbaw-b01p05-trans',
          'german-thought.bbaw-b01p11-text',
          'german-thought.alter-heidelberger-liederhandschrift',
          'german-thought.codex-manesse-auswahl',
          'german-thought.codex-manesse-aufgeloeste-lettern',
        ]),
      );
      expect(
        works
            .where(
              (w) =>
                  !w.id.startsWith('german-thought.dta-') &&
                  !w.id.startsWith('german-thought.bbaw-'),
            )
            .every((w) => w.licence == 'LicenseRef-Public-Domain'),
        isTrue,
      );
      expect(works.where((w) => w.id.startsWith('german-thought.dta-')), hasLength(487));
      expect(
        works
            .where((w) => w.id.startsWith('german-thought.dta-'))
            .every(
              (w) => const {
                'CC-BY-SA-4.0',
                'CC-BY-SA-3.0',
                'CC-BY-SA-2.0',
                'CC-BY-4.0',
                'CC-BY-NC-3.0',
                'CC-BY-NC-SA-4.0',
                'CC0-1.0',
                'LicenseRef-Public-Domain',
              }.contains(w.licence),
            ),
        isTrue,
      );
      final naturgeschichte = works.singleWhere(
        (w) => w.id == 'german-thought.dta-kant-naturgeschichte-1755',
      );
      expect(naturgeschichte.licence, 'CC-BY-SA-4.0');
      expect(naturgeschichte.place.endsWith('.xml'), isTrue);
      expect(collection.entry(naturgeschichte).info().licence.id, 'CC-BY-SA-4.0');
      final paedagogik = works.singleWhere(
        (w) => w.id == 'german-thought.dta-kant-paedagogik-1803',
      );
      expect(paedagogik.licence, 'CC0-1.0');
      expect(paedagogik.place.endsWith('.xml'), isTrue);
      expect(collection.entry(paedagogik).info().licence.id, 'CC0-1.0');
      final simmel = works.singleWhere((w) => w.id == 'german-thought.dta-simmel-george-1898');
      expect(simmel.licence, 'CC-BY-4.0');
      expect(collection.entry(simmel).info().licence.id, 'CC-BY-4.0');
      final lutherEnchiridion = works.singleWhere(
        (w) => w.id == 'german-thought.dta-luther-enchiridion-1524',
      );
      expect(lutherEnchiridion.licence, 'CC0-1.0');
      final herzl = works.singleWhere((w) => w.id == 'german-thought.dta-herzl-judenstaat-1896');
      expect(herzl.licence, 'LicenseRef-Public-Domain');
      final schiller = works.singleWhere(
        (w) => w.id == 'german-thought.dta-schiller-erziehung01-1795',
      );
      expect(schiller.licence, 'CC-BY-SA-2.0');
      expect(collection.entry(schiller).info().licence.id, 'CC-BY-SA-2.0');
      final herder = works.singleWhere((w) => w.id == 'german-thought.dta-herder-gedanke-1767');
      expect(herder.licence, 'CC-BY-4.0');
      final nietzscheHomer = works.singleWhere(
        (w) => w.id == 'german-thought.dta-nietzsche-homer-1869',
      );
      expect(nietzscheHomer.licence, 'CC0-1.0');
      final lutherThesen = works.singleWhere(
        (w) => w.id == 'german-thought.dta-luther-thesen-1557',
      );
      expect(lutherThesen.licence, 'CC0-1.0');
      final lutherBetbuechlein = works.singleWhere(
        (w) => w.id == 'german-thought.dta-luther-betbuechlein-1604',
      );
      expect(lutherBetbuechlein.licence, 'CC-BY-SA-3.0');
      final lutherPassional = works.singleWhere(
        (w) => w.id == 'german-thought.dta-luther-passional-1521',
      );
      expect(lutherPassional.licence, 'CC-BY-SA-2.0');
      final loehe = works.singleWhere((w) => w.id == 'german-thought.dta-loehe-predigt-1873');
      expect(loehe.licence, 'CC0-1.0');
      final fontane = works.singleWhere((w) => w.id == 'german-thought.dta-fontane-helden-1850');
      expect(fontane.licence, 'CC-BY-4.0');
      final rilke = works.singleWhere((w) => w.id == 'german-thought.dta-rilke-advent-1898');
      expect(rilke.licence, 'CC0-1.0');
      final trakl = works.singleWhere((w) => w.id == 'german-thought.dta-trakl-gedichte-1913');
      expect(trakl.licence, 'CC0-1.0');
      final bullinger = works.singleWhere(
        (w) => w.id == 'german-thought.dta-bullinger-haussbuoch-1558',
      );
      expect(bullinger.licence, 'CC-BY-NC-3.0');
      expect(collection.entry(bullinger).info().licence.id, 'CC-BY-NC-3.0');
      final schopenhauer = works.singleWhere((w) => w.id == 'german-thought.pg47406');
      expect(schopenhauer.licence, 'LicenseRef-Public-Domain');
      final leibniz = works.singleWhere((w) => w.id == 'german-thought.dta-leibniz-sprache-1717');
      expect(leibniz.licence, 'CC-BY-NC-3.0');
      final nietzsche = works.singleWhere((w) => w.id == 'german-thought.pg7202');
      expect(nietzsche.licence, 'LicenseRef-Public-Domain');
      final fichte = works.singleWhere((w) => w.id == 'german-thought.pg18255');
      expect(fichte.licence, 'LicenseRef-Public-Domain');
      final haeckel = works.singleWhere(
        (w) => w.id == 'german-thought.dta-haeckel-schoepfungsgeschichte-1868',
      );
      expect(haeckel.licence, 'CC-BY-SA-4.0');
      expect(works.where((w) => w.id.startsWith('german-thought.bbaw-')), hasLength(56));
      final bbawKant = works.where((w) => w.id.startsWith('german-thought.bbaw-b01'));
      expect(bbawKant, hasLength(14));
      expect(bbawKant.every((w) => w.licence == 'CC-BY-NC-SA-4.0'), isTrue);
      final bbawSchleiermacher = works.where(
        (w) => w.id.startsWith('german-thought.bbaw-schleiermacher-'),
      );
      expect(bbawSchleiermacher, hasLength(42));
      expect(bbawSchleiermacher.every((w) => w.licence == 'CC-BY-SA-4.0'), isTrue);
      final bbawLatin = works.singleWhere((w) => w.id == 'german-thought.bbaw-b01p05-text');
      expect(bbawLatin.language, 'la');
      expect(bbawLatin.place.endsWith('.xml'), isTrue);
      expect(collection.entry(bbawLatin).info().licence.id, 'CC-BY-NC-SA-4.0');
      final bbawTranslation = works.singleWhere((w) => w.id == 'german-thought.bbaw-b01p05-trans');
      expect(bbawTranslation.language, 'de');
      expect(bbawTranslation.place.endsWith('.xml'), isTrue);
      final bbawAesthetik = works.singleWhere(
        (w) => w.id == 'german-thought.bbaw-schleiermacher-aesthetik-1819-kollegheft',
      );
      expect(bbawAesthetik.language, 'de');
      expect(bbawAesthetik.place.endsWith('.xml'), isTrue);
      expect(collection.entry(bbawAesthetik).info().licence.id, 'CC-BY-SA-4.0');
      final bbawCalendar = works.singleWhere(
        (w) => w.id == 'german-thought.bbaw-schleiermacher-tageskalender-1834',
      );
      expect(bbawCalendar.place.endsWith('.xml'), isTrue);
      expect(collection.entry(bbawCalendar).info().licence.id, 'CC-BY-SA-4.0');
      final cleanedGlaube = works.singleWhere(
        (w) => w.id == 'german-thought.schleiermacher-der-christliche-glaube-1884-01',
      );
      expect(cleanedGlaube.licence, 'LicenseRef-Public-Domain');
      expect(cleanedGlaube.place, contains('/schleiermacher-ocr-clean/'));
      final halpernDialektik = works.singleWhere(
        (w) => w.id == 'german-thought.schleiermacher-dialektik-1903',
      );
      expect(halpernDialektik.place, contains('/schleiermacher-ocr-clean/'));
      expect(works.where((w) => w.id.startsWith('german-thought.schleiermacher-')), hasLength(33));
      final mhg = works.singleWhere(
        (w) => w.id == 'german-thought.alter-heidelberger-liederhandschrift',
      );
      expect(mhg.language, 'gmh');
      expect(mhg.place, 'wikisource-de/alter-heidelberger-liederhandschrift.xml');
      expect(collection.entry(mhg).info().licence.id, 'LicenseRef-Public-Domain');
      final codex = works.singleWhere((w) => w.id == 'german-thought.codex-manesse-auswahl');
      expect(codex.language, 'gmh');
      expect(codex.place, 'wikisource-de/codex-manesse-auswahl.xml');
      final codexMore = works.singleWhere(
        (w) => w.id == 'german-thought.codex-manesse-aufgeloeste-lettern',
      );
      expect(codexMore.language, 'gmh');
      expect(codexMore.place, 'wikisource-de/codex-manesse-aufgeloeste-lettern.xml');
      expect(codexMore.licence, 'LicenseRef-Public-Domain');
    },
  );
  test('Early modern collection holds 3640 works across Project Gutenberg and EEBO-TCP', () async {
    final collection = named('early-modern-thought');
    final works = await worksOf(collection);
    expect(works, hasLength(3640));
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
        'early-modern-thought.eebo-a03590',
        'early-modern-thought.eebo-a12167',
        'early-modern-thought.eebo-a57966',
        'early-modern-thought.eebo-a54206',
        'early-modern-thought.eebo-a06502',
        'early-modern-thought.eebo-a48874',
        'early-modern-thought.eebo-a33338',
        'early-modern-thought.eebo-a81350',
        'early-modern-thought.eebo-a52682',
        'early-modern-thought.eebo-a13955',
        'early-modern-thought.pg131',
        'early-modern-thought.pg23772',
        'early-modern-thought.pg53346',
        'early-modern-thought.pg4723',
        'early-modern-thought.pg4705',
        'early-modern-thought.pg3800',
        'early-modern-thought.pg73957',
        'early-modern-thought.pg67363',
        'early-modern-thought.eebo-a14150',
        'early-modern-thought.eebo-a19571',
        'early-modern-thought.eebo-a91003',
        'early-modern-thought.eebo-b17467',
        'early-modern-thought.eebo-a64185',
        'early-modern-thought.eebo-a10878',
        'early-modern-thought.eebo-a49801',
        'early-modern-thought.eebo-a84357',
        'early-modern-thought.eebo-a05575',
        'early-modern-thought.eebo-a88989',
        'early-modern-thought.eebo-b09837',
        'early-modern-thought.eebo-a47642',
        'early-modern-thought.eebo-a11015',
        'early-modern-thought.eebo-a06467',
        'early-modern-thought.eebo-b28206',
        'early-modern-thought.eebo-a44524',
        'early-modern-thought.eebo-a44443',
        'early-modern-thought.eebo-a33748',
        'early-modern-thought.eebo-b28942',
        'early-modern-thought.eebo-a80581',
        'early-modern-thought.eebo-a44786',
        'early-modern-thought.eebo-a01203',
        'early-modern-thought.eebo-a16102',
        'early-modern-thought.eebo-b29161',
        'early-modern-thought.eebo-a01883',
        'early-modern-thought.eebo-a28173',
        'early-modern-thought.eebo-a06405',
        'early-modern-thought.eebo-a63067',
        'early-modern-thought.eebo-a50530',
        'early-modern-thought.eebo-a14258',
        'early-modern-thought.eebo-a05817',
        'early-modern-thought.eebo-a81085',
        'early-modern-thought.eebo-a35565',
        'early-modern-thought.eebo-a86498',
        'early-modern-thought.eebo-a42773',
        'early-modern-thought.eebo-b14216',
        'early-modern-thought.eebo-a13104',
        'early-modern-thought.eebo-b27421',
        'early-modern-thought.eebo-a68845',
        'early-modern-thought.eebo-a14347',
        'early-modern-thought.eebo-a81113',
        'early-modern-thought.eebo-a42781',
        'early-modern-thought.eebo-a30905',
        'early-modern-thought.eebo-a39847',
        'early-modern-thought.eebo-a76991',
        'early-modern-thought.eebo-b11412',
        'early-modern-thought.eebo-a07696',
        'early-modern-thought.eebo-a44563',
        'early-modern-thought.eebo-a47235',
        'early-modern-thought.eebo-a10971',
        'early-modern-thought.eebo-a94351',
        'early-modern-thought.eebo-a52074',
        'early-modern-thought.eebo-a81400',
        'early-modern-thought.eebo-a70256',
        'early-modern-thought.eebo-a14212',
        'early-modern-thought.eebo-a16537',
        'early-modern-thought.eebo-a65993',
        'early-modern-thought.eebo-a93117',
        'early-modern-thought.eebo-a44781',
        'early-modern-thought.eebo-a50491',
        'early-modern-thought.eebo-b13694',
        'early-modern-thought.eebo-b14200',
        'early-modern-thought.eebo-a46728',
        'early-modern-thought.eebo-b13906',
        'early-modern-thought.eebo-b14420',
        'early-modern-thought.eebo-a87884',
        'early-modern-thought.eebo-b13579',
        'early-modern-thought.eebo-a85867',
        'early-modern-thought.eebo-a19392',
        'early-modern-thought.eebo-a14265',
        'early-modern-thought.eebo-a49440',
        'early-modern-thought.eebo-a35714',
        'early-modern-thought.eebo-a65705',
        'early-modern-thought.eebo-a15514',
        'early-modern-thought.eebo-a08318',
        'early-modern-thought.eebo-a07722',
        'early-modern-thought.eebo-a53662',
        'early-modern-thought.eebo-a49577',
        'early-modern-thought.eebo-a26335',
        'early-modern-thought.eebo-a29187',
        'early-modern-thought.eebo-a09836',
        'early-modern-thought.eebo-a05371',
        'early-modern-thought.eebo-a18501',
        'early-modern-thought.eebo-a00909',
        'early-modern-thought.eebo-a16632',
        'early-modern-thought.eebo-a19758',
        'early-modern-thought.eebo-a28875',
        'early-modern-thought.eebo-a09859',
        'early-modern-thought.eebo-a69220',
        'early-modern-thought.eebo-a62395',
        'early-modern-thought.eebo-a35353',
        'early-modern-thought.eebo-a19569',
        'early-modern-thought.eebo-a17371',
        'early-modern-thought.eebo-b00772',
        'early-modern-thought.eebo-a43314',
        'early-modern-thought.eebo-a09215',
        'early-modern-thought.eebo-a21266',
        'early-modern-thought.eebo-b10079',
        'early-modern-thought.eebo-b22621',
        'early-modern-thought.eebo-b13601',
        'early-modern-thought.eebo-a41460',
        'early-modern-thought.eebo-a40356',
        'early-modern-thought.eebo-a18346',
        'early-modern-thought.eebo-a47207',
        'early-modern-thought.eebo-a26780',
        'early-modern-thought.eebo-b03902',
        'early-modern-thought.eebo-a49562',
        'early-modern-thought.eebo-a50537',
        'early-modern-thought.eebo-a75725',
        'early-modern-thought.eebo-a05259',
        'early-modern-thought.eebo-a44762',
        'early-modern-thought.eebo-a85295',
        'early-modern-thought.eebo-a46612',
        'early-modern-thought.eebo-a09195',
        'early-modern-thought.eebo-a03057',
        'early-modern-thought.eebo-a87560',
        'early-modern-thought.eebo-a14576',
        'early-modern-thought.eebo-a09000',
        'early-modern-thought.eebo-a09898',
        'early-modern-thought.eebo-a62729',
        'early-modern-thought.eebo-a63031',
        'early-modern-thought.eebo-a00049',
        'early-modern-thought.eebo-a33986',
        'early-modern-thought.eebo-a11474',
        'early-modern-thought.eebo-b17774',
        'early-modern-thought.eebo-a62912',
        'early-modern-thought.eebo-a29149',
        'early-modern-thought.eebo-a73871',
        'early-modern-thought.eebo-a54669',
        'early-modern-thought.eebo-a03171',
        'early-modern-thought.eebo-a04651',
        'early-modern-thought.eebo-a20823',
        'early-modern-thought.eebo-a70820',
        'early-modern-thought.eebo-a76198',
        'early-modern-thought.eebo-a02339',
        'early-modern-thought.eebo-a40288',
        'early-modern-thought.eebo-a09592',
        'early-modern-thought.eebo-a00381',
        'early-modern-thought.eebo-a41597',
        'early-modern-thought.eebo-a09061',
        'early-modern-thought.eebo-a02296',
        'early-modern-thought.eebo-a96371',
        'early-modern-thought.eebo-a00341',
        'early-modern-thought.eebo-b03484',
        'early-modern-thought.eebo-a09103',
        'early-modern-thought.eebo-a02315',
        'early-modern-thought.eebo-a00327',
        'early-modern-thought.eebo-b23614',
        'early-modern-thought.eebo-a50030',
        'early-modern-thought.eebo-a02294',
        'early-modern-thought.eebo-a00349',
        'early-modern-thought.eebo-a41626',
        'early-modern-thought.eebo-a50031',
        'early-modern-thought.eebo-a02299',
        'early-modern-thought.eebo-a00382',
        'early-modern-thought.eebo-a41600',
        'early-modern-thought.eebo-a91489',
        'early-modern-thought.eebo-a20957',
        'early-modern-thought.eebo-a59662',
        'early-modern-thought.eebo-a18226',
        'early-modern-thought.eebo-a41603',
        'early-modern-thought.eebo-a20939',
      ]),
    );
    final pg = works.where((w) => w.id.startsWith('early-modern-thought.pg'));
    expect(pg, hasLength(35));
    expect(pg.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    final eebo = works.where((w) => w.id.startsWith('early-modern-thought.eebo-'));
    expect(eebo, hasLength(3605));
    expect(eebo.every((w) => w.licence == 'CC0-1.0'), isTrue);
    expect(eebo.every((w) => w.place.endsWith('.xml')), isTrue);
    expect(collection.entry(works.first).info().licence.id, 'LicenseRef-Public-Domain');
    final hooker = works.singleWhere((w) => w.id == 'early-modern-thought.eebo-a03590');
    expect(hooker.language, 'en');
    expect(hooker.place.endsWith('.xml'), isTrue);
    expect(collection.entry(hooker).info().licence.id, 'CC0-1.0');
  });
  test('Biblical commentaries collection holds its 116 Project Gutenberg works', () async {
    final collection = named('christian-commentaries');
    final works = await worksOf(collection);
    expect(works, hasLength(116));
    expect(
      works.map((w) => w.id),
      containsAll([
        'christian-commentaries.pg39395',
        'christian-commentaries.pg42319',
        'christian-commentaries.pg33420',
        'christian-commentaries.pg39196',
        'christian-commentaries.pg44103',
        'christian-commentaries.pg32968',
        'christian-commentaries.pg32016',
        'christian-commentaries.pg40775',
        'christian-commentaries.pg44027',
        'christian-commentaries.pg42189',
        'christian-commentaries.pg25221',
        'christian-commentaries.pg16878',
        'christian-commentaries.pg24890',
        'christian-commentaries.pg4732',
        'christian-commentaries.pg46337',
        'christian-commentaries.pg37915',
        'christian-commentaries.pg48193',
        'christian-commentaries.pg28536',
        'christian-commentaries.pg9880',
        'christian-commentaries.pg39288',
        'christian-commentaries.pg36857',
        'christian-commentaries.pg49045',
        'christian-commentaries.pg39967',
        'christian-commentaries.pg43533',
        'christian-commentaries.pg1493',
        'christian-commentaries.pg1494',
        'christian-commentaries.pg75892',
        'christian-commentaries.pg26639',
        'christian-commentaries.pg37494',
        'christian-commentaries.pg7168',
        'christian-commentaries.pg7482',
      ]),
    );
    expect(works.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(works.every((w) => w.place.contains('/project-gutenberg/')), isTrue);
    expect(collection.entry(works.first).info().licence.id, 'LicenseRef-Public-Domain');
  });
  test('Christian sermons collection holds its 150 Project Gutenberg works', () async {
    final collection = named('christian-sermons');
    final works = await worksOf(collection);
    expect(works, hasLength(150));
    expect(
      works.map((w) => w.id),
      containsAll([
        'christian-sermons.pg7954',
        'christian-sermons.pg42657',
        'christian-sermons.pg9057',
        'christian-sermons.pg24256',
        'christian-sermons.pg10274',
        'christian-sermons.pg28464',
        'christian-sermons.pg73353',
        'christian-sermons.pg13204',
        'christian-sermons.pg3150',
        'christian-sermons.pg49112',
        'christian-sermons.pg24238',
        'christian-sermons.pg68976',
        'christian-sermons.pg1886',
        'christian-sermons.pg7042',
        'christian-sermons.pg54736',
        'christian-sermons.pg71140',
        'christian-sermons.pg69816',
        'christian-sermons.pg9393',
        'christian-sermons.pg16739',
        'christian-sermons.pg34743',
        'christian-sermons.pg56993',
        'christian-sermons.pg63763',
        'christian-sermons.pg21987',
        'christian-sermons.pg14139',
        'christian-sermons.pg21024',
        'christian-sermons.pg33024',
        'christian-sermons.pg77041',
        'christian-sermons.pg52465',
        'christian-sermons.pg60267',
        'christian-sermons.pg34573',
        'christian-sermons.pg38334',
        'christian-sermons.pg58812',
        'christian-sermons.pg17194',
        'christian-sermons.pg11580',
        'christian-sermons.pg16309',
        'christian-sermons.pg48370',
        'christian-sermons.pg1959',
        'christian-sermons.pg24373',
        'christian-sermons.pg49664',
        'christian-sermons.pg77103',
        'christian-sermons.pg33515',
        'christian-sermons.pg62223',
        'christian-sermons.pg57823',
        'christian-sermons.pg60038',
        'christian-sermons.pg14535',
        'christian-sermons.pg36926',
        'christian-sermons.pg22075',
        'christian-sermons.pg20430',
        'christian-sermons.pg20402',
        'christian-sermons.pg49427',
        'christian-sermons.pg33296',
        'christian-sermons.pg69453',
        'christian-sermons.pg34923',
        'christian-sermons.pg17122',
        'christian-sermons.pg31490',
        'christian-sermons.pg59991',
        'christian-sermons.pg28104',
        'christian-sermons.pg47109',
        'christian-sermons.pg60484',
        'christian-sermons.pg57397',
      ]),
    );
    expect(works.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(works.every((w) => w.place.contains('/project-gutenberg/')), isTrue);
    expect(collection.entry(works.first).info().licence.id, 'LicenseRef-Public-Domain');
  });
  test('Christian theology collection holds its 184 Project Gutenberg works', () async {
    final collection = named('christian-theology');
    final works = await worksOf(collection);
    expect(works, hasLength(184));
    expect(
      works.map((w) => w.id),
      containsAll([
        'christian-theology.pg46536',
        'christian-theology.pg52757',
        'christian-theology.pg31053',
        'christian-theology.pg34022',
        'christian-theology.pg73519',
        'christian-theology.pg28548',
        'christian-theology.pg1637',
        'christian-theology.pg989',
        'christian-theology.pg74236',
        'christian-theology.pg3743',
        'christian-theology.pg1722',
        'christian-theology.pg26726',
      ]),
    );
    expect(works.every((w) => w.licence == 'LicenseRef-Public-Domain'), isTrue);
    expect(works.every((w) => w.place.contains('/project-gutenberg/')), isTrue);
    expect(collection.entry(works.first).info().licence.id, 'LicenseRef-Public-Domain');
  });
  test('Philosophy Gutenberg collection holds its 30 public-domain works', () async {
    final collection = named('philosophy-gutenberg');
    final works = await worksOf(collection);
    expect(works, hasLength(30));
    expect(
      works.map((w) => w.id),
      containsAll([
        'philosophy-gutenberg.pg575',
        'philosophy-gutenberg.pg4543',
        'philosophy-gutenberg.pg10615',
        'philosophy-gutenberg.pg35420',
        'philosophy-gutenberg.pg64858',
        'philosophy-gutenberg.pg73877',
        'philosophy-gutenberg.pg52998',
      ]),
    );
    expect(collection.entry(works.first).info().licence.id, 'LicenseRef-Public-Domain');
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
    expect(greek, hasLength(268));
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
    for (final work in works) {
      final entry = collection.entry(work);
      expect(entry.info().licence.openCorpus, isTrue);
      expect(entry.info().licence.storeSafe, isFalse);
      if (!work.place.startsWith('authors/')) {
        expect(work.id, isNot(anyOf('scta.plaoulcommentary', 'scta.plaoulreportatio')));
        continue;
      }
      final [path, revision, digest] = work.place.split('|');
      expect(path, matches(RegExp(r'/(?:de|en|la)-tei\.xml$')));
      expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(digest, hasLength(64));
      expect(entry.info().licence.id, anyOf('CC-BY-NC-SA-4.0', 'CC-BY-SA-4.0'));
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

  test('priority TEI preserves the published revision and distribution tiers', () async {
    for (final id in ['medieval-tei', 'medieval-tei-research']) {
      final collection = named(id);
      final works = await worksOf(collection);
      final store = id == 'medieval-tei';
      expect(works, hasLength(store ? 13 : 49));
      for (final work in works) {
        final entry = collection.entry(work);
        expect(entry.info().licence.storeSafe, store);
        expect(entry.info().licence.openCorpus, isTrue);
        if (work.place.contains('|')) {
          final [path, revision, digest] = work.place.split('|');
          if (work.id.startsWith('medieval-tei.leipzig-')) {
            expect(revision, '31db3a44cca6cb67ec70dcf44bc4764a37eeac01');
          }
          expect(revision, matches(RegExp(r'^[0-9a-f]{40}$')));
          expect(digest, hasLength(64));
          expect(path, endsWith('-tei.xml'));
          expect(entry.info().licence.id, 'CC0-1.0');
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
    expect(safe, hasLength(241));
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
          '7440b7ea4558fa940815a134eae2671ed7df4e11/'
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
    expect(works, hasLength(400));
    final taken = {
      for (final id in ['ben-yehuda', 'ben-yehuda-pointed'])
        for (final w in await worksOf(named(id))) w.id.split('.').last,
    };
    final paths = [for (final w in works) ...w.place.split('|').first.split(',')];
    expect(paths, hasLength(1281));
    expect({...paths}, hasLength(1281));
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
    expect(classics, hasLength(10));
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
