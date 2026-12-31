"""Reproducible, file-licensed Be'eri Talmud HTML transcriptions.

The official chapter layouts mix Hebrew and Aramaic, with inline glosses.
Blank-line groups are reader references, not invented daf or halakhah numbers.
The linked Commons file is evidence for the grant, not an imported facsimile.
"""
import argparse,json,re,unicodedata
from pathlib import Path
from urllib.parse import urlencode,quote,unquote
from otzar_acquire import get,dump,sha,marks
from otzar_wikisource import (LICENSE,EVIDENCE,_parse_html,_norm_inline,_line_text,
                              _heading,reviewed_page,payload,page_url)
COMMONS="commons.wikimedia.org"
BOOKS={
 ("בבלי","ברכות"):("talmud","Talmud","bavli-berakhot","Berakhot",9,(1,2,4,5)),
 ("ירושלמי","ברכות"):("anonymous","Anonymous","jerusalem-talmud-berakhot","Jerusalem Talmud Berakhot",9,tuple(range(1,9))),
 ("ירושלמי","תענית"):("anonymous","Anonymous","jerusalem-talmud-taanit","Jerusalem Talmud Taanit",4,(1,2,3)),
 ("ירושלמי","מועד קטן"):("anonymous","Anonymous","jerusalem-talmud-moed-katan","Jerusalem Talmud Moed Katan",3,(3,)),
}
ORDINALS=("ראשון","שני","שלישי","רביעי","חמישי","ששי","שביעי","שמיני","תשיעי")
LETTERS="אבגדהוזחט"
SCHEME="beeri-talmud-chapter-layout"
def bare(text):
    return "".join(c for c in unicodedata.normalize("NFD",text) if "א"<=c<="ת")
def page_title(kind,book,chapter):
    return f"{kind} {book} פרק {LETTERS[chapter-1]} מנוקד ומעוצב"
def commons_url(file):
    return "https://commons.wikimedia.org/wiki/"+quote(file.replace(" ","_"),safe=":")
def grant(p,title):
    i=p["imageinfo"][0];e=i["extmetadata"]
    desc=e["ImageDescription"]["value"];artist=e["Artist"]["value"]
    file=p["title"]
    if (not re.fullmatch(r"File:(BAVLI|YERUSHALMI) \d{2} .+\.pdf",file)
        or e["LicenseShortName"]["value"]!="CC BY-SA 3.0"
        or e["LicenseUrl"]["value"].rstrip("/")!="https://creativecommons.org/licenses/by-sa/3.0"
        or "Dan Be'eri" not in artist or "vowelized" not in desc
        or not any(u["wiki"]=="he.wikisource.org" and u["title"].replace("_"," ")==title for u in p.get("globalusage",[]))
        or not re.fullmatch(r"[a-f0-9]{40}",i["sha1"])):
        raise ValueError("unapproved Beeri file-specific source grant")
    return dict(file=file,url=commons_url(file),sha1=i["sha1"],licence="CC-BY-SA-3.0",
                description_sha256=sha(desc.encode()),page=title)
def verify_grants(grants):
    files="|".join(g["file"] for g in grants)
    url="https://"+COMMONS+"/w/api.php?"+urlencode(dict(action="query",titles=files,
          prop="imageinfo|globalusage",iiprop="sha1|extmetadata",gulimit=100,format="json",formatversion=2))
    data=json.loads(get(url,COMMONS))
    if "continue" in data:raise ValueError("incomplete grant response")
    found={p["title"]:p for p in data["query"]["pages"]}
    if any(grant(found[g["file"]],g["page"])!=g for g in grants):
        raise ValueError("Beeri grant changed")
def lines(node):
    children=list(node)
    if node.tag!="div" or len(children)!=1 or children[0].tag!="div" or children[0].get("class")!="poem":
        raise ValueError("unreviewed Beeri poem structure")
    out=[]
    if (children[0].text or "").strip():raise ValueError("unexpected leading text")
    for part in children[0]:
        if part.tag=="p":
            out.extend(_norm_inline(x) for x in _line_text(part,"\x00").split("\x00"));out.append("")
        elif part.tag in ("div","br") and not part.text_content().strip():
            out.append("")
            if part.get("id"):out.append("["+part.get("id")+"]")
        else:raise ValueError("unreviewed Beeri inner layout")
        if (part.tail or "").strip():out.append(_norm_inline(part.tail))
    return out
def descendants(n):
    yield n
    for c in n:
        yield from descendants(c)
def select(rendered,selection):
    kind,book,chapter=selection["talmud"],selection["tractate"],selection["chapter"]
    root=_parse_html(rendered);nodes=list(root)
    if not nodes or nodes[0].tag!="figure":raise ValueError("missing edition figure")
    filenames=[unquote(n.get("href","")).split(":")[-1].replace("_"," ") for n in descendants(nodes[0]) if n.tag=="a"]
    if selection["file"].removeprefix("File:") not in filenames:raise ValueError("wrong source file")
    first=lines(nodes[1])
    if len(first)<3 or not bare(first[0]).startswith(bare("תלמוד "+kind)) or bare(first[1])!=bare("מסכת "+("תעניות" if book=="תענית" else book)+" פרק "+ORDINALS[chapter-1]) or first[2]!="פרק זה בתלמוד "+("הירושלמי" if kind=="בבלי" else "הבבלי"):
        raise ValueError("unverified internal chapter heading")
    blocks=[]
    def add(ls,heading=None):
        grouped=[];group=[]
        for line in ls+[""]:
            if line:group.append(line)
            elif group:grouped.append(" ".join(group));group=[]
        if heading:
            if not grouped:raise ValueError("empty source heading")
            grouped[0]=heading+" "+grouped[0]
        blocks.extend(grouped)
    add(first[3:])
    heading=None
    for n in nodes[2:]:
        if n.get("class")=="toc":continue
        h=_heading(n)
        if h:
            label=bare(h)
            base=bare("תעניות" if book=="תענית" else book)+LETTERS[chapter-1]
            if heading is not None or not (label.startswith(base) or label.startswith("משנה"+base)):raise ValueError("unreviewed source heading")
            heading=h;continue
        if n.tag=="div" and n.get("class")=="mw-heading mw-heading1" and "הרב דן בארי" in n.text_content():continue
        if n.tag=="p" and (not n.text_content().strip() or n.text_content().startswith("פרק זה מתוך מהדורת התלמוד")):continue
        if heading is None:raise ValueError("unexpected source prose container")
        add(lines(n),heading);heading=None
    if heading is not None or len(blocks)<10:raise ValueError("incomplete text selection")
    return blocks
