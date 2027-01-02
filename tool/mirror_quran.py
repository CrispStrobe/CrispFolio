#!/usr/bin/env python3
"""Stage and audit two-tier Quranic datasets for cstr/crispfolio-sources.

Enforces CrispFolio's strict two-tier HF policy:
- Tier A (store-safe): PD, CC0, CC BY, MIT, Apache-2.0, Etalab 2.0, OGL-UK-3.0.
- Tier B (opt-in open builds only): CC BY-SA, CC BY-NC, CC BY-NC-SA, GPL, ODbL.
- Excluded: ND/no-modification (Tanzil verbatim, QuranEnc), unknown, pending.

Never infers content clearance from a repository's code licence. Writes:
  quran/tier-a/... and quran/tier-b/...
  audit/quran-<sha16>.json
  catalog/{authors,works,sources,variants}.jsonl (merge-safe)
"""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from typing import Any

from licence_tiers import tier

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_CLEARANCE = ROOT / "tool" / "quran_clearance.json"
ALLOWED_TIERS = {"A", "B"}


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_clearance(path: Path = DEFAULT_CLEARANCE) -> dict[str, Any]:
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or "items" not in data:
        raise ValueError(f"Invalid clearance ledger: {path}")
    return data


def audit_clearance(ledger: dict[str, Any]) -> dict[str, list[dict[str, Any]]]:
    """Partition clearance entries by verified tier and check policy invariants."""
    buckets: dict[str, list[dict[str, Any]]] = {"A": [], "B": [], "excluded": [], "pending": []}
    seen: set[str] = set()
    for item in ledger["items"]:
        item_id = item["id"]
        if item_id in seen:
            raise ValueError(f"Duplicate clearance item id: {item_id}")
        seen.add(item_id)
        status = item["status"]
        lic = item["rights"]["license"]
        computed_tier = tier(lic)
        declared_tier = item.get("tier")

        if item.get("mirror"):
            if status != "cleared":
                raise ValueError(f"Mirrored item {item_id} must have status=cleared, got {status}")
            if computed_tier not in ALLOWED_TIERS:
                raise ValueError(
                    f"Mirrored item {item_id} has non-redistributable licence {lic!r} ({computed_tier})"
                )
            if declared_tier != computed_tier:
                raise ValueError(
                    f"Tier mismatch for {item_id}: declared {declared_tier!r} != computed {computed_tier!r}"
                )

        if status == "pending":
            buckets["pending"].append(item)
        elif status == "excluded" or computed_tier == "excluded":
            buckets["excluded"].append(item)
        else:
            buckets[computed_tier].append(item)
    return buckets


def stage_payload(
    *,
    staging_dir: Path,
    item_id: str,
    author_id: str,
    author_name: str,
    work_id: str,
    work_title: str,
    source_id: str,
    variant_id: str,
    language: str,
    licence: str,
    credit: str,
    source_url: str,
    payload: bytes,
    ext: str = "json",
    tier_b_opt_in: bool = False,
    notes: str = "",
) -> dict[str, Any]:
    """Write one verified Tier A or Tier B payload into a HF staging directory."""
    computed = tier(licence)
    if computed == "excluded":
        raise ValueError(f"Refusing to stage excluded licence {licence!r} for {item_id}")
    if computed == "B" and not tier_b_opt_in:
        raise ValueError(f"Tier B item {item_id} ({licence}) requires explicit tier_b_opt_in=True")

    tier_dir = "tier-a" if computed == "A" else "tier-b"
    rel_path = f"quran/{tier_dir}/{author_id}/{work_id}/{source_id}/{variant_id}.{ext}"
    dest = staging_dir / rel_path
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(payload)

    digest = sha256_bytes(payload)
    size = len(payload)
    key = f"{author_id}/{work_id}/{source_id}/{variant_id}"
    return {
        "id": key,
        "item_id": item_id,
        "author": {"id": author_id, "name": author_name, "works_path": f"quran/{tier_dir}/{author_id}"},
        "work": {
            "id": f"{author_id}/{work_id}",
            "author": author_id,
            "work": work_id,
            "title": work_title,
            "directory": f"quran/{tier_dir}/{author_id}/{work_id}",
        },
        "source": {
            "id": f"{author_id}/{work_id}/{source_id}",
            "author": author_id,
            "work": work_id,
            "source": source_id,
            "title": work_title,
            "licence": licence,
            "credit": credit,
            "url": source_url,
            "notes": notes,
        },
        "variant": {
            "id": key,
            "author": author_id,
            "work": work_id,
            "source": source_id,
            "variant": variant_id,
            "path": rel_path,
            "language": language,
            "format": ext,
            "licence": licence,
            "licence_tier": computed,
            "store_eligible": computed == "A",
            "commercial_training_candidate": False,
            "credit": credit,
            "source_url": source_url,
            "bytes": size,
            "sha256": digest,
            "notes": notes,
        },
    }


