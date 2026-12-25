#!/usr/bin/env python3
"""Put finished packs, models and directions for the search by meaning into the
Hugging Face dataset from which all editions of the app download them.

    # Show what would be uploaded:
    python3 tool/publish_assets.py FOLDER
    # Upload it (needs huggingface_hub, and HF_TOKEN or `hf auth login`):
    python3 tool/publish_assets.py FOLDER --upload

FOLDER has `packs/` (from `packages/folio_tools/tool/dictionaries.dart`), `models/`
(from `tool/grecy.sh`) or `meaning/` (from `packages/folio_tools/tool/meanings.dart`).
They are not in the website, because GitHub Pages allows 1 GB for a site and every
deployment uploads all of it again.

Files already there with the same contents are not uploaded again. Everything goes into
one commit, whose id is printed at the end: put it into `CatalogueEntry.ourFiles`
in `packages/folio_import/lib/src/catalogue.dart`. The address names a commit, so that
a change here never changes what an older app downloads.
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import re
import struct
from pathlib import Path

REPO = "cstr/crispfolio-sources"
FOLDERS = ("packs", "models", "meaning")
INDEX = "packs/index.jsonl"
MAGIC = b"FOLIO1\n\n"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def pack_info(path: Path) -> dict[str, object]:
    """What a pack says about itself, from its header."""
    with gzip.open(path) as f:
        if f.read(8) != MAGIC:
            raise ValueError(f"{path.name} is not a pack")
        (length,) = struct.unpack("<I", f.read(4))
        info = json.loads(f.read(length))["info"]
    if f"{info['id']}.folio.gz" != path.name:
        raise ValueError(f"{path.name} holds the pack {info['id']}")
    return info


def index_row(path: Path) -> dict[str, object]:
    """The line of a pack in the index, with its licence and whom to credit."""
    info = pack_info(path)
    row = {
        "path": f"packs/{path.name}",
        **{k: info[k] for k in ("author", "title", "edition") if info.get(k)},
        "licence": info["licence"],
        "credit": info["attribution"],
        "source": [info["source"]],
        "bytes": path.stat().st_size,
        "sha256": sha256_file(path),
    }
    return row


def merged_index(old: str, rows: list[dict[str, object]]) -> str:
    """The index [old] with [rows] in the place of the lines for the same packs."""
    lines = {r["path"]: r for r in map(json.loads, filter(str.strip, old.splitlines()))}
    lines.update({r["path"]: r for r in rows})
    return "".join(json.dumps(lines[p], ensure_ascii=False) + "\n" for p in sorted(lines))


def files_of(folder: Path) -> list[Path]:
    """Only take outputs of the three builders. Never follow staging links."""
    formats = {
        "packs": r".+\.folio\.gz",
        "models": r".+\.(?:whl|zip(?:\.[1-9][0-9]*)?)",
        "meaning": r".+\.meaning",
    }
    files = []
    for name in FOLDERS:
        directory = folder / name
        if directory.is_symlink():
            raise ValueError(f"Staging folder is a symbolic link: {directory}")
        for path in sorted(directory.glob("*")):
            if path.name.startswith(".") or not re.fullmatch(formats[name], path.name):
                continue
            if path.is_symlink():
                raise ValueError(f"Staged file is a symbolic link: {path}")
            if path.is_file():
                files.append(path)
    return files


def upload(folder: Path, files: list[Path], rows: list[dict[str, object]], repo: str) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    api = HfApi(token=os.environ.get("HF_TOKEN"))
    operations = [
        CommitOperationAdd(p.relative_to(folder).as_posix(), str(p))
        for p in files
        if p.relative_to(folder).as_posix() != INDEX
    ]
    head = api.dataset_info(repo).sha
    if rows:
        old = Path(hf_hub_download(repo, INDEX, repo_type="dataset", revision=head))
        text = merged_index(old.read_text(encoding="utf-8"), rows)
        operations.append(CommitOperationAdd(INDEX, text.encode()))
    return api.create_commit(
        repo_id=repo,
        operations=operations,
        repo_type="dataset",
        commit_message=f"{len(files)} finished files for CrispFolio",
        # Somebody else may have changed the index in between.
        parent_commit=head,
    ).oid


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("folder", type=Path)
    parser.add_argument("--repo", default=REPO)
    parser.add_argument("--upload", action="store_true")
    args = parser.parse_args()

    files = files_of(args.folder)
    if not files:
        parser.error(f"nothing in {', '.join(FOLDERS)} of {args.folder}")
    rows = [index_row(p) for p in files if p.parent.name == "packs"]
    for name in FOLDERS:
        sizes = [p.stat().st_size for p in files if p.parent.name == name]
        print(f"{name:8} {len(sizes):4} files {sum(sizes) / 1e6:8.1f} MB")
    if not args.upload:
        print("Nothing uploaded. Add --upload to do so.")
        return 0
    print(f"Commit {upload(args.folder, files, rows, args.repo)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
