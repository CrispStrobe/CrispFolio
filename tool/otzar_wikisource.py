"""Edition-reviewed Hebrew Wikisource rendered-page acquisition.

Store per-page revision and normalized block digest, and archive source URLs and
history links with each text. An oldid alone does not freeze transcluded
templates: publication fails on any changed normalized content.
"""
from __future__ import annotations
import argparse, html as escaping, json, re, time
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import urlencode, quote
from otzar_acquire import get, sha, dump, marks

HOST="he.wikisource.org"
BASE=f"https://{HOST}/w/api.php?"
LICENSE="CC-BY-SA-4.0"
EVIDENCE="https://creativecommons.org/licenses/by-sa/4.0/"
TERMS="https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use"
PBY_BASE="https://raw.githubusercontent.com/projectbenyehuda/public_domain_dump/5e4277fead7b565f32cc4b352abd3565023a77d8"
PBY_LICENSE=PBY_BASE+"/LICENSE"

def api(params):
    url=BASE+urlencode(dict(params,format="json",formatversion=2))
    for i in range(3):
        try:return json.loads(get(url,HOST,user_agent="CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio)"))
        except Exception:
            if i==2:raise
            time.sleep(2**i)

def page_url(title,rev):
    return f"https://{HOST}/w/index.php?"+urlencode({"title":title,"oldid":rev})

def history_url(title):
    return f"https://{HOST}/w/index.php?"+urlencode({"title":title,"action":"history"})

def source_page(title,rev=None):
    query={"action":"parse","prop":"text|revid|displaytitle","disableeditsection":1,"disablelimitreport":1}
    query.update({"oldid":rev} if rev else {"page":title})
    p=api(query)["parse"]
    if p["title"]!=title or (rev and p["revid"]!=rev):raise ValueError("page identity changed")
    return p

def extract(rendered):
    from lxml import html
    root=html.fromstring(rendered)
    # CSS, navigation, edit controls and dynamically generated TOCs only.
    for el in root.xpath('//style|//script|//noscript|//div[@id="toc"]|//*[@role="navigation"]|//*[contains(concat(" ",normalize-space(@class)," ")," mw-editsection ") or contains(concat(" ",normalize-space(@class)," ")," noprint ") or contains(concat(" ",normalize-space(@class)," ")," flatToc ") or contains(concat(" ",normalize-space(@class)," ")," mw-cite-backlink ")]'):
        if el.getparent() is not None:el.drop_tree()
    # Radak letter-page navigation and explicit empty-entry templates.
    for el in list(root):
        if el.tag!="div":continue
        txt=el.text_content().strip()
        if (len(txt)<150 and ("·" in txt and ("ספר השרשים" in txt or "ספר מכלול" in txt))) or txt.startswith("ערך זה לא נשלם עדיין"):
            el.drop_tree()
    for el in root.xpath('//*[contains(concat(" ",normalize-space(@class)," ")," error ")]'):
        raise ValueError("rendered template error")
    # Render source blocks in order. Retain footnotes as labelled numbered
    # list items, tables as rows, and inline page markers as literal text.
    def norm(s):return re.sub(r"\s+"," ",s).strip()
    def inline(e):
        text=e.text or ""
        for child in e:
            if not isinstance(child.tag,str):pass
            elif child.tag=="br":text+=" "
            elif child.tag=="img":text+=child.get("alt","")
            elif child.tag in {"p","div","li","dd","dt"}:text+=" "+inline(child)+" "
            else:text+=inline(child)
            text+=child.tail or ""
        return text
    out=[]
    def add(s):
        s=norm(s)
        if s and not re.fullmatch(r"[\s←→<>·]+",s):out.append(s)
    def walk(e):
        if not isinstance(e.tag,str):return
        if e.tag in {"p","h1","h2","h3","h4","h5","h6","pre","dt","dd","li","blockquote","center"}:
            add(inline(e));return
        if e.tag=="tr":
            add(" | ".join(norm(inline(x)) for x in e if x.tag in {"td","th"}));return
        if e.tag=="ol" and "references" in (e.get("class") or "").split():
            for n,x in enumerate(e,1):
                if x.tag=="li":add(f"[{n}] {inline(x)}")
            return
        if e.tag in {"div","table","tbody","thead","tfoot","ul","ol","dl","section","article"}:
            if e.text and e.text.strip():add(e.text)
            for x in e:
                walk(x)
                if x.tail and x.tail.strip():add(x.tail)
        else:add(inline(e))
    walk(root)
    if not out:raise ValueError("empty rendered transcription")
    return out

def reviewed_page(p,key):
    blocks=extract(p["text"])
    n=marks(blocks)["hebrew_script_words"]
    if n<20:raise ValueError("insubstantial page: "+p["title"])
    return dict(title=p["title"],revision=p["revid"],key=key,
                url=page_url(p["title"],p["revid"]),history=history_url(p["title"]),
                blocks=len(blocks),words=n,sha256=sha(dump(blocks))),blocks

def payload(row,pages):
    if len(pages)!=len(row["pages"]):raise ValueError("page count drift")
    text={}
    for expected,p in zip(row["pages"],pages):
        got,blocks=reviewed_page(p,expected["key"])
        if got!=expected:raise ValueError("revision or normalized text drift: "+expected["title"])
        if got["key"] in text:raise ValueError("duplicate reference key")
        text[got["key"]]=[escaping.escape(s,quote=False) for s in blocks]
    return dump(dict(title=row["title"],heTitle=row["heTitle"],language="he",
        versionTitle=row["version"],versionSource=row["source_url"],license=LICENSE,
        sectionNames=["Section","Paragraph"],text=text,sourcePages=row["pages"],
        credit=row["credit"],licenceUrl=EVIDENCE,modifications="HTML navigation/CSS removed; normalized whitespace; source blocks segmented, tables flattened, editorial notes retained."))

def verify_rights():
    v=api({"action":"query","meta":"siteinfo","siprop":"rightsinfo"})["query"]["rightsinfo"]
    if not v["url"].startswith(EVIDENCE) or "4.0" not in v["text"]:raise ValueError("Wikisource licence changed")

def fetch_payload(row):
    with ThreadPoolExecutor(max_workers=4) as ex:
        pages=list(ex.map(lambda p:source_page(p["title"],p["revision"]),row["pages"]))
    return payload(row,pages)

def fetch_pby(row):
    url=row["source_url"]
    if not url.startswith(PBY_BASE+"/txt/"):raise ValueError("not pinned PBY dump")
    if b"public domain" not in get(PBY_LICENSE,"raw.githubusercontent.com").lower():raise ValueError("PBY licence changed")
    return get(url,"raw.githubusercontent.com")
