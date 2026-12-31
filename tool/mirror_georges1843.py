#!/usr/bin/env python3
"""Mirror the Georges 1843 candidate OCR outputs into cstr/crispfolio-sources.

Inputs are produced from the pinned ETH ALTO ZIPs by tool/georges1843.py and
tool/georges_tei.py. This script verifies the audited digests, stages the
candidate corpus under lexicons/a/georges-1843/, and publishes with read-back.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import socket

# Prefer IPv4 on this host; a stale IPv6 route hangs urllib/requests.
_orig = socket.getaddrinfo
socket.getaddrinfo = lambda *a, **k: [x for x in _orig(*a, **k) if x[0] == socket.AF_INET]

ROOT = Path(__file__).resolve().parent.parent
STAGE = ROOT / "build/hf-crispfolio-sources"
REPO = "cstr/crispfolio-sources"
RECEIPT = ROOT / "tool/georges1843_published.json"
FILES = {
    "entries.jsonl": {
        "bytes": 42432174,
        "sha256": "2b580738ad4f900dcc148db6ff35e97a05db4355b2b1e683f5f247afe4649f33",
        "role": "candidate articles with reviewed sample corrections; OCR candidates marked reviewed=false remain separate",
    },
    "Georges-1843-OCR.xml": {
        "bytes": 25760612,
        "sha256": "b5930964fc46ef9eafc16c729fa3b96a516f6c33eb5402d43474864c3fc9f4b4",
        "role": "TEI dictionary with all 33,595 articles; senses labelled KI review or OCR ungeprüft",
    },
    "Georges-1843.xml": {
        "bytes": 27496,
        "sha256": "149b89b5e336924579be2403ebc5379d41ee06f59445ee4cad5f2b67f2776d24",
        "role": "TEI dictionary of the 12 reviewed sample articles",
    },
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def stage(folder: Path) -> list[dict]:
    base = "lexicons/a/georges-1843"
    records = []
    for name, expected in FILES.items():
        data = (folder / name).read_bytes()
        if len(data) != expected["bytes"] or sha(data) != expected["sha256"]:
            raise SystemExit(f"input mismatch: {name}")
        dest = STAGE / base / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
        records.append(
            {
                "path": f"{base}/{name}",
                "bytes": len(data),
                "sha256": expected["sha256"],
                "role": expected["role"],
            }
        )
    meta = {
        "id": "georges-1843",
        "title": "Karl Ernst Georges, Lateinisch-deutsches Handwörterbuch (Leipzig 1843)",
        "language": "la",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "rights": "ETH-Bibliothek Zürich, Rar 45845, PDM 1.0; https://doi.org/10.3931/e-rara-102286",
        "source": "https://www.e-rara.ch/zut/content/titleinfo/28179890 ; https://www.e-rara.ch/zut/content/titleinfo/28180910",
        "tool": "tool/georges1843.py + tool/georges_tei.py + tool/audit_georges1843.py",
        "checked": "2026-12-31",
        "warnings": "Machine OCR reconstructed from ALTO/IIIF scans. Raw candidates are not verified translations or gold labels; keep reviewed and unreviewed senses separate.",
        "articles": 33688,
        "senses": 63646,
        "snippets": 54454,
        "files": records,
    }
    payload = (json.dumps(meta, ensure_ascii=False, indent=2) + "\n").encode()
    path = STAGE / base / "metadata.json"
    path.write_bytes(payload)
    records.append(
        {
            "path": f"{base}/metadata.json",
            "bytes": len(payload),
            "sha256": sha(payload),
            "role": "licence, provenance, extraction summary and candidate warnings",
        }
    )
    return records


def publish(records: list[dict]) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set")
    api = HfApi(token=token)
    parent = api.dataset_info(REPO).sha
    ops, missing = [], []
    for record in records:
        path = record["path"]
        data = (STAGE / path).read_bytes()
        try:
            local = hf_hub_download(
                REPO, path, repo_type="dataset", revision=parent, token=token,
                local_dir=str(STAGE / ".remote" / parent),
            )
        except Exception:
            missing.append((path, data))
            continue
        if Path(local).read_bytes() != data:
            raise SystemExit(f"refusing to replace differing remote payload {path}")
    if missing:
        for path, data in missing:
            ops.append(CommitOperationAdd(path, data))
        commit = api.create_commit(
            repo_id=REPO, operations=ops, repo_type="dataset", parent_commit=parent,
            commit_message=f"Add {len(ops)} Georges 1843 candidate OCR files",
        )
        revision = commit.oid
        for path, data in missing:
            got = Path(
                hf_hub_download(
                    REPO, path, repo_type="dataset", revision=revision, token=token,
                    local_dir=str(STAGE / ".verify" / revision),
                )
            ).read_bytes()
            if got != data:
                raise SystemExit(f"read-back mismatch: {path}")
    else:
        revision = parent
    RECEIPT.write_text(
        json.dumps(
            {"revision": revision, "parent": parent, "checked": "2026-12-31", "files": records},
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("folder", type=Path)
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()
    records = stage(args.folder)
    for r in records:
        print(r["path"], r["bytes"], r["sha256"][:16])
    if args.publish:
        print("published", publish(records))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
