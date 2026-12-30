#!/usr/bin/env python3
"""Unify the newly published Dieterici 1892 OCR and existing scan edition.

The original published commit remains immutable. On main we move only the
verified e-text and matching catalogue references onto the already-existing
work and source IDs, leaving the source scan untouched. Different scan
derivatives of the same Wellcome item are not asserted to be byte-identical.
"""
import argparse
import json
from pathlib import Path
import tempfile

from close_etext_gaps import REPO, PD, read_rows, write_rows, sha

OLD_WORK = "al-farabi/philosophische-abhandlungen"
OLD_SOURCE = OLD_WORK + "/dieterici-1892-german"
OLD_ID = OLD_SOURCE + "/de-page-ocr"
OLD_PATH = "authors/al-farabi/works/philosophische-abhandlungen/dieterici-1892-german/de-page-ocr.txt"
NEW_WORK = "al-farabi/philosophical-treatises"
NEW_SOURCE = NEW_WORK + "/internet-archive-b24856630"
NEW_ID = NEW_SOURCE + "/de-page-ocr"
NEW_PATH = "authors/al-farabi/works/philosophical-treatises/internet-archive-b24856630/de-page-ocr.txt"
SCAN_PATH = NEW_PATH.replace("de-page-ocr.txt", "de-facsimile.pdf")
EXPECTED = "32fb80352900834e1cc2cda7bb9e062917699335b1aaa7855d752b75d32d92bb"


def reconcile(tables):
    by_id = {name: {r["id"]: r for r in rows} for name, rows in tables.items()}
    if any(len(by_id[name]) != len(rows) for name, rows in tables.items()):
        raise ValueError("Duplicate catalogue IDs; refuse to discard any rows")
    w, s, v, t, m = (by_id[name] for name in ("works", "sources", "variants", "translations", "manifest"))
    if NEW_ID in v:
        if v[NEW_ID].get("sha256") == EXPECTED and OLD_ID not in v:
            return False
        raise ValueError("Existing canonical variant differs")
    before, after = s[OLD_SOURCE], s[NEW_SOURCE]
    scan = next(r for r in v.values() if r.get("path") == SCAN_PATH)
    old = v[OLD_ID]
    if (old["path"] != OLD_PATH or old["sha256"] != EXPECTED
            or before["licence"] != PD or after["licence"] != PD
            or scan["licence"] != PD or scan["language"] != "de"
            or old["language"] != "de"
            or "b24856630" not in after.get("url", "")
            or "byqgenay" not in before.get("url", "")
            or str(before.get("year")) != "1892" or str(after.get("year")) != "1892"):
        raise ValueError("Edition identity or rights differ; reconciliation refused")
    if any(r["id"] != OLD_ID and r.get("author") == "al-farabi"
           and r.get("work") == "philosophische-abhandlungen" for r in v.values()):
        raise ValueError("Old work contains other variants; manual review required")
    if any(r["id"] != OLD_SOURCE and r.get("author") == "al-farabi"
           and r.get("work") == "philosophische-abhandlungen" for r in s.values()):
        raise ValueError("Old work contains other sources; manual review required")
    source = dict(after, quality="Historical print facsimile and unproofread page-indexed German OCR",
                  notes=str(after.get("notes") or "") + " OCR derived from the same Wellcome item; see variant audit, not a byte-identical scan assertion.",
                  alternative_rights_evidence=before["rights"])
    variant = dict(old, id=NEW_ID, work="philosophical-treatises",
                   source="internet-archive-b24856630", path=NEW_PATH,
                   same_edition_as=SCAN_PATH)
    del w[OLD_WORK], s[OLD_SOURCE], v[OLD_ID], m[OLD_ID]
    s[NEW_SOURCE] = source
    v[NEW_ID] = variant
    # All rows for the canonical source share the same source record.
    for row in m.values():
        if isinstance(row.get("source"), dict) and row["source"].get("id") == NEW_SOURCE:
            row["source"] = source
    scan_manifest = m[scan["id"]]
    m[NEW_ID] = dict(id=NEW_ID, author=scan_manifest["author"], work=w[NEW_WORK],
                     source=source, variant=variant)
    if OLD_ID in t:
        tr = t.pop(OLD_ID)
        t[NEW_ID] = dict(tr, id=NEW_ID, work=w[NEW_WORK]["title"], source="internet-archive-b24856630")
    for name in tables:
        tables[name] = sorted(by_id[name].values(), key=lambda row: row["id"])
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd, CommitOperationDelete
    api = HfApi()
    parent = api.dataset_info(REPO).sha
    def download(path):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=parent))
    names = {name: f"catalog/{name}.jsonl" for name in ("works", "sources", "variants", "translations")}
    names["manifest"] = "manifest.jsonl"
    tables = {name: read_rows(download(path)) for name, path in names.items()}
    if not reconcile(tables):
        print("Already reconciled", flush=True)
        return
    text = download(OLD_PATH)
    if sha(text.read_bytes()) != EXPECTED or api.file_exists(REPO, NEW_PATH, repo_type="dataset", revision=parent):
        raise ValueError("E-text payload mismatch or destination already exists")
    print("Verified same historical edition; canonical path", NEW_PATH, flush=True)
    if not args.publish:
        return
    with tempfile.TemporaryDirectory() as tmp:
        operations = [CommitOperationAdd(path_in_repo=NEW_PATH, path_or_fileobj=text),
                      CommitOperationDelete(path_in_repo=OLD_PATH)]
        for name, path in names.items():
            dest = Path(tmp) / (name + ".jsonl")
            write_rows(dest, tables[name])
            operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=dest))
        receipt = Path(tmp) / "receipt.json"
        receipt.write_text(json.dumps(dict(parent=parent, old_path=OLD_PATH, canonical_path=NEW_PATH,
                                            sha256=EXPECTED, same_edition_scan=SCAN_PATH,
                                            note="Exact same 1892 Wellcome item, no assertion of identical PDF bytes."),
                                      indent=2))
        operations.append(CommitOperationAdd(path_in_repo="audit/dieterici-reconciliation-" + sha(receipt.read_bytes()) + ".json",
                                             path_or_fileobj=receipt))
        result = api.create_commit(REPO, repo_type="dataset", parent_commit=parent, operations=operations,
                                   commit_message="Reconcile Dieterici 1892 e-text with existing Wellcome edition")
        print("RECONCILED", result.oid, NEW_PATH, EXPECTED, flush=True)


if __name__ == "__main__":
    main()