def validate_row(r):
    s=r["source_structure"];kind,book=s["talmud"],s["tractate"]
    author,name,work,title,expected,chapters=BOOKS[(kind,book)]
    if (r["author"],r["author_name"],r["work"],r["title"],r["source_id"])!=(author,name,work,title,"hewikisource-beeri") or s["expected_chapters"]!=expected or s["chapter_coverage"]!=list(chapters):
        raise ValueError("Beeri work identity")
    gs=s["file_grants"]
    if len(gs)!=len(chapters) or len(r["pages"])!=len(chapters):raise ValueError("missing chapters or file grants")
    for c,p,g in zip(chapters,r["pages"],gs):
        if (p["key"]!=str(c) or p["title"]!=page_title(kind,book,c) or g["page"]!=p["title"]
            or p["selection"]!=dict(kind="beeri-talmud",talmud=kind,tractate=book,chapter=c,file=g["file"])
            or g["licence"]!="CC-BY-SA-3.0" or g["url"]!=commons_url(g["file"])
            or not re.fullmatch(r"[a-f0-9]{40}",g["sha1"]) or not re.fullmatch(r"[a-f0-9]{64}",g["description_sha256"])):
            raise ValueError("chapter grant mismatch")
    if r["index_title"]!=r["pages"][0]["title"] or r["index_revision"]!=r["pages"][0]["revision"]:
        raise ValueError("missing leading chapter pin")
def stage(cache,inventory,output,registry):
    from otzar_publish import validate
    files=inventory["query"]["pages"];rows=[]
    for (kind,book),(author,name,work,title,expected,chapters) in BOOKS.items():
        pairs=[];grants=[]
        for c in chapters:
            t=page_title(kind,book,c)
            candidates=[p for p in files if any(u["wiki"]=="he.wikisource.org" and u["title"].replace("_"," ")==t for u in p.get("globalusage",[]))]
            if len(candidates)!=1:raise ValueError("ambiguous file identity")
            g=grant(candidates[0],t);grants.append(g)
            p=json.loads((cache/(sha(t.encode())+".json")).read_bytes())
            if p["title"]!=t:raise ValueError("wrong cache title")
            rev,blocks=reviewed_page(p,str(c),selection=dict(kind="beeri-talmud",talmud=kind,tractate=book,chapter=c,file=g["file"]))
            pairs.append((rev,p,blocks))
        index,first,_=pairs[0];url=page_url(first["title"],first["revid"]);sid="hewikisource-beeri"
        blocks=[b for _,_,bs in pairs for b in bs]
        scope=f"{len(chapters)}/{expected} source chapters ({', '.join(map(str,chapters))}); {len(blocks)} editorial layout groups. Native headings and daf markers retained in text, not inferred passage alignment. Source vocalization and inline editorial glosses retained. No PDF text or facsimile imported; no independent proofreading."
        if len(chapters)<expected:scope="Partial witness. "+scope
        credit=f"Dan Be’eri, vocalization and layout; Hebrew Wikisource contributors, CC BY-SA 4.0; {url}. Source chapter grants CC BY-SA 3.0: "+", ".join(g["url"] for g in grants)+". Individual revision/history links in sourcePages; text extracted, navigation removed, blank-line groups normalized."
        struct=dict(section_names=["Section","Paragraph"],source_address_scheme=SCHEME,talmud=kind,tractate=book,chapter_coverage=list(chapters),expected_chapters=expected,file_grants=grants)
        r=dict(id=work+"-beeri-wikisource",author=author,author_name=name,work=work,source_id=sid,variant="he-json",title=title,heTitle=kind+" "+book,provider="wikisource",language="he",licence=LICENSE,tier="B",version="Dan Be’eri; vocalized Hebrew Wikisource layout",quality="transcription",categories=["Talmud"],scope=scope,edition_review=scope,source_url=url,index_title=first["title"],index_revision=first["revid"],rights_evidence=EVIDENCE,credit=credit,pages=[x[0] for x in pairs],pointing=marks(blocks),pointing_provenance="source editorial vocalization; not independently reviewed",nonempty_segments=len(blocks),empty_segments=0,path=f"authors/{author}/works/{work}/{sid}/he-json.json",source_structure=struct)
        raw=payload(r,[x[1] for x in pairs]);r.update(sha256=sha(raw),bytes=len(raw));validate(r)
        p=output/r["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(r)
        print(title,r["bytes"],r["pointing"],len(blocks),flush=True)
    registry.write_bytes(dump(dict(schema=1,works=rows)))
if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("cache","inventory","output","registry"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();stage(a.cache,json.loads(a.inventory.read_bytes()),a.output,a.registry)
