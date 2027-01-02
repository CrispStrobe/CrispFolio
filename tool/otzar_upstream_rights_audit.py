"""Find already offered edition-level provenance conflicts; no relabelling or deletion."""
import argparse,json,re,subprocess
from pathlib import Path
from urllib.parse import unquote,quote,urlsplit
from concurrent.futures import ThreadPoolExecutor
from collections import Counter
from otzar_acquire import sha,dump,get

TE="https://www.toratemetfreeware.com/online/a_rights.html"
FJ="https://fjms.genizah.org/"
PAT=re.compile(r"torat.?emet|toratemetfreeware|ateret4u|fjms\.genizah|friedberg edition",re.I)
def split_path(path):
    parts=unquote(path).split("/")
    return parts[-3],parts[-1].removesuffix(".json")
def provider(source):
    host=(urlsplit(source or "").hostname or "").lower()
    if any(host==d or host.endswith("."+d) for d in ("toratemetfreeware.com","ateret4u.com")):return "torat-emet"
    if host=="fjms.genizah.org":return "friedberg"
    return None

def audit(repo,catalog,revision,cache):
    cache.mkdir(parents=True,exist_ok=True)
    s={r["id"]:r for r in map(json.loads,(catalog/"sources.jsonl").open())}
    generated=repo/"packages/folio_import/lib/src/works"
    def ids(path):
        result=[]
        for f in generated.glob("*.g.dart"):
            for line in f.read_text().splitlines():
                cells=line.split("\t")
                if len(cells)>7 and path in cells[6].split("|"): result.append(cells[0])
        return sorted(result)
    pinned=[]
    for r in map(json.loads,(catalog/"variants.jsonl").open()):
        so=s.get(r["id"].rsplit("/",1)[0],{})
        evidence=" ".join(str(x) for x in (r.get("source_url"),r.get("notes"),r.get("credit"),so.get("edition"),so.get("url")))
        if not PAT.search(evidence):continue
        pinned.append(dict(variant=r["id"],reader_ids=ids(r["path"]),path=r["path"],sha256=r["sha256"],
                           claimed_licence=r["licence"],edition=so.get("edition"),export_url=r.get("source_url")))
    snapshot=json.loads((repo/"tool/sefaria_maimonides_works.json").read_bytes())
    direct=[];samples={}
    for r in snapshot["works"]:
        sources=[{**snapshot.get("usual",{}),**f} for f in r["files"].values()]
        suspects=[f for f in sources if provider(f.get("source"))]
        if not suspects:continue
        direct.append(dict(reader_id=r["collection"]+"."+r["id"],title=r["title"],claimed_licence=r["licence"],
                           source_parts=[dict(path=f["path"],source=f["source"],version=f["version"],bytes=f["bytes"]) for f in suspects],
                           review_status="registry-source-conflict; exact-version verification required"))
        family=r["id"].split(".")[0]
        if family not in samples:samples[family]=suspects[0]

    def version(path):
        title,name=split_path(path)
        api="https://www.sefaria.org/api/texts/versions/"+quote(title.replace(" ","_"),safe="")
        filename=cache/(sha(api.encode())+".json")
        try:
            if not filename.exists():filename.write_bytes(get(api,"www.sefaria.org"))
            matches=[v for v in json.loads(filename.read_bytes()) if v.get("versionTitle")==name and v.get("language")=="he"]
            if len(matches)!=1:raise ValueError("one exact Hebrew version required")
            v=matches[0]
            return dict(api=api,version=name,source=v.get("versionSource"),label=v.get("license"),
                        version_notes=v.get("versionNotes"),provider=provider(v.get("versionSource")),
                        review_status="conflicting upstream terms; separate grant unverified" if provider(v.get("versionSource")) else "different or unverified upstream; check individually")
        except Exception as e:return dict(api=api,version=name,review_status="metadata fetch failed",error=str(e)[:200])
    with ThreadPoolExecutor(max_workers=5) as pool:
        for r,v in zip(pinned,pool.map(lambda r:version(urlsplit(r["export_url"]).path),pinned)):r.update(v)
        sampled=[dict(family=f,path=samples[f]["path"],**v) for f,v in zip(samples,pool.map(lambda f:version(f["path"]),samples.values()))]
    return dict(schema=1,hf_revision=revision,source_terms={"torat-emet":{"url":TE,"claimed_terms":"CC attribution, noncommercial, share-alike, version 2.5; publisher notices and edition-specific exceptions require review"},
                   "friedberg":{"url":FJ,"claimed_terms":"personal study and research; contributors maintain rights; separate text grant may exist"}},
                   scope="Provenance conflict triage only; not a legal finding or a claim that an independently granted Sefaria version is restricted. Historic payloads and licences unchanged.",
                   pinned=pinned,direct=direct,representative_direct_version_checks=sampled)
if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("repo","catalog","cache","output"):p.add_argument("--"+k,type=Path,required=True)
    p.add_argument("--revision",required=True)
    a=p.parse_args();d=audit(a.repo,a.catalog,a.revision,a.cache);a.output.write_bytes(dump(d))
    print(len(d["pinned"]),len(d["direct"]),sum(len(x["source_parts"]) for x in d["direct"]),len(d["representative_direct_version_checks"]))
    print(Counter((r.get("provider"),r.get("label")) for r in d["pinned"]))
    print(Counter((r.get("provider"),r.get("label")) for r in d["representative_direct_version_checks"]))
