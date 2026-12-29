#!/usr/bin/env python3
"""Revision-pinned, text-only Wikimedia witness extraction with explicit SA attribution.

Only hand-reviewed content page revisions enter the registry. The exact raw
wikitext is also retained, with a SHA-256. Rendered historical revisions can
change if templates change; the publisher regenerates and rejects digest drift.
"""
from collections import Counter
import hashlib
import html as stdhtml
import json
from pathlib import Path
import re
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from concurrent.futures import ThreadPoolExecutor
from html.parser import HTMLParser
try:
    from lxml import html as _lxml_html
except ModuleNotFoundError:  # pragma: no cover - stdlib-only CI environment
    _lxml_html = None
from kaufmann_mishnah import dump, digest, pointing

_VOID_TAGS = frozenset({"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"})


class _StdNode:
    __slots__ = ("tag", "attrib", "text", "tail", "children")

    def __init__(self, tag, attrib=None):
        self.tag = tag
        self.attrib = dict(attrib or ())
        self.text = None
        self.tail = None
        self.children = []

    def get(self, key, default=None):
        return self.attrib.get(key, default)

    def __iter__(self):
        return iter(self.children)

    def __getitem__(self, item):
        return self.children[item]

    def __len__(self):
        return len(self.children)

    def xpath(self, expr):
        if expr == '//*[contains(concat(" ",normalize-space(@class)," ")," mw-parser-output ")]':
            out = []
            def walk(n):
                if "mw-parser-output" in (n.get("class") or "").split():
                    out.append(n)
                for c in n.children:
                    walk(c)
            walk(self)
            return out
        if expr == "./h2|./h3|./h4|./h5|./h6":
            return [c for c in self.children if c.tag in ("h2", "h3", "h4", "h5", "h6")]
        if expr == "./li":
            return [c for c in self.children if c.tag == "li"]
        raise NotImplementedError(expr)


