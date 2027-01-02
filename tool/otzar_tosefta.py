"""Edition-pinned direct Tosefta acquisition.

The Beeri layout groups are not halakhot. Zuckermandel native printed
numbers are verified as complete contiguous sequences, never inferred
from paragraph position. Partial chapters/tractates remain explicit.
"""
from __future__ import annotations
import argparse,json,re
from functools import lru_cache
from pathlib import Path
from urllib.parse import urlencode
from otzar_acquire import dump,sha,marks,slug,get
from otzar_wikisource import (_parse_html,_norm_inline,_line_text,_heading,
    tosefta_beeri_chapters,reviewed_page,payload,page_url,EVIDENCE,LICENSE)

COMMONS_TITLE="File:TOSEFTA 02-04 Pea-Demay-Kil'ayim menuqad.pdf"
COMMONS_API="https://commons.wikimedia.org/w/api.php?"+urlencode(dict(action="query",format="json",formatversion=2,titles=COMMONS_TITLE,prop="imageinfo|info",iiprop="sha1|extmetadata|timestamp"))
COMMONS_URL="https://commons.wikimedia.org/wiki/File:TOSEFTA_02-04_Pea-Demay-Kil%27ayim_menuqad.pdf"
COMMONS_SHA1="8138e0a35c4eb343e0289ecdd682ce8c28749833"
BEERI={"פאה":("Peah",4),"דמאי":("Demai",8),"כלאים":("Kilayim",5)}
ZUCK={"פסחים":("Pesachim",10),"מנחות":("Menachot",13),"ערלה":("Orlah",1),"תענית":("Ta'anit",4),"מגילה":("Megillah",4)}
NUMBERS={c:v for c,v in zip("אבגדהוזחטיכלמנסעפצקרשת",(1,2,3,4,5,6,7,8,9,10,20,30,40,50,60,70,80,90,100,200,300,400))}
def number(s):
    if not s or any(c not in NUMBERS for c in s):raise ValueError("invalid Hebrew number")
    vals=[NUMBERS[c] for c in s]
    if vals!=sorted(vals,reverse=True):raise ValueError("invalid Hebrew number order")
    return sum(vals)

def clean(s):
    controls=r"[\u200e\u200f\u202a-\u202e\u2066-\u2069]"
    # Some printed numbered lines use a bidi code rather than a space at
    # the explicit digit/text boundary. Recover only that marked boundary.
    s=re.sub(r"(?<=[0-9])"+controls+r"+(?=[א-ת])", " ", s)
    return _norm_inline(re.sub(controls, "",s))


def commons_grant(data):
    p=data["query"]["pages"][0];i=p["imageinfo"][0];e=i["extmetadata"]
    desc=e["ImageDescription"]["value"]
    if (p["title"]!=COMMONS_TITLE or i["sha1"]!=COMMONS_SHA1 or
        e["LicenseShortName"]["value"]!="CC BY-SA 4.0" or e["LicenseUrl"]["value"].rstrip("/")!=EVIDENCE.rstrip("/") or
        not all(x in desc for x in ("Pe'a, Demay and Kil'ayim", "Dan Be'eri", "Hebrew Wikisource"))):
        raise ValueError("Beeri file-specific grant or identity drift")
    return dict(file=COMMONS_TITLE,url=COMMONS_URL,sha1=COMMONS_SHA1,licence=LICENSE,description_sha256=sha(desc.encode()))

def verify_beeri_grant(expected):
    if commons_grant(json.loads(get(COMMONS_API,"commons.wikimedia.org")))!=expected:
        raise ValueError("Beeri file-specific grant changed")

_NUM=re.compile(r"^(?:([א-ת]+)\s+)?([0-9]{1,3})(?:[.\s])\s*(.*)$")

@lru_cache(maxsize=10)
def zuck_numbered(rendered,chapter,omit_final=""):
    root=_parse_html(rendered);body=[];started=False
    for node in root:
        if _heading(node) is not None:
            if started:break
            continue
        cls=(node.get("class") or "").split()
        if node.tag=="p":ps=[node]
        elif node.tag=="div" and ("prp-pages-output" in cls or "poem" in cls):
            ps=[x for x in node if x.tag=="p"]
            if len(ps)!=len(list(node)):raise ValueError("unknown printed text container")
        elif node.tag=="figure":continue # scan illustrations, not OCR
        elif node.tag=="center" and clean(node.text_content()).startswith(("בדפוס וילנא","סליק")):
            continue # explicit editorial comparison or colophon
        elif started and clean(node.text_content()):raise ValueError("unexpected non-prose after printed text began")
        else:continue
        for p in ps:
            for line in _line_text(p,"\x00").split("\x00"):
                value=clean(line)
                if not value:continue
                m=_NUM.fullmatch(value)
                if not started:
                    if not m or int(m[2])!=1:continue
                    started=True
                body.append(value)
    if omit_final:
        if not body or body[-1]!=omit_final:raise ValueError("expected trailing next-chapter marker changed")
        body.pop()
    result={};part=None
    for line in body:
        m=_NUM.fullmatch(line)
        if m:
            prefix,n,text=m[1],int(m[2]),m[3]
            if n!=len(result)+1 or (prefix and (n!=1 or prefix!=chapter)) or not text:
                raise ValueError("printed halakhah numbering ambiguous")
            part=n;result[part]=[text]
        elif part:result[part].append(line)
        else:raise ValueError("text before first explicit print number")
    if not result:raise ValueError("no explicit numbered text")
    return {str(k):( " ".join(v),) for k,v in result.items()}