def write_audit_receipt(staging_dir: Path, records: list[dict[str, Any]]) -> Path:
    """Write a content-addressed audit receipt (`audit/quran-<sha16>.json`)."""
    body = json.dumps(
        {"schema": "crispfolio-quran-audit-v1", "records": records},
        ensure_ascii=False,
        indent=2,
        sort_keys=True,
    ).encode("utf-8")
    digest = sha256_bytes(body)
    audit_path = staging_dir / "audit" / f"quran-{digest[:16]}.json"
    audit_path.parent.mkdir(parents=True, exist_ok=True)
    audit_path.write_bytes(body)
    return audit_path


def verify_staged_audit(staging_dir: Path, audit_path: Path) -> list[dict[str, Any]]:
    """Verify every staged payload's bytes, SHA-256, and tier invariants."""
    raw = audit_path.read_bytes()
    expected_name = f"quran-{sha256_bytes(raw)[:16]}.json"
    if audit_path.name != expected_name:
        raise ValueError(f"Audit filename mismatch: {audit_path.name} != {expected_name}")
    doc = json.loads(raw.decode("utf-8"))
    if doc.get("schema") != "crispfolio-quran-audit-v1":
        raise ValueError(f"Unexpected schema: {doc.get('schema')!r}")

    records = doc.get("records", [])
    for rec in records:
        v = rec["variant"]
        computed = tier(v["licence"])
        if computed not in ALLOWED_TIERS:
            raise ValueError(f"Forbidden licence in staged record {v['id']}: {v['licence']}")
        if v["licence_tier"] != computed:
            raise ValueError(f"Tier mismatch in {v['id']}")
        if v["store_eligible"] != (computed == "A"):
            raise ValueError(f"Store eligibility mismatch in {v['id']}")
        if computed == "B" and v.get("commercial_training_candidate") is not False:
            raise ValueError(f"Tier B record {v['id']} cannot be a commercial training candidate")
        target = staging_dir / v["path"]
        if not target.is_file():
            raise FileNotFoundError(target)
        if target.stat().st_size != v["bytes"] or sha256_file(target) != v["sha256"]:
            raise ValueError(f"Digest/size mismatch for staged file {v['path']}")
    return records


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--clearance", type=Path, default=DEFAULT_CLEARANCE)
    ap.add_argument("--check", action="store_true", help="Validate clearance ledger only")
    ap.add_argument("--verify-audit", type=Path, default=None, help="Verify a staged audit JSON")
    ap.add_argument("--staging", type=Path, default=ROOT / "build" / "hf-quran")
    args = ap.parse_args()

    ledger = load_clearance(args.clearance)
    buckets = audit_clearance(ledger)
    print(
        f"Quran clearance ledger OK: "
        f"Tier A cleared={len(buckets['A'])}, Tier B cleared={len(buckets['B'])}, "
        f"pending={len(buckets['pending'])}, excluded={len(buckets['excluded'])}"
    )
    if args.verify_audit is not None:
        recs = verify_staged_audit(args.staging, args.verify_audit)
        print(f"Verified {len(recs)} staged Quran payloads against {args.verify_audit.name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
