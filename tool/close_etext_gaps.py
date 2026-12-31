#!/usr/bin/env python3
"""Audit the entire pinned source catalogue, and transcribe cleared printed PDFs.

Never replace source scans or silently promote incomplete/rights-held witnesses.
The first extraction tranche is the seven explicitly cleared historical scans.
Only printed witnesses are eligible for automatic OCR publication; manuscript
transcriptions require a different, evaluated pipeline.
"""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
import csv
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile
import unicodedata

REPO = "cstr/crispfolio-sources"
PD = "LicenseRef-Public-Domain"
PDM = "https://creativecommons.org/publicdomain/mark/1.0"
ACO_ABOUT = "https://aco.dlib.nyu.edu/about"
ROOT = Path(__file__).resolve().parents[1]
TABLES = ("authors", "works", "sources", "variants")
TEXT_FORMATS = {"txt", "text", "xml", "tei", "xml.gz", "tei.gz", "html", "htm", "md", "epub", "json", "jsonl", "tsv", "csv"}
SCAN_FORMATS = {"pdf", "djvu", "djv", "tif", "tiff", "jpg", "jpeg", "png", "webp"}
OPEN_LICENCES = {PD, "CC0-1.0", "CC-BY-3.0", "CC-BY-4.0", "CC-BY-SA-3.0", "CC-BY-SA-4.0"}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read_rows(path):
    with Path(path).open(encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def write_rows(path, rows):
    with Path(path).open("w", encoding="utf-8") as f:
        for row in rows:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")


def key(row):
    return row["author"], row["work"], row["source"], row.get("language", "und")


def fmt(row):
    return str(row.get("format") or Path(row["path"]).suffix[1:]).lower()


def reader_paths(root):
    paths = set()
    for file in (root / "packages/folio_import/lib/src/works").glob("*.g.dart"):
        for line in file.read_text(encoding="utf-8").splitlines():
            cells = line.split("\t")
            if len(cells) >= 7 and cells[6].startswith("authors/"):
                paths.add(cells[6].split("|")[0])
    return paths


def reconcile(variants, reader, tree_paths=None):
    """Classify every variant, preserving exact source and language boundaries."""
    text_by_edition = defaultdict(list)
    for row in variants:
        if fmt(row) in TEXT_FORMATS and row.get("bytes", 0) > 0:
            text_by_edition[key(row)].append(row)
    result = []
    for row in variants:
        path, kind = row["path"], fmt(row)
        if tree_paths is not None and path not in tree_paths:
            status = "missing-payload"
        elif kind in SCAN_FORMATS:
            siblings = text_by_edition[key(row)]
            status = "scan-with-text-candidate" if siblings else "scan-only"
        elif path.endswith("-wikitext.txt"):
            derived = any(r.get("derived_from") == path and r.get("conversion_verified")
                          for r in text_by_edition[key(row)])
            status = "source-markup-with-reading" if derived else "source-markup-needs-conversion"
        elif kind in TEXT_FORMATS:
            status = "reader-mapped" if path in reader else "text-candidate-unmapped"
        else:
            status = "other-format-review"
        result.append(dict(status=status, path=path, id=row["id"], author=row["author"],
                           work=row["work"], source=row["source"], language=row.get("language"),
                           format=kind, licence=row.get("licence"), bytes=row.get("bytes"),
                           related_texts=[r["path"] for r in text_by_edition[key(row)]]
                           if kind in SCAN_FORMATS else []))
    if tree_paths is not None:
        known = {r["path"] for r in variants}
        for path in sorted(tree_paths - known):
            if path.startswith("authors/"):
                result.append(dict(status="uncatalogued-author-payload", path=path,
                                   format=Path(path).suffix.lower().lstrip(".")))
    return result


def normalized(text):
    text = unicodedata.normalize("NFC", text)
    return "\n".join(line.rstrip() for line in text.replace("\r", "").split("\n")).strip()


def script_stats(text, language):
    letters = [c for c in text if c.isalpha()]
    target = {"ar": "ARABIC", "he": "HEBREW", "de": "LATIN", "la": "LATIN",
              "en": "LATIN", "fr": "LATIN"}.get(language)
    wanted = sum(target is None or target in unicodedata.name(c, "") for c in letters)
    latin = sum("LATIN" in unicodedata.name(c, "") for c in letters)
    bad = sum(c == "\ufffd" or unicodedata.category(c) in {"Co", "Cs"} for c in text)
    return dict(letters=len(letters), target=wanted, latin=latin, bad=bad)


def viable(stats, language, *, mixed=True):
    # Front matter in Latin-script languages occurs in some Arabic/Hebrew editions.
    # Require the primary script at *edition* level below, not on every page.
    recognized = stats["target"]
    if mixed and language in {"ar", "he"}:
        recognized += stats["latin"]
    return (stats["letters"] >= 40 and recognized >= .75 * stats["letters"]
            and stats["bad"] == 0)


def command(*args, **kwargs):
    return subprocess.run(args, check=True, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, timeout=180, **kwargs).stdout


def page_ocr(pdf, page, lang, root, tessdata_dir=None):
    stem = root / f"page-{page:05d}"
    command("pdftoppm", "-f", str(page), "-l", str(page), "-r", "300", "-gray",
            "-singlefile", "-png", str(pdf), str(stem))
    # Keep both the reading text and word confidence from the same recognition pass.
    import os
    env = dict(os.environ, OMP_THREAD_LIMIT="1")
    model_args = ("--tessdata-dir", str(tessdata_dir)) if tessdata_dir else ()
    command("tesseract", str(stem) + ".png", str(stem), *model_args, "-l", lang,
            "--psm", "3", "-c", "tessedit_create_txt=1", "-c", "tessedit_create_tsv=1", env=env)
    text = normalized(stem.with_suffix(".txt").read_text(encoding="utf-8"))
    with stem.with_suffix(".tsv").open(encoding="utf-8") as f:
        words = [(float(r["conf"]), len(r["text"])) for r in csv.DictReader(f, delimiter="\t")
                 if r.get("text", "").strip() and float(r["conf"]) >= 0]
    confidence = round(sum(c * n for c, n in words) / max(1, sum(n for _, n in words)), 1)
    for path in (stem.with_suffix(".png"), stem.with_suffix(".txt"), stem.with_suffix(".tsv")):
        path.unlink()
    return text, confidence


def extract(pdf, language, workers=4, *, primary_ocr=False, arabic_tessdata=None):
    info = command("pdfinfo", str(pdf)).decode("utf-8", errors="replace")
    pages = int(re.search(r"^Pages:\s+(\d+)", info, re.M)[1])
    raw = command("pdftotext", "-enc", "UTF-8", str(pdf), "-").decode("utf-8")
    layers = raw.split("\f")
    if len(layers) == pages + 1 and not layers[-1].strip():
        layers.pop()
    if len(layers) != pages:
        layers = [command("pdftotext", "-f", str(i), "-l", str(i), "-enc", "UTF-8",
                          str(pdf), "-").decode("utf-8").replace("\f", "") for i in range(1, pages + 1)]
    languages = {"ar": "ara+deu+eng", "he": "heb+deu+eng", "de": "deu+frk+eng", "la": "lat+eng"}
    lang = languages.get(language, "eng")
    with tempfile.TemporaryDirectory() as tmp:
        def extract_one(item):
            i, layer = item
            text = normalized(layer)
            stats = script_stats(text, language)
            if viable(stats, language, mixed=False) and stats["target"] >= 150:
                return dict(page=i, method="pdf-text-layer", confidence=None, text=text,
                            status="candidate", **stats)
            try:
                primary = {"ar": "ara", "he": "heb"}.get(language) if primary_ocr else None
                text, confidence = page_ocr(pdf, i, primary or lang, Path(tmp),
                                            arabic_tessdata if primary == "ara" else None)
                if primary and not (viable(script_stats(text, language), language, mixed=False) and confidence >= 65):
                    # Preserve a second recognition result for uncertain pages
                    # (including multilingual front matter), but mark it for review.
                    alternative, other_conf = page_ocr(pdf, i, lang, Path(tmp))
                    if other_conf > confidence:
                        text, confidence = alternative, other_conf
                    return dict(page=i, method="script-profile-fallback", confidence=confidence,
                                text=text, status="review", **script_stats(text, language))
            except (subprocess.SubprocessError, OSError, ValueError) as err:
                return dict(page=i, method="ocr", confidence=None, text="", status="failed",
                            error=type(err).__name__, **script_stats("", language))
            stats = script_stats(text, language)
            status = "candidate" if viable(stats, language, mixed=not bool(primary)) and confidence >= 65 else "review"
            method = "tesseract-primary-script" if primary else "tesseract"
            return dict(page=i, method=method, confidence=confidence, text=text, status=status, **stats)
        with ThreadPoolExecutor(max_workers=workers) as pool:
            result = list(pool.map(extract_one, enumerate(layers, 1)))
    return result


def quality_gate(pages, language):
    """Conservative screening, NOT a proofread transcription or CER evaluation."""
    count = len(pages)
    good = sum(p["status"] == "candidate" for p in pages)
    letters = sum(p["letters"] for p in pages)
    primary = sum(p["target"] for p in pages)
    suspect = [p["page"] for p in pages if p["status"] != "candidate"]
    # A provisional reading text may contain explicitly marked doubtful or
    # blank pages, but not a silent gap or a failed recognition process.
    # "pass_gate" means usable rough OCR, NEVER verified completeness.
    interior = [p for p in pages[2:-2] if p["status"] != "candidate"]
    good_letters = sum(p["letters"] for p in pages if p["status"] == "candidate")
    return dict(pages=count, candidate_pages=good, review_pages=suspect,
                primary_script_letters=primary, letters=letters,
                complete_screening=bool(count and not interior),
                pass_gate=bool(count and good / count >= .90 and good_letters >= .90 * letters
                               and primary >= 1000 and primary >= .50 * letters
                               and not any(p["status"] == "failed" for p in pages)))



def page_text(pages):
    return "\n\n".join(
        f"[Scan page {p['page']}" + ("; OCR needs review]" if p["status"] != "candidate" else "]")
        + "\n" + (p["text"] or "[No text recognised — check scan]") for p in pages) + "\n"


def staged_variant(old, path, text, quality, rights_basis=None):
    data = text.encode("utf-8")
    variant = Path(path).stem
    return dict(old, id="/".join([old["author"], old["work"], old["source"], variant]),
                variant=variant, path=path, format="txt", licence=PD, bytes=len(data), sha256=sha(data),
                quality="Unproofread machine transcription; page-indexed; automated screening only",
                notes="Derived from exact rights-cleared scan " + old["path"]
                      + "; source SHA-256 " + old["sha256"]
                      + "; scan page labels are image indices, not printed pagination. "
                      + f"{len(quality.get('review_pages', []))} scan pages require review.",
                derived_from=old["path"], derived_from_sha256=old["sha256"],
                rights_basis=rights_basis or "The exact printed source is rights-cleared in the historical witness registry (Public Domain Mark); the new transcription is machine-generated from that scan.",
                page_coverage=quality)


def catalogued_print_candidates(variants, sources, existing):
    """Newly ingested prints can join an explicitly rights-cleared OCR lane.

    No filename or author age is a license. A catalogued scan has to carry
    a matching PD source record, clear item-level evidence, and a declared
    historical print facsimile quality label. Manuscripts stay separate.
    """
    by_source = {r["id"]: r for r in sources}
    paired = {key(r) for r in variants if fmt(r) in TEXT_FORMATS and r.get("bytes", 0) > 0}
    paired_scans = {r.get("same_edition_as") for r in variants if fmt(r) in TEXT_FORMATS}
    # The explicitly documented same-edition reconciliation may be queued.
    if any(r["path"].endswith("/dieterici-1892-german/de-page-ocr.txt") for r in variants):
        paired_scans.add("authors/al-farabi/works/philosophical-treatises/internet-archive-b24856630/de-facsimile.pdf")
    for v in variants:
        if (v["path"] in existing or v["path"] in paired_scans or key(v) in paired
                or fmt(v) != "pdf" or not v["path"].endswith("-facsimile.pdf")
                or v.get("licence") not in {PD, "public_domain"}
                or v.get("language") not in {"ar", "he", "de", "la", "fr", "en"}
                or not re.fullmatch(r"[a-f0-9]{64}", v.get("sha256") or "")
                or not isinstance(v.get("bytes"), int) or v["bytes"] <= 0):
            continue
        source = by_source.get("/".join(key(v)[:3])) or {}
        rights = source.get("rights") or {}
        if not isinstance(rights, dict):
            continue
        if source.get("licence") not in {PD, "public_domain"}:
            continue
        basis = str(rights.get("basis", ""))
        year = str(source.get("year", ""))
        exact_print = (re.fullmatch(r"(?:1[5-8]\d{2}|19[0-2]\d|1930)", year)
                       and "historical print facsimile" in str(source.get("quality", "")).lower()
                       and (str(rights.get("uri") or "").rstrip("/") == PDM or PDM in basis))
        # The separately reviewed ALP round-2 register has explicit source
        # evidence from ACO's public-domain printed-book collection. Do not
        # extend this rule to unrelated digitizations or manuscripts.
        aco_print = (str(source.get("source", "")).startswith("arabic-collections-online-")
                     and str(source.get("url", "")).startswith("https://aco.dlib.nyu.edu/book/")
                     and source.get("source_kind") == "digital_facsimile"
                     and ACO_ABOUT in basis and "public-domain Arabic books" in basis
                     and re.fullmatch(r"(?:19[0-2]\d|1930)(?:[–-](?:19[0-2]\d|1930)|\?)?", year)
                     and v.get("language") == "ar"
                     and "historical facsimile" in str(v.get("quality", "")).lower())
        if not (exact_print or aco_print):
            continue
        yield dict(path=v["path"], language=v["language"], bytes=v["bytes"],
                   sha256=v["sha256"], rights_uri=ACO_ABOUT if aco_print else PDM, identifier=source["source"],
                   source=source["source"], rights_basis=rights.get("basis") or str(rights))



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("gap-report"))
    parser.add_argument("--revision")
    parser.add_argument("--extract", action="store_true")
    parser.add_argument("--publish", action="store_true",
                        help="Publish only passing text derivatives; never publish review failures")
    parser.add_argument("--workers", type=int, default=4)
    parser.add_argument("--primary-ocr", action="store_true", help="Use tested primary-script OCR, flag mixed-profile fallback")
    parser.add_argument("--arabic-tessdata", type=Path, help="Directory with exact reviewed Arabic OCR model")
    parser.add_argument("--only-author", action="append", default=[], help="Limit extraction to named author ID(s), not the audit")
    args = parser.parse_args()
    if args.publish and not args.extract:
        parser.error("--publish requires --extract")
    from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd
    api = HfApi()
    revision = args.revision or api.dataset_info(REPO).sha
    args.out.mkdir(parents=True, exist_ok=True)

    def download(path):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision))

    tables = {name: read_rows(download(f"catalog/{name}.jsonl")) for name in TABLES}
    full_tree = set(api.list_repo_files(REPO, repo_type="dataset", revision=revision))
    mapped = reader_paths(ROOT)
    generic_count = 0
    reader_ledger = []
    # When the web reader-index builder is present, audit the same generic
    # admission rules that the Pages build uses, not just compiled shards.
    try:
        from build_dataset_index import additional_reader_rows, reader_gap_ledger, reader_rows
    except ImportError:
        pass
    else:
        generated = reader_rows(ROOT / "packages/folio_import/lib/src/works")
        extra = additional_reader_rows(tables["authors"], tables["works"], tables["sources"],
                                       tables["variants"], generated, revision)
        generic_count = len(extra)
        reader_ledger = reader_gap_ledger(tables['authors'], tables['works'], tables['sources'],
                                          tables['variants'], generated + extra)
        write_rows(args.out / 'reader-admission-ledger.jsonl', reader_ledger)
        mapped.update(row.split("\t")[6].split("|")[0] for _, row in extra)
    gaps = reconcile(tables["variants"], mapped, full_tree)
    write_rows(args.out / "gaps.jsonl", gaps)
    manifests = read_rows(download("manifest.jsonl"))
    manifest_paths = {r["variant"]["path"] for r in manifests if isinstance(r.get("variant"), dict)
                      and r["variant"].get("path")}
    variant_paths = {r["path"] for r in tables["variants"]}
    summary = dict(revision=revision, counts=dict(Counter(r["status"] for r in gaps)),
                   total_variants=len(tables["variants"]), generic_reader_mappings=generic_count,
                   reader_admission_status_counts=dict(Counter(r['status'] for r in reader_ledger)),
                   pdfs=sum(fmt(r) == "pdf" for r in tables["variants"]),
                   unmapped_text_formats=dict(Counter(r["format"] for r in gaps
                                                     if r["status"] == "text-candidate-unmapped")),
                   orphan_formats=dict(Counter(r["format"] for r in gaps
                                             if r["status"] == "uncatalogued-author-payload")),
                   manifest_only=len(manifest_paths - variant_paths),
                   variant_only=len(variant_paths - manifest_paths),
                   uncatalogued_pdfs=[r["path"] for r in gaps
                                      if r["status"] == "uncatalogued-author-payload" and r["format"] == "pdf"])
    write_rows(args.out / "manifest-only.jsonl", [{"path": p} for p in sorted(manifest_paths - variant_paths)])
    write_rows(args.out / "variant-only.jsonl", [{"path": p} for p in sorted(variant_paths - manifest_paths)])
    print("GAP AUDIT", json.dumps({k: v for k, v in summary.items() if k != "uncatalogued_pdfs"},
                                  ensure_ascii=False), flush=True)
    print("UNCATALOGUED PDFS", len(summary["uncatalogued_pdfs"]), flush=True)
    for path in summary["uncatalogued_pdfs"]:
        if re.search(r"averro|farabi|rusd|rushd|ikhwan|dieterici", path, re.I):
            print("PRIORITY ORPHAN PDF", path, flush=True)
    (args.out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    if not args.extract:
        return

    registry = json.loads((ROOT / "tool/historical_islamic_works.json").read_text())
    # New external witnesses are acquired separately after item-level rights checks.
    candidates = {r["path"]: r for r in registry["documents"]}
    by_path = {r["path"]: r for r in tables["variants"]}
    for item in catalogued_print_candidates(tables["variants"], tables["sources"], candidates):
        candidates[item["path"]] = item
    planned = sorted(candidates.values(), key=lambda r: (not r["source"].startswith("dieterici"), r["path"]))
    staged = []
    reports = []
    for item in planned:
        path = item["path"]
        old = by_path.get(path)
        # Exact byte and rights evidence from the repo's audited registry.
        if args.only_author and (not old or old["author"] not in args.only_author):
            continue
        if (not old or item["rights_uri"] not in {PDM, ACO_ABOUT} or old.get("licence") not in {PD, "public_domain"}
                or old.get("sha256") != item["sha256"] or old.get("bytes") != item["bytes"]):
            reports.append(dict(path=path, status="rights-or-catalogue-hold",
                                catalogued=old is not None, catalog_licence=old.get("licence") if old else None,
                                digest_matches=bool(old and old.get("sha256") == item["sha256"]),
                                bytes_match=bool(old and old.get("bytes") == item["bytes"])))
            print("HOLD", json.dumps(reports[-1], ensure_ascii=False), flush=True)
            continue
        if item["identifier"].startswith("mscodex"):
            reports.append(dict(path=path, status="handwritten-manuscript-review"))
            continue
        target = path.removesuffix("-facsimile.pdf") + "-page-ocr.txt"
        if target in by_path or target in full_tree:
            reports.append(dict(path=path, status="already-derived-or-path-collision"))
            continue
        print("EXTRACT", path, flush=True)
        pdf = download(path)
        if sha(pdf.read_bytes()) != old["sha256"]:
            raise ValueError(f"PDF digest mismatch: {path}")
        try:
            pages = extract(pdf, item["language"], args.workers, primary_ocr=args.primary_ocr,
                            arabic_tessdata=args.arabic_tessdata)
        except (subprocess.SubprocessError, OSError, ValueError) as err:
            reports.append(dict(path=path, status="extraction-error", error=str(err)[:300]))
            print("EXTRACTION ERROR", path, type(err).__name__, flush=True)
            continue
        quality = quality_gate(pages, item["language"])
        quality["ocr_profile"] = "primary-script" if args.primary_ocr else "multilingual"
        if args.arabic_tessdata and item["language"] == "ar":
            quality["arabic_model_sha256"] = sha((args.arabic_tessdata / "ara.traineddata").read_bytes())
        output = args.out / target
        output.parent.mkdir(parents=True, exist_ok=True)
        text = page_text(pages)
        output.write_text(text, encoding="utf-8")
        page_audit = output.with_suffix(".pages.json")
        page_audit.write_text(json.dumps([dict((k, v) for k, v in p.items() if k != "text")
                                          for p in pages], ensure_ascii=False, indent=2))
        variant = staged_variant(old, target, text, quality, item.get("rights_basis"))
        report = dict(path=path, target=target, status="screened" if quality["pass_gate"] else "needs-ocr-review",
                      quality=quality, sha256=variant["sha256"], bytes=variant["bytes"])
        reports.append(report)
        print("EXTRACTION", json.dumps(report, ensure_ascii=False), flush=True)
        (args.out / "extractions.json").write_text(json.dumps(reports, ensure_ascii=False, indent=2))
        if quality["pass_gate"]:
            staged.append((variant, output, page_audit))
    (args.out / "extractions.json").write_text(json.dumps(reports, ensure_ascii=False, indent=2))
    if not args.publish or not staged:
        print("PUBLISHABLE", len(staged), flush=True)
        return
    # Refresh the metadata after a potentially long OCR job. Other ingest
    # lanes may have published while we were processing. Recheck every source
    # digest and rights against the new parent before atomically merging rows.
    from huggingface_hub.utils import HfHubHTTPError
    for attempt in range(5):
        parent = api.dataset_info(REPO).sha
        def current(path):
            return read_rows(Path(hf_hub_download(REPO, path, repo_type="dataset", revision=parent)))
        variants = current("catalog/variants.jsonl")
        manifests = current("manifest.jsonl")
        current_by_path = {r["path"]: r for r in variants}
        by_manifest = {r["variant"]["path"]: r for r in manifests
                       if isinstance(r.get("variant"), dict) and r["variant"].get("path")}
        operations = []
        added = []
        for variant, output, page_audit in staged:
            old = current_by_path.get(variant["derived_from"])
            if (not old or old["sha256"] != variant["derived_from_sha256"]
                    or old.get("licence") not in {PD, "public_domain"}):
                raise ValueError("Source rights or bytes changed during extraction")
            existing = current_by_path.get(variant["path"])
            if existing:
                if existing.get("sha256") != variant["sha256"]:
                    raise ValueError("Existing e-text differs; refusing overwrite")
                continue
            if api.file_exists(REPO, variant["path"], repo_type="dataset", revision=parent):
                raise ValueError("Uncatalogued payload already exists; refusing overwrite")
            origin = by_manifest[variant["derived_from"]]
            manifests.append(dict(origin, id=variant["id"], variant=variant))
            variants.append(variant)
            added.append(variant)
            operations.append(CommitOperationAdd(path_in_repo=variant["path"], path_or_fileobj=output))
            operations.append(CommitOperationAdd(path_in_repo="audit/pdf-etext-pages/" + variant["sha256"] + ".json",
                                                 path_or_fileobj=page_audit))
        if not added:
            print("Already published exact screened derivatives", flush=True)
            return
        for name, rows in (("catalog/variants.jsonl", variants), ("manifest.jsonl", manifests)):
            local = args.out / Path(name).name
            write_rows(local, sorted(rows, key=lambda x: x["id"]))
            operations.append(CommitOperationAdd(path_in_repo=name, path_or_fileobj=local))
        receipt = args.out / "published-receipt.json"
        receipt.write_text(json.dumps(dict(parent=parent, extraction_revision=revision, variants=added,
                                           reports=reports), ensure_ascii=False, indent=2))
        operations.append(CommitOperationAdd(path_in_repo="audit/pdf-etext-" + sha(receipt.read_bytes()) + ".json",
                                             path_or_fileobj=receipt))
        try:
            commit = api.create_commit(REPO, repo_type="dataset", operations=operations, parent_commit=parent,
                                       commit_message="Add screened page-indexed e-texts from cleared historical PDFs")
        except HfHubHTTPError as err:
            if err.response is None or err.response.status_code not in (409, 412) or attempt == 4:
                raise
            continue
        print("PUBLISHED", commit.oid, "variants", len(added), flush=True)
        return


if __name__ == "__main__":
    main()
