"""Publish precautionary edition-specific rights markers without changing prior payloads.

Only the individually reviewed and reader-held 17 prior variants are eligible.
The wider Friedberg representative audit is not an authorization to hold any row.
"""
import json
from pathlib import Path
from judaica_rights_holds import holds

ROOT=Path(__file__).resolve().parent

def approved_items(root=ROOT):
    reader_holds=holds(root)
    audit=json.loads((root/"otzar_upstream_rights_audit.json").read_bytes())["pinned"]
    proof={p["reader_ids"][0]:p for p in audit}
    if len(proof)!=len(audit):raise ValueError("ambiguous provenance")
    out=[]
    for h in reader_holds.values():
        if h.get("provider")!="torat-emet":continue
        p=proof[h["reader_id"]]
        for field in ("path","sha256","claimed_licence","version","source","provider"):
            if p[field]!=h[field]:raise ValueError("hold evidence identity mismatch")
        if (p["api"]!=h["provenance_evidence"] or p["edition"]!=h["version"] or
            p["review_status"]!="conflicting upstream terms; separate grant unverified"):
            raise ValueError("hold provenance not reviewed")
        out.append({"hold":h,"evidence":p})
    return out

def apply(tables,manifest,rows,root=ROOT):
    approved={r["hold"]["reader_id"]:r for r in approved_items(root)}
    seen=set()
    for r in rows:
        h,p=r["hold"],r["evidence"];rid=h["reader_id"];k=p["variant"]
        if rid in seen or approved.get(rid)!=r:raise ValueError("unknown or duplicate upstream hold")
        seen.add(rid)
        v=tables["variants"][k];sid=k.rsplit("/",1)[0];s=tables["sources"][sid];m=manifest[k]
        if (v["path"]!=h["path"] or v["sha256"]!=h["sha256"] or v["source_url"]!=p["export_url"] or s["url"]!=p["export_url"] or
            v["licence"]!=h["claimed_licence"] or s["licence"]!=h["claimed_licence"] or s["edition"]!=h["version"] or
            v["credit"]!=s["credit"] or m["source"]!=s or
            any(m["variant"].get(f)!=value for f,value in v.items() if f not in ("author","work","source")) or
            sum(x.rsplit("/",1)[0]==sid for x in tables["variants"])!=1):
            raise ValueError("upstream hold catalogue identity changed "+k)
        marker=dict(status="held",reason=h["reason"],source=h["source"],reader_id=rid,
                    provenance_evidence=h["provenance_evidence"],upstream_terms=h["upstream_terms"],provider=h["provider"])
        for x in (v,s,m["variant"],m["source"]):
            if x.get("rights_hold") not in (None,marker):raise ValueError("conflicting rights marker "+k)
        for x in (s,m["source"]):
            if x["rights"]["pass"] is not True and x.get("rights_hold")!=marker:raise ValueError("unrelated rights decision "+k)
        for x in (v,s,m["variant"],m["source"]):x["rights_hold"]=marker
        for x in (s,m["source"]):x["rights"]["pass"]=False
