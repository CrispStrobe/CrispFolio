"""Build the Pages reader index and a current, immutable dataset metadata index.

No corpus payload is downloaded at build time. Existing collection tickets
are retained. Unmapped rights-cleared text gets a source-aware hash-verified
reading ticket for supported plain text, TEI, ALTO and Sefaria formats; other
source formats remain discovery metadata and are counted as unresolved.
"""
import argparse
import gzip
import hashlib
from functools import lru_cache
import json
from collections import Counter, defaultdict
from pathlib import Path
import re
import time
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
HF = "https://huggingface.co"
DATASET = "cstr/crispfolio-sources"
REVISION = re.compile(r"[a-f0-9]{40}")
OPENITI_LICENCE = "CC-BY-NC-SA-4.0"
SCAN_FORMATS = {"pdf", "djvu", "djv", "tif", "tiff", "jpg", "jpeg", "png", "webp"}


def reviewed_openiti():
    """Only specifically reviewed ALP acquisition records, with exact source URLs and bytes."""
    registry = []
    for name in ("arabico_latin_round3.json", "arabico_latin_round4_openiti.json"):
        registry.extend(json.loads((ROOT / "tool" / name).read_text(encoding="utf-8")))
    return {f"authors/{r['author']}/works/{r['work']}/openiti-{r['item'].lower().replace('_', '-')}/ar-openiti-markdown.txt": r
            for r in registry if r.get("provider") == "openiti"}


def openiti_licence(v, source, reviewed):
    r = reviewed.get(v.get("path"))
    rev = v.get("source_revision") or ""
    if not (r and source and REVISION.fullmatch(rev)
            and f"/RELEASE/{rev}/data/" in r["url"]
            and v.get("language") == "ar"
            and v.get("sha256") == v.get("source_sha256") == r["sha256"]
            and v.get("bytes") == r["bytes"]
            and v.get("source_url") == source.get("download_url") == r["url"]
            and source.get("url") == v.get("attribution_url") == r["meta_url"]
            and v.get("licence") == source.get("licence") == OPENITI_LICENCE
            and v.get("licence_tier") == "B" and v.get("store_eligible") is False
            and v.get("commercial_training_candidate") is False
            and v.get("credit") == source.get("credit") == r["credit"]
            and "https://kitab-project.org/docs/openITI" in str(v.get("rights_basis", ""))
            and "https://kitab-project.org/docs/openITI" in str(source.get("rights", ""))):
        return None
    return OPENITI_LICENCE


@lru_cache(maxsize=1)
def _van_dyck_pins():
    """Only the individually verified Arabic VPL slices, never the other registry entries."""
    registry = json.loads((ROOT / "tool" / "arabic_vocalized_works.json").read_text(encoding="utf-8"))
    return {r["file"]: r for r in registry["works"] if r["source_id"] == "ebible-van-dyck"}


def _verified_van_dyck(v, source, work):
    # The mirror omitted rights_basis and rights. eBible identifies this exact
    # edition as public domain at https://ebible.org/arb-vd/copyright.htm.
    # tool/mirror_vocalized.py checks the notice, the VPL and all 66 slices.
    pin = _van_dyck_pins().get(v.get("path"))
    return bool(pin and
                v.get("author") == source.get("author") == pin["author_id"] == "bible" and
                v.get("work") == source.get("work") == pin["work_id"] and
                v.get("source") == source.get("source") == pin["source_id"] and
                v.get("variant") == pin["variant_id"] == "ar-vpl" and
                v.get("id") == source["id"] + "/ar-vpl" and
                v.get("language") == pin["language"] == "ar" and
                v.get("format") == pin["format"] == "txt" and
                v.get("licence") == source.get("licence") == pin["licence"] == "LicenseRef-Public-Domain" and
                v.get("source_url") == source.get("url") == pin["source_url"] ==
                "https://ebible.org/Scriptures/arb-vd_vpl.zip" and
                work.get("title") == pin["title"] and source.get("title") == pin["edition_title"] and
                source.get("collection") == "arabic-vocalized" and
                v.get("credit") == source.get("credit") == pin["credit"] and
                v.get("quality") == source.get("quality") == pin["quality"] and
                v.get("notes") == source.get("notes") == pin["notes"] and
                v.get("bytes") == pin["bytes"] and v.get("sha256") == pin["sha256"] and
                "rights" not in source and "rights_basis" not in v)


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