class _StdHTMLBuilder(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = _StdNode("document")
        self.stack = [self.root]

    def handle_starttag(self, tag, attrs):
        node = _StdNode(tag.lower(), attrs)
        self.stack[-1].children.append(node)
        if node.tag not in _VOID_TAGS:
            self.stack.append(node)

    def handle_startendtag(self, tag, attrs):
        node = _StdNode(tag.lower(), attrs)
        self.stack[-1].children.append(node)

    def handle_endtag(self, tag):
        t = tag.lower()
        for i in range(len(self.stack) - 1, 0, -1):
            if self.stack[i].tag == t:
                del self.stack[i:]
                break

    def handle_data(self, data):
        parent = self.stack[-1]
        if parent.children:
            last = parent.children[-1]
            last.tail = (last.tail or "") + data
        else:
            parent.text = (parent.text or "") + data


def _parse_html(markup):
    if _lxml_html is not None:
        return _lxml_html.fromstring(markup)
    parser = _StdHTMLBuilder()
    parser.feed(markup)
    parser.close()
    return parser.root

BASE="https://he.wikisource.org"
API=BASE+"/w/api.php"
LICENCE="CC-BY-SA-4.0"
LICENSE_URL="https://creativecommons.org/licenses/by-sa/4.0/"
UA="CrispFolio historical text mirror/1.0; https://github.com/CrispStrobe/CrispFolio"
SPECS=[
    dict(author="dovber-schneuri",author_name="Dovber Schneuri of Lubavitch",work="kuntres-ha-hitpaalut",
         title="Kuntres HaHitpa'alut",heTitle="קונטרס ההתפעלות",categories=["Chassidut"],
         roots=[(346388,2836291,"קונטרס ההתפעלות")],
         pages=[(2836290,"קונטרס ההתפעלות/הקדמה מבעל המחבר","Author's introduction"),
                (2870451,"קונטרס ההתפעלות/קונטרס ההתפעלות","Treatise")],
         version="Zolkiew 1831, supplemented from Warsaw 1871; Hebrew Wikisource",
         scope="Both text pages listed by the edition index; source says typed from Zolkiew 1831 with Warsaw 1871 supplementation and expanded abbreviations. No independent collation."),
    dict(author="judah-loew-ben-bezalel",author_name="Judah Loew ben Bezalel",work="netzach-yisrael",
         title="Netzach Yisrael",heTitle="נצח ישראל",categories=["Jewish Thought"],
         roots=[(181171,2769066,"נצח ישראל")],
         pages=[(2769082,'נצח ישראל (מהר"ל)/כל הספר',"Entire work")],
         version="Hebrew Wikisource, full-text community edition",
         scope="Introduction and 63 chapters are present in the source; community glosses, translations and footnotes retained as editorial material. Printed witness unspecified; not the modern Hartman edition or a collated original."),
    dict(author="menachem-mendel-schneersohn",author_name="Menachem Mendel Schneersohn (Tzemach Tzedek)",work="derech-mitzvotecha",
         title="Derech Mitzvotecha",heTitle="דרך מצוותיך",categories=["Chassidut"],
         roots=[(246283,2850732,"דרך מצוותיך")],
         pages=[(2763473,"דרך מצוותיך - מצות פריה ורביה","Procreation"),
                (1004026,"דרך מצוותיך - מצות מילה","Circumcision"),
                (2960725,"דרך מצוותיך - איסור אכילת גיד הנשה","Prohibition of the sciatic nerve")],
         version="Hebrew Wikisource, three mitzvah chapters (partial)",
         scope="Three text chapters listed by the edition index; explicitly partial work. Original printed edition not identified; community annotation and summaries retained."),
    dict(author="dovber-schneuri",author_name="Dovber Schneuri of Lubavitch",work="shaarei-orah-chabad",
         title="Sha'arei Orah (Chabad)",heTitle="שערי אורה (חב״ד)",categories=["Chassidut"],
         roots=[(214805,912298,'שערי אורה (חב"ד)'),(216756,526134,'שערי אורה (חב"ד) שער החנוכה')],
         pages=[(526138,'שערי אורה (חב"ד) הקדמה',"Introduction")]+
               [(rev,'שערי אורה (חב"ד) שער החנוכה א '+letter,f"Hanukkah discourse I · {i}")
                for i,(letter,rev) in enumerate(zip("אבגדהוזחטי",[526135,2958908,526147,526146,526145,526144,526143,526141,526140,2958910]),1)],
         version="Hebrew Wikisource, introduction and ten Hanukkah chapters (partial)",
         scope="Distinct Chabad work by Dovber Schneuri, not Joseph Gikatilla's homonym. Ten of forty linked Hanukkah chapter slots available plus introduction; other discourses and Purim incomplete. Printed witness unspecified; no claim of TorahCloud identity or completeness."),
    dict(author="hayyim-joseph-david-azulai",author_name="Hayyim Joseph David Azulai (Chida)",work="chomat-anakh",
         title="Chomat Anakh (Wikisource excerpts)",heTitle="חומת אנך",categories=["Tanakh"],
         roots=[(368021,2746202,"חומת אנך על שיר השירים"),(368010,2746207,"חומת אנך על שיר השירים ה"),
                (382490,2746574,"חומת אנך על שמואל א כא")],
         pages=[(rev,"חומת אנך על שמואל א כא "+letter,f"I Samuel 21:{verse}")
                for rev,letter,verse in [(2746598,"א",1),(2746579,"ב",2),(2746582,"ה",5),(2746587,"ט",9),(2746590,"י",10),(2746593,"יא",11),(2746596,"יד",14)]]+
               [(rev,"חומת אנך על שיר השירים "+chapter+" "+letter,f"Song of Songs {c}:{v}")
                for rev,chapter,letter,c,v in [(2746221,"ה","א",5,1),(2746212,"ה","ב",5,2),(2746219,"ה","י",5,10),(2746216,"ה","יד",5,14),(2758232,"ו","ג",6,3)]],
         version="Hebrew Wikisource, twelve verse-commentary excerpts (partial)",
         scope="Twelve unique verse pages: seven in I Samuel 21, four in Song of Songs 5, one in Song of Songs 6. Exclude the redirect and transcluded chapter pages to avoid duplicates. Template-displayed Biblical verses/navigation omitted; commentary and editorial footnotes retained. Unknown print witness; no complete work or source collation claim.")

]

def request(params):
    url=API+"?"+urlencode({"format":"json","formatversion":"2",**params})
    req=Request(url,headers={"User-Agent":UA})
    with urlopen(req,timeout=120) as r:
        if not r.url.startswith(API):
            raise ValueError("unexpected Wiki API redirect")
        j=json.load(r)
    if "error" in j: raise ValueError(j["error"])
    return j

def rights():
    j=request(dict(action="query",meta="siteinfo",siprop="rightsinfo"))
    info=j["query"]["rightsinfo"]
    if not info.get("url","").startswith(LICENSE_URL):
        raise ValueError("Wikisource rights changed")
    return info

def parse_revision(rev):
    j=request(dict(action="parse",prop="text|wikitext|revid|displaytitle",oldid=rev,
                   disableeditsection=1,disabletoc=1,disablelimitreport=1))["parse"]
    if j["revid"]!=rev: raise ValueError("Wikisource revision mismatch")
    return j

def root_revision(pageid,rev,title):
    j=request(dict(action="query",prop="revisions",rvprop="ids|content",rvslots="main",revids=rev))
    p=j["query"]["pages"][0]
    v=p["revisions"][0]
    if p["pageid"]!=pageid or p["title"]!=title or v["revid"]!=rev:
        raise ValueError("index identity changed")
    return v["slots"]["main"]["content"]

def permanent(rev):return BASE+"/w/index.php?oldid="+str(rev)

def history(title):return BASE+"/w/index.php?"+urlencode(dict(title=title,action="history"))

def clean_text(node):
    """Preserve text/tails, explicit line breaks and list items; never CSS, scripts or images."""
    parts=[]
    def walk(e):
        tag=e.tag if isinstance(e.tag,str) else ""
        if tag in ("style","script","figure","img","link","meta"):
            return
        if tag=="br": parts.append("\n")
        if e.text: parts.append(e.text)
        for child in e:
            walk(child)
            if child.tail: parts.append(child.tail)
        if tag in ("br","p","li","dt","dd","div"):parts.append("\n")
    walk(node)
    lines=[re.sub(r"[^\S\n]+"," ",line).strip() for line in "".join(parts).splitlines()]
    return "\n".join(line for line in lines if line)

def render(parsed, spec, page_label):
    doc=_parse_html(parsed["text"])
    roots=doc.xpath('//*[contains(concat(" ",normalize-space(@class)," ")," mw-parser-output ")]')
    if len(roots)!=1: raise ValueError("missing/ambiguous rendered parser output")
    root=roots[0]
    chapters={}
    skipped=Counter()
    section=page_label
    main_headings=[]
    def add(s):
        if not s:return
        chapters.setdefault(section,[]).append(stdhtml.escape(s,quote=False).replace("\n","<br>"))
    chomat = spec["work"]=="chomat-anakh"
    if chomat:
        # Exact reviewed per-verse page shape: two navigation bars, source
        # verse label, and template-displayed Biblical verse. Do not copy
        # chapter transclusions or misidentify template verse as commentary.
        if [x.tag for x in root[:4]] != ["div","div","p","center"] or "חומת אנך" not in clean_text(root[0]) or "על פסוק זה" not in clean_text(root[1]):
            raise ValueError("Chomat Anakh verse page layout drift")
    for i,node in enumerate(root):
        tag=node.tag if isinstance(node.tag,str) else ""
        if chomat:
            if i<4:
                skipped["template-navigation-or-verse"]+=1;continue
            if tag=="div":
                if "חומת אנך" not in clean_text(node) or len(clean_text(node))>150:
                    raise ValueError("unreviewed Chomat Anakh trailing template")
                skipped["navigation"]+=1;continue
            if tag=="p" and clean_text(node).startswith("(דף זה גם קיים"):
                skipped["alternate-display-link"]+=1;continue
        cls=node.get("class","")
        if tag=="div" and "mw-heading" in cls:
            hs=node.xpath("./h2|./h3|./h4|./h5|./h6")
            if len(hs)!=1:raise ValueError("unclear heading")
            h=clean_text(hs[0])
            if hs[0].tag=="h2":
                section=h;main_headings.append(h)
            else:
                add(h) # subheading belongs to the source main chapter
            continue
        if tag in ("figure","hr","style","link","meta"):
            skipped[tag]+=1;continue
        if tag=="center" and i==0 and spec["work"]=="derech-mitzvotecha":
            skipped["navigation"]+=1;continue
        if tag=="div" and i==0 and (spec["work"] in ("derech-mitzvotecha","shaarei-orah-chabad")):
            # Hand-reviewed first navigation bar, not a textual paragraph.
            if len(clean_text(node))>150: raise ValueError("unexpected navigation")
            skipped["navigation"]+=1;continue
        if tag=="ol" and "references" in cls.split():
            section=page_label+" · Wikisource editorial notes"
            for li in node.xpath("./li"):
                add(clean_text(li))
            continue
        if tag not in ("p","dl","ul","ol","div","blockquote","center"):
            raise ValueError(f"unreviewed rendered block {tag}: {parsed['title']}")
        add(clean_text(node))
    if spec["work"]=="netzach-yisrael":
        if len(main_headings)!=64 or main_headings[0]!="הקדמה" or not all(h.startswith("פרק ") for h in main_headings[1:]):
            raise ValueError("Netzach chapter inventory drift")
    if not chapters or sum(len(v) for v in chapters.values())<1:
        raise ValueError("no text")
    return chapters,dict(main_headings=main_headings,blocks=sum(len(v) for v in chapters.values()),skipped=dict(skipped))

def source_attachment(out,rev,title,wikitext):
    raw=wikitext.encode("utf-8")
    path=f"audit/judaica_witnesses/wikisource-he/{rev}.wikitext"
    dest=out/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(raw)
    return dict(revision=rev,title=title,permalink=permanent(rev),history=history(title),path=path,sha256=digest(raw),bytes=len(raw))

def build(out,cache=None,index_cache=None):
    out=Path(out)
    # Live rights checked by publisher; cache is only pre-fetched source evidence
    # for local preparation, never a separate inferred licence.
    live=rights()
    revs=sorted({r for spec in SPECS for r,_,_ in spec["pages"]})
    def parse(r):
        return json.loads((Path(cache)/f"{r}.json").read_text()) if cache else parse_revision(r)
    if cache:
        parsed={r:parse(r) for r in revs}
    else:
        with ThreadPoolExecutor(max_workers=4) as pool:
            parsed=dict(zip(revs,pool.map(parse,revs)))
    rows=[]
    audits=[]
    for spec in SPECS:
        root_records=[]
        for pageid,rev,title in spec["roots"]:
            s=root_revision(pageid,rev,title)
            root_records.append(source_attachment(out,rev,title,s))
        pages=[]
        text={}
        page_audit=[]
        for rev,title,part in spec["pages"]:
            p=parsed[rev]
            if p["revid"]!=rev or p["title"]!=title:
                raise ValueError("wrong source revision "+title)
            raw=source_attachment(out,rev,title,p["wikitext"])
            pages.append(raw)
            chapters,metrics=render(p,spec,part)
            if len(spec["pages"])==1:
                text.update(chapters)
            else:
                # A nested map retains page/discourse identity before paragraph
                # numbering without interpreting it as canonical alignment.
                text[part]=chapters
            page_audit.append(dict(revision=rev,title=title,**metrics))
        source_id="wikisource-he-"+digest(",".join(str(r) for r,_,_ in spec["pages"]).encode())[:12]
        path=f"authors/{spec['author']}/works/{spec['work']}/{source_id}/he-json.json"
        payload=dict(title=spec["title"],heTitle=spec["heTitle"],language="he",versionTitle=spec["version"],
                     licence=LICENCE,sectionNames=["Source page or heading","Paragraph"],text=text,
                     source_pages=pages,index_pages=root_records,source_scope=spec["scope"],source_note="Text-only extraction; navigation, CSS, images and layout omitted; footnotes/editorial notes retained as separate labelled content.")
        data=dump(payload)
        dest=out/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
        def strings(n):
            if isinstance(n,str):yield n
            elif isinstance(n,list):
                for v in n:yield from strings(v)
            elif isinstance(n,dict):
                for v in n.values():yield from strings(v)
        leaves=list(strings(text))
        pointing_stats=pointing({"text":{str(i):s for i,s in enumerate(leaves)}})
        credit=(f"{spec['author_name']}, {spec['title']}; Hebrew Wikisource contributors, {LICENCE}, {LICENSE_URL}; "
                +" | ".join(x["permalink"]+"; "+x["history"] for x in pages)
                +"; extracted text, source headings, notes and paragraph breaks; images, navigation and CSS omitted.")
        row=dict(id="wiki-he-"+spec["work"],kind="wikisource-he",title=spec["title"],heTitle=spec["heTitle"],
                 author=spec["author"],author_name=spec["author_name"],work=spec["work"],source_id=source_id,
                 variant="he-json",language="he",licence=LICENCE,tier="B",path=path,sha256=digest(data),bytes=len(data),
                 credit=credit,source_url=permanent(spec["roots"][0][1]),version=spec["version"],categories=spec["categories"],
                 pointing=pointing_stats,nonempty_segments=len(leaves),empty_segments=0,scope=spec["scope"],
                 source_pages=pages,index_pages=root_records,source_licence_url=LICENSE_URL)
        rows.append(row)
        audits.append(dict(id=row["id"],pages=page_audit,source_scope=spec["scope"],source_revisions=[x["revision"] for x in pages],
                           nonempty_segments=len(leaves)))
    return rows,dict(wikisource_rights=live,works=audits)

if __name__=="__main__":
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path);parser.add_argument("registry",type=Path);parser.add_argument("audit",type=Path)
    parser.add_argument("--cache",type=Path)
    a=parser.parse_args();rows,audit=build(a.output,a.cache)
    a.registry.write_bytes(dump({"works":rows}));a.audit.write_bytes(dump(audit))
    for r in rows:print(r["title"],len(r["source_pages"]),"pages",r["nonempty_segments"],"reader segments",r["bytes"],"bytes")
