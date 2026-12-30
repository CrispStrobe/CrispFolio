#!/usr/bin/env python3
"""Acquire the public-domain Wellcome 1892 German al-Farabi edition as e-text.

Exact digitization: Wellcome b24856630 / Commons file with the same SHA-1.
This includes multiple treatises, not a complete collected works edition.
The PDF is fetched only for extraction and is not mirrored into the dataset.
"""
import argparse
import hashlib
import json
from pathlib import Path
import tempfile
from urllib.error import URLError
from urllib.parse import urlencode, quote
from xml.etree import ElementTree as ET

from close_etext_gaps import (REPO, PD, PDM, TABLES, extract, quality_gate, page_text, sha,
                              read_rows, write_rows, script_stats, viable)
from mirror_medieval_texts import fetch, storage_copy

IDENTIFIER = "b24856630"
PDF = "b24856630.pdf"
PDF_SHA1 = "8da80ab1d6dd8bd3eb96a5f7e1f61b83ea6fe5df"
PDF_BYTES = 10618000
WELLCOME = "https://identity.wellcomecollection.org/works/byqgenay"
COMMONS = "https://commons.wikimedia.org/wiki/File:Alf%C4%81r%C4%81b%C4%AB%27s_philosophische_Abhandlungen_(IA_b24856630).pdf"
DOWNLOAD = "https://archive.org/download/b24856630/b24856630.pdf"
AUTHOR = "al-farabi"
WORK = "philosophische-abhandlungen"
SOURCE = "dieterici-1892-german"
TITLE = "Philosophische Abhandlungen (Dieterici collection)"
PATH = f"authors/{AUTHOR}/works/{WORK}/{SOURCE}/de-page-ocr.txt"
SOURCE_ID = f"{AUTHOR}/{WORK}/{SOURCE}"
VARIANT_ID = SOURCE_ID + "/de-page-ocr"


def item_metadata():
    md = json.loads(fetch("https://archive.org/metadata/" + IDENTIFIER, "archive.org"))
    metadata = md["metadata"]
    if (metadata.get("identifier") != IDENTIFIER
            or str(metadata.get("access-restricted-item", "false")).lower() not in ("false", "0", "none", "")
            or "1892" not in str(metadata.get("date", ""))):
        raise ValueError("Wellcome item identity/access/date changed")
    return md


def acquire_pdf(md):
    files = [f for f in md["files"] if f.get("name") == PDF and not f.get("private")
             and f.get("sha1") == PDF_SHA1 and int(f.get("size", 0)) == PDF_BYTES]
    if len(files) == 1:
        try:
            raw = fetch(DOWNLOAD, "archive.org")
        except URLError:
            raw = storage_copy(md, IDENTIFIER, PDF)
    else:
        # IA can regenerate its PDF derivative. Commons preserves the exact
        # reviewed PD-labelled file, so use that rather than an altered copy.
        query = urlencode(dict(action="query", format="json", prop="imageinfo",
                               iiprop="url|sha1|size|extmetadata",
                               titles="File:Alfārābī's philosophische Abhandlungen (IA b24856630).pdf"))
        data = json.loads(fetch("https://commons.wikimedia.org/w/api.php?" + query, "wikimedia.org"))
        info = next(iter(data["query"]["pages"].values()))["imageinfo"][0]
        if (info["sha1"] != PDF_SHA1 or info["size"] != PDF_BYTES
                or info["extmetadata"]["LicenseShortName"]["value"].lower() != "public domain"):
            raise ValueError("Commons rights or exact scan changed")
        raw = fetch(info["url"], "wikimedia.org")
    if len(raw) != PDF_BYTES or hashlib.sha1(raw).hexdigest() != PDF_SHA1 or not raw.startswith(b"%PDF-"):
        raise ValueError("The PDF payload changed")
    return raw


def djvu_pages(raw):
    root = ET.fromstring(raw)
    pages = []
    for i, obj in enumerate(root.iter("OBJECT"), 1):
        paragraphs = []
        for paragraph in obj.iter("PARAGRAPH"):
            lines = [" ".join((w.text or "").strip() for w in line.iter("WORD")).strip()
                     for line in paragraph.iter("LINE")]
            if any(lines):
                paragraphs.append("\n".join(lines))
        text = "\n\n".join(paragraphs)
        stats = script_stats(text, "de")
        status = "candidate" if viable(stats, "de") else "review"
        pages.append(dict(page=i, method="upstream-djvu-ocr", confidence=None, text=text,
                          status=status, **stats))
    if len(pages) != 288:
        raise ValueError(f"OCR leaf count differs from the documented 288-image witness: {len(pages)}")
    return pages


def acquire_upstream_ocr(md):
    matches = [f for f in md["files"] if f.get("name") == IDENTIFIER + "_djvu.xml"
               and not f.get("private") and f.get("sha1")
               and 1000 < int(f.get("size", 0)) <= 64_000_000]
    if len(matches) != 1:
        return None
    item = matches[0]
    url = f"https://archive.org/download/{IDENTIFIER}/" + quote(item["name"], safe="")
    try:
        raw = fetch(url, "archive.org")
    except URLError:
        raw = storage_copy(md, IDENTIFIER, item["name"])
    if len(raw) != int(item["size"]) or hashlib.sha1(raw).hexdigest() != item["sha1"]:
        raise ValueError("Upstream OCR checksum differs")
    return raw, url, djvu_pages(raw)


