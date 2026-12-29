"""Reviewed German historical readings from Glaubensstimme.

Import only the articles named below and require the Public Domain notice on
every page. For multi-page readings also check the historical edition's index
and expected chapter sequence. Exclude site navigation, footnotes, modern
introductions, and links to modernised versions. Source digests cover UTF-8
HTML article fragments, joined with a single LF (index first, then chapters).
This avoids including rotating site content in the edition fingerprint.
"""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import html
from pathlib import Path
import re
import time
import urllib.parse
import urllib.request
from xml.etree import ElementTree as ET


RIGHTS = 'https://creativecommons.org/licenses/publicdomain/deed.de-informal'
BASE = 'https://www.glaubensstimme.de/doku.php?id='
AUTHORS = {
    'zwingli': ('huldrych-zwingli', 'Huldrych Zwingli'),
    'bucer': ('martin-bucer', 'Martin Bucer'),
    'bullinger': ('heinrich-bullinger', 'Heinrich Bullinger'),
    'oekolampad': ('johannes-oecolampadius', 'Johannes Oecolampadius'),
    'tauler': ('johannes-tauler', 'Johannes Tauler'),
    'suso': ('heinrich-seuse', 'Heinrich Seuse'),
    'council': ('zurich-council', 'Zurich Council'),
    'four': ('martin-bucer-and-wolfgang-capito', 'Martin Bucer und Wolfgang Capito'),
    'preachers': ('strasbourg-preachers', 'Straßburger Prediger (Martin Bucer)'),
}
# Keys refer to the source bibliography linked by each transcription.
# For inline bibliographies, a leading @ indicates an edition marker on the page itself.
EDITION = {
    'thraendorf': 'Thrändorf und Meltzer, Kirchengeschichtliches Quellenlesebuch II, Dresden-Blasewitz 1917',
    'fuesslin': 'Johann Conrad Füßlin, Beyträge zur Erläuterung der Kirchen-Reformations-Geschichten des Schweitzerlandes III, Zürich 1747',
    'fuesslin_5': 'Johann Conrad Füßlin, Beyträge zur Erläuterung der Kirchen-Reformations-Geschichten des Schweitzerlandes V, Zürich 1753',
    '4_reformatoren': 'Die vier Reformatoren Luther, Melanchthon, Zwingli und Calvin, Stuttgart 1862',
    'reformirt_i': 'R. Christoffel, Huldreich Zwingli, Leben und ausgewählte Schriften, Elberfeld 1857',
    '@Christoffel, Zwinglis Leben': 'R. Christoffel, Zwinglis Leben und ausgewählte Schriften, Bd. II, Elberfeld 1857',
    '@Krummacher, Emil Wilhelm': 'Emil Wilhelm Krummacher, Goldene Worte über die theure Lehre von der freien Gnade, Elberfeld 1832',
    '@Gedruckt zu Zürich durch Johannsen Hager': 'Zürich, Johannsen Hager, 1525',
    'boeckel': 'Ernst Gottfried Adolf Böckel, Die Bekenntnisschriften der evangelisch-reformierten Kirche, Leipzig 1847',
    '@Getruckt zu Augspurg/ durch Philipp Vlhart': 'Augsburg, Philipp Ulhart, 1534',
    'hagenbach2': 'K. R. Hagenbach (Einleitung), Väter und Begründer der reformirten Kirche V, Heinrich Bullinger, Elberfeld 1858',
    'reformirt_v': 'Leben und ausgewählte Schriften der Väter und Begründer der reformirten Kirche V, Heinrich Bullinger, Elberfeld 1858',
    'bullinger': 'Heinrich Bullinger, Haußbuch, Zürich, Johannes Wolff, 1598',
    'buxdorf': 'Buxtorf-Falkeisen, Baslerische Stadt- und Landgeschichten aus dem Sechszehnten Jahrhundert, Basel 1868',
    'hagenbach': 'K. R. Hagenbach, Johann Oekolampad und Oswald Myconius, die Reformatoren Basels, Elberfeld 1859',
    'reformirt_ii': 'Leben und ausgewählte Schriften der Väter und Begründer der reformirten Kirche II, Johann Oekolampad und Oswald Myconius, Elberfeld 1859',
    '@R. Christoffel, Pfarrer in Wintersingen': 'R. Christoffel (Übers.), Bibelstunden über den ersten Brief Johannis, Basel 1850',
    '@Ferdinand Cohrs': 'Ferdinand Cohrs, Die evangelischen Katechismusversuche vor Luthers Enchiridion IV, Berlin 1902',
    'kirchenbuch': 'August Ebrard, Reformirtes Kirchenbuch, Zürich 1847',
    '@Dr. Georg Weber': 'Georg Weber, Literar-historisches Lesebuch II, Die Literatur des Mittelalters, Leipzig 1851',
    'beck': 'Johann Tobias Beck, Der Grundfehler unsrer Zeit, Basel 1851',
    '@Nikolaus Casseder': 'Nikolaus Casseder (Übers. nach L. Surius), Medulla Animae, 2. Auflage, Prag 1872',
    'sailer': 'Johann Michael Sailer, Briefe aus allen Jahrhunderten, 2. Auflage, Sulzbach 1832',
    'galle': 'Friedrich Galle, Geistliche Stimmen aus dem Mittelalter, 2. Auflage, Halle 1855',
}

