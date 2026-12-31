"""Publish consecutive independent Judaica batches in one leased HF commit.

Registry files remain individually auditable and receive independent receipts
only after byte-for-byte readback of *all* files in the atomic bundle.
Preflight detects collisions before downloads/reader tests. A reconciled row
is excluded only when exact source, identity, rights, payload and reader pin
all match the previously published edition.
"""
from __future__ import annotations
import argparse, json, os, re
from pathlib import Path
from otzar_acquire import dump, sha
import otzar_publish as otz

ROOT=Path(__file__).resolve().parent
BATCHES=("otzar_rabbinic","otzar_thought")
HOLD_REASON="Sefaria PD label conflicts with cited Wikisource digital edition; independent edition-level rights review pending."
TABLE_FILES=tuple(f"catalog/{t}.jsonl" for t in otz.TABLES)+("manifest.jsonl",)

def registries(root=ROOT):
    return [(name,root/(name+"_editions.json"),json.loads((root/(name+"_editions.json")).read_bytes())) for name in BATCHES]

def exact_existing(tables,manifest,reconciliation,remote,reader_dir):
    r=reconciliation["row"];otz.validate(r);k=reconciliation["existing_id"]
    v=tables["variants"][k];sid=k.rsplit("/",1)[0];source=tables["sources"][sid]
    if any(v.get(field)!=r[field] for field in ("sha256","bytes","source_url","licence","tier","language","work")):
        raise ValueError("reconciled source identity differs: "+k)
    if (v["author"]!=reconciliation["existing_author"] or source.get("source_author_topics")!=r.get("source_author_topics") or
        not r.get("source_author_topics") or v["path"]!=reconciliation["existing_path"] or source["licence"]!=r["licence"] or
        source["rights"].get("pass") is not True or source["edition"].strip()!=r["version"].strip() or
        any(manifest[k]["variant"].get(field)!=v[field] for field in ("sha256","bytes","path","licence"))):
        raise ValueError("reconciled source rights or manifest differs: "+k)
    rid=reconciliation["existing_reader_id"];collection=rid.split(".",1)[0]
    if collection!="judaica-etext-"+r["tier"].lower():raise ValueError("unexpected existing reader tier")
    path=reader_dir/(collection.replace("-","_")+".g.dart")
    rows=[line.split("\t") for line in path.read_text().splitlines() if line.startswith(rid+"\t")]
    pin="|".join((v["path"],v["sha256"],reconciliation["reader_revision"]))
    if len(rows)!=1 or rows[0][6]!=pin or rows[0][7]!=r["licence"]:raise ValueError("existing reader pin changed: "+rid)
    otz.verify_bytes(dict(r,path=v["path"]),remote(v["path"]))

def apply_rights_holds(tables,manifest,holds):
    """Mark exact held catalog rows unsafe to offer, without changing bytes,
    historic claimed licence, tier labels, credit, or publication receipts."""
    variants=tables["variants"];by_path={v["path"]:k for k,v in variants.items()}
    for h in holds["items"]:
        if h["kind"]!="pinned":continue
        k=by_path[h["path"]];v=variants[k];sid=k.rsplit("/",1)[0];s=tables["sources"][sid]
        # Legacy readers may cite only the edition name in their historic
        # credit. Require the exact export URL, credit and edition as well as
        # separately recorded live API provenance; never infer from author age.
        legacy = h.get("legacy_catalog_source")
        provenance = (h["source"] in v["credit"] if not legacy else
            v.get("source_url")==s.get("url")==legacy and
            v.get("credit")==s.get("credit")==h.get("legacy_credit") and
            s.get("edition")==h["version"] and
            bool(h.get("provenance_evidence")) and bool(h.get("additional_source")))
        if (v["sha256"]!=h["sha256"] or v["licence"]!=h["claimed_licence"] or
            s["licence"]!=h["claimed_licence"] or not provenance or
            sum(x.rsplit("/",1)[0]==sid for x in variants)!=1):
            raise ValueError("held source identity changed: "+k)
        if any(manifest[k]["variant"].get(f)!=v[f] for f in ("path","sha256","licence")):
            raise ValueError("held manifest identity changed: "+k)
        marker={"status":"held","reason":HOLD_REASON,"source":h["source"],"reader_id":h["reader_id"]}
        for record in (v,s,manifest[k]["variant"],manifest[k]["source"]):
            if record.get("rights_hold") not in (None,marker):raise ValueError("conflicting rights hold: "+k)
            record["rights_hold"]=marker
        for record in (s,manifest[k]["source"]):
            record["rights"]["pass"]=False

