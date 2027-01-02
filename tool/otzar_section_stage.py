"""Stage exact selected chapter/notes sections; retain source revision and selection."""
import argparse,json
from pathlib import Path
from otzar_acquire import dump,sha,marks
from otzar_wikisource import reviewed_page,payload,page_url,LICENSE,EVIDENCE

def stage(cache,output):
    def source(name):return json.loads((cache/(sha(name.encode())+".json")).read_bytes())
    specs=[
        ("ספר טובי","anonymous","Anonymous","book-of-tobit","Book of Tobit","he","he.wikisource.org",
         "Adolf Neubauer, Oxford 1878; Hebrew text, Wikisource","Second Temple",
         "Hebrew witness as supplied by the digital source; introduction, thirteen source-numbered chapters and source notes. Aramaic manuscript and English translation are not present in this transcription. Base edition identified by source; no independent collation.",
         [("ספר טובי",label,{"kind":"heading","value":label}) for label in ["הנוסח העברי - מבוא"]+[f"פרק {x}" for x in ("א","ב","ג","ד","ה","ו","ז","ח","ט","י","יא","יב","יג")]+["הערות שוליים"]]),
        ("Eight chapters of Maimonides on Ethics","moses-maimonides","Moses Maimonides","eight-chapters","Eight Chapters","en","en.wikisource.org",
         "Joseph I. Gorfinkle, New York 1912; English Wikisource","Jewish Thought",
         "Gorfinkle's introduction, foreword, and eight chapter transclusions. Separate printed scholarly apparatus retained under notes keys, not interleaved as the author's text. No independent collation or equivalence claim.",
         [(f"Eight chapters of Maimonides on Ethics/{label}",label+(" · notes" if part=="notes" else ""),{"kind":"proofread-transclusion","value":part}) for label in ["Introduction","Foreword"]+["Chapter "+x for x in ("I","II","III","IV","V","VI","VII","VIII")] for part in ("text","notes")])]
    rows=[]
    for idx,author,name,work,title,lang,host,version,category,scope,inventory in specs:
        root=source(idx);pages=[];rawpages=[];allblocks=[]
        for n,key,selection in inventory:
            p=source(n);r,blocks=reviewed_page(p,key,host,lang,selection)
            pages.append(r);rawpages.append(p);allblocks.extend(blocks)
        url=page_url(idx,root["revid"],host);sid="wikisource-otz-sections"
        row=dict(id=work+"-"+lang+"-wikisource-sections",author=author,author_name=name,work=work,source_id=sid,variant=lang+"-json",title=title,heTitle=idx if lang=="he" else "שמונה פרקים",
            version=version,provider="wikisource",language=lang,wiki_host=host,licence=LICENSE,tier="B",quality="transcription",categories=[category],scope=scope,
            edition_review=scope+" Direct CC BY-SA 4.0, individual source revision and history links, selected rendered blocks.",
            source_url=url,index_title=idx,index_revision=root["revid"],rights_evidence=EVIDENCE,
            credit=f"{name}; {version}; Wikisource contributors, CC BY-SA 4.0, {url}. Source revision and contributor history links in sourcePages; text normalized and resegmented.",
            pages=pages,pointing=marks(allblocks),pointing_provenance="source editorial/partial markings" if lang=="he" else "not applicable to English",
            reader_passages=19 if lang=="he" else 679,nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/{author}/works/{work}/{sid}/{lang}-json.json")
        raw=payload(row,rawpages);row.update(sha256=sha(raw),bytes=len(raw))
        p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(row)
    return rows

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--cache",type=Path,required=True);p.add_argument("--output",type=Path,required=True);p.add_argument("--registry",type=Path,required=True)
    a=p.parse_args();rows=stage(a.cache,a.output);holds=json.loads((Path(__file__).parent/"judaica_rights_holds.json").read_bytes())
    legacy=[r for r in holds["items"] if r.get("legacy_catalog_source")]
    a.registry.write_bytes(dump({"schema":1,"works":rows,"rights_holds":{"items":legacy}}))
    for r in rows:print(r["title"],r["language"],r["bytes"],sum(p["words"] for p in r["pages"]),r["nonempty_segments"],len(r["pages"]))
