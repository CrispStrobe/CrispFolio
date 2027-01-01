"""Export inherited paragraph anchors as a CrispFolio stand-off alignment."""

import argparse
import csv
import gzip
import json
from pathlib import Path
import re


def index_anchors(rows, side):
    refs = {}
    seen_refs = set()
    for anchor, ref in rows:
        anchor, ref = anchor.strip(), ref.strip()
        if not anchor or not ref:
            raise ValueError(f"{side}: empty anchor or reference")
        if anchor in refs or ref in seen_refs:
            raise ValueError(f"{side}: repeated anchor or reference at {anchor} ({ref})")
        refs[anchor] = ref
        seen_refs.add(ref)
    if not refs:
        raise ValueError(f"{side}: no anchors")
    return refs


def build_alignment(source_rows, target_rows, manifest, *, require_complete=False):
    """Join explicitly inherited IDs, keeping each edition's native references."""
    source = index_anchors(source_rows, "source")
    target = index_anchors(target_rows, "target")
    target_only = target.keys() - source.keys()
    source_only = source.keys() - target.keys()
    if require_complete and (source_only or target_only):
        raise ValueError(
            f"Missing counterparts: {len(source_only)} source-only, "
            f"{len(target_only)} target-only"
        )
    if not source.keys() & target.keys():
        raise ValueError("No shared lineage anchors")

    provenance = {
        "direction": "source-to-target",
        "segmentation": "paragraph",
        "settings": {
            "method": "inherited-source-anchor",
            "relationship": manifest["relationship"],
        },
    }
    if not isinstance(manifest["relationship"], str) or not manifest["relationship"].strip():
        raise ValueError("An edition relationship is required")
    for side in ("source", "target"):
        edition = manifest[side]
        for field in ("editionId", "language", "revision", "sha256"):
            value = edition[field]
            if not isinstance(value, str) or not value or value.strip() != value:
                raise ValueError(f"{side}: invalid {field}")
        if not re.fullmatch(r"[a-f0-9]{64}", edition["sha256"]):
            raise ValueError(f"{side}: invalid SHA-256")
        for key in ("EditionId", "Language", "Revision", "Sha256"):
            provenance[side + key] = edition[key[0].lower() + key[1:]]
        aliases = edition.get("compatibleRevisions", [])
        if not isinstance(aliases, list) or any(
            not isinstance(alias, str) or not alias or alias.strip() != alias for alias in aliases
        ):
            raise ValueError(f"{side}: invalid compatible revisions")
        if aliases:
            provenance["settings"][side + "CompatibleRevisions"] = aliases
    if provenance["sourceEditionId"] == provenance["targetEditionId"]:
        raise ValueError("Source and target must have distinct edition IDs")

    units = []
    for anchor in dict.fromkeys((*source, *target)):
        units.append({
            "id": anchor,
            "granularity": "paragraph",
            "source": [{"ref": source[anchor]}] if anchor in source else [],
            "target": [{"ref": target[anchor]}] if anchor in target else [],
            "origin": "automatic",
        })
    return {"schemaVersion": 2, "provenance": provenance, "units": units}


def read_anchors(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.reader(stream, delimiter="\t")
        if next(reader, None) != ["anchor", "ref"]:
            raise ValueError(f"{path}: expected an anchor<TAB>ref header")
        return list(reader)


def write_alignment(path, document):
    raw = json.dumps(document, ensure_ascii=False, separators=(",", ":")).encode() + b"\n"
    path.write_bytes(gzip.compress(raw, mtime=0) if path.suffix == ".gz" else raw)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("manifest", "source", "target", "output"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--require-complete", action="store_true")
    args = parser.parse_args()
    try:
        document = build_alignment(
            read_anchors(args.source),
            read_anchors(args.target),
            json.loads(args.manifest.read_text(encoding="utf-8")),
            require_complete=args.require_complete,
        )
    except (KeyError, ValueError) as error:
        parser.error(str(error))
    write_alignment(args.output, document)


if __name__ == "__main__":
    main()
