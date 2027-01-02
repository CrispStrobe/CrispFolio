"""Reproduce the reviewed recursive Hebrew Wikisource alternatives.

Only exact text-bearing leaf pages are imported. Parent indexes are evidence
for ordering and coverage, not text. The one known redirect is resolved to the
actual source revision, never to the redirect's navigation body.
"""
import argparse,json
from pathlib import Path
from otzar_acquire import dump,sha,marks
from otzar_wikisource import reviewed_page,payload,page_url,EVIDENCE,LICENSE

def stage(cache,output,review):
    def page(name):return json.loads((cache/(sha(name.encode())+".json")).read_text())
    rows=[]
    for spec in review["works"]:
        index=spec["index"]; idx=page(index)
        if idx["revid"]!=spec["index_revision"]:raise ValueError("reviewed index changed")
        for parent,revision in spec["nested_indexes"].items():
            if page(parent)["revid"]!=revision:raise ValueError("reviewed nested index changed")
        names=spec["pages"]
        if len(names)!=spec["count"] or len(set(names))!=len(names):raise ValueError("page inventory changed")
        rawpages=[];pages=[];allblocks=[]
        for n in names:
            p=page(n);key=n.removeprefix(index+"/").removeprefix(index+" ")
            r,blocks=reviewed_page(p,key)
            check=spec["reviewed_pages"][n]
            if any(r[k]!=check[k] for k in ("revision","words","blocks")):raise ValueError("leaf review changed "+n)
            if r["words"]<30:raise ValueError("insubstantial leaf "+n)
            rawpages.append(p);pages.append(r);allblocks.extend(blocks)
        author,name,work,title=[spec[k] for k in ("author","author_name","work","title")]
        url=page_url(index,idx["revid"]);scope=spec["scope"]
        row=dict(id=work+"-wikisource-recursive",author=author,author_name=name,work=work,source_id="hewikisource-otz-recursive",variant="he-json",title=title,heTitle=index,
                 version=spec["version"],provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=[spec["category"]],
                 scope=scope,edition_review=scope+" Direct CC BY-SA 4.0 with individual page revisions and contributor-history links; source-normalized text only.",
                 source_url=url,index_title=index,index_revision=idx["revid"],rights_evidence=EVIDENCE,
                 credit=f"{name}; Hebrew Wikisource contributors, CC BY-SA 4.0, {url}. Individual revision and contributor history links in sourcePages; text normalized and resegmented.",
                 pages=pages,pointing=marks(allblocks),pointing_provenance="source editorial/partial markings, not machine generated or independently verified",
                 reader_passages=spec["reader_passages"],nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/{author}/works/{work}/hewikisource-otz-recursive/he-json.json")
        raw=payload(row,rawpages);row.update(sha256=sha(raw),bytes=len(raw))
        p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(row)
    return rows

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--cache",type=Path,required=True);p.add_argument("--output",type=Path,required=True);p.add_argument("--review",type=Path,required=True);p.add_argument("--registry",type=Path,required=True)
    a=p.parse_args();rows=stage(a.cache,a.output,json.loads(a.review.read_bytes()));a.registry.write_bytes(dump({"schema":1,"works":rows}))
    for r in rows:print(r["title"],r["bytes"],r["pointing"]["hebrew_script_words"],r["nonempty_segments"],len(r["pages"]))
