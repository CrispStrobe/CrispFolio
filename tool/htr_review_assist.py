#!/usr/bin/env python3
"""Propose image-backed edits to flagged HTR lines in a development campaign."""

import argparse
from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait
import base64
import fcntl
from hashlib import sha256
import io
import json
from pathlib import Path
import tempfile

from historical_ocr import (
    DEFAULT_REVIEW_MODEL,
    chat_completion,
    extract_json_object,
    resolve_api_key,
)


REVIEW_LANGUAGES = {
    "ar": "Arabic",
    "grc": "Ancient Greek",
    "he": "Hebrew",
    "la": "Latin",
}


def crop_polygon(image, points):
    from PIL import Image, ImageDraw

    x, y = zip(*points)
    bbox = (max(0, min(x) - 3), max(0, min(y) - 3),
            min(image.width, max(x) + 4), min(image.height, max(y) + 4))
    crop = image.crop(bbox).convert("RGB")
    mask = Image.new("L", crop.size)
    ImageDraw.Draw(mask).polygon([(a - bbox[0], b - bbox[1]) for a, b in points], fill=255)
    return Image.composite(crop, Image.new("RGB", crop.size, "white"), mask)


def contact_sheet(images):
    from PIL import Image, ImageDraw, ImageFont

    strips = []
    for image in images:
        strip = image.convert("RGB")
        strip.thumbnail((1200, 130), Image.Resampling.LANCZOS)
        strips.append(strip)
    spacing, gutter = 16, 75
    height = sum(strip.height + spacing for strip in strips) + spacing
    sheet = Image.new("RGB", (max(strip.width for strip in strips) + gutter + spacing, height), "white")
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.load_default(size=20)
    except TypeError:
        font = ImageFont.load_default()
    top = spacing
    for index, strip in enumerate(strips, 1):
        draw.text((10, top + strip.height // 2 - 11), str(index), font=font, fill="black")
        sheet.paste(strip, (gutter, top))
        top += strip.height + spacing
    buffer = io.BytesIO()
    sheet.save(buffer, format="PNG")
    return buffer.getvalue()


def normalize_proposals(result, count):
    if not isinstance(result, dict) or not isinstance(result.get("lines"), list):
        raise ValueError("Expected a JSON lines array")
    readings = {}
    for line in result["lines"]:
        if not isinstance(line, dict):
            raise ValueError("Expected a line object")
        index, text = line.get("row"), line.get("text")
        if type(index) is not int or index < 1 or index > count or index in readings:
            raise ValueError("Unexpected or duplicate contact-sheet row")
        if not isinstance(text, str) or not text.strip() or len(text.strip().splitlines()) != 1:
            raise ValueError(f"Expected a single nonempty reading for row {index}")
        unclear = line.get("unclear")
        if type(unclear) is not bool:
            raise ValueError(f"Expected a boolean uncertainty flag for row {index}")
        readings[index] = (text.strip(), unclear or "[?]" in text)
    if len(readings) != count:
        raise ValueError("Provider omitted contact-sheet rows")
    return [readings[index] for index in range(1, count + 1)]


def ask(model, api_key, image_bytes, count, candidates=None, *, language="he"):
    name = REVIEW_LANGUAGES[language]
    instruction = (
        f"Read the {name} manuscript, one numbered image row at a time. "
        "Return a JSON object with a lines array and one {row, text, unclear} object "
        f"for every row from 1 to {count}. Return text in logical {name} Unicode order. "
        "Keep manuscript spelling and abbreviation signs. Use [?] for material you cannot see. "
        "Set unclear to true when a line is clipped, merged, or ambiguous. "
        "Do not fill gaps from adjacent lines, expected wording, or language knowledge."
    )
    if candidates is not None:
        instruction += (
            "\nStarting OCR alternatives in numbered image order follow. They can both be wrong. "
            "Treat them as hints and retain or change them only where the actual image supports it.\n"
            + json.dumps(candidates, ensure_ascii=False)
        )
    payload = [
        {"type": "text", "text": instruction},
        {"type": "image_url", "image_url": {
            "url": "data:image/png;base64," + base64.b64encode(image_bytes).decode("ascii"),
        }},
    ]
    content, meta = chat_completion(
        model, payload, api_key, reasoning_effort="none", max_tokens=1700, timeout=100, retries=2,
    )
    return normalize_proposals(extract_json_object(content), count), meta


def prepare_batches(campaign, requested_pages, batch_size, max_lines=None):
    from PIL import Image

    development = json.loads((campaign / "development.json").read_bytes())["pages"]
    indexed = {row["id"]: row for row in development}
    if len(indexed) != len(development):
        raise ValueError("Duplicate page IDs in the development manifest")
    unknown = set(requested_pages) - indexed.keys()
    if unknown:
        raise ValueError(f"Pages outside the development manifest: {', '.join(sorted(unknown))}")
    selected = requested_pages or list(indexed)
    for page_id in selected:
        if indexed[page_id]["split"] not in ("train", "validation"):
            raise ValueError(f"{page_id} is outside the development splits")
    for page_id in selected:
        page = indexed[page_id]
        data = (campaign / "drafts" / page_id / "report.json").read_bytes()
        report = json.loads(data)
        source = (campaign / page["image"]).read_bytes()
        image_hash = sha256(source).hexdigest()
        if page["sha256"] != image_hash or report["source"]["sha256"] != image_hash:
            raise ValueError(f"{page_id} scan does not match the page and draft receipts")
        flagged = [line for line in report["lines"] if line["review"]]
        if len({line["id"] for line in flagged}) != len(flagged):
            raise ValueError(f"{page_id} contains duplicate flagged line IDs")
        if max_lines is not None:
            flagged = flagged[:max_lines]
            max_lines -= len(flagged)
        with Image.open(io.BytesIO(source)) as image:
            for start in range(0, len(flagged), batch_size):
                lines = flagged[start : start + batch_size]
                sheet = contact_sheet([crop_polygon(image, line["polygon"]) for line in lines])
                yield page_id, start + 1, image_hash, sha256(data).hexdigest(), lines, sheet
        if max_lines == 0:
            return


def review_batch(output, model, api_key, batch, *, language="he", image_only=False):
    page_id, start, image_hash, report_hash, lines, sheet = batch
    directory = output / page_id
    target = directory / f"{start:04d}.json"
    provenance = {
        "page_id": page_id,
        "model": model,
        "language": language,
        "image_only": image_only,
        "image_sha256": image_hash,
        "report_sha256": report_hash,
        "sheet_sha256": sha256(sheet).hexdigest(),
        "line_ids": [line["id"] for line in lines],
        "status": "ai-proposal",
    }
    directory.mkdir(parents=True, exist_ok=True)
    with target.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if target.exists():
            saved = json.loads(target.read_bytes())
            # Older receipts used Hebrew with OCR hints.
            if {"language": "he", "image_only": False, **saved["inputs"]} != provenance:
                raise ValueError(f"{target}: proposal inputs changed")
            cached = saved["proposals"]
            if [line["id"] for line in cached] != provenance["line_ids"]:
                raise ValueError(f"{target}: cached proposal line IDs do not match")
            normalize_proposals({
                "lines": [dict(line, row=row) for row, line in enumerate(cached, 1)],
            }, len(lines))
            return target, "cached"
        hints = None if image_only else [[line["text"], line["alternative"]] for line in lines]
        choices, metadata = ask(model, api_key, sheet, len(lines), hints, language=language)
        proposals = [
            {"id": line["id"], "text": text, "unclear": unclear}
            for line, (text, unclear) in zip(lines, choices, strict=True)
        ]
        with tempfile.TemporaryDirectory(dir=directory) as temp:
            staged = Path(temp) / "batch.json"
            staged.write_text(json.dumps({
                "inputs": provenance, "metadata": metadata, "proposals": proposals,
            }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            staged.replace(target)
    return target, f"{len(proposals)} proposals"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("campaign", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--page", action="append", default=[], help="Development page ID; repeat to select pages")
    parser.add_argument("--model", default=DEFAULT_REVIEW_MODEL)
    parser.add_argument("--language", choices=REVIEW_LANGUAGES, default="he")
    parser.add_argument("--image-only", action="store_true", help="Omit the starting OCR readings")
    parser.add_argument("--max-lines", type=int, help="Maximum flagged lines across all pages")
    parser.add_argument("--env-file", type=Path, action="append", default=[])
    parser.add_argument("--batch-size", type=int, default=8)
    parser.add_argument("--workers", type=int, default=3)
    args = parser.parse_args()
    if (args.batch_size < 1 or args.workers < 1 or args.max_lines is not None and args.max_lines < 1
            or len(args.page) != len(set(args.page))):
        parser.error("Use positive sizes and distinct page IDs")
    key = resolve_api_key(args.env_file, ["OPENROUTER_API_KEY4", "OPENROUTER_API_KEY"])
    failures = 0
    batches = iter(prepare_batches(args.campaign, args.page, args.batch_size, args.max_lines))
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        jobs = {}
        for batch in batches:
            job = pool.submit(
                review_batch, args.out, args.model, key, batch,
                language=args.language, image_only=args.image_only,
            )
            jobs[job] = batch[:2]
            if len(jobs) == args.workers:
                done, _ = wait(jobs, return_when=FIRST_COMPLETED)
                failures += collect(done, jobs)
        failures += collect(jobs.copy(), jobs)
    return 1 if failures else 0


def collect(done, jobs):
    failures = 0
    for job in done:
        page = jobs.pop(job)
        try:
            path, status = job.result()
            print(f"{path.parent.name}/{path.name}  {status}", flush=True)
        except Exception as error:
            failures += 1
            print(f"{page}  FAILED  {error}", flush=True)
    return failures


if __name__ == "__main__":
    raise SystemExit(main())
