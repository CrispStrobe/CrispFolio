"""Build the Pages reader index and a current, immutable dataset metadata index.

No corpus payload is downloaded at build time. Existing collection tickets
are retained. Unmapped rights-cleared text gets a source-aware hash-verified
reading ticket for supported plain text, TEI, ALTO and Sefaria formats; other
source formats remain discovery metadata and are counted as unresolved.
"""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import re
import time
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
HF = "https://huggingface.co"
DATASET = "cstr/crispfolio-sources"
REVISION = re.compile(r"[a-f0-9]{40}")


def fetch(url):
    for attempt in range(3):
        try:
            with urlopen(url, timeout=90) as response:
                return response.read()
        except (OSError, TimeoutError):
            if attempt == 2:
                raise
            time.sleep(2 ** attempt)


def current_revision():
    # Scheduled revision checks only need the SHA, not the full dataset file list.
    sha = json.loads(fetch(f"{HF}/api/datasets/{DATASET}/revision/main?expand=sha"))["sha"]
    if not REVISION.fullmatch(sha):
        raise ValueError(f"Invalid dataset revision: {sha!r}")
    return sha


def reader_rows(directory):
    """Read the exact dispatcher mapping used by the app, including shards."""
    dispatcher = (directory / "works.dart").read_text(encoding="utf-8")
    imports = {alias: name for name, alias in re.findall(
        r"import '([^']+)' deferred as (\w+);", dispatcher)}
    entries = []
    for collection, expression in re.findall(
            r"case '([^']+)':[\s\S]*?return ([^;]+);", dispatcher):
        aliases = re.findall(r"(\w+)\.rows", expression)
        if not aliases:
            raise ValueError(f"No reader shards for {collection}")
        for alias in aliases:
            source = (directory / imports[alias]).read_text(encoding="utf-8")
            match = re.fullmatch(r"[\s\S]*?const rows = r'''\n([\s\S]*?)\n''';\s*", source)
            if not match:
                raise ValueError(f"Unexpected generated row format: {imports[alias]}")
            for row in match[1].split('\n'):
                if row:
                    cells = row.split("\t")
                    if len(cells) < 5 or not cells[0] or not cells[2].isdigit():
                        raise ValueError(f"Malformed reader row: {collection}: {row[:80]}")
                    entries.append((collection, row))
    if not entries:
        raise ValueError("No reviewed reader indexes")
    return entries


def dataset_rows(revision, table):
    data = fetch(f"{HF}/datasets/{DATASET}/resolve/{revision}/catalog/{table}.jsonl")
    rows = [json.loads(row) for row in data.splitlines() if row.strip()]
    if not rows:
        raise ValueError(f"Missing/empty catalog table {table}")
    return rows


def compact_catalog(authors, works, variants, reader, revision, sources=()):
    """Build an author/work/variant metadata snapshot without inventing readers."""
    names = {a["id"]: a.get("name") or a["id"] for a in authors}
    work_map = {w["id"]: w for w in works}
    reader_by_path = {}
    for _, row in reader:
        cells = row.split("\t")
        # A reviewed reader place may be an immutable dataset path plus pins.
        path = cells[6].split("|", 1)[0] if len(cells) > 6 else ""
        if path.startswith("authors/"):
            reader_by_path.setdefault(path, []).append(cells[0])
    source_rows = {r["id"]: [r.get("title"), r.get("edition"), r.get("translator"),
                              r.get("year"), r.get("publisher"), r.get("url")]
                   for r in sources}
    by_work = {}
    mapped = 0
    for v in variants:
        aid = v["author"]
        key = f'{aid}/{v["work"]}'
        path = v.get("path") or ""
        reading_ids = sorted(set(reader_by_path.get(path, [])))
        mapped += bool(reading_ids)
        by_work.setdefault(key, []).append([
            v["id"], path, v.get("language"), v.get("licence"), v.get("format"),
            v.get("bytes"), reading_ids, f'{key}/{v.get("source", "")}',
        ])
    # Retain catalogue-only works and variants whose parents have not yet been
    # enriched. A metadata row is not evidence that a reader parser exists.
    rows = []
    for key in sorted(work_map.keys() | by_work.keys()):
        w = work_map.get(key, {})
        aid = w.get("author") or key.split("/", 1)[0]
        rows.append([key, aid, names.get(aid, aid), w.get("title") or key,
                     by_work.get(key, [])])
    return {"schema": 1, "dataset": DATASET, "revision": revision,
            "columns": ["workId", "authorId", "author", "title", "variants"],
            "variantColumns": ["id", "path", "language", "licence", "format", "bytes", "readerIds", "sourceId"],
            "sourceColumns": ["title", "edition", "translator", "year", "publisher", "url"],
            "sources": source_rows,
            "counts": {"authors": len(names), "works": len(rows),
                       "variants": len(variants), "sources": len(source_rows), "exactReaderPathMatches": mapped,
                       "readerRows": len(reader)},
            "works": rows}


