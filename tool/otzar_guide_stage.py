"""Reviewed eight-part Judeo-Arabic Guide witness from the live version API."""
import argparse,json
from urllib.parse import quote
from pathlib import Path
from otzar_acquire import dump,sha,marks,segments
from otzar_sefaria_live import EVIDENCE,version_url,part_url,payload

def stage(cache,old_export,output):
    title="Guide for the Perplexed";version="Judeo Arabic, Paris, 1856 [jrb]"
    row=dict(provider="sefaria-live",id="guide-munk-1856-jrb",title=title,reader_title=title+" (Judaeo-Arabic)",
        heTitle="מורה נבוכים",author="moses-maimonides",author_name="Moses Maimonides",
        work="guide-for-the-perplexed",source_id="sefaria-live-munk-1856",variant="jrb-json",language="jrb",export_language="he",
        language_family="arabic",version=version,source_license="Public Domain",licence="LicenseRef-Public-Domain",tier="A",
        version_source="https://www.nli.org.il/he/books/NNL_ALEPH001771769/NLI",version_notes="",
        api=version_url(title),rights_evidence=EVIDENCE,quality="transcription",categories=["Jewish Thought","Rishonim"],pointing_provenance="source supplied; not independently reviewed",
        author_evidence="https://www.sefaria.org/api/v2/raw/index/Guide_for_the_Perplexed",source_author_topics=["rambam"],
        discovery="direct Otzar Sefaria link",
        scope="Munk's historical Judeo-Arabic edition, begun Paris 1856. Eight original-language sections retrieved from current explicit public-domain API, including letter, preface, three introductions and three parts. Ibn Tibbon's translator introduction is absent, as expected. No fallback or independent proofreading.",
        edition_review="The stale bulk JSON labels this version unknown; live version-specific API explicitly labels each of eight sections Public Domain and all text arrays match the stale export. New payload constructed only from live licensed responses; no language fallback.",
        path="authors/moses-maimonides/works/guide-for-the-perplexed/sefaria-live-munk-1856/jrb-json.json")
    jobs=json.loads((cache/"jobs.json").read_text())
    old=json.loads(old_export.read_bytes())
    # Schema heading metadata is checked against the live reference labels.
    row["schema"]={"enTitle":title,"heTitle":row["heTitle"],"nodes":[]}
    def read(part):return json.loads((cache/(sha(part["ref"].encode())+".json")).read_bytes())
    row["parts"]=[];row["absent_parts"]=[]
    for job in jobs:
        path=job["path"];d=read(job);v=d.get("versions",[])
        part={**job,"url":part_url(row,job["ref"])}
        if not v:row["absent_parts"].append(part)
        else:
            assert len(v)==1
            text=v[0]["text"];part.update(text_sha256=sha(dump(text)),segments=len(list(segments(text))))
            row["parts"].append(part)
        headings=d["heRef"].split(", ")[1:]
        node=row["schema"]
        for i,k in enumerate(path):
            h=headings[i] if k else ""
            children=node.setdefault("nodes",[])
            candidate=next((x for x in children if x["enTitle"]==k),None)
            if candidate is None:candidate={"enTitle":k,"heTitle":h};children.append(candidate)
            elif candidate["heTitle"]!=h:raise ValueError("heading drift")
            node=candidate
    if len(row["parts"])!=8 or [p["path"] for p in row["absent_parts"]]!=[["Introduction of Ibn Tibon"]]:raise ValueError("Guide section coverage changed")
    row["source_url"]=row["parts"][0]["url"]
    row["credit"]=f"Moses Maimonides; Judeo-Arabic text, Salomon Munk, historical Paris 1856 edition; Sefaria and edition contributors; Public Domain; {row['version_source']}; exact section references and hashes in sourceParts."
    raw=payload(row,read);text=json.loads(raw)["text"]
    if text!=old["text"]:raise ValueError("live text no longer matches stale export's structural coverage")
    counts={k:sum(bool(s.strip()) for s in segments(v)) for k,v in text.items() if k!="Introduction of Ibn Tibon"}
    row.update(required_sections=counts,source_text_comparison={"stale_export_sha256":sha(old_export.read_bytes()),"stale_export_licence":old["license"],"stale_export_url":"https://storage.googleapis.com/sefaria-export/json/"+"/".join(quote(x,safe="") for x in ["Jewish Thought","Rishonim",title,"Hebrew",version+".json"]),"all_sections_equal":True},
       nonempty_segments=sum(counts.values()),empty_segments=sum(not s.strip() for s in segments(text)),
       pointing=marks(text),bytes=len(raw),sha256=sha(raw))
    p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
    return row

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--cache",required=True,type=Path);p.add_argument("--stale-export",required=True,type=Path);p.add_argument("--output",required=True,type=Path);p.add_argument("--registry",required=True,type=Path)
    a=p.parse_args();r=stage(a.cache,a.stale_export,a.output);a.registry.write_bytes(dump({"schema":1,"works":[r]}))
    print(r["bytes"],r["nonempty_segments"],r["pointing"],r["required_sections"],r["sha256"])
