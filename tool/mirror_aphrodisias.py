#!/usr/bin/env python3
"""Validate the Inscriptions of Aphrodisias EpiDoc corpus and prepare its mirror.

    ~/miniconda3/bin/python tool/mirror_aphrodisias.py --prepare
    HF_TOKEN=... ~/miniconda3/bin/python tool/mirror_aphrodisias.py --publish

The KCL/Figshare deposit is CC BY 4.0; every original XML file also carries a
CC BY 2.5 notice. The inner ZIP is pinned by size, MD5 (from Figshare) and
SHA-256. All 1,505 EpiDoc files are parsed and audited individually.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import re
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
STAGE = ROOT / "build" / "hf-crispfolio-sources"
SNAPSHOT = ROOT / "tool" / "aphrodisias_works.json"
PUBLISHED = ROOT / "tool" / "aphrodisias_published.json"
OUTER_URL = (
    "https://www.repository.cam.ac.uk/bitstreams/"
    "6941385a-729f-483b-a7ab-ae1363a21779/download"
)
OUTER_NAME = "KCL_011_Inscriptions of Aphrodisias 2007 The EpiDoc files/IAph2007inscriptionsXML.zip"
OUTER_SHA256 = "87de3599fc9b610d3c28f0e1aebbabf5915f9da5c30f1419ebd8d3bafe36f8f5"
INNER_NAME = "IAph2007inscriptionsXML.zip"
INNER_SIZE = 3914394
INNER_MD5 = "e4fbb6faea79a0271715b88b2206b52c"
INNER_SHA256 = "f1172ceccc65875fed5d32e2a4bf61c72b3826d8a178ac79e27fda66e3c53d9c"
SOURCE = "https://doi.org/10.18742/28256156"
LICENCE = "CC-BY-4.0"
CREDIT = (
    "Joyce Reynolds, Charlotte Roueché and Gabriel Bodard, Inscriptions of Aphrodisias "
    "(2007), King's College London; CC BY 4.0 deposit / CC BY 2.5 XML notices"
)


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def download(url: str, dest: Path) -> None:
    request = urllib.request.Request(
        url, headers={"User-Agent": "CrispFolio-mirror/1.0 (Aphrodisias audit)"}
    )
    with urllib.request.urlopen(request, timeout=120) as response, dest.open("wb") as out:
        while chunk := response.read(1 << 20):
            out.write(chunk)


def clean(node: ET.Element) -> str:
    return re.sub(r"\s+", " ", "".join(node.itertext())).strip()


def extract_inner_zip(archive: Path, temp: Path) -> bytes:
    raw = archive.read_bytes()
    if zipfile.is_zipfile(io.BytesIO(raw)):
        outer = zipfile.ZipFile(io.BytesIO(raw))
        names = [n for n in outer.namelist() if n.endswith(INNER_NAME)]
        if names:
            inner = outer.read(names[0])
        else:
            # Already the inner ZIP.
            inner = raw
    else:
        raise SystemExit("source archive is not a ZIP")
    if len(inner) != INNER_SIZE:
        raise SystemExit(f"inner ZIP size mismatch: {len(inner)}")
    if hashlib.md5(inner).hexdigest() != INNER_MD5:
        raise SystemExit("inner ZIP MD5 mismatch")
    if sha256(inner) != INNER_SHA256:
        raise SystemExit("inner ZIP SHA-256 mismatch")
    (temp / INNER_NAME).write_bytes(inner)
    return inner


def inspect_files(inner: bytes) -> tuple[list[dict], dict]:
    files: list[dict] = []
    root = zipfile.ZipFile(io.BytesIO(inner))
    xml_names = sorted(n for n in root.namelist() if n.endswith(".xml"))
    if len(xml_names) != 1505:
        raise SystemExit(f"expected 1505 XML files, found {len(xml_names)}")
    counts = {"by25": 0, "other_by": 0, "missing": 0}
    total_words = 0
    for name in xml_names:
        raw = root.read(name)
        text = raw.decode("utf-8")
        if "creativecommons.org/licenses/by/2.5" in text:
            counts["by25"] += 1
        elif "creativecommons.org/licenses/by" in text:
            counts["other_by"] += 1
        else:
            counts["missing"] += 1
        if counts["missing"] or counts["other_by"]:
            raise SystemExit(f"{name}: unexpected licence notice {counts}")
        doc = ET.fromstring(raw)
        if doc.tag != "TEI.2":
            raise SystemExit(f"{name}: unexpected root {doc.tag}")
        stem = name.removesuffix(".xml")
        if doc.get("id") != stem:
            raise SystemExit(f"{name}: root id {doc.get('id')!r} differs from filename")
        edition = None
        for div in doc.iter("div"):
            if div.get("type") == "edition" and div.get("subtype") in (None, "", "primary"):
                edition = div
                break
        words = len(" ".join(edition.itertext()).split()) if edition is not None else 0
        titles = [
            clean(el)
            for el in doc.findall(".//titleStmt/title")
            if clean(el) and not el.get("type")
        ]
        if not titles:
            titles = [clean(el) for el in doc.findall(".//titleStmt/title") if clean(el)]
        title = titles[0] if titles else stem
        language = edition.get("lang") if edition is not None else None
        if not language:
            lang_node = next(
                (
                    el.get("ident")
                    for el in doc.iter("language")
                    if el.get("id") and el.get("id") in {"grc", "la"}
                ),
                None,
            )
            language = lang_node or "la"
        entries = [e for e in re.fullmatch(r"iAph(\d{2})(\d+)", stem).groups()]  # type: ignore[union-attr]
        ref = f"{int(entries[0])}.{int(entries[1])}"
        files.append(
            {
                "ref": ref,
                "file": name,
                "id": stem,
                "title": title,
                "language": language,
                "words": words,
                "bytes": len(raw),
                "sha256": sha256(raw),
                "licence": "CC-BY-2.5",
            }
        )
        total_words += words
    from collections import Counter

    languages = dict(Counter(f["language"] for f in files))
    summary = {
        "xml_files": len(files),
        "word_count": total_words,
        "licence_notices": {"files_with_CC_BY_2.5": counts["by25"]},
        "languages": languages,
        "files_with_text": sum(1 for f in files if f["words"]),
    }
    return files, summary


def prepare(archive: Path) -> tuple[dict, Path]:
    temp = Path(tempfile.mkdtemp(prefix="aphrodisias-"))
    outer_raw = archive.read_bytes()
    if zipfile.is_zipfile(io.BytesIO(outer_raw)):
        outer = zipfile.ZipFile(io.BytesIO(outer_raw))
        if any(n.endswith(INNER_NAME) for n in outer.namelist()):
            pass
    inner = extract_inner_zip(archive, temp)
    files, summary = inspect_files(inner)
    snapshot = {
        "source": SOURCE,
        "repository": "https://www.repository.cam.ac.uk/handle/1810/383205",
        "licence": LICENCE,
        "checked": "2026-12-31",
        "archive": {
            "name": INNER_NAME,
            "bytes": len(inner),
            "md5": INNER_MD5,
            "sha256": INNER_SHA256,
        },
        "summary": summary,
        "works": [
            {
                "id": "inscriptions",
                "author": "Reynolds, Roueché and Bodard",
                "title": "Inscriptions of Aphrodisias (IAph2007)",
                "edition": (
                    "EpiDoc XML corpus · 1,505 inscriptions, Greek and Latin · "
                    "edited by Joyce Reynolds, Charlotte Roueché and Gabriel Bodard"
                ),
                "language": "grc",
                "bytes": len(inner),
                "words": summary["word_count"],
                "licence": LICENCE,
                "credit": CREDIT,
            }
        ],
        "inscriptions": files,
    }
    SNAPSHOT.write_text(json.dumps(snapshot, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    stage_dir = STAGE / "aphrodisias"
    stage_dir.mkdir(parents=True, exist_ok=True)
    staged_zip = stage_dir / INNER_NAME
    staged_zip.write_bytes(inner)
    audit = STAGE / "audit"
    audit.mkdir(parents=True, exist_ok=True)
    audit_path = audit / "aphrodisias_works.json"
    audit_path.write_text(json.dumps(snapshot, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(
        f"validated {len(files)} inscriptions, {summary['word_count']:,} edition words, "
        f"{summary['languages']}; staged {staged_zip} ({len(inner)} bytes)"
    )
    return snapshot, staged_zip


def publish(staged_zip: Path) -> None:
    from huggingface_hub import CommitOperationAdd, HfApi

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is required for --publish")
    api = HfApi(token=token)
    repo = "cstr/crispfolio-sources"
    info = api.dataset_info(repo)
    parent = info.sha
    audit = STAGE / "audit" / "aphrodisias_works.json"
    operations = [
        CommitOperationAdd(path_in_repo="aphrodisias/IAph2007inscriptionsXML.zip", path_or_fileobj=str(staged_zip)),
        CommitOperationAdd(path_in_repo="audit/aphrodisias_works.json", path_or_fileobj=str(audit)),
    ]
    commit = api.create_commit(
        repo_id=repo,
        repo_type="dataset",
        operations=operations,
        commit_message="Add Inscriptions of Aphrodisias 2007 EpiDoc corpus (CC BY)",
        parent_commit=parent,
    )
    revision = getattr(commit, "oid", None) or getattr(commit, "commit_sha")
    record = {
        "revision": revision,
        "parent": parent,
        "files": [
            {
                "path": "aphrodisias/IAph2007inscriptionsXML.zip",
                "bytes": staged_zip.stat().st_size,
                "sha256": sha256(staged_zip.read_bytes()),
            },
            {
                "path": "audit/aphrodisias_works.json",
                "bytes": audit.stat().st_size,
                "sha256": sha256(audit.read_bytes()),
            },
        ],
    }
    PUBLISHED.write_text(json.dumps(record, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"published {commit.commit_id} (parent {parent})")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, help="outer or inner Aphrodisias ZIP")
    parser.add_argument("--prepare", action="store_true")
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    if not args.prepare and not args.publish:
        args.prepare = True
    archive = args.archive
    if archive is None:
        temp = Path(tempfile.mkdtemp(prefix="aphrodisias-download-"))
        archive = temp / "deposit.zip"
        download(OUTER_URL, archive)
        if sha256(archive.read_bytes()) != OUTER_SHA256:
            raise SystemExit("Cambridge deposit outer ZIP SHA-256 mismatch")
    snapshot, staged_zip = prepare(archive)
    if args.publish:
        publish(staged_zip)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
