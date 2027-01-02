#!/usr/bin/env python3
"""Extract the independently licensed 1859 Müller Arabic Averroes edition.

Use the Bavarian Academy's CC BY 4.0 digital edition, not an unaudited
PDF uploaded elsewhere. Keep the source PDF external; publish only e-text.
"""
import argparse
import json
from pathlib import Path
import tempfile

from close_etext_gaps import extract, quality_gate, page_text, sha
from mirror_medieval_texts import fetch
from acquire_dieterici_farabi import publish_record

RECORD = "https://tll-open.badw.de/de/003403819"
PDF = RECORD + "/003403819.pdf"
LICENCE = "CC-BY-4.0"
LICENCE_URI = "https://creativecommons.org/licenses/by/4.0/"
AID, WID, SID = "averroes", "philosophy-and-theology", "badw-mueller-1859"
TITLE = "Philosophie und Theologie (Müller collection)"
BASE = f"{AID}/{WID}/{SID}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("averroes-report"))
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    metadata = fetch(RECORD, "badw.de").decode("utf-8")
    if not all(token in metadata for token in ("1859", "003403819.pdf", "creativecommons.org/licenses/by/4.0")):
        raise ValueError("Publisher edition or CC BY 4.0 rights statement changed")
    raw = fetch(PDF, "badw.de")
    if not raw.startswith(b"%PDF-") or len(raw) > 100_000_000 or len(raw) < 1_000_000:
        raise ValueError("Unexpected publisher scan")
    with tempfile.TemporaryDirectory() as tmp:
        pdf = Path(tmp) / "edition.pdf"
        pdf.write_bytes(raw)
        pages = extract(pdf, "ar")
    quality = quality_gate(pages, "ar")
    print("AVERROES", json.dumps(quality), flush=True)
    text = page_text(pages).encode("utf-8")
    target = args.out / "ar-page-ocr.txt"
    target.write_bytes(text)
    credit = ("Averroes, edited by Marcus Joseph Müller, Monachii, 1859, Monumenta saecularia 1,3. "
              "Digital source: Bayerische Akademie der Wissenschaften, Publications Online, CC BY 4.0. "
              "New page-indexed machine OCR, unproofread; changes: OCR transcription and page labels.")
    author = dict(id=AID, name="Averroes", works_path=f"authors/{AID}/works")
    work = dict(id=f"{AID}/{WID}", author=AID, work=WID, title=TITLE, directory=f"authors/{AID}/works/{WID}")
    source = dict(id=BASE, author=AID, work=WID, source=SID, title="Philosophie und Theologie",
                  edition="Monachii 1859, edited by Marcus Joseph Müller", publisher="Bayerische Akademie der Wissenschaften",
                  year="1859", licence=LICENCE, credit=credit, url=RECORD, download_url=PDF,
                  rights=dict(uri=LICENCE_URI, evidence=RECORD, basis="Publisher expressly licenses this PDF CC BY 4.0."),
                  quality="Unproofread machine transcription", notes="Arabic printed text with German front matter.")
    variant = dict(id=BASE + "/ar-page-ocr", author=AID, work=WID, source=SID, variant="ar-page-ocr",
                   path=f"authors/{AID}/works/{WID}/{SID}/ar-page-ocr.txt", format="txt", language="ar",
                   licence=LICENCE, credit=credit, bytes=len(text), sha256=sha(text),
                   source_url=RECORD, rights_basis=source["rights"]["basis"],
                   source_scan_sha256=sha(raw), source_scan_url=PDF, page_coverage=quality,
                   quality=source["quality"],
                   notes=f"Scan indices, not printed pagination; {len(quality['review_pages'])} pages require review.")
    record = dict(id=variant["id"], author=author, work=work, source=source, variant=variant)
    audit = args.out / "receipt.json"
    audit.write_text(json.dumps(dict(record=record, pages=[{k: v for k, v in p.items() if k != "text"} for p in pages]),
                                ensure_ascii=False, indent=2))
    if args.publish and quality["pass_gate"]:
        publish_record(record, None, target, audit, args.out,
                       "Add page-indexed Arabic Averroes Müller 1859 e-text")
    else:
        print("No publication: review required or dry run", flush=True)


if __name__ == "__main__":
    main()
