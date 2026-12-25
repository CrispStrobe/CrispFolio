#!/usr/bin/env python3
"""Mirror heavy binary assets (`packs/`, `models/`, `meaning/`, `sources/`) from
`origin/gh-pages` to a Hugging Face dataset (`cstr/crispfolio-assets`) so
GitHub Pages stays small (~22 MB for the Flutter web app alone) and never hits
the 1 GB / 10-minute Pages build ceiling.

Usage:
    # Stage and inspect what would be uploaded (no network write):
    python3 tool/mirror_assets_to_hf.py

    # Upload to Hugging Face (requires HF_TOKEN or `hf auth login`):
    python3 tool/mirror_assets_to_hf.py --upload --repo cstr/crispfolio-assets
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ASSET_DIRS = ("packs", "models", "meaning", "sources")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def extract_from_gh_pages(repo_root: Path, staging: Path) -> None:
    subprocess.run(
        ["git", "fetch", "-q", "origin", "gh-pages"],
        cwd=repo_root,
        check=True,
    )
    for folder in ASSET_DIRS:
        target = staging / folder
        target.mkdir(parents=True, exist_ok=True)
        proc = subprocess.run(
            ["git", "archive", "FETCH_HEAD", folder],
            cwd=repo_root,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        if proc.returncode != 0 or not proc.stdout:
            print(f"Skipping missing gh-pages folder: {folder}", file=sys.stderr)
            continue
        subprocess.run(
            ["tar", "-x", "-C", str(staging)],
            input=proc.stdout,
            check=True,
        )


def build_manifest(staging: Path) -> list[dict[str, object]]:
    rows: list[dict[str, object]] = []
    for folder in ASSET_DIRS:
        root = staging / folder
        if not root.exists():
            continue
        for file_path in sorted(p for p in root.rglob("*") if p.is_file()):
            rel = file_path.relative_to(staging).as_posix()
            rows.append(
                {
                    "path": rel,
                    "category": folder,
                    "bytes": file_path.stat().st_size,
                    "sha256": sha256_file(file_path),
                }
            )
    manifest = staging / "manifest.jsonl"
    manifest.write_text(
        "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows),
        encoding="utf-8",
    )
    total_mb = sum(int(r["bytes"]) for r in rows) / (1024 * 1024)
    readme = staging / "README.md"
    readme.write_text(
        "---\n"
        "license: other\n"
        "pretty_name: CrispFolio binary packs, models and semantic indices\n"
        "---\n\n"
        "# CrispFolio binary assets\n\n"
        "Prebuilt `.folio.gz` packs, precomputed `.meaning` embedding indices, "
        "CORS-mirrored public-domain sources, and Greek spaCy/greCy analysis models "
        "offloaded from CrispFolio's `gh-pages` branch.\n\n"
        f"- Files: {len(rows)}\n"
        f"- Total size: {total_mb:.2f} MB\n"
        "- Full SHA-256 inventory: [`manifest.jsonl`](manifest.jsonl)\n"
        "- Each pack and model carries its own SPDX licence and provenance inside "
        "its pack header and in CrispFolio's `docs/SOURCES.md`.\n",
        encoding="utf-8",
    )
    return rows


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", default="cstr/crispfolio-assets")
    parser.add_argument("--upload", action="store_true", help="Upload staged assets to HF")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    with tempfile.TemporaryDirectory(prefix="crispfolio_hf_assets_") as tmp:
        staging = Path(tmp)
        extract_from_gh_pages(repo_root, staging)
        rows = build_manifest(staging)
        by_cat: dict[str, list[int]] = {}
        for r in rows:
            by_cat.setdefault(str(r["category"]), []).append(int(r["bytes"]))
        total = sum(int(r["bytes"]) for r in rows)
        print(f"Staged {len(rows)} files ({total / (1024 * 1024):.2f} MB total):")
        for cat, sizes in sorted(by_cat.items()):
            print(f"  {cat:10s}  {len(sizes):4d} files  {sum(sizes) / (1024 * 1024):7.2f} MB")

        if not args.upload:
            print("Dry run complete. Re-run with --upload (and HF_TOKEN set) to publish.")
            return 0

        from huggingface_hub import HfApi  # type: ignore[import-untyped]

        api = HfApi(token=os.environ.get("HF_TOKEN"))
        api.create_repo(repo_id=args.repo, repo_type="dataset", exist_ok=True)
        api.upload_large_folder(
            repo_id=args.repo,
            repo_type="dataset",
            folder_path=str(staging),
        )
        print(f"Uploaded to https://huggingface.co/datasets/{args.repo}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
