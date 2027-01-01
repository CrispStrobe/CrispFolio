#!/usr/bin/env python3
"""Resume a page-wise OCR draft of the three original Weiss translation volumes."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
import argparse
import gzip
import json
import subprocess
from tempfile import NamedTemporaryFile
import time

from weiss_ocr_to_tei import VOLUMES, outline


def run(root, output, tessdata, job):
    volume, page = job
    part = output / f"{volume}-{page:04}.tsv.gz"
    if part.exists():
        return False
    pdf = root / f"{volume}.pdf"
    render = subprocess.run(
        [
            "pdftoppm",
            "-f",
            str(page),
            "-l",
            str(page),
            "-singlefile",
            "-gray",
            "-r",
            "215",
            str(pdf),
        ],
        check=True,
        stdout=subprocess.PIPE,
        timeout=60,
    )
    if not render.stdout.startswith(b"P5"):
        raise ValueError(f"No rendered image {volume}:{page}")
    scan = subprocess.run(
        [
            "tesseract",
            "stdin",
            "stdout",
            "--tessdata-dir",
            str(tessdata),
            "-l",
            "deu",
            "--psm",
            "3",
            "-c",
            "tessedit_create_tsv=1",
        ],
        input=render.stdout,
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=150,
    )
    if not scan.stdout.startswith(b"level\tpage_num"):
        raise ValueError(f"Malformed Tesseract result {volume}:{page}")
    with NamedTemporaryFile(dir=output, suffix=".partial", delete=False) as tmp:
        tmp.write(gzip.compress(scan.stdout, mtime=0))
    Path(tmp.name).replace(part)
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--workers", type=int, default=3)
    args = parser.parse_args()
    root = args.folder
    if args.workers < 1:
        parser.error("--workers must be positive")
    ranges = {volume: (first, last) for volume, first, last, _ in VOLUMES}
    output = root / "ocr"
    output.mkdir(exist_ok=True)
    tessdata = root / "tessdata"
    volume, _, _, count = VOLUMES[0]
    starts, _ = outline(root / f"{volume}.outline", count)
    page = starts[32][0]
    priority = [(volume, p) for p in range(page, starts[33][0] + 1)]
    jobs = list(
        dict.fromkeys(
            [
                *priority,
                *[(v, p) for v, (a, b) in ranges.items() for p in range(a, b + 1)],
            ]
        )
    )
    errors = []
    start_time = time.monotonic()
    with ThreadPoolExecutor(max_workers=args.workers) as executor:
        for i, (job, future) in enumerate(
            zip(
                jobs,
                [executor.submit(run, root, output, tessdata, job) for job in jobs],
            ),
            1,
        ):
            try:
                future.result()
            except Exception as error:
                errors.append([*job, str(error)])
                print(f"Error {job}: {error}", flush=True)
            if i <= 12 or i % 25 == 0:
                print(
                    f"{i}/{len(jobs)} pages checked in {time.monotonic()-start_time:.0f}s",
                    flush=True,
                )
    receipt = {
        "range": ranges,
        "pages_expected": len(jobs),
        "failures": errors,
        "model_sha256": sha256((tessdata / "deu.traineddata").read_bytes()).hexdigest(),
        "page_count": sum(
            (output / f"{volume}-{page:04}.tsv.gz").is_file() for volume, page in jobs
        ),
    }
    (root / "ocr-receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    if errors:
        raise SystemExit(1)
    (root / "ocr-finished").touch()


if __name__ == "__main__":
    main()
