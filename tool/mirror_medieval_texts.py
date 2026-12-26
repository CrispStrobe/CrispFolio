#!/usr/bin/env python3
"""Mirror pinned public-domain historical OCR and manuscript images; never put payloads in Git."""
import argparse
import gzip
import io
import time
import urllib.error
from functools import lru_cache
import hashlib
import json
import os
from pathlib import Path
import re
import urllib.parse
import urllib.request

REGISTRY = Path(__file__).with_name("medieval_text_sources.json")
REPO = "cstr/crispfolio-sources"
PDM = "https://creativecommons.org/publicdomain/mark/1.0"
CC_BY = "https://creativecommons.org/licenses/by/4.0"
TABLES = ("authors", "works", "sources", "variants")
def canonical_rights(s):
    return s.replace("http://", "https://", 1).rstrip("/")

def fetch(url, host):
    for attempt in range(4):
        try:
            return fetch_once(url, host)
        except (urllib.error.URLError, TimeoutError) as error:
            if attempt == 3 or (isinstance(error, urllib.error.HTTPError)
                                and error.code not in (408, 429, 500, 502, 503, 504)):
                raise
            time.sleep(3 * 2 ** attempt)


@lru_cache(maxsize=32)
def manifest_bytes(url):
    return fetch(url, "fragmentarium.ms")


def fetch_once(url, host):
    def allowed(u):
        p = urllib.parse.urlparse(u)
        return p.scheme == "https" and (p.hostname == host or p.hostname.endswith("." + host)) and not p.username and not p.password
    class Redirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, req, fp, code, msg, headers, newurl):
            if not allowed(newurl):
                raise ValueError("unexpected redirect host")
            return super().redirect_request(req, fp, code, msg, headers, newurl)
    if not allowed(url):
        raise ValueError("unexpected source host")
    with urllib.request.build_opener(Redirect()).open(
        urllib.request.Request(url, headers={"User-Agent": "CrispFolio historical text mirror/1.0"}), timeout=300
    ) as response:
        return response.read()

def verify_bytes(row, data):
    if len(data) != row["bytes"] or hashlib.sha256(data).hexdigest() != row["sha256"]:
        raise ValueError("checksum mismatch: " + row["path"])
    if row.get("sha1") and hashlib.sha1(data).hexdigest() != row["sha1"]:
        raise ValueError("source checksum mismatch")
    if row["path"].endswith(".txt"):
        if len(data.decode("utf-8").strip()) < 1000:
            raise ValueError("empty OCR")
    elif row["path"].endswith(".pdf"):
        if not data.startswith(b"%PDF-") or b"%%EOF" not in data[-4096:]:
            raise ValueError("invalid PDF")
    elif not data.startswith(b"\xff\xd8"):
        raise ValueError("not JPEG")

PDF_PATH = "digitizations/wroclaw/if724/document.pdf"
PDF_URL = "https://bibliotekacyfrowa.pl/Content/41059/PDF/document.pdf"
PDF_RECORD = "https://bibliotekacyfrowa.pl/dlibra/publication/32901/"


def check_pdf_record(html):
    from html.parser import HTMLParser

    class Fields(HTMLParser):
        def handle_starttag(self, tag, attrs):
            if tag == "meta":
                a = dict(attrs)
                fields.setdefault(a.get("name"), set()).add(a.get("content"))

    fields = {}
    Fields().feed(html)
    if (fields.get("DC.source") != {"I F 724"} or
            PDF_URL not in fields.get("DC.identifier", set()) or
            fields.get("DC.rights") != {"Znak domeny publicznej 1.0",
                                        PDM + "/deed.pl",
                                        "Dostępne publicznie bez ograniczeń"}):
        raise ValueError("Wrocław record changed, recheck rights and shelfmark")


def validate_path(row):
    path = row["path"]
    if path == PDF_PATH:
        if (row["download_url"] != PDF_URL or row["rights_evidence"] != PDF_RECORD
                or canonical_rights(row["rights_uri"]) != PDM):
            raise ValueError("unexpected Wrocław PDF")
        return
    if not re.fullmatch(r"[a-z0-9][a-z0-9/_-]*\.(txt|jpg)", path) or ".." in path:
        raise ValueError("invalid path")
    if canonical_rights(row["rights_uri"]) not in ({PDM} if row.get("identifier") else {PDM, CC_BY}):
        raise ValueError("rights not cleared")
    if row.get("identifier"):
        expected = f'authors/{row["author"]}/works/{row["work"]}/{row["source"]}/{row["language"]}-ocr.txt'
        if path != expected:
            raise ValueError("path does not match metadata")
    elif not re.fullmatch(r"digitizations/fragmentarium/f-[a-z0-9]{4}/[0-9]{5}\.jpg", path):
        raise ValueError("unexpected manuscript path")

