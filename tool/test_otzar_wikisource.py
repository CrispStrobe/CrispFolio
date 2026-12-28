import json, tempfile, unittest
from pathlib import Path
from otzar_wikisource import extract,reviewed_page,payload
from otzar_publish import validate,merge,TABLES,verify_bytes

class WikisourceTest(unittest.TestCase):
    def test_extract(self):
        html='<div><div id="toc">navigation</div><p>אב <style>bad CSS</style>גד &lt;עמ׳ 1&gt;</p><table><tr><td>א</td><td>ב</td></tr></table><ol class="references"><li><span class="mw-cite-backlink">↑</span>הערה</li></ol><div>ערך זה לא נשלם עדיין... את/ה מוזמנ/ת</div></div>'
        self.assertEqual(extract(html),["אב גד <עמ׳ 1>","א | ב","[1] הערה"])
        with self.assertRaises(ValueError):extract('<div><span class="error">broken</span></div>')
    def test_oldid_hash(self):
        p={"title":"ספר","revid":42,"text":"<div><p>"+("אב "*30)+"</p></div>"}
        m,_=reviewed_page(p,"one")
        row={"pages":[m],"title":"Book","heTitle":"ספר","version":"edition","source_url":"https://he.wikisource.org","credit":"contributors"}
        d=json.loads(payload(row,[p]))
        self.assertEqual(d["sourcePages"][0]["revision"],42)
        self.assertEqual(len(d["text"]["one"]),1)
        with self.assertRaises(ValueError):payload(row,[dict(p,revid=43)])
        with self.assertRaises(ValueError):payload(row,[dict(p,text=p["text"].replace("אב","גד"))])
    def test_current_reviewed_registry(self):
        reg=json.loads(Path(__file__).with_name("otzar_alternatives_editions.json").read_text())["works"]
        tables={x:{} for x in TABLES};manifest={}
        for r in reg:validate(r)
        merge(tables,manifest,reg)
        self.assertEqual(len(manifest),4)
        counts={r["work"]:len(r.get("pages",[])) for r in reg}
        self.assertEqual(counts,{"sefer-ha-riqmah":48,"mikhlol":35,"sefer-ha-shorashim":23,"sefer-ha-mevaqqesh":0})
        r=next(r for r in reg if r["provider"]=="wikisource")
        with self.assertRaises(ValueError):validate(dict(r,tier="A"))
        bad=dict(r,pages=[dict(r["pages"][0],revision=0),*r["pages"][1:]])
        with self.assertRaises(ValueError):validate(bad)
        mirror=reg[-1]
        with self.assertRaises(ValueError):validate(dict(mirror,reader_registered=""))

if __name__=="__main__":unittest.main()