@lru_cache(maxsize=8)
def zuck_heading(rendered,chapter):
    root=_parse_html(rendered);result={};part=None;in_chapter=False
    for n in root:
        h=_heading(n)
        if h==chapter:
            if in_chapter:raise ValueError("duplicate chapter heading")
            in_chapter=True;continue
        if not in_chapter:continue
        if h is not None:
            if not h.isdecimal() or int(h)!=len(result)+1:raise ValueError("unexpected printed heading")
            part=h;result[h]=[];continue
        text=clean(_line_text(n))
        if not text:continue
        if n.tag=="div" and text.startswith("סליק פירקא"):break
        if part is None or n.tag!="p":raise ValueError("unexpected numbered text layout")
        result[part].append(text)
    if not result or any(not v for v in result.values()):raise ValueError("missing numbered heading text")
    return {k:(" ".join(v),) for k,v in result.items()}

def zuck_select(rendered,selection):
    chapter=selection["chapter"]
    groups=(zuck_heading(rendered,chapter) if selection["kind"]=="zuck-heading" else
            zuck_numbered(rendered,chapter,selection.get("omit_final","")))
    result=groups.get(selection.get("value"))
    if not result:raise ValueError("missing exact Zuckermandel numbered passage")
    return list(result)



def validate_row(r):
    structure=r["source_structure"];scheme=structure["source_address_scheme"];beeri=scheme=="beeri-chapter-layout-group"
    expected_source="hewikisource-beeri" if beeri else "hewikisource-zuckermandel"
    prefix="תוספתא (בארי)/" if beeri else "תוספתא (צוקרמנדל)/"
    heb=r["index_title"].removeprefix(prefix);catalog=BEERI if beeri else ZUCK
    if r["source_id"]!=expected_source or r["index_title"]!=prefix+heb or heb not in catalog:
        raise ValueError("unapproved Tosefta source identity")
    name,count=catalog[heb]
    if structure["expected_chapters"]!=count or structure["section_names"]!=["Section","Paragraph"] or r["title"]!="Tosefta "+name:
        raise ValueError("source chapter inventory drift")
    chapters=structure["chapter_coverage"]
    if len(set(chapters))!=len(chapters) or not all(type(c) is int and 0<c<=count for c in chapters):
        raise ValueError("invalid chapter coverage")
    expected={}
    for p in r["pages"]:
        sel=p["selection"]
        if beeri:
            if sel["kind"]!="beeri-chapter" or p["title"]!=r["index_title"] or p["key"]!=str(number(sel["value"].split()[-1])):
                raise ValueError("chapter source identity drift")
            c=int(p["key"]);expected[c]=[1]
        else:
            if sel["kind"] not in {"zuck-numbered","zuck-heading"} or p["key"]!=f'{number(sel["chapter"])}.{sel["value"]}' or p["blocks"]!=1:
                raise ValueError("printed halakhah identity drift")
            c=number(sel["chapter"])
            if p["title"]!=r["index_title"]+"/"+sel["chapter"] and not (heb=="ערלה" and c==1 and p["title"]==r["index_title"]):
                raise ValueError("printed chapter page identity drift")
            expected.setdefault(c,[]).append(int(sel["value"]))
    if set(expected)!=set(chapters) or any(v!=list(range(1,len(v)+1)) for v in expected.values()):
        raise ValueError("printed chapter addresses incomplete or reordered")
    if beeri:
        grant=structure.get("edition_grant",{})
        if (chapters!=list(range(1,count+1)) or grant.get("file")!=COMMONS_TITLE or grant.get("url")!=COMMONS_URL or grant.get("sha1")!=COMMONS_SHA1 or grant.get("licence")!=LICENSE or not re.fullmatch(r"[a-f0-9]{64}",grant.get("description_sha256",""))):
            raise ValueError("Beeri file-specific grant required")
    elif "edition_grant" in structure:raise ValueError("foreign grant on Zuckermandel")