def unpack_search_text(row, data):
    if len(data) != row["source_bytes"] or hashlib.sha1(data).hexdigest() != row["source_sha1"]:
        raise ValueError("compressed source changed")
    with gzip.GzipFile(fileobj=io.BytesIO(data)) as stream:
        return stream.read(row["bytes"] + 1)


def storage_copy(md, identifier, filename):
    directory = md.get("dir", "")
    if not re.fullmatch(r"/[0-9]+/items/" + re.escape(identifier), directory):
        raise ValueError("unexpected IA item directory")
    for server in (md.get("d1"), md.get("d2")):
        if not server or not re.fullmatch(r"ia[0-9]+[.]us[.]archive[.]org", server):
            continue
        try:
            url = f"https://{server}{directory}/" + urllib.parse.quote(filename, safe="")
            return fetch_once(url, "archive.org")
        except (urllib.error.URLError, TimeoutError):
            continue
    raise ValueError("no available IA storage copy")


def acquire(row, output):
    validate_path(row)
    if row["path"] == PDF_PATH:
        host = "bibliotekacyfrowa.pl"
        check_pdf_record(fetch(PDF_RECORD, host).decode("utf-8"))
    elif row.get("identifier"):
        id = row["identifier"]
        if not re.fullmatch(r"[A-Za-z0-9_-]+", id):
            raise ValueError("invalid IA identifier")
        md = json.loads(fetch("https://archive.org/metadata/" + id, "archive.org"))
        meta = md["metadata"]
        if canonical_rights(meta.get("licenseurl", "")) != PDM or str(meta.get("access-restricted-item", "false")).lower() not in ("false", "0", "none", ""):
            raise ValueError("rights changed or restricted")
        fs = [f for f in md["files"] if f.get("format") == row.get("ia_format", "DjVuTXT")
              and not f.get("private") and f.get("sha1") == row.get("source_sha1", row["sha1"])
              and int(f["size"]) == row.get("source_bytes", row["bytes"])]
        if len(fs) != 1 or row["download_url"] != "https://archive.org/download/" + id + "/" + urllib.parse.quote(fs[0]["name"]):
            raise ValueError("source file changed")
        host = "archive.org"
    else:
        manifest = manifest_bytes(row["rights_evidence"])
        if hashlib.sha256(manifest).hexdigest() != row["manifest_sha256"]:
            raise ValueError("manuscript manifest changed; re-audit")
        host = "fragmentarium.ms"
    path = output / row["path"]
    cached = path.exists()
    if cached:
        data = path.read_bytes()
    else:
        try:
            data = fetch(row["download_url"], host)
        except urllib.error.HTTPError as error:
            # Some public IA derivatives return 500 through /download. Consult
            # only the item's own storage hosts after the rights and file checks.
            if not row.get("identifier") or error.code not in (500, 502, 503, 504):
                raise
            data = storage_copy(md, id, fs[0]["name"])
    if not cached and row.get("ia_format") == "OCR Search Text":
        data = unpack_search_text(row, data)
    verify_bytes(row, data)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return path

def records(row):
    a,w,s = (row[k] for k in ("author","work","source"))
    vid = row["language"] + "-ocr"
    aid, wid, sid, key = a, f"{a}/{w}", f"{a}/{w}/{s}", f"{a}/{w}/{s}/{vid}"
    credit = row["credit"] + "; Internet Archive " + row["identifier"]
    return {
        "authors": dict(id=aid, name=row["author_name"], works_path=f"authors/{a}/works"),
        "works": dict(id=wid, author=a, work=w, title=row["work_title"], directory=f"authors/{a}/works/{w}"),
        "sources": dict(id=sid, author=a, work=w, source=s, title=row["source_title"], publisher=row["publisher"], year=row["year"], licence="public_domain", credit=credit, url=row["source_url"], notes=row["notes"], quality="raw-ocr", rights={"uri":row["rights_uri"],"evidence":row["rights_evidence"]}, collection="medieval-historical-ocr"),
        "variants": dict(id=key, author=a, work=w, source=s, variant=vid, path=row["path"], language=row["language"], format="txt", licence="public_domain", credit=credit, bytes=row["bytes"], sha256=row["sha256"], quality="raw-ocr", notes=row["notes"], source_url=row["download_url"]),
    }