def prepare_catalog(regs,remote,root=ROOT):
    tables={t:otz.read_table(remote(f"catalog/{t}.jsonl")) for t in otz.TABLES}
    manifest=otz.read_table(remote("manifest.jsonl"))
    reader_dir=root.parent/"packages/folio_import/lib/src/works"
    for _,_,reg in regs:
        for rec in reg.get("reconciled_exact",[]):exact_existing(tables,manifest,rec,remote,reader_dir)
        otz.merge(tables,manifest,reg["works"])
        otz.apply_quality_corrections(tables,manifest,reg.get("quality_corrections",[]))
    holds=json.loads((root/"judaica_rights_holds.json").read_bytes())
    apply_rights_holds(tables,manifest,holds)
    return {f"catalog/{t}.jsonl":otz.table_bytes(tables[t]) for t in otz.TABLES}|{"manifest.jsonl":otz.table_bytes(manifest)}

def bundle_files(regs,output,remote,commit_dir,root=ROOT):
    out=prepare_catalog(regs,remote,root)
    for _,path,reg in regs:
        raw=path.read_bytes();out["audit/otzar_independent_"+sha(raw)+".json"]=raw
        for row in reg["works"]:
            data=(output/row["path"]).read_bytes();otz.verify_bytes(row,data);out[row["path"]]=data
    # Hold provenance is immutable and separately verified.
    audit=(root/"judaica_rights_holds.json").read_bytes()
    out["audit/judaica_rights_holds_"+sha(audit)+".json"]=audit
    for path,raw in out.items():
        p=commit_dir/path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
    return out

def write_receipts(regs,output,bundle_receipt):
    expected=sum(len(reg["works"]) for _,_,reg in regs)+len(TABLE_FILES)+len(regs)+1
    if bundle_receipt["verified_files"]!=expected or not re.fullmatch(r"[a-f0-9]{40}",bundle_receipt["revision"]):
        raise ValueError("incomplete bundle readback")
    for name,p,reg in regs:
        receipt={"revision":bundle_receipt["revision"],"registry_sha256":sha(p.read_bytes()),
                 "verified_files":len(reg["works"])+6,"bundle_verified_files":expected,
                 "bundle_registry_sha256":bundle_receipt["registry_sha256"]}
        (output/(name+"_revision.json")).write_bytes(dump(receipt))

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--commit-dir",type=Path,required=True)
    p.add_argument("--remote-dir",type=Path);p.add_argument("--preflight",action="store_true");p.add_argument("--publish",action="store_true");p.add_argument("--cached",action="store_true")
    args=p.parse_args();regs=registries();rows=[r for _,_,reg in regs for r in reg["works"]]
    if args.preflight:
        if args.remote_dir:remote=lambda path:(args.remote_dir/path).read_bytes()
        else:
            from huggingface_hub import HfApi,hf_hub_download
            parent=HfApi().repo_info(otz.REPO,repo_type="dataset").sha
            remote=lambda path:Path(hf_hub_download(otz.REPO,path,repo_type="dataset",revision=parent)).read_bytes()
            print("Preflight HF revision "+parent,flush=True)
        prepare_catalog(regs,remote);print("Preflight passed: "+str(len(rows))+" new editions",flush=True);return
    if not args.cached:otz.download(rows,args.output)
    if args.publish:
        args.output.mkdir(parents=True,exist_ok=True)
        meta=args.output/"bundle_registry.json"
        meta.write_bytes(dump({"schema":1,"registries":[{"name":name,"sha256":sha(path.read_bytes())} for name,path,_ in regs],
            "rights_holds_sha256":sha((ROOT/"judaica_rights_holds.json").read_bytes())}))
        otz.publish(rows,args.output,args.commit_dir,meta,prepare_files=lambda rows,output,remote,commit_dir,registry:bundle_files(regs,output,remote,commit_dir))
        write_receipts(regs,args.output,json.loads((args.output/"receipt.json").read_bytes()))
    elif args.remote_dir:bundle_files(regs,args.output,lambda path:(args.remote_dir/path).read_bytes(),args.commit_dir)

if __name__=="__main__":main()
