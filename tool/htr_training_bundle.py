#!/usr/bin/env python3
"""Freeze reviewed PAGE XML and its pinned scans for Kraken training and evaluation."""

import argparse
import fcntl
from hashlib import file_digest
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
import xml.etree.ElementTree as ET

from htr_benchmark import LineRecord, _parse_points, crop_line_image


REQUIRED_SPLITS = ("train", "validation", "test")
SPLITS = (*REQUIRED_SPLITS, "transfer")


def reviewed_lines(xml: Path, image: Path, output_format: str) -> list[LineRecord]:
    from PIL import Image

    root = ET.parse(xml).getroot()
    pages = root.findall("{*}Page")
    if len(pages) != 1 or root.tag.rsplit("}", 1)[-1] != "PcGts":
        raise ValueError("Expected PAGE XML with exactly one Page")
    page = pages[0]
    with Image.open(image) as scan:
        width, height = scan.size
        scan.verify()
    if (page.get("imageFilename"), page.get("imageWidth"), page.get("imageHeight")) != (
        image.name, str(width), str(height)
    ):
        raise ValueError("PAGE image filename or dimensions differ from the pinned scan")

    elements = page.findall(".//{*}TextLine")
    if not elements:
        raise ValueError("PAGE has no annotated lines")
    required_geometry = {"Coords": 3}
    if output_format == "page":
        required_geometry["Baseline"] = 2
    lines = []
    line_ids = set()
    for index, line in enumerate(elements, 1):
        line_id = line.get("id")
        if not line_id or line_id in line_ids:
            raise ValueError(f"Missing or duplicate PAGE line ID {line_id!r}")
        line_ids.add(line_id)
        text = line.findtext("{*}TextEquiv/{*}Unicode", "").strip()
        if not text:
            raise ValueError(f"Line {line_id} has no transcription")
        geometry = {}
        for tag, minimum in required_geometry.items():
            element = line.find(f"{{*}}{tag}")
            points = _parse_points(element.get("points") if element is not None else None)
            if len(set(points)) < minimum or any(
                not (0 <= x <= width and 0 <= y <= height) for x, y in points
            ):
                raise ValueError(f"Line {line_id} has invalid {tag} for the pinned scan")
            geometry[tag] = points
        lines.append(LineRecord(
            id=line_id, folio=image.stem, region="", region_type="", line_index=index,
            text=text, polygon=geometry["Coords"], baseline=geometry.get("Baseline", []),
        ))
    return lines


def approved_rows(review_file: Path) -> list[dict]:
    rows = json.loads(review_file.read_bytes())["pages"]
    page_ids = set()
    witnesses = {split: set() for split in SPLITS}
    seen = {key: set() for key in ("scan", "annotation", "canvas", "folio")}
    for row in rows:
        page_id = row["id"]
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", page_id) or page_id in page_ids:
            raise ValueError(f"Invalid or duplicate page ID {page_id!r}")
        page_ids.add(page_id)
        reviewers = row.get("reviewed_by")
        if row.get("status") != "reviewed" or not isinstance(reviewers, list) or not reviewers or any(
            not isinstance(reviewer, str) or not reviewer.strip() for reviewer in reviewers
        ):
            raise ValueError(f"{page_id}: expected reviewed PAGE XML and reviewer attribution")
        split = row["split"]
        if split not in SPLITS:
            raise ValueError(f"{page_id}: unknown split {split!r}")
        witness, leaf = (row[key].strip() for key in ("witness", "leaf"))
        if not witness or not leaf:
            raise ValueError(f"{page_id}: expected a witness and folio")
        witnesses[split].add(witness)
        keys = {
            "scan": row["sha256"].lower(),
            "annotation": row["page_sha256"].lower(),
            "canvas": row.get("canvas"),
            "folio": (witness, leaf),
        }
        for kind, key in keys.items():
            if key:
                if key in seen[kind]:
                    raise ValueError(f"{page_id}: duplicate {kind} in reviewed panel")
                seen[kind].add(key)
    for split in REQUIRED_SPLITS:
        if not witnesses[split]:
            raise ValueError(f"Missing reviewed pages for the {split} split")
    overlap = witnesses["transfer"].intersection(
        witnesses["train"] | witnesses["validation"] | witnesses["test"]
    )
    if overlap:
        raise ValueError(f"Transfer witnesses occur in another split: {', '.join(sorted(overlap))}")
    return rows


def sha256_file(path: Path) -> str:
    with path.open("rb") as stream:
        return file_digest(stream, "sha256").hexdigest()


def index_page_exports(directory: Path) -> dict[str, Path]:
    exports = {}
    for xml in directory.rglob("*.xml"):
        page = ET.parse(xml).getroot().find("{*}Page")
        if page is not None and (image := page.get("imageFilename")):
            if image in exports:
                raise ValueError(f"More than one exported PAGE XML refers to {image}")
            exports[image] = xml
    return exports


