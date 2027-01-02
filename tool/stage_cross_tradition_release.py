#!/usr/bin/env python3
"""Fetch, verify, stage, and publish Tier A (CC-BY-4.0) Oxford-BYU Digital Syriac
Corpus landmark TEI witnesses (`srophe/syriac-corpus`) to `cstr/crispfolio-sources`
with independent unauthenticated SHA-256 read-back verification.

Every file is pinned to immutable Git commit `833adc148cc356a6c70c16f81b22df9188df717a`
of `https://github.com/srophe/syriac-corpus`, whose repository README explicitly
licenses all files under Creative Commons Attribution 4.0 International (CC BY 4.0).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

from mirror_quran import stage_payload, verify_staged_audit, write_audit_receipt
from publish_quran import publish, readback_verify

ROOT = Path(__file__).resolve().parent.parent
SYRIAC_COMMIT = "833adc148cc356a6c70c16f81b22df9188df717a"

# 15 landmark Tier A (CC-BY-4.0) late-antique Syriac patristic & biblical witnesses
# directly relevant to cross-tradition biblical / Quranic / late-antique reception.
LANDMARK_SYRIAC_WORKS: list[dict[str, str]] = [
    {"file": "1.xml", "id": "syriac-aphrahat-demo-1", "author_id": "aphrahat", "author": "Aphrahat", "work_id": "demonstration-1", "title": "Demonstration 1: On Faith (Syriac)", "uri": "http://syriaca.org/work/8503"},
    {"file": "3.xml", "id": "syriac-aphrahat-demo-3", "author_id": "aphrahat", "author": "Aphrahat", "work_id": "demonstration-3", "title": "Demonstration 3: On Fasting (Syriac)", "uri": "http://syriaca.org/work/8505"},
    {"file": "17.xml", "id": "syriac-aphrahat-demo-17", "author_id": "aphrahat", "author": "Aphrahat", "work_id": "demonstration-17", "title": "Demonstration 17: On the Messiah (Syriac)", "uri": "http://syriaca.org/work/8519"},
    {"file": "22.xml", "id": "syriac-aphrahat-demo-22", "author_id": "aphrahat", "author": "Aphrahat", "work_id": "demonstration-22", "title": "Demonstration 22: On Death and the Last Times (Syriac)", "uri": "http://syriaca.org/work/8524"},
    {"file": "40.xml", "id": "syriac-narsai-jonah", "author_id": "narsai", "author": "Narsai", "work_id": "on-jonah", "title": "Narsai: Homily on Jonah (Syriac)", "uri": "http://syriaca.org/work/8542"},
    {"file": "90.xml", "id": "syriac-narsai-creation-1", "author_id": "narsai", "author": "Narsai", "work_id": "on-creation-1", "title": "Narsai: Homily on Creation I (Syriac)", "uri": "http://syriaca.org/work/8592"},
    {"file": "98.xml", "id": "syriac-narsai-flood", "author_id": "narsai", "author": "Narsai", "work_id": "on-the-flood", "title": "Narsai: Homily on the Flood (Syriac)", "uri": "http://syriaca.org/work/8600"},
    {"file": "99.xml", "id": "syriac-narsai-moses", "author_id": "narsai", "author": "Narsai", "work_id": "on-miracles-of-moses", "title": "Narsai: Homily on the Miracles of Moses (Syriac)", "uri": "http://syriaca.org/work/8601"},
    {"file": "100.xml", "id": "syriac-peshitta-matthew", "author_id": "peshitta", "author": "Peshitta", "work_id": "gospel-of-matthew", "title": "Peshitta Gospel of Matthew (Syriac)", "uri": "http://syriaca.org/work/72"},
    {"file": "102.xml", "id": "syriac-narsai-david-saul", "author_id": "narsai", "author": "Narsai", "work_id": "on-david-and-saul", "title": "Narsai: Homily on David and Saul (Syriac)", "uri": "http://syriaca.org/work/8603"},
    {"file": "103.xml", "id": "syriac-narsai-solomon", "author_id": "narsai", "author": "Narsai", "work_id": "on-solomon", "title": "Narsai: Homily on Solomon (Syriac)", "uri": "http://syriaca.org/work/8604"},
    {"file": "105.xml", "id": "syriac-narsai-three-children", "author_id": "narsai", "author": "Narsai", "work_id": "on-three-children", "title": "Narsai: Homily on the Three Children (Syriac)", "uri": "http://syriaca.org/work/8606"},
    {"file": "120.xml", "id": "syriac-peshitta-luke", "author_id": "peshitta", "author": "Peshitta", "work_id": "gospel-of-luke", "title": "Peshitta Gospel of Luke (Syriac)", "uri": "http://syriaca.org/work/74"},
    {"file": "300.xml", "id": "syriac-ephrem-nisibis-46", "author_id": "ephrem", "author": "Ephrem the Syrian", "work_id": "nisibis-46", "title": "Ephrem the Syrian: Hymns on Nisibis 46 (Syriac)", "uri": "http://syriaca.org/work/8779"},
    {"file": "550.xml", "id": "syriac-ephrem-nativity-2", "author_id": "ephrem", "author": "Ephrem the Syrian", "work_id": "nativity-2", "title": "Ephrem the Syrian: Hymns on the Nativity 2 (Syriac)", "uri": "http://syriaca.org/work/9043"},
]


def load_hf_token() -> str | None:
    if os.environ.get("HF_TOKEN"):
        return os.environ["HF_TOKEN"].strip()
    for candidate in (ROOT / ".env", ROOT.parent / ".env", Path("/Users/christianstrobele/code/.env")):
        if candidate.is_file():
            for line in candidate.read_text(encoding="utf-8", errors="ignore").splitlines():
                if line.startswith("HF_TOKEN="):
                    val = line.split("=", 1)[1].strip().strip('"').strip("'")
                    if val:
                        return val
    return None


def fetch_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-CrossTradition-Release/1.0"})
    with urllib.request.urlopen(req, timeout=45) as resp:
        return resp.read()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--staging", type=Path, default=ROOT / "build" / "hf-cross-tradition")
    ap.add_argument("--receipt", type=Path, default=ROOT / "tool" / "cross_tradition_release_receipt.json")
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()

    staging = args.staging
    if staging.exists():
        import shutil
        shutil.rmtree(staging)
    staging.mkdir(parents=True, exist_ok=True)

    records: list[dict[str, Any]] = []
    for item in LANDMARK_SYRIAC_WORKS:
        raw_url = f"https://raw.githubusercontent.com/srophe/syriac-corpus/{SYRIAC_COMMIT}/data/tei/{item['file']}"
        data = fetch_bytes(raw_url)
        # Validate well-formed TEI-XML and Syriac script presence before staging.
        root = ET.fromstring(data)
        if not root.tag.endswith("TEI"):
            raise ValueError(f"{item['file']}: unexpected root tag {root.tag}")
        text_preview = data.decode("utf-8", errors="strict")
        if not any(0x0710 <= ord(ch) <= 0x072C for ch in text_preview):
            raise ValueError(f"{item['file']}: no Syriac Unicode characters detected")

        rec = stage_payload(
            staging_dir=staging,
            item_id=item["id"],
            author_id=item["author_id"],
            author_name=item["author"],
            work_id=item["work_id"],
            work_title=item["title"],
            source_id="oxford-byu-syriac-corpus",
            variant_id="tei",
            language="syr",
            licence="CC-BY-4.0",
            credit=f"Oxford-BYU Digital Syriac Corpus (CC BY 4.0), {item['uri']} (srophe/syriac-corpus @ {SYRIAC_COMMIT[:10]})",
            source_url=raw_url,
            payload=data,
            ext="xml",
            tier_b_opt_in=False,
            notes=f"Tier A CC BY 4.0 Syriac TEI witness preserving verbatim upstream bytes; Syriaca URI {item['uri']}.",
        )
        records.append(rec)
        print(f"Staged Tier A {item['id']}: {len(data)} bytes sha256={rec['variant']['sha256'][:12]}...")

    audit_path = write_audit_receipt(staging, records)
    verified = verify_staged_audit(staging, audit_path)
    print(f"Verified {len(verified)} staged Tier A Syriac payloads in {audit_path.name}")

    receipt: dict[str, Any] = {
        "schema": "crispfolio-cross-tradition-release-receipt-v1",
        "repo": "cstr/crispfolio-sources",
        "upstreamCommit": SYRIAC_COMMIT,
        "auditFile": f"audit/{audit_path.name}",
        "auditSha256": hashlib.sha256(audit_path.read_bytes()).hexdigest(),
        "recordCount": len(records),
        "records": [
            {
                "itemId": r["item_id"],
                "id": r["variant"]["id"],
                "title": item["title"],
                "author": item["author"],
                "syriacaUri": item["uri"],
                "path": r["variant"]["path"],
                "licence": r["variant"]["licence"],
                "tier": r["variant"]["licence_tier"],
                "storeEligible": r["variant"]["store_eligible"],
                "bytes": r["variant"]["bytes"],
                "sha256": r["variant"]["sha256"],
            }
            for item, r in zip(LANDMARK_SYRIAC_WORKS, records)
        ],
    }

    if args.publish:
        token = load_hf_token()
        if not token:
            raise SystemExit("HF_TOKEN not found in env or ../.env")
        os.environ["HF_TOKEN"] = token
        oid = publish(staging, audit_path)
        print(f"Published atomic HF commit: {oid}")
        checked_n = readback_verify(audit_path, oid)
        print(f"Independent unauthenticated read-back verified ALL {checked_n} payloads at {oid}!")
        receipt["revision"] = oid
        receipt["readbackVerified"] = True

    args.receipt.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote receipt to {args.receipt}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
