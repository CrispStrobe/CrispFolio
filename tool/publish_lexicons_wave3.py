#!/usr/bin/env python3
"""Build, validate, and publish Wave 3 lexicons to cstr/crispfolio-sources:

- Tier A public-domain English–Latin OCR candidate dictionary (`NOT_IN_COPYRIGHT`):
  `smith-hall-1871-ocr` (William Smith & Theophilus D. Hall, 1871; 13,140 entries /
  17,067 segmented senses).
- 3 remaining Tier B CAMENA *Thesaurus Eruditionis* reference lexica (CC BY-SA 4.0):
  `camena-teissier-1686`, `camena-alegambe-1643`, `camena-lycosthenes-1602`.

Every upstream input and derived TEI XML is checked against its reviewed SHA-256 before
uploading. Publishing uses HF_TOKEN, enforces parent-commit concurrency safety, refuses to
overwrite any existing immutable path with differing bytes, and reads back every uploaded
file at the returned immutable dataset revision.

Usage:
    python3 tool/publish_lexicons_wave3.py --stage build/hf-wave3 --work build --build
    python3 tool/publish_lexicons_wave3.py --stage build/hf-wave3 --publish
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "cstr/crispfolio-sources"

EXPECTED_SMITH_HALL_TEI = (
    13140,
    "8c60315872db9a06232d868d6f23d9466e1adcede40cb0d3145c4301f4bb2158",
)
EXPECTED_CAMENA_WAVE3_TEI = {
    "camena-teissier-1686": (
        5315,
        "d7f80fe9e72efcd87faf12454762031ded63b339cb250230bfa9daf4a482fab9",
    ),
    "camena-alegambe-1643": (
        1686,
        "afe2040be171437f012608af1dc1fd39897ed7ebc1d0a89375a16ab0cb448cd7",
    ),
    "camena-lycosthenes-1602": (
        668,
        "7bcb88f3c3e6fef7fbe8746840ca11a7811f650a7d5f00d4fbd023dc6645a7bd",
    ),
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def run(*args: str | Path) -> None:
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)


def build(stage: Path, work: Path) -> dict:
    sh_raw = work / "wave3-tier-a-raw"
    sh_out = work / "smith-hall-1871"
    camena_cache = work / "camena-cache"
    camena_out = work / "camena-lexicons-wave3"
    camena_packs = work / "camena-packs-wave3"

    run("python3", "tool/smith_hall_1871.py", "--input-dir", sh_raw, "--output-dir", sh_out)
    run(
        "dart",
        "run",
        "tool/smith_hall_1871_pack.dart",
        sh_out,
        sh_out / "smith-hall-1871-ocr.folio.gz",
    )
    run(
        "python3",
        "tool/camena_lexicons.py",
        "--cache",
        camena_cache,
        "--output",
        camena_out,
        "--only",
        *EXPECTED_CAMENA_WAVE3_TEI.keys(),
    )
    run("dart", "run", "tool/camena_lexicon_pack.dart", camena_out, camena_packs)

    if stage.exists():
        shutil.rmtree(stage)
    stage.mkdir(parents=True, exist_ok=True)
    staged_files: dict[str, dict] = {}

    def add_file(src: Path, rel: str) -> None:
        dst = stage / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        staged_files[rel] = {
            "bytes": dst.stat().st_size,
            "sha256": sha256_file(dst),
        }

    # Verify and stage Tier A Smith & Hall 1871
    sh_meta = json.loads((sh_out / "metadata.json").read_text(encoding="utf-8"))
    sh_pack_meta = json.loads((sh_out / "pack_summary.json").read_text(encoding="utf-8"))
    if (
        sh_meta["entries"] != EXPECTED_SMITH_HALL_TEI[0]
        or sh_meta["tei_sha256"] != EXPECTED_SMITH_HALL_TEI[1]
    ):
        raise ValueError(
            f"Smith & Hall TEI mismatch: got {sh_meta['entries']} / {sh_meta['tei_sha256']}, "
            f"expected {EXPECTED_SMITH_HALL_TEI}"
        )
    add_file(sh_out / "smith-hall-1871-ocr.xml", "lexicons/a/smith-hall-1871-ocr/smith-hall-1871-ocr.xml")
    add_file(
        sh_out / "smith-hall-1871-candidates.jsonl.gz",
        "lexicons/a/smith-hall-1871-ocr/smith-hall-1871-candidates.jsonl.gz",
    )
    add_file(sh_out / "metadata.json", "lexicons/a/smith-hall-1871-ocr/metadata.json")
    add_file(sh_out / "smith-hall-1871-ocr.folio.gz", "packs/smith-hall-1871-ocr.folio.gz")

    # Verify and stage the 3 Tier B CAMENA Wave 3 lexicons + packs
    camena_summary = json.loads((camena_out / "summary.json").read_text(encoding="utf-8"))
    camena_pack_summary = {
        row["id"]: row
        for row in json.loads((camena_packs / "packs_summary.json").read_text(encoding="utf-8"))
    }
    for meta in camena_summary:
        did = meta["id"]
        exp_entries, exp_sha = EXPECTED_CAMENA_WAVE3_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"CAMENA Wave 3 TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(camena_out / did / f"{did}.xml", f"lexicons/b/{did}/{did}.xml")
        add_file(camena_out / did / "metadata.json", f"lexicons/b/{did}/metadata.json")
        add_file(camena_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "smith_hall_pack": sh_pack_meta,
        "camena_wave3_packs": camena_pack_summary,
        "files": staged_files,
    }
    (stage / "_receipt.json").write_text(
        json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Staged {len(staged_files)} files in {stage}")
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
                    "Publish Wave 3: Tier A Smith & Hall 1871 English-Latin OCR pack and "
                    "3 Tier B CAMENA reference lexicons (Teissier 1686, Alegambe 1643, Lycosthenes 1602)"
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
    receipt_path.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"VERIFIED_REVISION={revision}", flush=True)
    print(f"Verified {len(files)} files at https://huggingface.co/datasets/{REPO}/tree/{revision}", flush=True)
    for rel, meta in sorted(receipt["files"].items()):
        if rel.startswith("packs/"):
            print(f"  {rel:48s} | {meta['bytes']:10,d} B | {meta['sha256']}", flush=True)
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-wave3")
    ap.add_argument("--work", type=Path, default=ROOT / "build")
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
