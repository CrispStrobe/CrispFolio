"""Edition-specific stage for high-value commentary families without exact active paths.

Input gap inventory is ephemeral, derived from official Sefaria titles plus
discovery path matching.  Never store discovery HTML/catalogue in this repo.
"""
import argparse,json,re,time
from pathlib import Path
from urllib.parse import quote,urlsplit
from concurrent.futures import ThreadPoolExecutor
from collections import Counter
from otzar_acquire import get,sha,dump,canonical,slug,LICENSES,LICENSE_MAP,verified_sefaria,edition_source_paths,registered_source_paths,index_structure
from otzar_publish import validate

FAMILIES=(
    ("Piskei Tosafot on ","Vilna Edition","anonymous","Anonymous (Piskei Tosafot)",(),{"Public Domain","PD"},"nli.org.il"),
    ("Tosefta Kifshutah on ","Tosefta Kifshuta. Third Augmented Edition, JTS 2001","saul-lieberman","Saul Lieberman",("saul-lieberman",),{"CC-BY","CC-BY-3.0","CC-BY-4.0"},"nli.org.il"),
    ("Brief Commentary on ","The Tosefta according to to codex Vienna. Third Augmented Edition, JTS 2001","saul-lieberman","Saul Lieberman",("saul-lieberman",),{"CC-BY","CC-BY-3.0","CC-BY-4.0"},"nli.org.il"),
    ("Petach Einayim on ","Petach Einayim, Jerusalem 1959","hayyim-joseph-david-azulai","Hayyim Joseph David Azulai",("hayyim-joseph-david-azulai",),{"Public Domain","PD"},"nli.org.il"),
    ("Abarbanel on Torah","Torah Commentary of Yitzchak Abarbanel, Warsaw 1862","isaac-abarbanel","Isaac Abarbanel",("isaac-abarbanel",),{"Public Domain","PD"},"nli.org.il"),
    ("Megillat Antiochus","the Open Siddur Project","anonymous","Anonymous",(),{"CC-BY-SA","CC-BY-SA-3.0","CC-BY-SA-4.0"},"opensiddur.org"),
    ("Megillat Antiochus","the Open Siddur Project - Aramaic","anonymous","Anonymous",(),{"CC-BY-SA","CC-BY-SA-3.0","CC-BY-SA-4.0"},"opensiddur.org"),
)

def selected(b, families=FAMILIES):
    for f in families:
        prefix,version,*_=f
        if (b["title"].startswith(prefix) if prefix.endswith(" ") else b["title"]==prefix) and b["versionTitle"]==version and b["language"]==("English" if len(f)>7 and f[7] in ("fr","en") else "Hebrew"):
            return f
    return None

def checked_metadata(b,versions,index,families=FAMILIES,reviewed_ocr=None):
    f=selected(b,families)
    if f is None:raise ValueError("outside reviewed family selection")
    prefix,version,author,author_name,topics,allowed,source_host=f[:7]
    expected_language=f[7] if len(f)>7 else None
    export_language="en" if b["language"]=="English" else "he"
    if tuple(index.get("authors") or ())!=topics:raise ValueError("unexpected author topics")
    matches=[v for v in versions if v.get("versionTitle")==version and v.get("language")==export_language]
    if len(matches)!=1:raise ValueError("missing or ambiguous exact version")
    v=matches[0]
    if v.get("unreleased") or v.get("license") not in allowed:raise ValueError("uncleared or changed grant: "+str(v.get("license")))
    host=urlsplit(v.get("versionSource") or "").hostname
    if not host or not (host==source_host or host.endswith("."+source_host)):raise ValueError("unexpected upstream edition source")
    language=v.get("actualLanguage") or v["language"]
    if (expected_language and language!=expected_language) or (not expected_language and language not in {"he","arc"}):raise ValueError("unexpected witness language")
    if prefix=="Megillat Antiochus" and language!=("arc" if version.endswith("Aramaic") else "he"):raise ValueError("unexpected Hebrew/Aramaic identity")
    reviewed=(reviewed_ocr or {}).get((b["title"],version))
    if reviewed:
        if (reviewed!=(v.get("versionSource"),v.get("versionNotes"))
            or v["license"] not in {"Public Domain","PD"}
            or "released into the public domain by" not in v["versionNotes"]
            or not re.search(r"\bOCR\b",v["versionNotes"],re.I)):
            raise ValueError("reviewed OCR grant changed")
    elif re.search(r"\bOCR\b",v.get("versionNotes","") or "",re.I):
        raise ValueError("OCR deferred: high-quality text priority")
    return f,v,language

