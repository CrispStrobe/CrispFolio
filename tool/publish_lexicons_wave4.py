#!/usr/bin/env python3
"""Build, validate, and publish Wave 4 Tier B CAMENA *Thesaurus Eruditionis*
encyclopedic reference packs (CC BY-SA 4.0) to cstr/crispfolio-sources:

- `camena-pena-lobel-1571` (Pena & L'Obel, Stirpium Adversaria Nova, 1571; 1,248 entries)
- `camena-giovio-1596` (Paolo Giovio, Elogia Virorum Illustrium, 1596; 813 entries)
- `camena-lycosthenes-parabolae-1602` (Erasmus / Lycosthenes, Parabolae, 1602; 402 entries)
- `camena-rossi-1645` (Gian Vittorio Rossi, Pinacotheca Imaginum Illustrium, 1645; 306 entries)
- `camena-lonitzer-1551` (Adam Lonitzer, Naturalis Historiae Opus Novum, 1551; 168 entries)
- `camena-cartari-1581` (Vincenzo Cartari, Imagines Deorum, 1581; 58 entries)

Every upstream CAMENA XML and derived TEI P5 XML is checked against its reviewed
SHA-256 before uploading. Publishing uses HF_TOKEN, enforces parent-commit concurrency
safety, refuses to overwrite any existing immutable path with differing bytes, and
reads back every uploaded file at the returned immutable dataset revision.

Usage:
    python3 tool/publish_lexicons_wave4.py --stage build/hf-wave4 --work build --build
    python3 tool/publish_lexicons_wave4.py --stage build/hf-wave4 --publish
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

EXPECTED_CAMENA_WAVE4_TEI = {
    "camena-pena-lobel-1571": (
        1248,
        "bb6b12d46b0359528c492e64084d8e7cb9081a25bfbf9d106cec348f5a8625f5",
    ),
    "camena-giovio-1596": (
        813,
        "5501001b2cf8bdc3dc45b2fe2b4aa303a1f26e9565a6cfb22cdb14a74ddbab13",
    ),
    "camena-lycosthenes-parabolae-1602": (
        402,
        "523707be8cf8027f0028c61494fc775e9bd61e0880aab272abf09fdde9c2ee61",
    ),
    "camena-rossi-1645": (
        306,
        "1477329ababca91f1fa270f723115c1af97c1963c5c821adcdd6d07173b89fa8",
    ),
    "camena-lonitzer-1551": (
        168,
        "d545d8884c31d9ab7fc288aeafa35981ad5c398b32ce1a80886fd4e6cfc512ad",
    ),
    "camena-cartari-1581": (
        58,
        "3b80c28bb8a8ea04801e3c112725cc8b2e57fbbbd6a581dc7bc04530acf0e172",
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
    camena_out = work / "camena-lexicons-wave4"
    camena_packs = work / "camena-packs-wave4"

    run(
        "python3",
        "tool/camena_lexicons.py",
        "--cache",
        camena_cache,
        "--output",
        camena_out,
        "--only",
        *EXPECTED_CAMENA_WAVE4_TEI.keys(),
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

    camena_summary = json.loads((camena_out / "summary.json").read_text(encoding="utf-8"))
    camena_pack_summary = {
        row["id"]: row
        for row in json.loads((camena_packs / "packs_summary.json").read_text(encoding="utf-8"))
    }
    for meta in camena_summary:
        did = meta["id"]
        exp_entries, exp_sha = EXPECTED_CAMENA_WAVE4_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"CAMENA Wave 4 TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(camena_out / did / f"{did}.xml", f"lexicons/b/{did}/{did}.xml")
        add_file(camena_out / did / "metadata.json", f"lexicons/b/{did}/metadata.json")
        add_file(camena_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "camena_wave4_packs": camena_pack_summary,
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
                    "Publish Wave 4: 6 Tier B CAMENA encyclopedic reference packs "
                    "(Pena & L'Obel 1571, Giovio 1596, Lycosthenes Parabolae 1602, "
                    "Rossi 1645, Lonitzer 1551, Cartari 1581)"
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
            print(f"  {rel:50s} | {meta['bytes']:10,d} B | {meta['sha256']}", flush=True)
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-wave4")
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
