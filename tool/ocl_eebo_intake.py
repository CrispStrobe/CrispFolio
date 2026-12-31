#!/usr/bin/env python3
"""Rights-gated, automated intake of EEBO-TCP works discovered in OCL.

The Christian Open Library catalogue is used only as a discovery index. No
OCL files, page images or catalogue rows are copied into the repository: every
selected work is fetched from the original Text Creation Partnership GitHub
repository, its TEI header is checked for a CC0 1.0 declaration, and its exact
bytes and SHA-256 are pinned in a small batch registry under
tool/early_modern_eebo_batches/.

Examples:
    python3 tool/ocl_eebo_intake.py --catalog /path/to/ocl.json \\
        --subject Sermons --limit 100 --batch-id ocl-sermons-b01
    python3 tool/mirror_early_modern.py --output build/hf-crispfolio-sources

The registry is loaded automatically by mirror_early_modern.py. Re-running the
intake is fail-closed: an existing batch registry is not overwritten unless
--replace is passed, and changed upstream bytes are rejected.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import re
import sys
import time
import unicodedata
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SNAPSHOT = ROOT / "tool" / "early_modern_works.json"
BATCH_DIR = ROOT / "tool" / "early_modern_eebo_batches"
USER_AGENT = "CrispFolio OCL EEBO intake/1.0 (https://github.com/CrispStrobe/CrispFolio)"
ALLOWED_TRADITIONS = {
    "Anglican", "Puritan", "Reformed", "Presbyterian", "Congregational",
    "Baptist", "Catholic", "Lutheran", "Quaker",
}
SUBJECTS = {"Theology", "Devotion and prayer", "Bible commentary", "Sermons",
            "Controversy and apologetics", "Church history and lives",
            "Creeds and catechisms", "Bibles and study helps",
            "Church records and order", "Christian life and society",
            "Hymns and poetry"}
TITLE_EXCLUDE = re.compile(
    r"\b(?:speech|proclamation|declaration|manifesto|petition|letter|epistle|"
    r"news|relation|narrative|trial|tryal|arraignment|execution|last words|"
    r"letters|weapon|salve|merlini|errata|"
    r"dying words|funeral oration|account of the book|proposals?|paper|"
    r"papers|angling|fishing|dictionary|grammar|latine|plays?|comedy|tragedy|"
    r"romance|novel|poem|poetry|sonnet|masque|mask|merry|pleasant|jest|jests|"
    r"tales|fables|ballad|song|ode|elegy|satire|geography|atlas|travels?|"
    r"voyages?|cookery|physick|astrology|almanac|arithmetic|geometry|music|"
    r"stories|story|widdow|widow|morbis|medicine|physick|surgery|anatomy|"
    r"negotiat\w*|memoirs?|history|chronolog\w*|treaty|edict|bankeroupt\w*|"
    r"vocabularium|phraseologia|particles|schoole-master|school-master|"
    r"anglo-latinum|latina|lingua|tongue|dialogues?|malaiane|orientall|"
    r"geograph\w*|prospect|universe|similies|interpreter|catalogue|"
    r"installation|oaths|abstract|estate|sion|privileges|convention|"
    r"prayer and confession|present state|natural history|view of|"
    r"momUS|flanders|netherlands|history of the|proceedings|declaration|"
    r"police|policie|politick\w*|loyal|rebellion|message|news|newes|"
    r"lords?|commons|parliament|speeches?|officers?|lord general|king|queen|"
    r"prince|duke|earl|lord protector|major general|army|war|peace|state|"
    r"representations?|right honourable|noble|judges?|justices?|answer|"
    r"humble|address|pardon|petition|supplication|remonstrance|mittimus|"
    r"commanders?|souldiers?|soldiers?|bloud|blood|monarch\w*|loyal\w*|"
    r"obedien\w*|protector|swear\w*|oath\w*|troubles|excommunication)\b",
    re.I,
)
CORPORATE_AUTHOR = re.compile(
    r"\b(?:assembly|associated ministers|hospital|abbey|corporation|"
    r"council|counsell|company|society|college|university|church|parliament|"
    r"diocese|province|county|city|town|borough|guild|school|academy|"
    r"consistory|presbytery|classis|convocation|synod|commission|committee|"
    r"states|kingdom|court|chapter|priory|monastery|fraternity|confraternity|"
    r"parish|chapel|minster|cathedral|board|trust|commissioners|deputies|"
    r"ministers of|brethren|confederate|france|netherlands|spain|england|"
    r"wales|scotland|ireland|germany|venice|rome|paris|florence|milan|naples|"
    r"portugal|poland|denmark|sweden|flanders|holland|brabant|"
    r"united provinces|estates general|massachusetts|virginia|new england|"
    r"new-england|boston|plymouth|connecticut|maryland|pennsylvania|carolina|"
    r"new jersey|jersey|barbados)\b",
    re.I,
)
AUTHOR_EXCLUDE = re.compile(
    r"^(?:anonymous|unknown|various|author of |a diligent observer|"
    r"an apprentice|antibrownistus|learned and judicious|master |"
    r"reverend, religious|prophet muhammad|catholic church|"
    r"church of |holy roman empire|reformed churches|pope |king |queen |"
    r"parliament|committee|assembly|synod|society of|company of|"
    r"university of|house of|lords|commons|england and wales|england|"
    r"scotland|ireland|states general|states of|city of|county of|"
    r"council of|archbishop of|bishop of|delegates of|confederate|"
    r"converted cavalier|court of|commission|convocation|presbytery|"
    r"classis|consistory|diocesan|provincial|college of|college|"
    r"cathedral|abbey|monastery|guild|hospital|school|academy|"
    r"earnest|honourer|well-wisher|wellwisher|lover of|friend|observer|"
    r"convert|converted|penitent|unfeigned|sincere|diligent|"
    r"true protestant|true christian|loyal|constant|faithful|humble|"
    r"person of quality|person of honour|a person|a gentleman|an englishman|"
    r"one who|a friend|friend to|well-willer|wellwisher|a lover|true lover|"
    r"mr\.? [a-z]\.?|mrs\.? [a-z]\.?|master [a-z]\.?)",
    re.I,
)
INITIALS_ONLY = re.compile(r"^(?:[A-Z]\.\s*)+[A-Z]?\.?$")
CC0_MARKERS = (
    "cc0 1.0",
    "creative commons 0 1.0",
    "creativecommons.org/publicdomain/zero/1.0",
)


def slug(text: str) -> str:
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def named_author(author: object) -> bool:
    value = str(author).strip()
    if len(value) <= 3 or INITIALS_ONLY.fullmatch(value):
        return False
    if AUTHOR_EXCLUDE.search(value) or CORPORATE_AUTHOR.search(value):
        return False
    return True


def is_cc0_tei(raw: bytes) -> bool:
    if b"<TEI" not in raw[:5000]:
        return False
    header = " ".join(raw[:20000].decode("utf-8", "replace").lower().split())
    return any(marker in header for marker in CC0_MARKERS)


def parse_catalog(path: Path) -> list[dict[str, object]]:
    doc = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(doc, dict) or not isinstance(doc.get("fields"), list) \
            or not isinstance(doc.get("works"), list):
        raise ValueError("unsupported OCL catalogue shape")
    fields = doc["fields"]
    rows = []
    for raw in doc["works"]:
        if not isinstance(raw, list) or len(raw) != len(fields):
            continue
        row = dict(zip(fields, raw))
        source = str(row.get("source") or "")
        match = re.search(r"quod\.lib\.umich\.edu/e/eebo/([A-Z]\d+)\.", source) \
            or re.search(r"github\.com/textcreationpartnership/([A-Z]\d+)", source)
        if not match:
            continue
        row["tcp"] = match.group(1)
        rows.append(row)
    return rows


def existing_works(snapshot_path: Path = SNAPSHOT) -> tuple[set[str], set[str]]:
    used_tcp: set[str] = set()
    used_authors: set[str] = set()
    if not snapshot_path.exists():
        return used_tcp, used_authors
    doc = json.loads(snapshot_path.read_text(encoding="utf-8"))
    for work in doc.get("works", []):
        aid = work.get("author_id")
        if aid:
            used_authors.add(str(aid))
        author = work.get("author")
        if author:
            used_authors.add(str(author).strip())
        variant = str(work.get("variant_id") or work.get("id") or "")
        match = re.search(r"eebo-([a-z]\d+)", variant.lower())
        if match:
            used_tcp.add(match.group(1).upper())
    return used_tcp, used_authors


def select_candidates(
    rows: list[dict[str, object]],
    *,
    subject: str | None = None,
    subjects: list[str] | tuple[str, ...] | None = None,
    limit: int,
    used_tcp: set[str],
    used_authors: set[str],
    year_min: int = 1530,
    year_max: int = 1700,
    traditions: list[str] | tuple[str, ...] | None = None,
    tradition_priority: list[str] | tuple[str, ...] | None = None,
    title_include: str | None = None,
    include_used_authors: bool = False,
    works_per_author: int = 1,
) -> list[dict[str, object]]:
    """Select one work per rights-cleared named author, deterministically."""
    target = {subject} if subject else set(subjects or ())
    if not target or any(item not in SUBJECTS for item in target):
        raise ValueError(f"unsupported subject(s): {sorted(target)}")
    allowed_traditions = set(traditions or ALLOWED_TRADITIONS)
    if any(item not in ALLOWED_TRADITIONS for item in allowed_traditions):
        raise ValueError("unsupported tradition filter")
    priority = list(tradition_priority or ())
    if any(item not in ALLOWED_TRADITIONS for item in priority):
        raise ValueError("unsupported tradition priority")
    if priority:
        allowed_traditions &= set(priority)
    if limit <= 0:
        raise ValueError("limit must be positive")
    if works_per_author <= 0:
        raise ValueError("works_per_author must be positive")
    include = re.compile(title_include, re.I) if title_include else None
    candidates = []
    for row in rows:
        tcp = str(row.get("tcp") or "")
        author = str(row.get("author") or "").strip()
        title = " ".join(str(row.get("title") or "").split())
        year = str(row.get("year") or "").strip()
        tradition = str(row.get("tradition") or "")
        if not re.fullmatch(r"[A-Z]\d+", tcp) or tcp in used_tcp:
            continue
        if row.get("license") != "Public domain (CC0)":
            continue
        if row.get("subject") not in target or not title:
            continue
        if not year.isdigit() or not (year_min <= int(year) <= year_max):
            continue
        if tradition not in allowed_traditions:
            continue
        if not named_author(author) or TITLE_EXCLUDE.search(title):
            continue
        if include and not include.search(title):
            continue
        candidates.append({
            "tcp": tcp,
            "author": author,
            "title": title,
            "year": year,
            "tradition": tradition,
            "subject": str(row.get("subject")),
        })
    by_author: dict[str, list[dict[str, object]]] = {}
    for row in candidates:
        by_author.setdefault(str(row["author"]), []).append(row)
    selected: list[dict[str, object]] = []
    selected_tcp: set[str] = set()
    def author_key(name: str) -> tuple[int, int, str]:
        tradition = str(by_author[name][0]["tradition"])
        rank = priority.index(tradition) if tradition in priority else len(priority)
        return (rank, -len(by_author[name]), name)
    for author in sorted(by_author, key=author_key):
        if not include_used_authors and author in used_authors:
            continue
        taken = 0
        for row in sorted(by_author[author], key=lambda item: (str(item["year"]), str(item["title"]))):
            if row["tcp"] in selected_tcp:
                continue
            selected.append(row)
            selected_tcp.add(str(row["tcp"]))
            taken += 1
            if len(selected) == limit:
                return selected
            if taken >= works_per_author:
                break
    return selected


def fetch_tei(tcp: str, tries: int = 4) -> bytes:
    url = f"https://raw.githubusercontent.com/textcreationpartnership/{tcp}/master/{tcp}.xml"
    last = None
    for attempt in range(1, tries + 1):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=90) as response:
                raw = response.read()
            if not is_cc0_tei(raw):
                raise ValueError(f"TEI lacks CC0 declaration: {tcp}")
            ET.fromstring(raw)
            return raw
        except Exception as exc:  # noqa: BLE001
            last = exc
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not fetch {tcp}: {last}")


def build_registry(
    rows: list[dict[str, object]],
    *,
    batch_id: str,
    limit: int,
    subject: str | None = None,
    subjects: list[str] | tuple[str, ...] | None = None,
    used_tcp: set[str],
    used_authors: set[str],
    traditions: list[str] | tuple[str, ...] | None = None,
    tradition_priority: list[str] | tuple[str, ...] | None = None,
    title_include: str | None = None,
    include_used_authors: bool = False,
    works_per_author: int = 1,
) -> dict[str, object]:
    selected = select_candidates(
        rows, subject=subject, subjects=subjects, limit=limit,
        used_tcp=used_tcp, used_authors=used_authors,
        traditions=traditions, tradition_priority=tradition_priority,
        title_include=title_include, include_used_authors=include_used_authors,
        works_per_author=works_per_author,
    )
    if len(selected) != limit:
        raise RuntimeError(f"only {len(selected)} candidates available, wanted {limit}")
    existing_author_ids = set(used_authors)
    existing_author_by_name: dict[str, str] = {}
    existing_work_ids = set()
    snapshot = ROOT / "tool" / "early_modern_works.json"
    if snapshot.exists():
        for work in json.loads(snapshot.read_text(encoding="utf-8")).get("works", []):
            if work.get("work_id"):
                existing_work_ids.add(str(work["work_id"]))
            if work.get("author_id"):
                existing_author_ids.add(str(work["author_id"]))
            if work.get("author") and work.get("author_id"):
                existing_author_by_name.setdefault(str(work["author"]), str(work["author_id"]))
    entries = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        fetched = list(pool.map(lambda item: fetch_tei(str(item["tcp"])), selected))
    for item, raw in zip(selected, fetched):
        tcp = str(item["tcp"])
        author = str(item["author"])
        title = str(item["title"])
        year = str(item["year"])
        if include_used_authors and author in existing_author_by_name:
            aid = existing_author_by_name[author]
        else:
            aid = slug(re.sub(r"\s*\(.*?\)", "", author)) or f"author-{tcp.lower()}"
            base_aid = aid
            suffix = 2
            while aid in existing_author_ids:
                aid = f"{base_aid}-{suffix}"
                suffix += 1
            existing_author_ids.add(aid)
            existing_author_by_name[author] = aid
        wid = (slug(title[:64]) + "-" + year).strip("-")
        base_wid = wid
        suffix = 2
        while wid in existing_work_ids:
            wid = f"{base_wid}-{tcp.lower()}"
            if wid in existing_work_ids:
                wid = f"{base_wid}-{suffix}"
                suffix += 1
        existing_work_ids.add(wid)
        entries.append({
            "tcp": tcp,
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "year": year,
            "tradition": item["tradition"],
            "subject": item["subject"],
            "source_repository": f"textcreationpartnership/{tcp}",
            "source_url": f"https://raw.githubusercontent.com/textcreationpartnership/{tcp}/master/{tcp}.xml",
            "licence": "CC0-1.0",
            "rights_evidence": "TEI XML header declares CC0 1.0 / Creative Commons Zero",
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
        })
    return {
        "batch_id": batch_id,
        "created": "2026-12-30",
        "discovery": "Christian Open Library catalogue used only for discovery; no OCL files or catalogue rows copied",
        "selection": {
            "subjects": sorted({str(item["subject"]) for item in selected}),
            "traditions": sorted({str(item["tradition"]) for item in selected}),
            "tradition_priority": priority_list if (priority_list := list(tradition_priority or ())) else None,
            "title_include": title_include,
            "limit": limit,
            "year_min": 1530,
            "year_max": 1700,
            "one_work_per_author": works_per_author == 1,
            "works_per_author": works_per_author,
            "include_used_authors": include_used_authors,
            "licence": "CC0-1.0 verified in original EEBO-TCP TEI header",
        },
        "entries": entries,
    }


def validate_registry(doc: dict[str, object]) -> None:
    if not isinstance(doc.get("entries"), list) or not doc["entries"]:
        raise ValueError("batch registry has no entries")
    seen_tcp: set[str] = set()
    seen_authors: dict[str, str] = {}
    seen_works: set[str] = set()
    for entry in doc["entries"]:
        if not isinstance(entry, dict):
            raise ValueError("invalid registry entry")
        tcp = str(entry.get("tcp") or "")
        if not re.fullmatch(r"[A-Z]\d+", tcp) or tcp in seen_tcp:
            raise ValueError(f"bad or duplicate tcp: {tcp}")
        seen_tcp.add(tcp)
        for key in ("author_id", "author", "work_id", "title", "year",
                    "tradition", "subject", "source_repository", "source_url",
                    "licence", "rights_evidence"):
            if not isinstance(entry.get(key), str) or not entry[key].strip():
                raise ValueError(f"{tcp}: missing {key}")
        if entry["licence"] != "CC0-1.0":
            raise ValueError(f"{tcp}: unexpected licence")
        if "cc0" not in entry["rights_evidence"].lower():
            raise ValueError(f"{tcp}: missing CC0 evidence")
        if entry["source_url"] != (
            f"https://raw.githubusercontent.com/textcreationpartnership/{tcp}/master/{tcp}.xml"
        ):
            raise ValueError(f"{tcp}: unexpected source URL")
        if not re.fullmatch(r"[0-9a-f]{64}", str(entry.get("sha256") or "")):
            raise ValueError(f"{tcp}: missing sha256")
        if not isinstance(entry.get("bytes"), int) or entry["bytes"] <= 0:
            raise ValueError(f"{tcp}: missing bytes")
        if entry["author_id"] in seen_authors and seen_authors[entry["author_id"]] != entry["author"]:
            raise ValueError(f"{tcp}: conflicting author for author id")
        if entry["work_id"] in seen_works:
            raise ValueError(f"{tcp}: duplicate work id")
        seen_authors[entry["author_id"]] = entry["author"]
        seen_works.add(entry["work_id"])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--catalog", type=Path, required=True)
    parser.add_argument("--subject", default=None, choices=sorted(SUBJECTS))
    parser.add_argument("--subjects", default=None,
                        help="comma-separated subjects; overrides --subject")
    parser.add_argument("--traditions", default=None,
                        help="comma-separated tradition filter")
    parser.add_argument("--tradition-priority", default=None,
                        help="comma-separated priority order, e.g. Catholic,Reformed")
    parser.add_argument("--title-include", default=None,
                        help="optional regular expression required in the title")
    parser.add_argument("--limit", type=int, default=100)
    parser.add_argument("--include-existing-authors", action="store_true",
                        help="allow named authors already present in earlier batches or snapshots, taking a further work by each")
    parser.add_argument("--works-per-author", type=int, default=1,
                        help="up to this many additional works per author in the new batch (default 1)")
    parser.add_argument("--batch-id", required=True)
    parser.add_argument("--output", type=Path, default=None)
    parser.add_argument("--replace", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", args.batch_id):
        raise SystemExit("batch id must be a lowercase slug")
    output = args.output or (BATCH_DIR / f"{args.batch_id}.json")
    if output.exists() and not args.replace:
        raise SystemExit(f"refusing to overwrite existing registry: {output}")
    subject = args.subject or "Sermons"
    subjects = None
    if args.subjects:
        subjects = [item.strip() for item in args.subjects.split(",") if item.strip()]
        if not subjects or any(item not in SUBJECTS for item in subjects):
            raise SystemExit(f"unknown subject in --subjects: {args.subjects}")
        subject = None
    traditions = [item.strip() for item in args.traditions.split(",") if item.strip()] if args.traditions else None
    tradition_priority = [item.strip() for item in args.tradition_priority.split(",") if item.strip()] if args.tradition_priority else None
    if traditions is not None and any(item not in ALLOWED_TRADITIONS for item in traditions):
        raise SystemExit(f"unknown tradition in --traditions: {args.traditions}")
    if tradition_priority is not None and any(item not in ALLOWED_TRADITIONS for item in tradition_priority):
        raise SystemExit(f"unknown tradition in --tradition-priority: {args.tradition_priority}")
    rows = parse_catalog(args.catalog)
    used_tcp, used_authors = existing_works()
    for path in sorted(BATCH_DIR.glob("*.json")) if BATCH_DIR.exists() else []:
        if path.resolve() == output.resolve():
            continue
        old = json.loads(path.read_text(encoding="utf-8"))
        validate_registry(old)
        for entry in old["entries"]:
            used_tcp.add(str(entry["tcp"]))
            used_authors.add(str(entry["author_id"]))
    if args.dry_run:
        selected = select_candidates(
            rows, subject=subject, subjects=subjects, limit=args.limit,
            used_tcp=used_tcp, used_authors=used_authors,
            traditions=traditions, tradition_priority=tradition_priority,
            title_include=args.title_include,
            include_used_authors=args.include_existing_authors,
            works_per_author=args.works_per_author,
        )
        label = args.subjects or args.subject or "mixed"
        print(f"selected {len(selected)} candidates for {label}; first: "
              f"{selected[0]['author']} ({selected[0]['tcp']})" if selected else "no candidates")
        return 0
    registry = build_registry(
        rows, batch_id=args.batch_id, limit=args.limit,
        subject=subject, subjects=subjects,
        used_tcp=used_tcp, used_authors=used_authors,
        traditions=traditions, tradition_priority=tradition_priority,
        title_include=args.title_include,
        include_used_authors=args.include_existing_authors,
        works_per_author=args.works_per_author,
    )
    validate_registry(registry)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(registry, ensure_ascii=False, indent=2) + "\n",
                      encoding="utf-8")
    print(f"wrote {output}: {len(registry['entries'])} works, "
          f"{sum(entry['bytes'] for entry in registry['entries']) / 1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
