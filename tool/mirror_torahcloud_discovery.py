#!/usr/bin/env python3
"""Mirror specifically reviewed independent Sefaria editions, never TorahCloud assets."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import re
import time
from urllib.parse import urlparse

from mirror_hq_etext import TABLES, REPO, jsonl, load_jsonl, verify
from mirror_hq_hebrew import get, stats

from tc_rights import CORRECTIONS, REGISTRY, effective
LICENCES = {
    "Public Domain": "LicenseRef-Public-Domain", "PD": "LicenseRef-Public-Domain",
    "CC0": "CC0-1.0", **CORRECTIONS,
    "CC-BY-NC": "CC-BY-NC-4.0", "CC-BY-NC-SA": "CC-BY-NC-SA-4.0",
}


def validate_row(r):
    r = effective(r)
    if r["source_license"] not in LICENCES or r["licence"] != LICENCES[r["source_license"]]:
        raise ValueError("unapproved licence")
    tier = "B" if "-NC" in r["licence"] or "-SA" in r["licence"] else "A"
    if tier != r["tier"]:
        raise ValueError("tier mismatch")
    if urlparse(r["source_url"]).hostname != "storage.googleapis.com" or not urlparse(r["source_url"]).path.startswith("/sefaria-export/json/"):
        raise ValueError("not independent Sefaria export")
    if urlparse(r["api"]).hostname != "www.sefaria.org" or not urlparse(r["api"]).path.startswith("/api/texts/versions/"):
        raise ValueError("not Sefaria edition API")
    for key in ("author", "work", "source_id", "variant"):
        if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", r[key]):
            raise ValueError("unsafe ID")
    if r["path"] != f"authors/{r['author']}/works/{r['work']}/{r['source_id']}/{r['variant']}.json":
        raise ValueError("path mismatch")
    if "source_actual_language" in r and not (
            r["source_actual_language"] == "he" and r["language"] == "arc"
            and r["export_language"] == "he" and r["version"] == "Wikisource Talmud Bavli"
            and r.get("categories", [])[:2] == ["Talmud", "Bavli"]):
        raise ValueError("unapproved export language override")
    if not r["credit"] or not r["scope"] or not r["version"]:
        raise ValueError("missing edition attribution")


def segments(node):
    if isinstance(node, str):
        yield node
    elif isinstance(node, list):
        for v in node:
            yield from segments(v)
    elif isinstance(node, dict):
        for v in node.values():
            yield from segments(v)
    else:
        raise ValueError("invalid source text structure")


def checked(r, raw, versions):
    validate_row(r)
    verify(raw, r, r["path"])
    j = json.loads(raw)
    expected = {"title": r["title"], "versionTitle": r["version"], "license": r["source_license"],
                "language": r["export_language"]}
    if any(j.get(k) != v for k, v in expected.items()) or not j.get("text"):
        raise ValueError("export edition or rights drift")
    matches = [v for v in versions if v.get("versionTitle") == r["version"] and v.get("language") == r["export_language"]]
    if len(matches) != 1 or matches[0].get("license") != r["source_license"]:
        raise ValueError("live rights drift")
    v = matches[0]
    if (v.get("actualLanguage") or v["language"]) != r.get("source_actual_language", r["language"]):
        raise ValueError("actual language drift")
    if v.get("versionSource") != r["version_source"] or v.get("versionNotes", "") != r["version_notes"]:
        raise ValueError("edition provenance drift")
    ss = list(segments(j["text"]))
    count = sum(bool(re.sub(r"<[^>]*>", "", s).strip()) for s in ss)
    if not count or count != r["nonempty_segments"] or len(ss) - count != r["empty_segments"] or stats(j) != r["pointing"]:
        raise ValueError("text statistics mismatch")


def records(r):
    r = effective(r)
    validate_row(r)
    a, w, s, v = (r[k] for k in ("author", "work", "source_id", "variant"))
    directory = f"authors/{a}/works/{w}"
    ident = f"{a}/{w}/{s}/{v}"
    notes = r["scope"] + "; independently sourced Sefaria e-text, not TorahCloud; no independent proofreading or alignment claim."
    return {
        "authors": {"id": a, "name": r["author_name"], "works_path": f"authors/{a}/works"},
        "works": {"id": f"{a}/{w}", "author": a, "work": w, "title": r["title"], "directory": directory},
        "sources": {"id": f"{a}/{w}/{s}", "author": a, "work": w, "source": s, "title": r["title"],
                    "original_title": r["heTitle"], "edition": r["version"], "publisher": "Sefaria",
                    "licence": r["licence"], "credit": r["credit"], "url": r["source_url"],
                    "notes": notes, "quality": r.get("quality", "transcription"), "collection": "torahcloud-independent-judaica",
                    "rights": {"pass": True, "api": r["api"], "label": r["source_license"],
                               "version_source": r["version_source"], "tier": r["tier"]}},
        "variants": {"id": ident, "author": a, "work": w, "source": s, "variant": v, "language": r["language"],
                     "format": "json", "path": r["path"], "licence": r["licence"], "credit": r["credit"],
                     "bytes": r["bytes"], "sha256": r["sha256"], "quality": r.get("quality", "transcription"),
                     "notes": notes, "source_url": r["source_url"], "pointing": r["pointing"],
                     "tier": r["tier"], "nonempty_segments": r["nonempty_segments"], "empty_segments": r["empty_segments"]},
    }


def merge(tables, manifest, rows):
    """Reject collisions rather than overwrite existing sources, including other variant paths."""
    by_sha = {v.get("sha256"): k for k, v in tables["variants"].items()}
    by_path = {v.get("path"): k for k, v in tables["variants"].items()}
    for r in rows:
        rec = records(r)
        key = rec["variants"]["id"]
        for found in (by_sha.get(r["sha256"]), by_path.get(r["path"])):
            if found is not None and found != key:
                raise ValueError("duplicate exact edition already exists: " + found)
        for t, item in rec.items():
            previous = tables[t].get(item["id"])
            if previous is not None and t in ("sources", "variants") and previous != item:
                raise ValueError("catalog collision " + item["id"])
            tables[t].setdefault(item["id"], item)
        nested = dict(id=key, author=tables["authors"][rec["authors"]["id"]],
                      work=tables["works"][rec["works"]["id"]], source=tables["sources"][rec["sources"]["id"]],
                      variant={k: v for k, v in rec["variants"].items() if k not in ("author", "work", "source")})
        if key in manifest and manifest[key] != nested:
            raise ValueError("manifest collision " + key)
        manifest[key] = nested
        by_sha[r["sha256"]] = key
        by_path[r["path"]] = key


def publish(rows, output):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise RuntimeError("HF_TOKEN missing")
    api = HfApi(token=token)
    audit = REGISTRY.read_bytes()
    audit_path = "audit/torahcloud_independent_" + hashlib.sha256(audit).hexdigest() + ".json"

    def remote(path, rev):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=rev, token=token)).read_bytes()

    for attempt in range(3):
        rev = api.repo_info(REPO, repo_type="dataset", revision="main").sha
        files = set(api.list_repo_files(REPO, repo_type="dataset", revision=rev))
        tables = {t: load_jsonl(remote(f"catalog/{t}.jsonl", rev)) for t in TABLES}
        manifest = load_jsonl(remote("manifest.jsonl", rev))
        merge(tables, manifest, rows)
        catalogs = {f"catalog/{t}.jsonl": tables[t] for t in TABLES}
        catalogs["manifest.jsonl"] = manifest
        ops = []

        def add(path, data, mutable=False):
            if path in files:
                if remote(path, rev) == data:
                    return
                if not mutable:
                    raise ValueError("immutable path collision " + path)
            ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))

        for r in rows:
            add(r["path"], (output / r["path"]).read_bytes())
        add(audit_path, audit)
        for path, table in catalogs.items():
            add(path, jsonl(table), mutable=True)
        try:
            if ops:
                rev = api.create_commit(repo_id=REPO, repo_type="dataset", revision="main", parent_commit=rev,
                                        operations=ops, commit_message="Independent Sefaria Judaica editions").oid
            break
        except HfHubHTTPError as err:
            if attempt == 2 or err.response.status_code not in (409, 412):
                raise
            time.sleep(2**attempt)
    def verify_remote(r):
        verify(remote(r["path"], rev), r, r["path"])
    with ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(verify_remote, rows))
    for path, table in catalogs.items():
        if load_jsonl(remote(path, rev)) != table:
            raise ValueError("remote catalog mismatch")
    if remote(audit_path, rev) != audit:
        raise ValueError("remote audit mismatch")
    print("Verified HF revision:", rev, flush=True)
    return rev


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--cache", type=Path, help="Local exact export payload files")
    args = parser.parse_args()
    rows = json.loads(REGISTRY.read_text())["works"]
    if not rows or len({r["path"] for r in rows}) != len(rows) or len({r["sha256"] for r in rows}) != len(rows):
        raise ValueError("empty or duplicated registry")
    for r in rows:
        validate_row(r)
    urls = sorted({r["api"] for r in rows})
    with ThreadPoolExecutor(max_workers=6) as pool:
        versions = dict(zip(urls, pool.map(
            lambda url: json.loads(get(url, {"www.sefaria.org", "sefaria.org"})), urls)))
    def verify_local(r):
        raw = (args.cache / r["path"]).read_bytes() if args.cache else get(r["source_url"], {"storage.googleapis.com"})
        checked(r, raw, versions[r["api"]])
        p = args.output / r["path"]
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(raw)
        print("Verified", r["path"], len(raw), flush=True)
    with ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(verify_local, rows))
    if args.publish:
        rev = publish(rows, args.output)
        (args.output / "receipt.json").write_text(json.dumps({"revision": rev, "registry_sha256": hashlib.sha256(REGISTRY.read_bytes()).hexdigest()}, indent=2) + "\n")


if __name__ == "__main__":
    main()
