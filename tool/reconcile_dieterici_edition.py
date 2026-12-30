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
    def one(name, row_id, optional=False):
        rows = [r for r in tables[name] if r.get("id") == row_id]
        if optional and not rows:
            return None
        if len(rows) != 1:
            raise ValueError(f"Expected one target {name} row for {row_id}, found {len(rows)}")
        return rows[0]

    existing = one("variants", NEW_ID, optional=True)
    old = one("variants", OLD_ID, optional=True)
    if existing is not None:
        if existing.get("sha256") == EXPECTED and old is None:
            return False
        raise ValueError("Existing canonical variant differs")
    if old is None:
        raise ValueError("Published e-text not found")
    old_work, new_work = one("works", OLD_WORK), one("works", NEW_WORK)
    before, after = one("sources", OLD_SOURCE), one("sources", NEW_SOURCE)
    scan = next(r for r in tables["variants"] if r.get("path") == SCAN_PATH)
    if (old["path"] != OLD_PATH or old["sha256"] != EXPECTED
            or before["licence"] != PD or after["licence"] != PD
            or scan["licence"] != PD or scan["language"] != "de"
            or old["language"] != "de"
            or "b24856630" not in after.get("url", "")
            or "byqgenay" not in before.get("url", "")
            or str(before.get("year")) != "1892" or str(after.get("year")) != "1892"):
        raise ValueError("Edition identity or rights differ; reconciliation refused")
    if any(r["id"] != OLD_ID and r.get("author") == "al-farabi"
           and r.get("work") == "philosophische-abhandlungen" for r in tables["variants"]):
        raise ValueError("Old work contains other variants; manual review required")
    if any(r["id"] != OLD_SOURCE and r.get("author") == "al-farabi"
           and r.get("work") == "philosophische-abhandlungen" for r in tables["sources"]):
        raise ValueError("Old work contains other sources; manual review required")
    source = dict(after, quality="Historical print facsimile and unproofread page-indexed German OCR",
                  notes=str(after.get("notes") or "") + " OCR derived from the same Wellcome item; see variant audit, not a byte-identical scan assertion.",
                  alternative_rights_evidence=before["rights"])
    variant = dict(old, id=NEW_ID, work="philosophical-treatises",
                   source="internet-archive-b24856630", path=NEW_PATH,
                   same_edition_as=SCAN_PATH)
    scan_manifest = one("manifest", scan["id"])
    one("manifest", OLD_ID)
    tables["works"] = [r for r in tables["works"] if r is not old_work]
    tables["sources"] = [source if r is after else r for r in tables["sources"] if r is not before]
    tables["variants"] = [variant if r is old else r for r in tables["variants"]]
    tables["manifest"] = [
        dict(r, source=source) if isinstance(r.get("source"), dict) and r["source"].get("id") == NEW_SOURCE else r
        for r in tables["manifest"] if r.get("id") != OLD_ID
    ] + [dict(id=NEW_ID, author=scan_manifest["author"], work=new_work, source=source, variant=variant)]
    # Historic translation IDs are not necessarily unique. Preserve all other
    # rows verbatim, including duplicates; only retarget the exact new text ID.
    tables["translations"] = [
        dict(r, id=NEW_ID, work=new_work["title"], source="internet-archive-b24856630")
        if r.get("id") == OLD_ID else r for r in tables["translations"]
    ]
    for name in tables:
        tables[name].sort(key=lambda row: row["id"])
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
