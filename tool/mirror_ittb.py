#!/usr/bin/env python3
"""Mirror the pinned Index Thomisticus Treebank release into the HF mirror tree.

    python3 tool/mirror_ittb.py [--snapshot tool/ittb_works.json]

Every file is downloaded from the pinned Universal Dependencies commit,
checked against the snapshot's exact byte count and SHA-256, and copied into
build/hf-crispfolio-sources under its catalog mirror path. The snapshot is
augmented with catalog identifiers and mirror paths so publish_hf_update.py can
publish the files with full provenance.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STAGE = ROOT / "build" / "hf-crispfolio-sources"
COMMIT = "99da4cee13efb6fc52ae5f97257af5ddcda7386e"
SOURCE = "https://github.com/UniversalDependencies/UD_Latin-ITTB"
UPSTREAM = "https://github.com/CIRCSE/IT-TB"
LICENCE = "CC-BY-NC-SA-3.0"
CREDIT = (
    "Index Thomisticus Treebank, CIRCSE, Università Cattolica del Sacro Cuore "
    "(Marco Passarotti, Daniel Zeman, Berta González Saavedra, Flavio Massimiliano "
    "Cecchini); Universal Dependencies release r2.19; CC BY-NC-SA 3.0"
)
RAW_BASE = (
    f"https://raw.githubusercontent.com/UniversalDependencies/UD_Latin-ITTB/{COMMIT}/"
)
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=180) as response:
                return response.read()
        except Exception as exc:  # noqa: BLE001
            last = exc
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not fetch {url}: {last}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", type=Path, default=ROOT / "tool" / "ittb_works.json")
    parser.add_argument("--output", type=Path, default=STAGE)
    args = parser.parse_args()

    doc = json.loads(args.snapshot.read_text(encoding="utf-8"))
    if doc.get("licence") != LICENCE:
        raise SystemExit(f"unexpected ITTB licence: {doc.get('licence')}")
    if doc.get("commit") != COMMIT:
        raise SystemExit(f"unexpected ITTB commit: {doc.get('commit')}")
    author = str(doc["author"])
    aid = "ittb-thomas-aquinas"
    args.output.mkdir(parents=True, exist_ok=True)
    for work in doc["works"]:
        raw = fetch(RAW_BASE + work["path"])
        if len(raw) != int(work["bytes"]):
            raise SystemExit(f"size mismatch for {work['path']}: {len(raw)}")
        digest = hashlib.sha256(raw).hexdigest()
        if digest != work["sha256"]:
            raise SystemExit(f"SHA-256 mismatch for {work['path']}: {digest}")
        wid = str(work["id"])
        mirror_path = f"ittb/{work['path']}"
        dest = args.output / mirror_path
        dest.parent.mkdir(parents=True, exist_ok=True)
        if not dest.exists() or dest.read_bytes() != raw:
            dest.write_bytes(raw)
        work.update({
            "author": author,
            "author_id": aid,
            "work_id": wid,
            "licence": LICENCE,
            "language": "la",
            "source_id": "ud-latin-ittb",
            "variant_id": "la-conllu",
            "mirror_path": mirror_path,
            "source_title": "Universal Dependencies UD_Latin-ITTB r2.19",
            "edition_title": work["edition"],
            "source_kind": "ud-latin-ittb",
            "publisher": "Universal Dependencies / CIRCSE, Università Cattolica del Sacro Cuore",
            "source_page": f"{SOURCE}/blob/{COMMIT}/{work['path']}",
            "source_url": RAW_BASE + work["path"],
            "credit": CREDIT,
            "rights_basis": (
                "Universal Dependencies UD_Latin-ITTB r2.19 LICENSE.txt and README "
                "declare CC BY-NC-SA 3.0; commit "
                f"{COMMIT} is pinned and each CoNLL-U file is checked by size and SHA-256."
            ),
            "notes": (
                "Index Thomisticus Treebank UD release; CC BY-NC-SA 3.0 per LICENSE.txt "
                "and README. Kept verbatim from the pinned upstream commit."
            ),
            "quality": (
                "CoNLL-U annotated treebank; UD conversion conventions and occasional "
                "annotation errors remain"
            ),
        })

    for upstream_name, local_path in (
        ("LICENSE.txt", "ittb/LICENSE.txt"),
        ("README.md", "ittb/README.md"),
    ):
        raw = fetch(RAW_BASE + upstream_name)
        dest = args.output / local_path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)

    doc.update({
        "collection_id": "ittb",
        "collection_title": "Index Thomisticus Treebank",
        "collection_description": (
            "Annotated Latin of Thomas Aquinas: 26,977 sentences and 450,517 tokens from the "
            "Index Thomisticus Treebank, with lemmas, morphology, syntax and dependency heads."
        ),
        "readme_bullet": (
            "- **Index Thomisticus Treebank:** 3 Latin UD ConLL-U files (dev/test/train), "
            "mirrored verbatim from the pinned UD r2.19 release; CC BY-NC-SA 3.0 (Tier B). "
            "Snapshot: `audit/ittb_works.json`.\n\n"
        ),
        "source": SOURCE,
        "upstream": UPSTREAM,
        "note": (
            "Index Thomisticus Treebank UD release; CC BY-NC-SA 3.0 per LICENSE.txt and "
            "README. All three source files are mirrored in the HF dataset."
        ),
    })
    args.snapshot.write_text(
        json.dumps(doc, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"mirrored {len(doc['works'])} ITTB files, "
        f"{sum(w['bytes'] for w in doc['works']) / 1e6:.1f} MB; snapshot updated"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
