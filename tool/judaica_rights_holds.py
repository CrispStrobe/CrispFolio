"""Reader-offer quarantine; historical registry and HF receipt bytes stay intact."""
import json,re
from urllib.parse import urlsplit
from pathlib import Path

def holds(tool):
    path=Path(tool)/"judaica_rights_holds.json"
    data=json.loads(path.read_text()) if path.exists() else {"schema":1,"items":[]}
    if data["schema"]!=1:raise ValueError("unknown rights hold schema")
    out={}
    for r in data["items"]:
        if (r["status"]!="hold" or r["claimed_licence"]!="LicenseRef-Public-Domain" or
                r["kind"] not in {"direct","pinned"} or not r["path"] or
                "wikisource.org" not in r["source"] or r["reader_id"] in out):
            raise ValueError("invalid or duplicate rights hold")
        if r["kind"]=="pinned" and not re.fullmatch(r"[a-f0-9]{64}",r.get("sha256","")):
            raise ValueError("missing exact held digest")
        out[r["reader_id"]]=r
    upstream=Path(tool)/"judaica_upstream_rights_holds.json"
    if upstream.exists():
        data=json.loads(upstream.read_text())
        if data["schema"]!=1:raise ValueError("unknown upstream rights hold schema")
        for r in data["items"]:
            host=(urlsplit(r["source"]).hostname or "").lower()
            if (r["status"]!="hold" or r["kind"]!="pinned" or r["provider"]!="torat-emet" or
                r["claimed_licence"] not in {"LicenseRef-Public-Domain","CC-BY-NC-4.0"} or
                not r["path"].startswith("authors/") or not re.fullmatch(r"[a-f0-9]{64}",r["sha256"]) or
                not any(host==d or host.endswith("."+d) for d in ("toratemetfreeware.com","ateret4u.com")) or
                not r["provenance_evidence"].startswith("https://www.sefaria.org/api/texts/versions/") or
                r["upstream_terms"]!="https://www.toratemetfreeware.com/online/a_rights.html" or
                not r["reason"] or r["reader_id"] in out):
                raise ValueError("invalid upstream rights hold")
            out[r["reader_id"]]=r
    return out

def pinned_held(items,reader_id,row):
    h=items.get(reader_id)
    if not h:return False
    # A changed row under a held ID must be re-reviewed, never silently restored.
    if h["kind"]!="pinned" or any(row.get(k)!=h[k] for k in ("path","sha256")):
        raise ValueError("held reader identity changed: "+reader_id)
    return True

def direct_held(items,reader_id,row):
    h=items.get(reader_id)
    if not h:return False
    if h["kind"]!="direct" or not any(f["path"]==h["path"] for f in row["files"].values()):
        raise ValueError("held reader identity changed: "+reader_id)
    return True