# Stable work identifier, author key, edition key, page ID, title, scope.
DATA = (
    ('auslegung-artikel-18', 'zwingli', 'thraendorf',
     'autoren:z:zwingli:zwingli-auslegung_des_18._artikels_der_schlussreden_1523_-_auszug',
     'Aus der Auslegung des 18. Artikels der Schlußreden', 'Excerpt from the exposition of article 18.'),
    ('disputation-bilderdienst', 'zwingli', 'fuesslin',
     'autoren:z:zwingli:zwingli-bilderdienst',
     'Aus einer Disputation über den Bilderdienst', 'Disputation excerpt.'),
    ('auslegung-artikel-20', 'zwingli', '4_reformatoren',
     'autoren:z:zwingli:zwingli-auslegung_des_20._artikels_der_schlussreden',
     'Auslegung des 20. Artikels der Schlußreden', 'Historical German reading as transmitted in the named edition.'),
    ('auslegung-artikel-21', 'zwingli', '4_reformatoren',
     'autoren:z:zwingli:zwingli-auslegung_des_21._artikels_der_schlussreden',
     'Auslegung des 21. Artikels der Schlußreden', 'Historical German reading as transmitted in the named edition.'),
    ('aussage-widertaeuffer', 'zwingli', 'fuesslin',
     'autoren:z:zwingli:zwingli-aussage_taeufer',
     'Aussage über die Widertäuffer vor den Nachgängern', 'Reported testimony.'),
    ('zuercherisches-sittenmandat', 'council', 'thraendorf',
     'autoren:z:zwingli:zwingli-das_zuercherische_sittenmandat_1530_-_auszug',
     'Das Zürcherische Sittenmandat (Auszug)', 'Council mandate, excerpt in historical German adaptation.'),
    ('schlussreden-67-artikel', 'zwingli', 'thraendorf',
     'autoren:z:zwingli:zwinglis_67_schlussreden_artikel_fuer_das_1._religionsgespraech_zu_zuerich_29._jan._1523',
     'Die 67 Artikel Zwinglis (Schlußreden, 1523)', 'All 67 articles in a historical German reading edition of the 1523 disputation text.'),
    ('vermahnung-schwyz', 'zwingli', 'thraendorf',
     'autoren:z:zwingli:zwingli-eine_goettliche_vermahnung_an_die_eidgenossen_von_schwyz_1522_-_auszug',
     'Eine göttliche Vermahnung an die Eidgenossen von Schwyz (Auszug)', 'Excerpt from the 1522 exhortation.'),
    ('herrnworte-an-luther', 'zwingli', 'thraendorf',
     'autoren:z:zwingli:zwingli-freundliche_auslegung_der_herrnworte_an_martin_luther_1537_-_auszug',
     'Freundliche Auslegung der Herrnworte an Martin Luther (Auszug)', 'Excerpt dated 1527 in the reading itself.'),
    ('gebete-messliturgie', 'zwingli', 'reformirt_i',
     'autoren:z:zwingli:zwingli-gebete_zu_einer_neuen_messliturgie',
     'Gebete zu einer neuen Meßliturgie', 'Historical German reading as transmitted in the named edition.'),
    ('thesen-1522', 'zwingli', '@Christoffel, Zwinglis Leben',
     'autoren:z:zwingli:zwingli-zwinglis_thesen_1522',
     'Thesen (1522)', 'Twenty-two theses, following the source heading and dating.'),
    ('vertheidigung-unwahrheiten', 'zwingli', 'fuesslin_5',
     'autoren:z:zwingli:zwingli-verteidigung',
     'Vertheidigung wider einige über ihn ausgestreute Unwahrheiten', 'Historical German reading as transmitted in the named edition.'),
    ('abthun-des-gesetzes', 'zwingli', '4_reformatoren',
     'autoren:z:zwingli:zwingli-vom_abtun_des_gesetzes',
     'Vom Abthun des Gesetzes', 'Historical German reading as transmitted in the named edition.'),
    ('freie-gnade', 'zwingli', '@Krummacher, Emil Wilhelm',
     'autoren:z:zwingli:zwingli-von_der_freien_gnade',
     'Von der freien Gnade', 'Historical German reading as transmitted in the named edition.'),
    ('zuercher-chorgerichtsverordnung', 'council', '@Gedruckt zu Zürich durch Johannsen Hager',
     'autoren:z:zwingli:zwingli_-_zuercher_chorgerichtsverordnung',
     'Zürcher Chorgerichtsverordnung (1525)', 'Council ordinance of 1525. Later commentary and extracts of 1526 omitted.'),
    ('confessio-tetrapolitana', 'four', 'boeckel',
     'autoren:b:bucer:confessio_tetrapolitana',
     'Confessio Tetrapolitana (Vierstädtebekenntnis)', 'German Four Cities Confession. Draft attributed to Bucer and Capito.'),
    ('gutachten-luther-carlstadt', 'bucer', 'fuesslin_5',
     'autoren:b:bucer:bucer_luther_vs_carlstadt',
     'Gutachten über den Streit Carlstads und Luthers vom heiligen Abendmahl', 'Opinion dated 1524.'),
    ('strassburger-catechismus', 'preachers', '@Getruckt zu Augspurg/ durch Philipp Vlhart',
     'autoren:b:bucer:bucer_strassburger_catechismus',
     'Straßburger Catechismus (1534)', 'Attributed to the Strasbourg preachers on the title page, catalogued under Bucer.'),
    ('anleitung-verhoer', 'bullinger', 'hagenbach2',
     'autoren:b:bullinger:bullinger-anleitung',
     'Anleitung für die, so wegen unsers Herrn Jesu Christi und seines heiligen Evangeliums ihres Glaubens halben erforscht werden', 'Historical German reading as transmitted in the named edition.'),
    ('catechismus-hausbuch', 'bullinger', 'bullinger',
     'autoren:b:bullinger:bullinger-catechismus',
     'Catechismus (Haußbuch, 1598)', 'Early German reading in the printed Haußbuch.'),
    ('handbuch-summa', 'bullinger', 'reformirt_v',
     'autoren:b:bullinger:handbuch_oder_summa_christlicher_religion',
     'Handbuch oder Summa christlicher Religion', 'Reading as excerpted in the historical collection.'),
    ('hauptlehren-widertaeufer', 'bullinger', 'fuesslin_5',
     'autoren:b:bullinger:bullinger-widertaeuffer',
     'Hauptlehren der Widertäufer', 'Bullinger’s account of Anabaptist teaching.'),
    ('hinrichtung-felix-manz', 'bullinger', 'fuesslin',
     'autoren:b:bullinger:bullinger-mantz',
     'Über die Hinrichtung des Felix Manz', 'Historical narrative excerpt.'),
    ('lehren-muentzers', 'bullinger', 'fuesslin_5',
     'autoren:b:bullinger:bullinger-muentzer',
     'Lehren Thomas Müntzers', 'Bullinger’s account of Müntzer’s teaching.'),
    ('vaeterliche-vorschriften', 'bullinger', 'reformirt_v',
     'autoren:b:bullinger:bullinger-vaeterliche_vorschriften',
     'Väterliche Vorschriften oder Anweisung für seinen Sohn Heinrich bei dessen Abgang in die Fremde', 'Historical German reading as transmitted in the named edition.'),
    ('zwinglis-endschicksal', 'bullinger', 'buxdorf',
     'autoren:b:bullinger:bullinger_-_zwingli',
     'Zwinglis Endschicksal', 'Historical narrative excerpt.'),
    ('begleitschreiben-abendmahl', 'oekolampad', 'hagenbach',
     'autoren:o:oekolampad:oekolampad-begleitschreiben_zu_seiner_ersten_streitschrift_ueber_das_heilige_abendmahl_1525',
     'Begleitschreiben zu seiner ersten Streitschrift über das heilige Abendmahl 1525', 'Historical German reading as transmitted in the named edition.'),
    ('bibelstunden-erster-johannesbrief', 'oekolampad', '@R. Christoffel, Pfarrer in Wintersingen',
     'autoren:o:oekolampad:oekolampad_bibelstunden_1_johannesbrief:start',
     'Bibelstunden über den ersten Brief des Johannes (Vorträge 1–21)', 'Lectures 1–21, translated from Latin by R. Christoffel. Excludes biography and preface.'),
    ('gleichnis-saeemann', 'oekolampad', 'hagenbach',
     'autoren:o:oekolampad:oekolampad-das_gleichnis_vom_saeemann',
     'Das Gleichniß vom Säemann', 'Historical German reading as transmitted in the named edition.'),
    ('kinder-katechismus', 'oekolampad', '@Ferdinand Cohrs',
     'autoren:o:oekolampad:oekolampad-kinderkatechismus',
     'Frag vnd antwort jn verhörung der Kinder', 'Historic catechism text only, 43 questions. Modern version excluded.'),
    ('offene-schuld', 'oekolampad', 'kirchenbuch',
     'autoren:o:oekolampad:oekolampad-offene_schuld',
     'Die offene Schuld', 'Historical German reading as transmitted in the named edition.'),
    ('thesen-heiliges-abendmahl', 'oekolampad', 'reformirt_ii',
     'autoren:o:oekolampad:oekolampads_thesen_ueber_das_heilige_abendmahl',
     'Thesen über das Heilige Abendmahl', 'Historical German reading as transmitted in the named edition.'),
    ('stimme-des-rufenden', 'tauler', '@Dr. Georg Weber',
     'autoren:t:tauler:tauler-stimme_eines_rufers',
     'Ich bin eine Stimme des Rufenden in der Wüste', 'Fourth Sunday of Advent sermon as excerpted in the reader.'),
    ('gottgefaelliges-sehnen', 'tauler', 'beck',
     'autoren:t:tauler:tauler-vom_sehnen',
     'Von dem gottgefälligen Sehnen des menschlichen Geistes nach Gott', 'Excerpt attributed to Tauler in the historical edition.'),
    ('medulla-animae', 'tauler', '@Nikolaus Casseder',
     'autoren:t:tauler:medulla_animae:start',
     'Medulla Animae, oder von der Vollkommenheit aller Tugenden (zugeschrieben, Kapitel 1–10)', 'Attributed to Tauler. Chapters 1–10 as available, translated and adapted by Nikolaus Casseder from the Latin edition by L. Surius.'),
    ('wuerde-seligkeit', 'tauler', 'sailer',
     'autoren:t:tauler:tauler-brief01',
     'Von der höchsten Würde und Seligkeit des Menschen', 'Letter attributed to Tauler.'),
    ('liebe-gegen-gott', 'tauler', 'sailer',
     'autoren:t:tauler:tauler-brief02',
     'Von der Liebe gegen Gott', 'Letter attributed to Tauler.'),
    ('gottlose-herzen', 'suso', 'galle',
     'autoren:s:suso:gottlose_herzen',
     'Gottlose Herzen (Auszug)', 'Devotional excerpt attributed to Seuse in Galle’s anthology.'),
    ('guete-liebe-gottes', 'suso', 'galle',
     'autoren:s:suso:guete_gottes',
     'Güte und Liebe Gottes (Auszug)', 'Devotional excerpt attributed to Seuse in Galle’s anthology.'),
    ('lob-gottes', 'suso', 'galle',
     'autoren:s:suso:lob_gottes',
     'Lob Gottes (Auszug)', 'Devotional excerpt attributed to Seuse in Galle’s anthology.'),
)