def merge_catalog(tables, manifest, rows):
    for row in rows:
        rec = records(row)
        for t, r in rec.items():
            previous = tables[t].get(r["id"])
            if previous is not None and t in ("sources","variants") and previous != r:
                raise ValueError("catalog collision: " + r["id"])
            tables[t].setdefault(r["id"], r)
        key = rec["variants"]["id"]
        nested = dict(id=key, author=tables["authors"][rec["authors"]["id"]], work=tables["works"][rec["works"]["id"]], source=tables["sources"][rec["sources"]["id"]], variant={k:v for k,v in rec["variants"].items() if k not in ("author","work","source")})
        if key in manifest and manifest[key] != nested:
            raise ValueError("manifest collision: " + key)
        manifest[key] = nested
    return tables, manifest

def load_jsonl(data):
    rows = {}
    for line in data.splitlines():
        if line.strip():
            r=json.loads(line)
            if r["id"] in rows:
                raise ValueError("duplicate catalog ID: "+r["id"])
            rows[r["id"]]=r
    return rows

def jsonl(rows):
    return "".join(json.dumps(rows[k],ensure_ascii=False)+"\n" for k in sorted(rows)).encode()

def payloads(registry):
    return registry["texts"] + registry["images"] + registry.get("documents", [])


SUPPLEMENT = REGISTRY.with_name("medieval_dionysius.json")


def snapshot(data):
    return "medieval_" + hashlib.sha256(data).hexdigest() + ".json"


def publish(registry, output, audit=None):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise RuntimeError("HF_TOKEN missing; configure fine-grained dataset write secret")
    api = HfApi(token=token)
    revision = api.repo_info(REPO, repo_type="dataset", revision="main").sha
    existing = set(api.list_repo_files(REPO, repo_type="dataset", revision=revision))
    def remote(path, rev=revision):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=rev, token=token)).read_bytes()
    operations = []
    def add(path, data):
        if path in existing:
            if remote(path) == data:
                return
            if not (path == "manifest.jsonl" or path.startswith("catalog/")):
                raise ValueError("refusing to overwrite " + path)
        operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
    for row in payloads(registry):
        add(row["path"], (output/row["path"]).read_bytes())
    catalogs = {}
    if registry["texts"]:
        tables = {t:load_jsonl(remote(f"catalog/{t}.jsonl")) for t in TABLES}
        manifest = load_jsonl(remote("manifest.jsonl"))
        merge_catalog(tables, manifest, registry["texts"])
        catalogs = {f"catalog/{t}.jsonl": tables[t] for t in TABLES}
        catalogs["manifest.jsonl"] = manifest
        for path, rows in catalogs.items():
            add(path, jsonl(rows))
    name = "medieval_text_sources_2026-12-25.json" if audit is None else snapshot(audit)
    audit = REGISTRY.read_bytes() if audit is None else audit
    add("audit/" + name, audit)
    if operations:
        result=api.create_commit(repo_id=REPO,operations=operations,commit_message="MED: historical OCR and manuscript fragment witnesses",repo_type="dataset",revision="main",parent_commit=revision)
        revision=result.oid
    for row in payloads(registry):
        verify_bytes(row,remote(row["path"],revision))
    for path, rows in catalogs.items():
        if load_jsonl(remote(path, revision)) != rows:
            raise ValueError("remote catalog mismatch: " + path)
    if remote("audit/" + name, revision) != audit:
        raise ValueError("audit mismatch")
    print("Verified HF revision:",revision)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--publish",action="store_true")
    args=parser.parse_args()
    for source in (REGISTRY, SUPPLEMENT):
        process(source, args.output, args.publish)


def process(source, output, do_publish):
    registry=json.loads(source.read_text())
    rows=payloads(registry)
    if len({r["path"] for r in rows}) != len(rows):
        raise ValueError("duplicate paths")
    for row in rows:
        acquire(row,output)
        print("Verified",row["path"],row["bytes"],flush=True)
    if do_publish:
        publish(registry,output,None if source == REGISTRY else source.read_bytes())

if __name__=="__main__":
    main()