# Only licenses supported for this generic distribution lane. Legacy
# public_domain is the exact historical registry spelling, not a rights guess.
FALLBACK_LICENCES = {
    "public_domain": "LicenseRef-Public-Domain",
    "LicenseRef-Public-Domain": "LicenseRef-Public-Domain",
    "CC0-1.0": "CC0-1.0",
    "CC-BY-3.0": "CC-BY-3.0",
    "CC-BY-4.0": "CC-BY-4.0",
    "CC-BY-SA-3.0": "CC-BY-SA-3.0",
    "CC-BY-SA-4.0": "CC-BY-SA-4.0",
}


def dataset_parser(v):
    """Select only known textual payload formats; never infer arbitrary XML/JSON.

    TCP and DTA encode TEI in source-native filenames. Compressed TEI records
    use xml.gz as a format value, not just gz. ALTO is an actual OCR layer and
    must retain its page/line evidence through the dedicated importer.
    """
    path = v.get("path") or ""
    form = (v.get("format") or "").lower()
    source = v.get("source") or ""
    quality = str(v.get("quality") or "").lower()
    if form == "txt" and path.endswith(".txt"):
        if path.endswith("-wikitext.txt"):
            return None  # raw wiki navigation/markup is source evidence, not a reading
        # The commentary and sermon batches use the bare source ID and
        # put the ebook number in the filename. Both retain PG front matter.
        if source == "project-gutenberg" or source.startswith("project-gutenberg-"):
            return "gutenberg"
        return "plain"
    if form in {"tei", "xml", "gz", "gzip", "xml.gz", "tei.gz"}:
        if re.search(r"[.-]tei\.xml(?:\.gz)?$", path):
            return "tei"
        if path.endswith(".xml"):
            if (source in {"eebo-tcp", "ecco-tcp", "evans-tcp", "deutsches-textarchiv"}
                    and "tei p5 xml" in quality):
                return "tei-cited"
            if source.startswith("blb-") and path.endswith("-alto.xml") and "ocr" in quality:
                return "alto"
    if (form == "json" and path.endswith("-json.json") and source.startswith("sefaria-")
            and "transcription" in quality):
        return "sefaria"
    return None


