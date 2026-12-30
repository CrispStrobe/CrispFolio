"""Edition-reviewed Hebrew Wikisource rendered-page acquisition.

Store per-page revision and normalized block digest, and archive source URLs and
history links with each text. An oldid alone does not freeze transcluded
templates: publication fails on any changed normalized content.
"""
from __future__ import annotations
import argparse, html as escaping, json, re, time, subprocess, threading
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import urlencode, quote, urlsplit
from html.parser import HTMLParser
from otzar_acquire import get, sha, dump, marks

try:
    from lxml import html as _lxml_html
except ModuleNotFoundError:  # pragma: no cover - stdlib-only CI environment
    _lxml_html = None

_VOID_TAGS = frozenset({
    "area", "base", "br", "col", "embed", "hr", "img", "input",
    "link", "meta", "param", "source", "track", "wbr",
})


class _StdNode:
    __slots__ = ("tag", "attrib", "text", "tail", "children", "parent")

    def __init__(self, tag, attrib=None, parent=None):
        self.tag = tag
        self.attrib = dict(attrib or ())
        self.text = None
        self.tail = None
        self.children = []
        self.parent = parent

    def get(self, key, default=None):
        return self.attrib.get(key, default)

    def getparent(self):
        return self.parent

    def drop_tree(self):
        parent = self.parent
        if parent is None:
            return
        idx = parent.children.index(self)
        if self.tail:
            if idx > 0:
                prev = parent.children[idx - 1]
                prev.tail = (prev.tail or "") + self.tail
            else:
                parent.text = (parent.text or "") + self.tail
        parent.children.pop(idx)
        self.parent = None

    def text_content(self):
        parts = []
        if self.text:
            parts.append(self.text)
        for child in self.children:
            parts.append(child.text_content())
            if child.tail:
                parts.append(child.tail)
        return "".join(parts)

    def __iter__(self):
        return iter(self.children)

    def _descendants(self):
        out = []
        def walk(node):
            out.append(node)
            for child in node.children:
                walk(child)
        walk(self)
        return out

    def xpath(self, expr):
        nodes = self._descendants()
        if "mw-editsection" in expr:
            drop_classes = {"mw-editsection", "noprint", "flatToc", "mw-cite-backlink"}
            return [
                n for n in nodes
                if n.tag in {"style", "script", "noscript"}
                or (n.tag == "div" and n.get("id") == "toc")
                or n.get("role") == "navigation"
                or bool(drop_classes & set((n.get("class") or "").split()))
            ]
        if '" error "' in expr:
            return [n for n in nodes if "error" in (n.get("class") or "").split()]
        raise NotImplementedError(expr)