def record_reviews(
    review_file: Path, reviewer: str, page_ids: list[str], xml_dir: Path | None = None,
    output_format: str = "page",
) -> None:
    reviewer = reviewer.strip()
    if not reviewer:
        raise ValueError("Expected reviewer attribution")
    exports = index_page_exports(xml_dir) if xml_dir is not None else None
    with review_file.with_name(f".{review_file.name}.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        manifest = json.loads(review_file.read_bytes())
        indexed = {row["id"]: row for row in manifest["pages"]}
        if len(indexed) != len(manifest["pages"]):
            raise ValueError("Duplicate page ID in review manifest")
        for page_id in dict.fromkeys(page_ids):
            if page_id not in indexed:
                raise ValueError(f"Unknown page: {page_id}")
            row = indexed[page_id]
            image = review_file.parent / row["image"]
            if exports is None:
                annotation = review_file.parent / row["page_xml"]
            else:
                annotation = exports.get(image.name)
                if annotation is None:
                    raise ValueError(f"{page_id}: missing exported PAGE XML for {image.name}")
            digest = sha256_file(annotation)
            if sha256_file(image) != row["sha256"].lower():
                raise ValueError(f"{page_id}: SHA-256 mismatch for {image.name}")
            reviewed_lines(annotation, image, output_format)
            previous = row.get("reviewed_by", []) if row.get("page_sha256") == digest else []
            reviewers = list(dict.fromkeys([*previous, reviewer]))
            row.update(status="reviewed", page_sha256=digest, reviewed_by=reviewers,
                       page_xml=os.path.relpath(annotation, review_file.parent))
        with tempfile.TemporaryDirectory(dir=review_file.parent, prefix=".htr-review-") as temp:
            new_manifest = Path(temp) / review_file.name
            new_manifest.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            new_manifest.replace(review_file)


def copy_pinned(source: Path, destination: Path, expected_digest: str) -> None:
    if not re.fullmatch(r"[0-9a-fA-F]{64}", expected_digest):
        raise ValueError(f"Expected a SHA-256 pin for {source.name}")
    shutil.copyfile(source, destination)
    if sha256_file(destination) != expected_digest.lower():
        raise ValueError(f"SHA-256 mismatch for {source.name}")


def export_line_crops(staging: Path, scan: Path, lines: list[LineRecord]) -> list[str]:
    from PIL import Image

    crops = []
    with Image.open(staging / scan) as source:
        image = source.convert("RGB")
    for line in lines:
        crop = scan.parent / "crops" / f"line-{line.line_index:04d}.png"
        crop_line_image(image, line, staging / crop, mode="polygon-mask")
        (staging / crop.with_suffix(".gt.txt")).write_text(line.text + "\n", encoding="utf-8")
        crops.append(crop.as_posix())
    return crops


def freeze_bundle(review_file: Path, output: Path, output_format: str = "page") -> dict[str, int]:
    if output.exists():
        raise ValueError(f"Output already exists: {output}")
    rows = approved_rows(review_file)
    output.parent.mkdir(parents=True, exist_ok=True)
    split_paths = {split: [] for split in SPLITS}
    split_pages = dict.fromkeys(SPLITS, 0)
    frozen_rows = []
    with tempfile.TemporaryDirectory(dir=output.parent, prefix=".htr-freeze-") as temp:
        staging = Path(temp) / "bundle"
        for row in rows:
            split, page_id = row["split"], row["id"]
            scan_source = review_file.parent / row["image"]
            xml_source = review_file.parent / row["page_xml"]
            page_folder = Path("pages") / split / page_id
            scan = page_folder / scan_source.name
            xml = page_folder / "page.xml"
            (staging / page_folder).mkdir(parents=True)
            try:
                copy_pinned(scan_source, staging / scan, row["sha256"])
                copy_pinned(xml_source, staging / xml, row["page_sha256"])
                lines = reviewed_lines(staging / xml, staging / scan, output_format)
                artifacts = [xml.as_posix()] if output_format == "page" else export_line_crops(staging, scan, lines)
            except (ValueError, ET.ParseError, OSError) as exc:
                raise ValueError(f"{page_id}: {exc}") from exc
            frozen = {
                **row, "image": scan.as_posix(), "page_xml": xml.as_posix(), "lines": len(lines),
            }
            if output_format == "path":
                frozen["line_crops"] = [
                    {"id": line.id, "image": crop} for line, crop in zip(lines, artifacts, strict=True)
                ]
            frozen_rows.append(frozen)
            split_paths[split].extend(artifacts)
            split_pages[split] += 1
        for split, paths in split_paths.items():
            if paths:
                (staging / f"{split}.txt").write_text("\n".join(paths) + "\n", encoding="utf-8")
        (staging / "panel.json").write_text(
            json.dumps({"format": output_format, "pages": frozen_rows}, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        staging.rename(output)
    return {split: count for split, count in split_pages.items() if count}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    review = commands.add_parser("review", help="Record approval of PAGE XML checked against its scan")
    review.add_argument("review_file", type=Path, help="Page review manifest")
    review.add_argument("page_ids", nargs="+", help="Pages checked by the named reviewer")
    review.add_argument("--reviewer", required=True)
    review.add_argument("--xml-dir", type=Path, help="Match exported PAGE files by original image filename")
    freeze = commands.add_parser("freeze", help="Package pinned scans and reviewed PAGE XML")
    freeze.add_argument("review_file", type=Path, help="Reviewed page manifest with scan and PAGE SHA-256 pins")
    freeze.add_argument("--out", type=Path, required=True, help="New portable Kraken bundle directory")
    for command in (review, freeze):
        command.add_argument("--format", choices=("page", "path"), default="page",
                             help="Baseline PAGE annotations or approved polygon crops")
    args = parser.parse_args()
    try:
        if args.command == "review":
            record_reviews(args.review_file, args.reviewer, args.page_ids, args.xml_dir, args.format)
            print(f"Recorded review of {len(set(args.page_ids))} pages")
        else:
            split_counts = freeze_bundle(args.review_file, args.out, args.format)
            print(", ".join(f"{split} {count}" for split, count in split_counts.items()))
    except (ValueError, KeyError, TypeError, OSError, ET.ParseError) as exc:
        parser.exit(1, f"{exc}\n")


if __name__ == "__main__":
    main()
