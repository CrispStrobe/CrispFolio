#!/usr/bin/env python3
"""Build, validate, and publish Wave 2 lexicons to cstr/crispfolio-sources:

- 4 Tier B CAMENA *Thesaurus Eruditionis* reference dictionaries (CC BY-SA 4.0):
  `camena-tixier-1607`, `camena-weinrich-1677`, `camena-koenig-1678`,
  `camena-manutius-adagia-1603`.
- 3 Tier A classical IA OCR candidate dictionaries (PDM 1.0 / Public Domain / CC0 1.0):
  `forcellini-devit-ocr` (complete 5-volume A–Z), `payne-smith-1903-ocr`,
  `steingass-1892-ocr`.

Every upstream input and derived TEI XML is checked against its reviewed SHA-256 before
uploading. Publishing uses HF_TOKEN, enforces parent-commit concurrency safety, refuses to
overwrite any existing immutable path with differing bytes, and reads back every uploaded
file at the returned immutable dataset revision.

Usage:
    python3 tool/publish_lexicons_wave2.py --stage build/hf-wave2 --work build/wave2 --build
    python3 tool/publish_lexicons_wave2.py --stage build/hf-wave2 --publish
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

EXPECTED_CAMENA_WAVE2_TEI = {
    "camena-tixier-1607": (
        3311,
        "4133c18c3f57f6e506930df0e5bb118d74d6540d8498a4114a8489afd867b971",
    ),
    "camena-weinrich-1677": (
        6769,
        "977c38e602d773e4ebddc7c51996a59c23d577480c59d7c1581d10c0b11c7431",
    ),
    "camena-koenig-1678": (
        21349,
        "62e982b73ccf2d329138a58bd0b791f4939b320190c70b5684d46d101cfe4009",
    ),
    "camena-manutius-adagia-1603": (
        4503,
        "64c5a080e3700486cd577fb7842959745e4245a13e6831d8418bede00dd24d20",
    ),
}

EXPECTED_TIER_A_TEI = {
    "forcellini-devit-ocr": (
        32495,
        "27009395056088e58f52616191adacb9d0d37205578d14d7725000c012b511a0",
    ),
    "payne-smith-1903-ocr": (
        12704,
        "bbf77976a5ea9edb2d99afe4fc568ba70d371601dbf9481bffe352b37163177c",
    ),
    "steingass-1892-ocr": (
        27216,
        "cfa4d28c3188fe11371ec3992e2eb111514458c4232eba52a8cc38b6f4cc26ae",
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
    camena_cache = work / "camena-cache"
    camena_out = work / "camena-lexicons-wave2"
    camena_packs = work / "camena-packs-wave2"
    tier_a_raw = work / "tier-a-classical-raw"
    tier_a_out = work / "tier-a-classical"
    tier_a_packs = work / "tier-a-classical-packs"

    run(
        "python3",
        "tool/camena_lexicons.py",
        "--cache",
        camena_cache,
        "--output",
        camena_out,
        "--only",
        *EXPECTED_CAMENA_WAVE2_TEI.keys(),
    )
    run("dart", "run", "tool/camena_lexicon_pack.dart", camena_out, camena_packs)
    run(
        "python3",
        "tool/tier_a_classical_packs.py",
        "--input-dir",
        tier_a_raw,
        "--output-dir",
        tier_a_out,
    )
    run("dart", "run", "tool/tier_a_classical_pack.dart", tier_a_out, tier_a_packs)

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

    # Verify and stage the 4 Tier B CAMENA Wave 2 lexicons + packs
    camena_summary = json.loads((camena_out / "summary.json").read_text(encoding="utf-8"))
    camena_pack_summary = {
        row["id"]: row
        for row in json.loads((camena_packs / "packs_summary.json").read_text(encoding="utf-8"))
    }
    for meta in camena_summary:
        did = meta["id"]
        exp_entries, exp_sha = EXPECTED_CAMENA_WAVE2_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"CAMENA Wave 2 TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(camena_out / did / f"{did}.xml", f"lexicons/b/{did}/{did}.xml")
        add_file(camena_out / did / "metadata.json", f"lexicons/b/{did}/metadata.json")
        add_file(camena_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    # Verify and stage the 3 Tier A classical OCR lexicons + candidate JSONL.gz + packs
    tier_a_summary = json.loads((tier_a_out / "summary.json").read_text(encoding="utf-8"))
    tier_a_pack_summary = {
        row["id"]: row
        for row in json.loads((tier_a_packs / "packs_summary.json").read_text(encoding="utf-8"))
    }
    for meta in tier_a_summary:
        did = meta["id"]
        exp_entries, exp_sha = EXPECTED_TIER_A_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"Tier A TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(tier_a_out / did / f"{did}.xml", f"lexicons/a/{did}/{did}.xml")
        add_file(
            tier_a_out / did / f"{did}-candidates.jsonl.gz",
            f"lexicons/a/{did}/{did}-candidates.jsonl.gz",
        )
        add_file(tier_a_out / did / "metadata.json", f"lexicons/a/{did}/metadata.json")
        add_file(tier_a_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "camena_wave2_packs": camena_pack_summary,
        "tier_a_classical_packs": tier_a_pack_summary,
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
                    "Publish Wave 2: 4 Tier B CAMENA reference lexicons and "
                    "3 Tier A classical OCR packs (Forcellini A-Z, Payne Smith 1903, Steingass 1892)"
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
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-wave2")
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