def stage(gaps,catalog,repo,cache,output,registry,audit,families=FAMILIES,reviewed_ocr=None):
    data=json.loads(gaps.read_bytes());missing=set(data["missing"])
    remote=set();hashes=set()
    for v in map(json.loads,(catalog/"variants.jsonl").open()):
        remote.update(edition_source_paths(v));hashes.add(v["sha256"])
    reserved=registered_source_paths(p for p in (repo/"tool").glob("*editions.json") if p!=registry)
    jobs=[b for b in data["records"] if b["title"] in missing and selected(b,families)]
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
    def acquire(b):
        title=b["title"];version=b["versionTitle"]
        decision=dict(title=title,version=version,source_url=b["json_url"])
        try:
            if canonical(b["json_url"]) in remote|reserved:raise ValueError("already registered exact source")
            key=quote(title.replace(" ","_"),safe="")
            api="https://www.sefaria.org/api/texts/versions/"+key
            evidence="https://www.sefaria.org/api/v2/raw/index/"+key
            vv=json.loads(obtain(api,"www.sefaria.org"));idx=json.loads(obtain(evidence,"www.sefaria.org"))
            if not isinstance(vv,list) or not isinstance(idx,dict) or idx.get("error"):raise ValueError("unavailable source metadata")
            decision.update(author_topics=idx.get("authors",[]),versions=[{k:v.get(k) for k in ("versionTitle","license","versionSource","actualLanguage")} for v in vv if v.get("versionTitle")==version])
            f,v,language=checked_metadata(b,vv,idx,families,reviewed_ocr)
            _,_,author,name,*_=f;lic=LICENSES[v["license"]]
            raw=obtain(b["json_url"],"storage.googleapis.com");j=json.loads(raw)
            if sha(raw) in hashes:raise ValueError("already registered exact bytes")
            wid=slug(title);sid="sefaria-otz-"+sha(b["json_url"].encode())[:12];variant=language+"-json"
            if v.get("versionSource")!=j.get("versionSource",v.get("versionSource")):raise ValueError("export provenance differs from current version metadata")
            row=dict(provider="sefaria",id=sid,title=title,heTitle=j.get("heTitle",""),author=author,author_name=name,work=wid,source_id=sid,variant=variant,language=language,
              export_language=v["language"],licence=lic,tier="B" if "-SA" in lic or "-NC" in lic else "A",version=version,source_url=b["json_url"],api=api,source_license=v["license"],
              version_source=v["versionSource"],version_notes=v.get("versionNotes",""),categories=b["categories"],quality="transcription",pointing_provenance="source supplied; not independently reviewed",
              credit=f"{name}; {title}; {version}; Sefaria and edition contributors; {lic}; {v['versionSource']}; {b['json_url']}",
              rights_evidence=LICENSE_MAP,scope="Edition as supplied, exact source structure retained; scholarly completeness and proofreading not independently established.",
              source_author_topics=idx.get("authors") or [],author_evidence=evidence,discovery="official Sefaria exact edition, Otzar title-gap audit",
              source_structure=dict(section_names=j.get("sectionNames"),address_types=j.get("addressTypes"),**index_structure(idx)))
            if (reviewed_ocr or {}).get((title,version)):
                row.update(quality="ocr",pointing_provenance="source-supplied OCR; not independently reviewed",
                           scope="Explicit edition-level public-domain release of Dicta OCR through Sefaria; native source reference structure retained. OCR accuracy and commentary alignment are not independently reviewed.",
                           edition_review="Live version explicitly releases the OCR text into the public domain; exact export and grant independently checked.")
            row.update(verified_sefaria(row,raw,vv))
            if (row["pointing"]["hebrew_script_words"]<25 if language in {"he","arc"} else row["nonempty_segments"]<5):raise ValueError("very small witness; manual review required")
            row.update(path=f"authors/{author}/works/{wid}/{sid}/{variant}.json",sha256=sha(raw),bytes=len(raw));validate(row)
            return decision|{"status":"staged","sha256":row["sha256"]},row,raw
        except Exception as e:return decision|{"status":"held","reason":str(e)[:250]},None,None
    rows=[];decisions=[];seen=set(hashes)
    with ThreadPoolExecutor(max_workers=5) as pool:
        for i,(decision,row,raw) in enumerate(pool.map(acquire,jobs),1):
            if row and row["sha256"] in seen:decision.update(status="held",reason="duplicate payload within batch");row=None
            if row:
                seen.add(row["sha256"]);p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(row)
            decisions.append(decision)
            if i%10==0 or i==len(jobs):print(i,len(jobs),"staged",len(rows),flush=True)
            registry.write_bytes(dump(dict(schema=1,works=rows)))
            audit.write_bytes(dump(dict(schema=1,selected=len(jobs),reviewed=i,decisions=decisions)))
    print("tiers",Counter(r["tier"] for r in rows),"bytes",sum(r["bytes"] for r in rows),"words",sum(r["pointing"]["hebrew_script_words"] for r in rows),flush=True)
if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("gaps","catalog","repo","cache","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();stage(a.gaps,a.catalog,a.repo,a.cache,a.output,a.registry,a.audit)
