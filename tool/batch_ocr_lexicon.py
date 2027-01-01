#!/usr/bin/env python3
"""Sharded column-aware multi-script OCR over public-domain lexicon PDFs.

Downloads an Internet Archive (or direct) PDF, renders a page range with
`pdftoppm`, splits each page into printed columns via vertical ink projection
(`tool/multiscript_lexicon_ocr.find_column_boxes`), runs Tesseract 5 LSTM in
parallel across CPU cores, and writes deterministic per-shard JSONL outputs.

Usage:
    python3 tool/batch_ocr_lexicon.py shard \
        --lexicon-id sen-1841-ocr \
        --pdf-url https://archive.org/download/bub_gb_3T1bAAAAQAAJ/bub_gb_3T1bAAAAQAAJ.pdf \
        --langs fas+eng --columns 2 --dpi 200 \
        --start-page 1 --end-page 60 \
        --out /tmp/sen-1841.shard_0.jsonl

    python3 tool/batch_ocr_lexicon.py merge \
        --inputs /tmp/sen-1841.shard_*.jsonl \
        --out /tmp/sen-1841.pages.jsonl.gz \
        --meta-out /tmp/sen-1841.ocr_meta.json
"""

from __future__ import annotations

import argparse
import concurrent.futures
import gzip
import hashlib
import json
import os
import re
import subprocess
import tempfile
import time
import urllib.request
from pathlib import Path

from PIL import Image

from tool.multiscript_lexicon_ocr import (
    count_scripts,
    find_column_boxes,
    run_tesseract_on_image,
    trim_dark_borders,
)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def download_pdf(url: str, dest: Path) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.is_file() and dest.stat().st_size > 0:
        return dest
    os.environ.setdefault("OMP_THREAD_LIMIT", "1")
    tmp = dest.with_suffix(dest.suffix + ".part")
    subprocess.run(
        [
            "curl",
            "-fsSL",
            "--retry",
            "4",
            "--retry-delay",
            "3",
            "--connect-timeout",
            "30",
            "--max-time",
            "300",
            "-A",
            "CrispFolio-BatchOCR/1.0 (+https://github.com/CrispStrobe/CrispFolio)",
            "-o",
            str(tmp),
            url,
        ],
        check=True,
    )
    tmp.replace(dest)
    return dest


def pdf_page_count(pdf_path: Path) -> int:
    out = subprocess.check_output(["pdfinfo", str(pdf_path)], text=True)
    m = re.search(r"^Pages:\s+(\d+)", out, re.MULTILINE)
    if not m:
        raise ValueError(f"Could not determine page count from pdfinfo for {pdf_path}")
    return int(m.group(1))


def ocr_single_rendered_page(
    page_num: int,
    img_path: Path,
    *,
    langs: str,
    columns: int,
    psm: int,
    trim_borders: bool = False,
) -> dict:
    with Image.open(img_path) as raw_img:
        img = trim_dark_borders(raw_img) if trim_borders else raw_img
        w, h = img.size
        boxes = find_column_boxes(img, columns=columns)
        col_entries = []
        totals = {"latin": 0, "arabic": 0, "syriac": 0, "hebrew": 0, "greek": 0}
        for col_idx, box in enumerate(boxes, 1):
            crop = img.crop(box)
            text = run_tesseract_on_image(crop, langs=langs, psm=psm)
            lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
            counts = count_scripts(text)
            for k, v in counts.items():
                totals[k] += v
            col_entries.append({
                "column": col_idx,
                "box": list(box),
                "lines": lines,
                "script_counts": counts,
            })
        return {
            "page": page_num,
            "image_size": [w, h],
            "columns": col_entries,
            "script_counts": totals,
        }


