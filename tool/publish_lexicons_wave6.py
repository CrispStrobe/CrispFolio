#!/usr/bin/env python3
"""Build, validate, and publish Wave 6 Tier B CAMENA *Thesaurus Eruditionis*
glossary, legal, and natural-science encyclopedia packs (CC BY-SA 4.0) to
cstr/crispfolio-sources:

- `camena-junius-appendix-1606` (Junius, Nomenclator Greek–Latin Appendix, 1606; 2,297 entries)
- `camena-kahl-appendix-1612` (Kahl, Formulae Antiquae & De Verbis Feudalibus, 1612; 459 entries)
- `camena-jonston-1650` (Jonston, Historia Naturalis, 5 vols., 1650–1653; 746 entries)
- `camena-sj-privilegia-1615` (Compendium Privilegiorum Societatis Iesu, 1615; 119 entries)
- `camena-bartholin-1660` (Thomas Bartholin, Anatomia Reformata, 1660; 177 entries)
- `camena-pexenfelder-apparatus-1670` (Pexenfelder, Apparatus Eruditionis, 1670; 101 entries)
- `camena-zwinger-1724` (Theodor Zwinger, Compendium Medicinae Universae, 1724; 98 entries)

Every upstream CAMENA XML and derived TEI P5 XML is checked against its reviewed
SHA-256 before uploading. Publishing uses HF_TOKEN, enforces parent-commit concurrency
safety, refuses to overwrite any existing immutable path with differing bytes, and
reads back every uploaded file at the returned immutable dataset revision.

Usage:
    python3 tool/publish_lexicons_wave6.py --stage build/hf-wave6 --work build --build
    python3 tool/publish_lexicons_wave6.py --stage build/hf-wave6 --publish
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

EXPECTED_CAMENA_WAVE6_TEI = {
    "camena-junius-appendix-1606": (
        2297,
        "93797dad08102a37bd1236e3b904bf0621a24446ac960ee92c774e3bab4ad778",
    ),
    "camena-kahl-appendix-1612": (
        459,
        "dd3d98181515c66e01b19817004a4819a052ec2c62434d71598febf4b3abda83",
    ),
    "camena-jonston-1650": (
        746,
        "0c89495d9e39876af53bca2e32de773fa49ad257bc782d7f171fd0c12c6662c4",
    ),
    "camena-sj-privilegia-1615": (
        119,
        "98ff95d9904ccff406f1522570fb76907f4ba527988d479686a40749304677e2",
    ),
    "camena-bartholin-1660": (
        177,
        "3adea02f6aeb09e0e91c5e9c2bb25ac4f8818dc418bd1cdcffd121bd78434884",
    ),
    "camena-pexenfelder-apparatus-1670": (
        101,
        "b6266b048aafb4c61939308ee820fdf4cf4875a05b09bc020c85c40fcbe3667c",
    ),
    "camena-zwinger-1724": (
        98,
        "6d125ac13999c1b6480d62ac7ef4f7adad6ca15a644227944be90c1415622c0f",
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
    camena_out = work / "camena-lexicons-wave6"
    camena_packs = work / "camena-packs-wave6"

    run(
        "python3",
        "tool/camena_lexicons.py",
        "--cache",
        camena_cache,
        "--output",
        camena_out,
        "--only",
        *EXPECTED_CAMENA_WAVE6_TEI.keys(),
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
        exp_entries, exp_sha = EXPECTED_CAMENA_WAVE6_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"CAMENA Wave 6 TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(camena_out / did / f"{did}.xml", f"lexicons/b/{did}/{did}.xml")
        add_file(camena_out / did / "metadata.json", f"lexicons/b/{did}/metadata.json")
        add_file(camena_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "camena_wave6_packs": camena_pack_summary,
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
                    "Publish Wave 6: 7 Tier B CAMENA glossary, legal & natural-science packs "
                    "(Junius Appendix 1606, Kahl Appendix 1612, Jonston 1650-1653, SJ Privilegia 1615, "
                    "Bartholin 1660, Pexenfelder Apparatus 1670, Zwinger 1724)"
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
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-wave6")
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