def catalogue_review(authors, works, sources, variants, reader):
    """Report ambiguous keys and incomplete joins without merging similar titles."""
    issues = []
    def report(reason, key):
        issues.append({"reason": reason, "key": key})

    def keys(table, rows, field="id"):
        counts = Counter(row.get(field) for row in rows)
        for key, n in counts.items():
            if not key:
                report("missing-" + table, None)
            elif n > 1:
                report("duplicate-" + table, key)
        return counts

    author_ids = keys("author", authors)
    work_ids = keys("work", works)
    source_ids = keys("source", sources)
    keys("variant", variants)
    paths = keys("path", variants, "path")
    for work in works:
        aid = work["id"].split("/", 1)[0]
        if aid not in author_ids or work.get("author", aid) != aid:
            report("work-author-mismatch", work["id"])
    for sid in source_ids:
        if sid and sid.rpartition("/")[0] not in work_ids:
            report("source-without-work", sid)
    for v in variants:
        wid = f'{v["author"]}/{v["work"]}'
        if wid not in work_ids:
            report("variant-without-work", v["id"])
        if f'{wid}/{v["source"]}' not in source_ids:
            report("variant-without-source", v["id"])
    seen = {}
    for _, row in reader:
        cells = row.split("\t")
        if len(cells) < 7:
            continue
        rid, path = cells[0], cells[6].split("|", 1)[0]
        if path.startswith("authors/") and path not in paths:
            report("reader-path-outside-index", rid)
        if rid in seen and seen[rid] != path:
            report("conflicting-reader-paths", rid)
        seen[rid] = path
    return issues


def compact_catalog(authors, works, variants, reader, revision, sources=(), ledger=None):
    """Build an author/work/variant metadata snapshot without inventing readers."""
    names = {a["id"]: a.get("name") or a["id"] for a in authors}
    work_map = {w["id"]: w for w in works}
    reader_by_path = {}
    reviewed_labels = {}
    variant_paths = {v.get("path") for v in variants}
    for _, row in reader:
        cells = row.split("\t")
        # A reviewed reader place may be an immutable dataset path plus pins.
        path = cells[6].split("|", 1)[0] if len(cells) > 6 else ""
        if path in variant_paths:
            reader_by_path.setdefault(path, []).append(cells[0])
            if path in scholarly_pins() and path.startswith("lasciva-roma/"):
                reviewed_labels[path] = cells[3:5]
    source_rows = {r["id"]: [r.get("title"), r.get("edition"), r.get("translator"),
                              r.get("year"), r.get("publisher"), r.get("url")]
                   for r in sources}
    statuses = {r['path']: r['status'] for r in ledger or []}
    by_work = {}
    mapped = 0
    for v in variants:
        aid = v["author"]
        key = f'{aid}/{v["work"]}'
        path = v.get("path") or ""
        reading_ids = sorted(set(reader_by_path.get(path, [])))
        mapped += bool(reading_ids)
        by_work.setdefault(key, []).append([
            v["id"], path, v.get("language"), v.get("licence"), effective_format(v),
            v.get("bytes"), reading_ids, f'{key}/{v.get("source", "")}',
            statuses.get(path, "reader-mapped" if reading_ids else "unclassified"), v.get("quality"),
        ])
    # Retain catalogue-only works and variants whose parents have not yet been
    # enriched. A metadata row is not evidence that a reader parser exists.
    rows = []
    for key in sorted(work_map.keys() | by_work.keys()):
        w = work_map.get(key, {})
        aid = w.get("author") or key.split("/", 1)[0]
        variants_here = by_work.get(key, [])
        author, title = names.get(aid, aid), w.get("title") or key
        if len(variants_here) == 1:
            author, title = reviewed_labels.get(variants_here[0][1], (author, title))
        rows.append([key, aid, author, title, variants_here])
    return {"schema": 1, "dataset": DATASET, "revision": revision,
            "columns": ["workId", "authorId", "author", "title", "variants"],
            "variantColumns": ["id", "path", "language", "licence", "format", "bytes", "readerIds", "sourceId", "readerStatus", "quality"],
            "sourceColumns": ["title", "edition", "translator", "year", "publisher", "url"],
            "sources": source_rows,
            "counts": {"authors": len(names), "works": len(rows),
                       "variants": len(variants), "sources": len(source_rows), "exactReaderPathMatches": mapped,
                       "readerRows": len(reader),
                       "worksWithReader": sum(any(v[6] and v[8] == "reader-mapped" for v in row[4]) for row in rows),
                       "readerStatusCounts": dict(Counter(r['status'] for r in ledger or []))},
            "works": rows}


def work_gaps(catalog):
    """Count each inaccessible work once, retaining all variant holds."""
    for wid, _, author, title, variants in catalog["works"]:
        if any(v[6] and v[8] == "reader-mapped" for v in variants):
            continue
        reasons = sorted({v[8] for v in variants})
        yield {"id": wid, "author": author, "title": title,
               "status": ("no-variants" if not reasons else
                          reasons[0] if len(reasons) == 1 else "multiple-holds"),
               "variants": [{"id": v[0], "path": v[1], "status": v[8]} for v in variants]}