def run_shard(args: argparse.Namespace) -> None:
    pdf_path = args.pdf_cache or Path(tempfile.gettempdir()) / f"{args.lexicon_id}.pdf"
    download_pdf(args.pdf_url, pdf_path)
    pdf_sha = sha256_file(pdf_path)
    pdf_bytes = pdf_path.stat().st_size
    total_pages = pdf_page_count(pdf_path)

    start = max(1, args.start_page)
    end = min(total_pages, args.end_page) if args.end_page > 0 else total_pages
    args.out.parent.mkdir(parents=True, exist_ok=True)
    if start > end:
        args.out.write_text("", encoding="utf-8")
        print(f"Empty shard {start}..{end} (PDF has {total_pages} pages)", flush=True)
        return

    workers = args.workers or (os.cpu_count() or 2)
    t0 = time.monotonic()
    results: list[dict] = []

    with tempfile.TemporaryDirectory(prefix=f"ocr_{args.lexicon_id}_") as tmp:
        tmp_dir = Path(tmp)
        prefix = tmp_dir / "page"
        subprocess.run(
            [
                "pdftoppm",
                "-r",
                str(args.dpi),
                "-f",
                str(start),
                "-l",
                str(end),
                "-png",
                str(pdf_path),
                str(prefix),
            ],
            check=True,
        )
        rendered: list[tuple[int, Path]] = []
        for p in sorted(tmp_dir.glob("page-*.png")):
            m = re.search(r"page-(\d+)\.png$", p.name)
            if m:
                rendered.append((int(m.group(1)), p))

        def _work(item: tuple[int, Path]) -> dict:
            pnum, path = item
            rec = ocr_single_rendered_page(
                pnum,
                path,
                langs=args.langs,
                columns=args.columns,
                psm=args.psm,
            )
            rec["lexicon_id"] = args.lexicon_id
            if args.volume:
                rec["volume"] = args.volume
                rec["volume_order"] = args.volume_order
            rec["pdf_sha256"] = pdf_sha
            rec["pdf_bytes"] = pdf_bytes
            rec["pdf_total_pages"] = total_pages
            rec["tesseract_langs"] = args.langs
            rec["dpi"] = args.dpi
            return rec

        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
            futures = [ex.submit(_work, item) for item in rendered]
            for fut in concurrent.futures.as_completed(futures):
                results.append(fut.result())

    results.sort(key=lambda r: r["page"])
    with args.out.open("w", encoding="utf-8") as f:
        for rec in results:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")

    elapsed = time.monotonic() - t0
    agg = {"latin": 0, "arabic": 0, "syriac": 0, "hebrew": 0, "greek": 0}
    for r in results:
        for k, v in r["script_counts"].items():
            agg[k] += v
    vol_tag = f" vol={args.volume}" if args.volume else ""
    print(
        f"{args.lexicon_id}{vol_tag} shard {start}..{end}/{total_pages}: "
        f"{len(results)} pages in {elapsed:.1f}s (workers={workers}) scripts={agg}",
        flush=True,
    )


