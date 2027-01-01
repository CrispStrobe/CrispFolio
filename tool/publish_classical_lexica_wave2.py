#!/usr/bin/env python3
"""Build, verify, and publish Wave 2 Tier A classical lexica with structured
senses to cstr/crispfolio-sources using HF_TOKEN:
- smith-hall-1871-ocr  (en->la, NOT_IN_COPYRIGHT, 1,044 pp.)
- steingass-1884-ocr   (ar->en, PDM 1.0)
- kazimirski-1860-ocr  (ar->fr, NOT_IN_COPYRIGHT, 2 vols.)

Usage:
    python3 tool/publish_classical_lexica_wave2.py --stage build/hf-wave2 --work build/work-wave2 --build
    python3 tool/publish_classical_lexica_wave2.py --stage build/hf-wave2 --publish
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
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "cstr/crispfolio-sources"

SMITH_HALL_SOURCE = (
    "copiouscriticale00smit",
    "copiouscriticale00smit_djvu.txt",
)

STEINGASS_AR_SOURCE = (
    "steingass-the-students-arabic-english-dictionary",
    "Steingass, The Student's Arabic-English Dictionary (1884)_djvu.txt",
)

KAZIMIRSKI_VOLS = [
    ("dictionnairearab01bibeuoft", "dictionnairearab01bibeuoft_djvu.txt"),
    ("dictionnairearab02bibeuoft", "dictionnairearab02bibeuoft_djvu.txt"),
]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def download(url: str, dest: Path) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.is_file() and dest.stat().st_size > 0:
        return dest
    for attempt in range(4):
        try:
            req = urllib.request.Request(
                url, headers={"User-Agent": "CrispFolio-classical-lexica-wave2/1.0"}
            )
            with urllib.request.urlopen(req, timeout=180) as resp:
                data = resp.read()
            dest.write_bytes(data)
            return dest
        except Exception as exc:
            if attempt == 3:
                raise
            print(f"Retrying {url} after error ({exc})...", flush=True)
            time.sleep(2 * (attempt + 1))
    return dest


def ia_download_url(item: str, filename: str) -> str:
    return f"https://archive.org/download/{item}/{urllib.parse.quote(filename)}"


def run_capture(*args: str | Path) -> str:
    res = subprocess.run(
        [str(a) for a in args],
        cwd=ROOT,
        check=True,
        capture_output=True,
        text=True,
    )
    return res.stdout


def run(*args: str | Path) -> None:
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)


def compress_deterministic(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    with src.open("rb") as fin, dst.open("wb") as raw_out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, compresslevel=9, mtime=0) as gz:
            shutil.copyfileobj(fin, gz)


def build(stage: Path, work: Path) -> dict:
    raw_dir = work / "raw"
    tei_work = work / "tei"
    packs_dir = work / "packs"

    # 1. Smith & Hall 1871 (en->la, NOT_IN_COPYRIGHT)
    sh_item, sh_fname = SMITH_HALL_SOURCE
    sh_file = download(
        ia_download_url(sh_item, sh_fname),
        raw_dir / "smith-hall" / f"{sh_item}.djvu.txt",
    )
    sh_out = tei_work / "smith-hall"
    sh_summary = json.loads(
        run_capture("python3", "tool/classical_lexica_tei.py", "smith-hall", sh_file, sh_out)
    )
    (sh_out / "metadata.json").write_text(
        json.dumps(sh_summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    # 2. Steingass 1884 Student's Arabic-English Dictionary (ar->en, PDM 1.0)
    sa_item, sa_fname = STEINGASS_AR_SOURCE
    sa_file = download(
        ia_download_url(sa_item, sa_fname),
        raw_dir / "steingass-ar" / f"{sa_item}.djvu.txt",
    )
    sa_out = tei_work / "steingass-ar"
    sa_summary = json.loads(
        run_capture("python3", "tool/classical_lexica_tei.py", "steingass-ar", sa_file, sa_out)
    )
    (sa_out / "metadata.json").write_text(
        json.dumps(sa_summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    # 3. Kazimirski 1860 (ar->fr, complete 2 vols., NOT_IN_COPYRIGHT)
    kz_files: list[Path] = []
    kz_vols_meta = []
    for item, fname in KAZIMIRSKI_VOLS:
        p = download(ia_download_url(item, fname), raw_dir / "kazimirski" / f"{item}.djvu.txt")
        kz_files.append(p)
        kz_vols_meta.append(
            {"item": item, "file": fname, "bytes": p.stat().st_size, "sha256": sha256_file(p)}
        )
    kz_out = tei_work / "kazimirski"
    kz_summary = json.loads(
        run_capture(
            "python3",
            "tool/classical_lexica_tei.py",
            "kazimirski",
            kz_files[0],
            kz_out,
            "--item-id",
            "dictionnairearab01bibeuoft+02",
            "--extra-inputs",
            *kz_files[1:],
        )
    )
    kz_summary["source_volumes"] = kz_vols_meta
    (kz_out / "metadata.json").write_text(
        json.dumps(kz_summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    # 4. Build and smoke-verify all 3 Dart packs (lemma + reverse sense search)
    run("dart", "run", "tool/classical_lexica_wave2_pack.dart", tei_work, packs_dir)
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

    for pack_id, kind, out_dir in [
        ("smith-hall-1871-ocr", "smith-hall", sh_out),
        ("steingass-1884-ocr", "steingass-ar", sa_out),
        ("kazimirski-1860-ocr", "kazimirski", kz_out),
    ]:
        tei_gz = out_dir / f"{pack_id}.xml.gz"
        jsonl_gz = out_dir / f"{pack_id}-candidates.jsonl.gz"
        compress_deterministic(out_dir / f"{kind}.xml", tei_gz)
        compress_deterministic(out_dir / f"{kind}-ocr-candidates.jsonl", jsonl_gz)
        add_file(tei_gz, f"lexicons/a/{pack_id}/{pack_id}.xml.gz")
        add_file(jsonl_gz, f"lexicons/a/{pack_id}/{pack_id}-candidates.jsonl.gz")
        add_file(out_dir / "metadata.json", f"lexicons/a/{pack_id}/metadata.json")
        add_file(packs_dir / f"{pack_id}.folio.gz", f"packs/{pack_id}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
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
    for attempt in range(4):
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
                    "Publish Tier A Wave 2 lexicons: Smith & Hall 1871 (en-la), "
                    "Steingass 1884 (ar-en), Kazimirski 1860 2-vol (ar-fr)"
                ),
            ).oid
            break
        except HfHubHTTPError as exc:
            if attempt == 3 or exc.response is None or exc.response.status_code not in (409, 412):
                raise
            print("Dataset changed concurrently; rechecking parent and retrying...", flush=True)

    for rel, meta in sorted(receipt["files"].items()):
        got = remote_sha(rel, revision)
        if got != meta["sha256"]:
            raise ValueError(f"Remote read-back mismatch for {rel}: {got} != {meta['sha256']}")

    receipt["revision"] = revision
    receipt_path.write_text(
        json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"VERIFIED_REVISION={revision}", flush=True)
    print(
        f"Verified {len(files)} files at https://huggingface.co/datasets/{REPO}/tree/{revision}",
        flush=True,
    )
    for rel, meta in sorted(receipt["files"].items()):
        if rel.startswith("packs/"):
            print(f"  {rel:44s} | {meta['bytes']:10,d} B | {meta['sha256']}", flush=True)
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-classical-wave2")
    ap.add_argument("--work", type=Path, default=ROOT / "build" / "work-classical-wave2")
    ap.add_argument("--build", action="store_true")
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()
    if not args.build and not args.publish:
        ap.error("Specify --build and/or --publish")
    if args.build:
        build(args.stage, args.work)
    if args.publish:
        publish(args.stage)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
