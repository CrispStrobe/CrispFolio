"""Reader-offer quarantine; historical registry and HF receipt bytes stay intact."""
import json,re
from pathlib import Path

def holds(tool):
    path=Path(tool)/"judaica_rights_holds.json"
    if not path.exists():return {}
    data=json.loads(path.read_text())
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
