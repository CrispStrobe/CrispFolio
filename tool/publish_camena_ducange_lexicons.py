#!/usr/bin/env python3
"""Build, validate, and publish Tier B CAMENA Thesaurus lexicons (+ optional Schott XML)
and Tier A Du Cange Venice 1736–1740 PDM 1.0 OCR candidates to cstr/crispfolio-sources.

Every upstream input and derived TEI XML is checked against its reviewed SHA-256 before
uploading. Publishing uses HF_TOKEN, enforces parent-commit concurrency safety, refuses to
overwrite any existing immutable path with differing bytes, and reads back every uploaded
file at the returned immutable dataset revision.

Usage:
    python3 tool/publish_camena_ducange_lexicons.py --stage build/hf-camena-ducange --build
    python3 tool/publish_camena_ducange_lexicons.py --stage build/hf-camena-ducange --publish
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import shutil
import subprocess
import urllib.request
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
REPO = "cstr/crispfolio-sources"

# Expected reviewed TEI SHA-256 digests and article counts (verified locally 2027-01-01).
EXPECTED_CAMENA_TEI = {
    "camena-gesner-1749": (56650, "f428589b768a83bc3c83797d235522f868e3ea71ed0562a68a398df692cc5fad"),
    "camena-nolte-1744": (7440, "5c7165639e98afacae99e54b70b13743c429f5b751258f03ec4903d18b0853f2"),
    "camena-junius-1606": (12009, "10ee322c3acc1fa6376ad14416f9010ba3dee020c35b55183d489cde2cf283f5"),
    "camena-dausque-1677": (3500, "1c88e58b0a821d62e3686d87491c3624608b38aa8110c415015cfa69d3b56220"),
    "camena-hackspan-1664": (744, "e429c7c27c5a69653a371e32d3dd3ccdc19e3bc06601d50d04579310c3c5740a"),
    "camena-kahl-1612": (25856, "4d000044ac7861fd7d84b75880549e23716530f36bff9d75b9736ebdf90a25f5"),
    "camena-hofmann-nomenclator-1698": (18148, "54858e4b4a45bd263eab7f2533e5a54cd84afedb02682b268b4a9baebf8745ab"),
    "camena-ducange-1710": (21416, "ad4fd2ab7f8a72c17ef6b0891554329216f321b2bffc42033c42cb982ce77d43"),
}
EXPECTED_DUCANGE_TEI = (
    19429,
    "56eb5b90ef7b00388d9e6f6d156aa4e6bb9995e57ede9d0d87a968a50ea304e4",
)
SCHOTT_URL = "https://mateo.uni-mannheim.de/camenaref/schott/schott1/Schott_cursus_mathematicus_1.xml"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def run(*args: str | Path) -> None:
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)


def try_fetch_schott(dest: Path) -> dict | None:
    """Best-effort fetch of Gaspar Schott Cursus Mathematicus TEI P4 XML (CC BY-SA)."""
    try:
        req = urllib.request.Request(SCHOTT_URL, headers={"User-Agent": "CrispFolio-camena/1.0"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw = resp.read()
        root = ET.fromstring(raw)
        if root.tag != "TEI.2":
            print(f"Skipping Schott: unexpected XML root {root.tag!r}")
            return None
        text_el = root.find(".//text")
        words = len(" ".join(text_el.itertext()).split()) if text_el is not None else 0
        if words < 300:
            print(f"Skipping Schott: too few words ({words})")
            return None
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
        info = {
            "path": "camena/thesaurus/Schott_cursus_mathematicus_1.xml",
            "source_url": SCHOTT_URL,
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
            "words": words,
            "licence": "CC-BY-SA-4.0",
        }
        print(f"Fetched Schott XML: {words:,} words, {len(raw):,} bytes, sha256={info['sha256'][:12]}")
        return info
    except Exception as exc:
        print(f"Schott XML skipped (MATEO unreachable): {exc}")
        return None


def build(stage: Path, work: Path, include_schott: bool) -> dict:
    camena_cache = work / "camena-cache"
    camena_out = work / "camena-lexicons"
    camena_packs = work / "camena-packs"
    dc_raw = work / "ducange-1736-raw"
    dc_out = work / "ducange-1736"

    run(
        "python3",
        "tool/camena_lexicons.py",
        "--cache",
        camena_cache,
        "--output",
        camena_out,
        "--only",
        *EXPECTED_CAMENA_TEI.keys(),
    )
    run("dart", "run", "tool/camena_lexicon_pack.dart", camena_out, camena_packs)
    run("python3", "tool/ducange_1736.py", "--input-dir", dc_raw, "--output-dir", dc_out)
    run(
        "dart",
        "run",
        "tool/ducange_1736_pack.dart",
        dc_out,
        dc_out / "ducange-1736-ocr.folio.gz",
    )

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

    # Verify and stage all 8 Tier B CAMENA lexicons + packs
    camena_summary = json.loads((camena_out / "summary.json").read_text(encoding="utf-8"))
    camena_pack_summary = {
        row["id"]: row
        for row in json.loads((camena_packs / "packs_summary.json").read_text(encoding="utf-8"))
    }
    for meta in camena_summary:
        did = meta["id"]
        exp_entries, exp_sha = EXPECTED_CAMENA_TEI[did]
        if meta["entries"] != exp_entries or meta["tei_sha256"] != exp_sha:
            raise ValueError(
                f"CAMENA TEI mismatch for {did}: got {meta['entries']} / {meta['tei_sha256']}, "
                f"expected {exp_entries} / {exp_sha}"
            )
        add_file(camena_out / did / f"{did}.xml", f"lexicons/b/{did}/{did}.xml")
        add_file(camena_out / did / "metadata.json", f"lexicons/b/{did}/metadata.json")
        add_file(camena_packs / f"{did}.folio.gz", f"packs/{did}.folio.gz")

    # Verify and stage Tier A Du Cange 1736-1740 OCR TEI + compressed candidates + pack
    dc_meta = json.loads((dc_out / "metadata.json").read_text(encoding="utf-8"))
    dc_pack_meta = json.loads((dc_out / "pack_summary.json").read_text(encoding="utf-8"))
    if dc_meta["entries"] != EXPECTED_DUCANGE_TEI[0] or dc_meta["tei_sha256"] != EXPECTED_DUCANGE_TEI[1]:
        raise ValueError(
            f"Du Cange 1736 TEI mismatch: got {dc_meta['entries']} / {dc_meta['tei_sha256']}, "
            f"expected {EXPECTED_DUCANGE_TEI}"
        )
    add_file(dc_out / "ducange-1736-ocr.xml", "lexicons/a/ducange-1736-ocr/ducange-1736-ocr.xml")
    # Compress candidate JSONL deterministically (mtime=0) to save repo space while preserving all rows
    jsonl_gz = dc_out / "ducange-1736-candidates.jsonl.gz"
    with (dc_out / "ducange-1736-candidates.jsonl").open("rb") as src_f, jsonl_gz.open("wb") as raw_out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, compresslevel=9, mtime=0) as gz:
            shutil.copyfileobj(src_f, gz)
    add_file(jsonl_gz, "lexicons/a/ducange-1736-ocr/ducange-1736-candidates.jsonl.gz")
    add_file(dc_out / "metadata.json", "lexicons/a/ducange-1736-ocr/metadata.json")
    add_file(dc_out / "ducange-1736-ocr.folio.gz", "packs/ducange-1736-ocr.folio.gz")

    schott_info = None
    if include_schott:
        schott_tmp = work / "Schott_cursus_mathematicus_1.xml"
        schott_info = try_fetch_schott(schott_tmp)
        if schott_info is not None:
            add_file(schott_tmp, schott_info["path"])

    receipt = {
        "checked": "2027-01-01",
        "repo": REPO,
        "camena_packs": camena_pack_summary,
        "ducange_1736_pack": dc_pack_meta,
        "schott": schott_info,
        "files": staged_files,
    }
    (stage / "_receipt.json").write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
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
                    "Publish 8 Tier B CAMENA Thesaurus lexicons and Tier A Du Cange 1736-1740 OCR pack"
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
        if rel.startswith("packs/") or rel.startswith("camena/"):
            print(f"  {rel:52s} | {meta['bytes']:10,d} B | {meta['sha256']}", flush=True)
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--stage", type=Path, default=ROOT / "build" / "hf-camena-ducange")
    ap.add_argument("--work", type=Path, default=ROOT / "build")
    ap.add_argument("--build", action="store_true")
    ap.add_argument("--publish", action="store_true")
    ap.add_argument("--include-schott", action="store_true")
    args = ap.parse_args()
    if not args.build and not args.publish:
        ap.error("Specify --build and/or --publish")
    if args.build:
        build(args.stage, args.work, include_schott=args.include_schott)
    if args.publish:
        publish(args.stage)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
