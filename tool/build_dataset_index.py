"""Build the Pages reader index and a current, immutable dataset metadata index.

No corpus text is downloaded. The reader asset retains the exact reviewed
collection rows (including parser tickets and rights). Dataset-only records
are discovery metadata, never silently promoted to downloadable editions.
"""
import argparse
import gzip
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
    sha = json.loads(fetch(f"{HF}/api/datasets/{DATASET}/revision/main"))["sha"]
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


def build(site, commit, revision):
    if not REVISION.fullmatch(commit) or not REVISION.fullmatch(revision):
        raise ValueError("Build and dataset revisions must be full commit hashes")
    reader = reader_rows(ROOT / "packages/folio_import/lib/src/works")
    catalog = compact_catalog(*(dataset_rows(revision, t) for t in
                                ("authors", "works", "variants")), reader, revision,
                              sources=dataset_rows(revision, "sources"))
    assets = site / "assets"
    assets.mkdir(parents=True, exist_ok=True)
    reader_data = (f"crispfolio-reader-index-v1\t{commit}\n" +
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
