#!/usr/bin/env python3
"""Request image-only whole-page candidate transcriptions for the Dux holdout."""

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from hashlib import sha256
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from historical_ocr import (  # noqa: E402
    DEFAULT_OCR_MODEL,
    DEFAULT_REVIEW_MODEL,
    chat_completion,
    extract_json_object,
    image_data_url,
    resolve_api_key,
)


INSTRUCTION = (
    "Read the complete main Latin text from this early printed page, from the first line below "
    "the running title through the last body line. Ignore running titles, folio numbers, marginal "
    "glosses and catchwords. Include chapter headings and decorated initials in reading order. "
    "Return exactly the visible printed line divisions, including split words and their visible "
    "line-end split signs. Preserve u/v, long ſ, ligatures, punctuation, and abbreviation marks. "
    "Do not expand or silently repair Latin. Mark a legibility gap as [?]. Return JSON as "
    '{"lines":[{"text":"one physical body line","unclear":false}]}. Use unclear=true if any part of '
    "that line cannot be read. Do not elide lines from a paragraph. This is a diplomatic reading."
)


def transcribe(page, images, destination, model, key):
    scan = page["witnesses"]["bamberg"]["scan"]
    image = images / f"pdf-{scan:05d}.jpg"
    data = image.read_bytes()
    digest = sha256(data).hexdigest()
    if digest != page["reviewImage"]["sha256"]:
        raise ValueError(f"Image digest mismatch for {page['id']}")
    provider_dir = destination / model.replace("/", "__")
    provider_dir.mkdir(parents=True, exist_ok=True)
    path = provider_dir / f"{page['id']}.json"
    if path.exists():
        cached = json.loads(path.read_bytes())
        if cached["imageSha256"] == digest and cached["model"] == model:
            return page["id"], model, len(cached["lines"])
        raise ValueError(f"Stale result {path}")
    content, receipt = chat_completion(
        model,
        [
            {"type": "text", "text": INSTRUCTION},
            {"type": "image_url", "image_url": {"url": image_data_url(image, data)}},
        ],
        key,
        reasoning_effort="none",
        max_tokens=4600,
        retries=2,
        timeout=100,
    )
    result = extract_json_object(content)
    rows = result.get("lines") if isinstance(result, dict) else None
    if not isinstance(rows, list) or not 30 <= len(rows) <= 75:
        raise ValueError(f"Unexpected body line inventory for {page['id']}")
    for row in rows:
        if (
            not isinstance(row, dict)
            or type(row.get("unclear")) is not bool
            or not isinstance(row.get("text"), str)
            or not row["text"].strip()
            or len(row["text"].splitlines()) != 1
        ):
            raise ValueError(f"Invalid line reading for {page['id']}")
    out = {
        "page": page["id"],
        "model": model,
        "imageSha256": digest,
        "source": page["witnesses"]["munich"]["url"],
        "lines": rows,
        "receipt": receipt,
        "status": "unreviewed model transcription",
    }
    scratch = path.with_suffix(".partial")
    scratch.write_text(
        json.dumps(out, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    scratch.rename(path)
    return page["id"], model, len(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("split", "images", "destination"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--model", action="append")
    args = parser.parse_args()
    models = list(
        dict.fromkeys(args.model or [DEFAULT_OCR_MODEL, DEFAULT_REVIEW_MODEL])
    )
    key = resolve_api_key(
        [Path.home() / ".env", Path.home() / "code/.env"], ["OPENROUTER_API_KEY"]
    )
    pages = json.loads(args.split.read_bytes())["pages"]
    failed = []
    with ThreadPoolExecutor(max_workers=2) as pool:
        jobs = {
            pool.submit(transcribe, page, args.images, args.destination, model, key): (
                page["id"],
                model,
            )
            for page in pages
            for model in models
        }
        for job in as_completed(jobs):
            try:
                print(*job.result(), flush=True)
            except (OSError, RuntimeError, ValueError) as error:
                failed.append(jobs[job])
                print(
                    "Failed", *jobs[job], str(error)[:200], file=sys.stderr, flush=True
                )
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