class _StdHTMLBuilder(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = _StdNode("document")
        self.stack = [self.root]

    def handle_starttag(self, tag, attrs):
        node = _StdNode(tag.lower(), attrs, parent=self.stack[-1])
        self.stack[-1].children.append(node)
        if node.tag not in _VOID_TAGS:
            self.stack.append(node)

    def handle_startendtag(self, tag, attrs):
        node = _StdNode(tag.lower(), attrs, parent=self.stack[-1])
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
    if len(parser.root.children) == 1 and not (parser.root.text and parser.root.text.strip()):
        child = parser.root.children[0]
        child.parent = None
        return child
    return parser.root

HOST="he.wikisource.org"
BASE=f"https://{HOST}/w/api.php?"
WIKI_HOSTS={"he":HOST,"en":"en.wikisource.org"}
LICENSE="CC-BY-SA-4.0"
EVIDENCE="https://creativecommons.org/licenses/by-sa/4.0/"
TERMS="https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use"
PBY_BASE="https://raw.githubusercontent.com/projectbenyehuda/public_domain_dump/5e4277fead7b565f32cc4b352abd3565023a77d8"
PBY_LICENSE=PBY_BASE+"/LICENSE"

# Multiple editions are downloaded in parallel by the outer publisher. A
# process-wide gate avoids multiplying that concurrency by the page pools.
# A global cooldown on transient responses prevents a retry stampede.
_WIKI_SLOTS=threading.BoundedSemaphore(2)
_WIKI_CLOCK=threading.Lock()
_WIKI_NEXT=0.0
_WIKI_INTERVAL=0.6
_WIKI_RETRIES=6

def _wiki_request(url):
    global _WIKI_NEXT
    with _WIKI_SLOTS:
        with _WIKI_CLOCK:
            delay=max(0.0,_WIKI_NEXT-time.monotonic())
            if delay:time.sleep(delay)
            _WIKI_NEXT=time.monotonic()+_WIKI_INTERVAL
        host=urlsplit(url).hostname
        if host not in WIKI_HOSTS.values():raise ValueError("unapproved Wikisource host")
        return json.loads(get(url,host,user_agent="CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio)"))

def _transient_wiki_error(error):
    # curl -f uses exit 22 for HTTP errors. Retry only transient status codes,
    # never authentication/access denials or absent revisions.
    if not isinstance(error,subprocess.CalledProcessError):return False
    if error.returncode in {5,6,7,18,28,35,52,55,56}:return True
    if error.returncode==22:
        diagnostic=(error.stderr or b"")
        if isinstance(diagnostic,bytes):diagnostic=diagnostic.decode(errors="replace")
        return bool(re.search(r"\b(?:429|500|502|503|504)\b",diagnostic))
    return False

def _wiki_cooldown(seconds):
    global _WIKI_NEXT
    with _WIKI_CLOCK:_WIKI_NEXT=max(_WIKI_NEXT,time.monotonic()+seconds)

def api(params,host=HOST):
    if host not in WIKI_HOSTS.values():raise ValueError("unapproved Wikisource host")
    url=f"https://{host}/w/api.php?"+urlencode(dict(params,format="json",formatversion=2))
    for i in range(_WIKI_RETRIES):
        try:
            data=_wiki_request(url)
        except subprocess.CalledProcessError as e:
            if i==_WIKI_RETRIES-1 or not _transient_wiki_error(e):
                diagnostic=e.stderr.decode(errors="replace") if isinstance(e.stderr,bytes) else str(e.stderr or "")
                raise RuntimeError("Wikisource request failed: "+diagnostic[:300]+"; "+url) from e
        else:
            error=data.get("error",{})
            if error.get("code") not in {"maxlag","ratelimited","readonly"}:return data
            if i==_WIKI_RETRIES-1:raise RuntimeError("Wikisource transient API error persisted: "+str(error.get("code")))
        _wiki_cooldown(min(60,4*2**i))


def page_url(title,rev,host=HOST):
    return f"https://{host}/w/index.php?"+urlencode({"title":title,"oldid":rev})

def history_url(title,host=HOST):
    return f"https://{host}/w/index.php?"+urlencode({"title":title,"action":"history"})

def source_page(title,rev=None,host=HOST):
    query={"action":"parse","prop":"text|revid|displaytitle","disableeditsection":1,"disablelimitreport":1}
    query.update({"oldid":rev} if rev else {"page":title})
    p=api(query,host)["parse"]
    if p["title"]!=title or (rev and p["revid"]!=rev):raise ValueError("page identity changed")
    return p

from functools import lru_cache

@lru_cache(maxsize=8)
def malbim_lexical_blocks(rendered):
    """Parse each chapter once; preserve explicit verse identities and fail
    closed on any ambiguous or drifting lexical wrapper."""
    root=_parse_html(rendered)
    def norm(s):return re.sub(r"\s+"," ",s).strip()
    def descendants(n):
        for child in n:
            if isinstance(child.tag,str):
                yield child
                yield from descendants(child)
    def inline(e):
        text=e.text or ""
        for child in e:
            if not isinstance(child.tag,str):pass
            elif child.tag=="br":text+=" "
            elif child.tag in {"p","div","li","dd","dt"}:text+=" "+inline(child)+" "
            elif child.tag not in {"style","script","noscript","link"}:text+=inline(child)
            text+=child.tail or ""
        return text
    verse=None;counts={};hits={}
    for n in descendants(root):
        if n.tag=="h2":
            verse=norm(n.text_content());counts[verse]=counts.get(verse,0)+1
        elif n.tag=="h4" and norm(n.text_content())=="ביאור המילות":
            hits.setdefault(verse,[]).append(n)
    out={}
    for verse,hs in hits.items():
        if not verse or not verse.startswith("פסוק ") or counts.get(verse)!=1 or len(hs)!=1:
            continue
        heading=hs[0];wrapper=heading.getparent()
        if wrapper is not None and "mw-heading" in (wrapper.get("class") or "").split():
            heading=wrapper;wrapper=wrapper.getparent()
        if (wrapper is None or wrapper.tag!="div" or not list(wrapper) or list(wrapper)[0] is not heading
                or (wrapper.text or "").strip() or
                any(n is not hs[0] and not (n.tag=="h3" and norm(n.text_content())=="דרך הפשוט")
                    for n in descendants(wrapper) if n.tag in {"h2","h3","h4","h5","h6"})):
            continue
        heading.drop_tree()
        text=norm(inline(wrapper))
        if text:out[verse]=(text,)
    return out


# Tosefta selectors deliberately distinguish the source's native chapter and
# halakhah labels from editorial layout groups. Never guess a halakhah number.
def _norm_inline(s):
    return re.sub(r"\s+", " ", s).strip()


def _heading(n):
    if n.tag in {"h2", "h3", "h4"}:
        return _norm_inline(n.text_content())
    if n.tag == "div" and "mw-heading" in (n.get("class") or "").split():
        children = [c for c in n if c.tag in {"h2", "h3", "h4"}]
        if len(children) == 1:
            return _norm_inline(children[0].text_content())
    return None


def _line_text(e, separator="\n"):
    text=e.text or ""
    for child in e:
        if not isinstance(child.tag,str):pass
        elif child.tag == "br":text += separator
        elif child.tag == "style":pass  # rendered CSS, never body text
        elif child.tag in {"script", "noscript"}:raise ValueError("unexpected text layout")
        else:text += _line_text(child, separator)
        text += child.tail or ""
    return text


@lru_cache(maxsize=8)
def tosefta_beeri_chapters(rendered):
    root = _parse_html(rendered)
    out = {}
    children = list(root)
    for i, outer in enumerate(children[:-1]):
        heading = _heading(outer)
        if not heading or not heading.startswith("תּוֹסֶפְתָּא"):
            continue
        candidate = children[i+1]
        poems = [c for c in candidate if c.tag == "div" and c.get("class") == "poem"]
        if len(poems) != 1 or len(list(candidate)) != 1 or (candidate.text or "").strip():
            continue
        poem = poems[0]
        parts = list(poem)
        if len(parts) != 1 or parts[0].tag != "p" or (poem.text or "").strip():
            raise ValueError("unreviewed vocalized Tosefta poem container")
        lines = [_norm_inline(x) for x in _line_text(parts[0], "\x00").split("\x00")]
        while lines and not lines[0]:lines.pop(0)
        if not lines or not re.fullmatch(r"פֶּרֶק [א-ת]+", lines[0]):
            raise ValueError("missing explicit internal chapter heading")
        label = lines.pop(0)
        if label in out:raise ValueError("duplicate chapter heading")
        groups=[];group=[]
        for line in lines:
            if line:group.append(line)
            elif group:groups.append(" ".join(group));group=[]
        if group:groups.append(" ".join(group))
        if not groups:raise ValueError("empty vocalized Tosefta chapter")
        out[label]=(heading,tuple(groups))
    return out


@lru_cache(maxsize=8)
def tosefta_halakhot(rendered):
    """Only top-level explicit halakhah headings whose children are prose.
    Index links, mixed commentary and unsupported wrappers are not text.
    Return a separate key even for an empty/unsupported section to audit gaps.
    """
    root = _parse_html(rendered)
    out={};children=list(root)
    for i, node in enumerate(children):
        heading=_heading(node)
        if not heading or not re.fullmatch(r"הלכה [א-ת\"׳״']+",heading):continue
        if heading in out:raise ValueError("duplicate halakhah heading")
        prose=[];valid=True
        for x in children[i+1:]:
            if _heading(x) is not None:break
            text=_norm_inline(_line_text(x))
            if not text:continue
            if x.tag!="p" or any(y.tag in {"table","div","ol","ul","h2","h3","h4"} for y in x):
                valid=False;break
            # A link-only or editorial navigation paragraph is not a witness.
            if text.startswith(("הלכה ","ראו גם", "קישורים חיצוניים")) or (len(list(x))==1 and list(x)[0].tag=="a" and not (x.text or "").strip()):
                valid=False;break
            prose.append(text)
        out[heading]=(" ".join(prose),) if valid and prose else ()
    return out

def extract(rendered,selection=None):
    if selection and selection.get("kind")=="beeri-talmud":
        from otzar_beeri import select
        return select(rendered,selection)
    if selection and selection.get("kind") in {"zuck-numbered", "zuck-heading"}:
        from otzar_tosefta import zuck_select
        return zuck_select(rendered,selection)
    if selection and selection.get("kind")=="beeri-chapter":
        found=tosefta_beeri_chapters(rendered).get(selection.get("value"))
        if not found or found[0]!=selection.get("outer_heading"):
            raise ValueError("unverified Beeri chapter identity")
        return list(found[1])
    if selection and selection.get("kind")=="tosefta-halakhah":
        blocks=tosefta_halakhot(rendered).get(selection.get("value"))
        if not blocks:raise ValueError("missing or unreviewed halakhah")
        return list(blocks)
    if selection and selection.get("kind")=="malbim-lexical":
        blocks=malbim_lexical_blocks(rendered).get(selection.get("value"))
        if not blocks:raise ValueError("ambiguous, missing or unreviewed Malbim lexical verse")
        return list(blocks)
    root=_parse_html(rendered)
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
    if selection is None:
        walk(root)
    elif selection.get("kind")=="heading":
        # Exact top-level h2 delimiter. The heading serves as the reader key,
        # not a duplicated paragraph. Preserve all content until the next h2.
        def heading(n):
            if n.tag=="h2":return norm(n.text_content())
            if n.tag=="div" and "mw-heading" in (n.get("class") or "").split():
                h=[c for c in n if c.tag=="h2"]
                if len(h)==1:return norm(h[0].text_content())
            return None
        children=list(root)
        matches=[i for i,n in enumerate(children) if heading(n)==selection.get("value")]
        if len(matches)!=1:raise ValueError("heading identity changed")
        i=matches[0]
        for n in children[i+1:]:
            if heading(n) is not None:break
            walk(n)
    elif selection=={"kind":"leading-navigation","value":"ביאור הלכה • על שולחן ערוך אורח חיים"}:
        children=list(root)
        # Exact reviewed Biur Halacha leaf layout: one leading navigation div.
        # Its text is never a commentary or a source section.
        if (not children or children[0].tag!="div" or
                selection["value"] not in norm(children[0].text_content()) or
                len(norm(children[0].text_content()))>100):
            raise ValueError("unreviewed leading navigation layout")
        for n in children[1:]:walk(n)
    elif selection.get("kind")=="proofread-transclusion":
        # ProofreadPage's exact two top-level output containers; first is
        # transcluded text, second is scholarly apparatus. Reject layout drift.
        sections=[n for n in root if n.tag=="div" and "prp-pages-output" in (n.get("class") or "").split()]
        if len(sections)!=2 or selection.get("value") not in ("text","notes"):
            raise ValueError("proofread-page container inventory changed")
        walk(sections[0 if selection["value"]=="text" else 1])
    else:raise ValueError("unknown source selection")
    if not out:raise ValueError("empty rendered transcription")
    return out

def minimum_words(selection):
    if selection and selection.get("kind") in {"malbim-lexical","tosefta-halakhah","zuck-numbered","zuck-heading"}:return 1
    return 3 if selection in ({"kind":"heading","value":"הערות שוליים"},{"kind":"proofread-transclusion","value":"notes"},{"kind":"leading-navigation","value":"ביאור הלכה • על שולחן ערוך אורח חיים"}) else 20

def reviewed_page(p,key,host=HOST,language="he",selection=None):
    if WIKI_HOSTS.get(language)!=host:raise ValueError("unapproved language/host pair")
    blocks=extract(p["text"],selection)
    n=marks(blocks)["hebrew_script_words"] if language=="he" else sum(len(re.findall(r"[A-Za-z]+",b)) for b in blocks)
    if n<minimum_words(selection):raise ValueError("insubstantial page: "+p["title"])
    return dict(title=p["title"],revision=p["revid"],key=key,
                url=page_url(p["title"],p["revid"],host),history=history_url(p["title"],host),
                blocks=len(blocks),words=n,sha256=sha(dump(blocks)),
                **({"selection":selection} if selection else {})),blocks

def payload(row,pages):
    if len(pages)!=len(row["pages"]):raise ValueError("page count drift")
    text={}
    for expected,p in zip(row["pages"],pages):
        got,blocks=reviewed_page(p,expected["key"],row.get("wiki_host",HOST),row.get("language","he"),expected.get("selection"))
        if got!=expected:raise ValueError("revision or normalized text drift: "+expected["title"])
        if got["key"] in text:raise ValueError("duplicate reference key")
        text[got["key"]]=[escaping.escape(s,quote=False) for s in blocks]
    return dump(dict(title=row["title"],heTitle=row["heTitle"],language=row.get("language","he"),
        versionTitle=row["version"],versionSource=row["source_url"],license=LICENSE,
        sectionNames=["Section","Paragraph"],text=text,sourcePages=row["pages"],
        credit=row["credit"],licenceUrl=EVIDENCE,modifications=row.get("modifications", "HTML navigation/CSS removed; normalized whitespace; source blocks segmented, tables flattened, editorial notes retained.")))

def verify_rights(host=HOST):
    v=api({"action":"query","meta":"siteinfo","siprop":"rightsinfo"},host)["query"]["rightsinfo"]
    if not v["url"].startswith(EVIDENCE) or "4.0" not in v["text"]:raise ValueError("Wikisource licence changed")

def fetch_payload(row):
    host=row.get("wiki_host",HOST)
    identities=list(dict.fromkeys((p["title"],p["revision"]) for p in row["pages"]))
    with ThreadPoolExecutor(max_workers=2) as ex:
        parsed=dict(zip(identities,ex.map(lambda p:source_page(*p,host),identities)))
    return payload(row,[parsed[p["title"],p["revision"]] for p in row["pages"]])

def fetch_pby(row):
    url=row["source_url"]
    if not url.startswith(PBY_BASE+"/txt/"):raise ValueError("not pinned PBY dump")
    if b"public domain" not in get(PBY_LICENSE,"raw.githubusercontent.com").lower():raise ValueError("PBY licence changed")
    return get(url,"raw.githubusercontent.com")