def _url(wiki):
    return BASE + urllib.parse.quote(wiki, safe='')


def _read(wiki, cached):
    if cached is not None:
        return (Path(cached) / 'gs' / (wiki + '.html')).read_bytes()
    req = urllib.request.Request(_url(wiki), headers={
        'User-Agent': 'CrispFolio source review (+https://github.com/CrispStrobe/CrispFolio)'})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=60) as response:
                return response.read()
        except OSError:
            if attempt == 2:
                raise
            time.sleep(2**attempt)


def _article(wiki, raw):
    page = raw.decode('utf-8')
    if f'<link rel="canonical" href="{BASE}{wiki}"' not in page:
        raise ValueError('wrong source page: ' + wiki)
    grants = re.findall(r'<a href="([^"]*)" rel="license"', page)
    if set(grants) != {RIGHTS} or f'href="{RIGHTS}" rel="license" class="urlextern">Public Domain</a>' not in page:
        raise ValueError('missing or conflicting Public Domain notice: ' + wiki)
    start = '<div class="mikio-article-content">'
    if page.count(start) != 1:
        raise ValueError('unexpected source layout: ' + wiki)
    fragment = re.split(r'<div class="(?:cookielaw-banner|footnotes"|tags")', page.split(start)[1])[0]
    if re.search(r'copyright|alle rechte vorbehalten|©|creativecommons\.org|<script\b', fragment, re.I):
        raise ValueError('unexpected restrictions or markup: ' + wiki)
    return fragment