# Only licenses supported for this generic distribution lane. Legacy
# public_domain is the exact historical registry spelling, not a rights guess.
FALLBACK_LICENCES = {
    "public_domain": "LicenseRef-Public-Domain",
    "LicenseRef-Public-Domain": "LicenseRef-Public-Domain",
    "CC0-1.0": "CC0-1.0",
    "CC-BY-2.0": "CC-BY-2.0",
    "CC-BY-SA-2.0": "CC-BY-SA-2.0",
    "CC-BY-SA-2.5": "CC-BY-SA-2.5",
    "CC-BY-2.5": "CC-BY-2.5",
    "CC-BY-3.0": "CC-BY-3.0",
    "CC-BY-4.0": "CC-BY-4.0",
    "CC-BY-SA-3.0": "CC-BY-SA-3.0",
    "CC-BY-SA-4.0": "CC-BY-SA-4.0",
}


def effective_format(v):
    """Correct a known ingest metadata defect, not arbitrary extension guesses.

    The Christian Open Library EEBO-TCP acquisition labels raw TEI P5 XML
    as "txt". The exact source ID, documented XML quality and native XML
    filename must all agree. Keep source records and payload hashes unchanged.
    """
    form = str(v.get("format") or "").lower()
    if form == "text/plain" and (v.get("path") or "").endswith(".txt"):
        return "txt"
    if form == "application/tei+xml" and (v.get("path") or "").endswith(".xml"):
        return "tei"
    if (form == "txt" and v.get("source") == "eebo-tcp"
            and re.search(r"/[a-z]{2,3}-[abn]\d+\.xml$", v.get("path") or "", re.I)
            and "tei p5 xml" in str(v.get("quality") or "").lower()):
        return "xml"
    return form


# Source-native mirrors that predate the authors/ directory convention.
# These exact upstream revisions and record shapes were reviewed on 2027-01-01.
LEGACY_TEI_SPECS = {
    "french_trans-dev": ("ogl-translations/french_trans-dev/", "fr",
                         "OpenGreekAndLatin/french_trans-dev", "943ef0c35d30d01c152439c90acaee1f85bd13f6"),
    "italian_trans-dev": ("ogl-translations/italian_trans-dev/", "it",
                          "OpenGreekAndLatin/italian_trans-dev", "876835a54fa498cf29b89fe0f1dfa95b9c9719c0"),
    "german_trans_dev": ("ogl-german-translations/german_trans-dev/", "de",
                          "OpenGreekAndLatin/german_trans-dev", "b05197ce93d5db522d6d85709362374c0d1d191d"),
    "english_trans_dev": ("ogl-english-translations/english_trans-dev/", "en",
                           "OpenGreekAndLatin/english_trans-dev", "c43ec2f6c11b5173be8205c86bd892a5765ba090"),
    "canonical-englit": ("perseus-renaissance/canonical-engLit/", "en",
                          "PerseusDL/canonical-engLit", "f73fc156828cbf97b7a06f1eefa320b0af7b5a2b"),
}
ANCIENT_LIBRARY_PREFIX = "ancient-library-prints/pseudo-quintilian-declamationes-minores/"
DRAFT_MARKER = re.compile(r"unedited|draft|incomplete|as-yet|unknown|untitled", re.I)


# Perseus mirrors with US-specific share-alike terms. Keep the jurisdiction
# in the download ticket and bind each source to its own upstream revision.
PERSEUS_US = {
    "canonical-angLit": "30d266f5298d022af4fc709937cb63c455b80999",
    "canonical-norseLit": "08951e7296983d0b5d099e18565f2e68d1cbac28",
    "canonical-itaLit": "09bbdb55b4110260f0dbbc174ec8bb077908fe14",
    "canonical-pdlpsci": "13730472599c94b90cb11946b4946697ed8680fc",
    "canonical-farsiLit": "1ce632ece8a2af0646195a0531f5e8f39b161f72",
}


def legacy_tei_spec(v):
    """Recognize only reviewed source-native TEI families; do not infer arbitrary paths."""
    path = v.get("path") or ""
    if v.get("format") != "tei":
        return None
    if v.get("licence") == "CC-BY-SA-3.0-US":
        parts = path.split("/")
        if (len(parts) > 3 and parts[0] == "perseus-other" and parts[1] in PERSEUS_US
                and parts[2] == "data" and parts[1].lower() == v.get("source")
                and re.fullmatch(r"[a-zA-Z0-9._/-]+\.xml", path)
                and all(part not in {"", ".", ".."} for part in parts)
                and str(v.get("quality", "")).startswith("TEI edition from Perseus canonical repository;")
                and not DRAFT_MARKER.search(path)):
            return (f"perseus-other/{parts[1]}/", v.get("language"),
                    f"PerseusDL/{parts[1]}", PERSEUS_US[parts[1]])
        return None
    if v.get("source") == "ancient-library":
        match = re.fullmatch(re.escape(ANCIENT_LIBRARY_PREFIX) + r"([1-9]\d*)\.xml", path)
        if (match and 1 <= int(match[1]) <= 145 and v.get("author") == "pseudo-quintilian"
                and v.get("work") == f"declamationes-minores-{243 + int(match[1])}"
                and v.get("language") == "la" and v.get("licence") == "LicenseRef-Public-Domain"
                and "public-domain print transcription from ancient library" in str(v.get("quality","")).lower()):
            return ("ancient-library",)
        return None
    spec = LEGACY_TEI_SPECS.get(v.get("source"))
    if not spec:
        return None
    prefix, language, repo, revision = spec
    if (path.startswith(prefix) and path.endswith(".xml")
            and v.get("language") == language and v.get("licence") == "CC-BY-SA-4.0"
            and re.fullmatch(r"[A-Za-z0-9._()+/-]+", path)
            and all(part not in {"", ".", ".."} for part in path.split("/"))
            and not DRAFT_MARKER.search(" ".join((path, v.get("work",""), v.get("author",""))))
            and (("tei" in str(v.get("quality","")).lower()
                  and ("ogl" in str(v.get("quality","")).lower() or "open greek and latin" in str(v.get("quality","")).lower()))
                 if v.get("source") != "canonical-englit"
                 else "tei edition from perseus canonical-englit" in str(v.get("quality","")).lower())):
        return spec
    return None


