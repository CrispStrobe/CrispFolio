"""Reacquire independent live Radak on Nach witnesses, not stale 'unknown' exports."""
import argparse,json,time
from pathlib import Path
from urllib.parse import quote
from concurrent.futures import ThreadPoolExecutor
from collections import Counter
from otzar_acquire import get,sha,dump,canonical,slug,verified_sefaria,edition_source_paths,registered_source_paths,index_structure,segments
from otzar_sefaria_live import EVIDENCE,version_url,part_url,payload
from otzar_publish import validate
from otzar_gap_stage import checked_metadata
from otzar_next_stage import FAMILIES

def acquire(gap_audit,catalog,repo,cache,output,registry,audit):
    old=json.loads(gap_audit.read_bytes())["decisions"]
    jobs=[b for b in old if b["title"].startswith("Radak on ") and b["version"]=="Radak on Nach" and b["reason"]=="export metadata mismatch"]
    remote=set();hashes=set()
    for v in map(json.loads,(catalog/"variants.jsonl").open()):
        remote.update(edition_source_paths(v));hashes.add(v["sha256"])
    reserved=registered_source_paths(p for p in (repo/"tool").glob("*editions.json") if p!=registry)
    cache.mkdir(parents=True,exist_ok=True)
    def obtain(url,host):
        path=cache/(sha(url.encode())+".json")
        if path.exists():return path.read_bytes()
        for attempt in range(3):
            try:
                raw=get(url,host);json.loads(raw);path.write_bytes(raw);return raw
            except Exception:
                if attempt==2:raise
                time.sleep(attempt+1)
    def stage(b):
        title=b["title"];version=b["version"];old_url=b["source_url"]
        dec={"title":title,"version":version,"stale_export_url":old_url}
        try:
            if canonical(old_url) in remote|reserved:raise ValueError("already registered exact source")
            api=version_url(title);author_url="https://www.sefaria.org/api/v2/raw/index/"+quote(title.replace(" ","_"),safe="")
            versions=json.loads(obtain(api,"www.sefaria.org"));idx=json.loads(obtain(author_url,"www.sefaria.org"))
            _,v,lang=checked_metadata({"title":title,"versionTitle":version,"language":"Hebrew"},versions,idx,FAMILIES)
            structure=index_structure(idx);schema=structure["index_schema"];structure.update(section_names=schema.get("sectionNames"),address_types=schema.get("addressTypes"))
            if schema.get("nodes") or structure["section_names"]!=["Chapter","Verse","Paragraph"]:raise ValueError("unexpected whole-work schema")
            old_raw=obtain(old_url,"storage.googleapis.com");stale=json.loads(old_raw)
            if (stale["license"]!="unknown" or stale["title"]!=title or stale["versionTitle"]!=version or stale["language"]!="he" or stale["versionSource"]!=v["versionSource"] or stale["sectionNames"]!=structure["section_names"] or stale.get("addressTypes") not in (None,structure["address_types"])):raise ValueError("stale export identity changed")
            row=dict(provider="sefaria-live",root_witness=True,title=title,heTitle=stale["heTitle"],author="david-kimhi",author_name="David Kimhi",work=slug(title),
                language=lang,export_language=v["language"],language_family=v["languageFamilyName"],licence="LicenseRef-Public-Domain",tier="A",version=version,
                api=api,source_license=v["license"],version_source=v["versionSource"],version_notes=v.get("versionNotes",""),categories=stale["categories"],
                quality="transcription",pointing_provenance="source supplied; not independently reviewed",rights_evidence=EVIDENCE,
                source_author_topics=idx["authors"],author_evidence=author_url,discovery="reviewed missing Radak on Nach; exact live API witness, not stale export",
                source_structure=structure,edition_review="Exact whole-work API licensed public domain; live version and author topics checked; no fallback.",
                scope="Source chapter/verse/paragraph structure as supplied; no independent proof of completeness or commentary semantic alignment.")
            url=part_url(row,title);raw=obtain(url,"www.sefaria.org");j=json.loads(raw)
            if len(j.get("versions",[]))!=1:raise ValueError("ambiguous root")
            text=j["versions"][0]["text"];equal=text==stale["text"]
            p={"ref":title,"path":[],"url":url,"text_sha256":sha(dump(text)),"segments":len(list(segments(text)))}
            sid="sefaria-live-otz-"+sha(url.encode())[:12]
            row.update(id=sid,source_id=sid,variant="he-json",source_url=url,parts=[p],absent_parts=[],credit=f"David Kimhi; {title}; Radak on Nach; Sefaria and edition contributors; Public Domain; {url}; exact live API; normalized JSON metadata.",
                source_text_comparison={"stale_export_url":old_url,"stale_export_sha256":sha(old_raw),"stale_export_license":"unknown","all_sections_equal":equal,
                    "live_text_sha256":p["text_sha256"],"stale_text_sha256":sha(dump(stale["text"])),"method":"exact full nested text-array equality"})
            out=payload(row,lambda _:j);row.update(verified_sefaria(row,out,versions))
            if row["pointing"]["hebrew_script_words"]<25:raise ValueError("sparse source")
            row.update(path=f"authors/david-kimhi/works/{row['work']}/{sid}/he-json.json",sha256=sha(out),bytes=len(out))
            validate(row)
            if row["sha256"] in hashes:raise ValueError("already registered exact bytes")
            return dec|dict(status="staged",live_url=url,sha256=row["sha256"],all_sections_equal=equal),row,out
        except Exception as e:return dec|dict(status="held",reason=str(e)[:250]),None,None
    rows=[];decisions=[]
    with ThreadPoolExecutor(max_workers=5) as pool:
        for i,(decision,row,raw) in enumerate(pool.map(stage,jobs),1):
            if row:
                if row["sha256"] in hashes:raise ValueError("duplicate live witness")
                hashes.add(row["sha256"]);p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(row)
            decisions.append(decision)
            print(i,len(jobs),decision["title"],decision["status"],decision.get("all_sections_equal",decision.get("reason")),flush=True)
            registry.write_bytes(dump(dict(schema=1,works=rows)));audit.write_bytes(dump(dict(schema=1,selected=len(jobs),reviewed=i,decisions=decisions)))
    print("tiers",Counter(r["tier"] for r in rows),"bytes",sum(r["bytes"] for r in rows),"words",sum(r["pointing"]["hebrew_script_words"] for r in rows),flush=True)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("gap-audit","catalog","repo","cache","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();acquire(a.gap_audit,a.catalog,a.repo,a.cache,a.output,a.registry,a.audit)
