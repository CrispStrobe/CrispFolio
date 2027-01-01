#!/usr/bin/env python3
"""Assemble Batch 7 Tier A column-OCR shards (Steingass 1892 Persian-script
fa->en CC0 1.0, Steingass 1882 English->Arabic NOT_IN_COPYRIGHT) into
structured-sense TEI, build & smoke-verify `.folio.gz` packs, and publish to
`cstr/crispfolio-sources` under `lexicons/a/` via `HF_TOKEN`.

Usage:
    python3 tool/publish_multiscript_ocr_batch7.py \
        --shards-dir "$RUNNER_TEMP/shards" \
        --stage "$RUNNER_TEMP/stage" \
        --work "$RUNNER_TEMP/work" \
        --build --publish
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import shutil
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "cstr/crispfolio-sources"

TARGETS = [
    ("steingass-1892-fa", "steingass-1892-fa-ocr", "a"),
    ("steingass-1882-en-ar", "steingass-1882-en-ar-ocr", "a"),
]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def run(*args: str | Path) -> None:
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)


def compress_deterministic(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    with src.open("rb") as fin, dst.open("wb") as raw_out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, compresslevel=9, mtime=0) as gz:
            shutil.copyfileobj(fin, gz)


def build(shards_dir: Path, stage: Path, work: Path) -> dict:
    merged_dir = work / "merged"
    tei_work = work / "tei"
    packs_dir = work / "packs"
    merged_dir.mkdir(parents=True, exist_ok=True)

    ocr_metas: dict[str, dict] = {}
    for kind, pack_id, _tier in TARGETS:
        shard_files = sorted(shards_dir.rglob(f"{pack_id}.shard_*.jsonl"))
        if not shard_files:
            raise FileNotFoundError(f"No shard JSONL files found for {pack_id} under {shards_dir}")
        pages_gz = merged_dir / f"{pack_id}.pages.jsonl.gz"
        ocr_meta_path = merged_dir / f"{pack_id}.ocr_meta.json"
        run(
            "python3",
            "-m",
            "tool.batch_ocr_lexicon",
            "merge",
            "--inputs",
            *shard_files,
            "--out",
            pages_gz,
            "--meta-out",
            ocr_meta_path,
        )
        ocr_metas[pack_id] = json.loads(ocr_meta_path.read_text(encoding="utf-8"))
        out_dir = tei_work / kind
        run("python3", "tool/multiscript_ocr_tei.py", kind, pages_gz, out_dir)
        meta_path = out_dir / "metadata.json"
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
        meta["ocr_provenance"] = ocr_metas[pack_id]
        meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    run("dart", "run", "tool/multiscript_ocr_batch7_pack.dart", tei_work, packs_dir)
    pack_summaries = json.loads((packs_dir / "packs_summary.json").read_text(encoding="utf-8"))

    if stage.exists():
        shutil.rmtree(stage)
    stage.mkdir(parents=True, exist_ok=True)
    staged_files: dict[str, dict] = {}

    def add_file(src: Path, rel: str) -> None:
        dst = stage / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        staged_files[rel] = {"bytes": dst.stat().st_size, "sha256": sha256_file(dst)}

    for kind, pack_id, tier in TARGETS:
        out_dir = tei_work / kind
        tei_gz = out_dir / f"{pack_id}.xml.gz"
        jsonl_gz = out_dir / f"{pack_id}-candidates.jsonl.gz"
        compress_deterministic(out_dir / f"{kind}.xml", tei_gz)
        compress_deterministic(out_dir / f"{kind}-ocr-candidates.jsonl", jsonl_gz)
        add_file(merged_dir / f"{pack_id}.pages.jsonl.gz", f"lexicons/{tier}/{pack_id}/{pack_id}.pages.jsonl.gz")
        add_file(tei_gz, f"lexicons/{tier}/{pack_id}/{pack_id}.xml.gz")
        add_file(jsonl_gz, f"lexicons/{tier}/{pack_id}/{pack_id}-candidates.jsonl.gz")
        add_file(out_dir / "metadata.json", f"lexicons/{tier}/{pack_id}/metadata.json")
        add_file(packs_dir / f"{pack_id}.folio.gz", f"packs/{pack_id}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "ocr_summary": ocr_metas,
        "packs": pack_summaries,
        "files": staged_files,
    }
    (stage / "_receipt.json").write_text(
        json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Staged {len(staged_files)} files in {stage}", flush=True)
    return receipt


def publish(stage: Path) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError

    receipt_path = stage / "_receipt.json"
    receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
    files = {rel: stage / rel for rel in receipt["files"]}
    for rel, path in files.items():
        if not path.is_file() or sha256_file(path) != receipt["files"][rel]["sha256"]:
            raise ValueError(f"Staged file digest mismatch: {rel}")

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise ValueError("Missing HF_TOKEN")
    api = HfApi(token=token)

    def remote_sha(rel_path: str, rev: str) -> str:
        downloaded = Path(
            hf_hub_download(REPO, rel_path, repo_type="dataset", revision=rev, token=token)
        )
        return sha256_file(downloaded)

    revision = ""
    for attempt in range(6):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        operations = []
        for rel, path in sorted(files.items()):
            if api.file_exists(REPO, rel, repo_type="dataset", revision=parent):
                if remote_sha(rel, parent) != receipt["files"][rel]["sha256"]:
                    raise ValueError(f"Immutable asset already exists with different bytes: {rel}")
            else:
                operations.append(CommitOperationAdd(path_in_repo=rel, path_or_fileobj=path))
        revision = parent
        if not operations:
            print("All files already exist verbatim at parent revision", parent, flush=True)
            break
        try:
            revision = api.create_commit(
                REPO,
                repo_type="dataset",
                parent_commit=parent,
                operations=operations,
                commit_message=(
                    "Publish Tier A multi-script column-OCR Batch 7: "
                    "Steingass 1892 Persian-script (fa-en, CC0) and Steingass 1882 (en-ar, PD)"
                ),
            ).oid
            break
        except HfHubHTTPError as exc:
            if attempt == 5 or exc.response is None or exc.response.status_code not in (409, 412):
                raise
            wait_s = 5 * (attempt + 1)
            print(f"Dataset changed concurrently; waiting {wait_s}s and retrying...", flush=True)
            time.sleep(wait_s)

    for rel, meta in sorted(receipt["files"].items()):
        got = remote_sha(rel, revision)
        if got != meta["sha256"]:
            raise ValueError(f"Remote read-back mismatch for {rel}: {got} != {meta['sha256']}")

    receipt["revision"] = revision
    receipt_path.write_text(
        json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"VERIFIED_REVISION={revision}", flush=True)
    for rel, meta in sorted(receipt["files"].items()):
        if rel.startswith("packs/"):
            print(f"  {rel:44s} | {meta['bytes']:10,d} B | {meta['sha256']}", flush=True)
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--shards-dir", type=Path, required=True)
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-multiscript-batch7")
    ap.add_argument("--work", type=Path, default=ROOT / "build" / "work-multiscript-batch7")
    ap.add_argument("--build", action="store_true")
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()
    if not args.build and not args.publish:
        ap.error("Specify --build and/or --publish")
    if args.build:
        build(args.shards_dir, args.stage, args.work)
    if args.publish:
        publish(args.stage)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
