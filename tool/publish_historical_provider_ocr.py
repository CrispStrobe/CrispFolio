#!/usr/bin/env python3
"""Publish only the three pinned, screened historical IA page OCR derivatives.

Original scans/OCR and source rights are retained. The page labels distinguish
OCR order from scan leaves; quality flags are NOT proof of collation or CER.
"""
import argparse
import json
from pathlib import Path
import time

from screen_historical_provider_ocr import REGISTRY, screen, sha
from compact_alto_readings import MAX_COMMIT_ATTEMPTS, commit_retry_delay, file_sha, rows, write_rows

REPO = "cstr/crispfolio-sources"
REVIEWED = Path(__file__).with_name("reviewed_provider_ocr.json")
PD = "LicenseRef-Public-Domain"


def stage_variant(d, report, old, source, out):
    """Match the audited item, original catalogue payload and screening receipt."""
    item = d["item"]
    lang = d["language"]
    if d["provider"] != "ia-historical" or not d.get("rights_evidence"):
        raise ValueError("Not a reviewed historical edition")
    sid = "internet-archive-" + item
    key = f'{d["author"]}/{d["work"]}/{sid}'
    directory = f'authors/{d["author"]}/works/{d["work"]}/{sid}'
    origin = f'{directory}/{lang}-' + ("raw-ocr.txt" if d["format"] == "txt" else "facsimile.pdf")
    if not (old["path"] == origin and old["sha256"] == d["sha256"]
            and old["bytes"] == d["bytes"] and old["licence"] == source["licence"] == PD
            and source["id"] == key and source["url"] == d["meta_url"]
            and source["edition"] == d["edition"] and d["rights_evidence"] in str(source.get("rights"))
            and old.get("store_eligible") is False
            and old.get("commercial_training_candidate") is False
            and old.get("licence_tier") == "B"):
        raise ValueError("Exact source identity, rights or digest mismatch")
    if not (report["status"] == "screened" and report["quality"]["pass_gate"]
            and report["quality"]["xml_to_text_letter_ratio"] == 1.0):
        raise ValueError("OCR did not pass the pinned page coverage gate")
    local = out / (item + "-page-ocr.txt")
    if (file_sha(local) != report["reading_sha256"]
            or local.stat().st_size != report["reading_bytes"]):
        raise ValueError("Screened reading changed")
    page_audit = out / (item + "-pages.json")
    new = dict(old, id=key + "/" + lang + "-provider-page-ocr",
               variant=lang + "-provider-page-ocr",
               path=f'{directory}/{lang}-provider-page-ocr.txt',
               format="txt", bytes=local.stat().st_size, sha256=file_sha(local),
               quality="Unproofread historical provider OCR; page/scan-leaf indexed; automated script and coverage screening only",
               credit=old["credit"] + "; CrispFolio page indexing of the exact Internet Archive DjVu OCR layer",
               notes=f'{d["note"]} Preserves all OCR words in provider order and records {len(report["quality"]["review_pages"])} flagged OCR pages. Not a proofread edition, no CER or printed pagination claim.',
               source_url=f"https://archive.org/download/{item}/{item}_djvu.xml",
               derived_from=origin, derived_from_sha256=old["sha256"],
               conversion_type="ia-djvu-page-v1", conversion_verified=True,
               provider_sha256=report["provider_sha256"],
               excluded_access_leaves=report["excluded_access_leaves"],
               page_coverage=report["quality"],
               page_audit_sha256=file_sha(page_audit),
               tier="B", licence_tier="B", store_eligible=False, commercial_training_candidate=False)
    return new, local, page_audit


