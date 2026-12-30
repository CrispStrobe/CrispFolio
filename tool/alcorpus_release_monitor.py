#!/usr/bin/env python3
"""Deterministic local release & rights-drift monitor for ALCorpus & archive catalogues (ALC-15).

Compares two catalogue/release snapshots (JSON files or normalized dicts), tracks
stable IDs and renamed editions, and reports additions, deletions, metadata/digest
changes, and licence/tier drift strictly locally without auto-publishing.

Usage:
  python3 tool/alcorpus_release_monitor.py --baseline old.json --current new.json [--json] [--fail-on-rights-drift]
  python3 tool/alcorpus_release_monitor.py --snapshot-local [--root .] [--json]
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any

TIER_A_FORBIDDEN = re.compile(r"(?:^|-)(?:NC|SA|ND|GPL|LGPL|AGPL|ARR)(?:-|$)", re.IGNORECASE)
EXCLUDED_LICENCE = re.compile(r"(?:^|-)(?:ND|ARR)(?:-|$)|all rights reserved|unknown|restricted", re.IGNORECASE)
TIER_B_OPEN = re.compile(r"(?:^|-)(?:NC|SA|GPL|LGPL|AGPL)(?:-|$)", re.IGNORECASE)
TIER_A_PERMISSIVE = re.compile(r"^(?:PD|Public Domain|CC0(?:-1\.0)?|CC-BY(?:-\d\.\d)?|MIT|BSD|Apache-2\.0)$", re.IGNORECASE)


def classify_licence_tier(licence: str) -> str:
    """Classifies a licence string into `tier_a`, `tier_b`, or `excluded`."""
    lic = licence.strip()
    if not lic:
        return "excluded"
    if EXCLUDED_LICENCE.search(lic):
        return "excluded"
    if TIER_B_OPEN.search(lic):
        return "tier_b"
    if TIER_A_PERMISSIVE.match(lic) or (
        lic.upper().startswith(("CC-BY", "CC0", "PD")) and not TIER_A_FORBIDDEN.search(lic)
    ):
        return "tier_a"
    return "excluded"


def _extract_raw_records(payload: Any, fallback_licence: str = "") -> list[dict[str, Any]]:
    if isinstance(payload, list):
        return [r for r in payload if isinstance(r, dict)]
    if isinstance(payload, dict):
        top_lic = str(payload.get("licence") or payload.get("license") or fallback_licence).strip()
        for key in ("records", "items", "works", "entries", "editions"):
            val = payload.get(key)
            if isinstance(val, list):
                out: list[dict[str, Any]] = []
                for item in val:
                    if isinstance(item, dict):
                        copied = dict(item)
                        if top_lic and not copied.get("licence") and not copied.get("license"):
                            copied["_parent_licence"] = top_lic
                        out.append(copied)
                return out
        if any(k in payload for k in ("id", "reader_id", "edition_id")):
            return [payload]
    return []


def _norm_text(value: Any) -> str:
    return " ".join(str(value or "").strip().lower().split())


def normalize_record(raw: dict[str, Any]) -> dict[str, Any] | None:
    """Normalizes heterogeneous catalogue/supplement records into a canonical release record."""
    sources = raw.get("sources") if isinstance(raw.get("sources"), dict) else {}
    authors = raw.get("authors") if isinstance(raw.get("authors"), dict) else {}

    rec_id = str(
        raw.get("id")
        or raw.get("reader_id")
        or raw.get("edition_id")
        or raw.get("alcorpus_id")
        or sources.get("id")
        or raw.get("slug")
        or ""
    ).strip()
    if not rec_id:
        # Derive stable synthetic key if a nested ALCorpus supplement record lacks a top-level ID.
        rel = raw.get("relationship") if isinstance(raw.get("relationship"), dict) else {}
        editions = rel.get("alcorpus_editions") if isinstance(rel.get("alcorpus_editions"), list) else []
        title_hint = str(sources.get("title") or sources.get("work") or "").strip()
        author_hint = str(authors.get("id") or sources.get("author") or "").strip()
        if editions:
            rec_id = "+".join(sorted(str(e).strip() for e in editions if str(e).strip()))
        elif author_hint or title_hint:
            rec_id = f"{author_hint}:{title_hint}"
        else:
            return None

    title = str(raw.get("title") or sources.get("title") or "").strip()
    author = str(raw.get("author") or authors.get("name") or sources.get("author") or "").strip()
    language = str(raw.get("language") or raw.get("lang") or sources.get("language") or "").strip()
    licence = str(
        raw.get("licence")
        or raw.get("license")
        or sources.get("licence")
        or sources.get("license")
        or raw.get("_parent_licence")
        or ""
    ).strip()
    sha256 = str(
        raw.get("sha256")
        or raw.get("pack_sha256")
        or raw.get("source_sha256")
        or raw.get("digest")
        or sources.get("sha256")
        or ""
    ).strip().lower()
    revision = str(raw.get("revision") or raw.get("commit") or sources.get("revision") or "").strip()
    url = str(raw.get("url") or raw.get("hf_url") or sources.get("url") or "").strip()
    tier = classify_licence_tier(licence)

    return {
        "id": rec_id,
        "title": title,
        "author": author,
        "language": language,
        "licence": licence,
        "tier": tier,
        "sha256": sha256,
        "revision": revision,
        "url": url,
    }


def normalize_release_records(payload: Any) -> dict[str, dict[str, Any]]:
    """Extracts a deterministic `{stable_id: normalized_record}` map."""
    out: dict[str, dict[str, Any]] = {}
    for raw in _extract_raw_records(payload):
        rec = normalize_record(raw)
        if rec is not None:
            out[rec["id"]] = rec
    return dict(sorted(out.items()))


def _diff_fields(old: dict[str, Any], new: dict[str, Any]) -> dict[str, dict[str, str]]:
    tracked = ("title", "author", "language", "licence", "tier", "sha256", "revision", "url")
    diffs: dict[str, dict[str, str]] = {}
    for field in tracked:
        a = str(old.get(field, ""))
        b = str(new.get(field, ""))
        if a != b:
            diffs[field] = {"before": a, "after": b}
    return diffs


def _rename_fingerprints(rec: dict[str, Any]) -> list[tuple[str, str]]:
    keys: list[tuple[str, str]] = []
    if rec["sha256"]:
        keys.append(("sha256", rec["sha256"]))
    if rec["url"]:
        keys.append(("url", rec["url"]))
    if rec["author"] and rec["title"]:
        keys.append(("metadata", f"{_norm_text(rec['author'])}|{_norm_text(rec['title'])}|{_norm_text(rec['language'])}"))
    return keys


def compare_release_snapshots(previous: Any, current: Any) -> dict[str, Any]:
    """Deterministically compares two release snapshots for additions, deletions, renames, changes, and rights drift."""
    old_map = normalize_release_records(previous)
    new_map = normalize_release_records(current)

    common_ids = sorted(set(old_map) & set(new_map))
    only_old = sorted(set(old_map) - set(new_map))
    only_new = sorted(set(new_map) - set(old_map))

    changed: list[dict[str, Any]] = []
    rights_drift: list[dict[str, Any]] = []

    for rec_id in common_ids:
        diffs = _diff_fields(old_map[rec_id], new_map[rec_id])
        if diffs:
            entry = {"id": rec_id, "changes": diffs}
            changed.append(entry)
            if "licence" in diffs or "tier" in diffs:
                rights_drift.append(
                    {
                        "id": rec_id,
                        "kind": "updated",
                        "before_licence": old_map[rec_id]["licence"],
                        "after_licence": new_map[rec_id]["licence"],
                        "before_tier": old_map[rec_id]["tier"],
                        "after_tier": new_map[rec_id]["tier"],
                    }
                )

    # Detect renamed editions by unique sha256 -> url -> author+title+language fingerprints.
    renamed: list[dict[str, Any]] = []
    matched_old: set[str] = set()
    matched_new: set[str] = set()

    for kind in ("sha256", "url", "metadata"):
        old_index: dict[str, list[str]] = {}
        new_index: dict[str, list[str]] = {}
        for oid in only_old:
            if oid in matched_old:
                continue
            for fk, fv in _rename_fingerprints(old_map[oid]):
                if fk == kind:
                    old_index.setdefault(fv, []).append(oid)
        for nid in only_new:
            if nid in matched_new:
                continue
            for fk, fv in _rename_fingerprints(new_map[nid]):
                if fk == kind:
                    new_index.setdefault(fv, []).append(nid)

        for fv in sorted(set(old_index) & set(new_index)):
            if len(old_index[fv]) == 1 and len(new_index[fv]) == 1:
                oid = old_index[fv][0]
                nid = new_index[fv][0]
                matched_old.add(oid)
                matched_new.add(nid)
                diffs = _diff_fields(old_map[oid], new_map[nid])
                renamed.append(
                    {
                        "old_id": oid,
                        "new_id": nid,
                        "matched_by": kind,
                        "changes": diffs,
                    }
                )
                if "licence" in diffs or "tier" in diffs:
                    rights_drift.append(
                        {
                            "id": f"{oid} -> {nid}",
                            "kind": "renamed",
                            "before_licence": old_map[oid]["licence"],
                            "after_licence": new_map[nid]["licence"],
                            "before_tier": old_map[oid]["tier"],
                            "after_tier": new_map[nid]["tier"],
                        }
                    )

    added = [new_map[nid] for nid in only_new if nid not in matched_new]
    deleted = [old_map[oid] for oid in only_old if oid not in matched_old]

    has_changes = bool(added or deleted or renamed or changed)
    return {
        "has_changes": has_changes,
        "has_rights_drift": bool(rights_drift),
        "summary": {
            "previous_count": len(old_map),
            "current_count": len(new_map),
            "added": len(added),
            "deleted": len(deleted),
            "renamed": len(renamed),
            "changed": len(changed),
            "rights_drift": len(rights_drift),
        },
        "added": added,
        "deleted": deleted,
        "renamed": renamed,
        "changed": changed,
        "rights_drift": rights_drift,
    }


def snapshot_local_alcorpus(root: Path) -> dict[str, Any]:
    """Builds a deterministic local snapshot of ALCorpus supplement metadata under `root`."""
    supplement = root / "tool" / "alcorpus_supplement.json"
    records: dict[str, dict[str, Any]] = {}
    if supplement.exists():
        raw = json.loads(supplement.read_text(encoding="utf-8"))
        records.update(normalize_release_records(raw))
    canonical_bytes = json.dumps(list(records.values()), sort_keys=True, ensure_ascii=False).encode("utf-8")
    return {
        "source": "local-alcorpus",
        "fingerprint_sha256": hashlib.sha256(canonical_bytes).hexdigest(),
        "record_count": len(records),
        "records": list(records.values()),
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Deterministic local release & rights-drift monitor (ALC-15).")
    parser.add_argument("--baseline", type=Path, help="Previous release snapshot JSON")
    parser.add_argument("--current", type=Path, help="Current release snapshot JSON")
    parser.add_argument("--snapshot-local", action="store_true", help="Emit deterministic snapshot of local ALCorpus metadata")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--json", action="store_true", help="Output JSON report")
    parser.add_argument(
        "--fail-on-rights-drift",
        action="store_true",
        help="Exit non-zero if any licence or tier drift is detected",
    )
    args = parser.parse_args(argv)

    if args.snapshot_local:
        snap = snapshot_local_alcorpus(args.root)
        print(json.dumps(snap, indent=2, ensure_ascii=False))
        return 0

    if not args.baseline or not args.current:
        parser.error("Provide --baseline and --current, or --snapshot-local.")

    prev = json.loads(args.baseline.read_text(encoding="utf-8"))
    curr = json.loads(args.current.read_text(encoding="utf-8"))
    report = compare_release_snapshots(prev, curr)

    if args.json:
        print(json.dumps(report, indent=2, ensure_ascii=False))
    else:
        s = report["summary"]
        print(
            f"ALC-15 release monitor: {s['previous_count']} -> {s['current_count']} records "
            f"(+{s['added']} added, -{s['deleted']} deleted, ~{s['renamed']} renamed, "
            f"{s['changed']} changed, {s['rights_drift']} rights drift)"
        )
        for drift in report["rights_drift"]:
            print(
                f"  [RIGHTS DRIFT] {drift['id']}: "
                f"{drift['before_licence']} ({drift['before_tier']}) -> "
                f"{drift['after_licence']} ({drift['after_tier']})"
            )

    if args.fail_on_rights_drift and report["has_rights_drift"]:
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
