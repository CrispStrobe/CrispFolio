#!/usr/bin/env python3
"""Atomically publish verified two-tier Quran payloads to cstr/crispfolio-sources
and perform independent unauthenticated SHA-256 read-back verification.

    # Dry-run verification of staged payloads:
    python3 tool/publish_quran.py verify build/hf-quran build/hf-quran/audit/quran-<sha16>.json

    # Atomic parent-leased publish (requires HF_TOKEN):
    HF_TOKEN=... python3 tool/publish_quran.py publish build/hf-quran build/hf-quran/audit/quran-<sha16>.json

    # Independent unauthenticated read-back verification after publish:
    python3 tool/publish_quran.py readback build/hf-quran/audit/quran-<sha16>.json <40-char-sha>
"""

from __future__ import annotations

import argparse
import hashlib
import os
import re
from pathlib import Path
from urllib.request import urlopen

from mirror_quran import verify_staged_audit

REPO = "cstr/crispfolio-sources"
HF_BASE = "https://huggingface.co"
REVISION_RE = re.compile(r"^[a-f0-9]{40}$")


def readback_verify(audit_path: Path, revision: str, repo: str = REPO) -> int:
    """Download every file in audit_path anonymously from HF and verify SHA-256."""
    if not REVISION_RE.fullmatch(revision):
        raise ValueError(f"Expected 40-char immutable HF commit SHA, got {revision!r}")
    import json

    doc = json.loads(audit_path.read_text(encoding="utf-8"))
    records = doc.get("records", [])
    for rec in records:
        v = rec["variant"]
        url = f"{HF_BASE}/datasets/{repo}/resolve/{revision}/{v['path']}"
        with urlopen(url, timeout=90) as resp:
            data = resp.read()
        digest = hashlib.sha256(data).hexdigest()
        if len(data) != v["bytes"] or digest != v["sha256"]:
            raise RuntimeError(
                f"Read-back mismatch for {v['path']} at {revision}: "
                f"bytes={len(data)} (expected {v['bytes']}), sha256={digest} (expected {v['sha256']})"
            )
    return len(records)


def publish(staging_dir: Path, audit_path: Path, repo: str = REPO) -> str:
    """Commit verified staged Quran payloads + audit receipt against current parent."""
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set")
    records = verify_staged_audit(staging_dir, audit_path)
    from huggingface_hub import CommitOperationAdd, HfApi

    api = HfApi(token=token)
    parent = api.dataset_info(repo).sha
    ops = [
        CommitOperationAdd(rec["variant"]["path"], str(staging_dir / rec["variant"]["path"]))
        for rec in records
    ]
    ops.append(CommitOperationAdd(f"audit/{audit_path.name}", str(audit_path)))
    commit = api.create_commit(
        repo_id=repo,
        repo_type="dataset",
        operations=ops,
        parent_commit=parent,
        commit_message=f"Publish {len(records)} verified Quran payloads ({audit_path.name})",
    )
    return commit.oid


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_verify = sub.add_parser("verify")
    p_verify.add_argument("staging", type=Path)
    p_verify.add_argument("audit", type=Path)

    p_pub = sub.add_parser("publish")
    p_pub.add_argument("staging", type=Path)
    p_pub.add_argument("audit", type=Path)
    p_pub.add_argument("--repo", default=REPO)

    p_rb = sub.add_parser("readback")
    p_rb.add_argument("audit", type=Path)
    p_rb.add_argument("revision")
    p_rb.add_argument("--repo", default=REPO)

    args = ap.parse_args()
    if args.cmd == "verify":
        recs = verify_staged_audit(args.staging, args.audit)
        print(f"Verified {len(recs)} staged records in {args.staging}")
    elif args.cmd == "publish":
        oid = publish(args.staging, args.audit, args.repo)
        print(f"Published immutable commit {oid}")
    elif args.cmd == "readback":
        count = readback_verify(args.audit, args.revision, args.repo)
        print(f"Independent read-back verified {count} payloads at {args.revision}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
