"""Stage the reviewed third Otzar source batch from cached official API pages.

Cache entries named SHA256(title).json contain action=parse's parse object.
Only the named index links are used; alternate page-number views excluded.
"""
import argparse,json,re
from pathlib import Path
from lxml import html
from otzar_acquire import dump,sha,marks
from otzar_wikisource import (reviewed_page,payload,page_url,PBY_BASE,PBY_LICENSE,
    EVIDENCE,LICENSE,extract)

def stage(cache,output,raw_pby):
    def get(title):return json.loads((cache/(sha(title.encode())+".json")).read_bytes())
    rows=[]
    def save(row,raw):
        row.update(sha256=sha(raw),bytes=len(raw))
        p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
        rows.append(row)
    def wiki(index,author,name,work,title,he,version,scope,edition_review,select):
        idx=get(index); root=html.fromstring(idx["text"])
        names=list(dict.fromkeys(a.get("title") for a in root.xpath('//a[@title]') if a.get("title").startswith(index+"/") and select(a.get("title"))))
        # Radak's main index uses a multi-column layout, not reading order.
        if work=="sefer-ha-shorashim":
            order=["הקדמה",*("אות "+s for s in "האלף הבית הגימל הדלת ההא הוו הזין החית הטית היוד הכף הלמד המם הנון הסמך העין הפא הצדי הקוף הריש השין התיו".split())]
            names=[index+"/"+s for s in order]
        expected={"sefer-ha-riqmah":48,"mikhlol":35,"sefer-ha-shorashim":23}[work]
        if len(names)!=expected:raise ValueError(f"{work}: expected {expected} pages, got {len(names)}")
        pages=[];rawpages=[];allblocks=[];held=[]
        for t in names:
            p=get(t);key=t.removeprefix(index+"/").replace("/"," – ")
            try:r,blocks=reviewed_page(p,key)
            except ValueError as e:
                if work!="sefer-ha-shorashim":raise
                held.append({"title":t,"reason":str(e),"revision":p["revid"]});continue
            pages.append(r);rawpages.append(p);allblocks.extend(blocks)
        if held:scope+=" Held insubstantial letter pages: "+", ".join(h["title"].split("/")[-1] for h in held)+"."
        url=page_url(index,idx["revid"])
        row=dict(id=work+"-wikisource",author=author,author_name=name,work=work,source_id="hewikisource-otz",variant="he-json",title=title,heTitle=he,
                 version=version,provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=["Grammar and lexicography"],
                 scope=scope,edition_review=edition_review,source_url=url,index_title=index,index_revision=idx["revid"],
                 rights_evidence=EVIDENCE,credit=f"{name}; Hebrew Wikisource contributors, CC BY-SA 4.0, {url}. Individual revision and history links in sourcePages; text normalized and resegmented.",
                 pages=pages,held_pages=held,pointing=marks(allblocks),pointing_provenance="source editorial/partial marking, not machine generated or independently verified",
                 reader_passages={"sefer-ha-riqmah":776,"mikhlol":2176,"sefer-ha-shorashim":769}[work],
                 nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/{author}/works/{work}/hewikisource-otz/he-json.json")
        save(row,payload(row,rawpages))
    wiki("ספר הרקמה","jonah-ibn-janah","Jonah ibn Janah (Hebrew transl. Judah ibn Tibbon)","sefer-ha-riqmah","Sefer ha-Riqmah","ספר הרקמה",
         "Frankfurt 1856; revised Hebrew Wikisource transcription",
         "All 46 gates and both prefaces listed by the source; source marks text complete. Not independently proofread.",
         "Index explicitly identifies Frankfurt 1856, manuscript corrections, re-edited quotations, punctuation and paragraphs; source CC BY-SA 4.0. No rights inference from medieval authorship.",lambda t:True)
    wiki('ספר מכלול (רד"ק)',"david-kimhi","David Kimhi","mikhlol","Sefer Mikhlol","ספר מכלול",
         "Venice 1545 with other-edition corrections; Hebrew Wikisource",
         "All 35 topical pages in the source contents, including publisher and author introductions. Source marks text complete. Parallel folio presentation omitted to avoid duplicate text; not independently proofread.",
         "Index identifies Venice 1545 as textual basis, corrections and supplements from other editions; the folio view uses Lyck 1862. Re-edited punctuation, vocalization and layout are covered by source CC BY-SA 4.0.",lambda t:not t.startswith('ספר מכלול (רד"ק)/לפי דפים'))
    wiki('ספר השרשים (רד"ק)',"david-kimhi","David Kimhi","sefer-ha-shorashim","Sefer ha-Shorashim (partial transcription)","ספר השרשים",
         "Hebrew Wikisource; source print not established",
         "Explicitly partial lexicon. Letter coverage uneven; empty-entry template notices removed. Do not treat letter-page coverage as root coverage or use as proofread gold.",
         "Index reproduces Venice 1546–48 title page and links other historical prints; base print not established. Wikisource CC BY-SA 4.0; no modern edition copied.",lambda t:not t.endswith("/הכל"))
    if sha(raw_pby)!="7e8747f50e8597e660264cf9083dca6576a51a4566a355d131336b0bccaeb608":raise ValueError("PBY pin changed")
    save(dict(id="pby-33347-mirror",author="shem-tov-ibn-falaquera",author_name="Shem Tov ibn Falaquera",work="sefer-ha-mevaqqesh",source_id="project-ben-yehuda-1924",variant="he-plain",title="Sefer ha-Mevaqqesh",heTitle="ספר המבקש",version="Warsaw: Traklin, 1924",edition_year=1924,provider="pby",language="he",licence="LicenseRef-Public-Domain",tier="A",quality="transcription",categories=["Philosophy"],scope="Verbatim public-domain dump; existing PBY direct reader retained (1,373 passages), HF mirror only, no duplicate reader entry.",edition_review="Exact PBY work page https://benyehuda.org/read/33347 names Warsaw Traklin 1924; source dump Public Domain grant and PBY rights index agree on public-domain source and Israel; rights index leaves US unknown owing to blank year; 1924 print verified separately.",source_url=PBY_BASE+"/txt/p1460/m33347.txt",rights_evidence=PBY_LICENSE,reader_registered="ben-yehuda-classics.pby-33347",credit="Shem Tov ibn Falaquera; Project Ben-Yehuda volunteers, https://benyehuda.org/read/33347; Public Domain.",pointing=marks([raw_pby.decode("utf-8")]),pointing_provenance="source transcription",nonempty_segments=1373,empty_segments=0,path="authors/shem-tov-ibn-falaquera/works/sefer-ha-mevaqqesh/project-ben-yehuda-1924/he-plain.txt"),raw_pby)
    return dict(schema=1,works=rows)

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--cache",type=Path,required=True);p.add_argument("--output",type=Path,required=True);p.add_argument("--pby",type=Path,required=True);p.add_argument("--registry",type=Path,required=True);a=p.parse_args()
    out=stage(a.cache,a.output,a.pby.read_bytes());a.registry.write_bytes(dump(out))
    for r in out["works"]:print(r["id"],r["bytes"],r["pointing"],r["nonempty_segments"],len(r.get("pages",[])),r.get("held_pages",[]))
