#!/usr/bin/env python3
"""Build, validate, and publish Wave 5 Tier B CAMENA *Thesaurus Eruditionis*
reference packs (CC BY-SA 4.0) to cstr/crispfolio-sources:

- `camena-dupuy-1634` (Jacques Dupuy, Nominum Propriorum Index, 1634; 17,886 entries)
- `camena-pexenfelder-juridica-1704` (Michael Pexenfelder, Juridica Vocabula, 1704; 1,118 entries)
- `camena-pexenfelder-de-la-1704` (Michael Pexenfelder, Index Germanico-Latinus, 1704; 3,686 entries)
- `camena-lauterbach-compendium` (Wolfgang Adam Lauterbach, Compendium Juris, c. 1697; 370 entries)
- `camena-lotichius-1625` (Johann Peter Lotichius, Bibliotheca Poetica, 1625–1628; 202 entries)
- `camena-beze-1580` (Théodore de Bèze, Icones & Emblemata, 1580; 130 entries)
- `camena-reusner-1719` (Nicolaus Reusner, Icones Virorum Literis Illustrium, 1719; 90 entries)

Every upstream CAMENA XML and derived TEI P5 XML is checked against its reviewed
SHA-256 before uploading. Publishing uses HF_TOKEN, enforces parent-commit concurrency
safety, refuses to overwrite any existing immutable path with differing bytes, and
reads back every uploaded file at the returned immutable dataset revision.

Usage:
    python3 tool/publish_lexicons_wave5.py --stage build/hf-wave5 --work build --build
    python3 tool/publish_lexicons_wave5.py --stage build/hf-wave5 --publish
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

EXPECTED_CAMENA_WAVE5_TEI = {
    "camena-dupuy-1634": (
        17886,
        "55f8ec13696ba458f469361c2bc6b950c3689f6d84e10f04e2a27cdbbb18cf30",
    ),
    "camena-pexenfelder-juridica-1704": (
        1118,
        "d9ed9eeff9e7d891ef73341bcdae04bdd6075e292f27d34d6b6d72406f59d44a",
    ),
    "camena-pexenfelder-de-la-1704": (
        3686,
        "72a015e7c0bc030e7b8041f33fc3b9ce195912e9655fc737bd1be185363f9701",
    ),
    "camena-lauterbach-compendium": (
        370,
        "5f7316f7281fe56f9fc8227a83eb204e6867002dc5c45aaa1561e3af1b68f3ad",
    ),
    "camena-lotichius-1625": (
        202,
        "1e87d48f1847521b338e8b1cb9fb09d99959d4a78aa2e7dfec86981494e0180b",
    ),
    "camena-beze-1580": (
        130,
        "e71ddc65e3950dcd8dd1196178740a0d884992bbbd9ba5626476faac57b1dbdd",
    ),
    "camena-reusner-1719": (
        90,
        "e74f65510572762d4b0cebf3224a0993a1c566c210097f5d431b7a60934f3940",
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
    camena_out = work / "camena-lexicons-wave5"
    camena_packs = work / "camena-packs-wave5"

    run(
        "python3",
        "tool/camena_lexicons.py",
        "--cache",
        camena_cache,
        "--output",
        camena_out,
        "--only",
        *EXPECTED_CAMENA_WAVE5_TEI.keys(),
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
        exp_entries, exp_sha = EXPECTED_CAMENA_WAVE5_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"CAMENA Wave 5 TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(camena_out / did / f"{did}.xml", f"lexicons/b/{did}/{did}.xml")
        add_file(camena_out / did / "metadata.json", f"lexicons/b/{did}/metadata.json")
        add_file(camena_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "camena_wave5_packs": camena_pack_summary,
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
                    "Publish Wave 5: 7 Tier B CAMENA reference & glossary packs "
                    "(Dupuy 1634, Pexenfelder Juridica & Germanico-Latinus 1704, "
                    "Lauterbach c. 1697, Lotichius 1625-1628, Beze 1580, Reusner 1719)"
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
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-wave5")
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