def receipt(raw, pages, payload_kind="pdf", payload_url=DOWNLOAD):
    quality = quality_gate(pages, "de")
    credit = "Al-Fārābī; German translation by Friedrich Dieterici, Leiden: E. J. Brill, 1892. Digitized by Wellcome Collection via Internet Archive; new unproofread OCR."
    rights = dict(uri=PDM, evidence=[WELLCOME, COMMONS],
                  basis="Wellcome marks the exact 1892 edition Public Domain Mark; Commons identifies the matching PD scan by SHA-1. No modern edition is used.")
    author = dict(id=AUTHOR, name="Al-Farabi", works_path=f"authors/{AUTHOR}/works")
    work = dict(id=f"{AUTHOR}/{WORK}", author=AUTHOR, work=WORK, title=TITLE,
                directory=f"authors/{AUTHOR}/works/{WORK}")
    source = dict(id=SOURCE_ID, author=AUTHOR, work=WORK, source=SOURCE,
                  title="Alfārābī's philosophische Abhandlungen", edition="Leiden: E. J. Brill, 1892 (German translation)",
                  publisher="E. J. Brill", year="1892", translator="Friedrich Dieterici",
                  licence=PD, credit=credit, url=WELLCOME, download_url=DOWNLOAD, rights=rights,
                  quality="Unproofread machine transcription of exact printed German edition",
                  notes="Collection of treatises. Scan-page indices are not printed page numbers.")
    text = page_text(pages).encode("utf-8")
    variant = dict(id=VARIANT_ID, author=AUTHOR, work=WORK, source=SOURCE, variant="de-page-ocr",
                   path=PATH, language="de", format="txt", licence=PD, credit=credit,
                   bytes=len(text), sha256=sha(text), quality=source["quality"],
                   source_url=WELLCOME, rights_basis=rights["basis"],
                   source_payload_kind=payload_kind, source_payload_sha256=sha(raw),
                   source_payload_url=payload_url, source_payload_sha1=hashlib.sha1(raw).hexdigest(),
                   source_scan_sha1=PDF_SHA1, source_scan_url=COMMONS,
                   page_coverage=quality, notes=source["notes"])
    translation = dict(id=VARIANT_ID, author="Al-Farabi", work=TITLE, language="de",
                       translator="Friedrich Dieterici", source=SOURCE, edition=source["edition"], licence=PD)
    return dict(id=VARIANT_ID, author=author, work=work, source=source, variant=variant), translation, text


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("dieterici-report"))
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    md = item_metadata()
    upstream = None
    try:
        upstream = acquire_upstream_ocr(md)
    except (ValueError, URLError, ET.ParseError) as err:
        print("Upstream page OCR unavailable:", type(err).__name__, str(err), flush=True)
    if upstream and quality_gate(upstream[2], "de")["pass_gate"]:
        raw, url, pages = upstream
        record, translation, text = receipt(raw, pages, "djvu-xml", url)
    else:
        raw = acquire_pdf(md)
        with tempfile.TemporaryDirectory() as tmp:
            pdf = Path(tmp) / PDF
            pdf.write_bytes(raw)
            pages = extract(pdf, "de")
        record, translation, text = receipt(raw, pages)
    v = record["variant"]
    target = args.out / "de-page-ocr.txt"
    target.write_bytes(text)
    audit = args.out / "receipt.json"
    audit.write_text(json.dumps(dict(record=record, translation=translation,
                                     pages=[{k: val for k, val in p.items() if k != "text"} for p in pages]),
                                ensure_ascii=False, indent=2))
    print("DIETERICI", json.dumps(v["page_coverage"]), flush=True)
    if not args.publish or not v["page_coverage"]["pass_gate"]:
        print("No publication: review required or dry run", flush=True)
        return
    publish_record(record, translation, target, audit, args.out,
                   "Add page-indexed German al-Farabi Dieterici 1892 e-text")


def publish_record(record, translation, target, audit, out, message):
    v = record["variant"]
    from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd
    api = HfApi()
    parent = api.dataset_info(REPO).sha
    def rows(path):
        return read_rows(Path(hf_hub_download(REPO, path, repo_type="dataset", revision=parent)))
    if api.file_exists(REPO, v["path"], repo_type="dataset", revision=parent):
        raise ValueError("Existing payload: do not overwrite")
    updates = []
    for name in (*TABLES, *(( "translations",) if translation else ())):
        path = f"catalog/{name}.jsonl"
        table = rows(path)
        key = name[:-1] if name != "translations" else None
        new = record[key] if key else translation
        existing = next((r for r in table if r.get("id") == new["id"]), None)
        if existing:
            if name in {"authors", "works"}:
                if existing.get("id") != new["id"]:
                    raise ValueError("Unexpected identity collision")
                record[key] = existing
                continue
            raise ValueError("Source/variant collision")
        table.append(new)
        dest = out / f"{name}.jsonl"
        write_rows(dest, sorted(table, key=lambda x: x["id"]))
        updates.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=dest))
    manifests = rows("manifest.jsonl")
    manifests.append(record)
    manifest = out / "manifest.jsonl"
    write_rows(manifest, sorted(manifests, key=lambda x: x["id"]))
    updates += [CommitOperationAdd(path_in_repo=v["path"], path_or_fileobj=target),
                CommitOperationAdd(path_in_repo="manifest.jsonl", path_or_fileobj=manifest),
                CommitOperationAdd(path_in_repo="audit/historical-etext-" + sha(audit.read_bytes()) + ".json", path_or_fileobj=audit)]
    result = api.create_commit(REPO, repo_type="dataset", parent_commit=parent,
                               operations=updates, commit_message=message)
    print("PUBLISHED ETEXT", result.oid, v["path"], v["sha256"], flush=True)


if __name__ == "__main__":
    main()