def legacy_tei_source_matches(v, source):
    spec = legacy_tei_spec(v)
    if not (spec and source and source.get("source_kind") == "tei"
            and source.get("quality") == v.get("quality")):
        return False
    rights = source.get("rights") or {}
    basis = str(rights.get("basis","")) if isinstance(rights,dict) else ""
    if spec == ("ancient-library",):
        return (source.get("url") == "https://ancientlibrary.net/pseudo-quintilian-declamationes-minores/"
                and source.get("download_url") == "https://ancientlibrary.net/wp-content/uploads/ancientlibrary/texts/_bk/pseudo-quintilian-declamationes-minores.idx.json"
                and source.get("year") == "1884" and "Ritter" in str(source.get("edition",""))
                and "Public Domain Mark 1.0" in basis and "public domain" in basis.lower())
    prefix, _, repo, revision = spec
    relative = v["path"].removeprefix(prefix)
    if v.get("licence") == "CC-BY-SA-3.0-US":
        return (source.get("url") == f"https://github.com/{repo}/blob/{revision}/{relative}"
                and source.get("download_url") == v.get("source_url")
                == f"https://raw.githubusercontent.com/{repo}/{revision}/{relative}"
                and source.get("credit") == v.get("credit") and basis == v.get("rights_basis")
                and "Tier B" in basis and "Attribution-ShareAlike 3.0 United States" in basis)
    return (source.get("url") == f"https://github.com/{repo}/blob/{revision}/{relative}"
            and source.get("download_url") == f"https://raw.githubusercontent.com/{repo}/{revision}/{relative}"
            and "Tier B" in basis
            and ("Creative Commons Attribution-ShareAlike 4.0 International" in basis
                 or "https://creativecommons.org/licenses/by-sa/4.0/" in basis))


def provider_ocr_derivative(v, original):
    """A page-indexed IA derivative must bind exact original/provenance and stay Tier B."""
    q = v.get("page_coverage") or {}
    pins = v.get("provider_sha256") or {}
    return (v.get("conversion_type") == "ia-djvu-page-v1"
            and v.get("conversion_verified") is True
            and original and original.get("path") == v.get("derived_from")
            and original.get("sha256") == v.get("derived_from_sha256")
            and all(original.get(k) == v.get(k) for k in ("author","work","source","language","licence"))
            and v.get("source","").startswith("internet-archive-")
            and v.get("path","").endswith("-provider-page-ocr.txt")
            and v.get("licence") == "LicenseRef-Public-Domain"
            and v.get("licence_tier") == "B" and v.get("store_eligible") is False
            and v.get("commercial_training_candidate") is False
            and set(pins) == {"_djvu.xml","_scandata.xml","_djvu.txt"}
            and all(re.fullmatch(r"[a-f0-9]{64}", d or "") for d in pins.values())
            and (original.get("format") == "pdf"
                 or (original.get("format") == "txt" and pins["_djvu.txt"] == original.get("sha256")))
            and re.fullmatch(r"[a-f0-9]{64}", v.get("page_audit_sha256") or "")
            and q.get("pass_gate") is True and q.get("xml_to_text_letter_ratio") == 1.0
            and isinstance(q.get("pages"),int) and q["pages"] > 0
            and isinstance(q.get("candidate_pages"),int) and q["candidate_pages"] >= .90*q["pages"])


def known_source_archive(v):
    path = v.get("path") or ""
    return (v.get("format") == "zip" and (
        (v.get("source") == "zenodo-11046062" and v.get("author") == "blb-reichenau"
         and path.endswith("-page-xml.zip") and v.get("quality") == "ground-truth-excerpts")
        or (v.get("source") == "standard-ebooks-macaulay-ace49670eda4"
            and path == "authors/herodotus/works/histories/standard-ebooks-macaulay-ace49670eda4/source-xhtml.zip"
            and v.get("quality") == "edited-transcription")))


