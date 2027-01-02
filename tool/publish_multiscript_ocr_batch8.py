#!/usr/bin/env python3
"""Assemble Batch 8 Tier A French-target classical lexica:
- `alexandre-1861-ocr` (grc->fr, PDM 1.0, 1,662 pp., 16 3-column Tesseract grc+fra shards)
- `quicherat-1892-ocr` (la->fr, PDM 1.0, 1,562 pp., IA DjVu OCR text)
into structured-sense TEI, build & smoke-verify `.folio.gz` packs, and publish to
`cstr/crispfolio-sources` under `lexicons/a/` via `HF_TOKEN`.

Usage:
    python3 tool/publish_multiscript_ocr_batch8.py \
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

QUICHERAT_DJVU_URL = (
    "https://archive.org/download/quicherat-daveluy-dictionnaire-latin-francais-1892/"
    "Quicherat-Daveluy%2C%20Dictionnaire%20Latin-Fran%C3%A7ais%20%281892%29_djvu.txt"
)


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


def download_file(url: str, dest: Path) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.is_file() and dest.stat().st_size > 0:
        return dest
    tmp = dest.with_suffix(dest.suffix + ".part")
    run(
        "curl",
        "-fsSL",
        "--retry",
        "4",
        "--retry-delay",
        "3",
        "--connect-timeout",
        "30",
        "--max-time",
        "300",
        "-A",
        "CrispFolio-BatchOCR/1.0 (+https://github.com/CrispStrobe/CrispFolio)",
        "-o",
        str(tmp),
        url,
    )
    tmp.replace(dest)
    return dest


def build(shards_dir: Path, stage: Path, work: Path) -> dict:
    merged_dir = work / "merged"
    tei_work = work / "tei"
    packs_dir = work / "packs"
    merged_dir.mkdir(parents=True, exist_ok=True)

    # 1. Merge 16 column-OCR shards for Alexandre 1861 (grc->fr)
    alex_shards = sorted(shards_dir.rglob("alexandre-1861-ocr.shard_*.jsonl"))
    if not alex_shards:
        raise FileNotFoundError(f"No shard JSONL files found for alexandre-1861-ocr under {shards_dir}")
    alex_pages_gz = merged_dir / "alexandre-1861-ocr.pages.jsonl.gz"
    alex_ocr_meta_path = merged_dir / "alexandre-1861-ocr.ocr_meta.json"
    run(
        "python3",
        "-m",
        "tool.batch_ocr_lexicon",
        "merge",
        "--inputs",
        *alex_shards,
        "--out",
        alex_pages_gz,
        "--meta-out",
        alex_ocr_meta_path,
    )
    alex_ocr_meta = json.loads(alex_ocr_meta_path.read_text(encoding="utf-8"))
    alex_out_dir = tei_work / "alexandre-1861"
    run("python3", "tool/multiscript_ocr_tei.py", "alexandre-1861", alex_pages_gz, alex_out_dir)
    alex_meta_path = alex_out_dir / "metadata.json"
    alex_meta = json.loads(alex_meta_path.read_text(encoding="utf-8"))
    alex_meta["ocr_provenance"] = alex_ocr_meta
    alex_meta_path.write_text(json.dumps(alex_meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # 2. Download & parse IA DjVu OCR for Quicherat & Daveluy 1892 (la->fr)
    quich_txt = merged_dir / "quicherat-1892-ocr.djvu.txt"
    download_file(QUICHERAT_DJVU_URL, quich_txt)
    quich_txt_gz = merged_dir / "quicherat-1892-ocr.djvu.txt.gz"
    compress_deterministic(quich_txt, quich_txt_gz)
    quich_out_dir = tei_work / "quicherat-1892"
    run("python3", "tool/multiscript_ocr_tei.py", "quicherat-1892", quich_txt, quich_out_dir)
    quich_meta_path = quich_out_dir / "metadata.json"
    quich_meta = json.loads(quich_meta_path.read_text(encoding="utf-8"))
    quich_meta["source_djvu_url"] = QUICHERAT_DJVU_URL
    quich_meta["source_djvu_bytes"] = quich_txt.stat().st_size
    quich_meta["source_djvu_sha256"] = sha256_file(quich_txt)
    quich_meta_path.write_text(json.dumps(quich_meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # 3. Build & smoke-verify both .folio.gz packs
    run("dart", "run", "tool/multiscript_ocr_batch8_pack.dart", tei_work, packs_dir)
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

    def add_gz(src: Path, rel: str) -> None:
        dst = stage / rel
        compress_deterministic(src, dst)
        staged_files[rel] = {"bytes": dst.stat().st_size, "sha256": sha256_file(dst)}

    # Stage Alexandre 1861
    add_file(alex_pages_gz, "lexicons/a/alexandre-1861-ocr/alexandre-1861-ocr.pages.jsonl.gz")
    add_gz(alex_out_dir / "alexandre-1861.xml", "lexicons/a/alexandre-1861-ocr/alexandre-1861-ocr.xml.gz")
    add_gz(
        alex_out_dir / "alexandre-1861-ocr-candidates.jsonl",
        "lexicons/a/alexandre-1861-ocr/alexandre-1861-ocr-candidates.jsonl.gz",
    )
    add_file(alex_meta_path, "lexicons/a/alexandre-1861-ocr/metadata.json")
    add_file(packs_dir / "alexandre-1861-ocr.folio.gz", "packs/alexandre-1861-ocr.folio.gz")

    # Stage Quicherat 1892
    add_file(quich_txt_gz, "lexicons/a/quicherat-1892-ocr/quicherat-1892-ocr.djvu.txt.gz")
    add_gz(quich_out_dir / "quicherat-1892.xml", "lexicons/a/quicherat-1892-ocr/quicherat-1892-ocr.xml.gz")
    add_gz(
        quich_out_dir / "quicherat-1892-ocr-candidates.jsonl",
        "lexicons/a/quicherat-1892-ocr/quicherat-1892-ocr-candidates.jsonl.gz",
    )
    add_file(quich_meta_path, "lexicons/a/quicherat-1892-ocr/metadata.json")
    add_file(packs_dir / "quicherat-1892-ocr.folio.gz", "packs/quicherat-1892-ocr.folio.gz")

    receipt = {
        "repo": REPO,
        "batch": "multiscript-ocr-batch8",
        "packs": pack_summaries,
        "files": staged_files,
    }
    (stage / "_receipt.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    return receipt


def publish(stage: Path, receipt: dict) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise RuntimeError("HF_TOKEN environment variable is required to publish")
    api = HfApi(token=token)
    ops = [
        CommitOperationAdd(path_in_repo=rel, path_or_fileobj=str(stage / rel))
        for rel in sorted(receipt["files"].keys())
    ]
    commit_msg = (
        "Publish Column-OCR Batch 8 Tier A French-target classical lexica "
        "(Alexandre 1861 grc->fr & Quicherat 1892 la->fr)"
    )
    info = None
    for attempt in range(1, 7):
        try:
            info = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                operations=ops,
                commit_message=commit_msg,
            )
            break
        except Exception as exc:
            msg = str(exc)
            if attempt < 6 and ("412" in msg or "409" in msg or "Precondition" in msg or "conflict" in msg.lower()):
                wait = attempt * 10
                print(f"HF commit conflict (attempt {attempt}/6); retrying in {wait}s: {exc}")
                time.sleep(wait)
                continue
            raise
    assert info is not None
    rev = info.oid
    print(f"Published commit {rev} with {len(ops)} files to {REPO}")

    # Independent read-back SHA-256 verification.
    for rel, expected in sorted(receipt["files"].items()):
        dl = Path(
            hf_hub_download(
                repo_id=REPO,
                repo_type="dataset",
                filename=rel,
                revision=rev,
                token=token,
                force_download=True,
            )
        )
        got_bytes = dl.stat().st_size
        got_sha = sha256_file(dl)
        if got_bytes != expected["bytes"] or got_sha != expected["sha256"]:
            raise AssertionError(
                f"Read-back mismatch for {rel}: got ({got_bytes}, {got_sha}) "
                f"!= expected ({expected['bytes']}, {expected['sha256']})"
            )
    print(f"Verified read-back SHA-256 for all {len(ops)} published files at {rev}")
    receipt["revision"] = rev
    (stage / "_receipt.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    return rev


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--shards-dir", type=Path, required=True)
    ap.add_argument("--stage", type=Path, required=True)
    ap.add_argument("--work", type=Path, required=True)
    ap.add_argument("--build", action="store_true")
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()

    receipt_path = args.stage / "_receipt.json"
    if args.build or not receipt_path.is_file():
        receipt = build(args.shards_dir, args.stage, args.work)
    else:
        receipt = json.loads(receipt_path.read_text(encoding="utf-8"))

    if args.publish:
        publish(args.stage, receipt)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
