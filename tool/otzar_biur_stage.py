"""Reproduce the exact Biur Halacha siman inventory, excluding navigation-only pages."""
import argparse,json
from pathlib import Path
from otzar_acquire import dump,sha,marks
from otzar_wikisource import reviewed_page,payload,page_url,extract,LICENSE,EVIDENCE
INDEX="ביאור הלכה"
SELECT={"kind":"leading-navigation","value":"ביאור הלכה • על שולחן ערוך אורח חיים"}

def stage(cache,output,inventory,reader_passages=None):
    def page(name):return json.loads((cache/(sha(name.encode())+".json")).read_bytes())
    idx=page(INDEX)
    if idx["revid"]!=inventory["index_revision"] or len(inventory["pages"])!=526:raise ValueError("index drift")
    rawpages=[];pages=[];allblocks=[];empty=[]
    for n in inventory["pages"]:
        p=page(n);key=n.removeprefix(INDEX+" על אורח חיים ")
        if n in inventory["navigation_only"]:
            try:extract(p["text"],SELECT)
            except ValueError as ex:
                if str(ex)!="empty rendered transcription":raise
                empty.append(dict(title=n,revision=p["revid"],url=page_url(n,p["revid"]),reason="only leading navigation, no commentary"));continue
            raise ValueError("previous placeholder now contains content")
        r,blocks=reviewed_page(p,key,selection=SELECT)
        rawpages.append(p);pages.append(r);allblocks.extend(blocks)
    if len(empty)!=2 or len(pages)!=524:raise ValueError("unexpected page coverage")
    url=page_url(INDEX,idx["revid"])
    scope="524 text-bearing siman pages from 526 source index links; two navigation-only pages excluded. Source siman numbering and subdivisions are retained. The source does not establish a single print base; not independently collated or proofread."
    author="israel-meir-kagan";work="biur-halacha";sid="hewikisource-otz-biur"
    row=dict(id="biur-halacha-wikisource",author=author,author_name="Israel Meir Kagan",work=work,source_id=sid,variant="he-json",title="Biur Halacha",heTitle=INDEX,
        version="Hebrew Wikisource; 524 text-bearing siman pages",provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=["Halakhah"],
        scope=scope,edition_review=scope+" Direct CC BY-SA 4.0 with individual source revisions and history links.",
        source_url=url,index_title=INDEX,index_revision=idx["revid"],rights_evidence=EVIDENCE,
        credit=f"Israel Meir Kagan; Hebrew Wikisource contributors, CC BY-SA 4.0, {url}. Individual source revision and history links in sourcePages; text normalized and resegmented.",
        pages=pages,pointing=marks(allblocks),pointing_provenance="source editorial/partial markings, not independently verified",
        nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/{author}/works/{work}/{sid}/he-json.json")
    if reader_passages is not None:row["reader_passages"]=reader_passages
    raw=payload(row,rawpages);row.update(sha256=sha(raw),bytes=len(raw))
    p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
    return dict(schema=1,works=[row],navigation_only=empty)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("cache","output","inventory","registry"):p.add_argument("--"+k,type=Path,required=True)
    p.add_argument("--reader-passages",type=int)
    a=p.parse_args();d=stage(a.cache,a.output,json.loads(a.inventory.read_bytes()),a.reader_passages);a.registry.write_bytes(dump(d))
    r=d["works"][0];print(r["title"],r["bytes"],r["pointing"]["hebrew_script_words"],r["nonempty_segments"],len(r["pages"]))