def _text(fragment):
    fragment = re.sub(r'<sup><a href="#fn__\d+"[^>]*>\d+\)</a></sup>', '', fragment)
    fragment = re.sub(r'<br\s*/?>', ' ', fragment)
    return ' '.join(html.unescape(re.sub(r'<[^>]+>', '', fragment)).split())


def _chapters(work, wiki, index):
    if work == 'medulla-animae':
        suffix = 'tauler-medulla_animae_-_kapitel_'
        names = [suffix + str(n) for n in range(1, 11)]
    elif work == 'bibelstunden-erster-johannesbrief':
        suffix = 'oekolampad-bibelstunden_1_johannesbrief_vortrag_'
        names = [suffix + f'{n:02d}' for n in range(1, 22)]
    else:
        return []
    expected = [wiki.removesuffix('start') + name for name in names]
    if [v for v in re.findall(r'data-wiki-id="([^"]+)"', index) if suffix in v] != expected:
        raise ValueError('review chapter sequence for ' + wiki)
    return expected


BLOCK = re.compile(r'<(h[1-6]|p|li)\b[^>]*>(.*?)</\1>', re.S)


def _blocks(work, fragment, chapter):
    if _text(BLOCK.sub('', fragment)):
        raise ValueError('unhandled block text in ' + work)
    blocks = [(t, _text(v)) for t, v in BLOCK.findall(fragment)]
    if work == 'kinder-katechismus':
        # The historical source and link to a newer version bracket the actual text.
        if len(blocks) != 46 or not all(t == 'li' for t, _ in blocks[2:-1]):
            raise ValueError('catechism structure changed')
        blocks = blocks[1:-1]
    if not blocks or blocks[0][0] != 'h1':
        raise ValueError('missing title: ' + work)
    if chapter:
        blocks[0] = ('h1', blocks[0][1].split(' - ', 2)[-1])
    else:
        blocks = blocks[1:]
        if work == 'zuercher-chorgerichtsverordnung':
            cut = next(i for i, (_, s) in enumerate(blocks) if s.startswith('An die vorstehende,'))
            blocks = blocks[:cut]
        elif work == 'stimme-des-rufenden':
            if not blocks[-1][1].startswith('Literar-historisches Lesebuch'):
                raise ValueError('unexpected sermon source')
            blocks.pop()
        elif work not in ('kinder-katechismus', 'strassburger-catechismus'):
            if not blocks[-1][1].lower().startswith('quelle:'):
                raise ValueError('unexpected source credit: ' + work)
            blocks.pop()
    return [(t, s) for t, s in blocks if s]


