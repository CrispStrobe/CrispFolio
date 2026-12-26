"""Stage exact archive payloads, then atomically add all seven editions and catalogs."""
import json
import os
from pathlib import Path
import sys
import time
from urllib.request import urlopen

from mirror_hq_etext import REPO, TABLES, verify, sha, load_jsonl, jsonl

root = Path(__file__).parent
audit = (root / "transmission_archive.json").read_bytes()
registry = json.loads(audit)
delta = json.loads((root / "transmission_catalog.json").read_bytes())
rows = registry["records"]
cache = Path(os.environ["RUNNER_TEMP"]) / "transmission"
reader = (root.parent / "packages/folio_import/lib/src/catalogue/transmission.dart").read_text()
archive = registry["archive"]
prefix = f"https://raw.githubusercontent.com/Sefaria/Sefaria-Export-Archive/{archive}/json/"


def check(ok, label):
    if not ok:
        raise ValueError(label)


def payload(row):
    check(row["source_url"].startswith(prefix), "unexpected source")
    file = cache / row["sha256"]
    if not file.exists():
        check("--publish" not in sys.argv, "missing staging file")
        for attempt in range(3):
            try:
                with urlopen(row["source_url"], timeout=90) as response:
                    check(response.url.startswith(prefix), "unexpected redirect")
                    data = response.read(row["bytes"] + 1)
                verify(data, row, row["reader_id"])
                file.write_bytes(data)
                break
            except OSError:
                if attempt == 2:
                    raise
                time.sleep(2 ** attempt)
    data = file.read_bytes()
    verify(data, row, row["reader_id"])
    item = json.loads(data)
    source = next(m["source"] for m in delta["manifest.jsonl"] if m["id"] == row["id"])
    check(item["title"] == source["title"] and item["versionTitle"] == source["edition"], "version")
    check(item["language"] == "he" and item["text"], "export")
    licences = {"Public Domain":"LicenseRef-Public-Domain","CC-BY":"CC-BY-3.0","CC-BY-SA":"CC-BY-SA-3.0"}
    check(item["license"] == row["rights"]["label"] and licences[item["license"]] == row["licence"], "rights")
    check(row["reader_id"] in reader and row["sha256"] in reader and archive in reader, "reader")
    print("Checked", row["reader_id"], len(data), row["sha256"], flush=True)
    return data


def publish(files):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    parent = api.repo_info(REPO, repo_type="dataset").sha

    def remote(path, rev):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=rev, token=token)).read_bytes()

    existing = set(api.list_repo_files(REPO, repo_type="dataset", revision=parent))
    pending = {}
    for path, data in files.items():
        if path in existing:
            check(remote(path, parent) == data, "immutable collision " + path)
        else:
            pending[path] = data
    tables = {}
    for path, additions in delta.items():
        table = load_jsonl(remote(path, parent))
        tables[path] = table
        for row in additions:
            check(table.setdefault(row["id"], row) == row, "catalog collision " + row["id"])
        pending[path] = jsonl(table)
    for row in rows:
        rec = tables["manifest.jsonl"][row["id"]]
        for kind in ("author", "work", "source"):
            nested = rec[kind]
            check(tables[f"catalog/{kind}s.jsonl"][nested["id"]] == nested, kind)
        v = tables["catalog/variants.jsonl"][row["id"]]
        check(all(v[k] == value for k, value in rec["variant"].items()), "manifest")
        check(all(v[k] == row[k] for k in ("path","sha256","bytes","licence","language")), "variant")
    operations = [CommitOperationAdd(path_in_repo=p, path_or_fileobj=data) for p,data in pending.items()]
    rev = api.create_commit(repo_id=REPO, repo_type="dataset", revision="main",
                            parent_commit=parent, operations=operations,
                            commit_message="Seven Sefaria transmission editions with audited archive pins").oid
    print("HF revision", rev, flush=True)
    for path, data in {**files, **pending}.items():
        check(remote(path, rev) == data, "readback " + path)
    print("Verified seven files, audit and five tables at", rev)


cache.mkdir(exist_ok=True)
check(len(rows) == len({row["path"] for row in rows}) == 7, "duplicate paths")
check(set(delta) == {"manifest.jsonl"} | {f"catalog/{t}.jsonl" for t in TABLES}, "tables")
files = {row["path"]: payload(row) for row in rows}
files["audit/sefaria-transmission-" + sha(audit) + ".json"] = audit
if "--publish" in sys.argv:
    publish(files)