def run_merge(args: argparse.Namespace) -> None:
    pages_by_key: dict[tuple[int, int], dict] = {}
    volumes_info: dict[tuple[int, str], dict] = {}
    pdf_sha = ""
    pdf_bytes = 0
    pdf_total_pages = 0
    langs = ""
    lexicon_id = ""
    for path in sorted(args.inputs):
        if not path.is_file():
            continue
        with path.open("r", encoding="utf-8") as f:
            for line in f:
                s = line.strip()
                if not s:
                    continue
                rec = json.loads(s)
                vol_order = int(rec.get("volume_order", 1))
                vol_label = str(rec.get("volume", ""))
                pages_by_key[(vol_order, int(rec["page"]))] = rec
                if not pdf_sha and rec.get("pdf_sha256"):
                    pdf_sha = rec["pdf_sha256"]
                    pdf_bytes = int(rec.get("pdf_bytes", 0))
                    pdf_total_pages = int(rec.get("pdf_total_pages", 0))
                    langs = rec.get("tesseract_langs", "")
                    lexicon_id = rec.get("lexicon_id", "")
                if vol_label:
                    vkey = (vol_order, vol_label)
                    if vkey not in volumes_info:
                        volumes_info[vkey] = {
                            "volume": vol_label,
                            "volume_order": vol_order,
                            "pdf_sha256": rec.get("pdf_sha256", ""),
                            "pdf_bytes": int(rec.get("pdf_bytes", 0)),
                            "pdf_total_pages": int(rec.get("pdf_total_pages", 0)),
                            "ocr_pages": 0,
                        }

    ordered = [pages_by_key[k] for k in sorted(pages_by_key)]
    for rec in ordered:
        vol_label = str(rec.get("volume", ""))
        if vol_label:
            vkey = (int(rec.get("volume_order", 1)), vol_label)
            if vkey in volumes_info:
                volumes_info[vkey]["ocr_pages"] += 1

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with args.out.open("wb") as raw_out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, compresslevel=9, mtime=0) as gz:
            for rec in ordered:
                gz.write((json.dumps(rec, ensure_ascii=False) + "\n").encode("utf-8"))

    agg = {"latin": 0, "arabic": 0, "syriac": 0, "hebrew": 0, "greek": 0}
    total_lines = 0
    for rec in ordered:
        for k, v in rec.get("script_counts", {}).items():
            agg[k] += v
        for col in rec.get("columns", []):
            total_lines += len(col.get("lines", []))

    meta = {
        "lexicon_id": lexicon_id,
        "pdf_sha256": pdf_sha,
        "pdf_bytes": pdf_bytes,
        "pdf_total_pages": (
            sum(v["pdf_total_pages"] for v in volumes_info.values())
            if len(volumes_info) > 1
            else pdf_total_pages
        ),
        "ocr_pages": len(ordered),
        "tesseract_langs": langs,
        "total_lines": total_lines,
        "script_counts": agg,
        "pages_jsonl_gz_sha256": sha256_file(args.out),
        "pages_jsonl_gz_bytes": args.out.stat().st_size,
    }
    if volumes_info:
        meta["volumes"] = [volumes_info[k] for k in sorted(volumes_info)]
    if args.meta_out:
        args.meta_out.parent.mkdir(parents=True, exist_ok=True)
        args.meta_out.write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(meta, ensure_ascii=False), flush=True)


def run_iiif_shard(args: argparse.Namespace) -> None:
    os.environ.setdefault("OMP_THREAD_LIMIT", "1")
    req = urllib.request.Request(
        args.manifest_url,
        headers={"User-Agent": "CrispFolio-BatchOCR/1.0 (+https://github.com/CrispStrobe/CrispFolio)"},
    )
    with urllib.request.urlopen(req, timeout=45) as resp:
        manifest_bytes = resp.read()
    manifest_sha = hashlib.sha256(manifest_bytes).hexdigest()
    manifest = json.loads(manifest_bytes.decode("utf-8"))
    canvases = manifest["sequences"][0]["canvases"]
    total_pages = len(canvases)

    start = max(1, args.start_page)
    end = min(total_pages, args.end_page) if args.end_page > 0 else total_pages
    args.out.parent.mkdir(parents=True, exist_ok=True)
    if start > end:
        args.out.write_text("", encoding="utf-8")
        print(f"Empty IIIF shard {start}..{end} (manifest has {total_pages} canvases)", flush=True)
        return

    workers = args.workers or 2
    t0 = time.monotonic()
    results: list[dict] = []

    with tempfile.TemporaryDirectory(prefix=f"iiif_{args.lexicon_id}_") as tmp:
        tmp_dir = Path(tmp)

        def _work(page_num: int) -> dict:
            canvas = canvases[page_num - 1]
            raw_url = canvas["images"][0]["resource"]["@id"]
            img_url = raw_url.replace("/full/full/", f"/full/{args.width},/") if args.width > 0 else raw_url
            img_path = tmp_dir / f"canvas-{page_num:05d}.jpg"
            subprocess.run(
                [
                    "curl",
                    "-fsSL",
                    "--retry",
                    "4",
                    "--retry-delay",
                    "3",
                    "--connect-timeout",
                    "30",
                    "--max-time",
                    "90",
                    "-A",
                    "CrispFolio-BatchOCR/1.0 (+https://github.com/CrispStrobe/CrispFolio)",
                    "-o",
                    str(img_path),
                    img_url,
                ],
                check=True,
            )
            rec = ocr_single_rendered_page(
                page_num,
                img_path,
                langs=args.langs,
                columns=args.columns,
                psm=args.psm,
            )
            img_path.unlink(missing_ok=True)
            rec["lexicon_id"] = args.lexicon_id
            if args.volume:
                rec["volume"] = args.volume
                rec["volume_order"] = args.volume_order
            rec["pdf_sha256"] = manifest_sha
            rec["pdf_bytes"] = len(manifest_bytes)
            rec["pdf_total_pages"] = total_pages
            rec["manifest_url"] = args.manifest_url
            rec["canvas_label"] = str(canvas.get("label", ""))
            rec["canvas_url"] = raw_url
            rec["tesseract_langs"] = args.langs
            rec["width"] = args.width
            return rec

        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
            futures = [ex.submit(_work, pnum) for pnum in range(start, end + 1)]
            for fut in concurrent.futures.as_completed(futures):
                results.append(fut.result())

    results.sort(key=lambda r: r["page"])
    with args.out.open("w", encoding="utf-8") as f:
        for rec in results:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")

    elapsed = time.monotonic() - t0
    agg = {"latin": 0, "arabic": 0, "syriac": 0, "hebrew": 0, "greek": 0}
    for r in results:
        for k, v in r["script_counts"].items():
            agg[k] += v
    vol_tag = f" vol={args.volume}" if args.volume else ""
    print(
        f"{args.lexicon_id}{vol_tag} IIIF shard {start}..{end}/{total_pages}: "
        f"{len(results)} canvases in {elapsed:.1f}s (workers={workers}) scripts={agg}",
        flush=True,
    )


