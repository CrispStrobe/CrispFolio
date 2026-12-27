import copy
import hashlib
import unittest

from mirror_medieval_priority import check_blb_record, checked_blb, check_hus, materialize, merge, sha, TABLES

from mirror_medieval_priority import editions, checked_tei, NC, NCSA, ZERO


class PriorityTests(unittest.TestCase):
    def test_source_doc(self):
        from mirror_medieval_priority import check_leipzig
        surface = '<surface><zone><line><w>verbum</w></line></zone></surface>'
        data = (f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><licence>'
                f'<ref target="{ZERO}/"/></licence><msIdentifier><idno>Ms 687</idno>'
                '</msIdentifier></teiHeader><sourceDoc>'+surface*5+'</sourceDoc></TEI>').encode()
        root = checked_tei(data, ZERO)
        check_leipzig(root, '687')
        with self.assertRaises(ValueError):
            check_leipzig(root, '762')
        with self.assertRaises(ValueError):
            check_leipzig(checked_tei(data.replace(surface.encode(), b'', 1), ZERO), '687')
        for bad in (data.replace(b'verbum', b''), data.replace(b'zero', b'by-nc')):
            with self.assertRaises(ValueError):
                checked_tei(bad, ZERO)

    def test_batch_scope(self):
        items = list(editions())
        self.assertEqual([sum(row[3] == grant for row in items) for grant in (NC,NCSA,ZERO)],
                         [16,33,4])
        self.assertEqual(len({row[1] for row in items}), len(items))
        self.assertEqual(sum(row[5] == 'critical-tei' for row in items), 20)
        self.assertTrue(all(row[4] for row in items if row[3] != ZERO))

    def test_tei_grant_and_pin(self):
        data = (f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><availability>'
                f'<licence target="{NC}/"/></availability></teiHeader>'
                '<text><body><p>In principio</p></body></text></TEI>').encode()
        pin = dict(bytes=len(data), sha256=sha(data))
        checked_tei(data, NC, pin)
        with self.assertRaises(ValueError):
            checked_tei(data.replace(b'principio', b'principia'), NC, pin)
        with self.assertRaises(ValueError):
            checked_tei(data, ZERO)
        with self.assertRaises(ValueError):
            checked_tei(data.replace(b'</availability>', f'<licence target="{NCSA}"/></availability>'.encode()), NC)

    def test_reichenau_pair(self):
        import json
        from mirror_reichenau import validate, REGISTRY
        batch = json.loads(REGISTRY.read_text())["reichenau"]
        self.assertEqual(len({m["source"] for m in batch}), 98)
        meta = dict(batch[0])
        ident = meta["source"][4:]
        plain = b"principium " * 800
        alto = (f'<alto><fileIdentifier>{ident}</fileIdentifier><Page>' +
                '<String CONTENT="principium"/>' * 800 + '</Page></alto>').encode()
        meta.update(plain_estimate=len(plain), alto_estimate=len(alto))
        self.assertEqual(validate(meta, plain, alto), 1)
        for m,p,a in [(dict(meta, rights_uri="unknown"),plain,alto),
                      (meta,plain,alto.replace(ident.encode(),b"1234")),
                      (meta,b"different " * 800,alto)]:
            with self.assertRaises(ValueError):
                validate(m,p,a)

    def test_blb_record(self):
        html = b'<a rel="license" href="https://creativecommons.org/publicdomain/mark/1.0/deed.de">PDM</a> urn:nbn:de:bsz:31-311669 Commentarius in primum librum Sententiarum Petri Lombardi Bonaventura <a href="/blbtra/download/ftpack/plain/7621173">OCR</a><a href="/blbtra/download/ftpack/alto/7621173">ALTO</a>'
        check_blb_record(html)
        check_blb_record(html.replace(b'href="/blbtra/', b'href="https://digital.blb-karlsruhe.de/blbtra/')
                            .replace(b'primum librum', b'primum\n librum'))
        check_blb_record(html.replace(b"/deed.de", b"/deed.en"))
        check_blb_record(html.replace(b"/deed.de", b"/"))
        for invalid in (
            html.replace(b"/deed.de", b"/deed.en/other"),
            html.replace(b"creativecommons.org", b"creativecommons.org.example.com"),
            html + b'<a rel="license" href="https://creativecommons.org/licenses/by-nc/4.0/">NC</a>',
        ):
            with self.assertRaises(ValueError):
                check_blb_record(invalid)
        for old,new in ((b'publicdomain/mark/1.0',b'licenses/by-nc/4.0'),
                        (b'31-311669',b'31-311670'),(b'/alto/7621173',b'/alto/123')):
            with self.assertRaises(ValueError):
                check_blb_record(html.replace(old,new))

    def test_hus_grant_and_identity(self):
        raw = b'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><titleStmt><title>Proice omnia ista</title></titleStmt><listWit><witness xml:id="A"/><witness xml:id="B"/><witness xml:id="C"/><witness xml:id="BC"/></listWit></teiHeader><text><body><p>Proice omnia ista.</p></body></text></TEI>'
        licence=b'Creative Commons Attribution 4.0 International'
        def meta(l,r):
            return dict(licence_md5=hashlib.md5(l).hexdigest(),xml_md5=hashlib.md5(r).hexdigest())
        self.assertEqual(check_hus(meta(licence,raw),licence,raw),raw)
        for l,r in [(licence+b' NonCommercial',raw),
                    (licence,raw.replace(b'xml:id="C"',b'xml:id="D"')),
                    (licence,raw.replace(b'<text>',b'<licence target="https://creativecommons.org/licenses/by-nc/4.0"/><text>')),
                    (licence,b'<!DOCTYPE TEI>'+raw)]:
            with self.assertRaises(ValueError):
                check_hus(meta(l,r),l,r)
        with self.assertRaises(ValueError):
            check_hus(meta(licence,raw),licence,raw+b' ')

    def test_blb_hash_and_alto(self):
        pages=''.join(f'<Page PHYSICAL_IMG_NR="{i}">'+ ('<String/>' if i<=330 else '')+'</Page>' for i in range(1,354))
        raw=('<alto xmlns="http://www.loc.gov/standards/alto/ns-v3#"><fileIdentifier>7621173</fileIdentifier>'+pages+'</alto>').encode()
        def variant(raw):
            return dict(variant="la-alto",bytes=len(raw),sha256=sha(raw))
        self.assertEqual(checked_blb({},variant(raw),raw),raw)
        with self.assertRaises(ValueError):
            checked_blb({},variant(raw),raw+b' ')
        wrong=raw.replace(b'7621173',b'7621174')
        with self.assertRaises(ValueError):
            checked_blb({},variant(wrong),wrong)

    def test_catalogue_collision(self):
        meta=dict(author_id="a",author="A",work="w",title="W",source="s",edition="Ed",
                  year="1500",credit="credit",source_url="https://example.org",rights_uri="rights")
        data=[(dict(variant="la-ocr",format="txt",url="https://example.org/1"),b"hello"),
              (dict(variant="la-alto",format="xml",url="https://example.org/2"),b"<alto/>")]
        rows=materialize(meta,data,"raw-ocr","public_domain","not reviewed")
        tables={t:{} for t in TABLES}; manifest={}
        merge(tables,manifest,rows)
        merge(tables,manifest,rows)
        self.assertEqual(len(manifest),2)
        self.assertEqual(tables["variants"]["a/w/s/la-alto"]["format"],"xml")
        changed=copy.deepcopy(rows)
        changed[0][1]["quality"]="critical-edition"
        with self.assertRaises(ValueError):
            merge(tables,manifest,changed)

if __name__=="__main__":
    unittest.main()
