"""Edition-specific Sefaria v3 acquisition when the bulk export is stale.

Each named reference is fetched with the exact version, no missing-text fill,
and checked for its current explicit licence and text digest. The generated
JSON is built ONLY from these live responses, not from stale bulk-export text.
"""
from __future__ import annotations
import json,re
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import quote,urlencode
from otzar_acquire import get,sha,dump,segments,verified_sefaria,LICENSES

EVIDENCE="https://developers.sefaria.org/reference/get-v3-texts"

def version_url(title):
    return "https://www.sefaria.org/api/texts/versions/"+quote(title.replace(" ","_"),safe="")

def part_url(row,ref):
    return "https://www.sefaria.org/api/v3/texts/"+quote(ref.replace(" ","_"),safe="")+"?"+urlencode({
        "version":row["language_family"]+"|"+row["version"],"fill_in_missing_segments":0,"return_format":"default"})

def validate_live(row):
    if (row["rights_evidence"]!=EVIDENCE or row["api"]!=version_url(row["title"]) or
        LICENSES.get(row["source_license"])!=row["licence"] or not row["edition_review"] or
        row["quality"]!="transcription" or not row["parts"] or
        row["source_url"]!=part_url(row,row["parts"][0]["ref"])):
        raise ValueError("unapproved live Sefaria witness")
    paths=set();refs=set()
    for part in row["parts"]+row.get("absent_parts",[]):
        path=tuple(part["path"])
        if (not path or any(not isinstance(s,str) for s in path) or path in paths or
            part["ref"] in refs or not part["ref"].startswith(row["title"]+", ") or
            part["url"]!=part_url(row,part["ref"])):
            raise ValueError("invalid or duplicate live source reference")
        paths.add(path);refs.add(part["ref"])
        if part in row["parts"] and (not re.fullmatch(r"[a-f0-9]{64}",part["text_sha256"]) or part["segments"]<1):
            raise ValueError("missing live section text digest")
    if set(paths)!=set(schema_paths(row["schema"])):
        raise ValueError("live reference coverage differs from reviewed schema")

def schema_paths(schema,above=()):
    for node in schema.get("nodes",[]):
        path=above+(node["enTitle"],)
        if node.get("nodes"):yield from schema_paths(node,path)
        else:yield path

def checked_text(row,part,data):
    if data.get("error") or data.get("warnings") or data.get("ref")!=part["ref"] or data.get("indexTitle")!=row["title"]:
        raise ValueError("unexpected live reference/warning: "+part["ref"])
    versions=data.get("versions",[])
    if len(versions)!=1:raise ValueError("ambiguous live edition")
    v=versions[0]
    expected={"versionTitle":row["version"],"language":row["export_language"],"actualLanguage":row["language"],
              "languageFamilyName":row["language_family"],"license":row["source_license"],"versionSource":row["version_source"],
              "versionNotes":row["version_notes"]}
    if any(v.get(k)!=x for k,x in expected.items()):raise ValueError("live version rights/provenance mismatch")
    text=v["text"]
    if len(list(segments(text)))!=part["segments"] or sha(dump(text))!=part["text_sha256"]:
        raise ValueError("live text changed: "+part["ref"])
    return text

def checked_absent(row,part,data):
    if data.get("error") or data.get("versions") or data.get("ref")!=part["ref"] or data.get("indexTitle")!=row["title"]:
        raise ValueError("previously absent section changed")
    warnings=data.get("warnings") or []
    key=row["language_family"]+"|"+row["version"]
    if not any(w.get(key,{}).get("warning_code")==101 for w in warnings):
        raise ValueError("no exact-version missing-text acknowledgement")
    return []

def payload(row,read):
    validate_live(row)
    text={}
    parts={tuple(p["path"]):(p,False) for p in row["parts"]}
    parts.update({tuple(p["path"]):(p,True) for p in row.get("absent_parts",[])})
    for path in schema_paths(row["schema"]):
        part,absent=parts[path];data=read(part)
        value=checked_absent(row,part,data) if absent else checked_text(row,part,data)
        node=text
        for key in path[:-1]:node=node.setdefault(key,{})
        node[path[-1]]=value
    return dump(dict(title=row["title"],heTitle=row["heTitle"],language=row["export_language"],
        actualLanguage=row["language"],versionTitle=row["version"],versionSource=row["version_source"],license=row["source_license"],
        categories=row["categories"],schema=row["schema"],text=text,sourceParts=row["parts"],absentParts=row.get("absent_parts",[]),
        credit=row["credit"],modifications="Combined exact-version live API sections into original named reference tree; no text corrections or fallback."))

def fetch_live(row):
    def read(part):return json.loads(get(part["url"],"www.sefaria.org"))
    raw=payload(row,read)
    versions=json.loads(get(row["api"],"www.sefaria.org"))
    m=verified_sefaria(row,raw,versions)
    if any(row[k]!=v for k,v in m.items()):raise ValueError("live edition metrics drift")
    return raw
