"""Read-only Reichenau coverage and reader pin audit.

No source or catalogue mutation, OCR generation or image downloads. The optional
HF metadata check uses immutable receipt revisions; it does not rehash payloads.
"""
import argparse
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
REPO = "cstr/crispfolio-sources"
PREFIX = "medieval-ocr.blb-"
HEX40 = re.compile(r"[0-9a-f]{40}")
HEX64 = re.compile(r"[0-9a-f]{64}")
ITEM = re.compile(r"[0-9]+")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def distinct(values, label):
    values = list(values)
    require(len(values) == len(set(values)), "duplicate " + label)
    return set(values)


def checked_payload(record):
    require(isinstance(record["bytes"], int) and record["bytes"] > 0
            and HEX64.fullmatch(record["sha256"]), "invalid payload " + record["path"])


def audit(registry, batches, review, reader):
    """Return a machine-readable breakdown, rejecting orphaned or drifted pins."""
    blb = registry["blb"]
    catalogue = distinct(blb["catalogue"], "catalogue ID")
    initial = distinct(blb["published"], "initial ID")
    candidates = distinct((w["source"].removeprefix("blb-") for w in blb["candidates"]), "candidate ID")
    held = set(blb["held"])
    require(all(ITEM.fullmatch(i) for i in catalogue), "invalid catalogue ID")
    require(not (initial & candidates or initial & held or candidates & held)
            and initial | candidates | held == catalogue, "catalogue partition mismatch")
    pins = {}
    paths = set()
    for batch in batches:
        revision = batch["revision"]
        require(HEX40.fullmatch(revision), "mutable witness revision")
        require(re.fullmatch(r"audit/medieval_[0-9a-f]{64}\.json", batch["receipt"]), "invalid receipt")
        for record in batch["files"]:
            if not record["id"].startswith(PREFIX):
                continue
            ident = record["id"][len(PREFIX):]
            require(ident not in pins, "duplicate BLB reader ID " + ident)
            require(record["licence"] == "LicenseRef-Public-Domain", "unexpected BLB grant")
            require(record["url"] == review["catalogue"].split("/topic/")[0] + "/content/titleinfo/" + ident,
                    "inconsistent BLB item URL " + ident)
            alto = record["alto"]
            for payload, suffix in ((record, "-ocr.txt"), (alto, "-alto.xml")):
                checked_payload(payload)
                require(payload["path"] not in paths and payload["path"].endswith(suffix)
                        and f"/blb-{ident}/" in payload["path"], "invalid or duplicate pair path " + ident)
                paths.add(payload["path"])
            require(record["path"].removesuffix("-ocr.txt") == alto["path"].removesuffix("-alto.xml"),
                    "OCR/ALTO base mismatch " + ident)
            pins[ident] = (record, revision)
    require(set(pins) <= initial | candidates, "unreviewed BLB reader pin")
    rows = {}
    for line in reader.splitlines():
        if line.startswith(PREFIX):
            cells = line.split("\t")
            ident = cells[0][len(PREFIX):]
            require(ident not in rows and len(cells) >= 8, "duplicate or bad reader row " + ident)
            rows[ident] = cells
    require(set(rows) == set(pins), "reader/receipt ID mismatch")
    for ident, (record, revision) in pins.items():
        require(rows[ident][6] == "|".join((record["path"], revision, record["sha256"]))
                and rows[ident][7] == record["licence"], "reader pin drift " + ident)

    records = review["records"]
    require(distinct((r["id"] for r in records), "review ID") == held, "held review coverage mismatch")
    require(review["rights_uri"] == "https://creativecommons.org/publicdomain/mark/1.0/",
            "invalid reviewed rights")
    parents = []
    unpaired = []
    children_seen = set()
    for record in records:
        ident = record["id"]
        require(record["title"] and re.fullmatch(r"urn:nbn:de:bsz:31-\d+", record["urn"]),
                "missing title or URN " + ident)
        source = review["catalogue"].split("/topic/")[0] + "/content/titleinfo/" + ident
        entry = dict(record, source_url=source)
        if record["kind"] == "parent":
            children = distinct(record["children"], "child of " + ident)
            require(children and children <= catalogue and not children & children_seen and ident not in children,
                    "invalid parent children " + ident)
            children_seen.update(children)
            available = [c for c in record["children"] if c in pins]
            parents.append(dict(entry, pinned_children=available,
                                missing_children=[c for c in record["children"] if c not in pins]))
        else:
            require(record["kind"] == "unpaired-print" and not record.get("children"), "unknown review type")
            unpaired.append(entry)
    require(not ({r["id"] for r in parents} & children_seen), "nested parent requires explicit review")
    return {
        "checked": review["checked"], "catalogue": review["catalogue"],
        "rights_uri": review["rights_uri"], "evidence": review["evidence"],
        "catalogue_records": len(catalogue), "paired_reader_records": len(pins),
        "eligible_unpublished": sorted((initial | candidates) - set(pins)),
        "parent_records": parents, "unpaired_prints": unpaired,
        "distinct_nonparent_records": len(catalogue) - len(parents),
        "fully_covered_displayed_parents": sum(not p["missing_children"] for p in parents),
        "partial_displayed_parents": sum(bool(p["missing_children"]) for p in parents),
        "paired_payload_files": 2 * len(pins),
        "paired_payload_bytes": sum(w["bytes"] + w["alto"]["bytes"] for w, _ in pins.values()),
    }


def check_hf_metadata(batches, priority, api):
    """Independently stat exact immutable paths plus receipts, never main."""
    count = size = 0
    for batch in [*batches, priority]:
        expected = {}
        for record in batch["files"]:
            for payload in [record, *([record["alto"]] if "alto" in record else [])]:
                checked_payload(payload)
                require(payload["path"] not in expected, "duplicate batch path")
                expected[payload["path"]] = payload["bytes"]
        paths = [*expected, batch["receipt"]]
        entries = api.get_paths_info(REPO, paths, repo_type="dataset", revision=batch["revision"])
        actual = {entry.path: entry.size for entry in entries}
        require(set(actual) == set(paths), "missing immutable payload or receipt " + batch["revision"])
        require(all(actual[path] == n for path, n in expected.items()), "payload size mismatch " + batch["revision"])
        count += len(expected)
        size += sum(expected.values())
    return {"immutable_revisions": len(batches) + 1, "verified_payload_paths": count, "verified_bytes": size,
            "verification": "HF immutable path and byte-count metadata; not a fresh SHA-256 read-back"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hf", action="store_true", help="also check all immutable HF paths, sizes and receipts")
    args = parser.parse_args()
    tool = ROOT / "tool"
    def load(name):
        return json.loads((tool / name).read_text(encoding="utf-8"))
    batches = load("medieval_witness_published.json")
    result = audit(load("medieval_followup_acquisition.json"), batches, load("reichenau_unpaired_review.json"),
                   (ROOT / "packages/folio_import/lib/src/works/medieval_ocr.g.dart").read_text(encoding="utf-8"))
    if args.hf:
        from huggingface_hub import HfApi
        result["hf"] = check_hf_metadata(batches, load("medieval_priority_published.json"), HfApi())
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return bool(result["eligible_unpublished"])


if __name__ == "__main__":
    raise SystemExit(main())