def _extract(row, cached):
    work, author_key, edition_key, wiki, title, scope = row
    author_id, author = AUTHORS[author_key]
    edition = EDITION[edition_key]
    url = _url(wiki)
    index = _article(wiki, _read(wiki, cached))
    if edition_key.startswith('@'):
        if edition_key[1:] not in _text(index) or edition[-4:] not in _text(index):
            raise ValueError('missing print evidence: ' + work)
        evidence = url
    else:
        source_id = 'verzeichnisse:quellen:' + edition_key
        if f'data-wiki-id="{source_id}"' not in index:
            raise ValueError('unexpected print reference: ' + work)
        evidence = _url(source_id)
    chapters = _chapters(work, wiki, index)
    fragments = [index] + [_article(k, _read(k, cached)) for k in chapters]
    source = b'\n'.join(f.encode() for f in fragments)
    credit = f'{author}, {edition}. E-Text: Glaubensstimme.'
    tei = ET.Element('TEI', {'xmlns': 'http://www.tei-c.org/ns/1.0', 'xml:lang': 'de', 'xml:id': 'gs-' + work})
    fd = ET.SubElement(ET.SubElement(tei, 'teiHeader'), 'fileDesc')
    ts = ET.SubElement(fd, 'titleStmt')
    ET.SubElement(ts, 'title').text = title
    ET.SubElement(ts, 'author').text = author
    pub = ET.SubElement(fd, 'publicationStmt')
    ET.SubElement(pub, 'publisher').text = 'CrispFolio'
    av = ET.SubElement(pub, 'availability')
    ET.SubElement(av, 'licence', target=RIGHTS).text = 'Public Domain (Glaubensstimme)'
    bibl = ET.SubElement(ET.SubElement(fd, 'sourceDesc'), 'bibl')
    bibl.text = credit + ' ' + scope + ' '
    for wid in [wiki] + chapters:
        ET.SubElement(bibl, 'ref', target=_url(wid)).text = wid.split(':')[-1]
    body = ET.SubElement(ET.SubElement(tei, 'text'), 'body')
    numbered = []
    counts = {'schlussreden-67-artikel': 67, 'thesen-1522': 22, 'confessio-tetrapolitana': 23}
    for chapter, fragment in enumerate(fragments[1:] if chapters else fragments, 1):
        for tag, text in _blocks(work, fragment, bool(chapters)):
            label = 'p-' + str(len(body) + 1)
            if tag == 'h1':
                label = 'chapter-' + str(chapter)
            if work in counts:
                # The e-text prints "38 wofern" without a full stop.
                pattern = r'^Cap\. (\d+)\.' if work == 'confessio-tetrapolitana' else r'^(\d+)\.? '
                match = re.match(pattern, text)
                if match:
                    numbered.append(int(match[1]))
                    label = 'article-' + match[1]
            p = ET.SubElement(body, 'p', {'xml:id': label, 'n': str(len(body) + 1)})
            if tag.startswith('h'):
                p.set('type', 'heading')
            p.text = text
    if work in counts and numbered != list(range(1, counts[work] + 1)):
        raise ValueError('incomplete numbered articles: ' + work)
    full = ' '.join(body.itertext())
    if len(full) < 500 or re.search(r'Quelle:|aktualisierte Version|#fn__|DokuWiki|Glaubensstimme', full):
        raise ValueError('truncated or contaminated text: ' + work)
    meta = dict(author_id=author_id, author=author, work=work, source='glaubensstimme-' + work,
                title=title, edition=edition, year=edition[-4:], credit=credit, source_url=url,
                rights_uri=RIGHTS, rights_evidence=url, licence='LicenseRef-Public-Domain',
                language='de', tier='A', quality='historical-german-etext',
                notes=scope + ' Text-only conversion of the historical German reading. Paragraphs and headings retained, footnotes omitted. No claim of critical edition or verified authorship.',
                download_url=url, source_sha256=hashlib.sha256(source).hexdigest(), source_bytes=len(source),
                source_digest_scope='UTF-8 article HTML fragments joined by LF, index first',
                edition_url=evidence, paragraphs=len(body))
    if chapters:
        meta['components'] = [dict(url=_url(k), sha256=hashlib.sha256(f.encode()).hexdigest(),
                                   bytes=len(f.encode())) for k, f in zip(chapters, fragments[1:], strict=True)]
    return meta, ET.tostring(tei, encoding='utf-8', xml_declaration=True)


def acquire(cached=None):
    """Use downloaded pages under cached/gs/<wiki-id>.html or read from the publisher."""
    with ThreadPoolExecutor(max_workers=3) as pool:
        return list(pool.map(lambda row: _extract(row, cached), DATA))
