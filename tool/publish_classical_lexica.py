#!/usr/bin/env python3
"""Build, verify, and publish Tier A (Forcellini 5-vol A–Z, Steingass 1892,
Payne Smith 1903) and Tier B (Sedra V Syriac) classical lexica with structured
senses to cstr/crispfolio-sources using HF_TOKEN.

Usage:
    python3 tool/publish_classical_lexica.py --stage build/hf-classical --work build/work --build
    python3 tool/publish_classical_lexica.py --stage build/hf-classical --publish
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

FORCELLINI_VOLS = [
    ("forcellini2", "2 Forcellini_djvu.txt"),
    ("forcellini3", "3 Forcellini_djvu.txt"),
    ("forcellini4", "4 Forcellini_djvu.txt"),
    ("5forcellini", "5 Forcellini_djvu.txt"),
    ("forcellini6", "6 Forcellini_djvu.txt"),
]

STEINGASS_SOURCE = (
    "EkdF_persian-english-dictionary-f.-steingass",
    "Persian English Dictionary - F. Steingass_djvu.txt",
    "7442cdb767ce01d912a30995b37e83e13e0550fe171146efb593d37c360ebcd4",
)

PAYNE_SMITH_SOURCE = (
    "ACompendiousSyriacDictionary",
    "ACompendiousSyriacDictionary_djvu.txt",
    "2a0118195364d69cfd7ac45e5e534d41ef9a18cd7e757b623ea3e0e28c5d0204",
)

SEDRA_BASE = "https://sedra.bethmardutho.org/releases/v5.0"
SEDRA_TABLES = (
    "sources",
    "category_types",
    "languages",
    "roots",
    "lexemes",
    "glosses",
    "etymologies",
)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def download(url: str, dest: Path, *, expected_sha256: str | None = None) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.is_file() and dest.stat().st_size > 0:
        if not expected_sha256 or sha256_file(dest) == expected_sha256:
            return dest
    for attempt in range(4):
        try:
            req = urllib.request.Request(
                url, headers={"User-Agent": "CrispFolio-classical-lexica/1.0"}
            )
            with urllib.request.urlopen(req, timeout=180) as resp:
                data = resp.read()
            dest.write_bytes(data)
            if expected_sha256 and sha256_file(dest) != expected_sha256:
                raise ValueError(
                    f"SHA-256 mismatch for {url}: got {sha256_file(dest)}, expected {expected_sha256}"
                )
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
    sedra_dir = tei_work / "sedra"

    # 1. Forcellini De-Vit 5 vols. (A-Z, PDM 1.0)
    forc_files: list[Path] = []
    forc_vols_meta = []
    for item, fname in FORCELLINI_VOLS:
        p = download(ia_download_url(item, fname), raw_dir / "forcellini" / f"{item}.djvu.txt")
        forc_files.append(p)
        forc_vols_meta.append(
            {"item": item, "file": fname, "bytes": p.stat().st_size, "sha256": sha256_file(p)}
        )
    forc_out = tei_work / "forcellini"
    forc_summary = json.loads(
        run_capture(
            "python3",
            "tool/classical_lexica_tei.py",
            "forcellini",
            forc_files[0],
            forc_out,
            "--item-id",
            "forcellini2+3+4+5+6",
            "--extra-inputs",
            *forc_files[1:],
        )
    )
    forc_summary["source_volumes"] = forc_vols_meta
    (forc_out / "metadata.json").write_text(
        json.dumps(forc_summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    # 2. Steingass 1892 (CC0 1.0)
    st_item, st_fname, st_sha = STEINGASS_SOURCE
    st_file = download(
        ia_download_url(st_item, st_fname),
        raw_dir / "steingass" / f"{st_item}.djvu.txt",
        expected_sha256=st_sha,
    )
    st_out = tei_work / "steingass-fa"
    st_summary = json.loads(
        run_capture(
            "python3",
            "tool/classical_lexica_tei.py",
            "steingass-fa",
            st_file,
            st_out,
            "--verify-sha256",
            st_sha,
        )
    )
    (st_out / "metadata.json").write_text(
        json.dumps(st_summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    # 3. Payne Smith 1903 (Public Domain)
    ps_item, ps_fname, ps_sha = PAYNE_SMITH_SOURCE
    ps_file = download(
        ia_download_url(ps_item, ps_fname),
        raw_dir / "payne-smith" / f"{ps_item}.djvu.txt",
        expected_sha256=ps_sha,
    )
    ps_out = tei_work / "payne-smith"
    ps_summary = json.loads(
        run_capture(
            "python3",
            "tool/classical_lexica_tei.py",
            "payne-smith",
            ps_file,
            ps_out,
            "--verify-sha256",
            ps_sha,
        )
    )
    (ps_out / "metadata.json").write_text(
        json.dumps(ps_summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    # 4. Sedra V (Tier B CC BY-NC 4.0)
    sedra_meta = {}
    for tbl in SEDRA_TABLES:
        p = download(f"{SEDRA_BASE}/{tbl}.jsonl.gz", sedra_dir / f"{tbl}.jsonl.gz")
        sedra_meta[tbl] = {"bytes": p.stat().st_size, "sha256": sha256_file(p)}
        time.sleep(0.3)

    # 5. Build and smoke-verify all 4 Dart packs
    run("dart", "run", "tool/classical_lexica_pack.dart", tei_work, packs_dir)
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
        ("forcellini-devit-ocr", "forcellini", forc_out),
        ("steingass-1892-ocr", "steingass-fa", st_out),
        ("payne-smith-1903-ocr", "payne-smith", ps_out),
    ]:
        tei_gz = out_dir / f"{pack_id}.xml.gz"
        jsonl_gz = out_dir / f"{pack_id}-candidates.jsonl.gz"
        compress_deterministic(out_dir / f"{kind}.xml", tei_gz)
        compress_deterministic(out_dir / f"{kind}-ocr-candidates.jsonl", jsonl_gz)
        add_file(tei_gz, f"lexicons/a/{pack_id}/{pack_id}.xml.gz")
        add_file(jsonl_gz, f"lexicons/a/{pack_id}/{pack_id}-candidates.jsonl.gz")
        add_file(out_dir / "metadata.json", f"lexicons/a/{pack_id}/metadata.json")
        add_file(packs_dir / f"{pack_id}.folio.gz", f"packs/{pack_id}.folio.gz")

    sedra_meta_path = tei_work / "sedra_metadata.json"
    sedra_meta_path.write_text(
        json.dumps(
            {
                "id": "sedra-syriac",
                "release": "v5.0",
                "licence": "CC-BY-NC-4.0",
                "tier": "B",
                "source": f"{SEDRA_BASE}/",
                "tables": sedra_meta,
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    add_file(sedra_meta_path, "lexicons/b/sedra-syriac/metadata.json")
    add_file(packs_dir / "sedra-syriac.folio.gz", "packs/sedra-syriac.folio.gz")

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
                    "Publish Tier A Forcellini 5-vol A-Z, Steingass 1892, Payne Smith 1903 "
                    "and Tier B Sedra V lexicons with structured senses"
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
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-classical-lexica")
    ap.add_argument("--work", type=Path, default=ROOT / "build" / "work-classical-lexica")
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