def dataset_parser(v):
    """Select only known textual payload formats; never infer arbitrary XML/JSON.

    TCP and DTA encode TEI in source-native filenames. Compressed TEI records
    use xml.gz as a format value, not just gz. ALTO is an actual OCR layer and
    must retain its page/line evidence through the dedicated importer.
    """
    path = v.get("path") or ""
    form = effective_format(v)
    source = v.get("source") or ""
    quality = str(v.get("quality") or "").lower()
    if form == "txt" and path.endswith(".txt"):
        if path.endswith("-openiti-markdown.txt") or source.startswith("openiti-"):
            return "openiti" if (path.endswith("-openiti-markdown.txt")
                                 and source.startswith("openiti-") and "openiti" in quality) else None
        if path.endswith("-wikitext.txt"):
            return None  # raw wiki navigation/markup is source evidence, not a reading
        # The commentary and sermon batches use the bare source ID and
        # put the ebook number in the filename. Both retain PG front matter.
        if source == "project-gutenberg" or source.startswith("project-gutenberg-"):
            return "gutenberg"
        return "plain"
    if (form == "tei" and v.get("format") == "application/tei+xml"
            and quality == "proofread-tei"):
        return "tei-cited"
    if legacy_tei_spec(v):
        return "tei-cited"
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


# Public-domain texts checked against dataset revision 8345f169. Only these
# files predate the normal authors/<id>/works/<work>/<source>/ layout here.
LATIN_EXTRA = {
    ("archipoeta", "archipoeta-carmina"): "f6dc2d7bc38929cb6e6ef3389b0cf66dc9e98317fbdf5863bc90b1e234ea8203",
    ("miscellanea-carminum", "miscellanea-carminum"): "4cf35b6e8cd25eec495aa9f0339697e2c5254f77b7bda594c0646ec6b1bf7751",
}


def legacy_latin_matches(v):
    return (v.get("source") == "latin-library-extra" and v.get("language") == "la"
            and v.get("path") == f"latin-library-extra/{v['work']}.txt"
            and v.get("sha256") == LATIN_EXTRA.get((v["author"], v["work"]), ""))


@lru_cache(maxsize=1)
def cleared_scans():
    records = json.loads((ROOT / "tool/hf_clearance.json").read_text(encoding="utf-8"))
    return {r["mirror_path"]: r for r in records["items"]
            if r.get("status") == "cleared" and r.get("mirror") is True and r.get("mirror_path")}


def verified_scan(v):
    record = cleared_scans().get(v.get("path"), {})
    rights = record.get("rights", {})
    return (rights.get("us_public_domain") is True and rights.get("eu_uk_public_domain") is True
            and rights.get("license") == v["licence"] and rights.get("basis") == v.get("credit")
            and record.get("source", {}).get("sha256") == v.get("sha256") == v.get("source_sha256")
            and record.get("mirror_bytes") == v.get("bytes")
            and all(record.get("catalog", {}).get(k) == v.get(k)
                    for k in ("author", "work", "source", "variant")))


BKV_LICENCE = "BKV site statement (no formal licence); underlying edition public domain"


@lru_cache(maxsize=1)
def bkv_review():
    # Fingerprints bind both the complete edition audit and the payload hash.
    pins = (ROOT / "tool/bkv_readers.sha256").read_text(encoding="ascii").splitlines()
    registry = json.loads((ROOT / "tool/hf_clearance.json").read_text(encoding="utf-8"))
    held = {r["source"].get("page_url") for r in registry["items"]
            if r.get("status") != "cleared" and r.get("source")}
    return set(pins), held


