"""Direct, revision-pinned Malbim lexical commentary for named Bible books.

Only the actual h4 'ביאור המילות' associated with an explicit h2 verse is
extracted. Historic source and exact Wiki grant; no Sefaria PD-labelled
Wikisource derivative is reused.
"""
import argparse,json,re
from pathlib import Path
from lxml import html
from otzar_acquire import dump,sha,marks,slug
from otzar_wikisource import reviewed_page,payload,page_url,EVIDENCE,LICENSE
from otzar_publish import validate
from otzar_bible_links import base_refs
from sefaria_bible_works import BOOKS

NUMBERS={c:v for c,v in zip("אבגדהוזחטיכלמנסעפצקרשת",(1,2,3,4,5,6,7,8,9,10,20,30,40,50,60,70,80,90,100,200,300,400))}
def number(s):
    s=s.strip().replace('"','').replace('״','').replace("'",'').replace('׳','')
    if not s or any(c not in NUMBERS for c in s):raise ValueError("not a Hebrew number")
    values=[NUMBERS[c] for c in s]
    if values!=sorted(values,reverse=True):raise ValueError("not descending Hebrew number")
    return sum(values)

def lexical_verses(p):
    h=html.fromstring(p["text"]);verse=None;out=[]
    for n in h.xpath("//h2|//h4"):
        text=" ".join(n.text_content().split())
        if n.tag=="h2":verse=text
        elif text=="ביאור המילות":
            if not (verse or "").startswith("פסוק "):raise ValueError("lexical heading lacks verse")
            out.append((number(verse.removeprefix("פסוק ")),verse))
    if len({v for v,_ in out})!=len(out):raise ValueError("duplicate lexical verse")
    return out

def stage(groups,cache,wlc,output):
    base=base_refs(wlc);codes={v:k for k,v in BOOKS.items()};rows=[];audit=[]
    def load(t):return json.loads((cache/(sha(t.encode())+".json")).read_bytes())
    for g in groups:
        book=g["book"];code=codes[book];root=g["root"];idx=load(root)
        if idx["revid"]!=g["revision"]:raise ValueError("index identity changed")
        expected={int(r.split(".")[1]) for r in base if r.startswith(code+".")}
        root_pages=[];chapters=set();seen=set();allblocks=[];pages=[];missing=[];errors=[]
        for title in g["links"]:
            if title==root+" הקדמה":continue
            chapter=number(title.removeprefix(root+" "))
            if chapter in chapters or chapter not in expected:raise ValueError("unexpected chapter: "+title)
            chapters.add(chapter)
            p=load(title)
            found=lexical_verses(p)
            for verse,heading in found:
                address=f"{code}.{chapter}.{verse}"
                if address in seen:raise ValueError("duplicate source address")
                seen.add(address)
                if address not in base:missing.append(address);continue
                try:r,blocks=reviewed_page(p,f"{chapter}.{verse}",selection={"kind":"malbim-lexical","value":heading})
                except ValueError as e:errors.append(dict(address=address,reason=str(e)));continue
                pages.append(r);root_pages.append(p);allblocks.extend(blocks)
        if chapters!=expected:raise ValueError(f"{book}: chapter coverage differs from WLC inventory: {sorted(expected-chapters)}")
        if not pages:raise ValueError("no lexical text: "+book)
        version="Hebrew Wikisource; Malbim Beur Hamilot, chapter verse selections"
        work=slug("Malbim Beur Hamilot on "+book);url=page_url(root,idx["revid"])
        scope=f"Direct historical lexical commentary by Malbim; {len(pages)} explicit verse selections across {len(chapters)} checked chapter pages. Only labelled Beur Hamilot sections, not the main commentary. {len(missing)} out-of-range and {len(errors)} unreviewed sections withheld; no independent proofreading or semantic alignment."
        row=dict(id=work+"-wikisource",author="malbim",author_name="Meir Leibush ben Yehiel Michel (Malbim)",work=work,source_id="hewikisource-otz",variant="he-json",title="Malbim Beur Hamilot on "+book,heTitle=root,version=version,provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=["Tanakh","Acharonim on Tanakh"],scope=scope,edition_review=scope,source_url=url,index_title=root,index_revision=idx["revid"],rights_evidence=EVIDENCE,credit=f"Malbim; Hebrew Wikisource contributors, CC BY-SA 4.0, {url}. Individual revision and contributor history links in sourcePages; text normalized, lexical sections selected.",
            pages=pages,pointing=marks(allblocks),pointing_provenance="source editorial/partial marking; not independently reviewed",nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/malbim/works/{work}/hewikisource-otz/he-json.json",
            source_structure={"section_names":["Section","Paragraph"],"base_text_titles":[book],"base_text_mapping":"many_to_one","source_address_scheme":"malbim-lexical-chapter-verse"})
        raw=payload(row,root_pages);row.update(sha256=sha(raw),bytes=len(raw));validate(row)
        f=output/row["path"];f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(raw)
        rows.append(row);audit.append(dict(book=book,index_revision=idx["revid"],chapters=len(chapters),source_lexical_headings=len(seen),staged=len(pages),unmatched_verses=missing,withheld_layout=errors))
        print(book,len(pages),len(missing),len(errors),flush=True)
    return rows,audit

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("groups","cache","wlc","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();rows,audit=stage(json.loads(a.groups.read_bytes()),a.cache,a.wlc,a.output)
    a.registry.write_bytes(dump(dict(schema=1,works=rows)));a.audit.write_bytes(dump(dict(schema=1,wlc_sha256=sha(a.wlc.read_bytes()),books=audit)))