def additional_reader_rows(authors, works, sources, variants, reader, revision):
    """Provide a conservative generic route for original, unmapped text bytes.

    Metadata is the rights gate, never a guess from an ancient author's death.
    The actual downloaded payload is SHA-256 verified before parsing in Dart.
    Non-text formats and ambiguous XML/JSON must use a reviewed importer.
    """
    names = {a["id"]: a.get("name") for a in authors}
    work_map = {w["id"]: w for w in works}
    source_map = {s["id"]: s for s in sources}
    mapped = set()
    for _, row in reader:
        cells = row.split("\t")
        if len(cells) >= 7:
            mapped.add(cells[6].split("|", 1)[0])
    rows = []
    seen = set(mapped)
    variants_by_path = {v.get("path"): v for v in variants}
    for v in variants:
        path = v.get("path") or ""
        if path in seen:
            continue
        aid = v["author"]
        wid = f'{aid}/{v["work"]}'
        sid = f'{wid}/{v["source"]}'
        w, source = work_map.get(wid), source_map.get(sid)
        licence = FALLBACK_LICENCES.get(v.get("licence"))
        if not (w and source and names.get(aid) and w.get("title") and licence
                and FALLBACK_LICENCES.get(source.get("licence")) == licence
                and v.get("credit") and (v.get("rights_basis") or source.get("rights"))
                and v.get("quality") and not (isinstance(source.get("rights"), dict)
                    and source["rights"].get("pass") is False)
                and re.fullmatch(r"[a-f0-9]{64}", v.get("sha256") or "")
                and isinstance(v.get("bytes"), int) and 0 < v["bytes"] <= 50_000_000
                and re.fullmatch(r"[a-z]{2,3}(?:-[a-zA-Z0-9]+)*", v.get("language") or "")
                and path.startswith(f"authors/{aid}/works/{v['work']}/{v['source']}/") and not re.search(r"[|\x00-\x20]", path)
                and ".." not in path.split("/")):
            continue
        parser = dataset_parser(v)
        if parser is None:
            continue
        # A newly derived OCR without a successful screen must not appear
        # as a reading edition simply because its filename ends in .txt.
        original = variants_by_path.get(v.get("derived_from"), {})
        conversion = (v.get("conversion_type") == "wikitext-reading-v1"
                      and v.get("conversion_verified") is True
                      and (v.get("derived_from") or "").endswith("-wikitext.txt")
                      and re.fullmatch(r"[a-f0-9]{64}", v.get("derived_from_sha256") or "")
                      and original.get("sha256") == v.get("derived_from_sha256")
                      and all(original.get(k) == v.get(k) for k in ("author", "work", "source", "language", "licence")))
        if (v.get("derived_from") or "pass_gate" in (v.get("page_coverage") or {})) and not (
                conversion or (v.get("page_coverage") or {}).get("pass_gate")):
            continue
        # Different editions are distinct even when their titles coincide.
        # Full digest of the path keeps the local ID stable across revisions.
        rid = "dataset-etext." + hashlib.sha256(path.encode()).hexdigest()
        edition = " · ".join(str(x) for x in
                             (source.get("edition") or source.get("title"),
                              source.get("translator"), source.get("year")) if x)
        description = " · ".join(str(x) for x in (v.get("quality"), v.get("notes")) if x)
        cells = [rid, v["language"], max(1, round(v["bytes"] / 1000)), names[aid], w["title"],
                 edition, f'{path}|{revision}|{v["sha256"]}', licence, v["credit"],
                 "plain", "", "", v["source"], description, source.get("url") or v.get("source_url") or "", parser]
        rows.append(("dataset-etext", "\t".join(re.sub(r"\s+", " ", str(c)).strip() for c in cells)))
        seen.add(path)
    return rows


def build(site, commit, revision):
    if not REVISION.fullmatch(commit) or not REVISION.fullmatch(revision):
        raise ValueError("Build and dataset revisions must be full commit hashes")
    reader = reader_rows(ROOT / "packages/folio_import/lib/src/works")
    authors, works, variants, sources = (dataset_rows(revision, t) for t in
                                         ("authors", "works", "variants", "sources"))
    extra = additional_reader_rows(authors, works, sources, variants, reader, revision)
    reader.extend(extra)
    catalog = compact_catalog(authors, works, variants, reader, revision, sources=sources)
    catalog["counts"]["genericEtextReaders"] = len(extra)
    assets = site / "assets"
    assets.mkdir(parents=True, exist_ok=True)
    reader_data = (f"crispfolio-reader-index-v2\t{commit}\t{revision}\n" +
                   "".join(f"{collection}\t{row}\n" for collection, row in reader)).encode()
    (assets / "reader-index.tsv.gz").write_bytes(gzip.compress(reader_data, compresslevel=6, mtime=0))
    target = site / "dataset-index"
    target.mkdir(parents=True, exist_ok=True)
    index_data = json.dumps(catalog, ensure_ascii=False, separators=(",", ":")).encode()
    (target / "catalog.json").write_bytes(index_data)
    (target / "summary.json").write_text(json.dumps({
        "dataset": DATASET, "revision": revision, "readerCommit": commit,
        **catalog["counts"]}, indent=2) + "\n", encoding="utf-8")
    print(f"Dataset {revision}: {catalog['counts']}; reader index "
          f"{len(reader_data):,} bytes uncompressed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision-only", action="store_true")
    parser.add_argument("--site", type=Path)
    parser.add_argument("--commit")
    parser.add_argument("--revision")
    args = parser.parse_args()
    revision = args.revision or current_revision()
    if args.revision_only:
        print(revision)
    else:
        if not args.site or not args.commit:
            parser.error("--site and --commit required")
        build(args.site, args.commit, revision)