def stage(cache,groups,grant,output):
    from otzar_publish import validate
    def load(t):return json.loads((cache/(sha(t.encode())+".json")).read_bytes())
    rows=[];audit=[]
    def build(name,root,pairs,expected,chapters,provider,grant=None):
        idx=load(root); title="Tosefta "+name;work=slug(title);version=("Dan Be'eri; vocalized Hebrew Wikisource layout" if provider=="beeri" else "M. S. Zuckermandel; historical edition, Hebrew Wikisource transcription")
        url=page_url(root,idx["revid"]);sid="hewikisource-"+provider
        partial=len(chapters)!=expected or sorted(chapters)!=list(range(1,expected+1))
        n=sum(len(blocks) for _,_,blocks in pairs)
        scope=(f"{len(chapters)}/{expected} source chapters; {n} layout groups (not numbered halakhot); source-supplied vowelization, inline print note markers retained, PDF footnotes not imported. Internal chapter headings verified despite three outer/title typographical inconsistencies. No independent proofreading." if provider=="beeri" else f"{len(chapters)}/{expected} source chapters ({', '.join(map(str,chapters))}); {n} explicit contiguous printed halakhah numbers from Zuckermandel's historical edition. Transcribed source text, no facsimile images or OCR processing in import. Source chapter divisions differ from Vilna; no cross-edition alignment or independent proofreading claimed.")
        if partial:scope="Partial witness. "+scope
        credit=f"{'Dan Be’eri' if provider=='beeri' else 'Moses Samuel Zuckermandel'}; Hebrew Wikisource contributors, CC BY-SA 4.0; {url}. Individual revision/history links in sourcePages. Source layout normalized, text alone selected."
        if grant:credit+=f" File-specific grant and exact text basis: {grant['url']} (SHA-1 {grant['sha1']})."
        struct={"section_names":["Section","Paragraph"],"source_address_scheme":"beeri-chapter-layout-group" if provider=="beeri" else "zuckermandel-chapter-printed-halakhah", "chapter_coverage":chapters,"expected_chapters":expected}
        if grant:struct["edition_grant"]=grant
        r=dict(id=work+"-"+provider+"-wikisource",author="anonymous",author_name="Anonymous",work=work,source_id=sid,variant="he-json",title=title,heTitle="תוספתא "+root.split("/")[-1],version=version,provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=["Tosefta"],scope=scope,edition_review=scope,source_url=url,index_title=root,index_revision=idx["revid"],rights_evidence=EVIDENCE,credit=credit,pages=[x[0] for x in pairs],pointing=marks([b for _,_,blocks in pairs for b in blocks]),pointing_provenance="source editorial vocalization; not independently reviewed" if provider=="beeri" else "source marking; not independently reviewed",nonempty_segments=n,empty_segments=0,path=f"authors/anonymous/works/{work}/{sid}/he-json.json",source_structure=struct,modifications="Text selected from explicit source chapter and printed text boundaries; whitespace normalized; navigation, scan illustrations, editorial crosswalks and separate apparatus excluded. No new vowel marks or inferred halakhah numbers.")
        raw=payload(r,[x[1] for x in pairs]);r.update(sha256=sha(raw),bytes=len(raw));validate(r)
        f=output/r["path"];f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(raw);rows.append(r)
        audit.append(dict(id=r["id"],chapters=chapters,expected=expected,partial=partial,segments=n,pointing=r["pointing"],revision=idx["revid"]))
        print(r["id"],len(chapters),n,r["pointing"],flush=True)
    for heb,(name,expected) in BEERI.items():
        root="תוספתא (בארי)/"+heb;idx=load(root);chapters=[];pairs=[]
        for label,(outer,blocks) in tosefta_beeri_chapters(idx["text"]).items():
            chapter=number(label.split()[-1]);chapters.append(chapter)
            review,parts=reviewed_page(idx,str(chapter),selection=dict(kind="beeri-chapter",value=label,outer_heading=outer));pairs.append((review,idx,parts))
        if sorted(chapters)!=list(range(1,expected+1)):raise ValueError("Beeri chapter coverage drift")
        build(name,root,pairs,expected,chapters,"beeri",grant)
    for g in groups:
        heb=g["title"].split("/")[-1]
        if heb not in ZUCK:continue
        name,expected=ZUCK[heb];root=g["title"];chapters=[];pairs=[]
        for t in (g["chapters"] or [root]):
            p=load(t);chapter_label=t.split("/")[-1] if t!=root else "א";chapter=number(chapter_label)
            kind="zuck-heading" if heb=="מנחות" else "zuck-numbered"
            omit_final="ב" if heb=="מגילה" and chapter==1 else ""
            blocks=zuck_heading(p["text"],chapter_label) if kind=="zuck-heading" else zuck_numbered(p["text"],chapter_label,omit_final)
            chapters.append(chapter)
            for key in blocks:
                selection=dict(kind=kind,chapter=chapter_label,value=key)
                if omit_final:selection["omit_final"]=omit_final
                review,parts=reviewed_page(p,f"{chapter}.{key}",selection=selection);pairs.append((review,p,parts))
        if len(set(chapters))!=len(chapters) or not all(0<c<=expected for c in chapters):raise ValueError("unexpected printed chapter coverage")
        build(name,root,pairs,expected,chapters,"zuckermandel")
    return rows,audit

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("cache","groups","grant","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();rows,audit=stage(a.cache,json.loads(a.groups.read_bytes()),commons_grant(json.loads(a.grant.read_bytes())),a.output)
    a.registry.write_bytes(dump(dict(schema=1,works=rows)));a.audit.write_bytes(dump(dict(schema=1,works=audit)))