def run(out, publish):
    from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd
    from huggingface_hub.utils import HfHubHTTPError
    api = HfApi()
    out.mkdir(parents=True, exist_ok=True)
    reviewed = {r["item"]:r for r in json.loads(REVIEWED.read_text())}
    registry = [d for d in json.loads(REGISTRY.read_text())
                if d["item"] in reviewed and d["format"] == (
                    "pdf" if d["item"] == "abhandlungdermus00frbduoft" else "txt")]
    if len(registry) != len(reviewed) or len(reviewed) != 3:
        raise ValueError("Reviewed registry changed")
    rev = api.dataset_info(REPO).sha
    def remote(path, revision):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision))
    def read(path, revision):
        return rows(remote(path, revision))
    variants = {v["path"]:v for v in read("catalog/variants.jsonl", rev)}
    sources = {s["id"]:s for s in read("catalog/sources.jsonl", rev)}
    staged = []
    for d in registry:
        item, lang = d["item"], d["language"]
        key = f'{d["author"]}/{d["work"]}/internet-archive-{item}'
        path = f'authors/{d["author"]}/works/{d["work"]}/internet-archive-{item}/{lang}-' + ("raw-ocr.txt" if d["format"]=="txt" else "facsimile.pdf")
        old, source = variants[path], sources[key]
        # Independent dataset readback of the exact underlying evidence.
        origin = remote(path, rev)
        if file_sha(origin) != d["sha256"] or origin.stat().st_size != d["bytes"]:
            raise ValueError("Original dataset payload mismatch")
        report = screen(d, out)
        if report != reviewed[item]:
            raise ValueError("OCR screen differs from reviewed receipt: " + item)
        new, local, page_audit = stage_variant(d, report, old, source, out)
        staged.append((old, source, new, local, page_audit))
        print("SCREENED EXACT", new["path"], report["reading_sha256"], report["quality"]["pages"], flush=True)
    if not publish:
        return
    for attempt in range(MAX_COMMIT_ATTEMPTS):
        parent = api.dataset_info(REPO).sha
        vr = read("catalog/variants.jsonl", parent)
        mr = read("manifest.jsonl", parent)
        sr = {s["id"]:s for s in read("catalog/sources.jsonl",parent)}
        vp = {v["path"]:v for v in vr}
        mp = {m["variant"]["path"]:m for m in mr if isinstance(m.get("variant"),dict) and m["variant"].get("path")}
        added, ops, checks = [], [], {}
        for old, source, new, local, page_audit in staged:
            if vp.get(old["path"]) != old or sr.get(source["id"]) != source:
                raise ValueError("Source rights or bytes changed during screening")
            audit_path = "audit/provider-ocr-pages/" + new["page_audit_sha256"] + ".json"
            existing = vp.get(new["path"])
            if existing:
                if existing != new or file_sha(remote(new["path"],parent)) != new["sha256"] or file_sha(remote(audit_path,parent)) != new["page_audit_sha256"]:
                    raise ValueError("Existing derivative differs")
                if mp.get(new["path"], {}).get("variant") != new:
                    raise ValueError("Existing derivative missing from manifest")
                continue
            if api.file_exists(REPO,new["path"],repo_type="dataset",revision=parent):
                raise ValueError("Uncatalogued payload collision")
            vr.append(new)
            mr.append(dict(mp[old["path"]], id=new["id"], variant=new))
            added.append(new)
            checks[new["path"]] = local
            checks[audit_path] = page_audit
        if not added:
            print("ALL THREE EXACT DERIVATIVES ALREADY PUBLISHED AND VERIFIED", parent, flush=True)
            return
        for path, data in [("catalog/variants.jsonl",vr),("manifest.jsonl",mr)]:
            local = out / Path(path).name
            write_rows(local,data)
            checks[path] = local
        receipt = out / "published-receipt.json"
        receipt.write_text(json.dumps(dict(parent=parent, source_revision=rev, added=added,
                                           pinned_screening=list(reviewed.values())),ensure_ascii=False,indent=2))
        checks["audit/historical-provider-ocr-"+file_sha(receipt)+".json"] = receipt
        for path, local in checks.items():
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=local))
        try:
            commit = api.create_commit(REPO,repo_type="dataset",parent_commit=parent,operations=ops,
                                       commit_message=f"Publish {len(added)} screened page-indexed historical provider OCR readings")
        except HfHubHTTPError as err:
            if err.response is None or err.response.status_code not in (409,412) or attempt+1==MAX_COMMIT_ATTEMPTS:
                raise
            delay = commit_retry_delay(attempt)
            print("Concurrent publication; retry on fresh parent in",delay,"seconds",flush=True)
            time.sleep(delay)
            continue
        for path, local in checks.items():
            if file_sha(remote(path,commit.oid)) != file_sha(local):
                raise ValueError("Independent readback mismatch "+path)
        print("PUBLISHED AND VERIFIED",commit.oid,len(added),flush=True)
        return


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out",type=Path,default=Path("provider-ocr-report"))
    ap.add_argument("--publish",action="store_true")
    args = ap.parse_args()
    run(args.out,args.publish)
