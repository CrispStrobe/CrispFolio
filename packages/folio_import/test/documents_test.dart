import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info([String language = 'la']) => PackInfo(
  id: 't',
  title: 'T',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'A',
  source: 'S',
);

Pack open(ImportResult r) => Pack.open(r.pack.build());

List<String> lines(Pack p) => [
  for (var i = 0; i < p.passageCount; i++)
    '${p.refs[i]} ${p.passageText(i)}'
        '${[for (final a in p.annotationsOf(i))
          if (a.type == 'note') ' {${p.text(a.start, a.end)}: ${a.data['text']}}'].join()}',
];

Uint8List zip(Map<String, String> parts) {
  final archive = Archive();
  parts.forEach((name, content) => archive.addFile(ArchiveFile.string(name, content)));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  test('a Word document with headings, footnotes, changes and text boxes', () {
    const w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
    String p(String runs, [String style = '']) =>
        '<w:p><w:pPr>${style.isEmpty ? '' : '<w:pStyle w:val="$style"/>'}</w:pPr>$runs</w:p>';
    String t(String s) => '<w:r><w:t xml:space="preserve">$s</w:t></w:r>';
    final (make, about) = readDocx(
      zip({
        'word/document.xml':
            '<w:document $w><w:body>${p(t('Titel'), 'Titel')}${p(t('Eins'), 'berschrift1')}'
            '${p('${t('Homo ho')}${t('mini')}<w:r><w:footnoteReference w:id="2"/></w:r>'
            '<w:del><w:r><w:delText>weg</w:delText></w:r></w:del>'
            '<w:ins>${t(' lupus')}</w:ins><w:r><w:tab/></w:r>${t('est.')}')}'
            '${p(t('Zwei'), 'berschrift1')}'
            '<w:tbl><w:tr><w:tc>${p(t('Zelle'))}</w:tc></w:tr></w:tbl>'
            '${p('<w:r><w:pict>${p(t('Kasten'))}</w:pict></w:r>${t('Text')}')}'
            '</w:body></w:document>',
        'word/styles.xml':
            '<w:styles $w><w:style w:styleId="berschrift1"><w:name w:val="heading 1"/></w:style>'
            '<w:style w:styleId="Titel"><w:name w:val="Title"/></w:style></w:styles>',
        'word/footnotes.xml':
            '<w:footnotes $w><w:footnote w:type="separator" w:id="0">${p('')}</w:footnote>'
            '<w:footnote w:id="2">${p(t(' Plautus,  Asin. 495'))}</w:footnote></w:footnotes>',
        'docProps/core.xml':
            '<c xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>De homine</dc:title></c>',
      }),
    );
    expect(about, {'title': 'De homine'});
    expect(lines(open(make(info()))), [
      '0.head Titel',
      '1.head Eins',
      '1.1 Homo homini lupus est. {homini: Plautus, Asin. 495}',
      '2.head Zwei',
      '2.1 Zelle',
      '2.2 Text',
      '2.3 Kasten',
    ]);
    expect(() => readDocx(zip({'a': 'b'})), throwsFormatException);
    expect(() => readDocx(Uint8List.fromList([1, 2, 3])), throwsFormatException);
  });

  test('a web page: no menus, and links to notes become notes', () {
    final (make, about) = readHtml(
      '<!DOCTYPE html><html lang="de"><head><title>Seite</title>'
      '<meta name="Author" content="N. N."><style>p{}</style>'
      '<link rel="license" href="https://creativecommons.org/licenses/by/4.0/"></head>'
      '<body><nav>Menü</nav><h1>Kopf</h1><div>Lose <b>Wörter</b><p>Erster&nbsp;Satz'
      '<sup><a href="#n1">1</a></sup> hier.<p>Zweiter <a href="#x">Teil</a>'
      '</div><ol><li id="n1"><a href="#r">1.</a> Die Note ↩</li></ol><p id="x">Ende</p>'
      '<script>x</script></body></html>',
    );
    expect(about, {
      'title': 'Seite',
      'author': 'N. N.',
      'language': 'de',
      'licence': 'https://creativecommons.org/licenses/by/4.0/',
    });
    expect(lines(open(make(info('de')))), [
      'head Kopf',
      '1 Lose Wörter',
      '2 Erster Satz hier. {Satz: Die Note}',
      '3 Zweiter Teil',
      '4 Ende',
    ]);
  });

  test('an EPUB in the order in which it is read', () {
    final (make, about) = readEpub(
      zip({
        'mimetype': 'application/epub+zip',
        'META-INF/container.xml':
            '<container><rootfiles><rootfile full-path="OPS/book.opf"/></rootfiles></container>',
        'OPS/book.opf':
            '<package xmlns:dc="http://purl.org/dc/elements/1.1/"><metadata>'
            '<dc:title>Liber</dc:title><dc:creator>Auctor</dc:creator><dc:language>la</dc:language>'
            '</metadata><manifest><item id="b" href="text/b%20c.xhtml"/><item id="a" href="a.xhtml"/>'
            '<item id="n" href="n.xhtml" properties="nav"/></manifest>'
            '<spine><itemref idref="n"/><itemref idref="a"/><itemref idref="b"/></spine></package>',
        'OPS/a.xhtml': '<html><body><h2>I</h2><p>unum</p></body></html>',
        'OPS/text/b c.xhtml': '<html><body><h2>II</h2><p>duo</p><p>tria</p></body></html>',
        'OPS/n.xhtml': '<html><body><p>nihil</p></body></html>',
      }),
    );
    expect(about, {'title': 'Liber', 'author': 'Auctor', 'language': 'la'});
    expect(lines(open(make(info()))), ['1.head I', '1.1 unum', '2.head II', '2.1 duo', '2.2 tria']);
  });

  test('Markdown with a description, emphasis, links and footnotes', () {
    final (make, about) = readMarkdown(
      '---\ntitle: "De pace"\nlang: la\n---\n# I\n\nIn **principio** _erat_ [verbum](http://x)[^a]\n'
      'et *cetera*.\n\nEins\n====\n\n> non\n> multa\n\n- a_b_c\n- duo\n\n[^a]: Ioh 1,1\n    und mehr\n',
    );
    expect(about, {'title': 'De pace', 'language': 'la'});
    expect(lines(open(make(info()))), [
      '1.head I',
      '1.1 In principio erat verbum et cetera. {verbum: Ioh 1,1 und mehr}',
      '2.head Eins',
      '2.1 non multa',
      '2.2 a_b_c',
      '2.3 duo',
    ]);
  });

  test('tables, JSON lines and translation memories hold parallel texts', () {
    final table = readTable('ref;la;de;note\n1.1;"unum; ""duo""";eins;N\n1.2;tria\n\n');
    expect(table.languages, ['la', 'de']);
    expect(lines(open(table.of(0, info()))), ['1.1 unum; "duo" {duo": N}', '1.2 tria']);
    expect(lines(open(table.of(1, info('de')))), ['1.1 eins']);

    final plain = readTable('text\tde\nunum\teins', language: 'la');
    expect((plain.languages.join(' '), plain.rows.single.$1), ('la de', '1'));
    expect(readTable('{"ref":"a b","text":"x"}\n{"text":"y","de":"z"}').rows.last.$2, ['y', 'z']);
    expect(() => readTable('unum,duo wort\n1,2'), throwsFormatException);
    expect(() => readTable('{"a":1}\nnichts'), throwsFormatException);

    final memory = readTmx(
      '<tmx version="1.4"><header srclang="DE"/><body>'
      '<tu tuid="x"><tuv xml:lang="la"><seg>unum</seg></tuv><tuv xml:lang="de"><seg>eins</seg></tuv></tu>'
      '<tu tuid="x"><tuv xml:lang="de"><seg>zwei <ph>!</ph></seg></tuv></tu></body></tmx>',
    );
    expect(memory.languages, ['de', 'la']);
    expect(
      [for (final r in memory.rows) (r.$1, r.$2.join('|'))],
      [('x', 'eins|unum'), ('2', 'zwei !|')],
    );
  });

  test('licences are only taken for what they are', () {
    String? id(String s) => licenceIn(s)?.id;
    expect(id('https://creativecommons.org/licenses/by-nc-sa/4.0/deed.de'), 'CC-BY-NC-SA-4.0');
    expect(id('CC BY-SA 3.0'), 'CC-BY-SA-3.0');
    expect(id('http://creativecommons.org/publicdomain/zero/1.0/'), 'CC0-1.0');
    expect(id('Public Domain'), 'LicenseRef-Public-Domain');
    // These allow less, or are not reviewed.
    expect(id('https://creativecommons.org/licenses/by-nc-nd/4.0/'), isNull);
    expect(id('CC BY-ND 4.0'), isNull);
    expect(id('Not in the public domain: all rights reserved'), isNull);
    expect(id('© 2020'), isNull);
  });

  test('languages are told by script and frequent words', () {
    expect(guessLanguage('In principio erat verbum et verbum erat apud deum et hoc non est'), 'la');
    expect(guessLanguage('Der Mensch ist nicht das, was er zu sein glaubt, und die Welt'), 'de');
    expect(guessLanguage('ἐν ἀρχῇ ἦν ὁ λόγος καὶ ὁ λόγος'), 'grc');
    expect(guessLanguage('Το βιβλίο είναι στο τραπέζι'), 'el');
    expect(guessLanguage('בְּרֵאשִׁ֖ית בָּרָ֣א אֱלֹהִ֑ים'), 'hbo');
    expect(guessLanguage('بشنو این نی چون شکایت می‌کند از جدایی‌ها گله پیوند چرا'), 'fa');
    expect(guessLanguage('xyz 123'), isNull);
  });

  test('the header of a TEI document describes it', () {
    expect(
      describeTei(
        '<TEI><teiHeader><fileDesc><titleStmt><title>De\n visione</title><author>N</author>'
        '</titleStmt><publicationStmt><availability><licence target="https://x">a</licence>'
        '</availability></publicationStmt></fileDesc></teiHeader><text xml:lang="la"/></TEI>',
      ),
      {'title': 'De visione', 'author': 'N', 'language': 'la', 'licence': 'https://x'},
    );
    expect(describeTei('<text/>'), isEmpty);
  });
}