def bkv_fingerprint(v, source):
    data = json.dumps([v, source], ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    return hashlib.sha256(data.encode("utf-8")).hexdigest()


def verified_bkv(v, source):
    rights = source.get("rights")
    url = source.get("url") or ""
    pins, held = bkv_review()
    # GND 13579658X confirms the name and birth, but the cited record
    # lacks the death date claimed in the dataset. Keep all editions held.
    return (isinstance(rights, dict) and url not in held
            and "Stiefenhofer" not in str(source.get("translator", ""))
            and "https://d-nb.info/gnd/13579658X" not in rights.get("evidence", [])
            and url.startswith("https://bkv.unifr.ch/works/")
            and url in rights.get("evidence", [])
            and "https://bkv.unifr.ch/about/copyrights" in rights.get("evidence", [])
            and rights.get("license") == source.get("licence") == v.get("licence") == BKV_LICENCE
            and rights.get("us_public_domain") is True and rights.get("eu_uk_public_domain") is True
            and rights.get("basis") == source.get("credit") == v.get("credit")
            and bkv_fingerprint(v, source) in pins)


@lru_cache(maxsize=1)
def scholarly_pins():
    """Only these audited Tier B editions. New files or metadata require fresh review."""
    path = ROOT / "tool/scholarly_reader_pins.json"
    return json.loads(path.read_text(encoding="utf-8"))["editions"]


def scholarly_fingerprint(v, source, work, author):
    data = json.dumps([v, source, work, author], ensure_ascii=False, sort_keys=True,
                      separators=(",", ":"))
    return hashlib.sha256(data.encode("utf-8")).hexdigest()


def scholarly_parser(v, source, work, author):
    """Match the full provenance, including the actual body digest and rights decision."""
    path = v.get("path") or ""
    pin = scholarly_pins().get(path)
    if not pin or pin["fingerprint"] != scholarly_fingerprint(v, source, work, author):
        return None
    if not (v.get("credit") and all(v.get(k) == source.get(k)
                                   for k in ("author", "work", "source", "licence", "credit", "quality"))):
        return None
    rights = source.get("rights") or {}
    if not isinstance(rights, dict) or rights.get("pass") is False:
        return None
    if v["source"] == "lasciva-roma":
        repo = "lascivaroma/additional-texts"
        rev = "f1717ff5a6f2cb093363dcfade3c3b74965cdb02"
        rel = path.removeprefix("lasciva-roma/")
        if (v["licence"] == "CC-BY-NC-SA-4.0" and v.get("language") == "la"
                and v.get("format") == "tei" and source.get("source_kind") == "tei"
                and path.startswith("lasciva-roma/data/") and path.endswith(".xml")
                and source.get("url") == f"https://github.com/{repo}/blob/{rev}/{rel}"
                and source.get("download_url") == v.get("source_url")
                == f"https://raw.githubusercontent.com/{repo}/{rev}/{rel}"
                and rights.get("basis") == v.get("rights_basis")
                and "CC BY-NC-SA 4.0" in str(rights.get("basis"))):
            return "tei-cited"
    elif v["source"] == "gams-hpe":
        if (v["licence"] == "CC-BY-NC-4.0" and v.get("tier") == "B"
                and rights.get("uri") == "https://creativecommons.org/licenses/by-nc/4.0/"
                and v.get("format") == "xml" and v["quality"] == "scholarly-letter-tei"
                and str(source.get("url")).startswith("https://gams.uni-graz.at/o:hpe.letter.")
                and v.get("source_url") == source["url"] + "/TEI_SOURCE"):
            return "tei"
    elif v["source"].startswith("eiw-openiti-"):
        # Already shipped as a separate non-store OpenITI reader. The historical
        # HF rows have no rights object, so require the exact reviewed mirror.
        if (v["licence"] == OPENITI_LICENCE and v.get("licence_tier") == "B"
                and v.get("store_eligible") is False and v.get("commercial_training_candidate") is False
                and v.get("source_sha256") == v.get("sha256") == pin.get("digest")
                and source.get("collection") == "early-islamic-works"
                and v.get("source_url") == source.get("url")
                and str(pin.get("reader")).startswith("openiti-eiw-")):
            return "catalogue"
    return None


def generic_reader_hold(v, author_names, work_map, source_map, variants_by_path, reviewed):
    """Return the exact primary hold and parser/licence, shared by build and ledger."""
    path = v.get("path") or ""
    aid = v["author"]
    wid = f'{aid}/{v["work"]}'
    sid = f'{wid}/{v["source"]}'
    w, source = work_map.get(wid), source_map.get(sid)
    parser = dataset_parser(v)
    licence = (openiti_licence(v, source, reviewed) if parser == "openiti"
               else FALLBACK_LICENCES.get(v.get("licence")))
    if not (w and source and author_names.get(aid) and w.get("title")):
        return "identity-or-source-missing", parser, licence
    scholarly = scholarly_parser(v, source, w, author_names[aid])
    special = v.get("licence")
    if scholarly:
        licence, parser = special, scholarly
    elif path in scholarly_pins():
        return "rights-not-admitted", parser, None
    elif special == "CC-BY-SA-3.0-US" and legacy_tei_source_matches(v, source):
        licence = special
    elif special == BKV_LICENCE and parser == "plain" and verified_bkv(v, source):
        licence, parser = "LicenseRef-Public-Domain", "bkv"
    elif special == "Public domain (worldwide)" and verified_scan(v):
        licence = "LicenseRef-Public-Domain"
    if not licence:
        return "openiti-review-required" if parser == "openiti" else "rights-not-admitted", parser, licence
    if (parser != "openiti" and FALLBACK_LICENCES.get(source.get("licence")) != licence
            and source.get("licence") != special):
        return "source-licence-mismatch", parser, licence
    if v.get("source") == "ebible-van-dyck":
        if not _verified_van_dyck(v, source, w):
            return "rights-evidence-missing-or-held", parser, licence
        parser = "vpl"
    elif scholarly != "catalogue" and not (v.get("credit") and (v.get("rights_basis") or source.get("rights"))
            and not (isinstance(source.get("rights"), dict) and source["rights"].get("pass") is False)):
        return "rights-evidence-missing-or-held", parser, licence
    if not v.get("quality"):
        return "quality-metadata-missing", parser, licence
    if not (re.fullmatch(r"[a-f0-9]{64}", v.get("sha256") or "")
            and isinstance(v.get("bytes"), int) and v["bytes"] > 0):
        return "missing-integrity-metadata", parser, licence
    if v["bytes"] > 50_000_000:
        return "oversized-text", parser, licence
    if v.get("source") in LEGACY_TEI_SPECS and DRAFT_MARKER.search(
            " ".join((path, v.get("work",""), v.get("author","")))):
        return "unedited-metadata-review", parser, licence
    if not (re.fullmatch(r"[a-z]{2,3}(?:-[a-zA-Z0-9]+)*", v.get("language") or "")
            and not re.search(r"[|\x00-\x20]", path) and ".." not in path.split("/")):
        return "unsupported-language-or-path", parser, licence
    if not path.startswith(f"authors/{aid}/works/{v['work']}/{v['source']}/"):
        if not (scholarly or legacy_tei_source_matches(v, source) or legacy_latin_matches(v)):
            return "unsupported-language-or-path", parser, licence
    if parser is None:
        return "unsupported-format", parser, licence
    original = variants_by_path.get(v.get("derived_from"), {})
    conversion = (v.get("conversion_type") == "wikitext-reading-v1"
                  and v.get("conversion_verified") is True
                  and (v.get("derived_from") or "").endswith("-wikitext.txt")
                  and re.fullmatch(r"[a-f0-9]{64}", v.get("derived_from_sha256") or "")
                  and original.get("sha256") == v.get("derived_from_sha256")
                  and all(original.get(k) == v.get(k) for k in ("author", "work", "source", "language", "licence")))
    if v.get("conversion_type") == "ia-djvu-page-v1" and not provider_ocr_derivative(v, original):
        return "derivation-quality-held", parser, licence
    coverage = v.get("conversion_coverage") or {}
    alto_conversion = (v.get("conversion_type") == "alto-line-reading-v1"
                       and v.get("conversion_verified") is True
                       and parser == dataset_parser(original) == "alto"
                       and v.get("licence") == "public_domain"
                       and v.get("bytes", 0) < original.get("bytes", 0)
                       and re.fullmatch(r"[a-f0-9]{64}", v.get("derived_from_sha256") or "")
                       and original.get("sha256") == v.get("derived_from_sha256")
                       and all(original.get(k) == v.get(k) for k in ("author", "work", "source", "language", "licence"))
                       and re.fullmatch(r"[a-f0-9]{64}", coverage.get("reading_sha256") or "")
                       and all(isinstance(coverage.get(k), int) and coverage[k] > 0
                               for k in ("pages", "blocks", "lines", "characters")))
    if (v.get("derived_from") or "pass_gate" in (v.get("page_coverage") or {})) and not (
            conversion or alto_conversion or (v.get("page_coverage") or {}).get("pass_gate")):
        return "derivation-quality-held", parser, licence
    return None, parser, licence


def reader_path_set(reader):
    return {row.split("\t")[6].split("|", 1)[0] for _, row in reader if len(row.split("\t")) >= 7}


def reader_gap_ledger(authors, works, sources, variants, reader, reviewed=None):
    """One reason per catalogue variant, distinguishing source evidence from real gaps."""
    names = {a["id"]: a.get("name") for a in authors}
    work_map = {w["id"]: w for w in works}
    source_map = {s["id"]: s for s in sources}
    by_path = {v.get("path"): v for v in variants}
    mapped = reader_path_set(reader)
    by_edition = defaultdict(list)
    for v in variants:
        if v.get("path") in mapped and str(v.get("format", "")).lower() not in SCAN_FORMATS:
            by_edition[(v["author"], v["work"], v["source"], v.get("language"))].append(v["path"])
    reviewed = reviewed_openiti() if reviewed is None else reviewed
    ledger = []
    for v in variants:
        path = v.get("path") or ""
        form = effective_format(v)
        siblings = by_edition[(v["author"], v["work"], v["source"], v.get("language"))]
        if form in SCAN_FORMATS:
            status = "facsimile-with-reader" if siblings else "facsimile-needs-text"
        elif path.endswith("-wikitext.txt"):
            derived = any(by_path.get(p, {}).get("derived_from") == path for p in siblings)
            status = "source-markup-with-reader" if derived else "source-markup-needs-conversion"
        elif path in mapped:
            status = "reader-mapped"
        elif siblings and known_source_archive(v):
            status = "source-markup-with-reader"
        elif any(provider_ocr_derivative(by_path.get(p, {}), v) for p in siblings):
            status = "source-markup-with-reader"
        elif any(by_path.get(p, {}).get("conversion_type") == "alto-line-reading-v1"
                 and by_path[p].get("derived_from") == path
                 and by_path[p].get("derived_from_sha256") == v.get("sha256")
                 for p in siblings):
            status = "source-markup-with-reader"
        else:
            status, _, _ = generic_reader_hold(v, names, work_map, source_map, by_path, reviewed)
            status = status or "eligible-but-unmapped"
        ledger.append({"id": v["id"], "path": path, "author": v["author"], "work": v["work"],
                       "source": v["source"], "language": v.get("language"), "format": form,
                       "licence": v.get("licence"), "bytes": v.get("bytes"),
                       "quality": v.get("quality"), "status": status, "relatedReaderPaths": siblings,
                       **({"declaredFormat": v.get("format")} if form != str(v.get("format") or "").lower() else {})})
    return ledger


def additional_reader_rows(authors, works, sources, variants, reader, revision, reviewed=None):
    """Provide a conservative generic route for original, unmapped text bytes."""
    names = {a["id"]: a.get("name") for a in authors}
    work_map = {w["id"]: w for w in works}
    source_map = {s["id"]: s for s in sources}
    rows = []
    seen = reader_path_set(reader)
    variants_by_path = {v.get("path"): v for v in variants}
    reviewed = reviewed_openiti() if reviewed is None else reviewed
    superseded = {v["derived_from"] for v in variants
                  if v.get("conversion_type") == "ia-djvu-page-v1"
                  and provider_ocr_derivative(v, variants_by_path.get(v.get("derived_from"), {}))
                  and not generic_reader_hold(v, names, work_map, source_map, variants_by_path, reviewed)[0]}
    for v in variants:
        path = v.get("path") or ""
        if path in seen or path in superseded:
            continue
        aid = v["author"]
        wid = f'{aid}/{v["work"]}'
        sid = f'{wid}/{v["source"]}'
        w, source = work_map.get(wid), source_map.get(sid)
        hold, parser, licence = generic_reader_hold(v, names, work_map, source_map, variants_by_path, reviewed)
        if hold:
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
        if parser == "catalogue":
            pin = scholarly_pins()[path]
            cells[0] = pin["reader"]
            cells[6] = f'{path}|{pin["mirror"]}|{pin["digest"]}'
            rows.append(("catalogue", "\t".join(map(str, cells))))
            seen.add(path)
            continue
        if v["source"] == "lasciva-roma":
            pin = scholarly_pins()[path]
            cells[3] = pin.get("author", cells[3])
            if "book" in pin:
                cells[9:12] = ["bible", pin["book"], "vul"]
            if "title" in pin:
                cells[13] += f' · Source title: {cells[4]}'
                cells[4] = pin["title"]
            if "extraCredit" in pin:
                cells[8] += " · " + pin["extraCredit"]
        if parser == "bkv":
            cells[8] = f"Bibliothek der Kirchenväter · {source['url']} · {v['credit']}"
        if parser == "vpl":
            cells[9], cells[11] = "bible", "eng"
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
    # Direct catalogue IDs are already in the app. Include their exact links
    # in the dataset catalogue and ledger, never duplicate them in collections.
    reader.extend(extra)
    direct = sum(1 for collection, _ in extra if collection == "catalogue")
    ledger = reader_gap_ledger(authors, works, sources, variants, reader)
    catalog = compact_catalog(authors, works, variants, reader, revision, sources=sources, ledger=ledger)
    catalog["counts"]["catalogueReaderLinks"] = direct
    catalog["counts"]["genericEtextReaders"] = len(extra) - direct
    catalog["counts"]["readerRows"] -= direct
    corrected = {r["path"] for r in ledger if r.get("declaredFormat") == "txt" and r["format"] == "xml"}
    catalog["counts"]["correctedFormatVariants"] = len(corrected)
    catalog["counts"]["correctedFormatReaders"] = len(corrected & reader_path_set(reader))
    assets = site / "assets"
    assets.mkdir(parents=True, exist_ok=True)
    reader_data = (f"crispfolio-reader-index-v2\t{commit}\t{revision}\n" +
                   "".join(f"{collection}\t{row}\n" for collection, row in reader if collection != "catalogue")).encode()
    (assets / "reader-index.tsv.gz").write_bytes(gzip.compress(reader_data, compresslevel=6, mtime=0))
    target = site / "dataset-index"
    target.mkdir(parents=True, exist_ok=True)
    issues = catalogue_review(authors, works, sources, variants, reader)
    catalog["counts"]["reviewCounts"] = dict(Counter(i["reason"] for i in issues))
    (target / "review.json").write_text(json.dumps({
        "revision": revision, "issues": issues}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    gaps = list(work_gaps(catalog))
    counts = catalog["counts"]
    if len(gaps) + counts["worksWithReader"] != counts["works"]:
        raise ValueError("Work coverage does not reconcile")
    counts["worksWithoutReader"] = len(gaps)
    counts["workGapCounts"] = dict(Counter(row["status"] for row in gaps))
    (target / "work-gaps.json").write_text(json.dumps({
        "revision": revision, "readerCommit": commit, "works": gaps},
        ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    index_data = json.dumps(catalog, ensure_ascii=False, separators=(",", ":")).encode()
    (target / "catalog.json").write_bytes(index_data)
    (target / "reader-gaps.jsonl").write_text("".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) + "\n" for r in ledger if r["status"] != "reader-mapped"), encoding="utf-8")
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

