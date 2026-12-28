"""Generate reader pins only from a complete, verified immutable LTA publication."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import urllib.request

from mirror_lta_expansion import REGISTRY
from mirror_medieval_texts import REPO, snapshot

OUTPUT = REGISTRY.with_name("medieval_lta_expansion_published.json")


def make_pins(revision, receipt_path, receipt_raw, audit):
    if not re.fullmatch(r"[0-9a-f]{40}", revision) or receipt_path != "audit/"+snapshot(receipt_raw):
        raise ValueError("unverified revision or receipt digest")
    receipt = json.loads(receipt_raw)
    if receipt["registry"] != audit:
        raise ValueError("receipt is not for the reviewed audit")
    approved = {e["id"]: e for e in audit["editions"] if e["decision"] == "publish-tier-b"}
    expected = {}
    for ident,e in approved.items():
        path = f'authors/{e["author_id"]}/works/{e["work_id"]}/lta-{ident.replace("_","-")}/la-tei.xml'
        expected[path] = e
    actual = {v["path"]: v for v in receipt["published"]}
    if len(actual) != len(receipt["published"]) or set(actual) != set(expected):
        raise ValueError("incomplete or unexpected receipt paths")
    files = []
    for path,e in expected.items():
        v = actual[path]
        if (v["bytes"] != e["bytes"] or v["sha256"] != e["sha256"]
                or v["language"] != "la" or v["licence"] != "CC-BY-NC-4.0" or v["tier"] != "B"
                or v["source_url"] != e["source_url"] or v["format"] != "xml"
                or v["quality"] not in ("annotated-analytical-tei","annotated-edition-tei")):
            raise ValueError("receipt does not match licence or reviewed bytes: "+path)
        files.append(dict(id="lta-annotated."+e["id"].lower().replace("_","-"), path=path,
                          bytes=v["bytes"],sha256=v["sha256"],language="la",licence=v["licence"],
                          author=e["author"],title=e["title"],edition=e["edition"],
                          credit=v["credit"],notes=v["notes"],url=e["record"],
                          quality=v["quality"],tier="B"))
    return dict(revision=revision,receipt=receipt_path,files=files)


def remote(revision, path):
    return urllib.request.urlopen(f"https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}",timeout=300)


def verify_payload(revision, row):
    digest=hashlib.sha256()
    size=0
    with remote(revision,row["path"]) as response:
        while chunk := response.read(1024*1024):
            digest.update(chunk)
            size+=len(chunk)
            if size > row["bytes"]:
                raise ValueError("oversized immutable payload")
    if size != row["bytes"] or digest.hexdigest()!=row["sha256"]:
        raise ValueError("immutable read-back mismatch: "+row["path"])
    print("Verified",row["id"],size,flush=True)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--revision",required=True)
    p.add_argument("--receipt",required=True)
    args=p.parse_args()
    if not re.fullmatch(r"[0-9a-f]{40}",args.revision) or not re.fullmatch(
            r"audit/medieval_[0-9a-f]{64}\.json",args.receipt):
        p.error("Supply an immutable revision and a hashed receipt path")
    with remote(args.revision,args.receipt) as response:
        raw=response.read()
    pins=make_pins(args.revision,args.receipt,raw,json.loads(REGISTRY.read_text()))
    # Download bytes independently of the publisher, before writing any pins.
    with ThreadPoolExecutor(max_workers=4) as executor:
        list(executor.map(lambda row:verify_payload(args.revision,row),pins["files"]))
    OUTPUT.write_text(json.dumps(pins,indent=2,ensure_ascii=False)+"\n")
    print("Pinned",len(pins["files"]),args.revision)


if __name__=="__main__":
    main()
