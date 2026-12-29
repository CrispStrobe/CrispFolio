#!/usr/bin/env python3
"""Deterministic offline inventory drift verifier for CrispFolio (COR-01).

Checks generated work registries (`packages/folio_import/lib/src/works/*.g.dart`),
rights-hold files (`tool/judaica_rights_holds.json`), and pinned release/pin
manifests (`tool/*_pins.json`, `tool/*_release.json`) for:
  1. Duplicate reader/work IDs within or across generated registries.
  2. Tier A store-safe licence violations (NC/SA/GPL/ND in `*_a*.g.dart`).
  3. Held IDs from `tool/judaica_rights_holds.json` leaking into active registries.
  4. Malformed SHA-256 digests or floating `/resolve/main/` Hugging Face URLs in
     pinned release/pin JSON files.
  5. Silent shrinkage below the retained 21 pointed Hebrew baseline records.

Usage:
  python3 tool/check_inventory_drift.py [--root .] [--json]
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Any

HEX40 = re.compile(r"^[0-9a-f]{40}$")
HEX64 = re.compile(r"^[0-9a-f]{64}$")
FLOATING_HF = re.compile(r"huggingface\.co/datasets/[^/]+/[^/]+/resolve/main/")
TIER_A_FORBIDDEN = re.compile(r"(?:^|-)(?:NC|SA|ND|GPL|LGPL|AGPL|ARR)(?:-|$)", re.IGNORECASE)
TIER_A_FILE = re.compile(r"_a(?:_\d+)?\.g\.dart$")
ROW_BLOCK_RE = re.compile(r"const\s+\w+\s*=\s*r?'''(.*?)'''", re.DOTALL)


def extract_tsv_rows(dart_source: str) -> list[list[str]]:
    """Extracts tab-separated work rows from a generated `.g.dart` file."""
    rows: list[list[str]] = []
    for match in ROW_BLOCK_RE.finditer(dart_source):
        for raw_line in match.group(1).splitlines():
            line = raw_line.strip()
            if not line or "\t" not in line:
                continue
            rows.append(raw_line.split("\t"))
    return rows


def check_works_registries(
    works_dir: Path,
    holds: set[str],
) -> tuple[dict[str, Any], list[dict[str, str]]]:
    """Audits all `*.g.dart` files under `works_dir`."""
    errors: list[dict[str, str]] = []
    seen_global: dict[str, str] = {}
    file_counts: dict[str, int] = {}
    total_rows = 0
    pointed_hebrew_count = 0

    for path in sorted(works_dir.glob("*.g.dart")):
        text = path.read_text(encoding="utf-8")
        rows = extract_tsv_rows(text)
        file_counts[path.name] = len(rows)
        total_rows += len(rows)
        if "pointed" in path.name:
            pointed_hebrew_count += len(rows)
        is_tier_a = bool(TIER_A_FILE.search(path.name))
        seen_local: set[str] = set()

        for row_idx, cols in enumerate(rows, start=1):
            work_id = cols[0].strip()
            if not work_id:
                continue
            if work_id in seen_local:
                errors.append(
                    {
                        "code": "duplicate_id_local",
                        "file": path.name,
                        "id": work_id,
                        "detail": f"Duplicate ID on row {row_idx} of {path.name}",
                    }
                )
            seen_local.add(work_id)
            if work_id in seen_global and seen_global[work_id] != path.name:
                errors.append(
                    {
                        "code": "duplicate_id_cross_file",
                        "file": path.name,
                        "id": work_id,
                        "detail": f"ID {work_id} appears in both {seen_global[work_id]} and {path.name}",
                    }
                )
            seen_global.setdefault(work_id, path.name)

            if work_id in holds:
                errors.append(
                    {
                        "code": "rights_hold_leak",
                        "file": path.name,
                        "id": work_id,
                        "detail": f"Held ID {work_id} present in active registry {path.name}",
                    }
                )

            if is_tier_a and len(cols) >= 8:
                licence = cols[7].strip()
                if licence and TIER_A_FORBIDDEN.search(licence):
                    errors.append(
                        {
                            "code": "tier_a_licence_violation",
                            "file": path.name,
                            "id": work_id,
                            "detail": f"Non-Tier-A licence '{licence}' in {path.name}",
                        }
                    )

            # Check pipe-encoded path|commit|sha256 or path|sha256 fields (col 6).
            if len(cols) >= 7:
                spec = cols[6].strip()
                if "|" in spec and not spec.startswith("http"):
                    parts = spec.split("|")
                    tail = parts[-1].strip()
                    if len(tail) == 64 and "/" not in tail and "." not in tail and not HEX64.match(tail):
                        errors.append(
                            {
                                "code": "invalid_sha256",
                                "file": path.name,
                                "id": work_id,
                                "detail": f"Malformed SHA-256 '{tail}' in {path.name}",
                            }
                        )
                    if len(parts) >= 3:
                        rev = parts[-2].strip()
                        if rev.lower() == "main":
                            errors.append(
                                {
                                    "code": "floating_revision",
                                    "file": path.name,
                                    "id": work_id,
                                    "detail": f"Floating 'main' revision in {path.name}",
                                }
                            )

    if pointed_hebrew_count < 21:
        errors.append(
            {
                "code": "pointed_hebrew_shrinkage",
                "file": "pointed.g.dart",
                "id": "",
                "detail": f"Expected >= 21 pointed Hebrew records, found {pointed_hebrew_count}",
            }
        )

    summary = {
        "registry_files": len(file_counts),
        "total_work_rows": total_rows,
        "unique_work_ids": len(seen_global),
        "pointed_hebrew_records": pointed_hebrew_count,
    }
    return summary, errors


def load_rights_holds(tool_dir: Path) -> set[str]:
    """Loads held reader IDs from `tool/judaica_rights_holds.json` if present."""
    holds_path = tool_dir / "judaica_rights_holds.json"
    if not holds_path.exists():
        return set()
    data = json.loads(holds_path.read_text(encoding="utf-8"))
    out: set[str] = set()
    for item in data.get("items", []):
        if item.get("status") == "hold":
            rid = str(item.get("reader_id", "")).strip()
            if rid:
                out.add(rid)
    return out


def _walk_pin_json(
    node: Any,
    filename: str,
    errors: list[dict[str, str]],
    stats: dict[str, int],
) -> None:
    if isinstance(node, dict):
        for key, value in node.items():
            k = str(key).lower()
            if isinstance(value, str):
                v = value.strip()
                if k in {"sha256", "pack_sha256", "source_sha256", "digest"} and v:
                    stats["digests_checked"] += 1
                    if not HEX64.match(v.lower()):
                        errors.append(
                            {
                                "code": "invalid_sha256",
                                "file": filename,
                                "id": str(node.get("id") or node.get("reader_id") or ""),
                                "detail": f"Invalid {key}='{v}' in {filename}",
                            }
                        )
                elif FLOATING_HF.search(v):
                    errors.append(
                        {
                            "code": "floating_hf_url",
                            "file": filename,
                            "id": str(node.get("id") or node.get("reader_id") or ""),
                            "detail": f"Unpinned '/resolve/main/' HF URL in {filename}: {v}",
                        }
                    )
            else:
                _walk_pin_json(value, filename, errors, stats)
    elif isinstance(node, list):
        for item in node:
            _walk_pin_json(item, filename, errors, stats)


def check_pin_manifests(tool_dir: Path) -> tuple[dict[str, int], list[dict[str, str]]]:
    """Audits `tool/*_pins.json` and `tool/*_release.json` for digest & pin drift."""
    errors: list[dict[str, str]] = []
    stats = {"pin_files": 0, "digests_checked": 0}
    candidates = sorted(
        {
            *tool_dir.glob("*_pins.json"),
            *tool_dir.glob("*_release.json"),
        }
    )
    for path in candidates:
        stats["pin_files"] += 1
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(
                {
                    "code": "invalid_json",
                    "file": path.name,
                    "id": "",
                    "detail": f"JSON parse error in {path.name}: {exc}",
                }
            )
            continue
        _walk_pin_json(data, path.name, errors, stats)
    return stats, errors


def run_drift_check(root: Path) -> dict[str, Any]:
    """Runs all offline COR-01 inventory drift checks under `root`."""
    tool_dir = root / "tool"
    works_dir = root / "packages" / "folio_import" / "lib" / "src" / "works"
    holds = load_rights_holds(tool_dir)
    reg_summary, reg_errors = check_works_registries(works_dir, holds)
    pin_summary, pin_errors = check_pin_manifests(tool_dir)
    all_errors = [*reg_errors, *pin_errors]
    return {
        "ok": len(all_errors) == 0,
        "rights_holds_loaded": len(holds),
        **reg_summary,
        **pin_summary,
        "error_count": len(all_errors),
        "errors": all_errors,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Offline COR-01 inventory drift checker.")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--json", action="store_true", help="Print full JSON report")
    args = parser.parse_args(argv)

    report = run_drift_check(args.root)
    if args.json:
        print(json.dumps(report, indent=2, ensure_ascii=False))
    else:
        status = "PASS" if report["ok"] else "FAIL"
        print(
            f"COR-01 inventory drift check: {status} "
            f"({report['registry_files']} registries, {report['total_work_rows']} rows, "
            f"{report['pin_files']} pin/release manifests, {report['digests_checked']} digests, "
            f"{report['pointed_hebrew_records']} pointed Hebrew, {report['rights_holds_loaded']} holds)"
        )
        for err in report["errors"][:30]:
            print(f"  [{err['code']}] {err['file']} ({err['id']}): {err['detail']}")
        if len(report["errors"]) > 30:
            print(f"  ... and {len(report['errors']) - 30} more errors")
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
