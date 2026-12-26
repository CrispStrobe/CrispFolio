"""Add reviewed Latin TEI variants to existing Vetera Novis works on HF."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
from xml.etree import ElementTree as ET

from mirror_medieval_texts import REPO, fetch, jsonl, load_jsonl, snapshot

REGISTRY = Path(__file__).with_name("medieval_latin.json")


def variant(row):
    slug = row["slug"]
    expected = f"authors/dionysius-the-areopagite/works/{slug}/vetera-novis/la-tei.xml"
    if (not re.fullmatch(r"[a-z0-9-]+", slug) or row["file"] != expected
            or row["work_id"] != slug or row["author_id"] != "dionysius-the-areopagite"
            or row["source_id"] != "vetera-novis" or row["variant_id"] != "la-tei"
            or row["language"] != "la" or row["licence"] != "LicenseRef-Public-Domain"):
        raise ValueError("unreviewed TEI identity")
    return dict(path=expected, language="la", format="xml", licence=row["licence"],
                credit=row["credit"], bytes=row["bytes"], sha256=row["sha256"],
                quality="tei", notes="Latin translation, PG 3 (1857). See TEI header.",
                source_url=row["source_url"])


def verify(row, raw):
    variant(row)
    root = ET.fromstring(raw)
    if (root.get("{http://www.w3.org/XML/1998/namespace}lang") != "la"
            or root.findtext(".//{*}idno[@type='slug']") != row["slug"]
            or {e.text for e in root.findall(".//{*}licence")} != {"public_domain"}
            or not root.findall(".//{*}body//{*}p")):
        raise ValueError("TEI language, content or rights changed")
    # The export timestamp varies daily. Reproduce the reviewed byte stream
    # only if the date was the sole difference.
    raw = re.sub(rb'<date when="\d{4}-\d\d-\d\d" />', b'<date when="2026-12-26" />', raw, count=1)
    if len(raw) != row["bytes"] or hashlib.sha256(raw).hexdigest() != row["sha256"]:
        raise ValueError("TEI changed, review before updating")
    return raw


def merge(rows, variants, manifest):
    for row in rows:
        meta = variant(row)
        base = f'{row["author_id"]}/{row["work_id"]}/vetera-novis/'
        original = manifest[base + "grc-tei"]
        key = base + "la-tei"
        v = dict(id=key, variant="la-tei", **meta)
        flat = dict(author=row["author_id"], work=row["work_id"], source="vetera-novis", **v)
        nested = dict(original, id=key, variant=v)
        for table, record in ((variants, flat), (manifest, nested)):
            if table.setdefault(key, record) != record:
                raise ValueError("catalogue conflict: " + key)


def publish(rows, files):
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    revision = api.repo_info(REPO, repo_type="dataset", revision="main").sha
    existing = set(api.list_repo_files(REPO, repo_type="dataset", revision=revision))

    def remote(path):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision,
                                    token=token)).read_bytes()

    catalogs = ("catalog/variants.jsonl", "manifest.jsonl")
    flat, nested = [load_jsonl(remote(p)) for p in catalogs]
    merge(rows, flat, nested)
    files[catalogs[0]] = jsonl(flat)
    files[catalogs[1]] = jsonl(nested)
    audit = REGISTRY.read_bytes()
    files["audit/" + snapshot(audit)] = audit
    ops = []
    for path, data in files.items():
        if path in existing:
            if remote(path) == data:
                continue
            if path not in catalogs:
                raise ValueError("refusing overwrite: " + path)
        ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
    if ops:
        revision = api.create_commit(repo_id=REPO, repo_type="dataset", operations=ops,
                                     parent_commit=revision, revision="main",
                                     commit_message="Add three Latin Dionysian TEI variants").oid
    for path, data in files.items():
        if remote(path) != data:
            raise ValueError("remote verification failed: " + path)
    print("Verified", revision)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    rows = json.loads(REGISTRY.read_bytes())
    files = {}
    for row in rows:
        data = verify(row, fetch(row["source_url"], "api.scholathomistica.com"))
        path = args.output / row["file"]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        files[row["file"]] = data
    if args.publish:
        publish(rows, files)


if __name__ == "__main__":
    main()