def run_mets_shard(args: argparse.Namespace) -> None:
    os.environ.setdefault("OMP_THREAD_LIMIT", "1")
    req = urllib.request.Request(
        args.mets_url,
        headers={"User-Agent": "CrispFolio-BatchOCR/1.0 (+https://github.com/CrispStrobe/CrispFolio)"},
    )
    with urllib.request.urlopen(req, timeout=45) as resp:
        mets_bytes = resp.read()
    mets_sha = hashlib.sha256(mets_bytes).hexdigest()
    mets_text = mets_bytes.decode("utf-8", errors="replace")
    img_urls = re.findall(args.url_pattern, mets_text)
    if not img_urls:
        raise ValueError(f"No image URLs matched pattern {args.url_pattern!r} in {args.mets_url}")
    total_pages = len(img_urls)

    start = max(1, args.start_page)
    end = min(total_pages, args.end_page) if args.end_page > 0 else total_pages
    args.out.parent.mkdir(parents=True, exist_ok=True)
    if start > end:
        args.out.write_text("", encoding="utf-8")
        print(f"Empty METS shard {start}..{end} (METS has {total_pages} pages)", flush=True)
        return

    workers = args.workers or 2
    t0 = time.monotonic()
    results: list[dict] = []

    with tempfile.TemporaryDirectory(prefix=f"mets_{args.lexicon_id}_") as tmp:
        tmp_dir = Path(tmp)

        def _work(page_num: int) -> dict:
            img_url = img_urls[page_num - 1]
            img_path = tmp_dir / f"page-{page_num:05d}.jpg"
            subprocess.run(
                [
                    "curl",
                    "-fsSL",
                    "--retry",
                    "4",
                    "--retry-delay",
                    "3",
                    "--connect-timeout",
                    "30",
                    "--max-time",
                    "90",
                    "-A",
                    "CrispFolio-BatchOCR/1.0 (+https://github.com/CrispStrobe/CrispFolio)",
                    "-o",
                    str(img_path),
                    img_url,
                ],
                check=True,
            )
            rec = ocr_single_rendered_page(
                page_num,
                img_path,
                langs=args.langs,
                columns=args.columns,
                psm=args.psm,
                trim_borders=args.trim_borders,
            )
            img_path.unlink(missing_ok=True)
            rec["lexicon_id"] = args.lexicon_id
            if args.volume:
                rec["volume"] = args.volume
                rec["volume_order"] = args.volume_order
            rec["pdf_sha256"] = mets_sha
            rec["pdf_bytes"] = len(mets_bytes)
            rec["pdf_total_pages"] = total_pages
            rec["manifest_url"] = args.mets_url
            rec["canvas_url"] = img_url
            rec["canvas_label"] = Path(img_url).stem
            rec["tesseract_langs"] = args.langs
            return rec

        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
            futures = [ex.submit(_work, pnum) for pnum in range(start, end + 1)]
            for fut in concurrent.futures.as_completed(futures):
                results.append(fut.result())

    results.sort(key=lambda r: r["page"])
    with args.out.open("w", encoding="utf-8") as f:
        for rec in results:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")

    elapsed = time.monotonic() - t0
    agg = {"latin": 0, "arabic": 0, "syriac": 0, "hebrew": 0, "greek": 0}
    for r in results:
        for k, v in r["script_counts"].items():
            agg[k] += v
    vol_tag = f" vol={args.volume}" if args.volume else ""
    print(
        f"{args.lexicon_id}{vol_tag} METS shard {start}..{end}/{total_pages}: "
        f"{len(results)} pages in {elapsed:.1f}s (workers={workers}) scripts={agg}",
        flush=True,
    )


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_shard = sub.add_parser("shard", help="OCR a PDF page range into one shard JSONL")
    p_shard.add_argument("--lexicon-id", required=True)
    p_shard.add_argument("--pdf-url", required=True)
    p_shard.add_argument("--pdf-cache", type=Path, default=None)
    p_shard.add_argument("--volume", default="", help="Optional volume label (e.g. '1', '2', 'suppl')")
    p_shard.add_argument("--volume-order", type=int, default=1, help="Sort order for multi-volume merges")
    p_shard.add_argument("--langs", required=True)
    p_shard.add_argument("--columns", type=int, default=2)
    p_shard.add_argument("--dpi", type=int, default=200)
    p_shard.add_argument("--psm", type=int, default=6)
    p_shard.add_argument("--start-page", type=int, required=True)
    p_shard.add_argument("--end-page", type=int, required=True)
    p_shard.add_argument("--workers", type=int, default=0)
    p_shard.add_argument("--out", type=Path, required=True)

    p_iiif = sub.add_parser("iiif-shard", help="OCR a canvas range from a IIIF v2 manifest into one shard JSONL")
    p_iiif.add_argument("--lexicon-id", required=True)
    p_iiif.add_argument("--manifest-url", required=True)
    p_iiif.add_argument("--volume", default="")
    p_iiif.add_argument("--volume-order", type=int, default=1)
    p_iiif.add_argument("--langs", required=True)
    p_iiif.add_argument("--columns", type=int, default=2)
    p_iiif.add_argument("--width", type=int, default=1600)
    p_iiif.add_argument("--psm", type=int, default=6)
    p_iiif.add_argument("--start-page", type=int, required=True)
    p_iiif.add_argument("--end-page", type=int, required=True)
    p_iiif.add_argument("--workers", type=int, default=2)
    p_iiif.add_argument("--out", type=Path, required=True)

    p_mets = sub.add_parser("mets-shard", help="OCR a page range from a METS XML image list into one shard JSONL")
    p_mets.add_argument("--lexicon-id", required=True)
    p_mets.add_argument("--mets-url", required=True)
    p_mets.add_argument(
        "--url-pattern",
        default=r'https://[^\s"\']+?/jpg/def/[^\s"\']+\.jpg',
        help="Regex selecting ordered page image URLs from METS XML",
    )
    p_mets.add_argument("--volume", default="")
    p_mets.add_argument("--volume-order", type=int, default=1)
    p_mets.add_argument("--langs", required=True)
    p_mets.add_argument("--columns", type=int, default=2)
    p_mets.add_argument("--psm", type=int, default=6)
    p_mets.add_argument("--trim-borders", action="store_true")
    p_mets.add_argument("--start-page", type=int, required=True)
    p_mets.add_argument("--end-page", type=int, required=True)
    p_mets.add_argument("--workers", type=int, default=2)
    p_mets.add_argument("--out", type=Path, required=True)

    p_merge = sub.add_parser("merge", help="Merge shard JSONLs into ordered gzipped JSONL")
    p_merge.add_argument("--inputs", type=Path, nargs="+", required=True)
    p_merge.add_argument("--out", type=Path, required=True)
    p_merge.add_argument("--meta-out", type=Path, default=None)

    args = ap.parse_args()
    if args.cmd == "shard":
        run_shard(args)
    elif args.cmd == "iiif-shard":
        run_iiif_shard(args)
    elif args.cmd == "mets-shard":
        run_mets_shard(args)
    else:
        run_merge(args)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
