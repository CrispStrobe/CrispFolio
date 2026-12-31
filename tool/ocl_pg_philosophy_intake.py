#!/usr/bin/env python3
"""Rights-gated PG philosophy intake from OCL discovery and cleared authors.

The OCL catalogue is discovery only. Candidates must have an author already
cleared with a verified death date in an existing CrispFolio PG snapshot, an
edition no later than 1930, and either no translator/editor/contributor credit
or a credit whose named person has a verified death date of 1955 or earlier.
Raw Project Gutenberg e-texts are checked and pinned fail-closed.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tool"))
from ocl_pg_theology_intake import (  # noqa: E402
    check_credits,
    check_header,
    fetch_pg,
    load_authors,
    parse_catalog,
    slug,
    used_pg_ids,
)

SNAPSHOT = ROOT / "tool" / "philosophy_gutenberg_works.json"
SUBJECTS = ("Literature and philosophy", "Other")
TITLE_INCLUDE = re.compile(
    r"\b(?:philosoph\w*|ethic\w*|moral\w*|logic\w*|dialogues?|discourse\w*|"
    r"essay\w*|treatise\w*|principles?|"
    r"works? of richard hurd|works of george berkeley|"
    r"english works of thomas hobbes|"
    r"considerations on representative government|subjection of women|"
    r"auguste comte and positivism|contest in america|querist|"
    r"advancement of learning|new atlantis|essays? or counsels|"
    r"bacon's essays|essays of adam smith|toleration and other essays|"
    r"phaethon|loose thoughts|political economy)\b",
    re.I,
)
TITLE_EXCLUDE = re.compile(
    r"\b(?:across the plains|essays of travel|essays of robert louis stevenson|"
    r"little rivers|historical lectures|letters|journal|travels?|voyages?|"
    r"story|stories|tales?|novel|romance|plays?|poems?|poetry|fiction|"
    r"adventures|history of|memoir|memoirs|recollections|sketches)\b",
    re.I,
)
# Duplicate editions of Mill's System of Logic retained in favour of the 1868
# two-volume edition; the 1882 one-volume and 1851 partial edition are omitted.
PG_EXCLUDE = {26495, 27942}
# Francis Bacon (1561–1626) is already cleared in the early-modern EEBO
# snapshot, but has no Project Gutenberg source there from which load_authors()
# can extract his death date; his verified death date is recorded explicitly.
EXTRA_AUTHORS = {"Francis Bacon": ("francis-bacon", 1626)}


def candidates(rows, authors, used):
    out = []
    for row in rows:
        pg = int(row["pg"])
        author = str(row.get("author") or "").strip()
        subject = str(row.get("subject") or "")
        year = str(row.get("year") or "").strip()
        title = " ".join(str(row.get("title") or "").split())
        if pg in used or pg in PG_EXCLUDE or author not in authors or subject not in SUBJECTS:
            continue
        if not title or not year.isdigit() or not (1450 <= int(year) <= 1930):
            continue
        if not TITLE_INCLUDE.search(title) or TITLE_EXCLUDE.search(title):
            continue
        aid, death = authors[author]
        out.append({
            "pg": pg, "author_id": aid, "author": author, "author_death": death,
            "title": title, "year": year, "subject": subject,
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
        })
    out.sort(key=lambda item: (item["author"], int(item["year"]), item["pg"]))
    return out


def build_registry(rows, authors, used, limit: int, allow_fewer: bool = False):
    pool = candidates(rows, authors, used)
    print(f"known cleared authors: {len(authors)}; candidate philosophy PG rows: {len(pool)}")
    batch = pool[:limit]
    if len(batch) < limit and not allow_fewer:
        raise RuntimeError(f"only {len(batch)} philosophy candidates, wanted {limit}")
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool_exec:
        raws = list(pool_exec.map(lambda item: fetch_pg(str(item["source_url"])), batch))
    selected = []
    used_ids: set[str] = set()
    for item, raw in zip(batch, raws):
        meta = check_header(raw)
        try:
            credits = check_credits(meta)
        except ValueError as exc:
            print(f"skip pg{item['pg']}: {exc}")
            continue
        aid = str(item["author_id"])
        author = str(item["author"])
        title = str(item["title"])
        year = str(item["year"])
        wid = slug(title[:64]) + "-" + year
        if not wid or wid in used_ids:
            continue
        used_ids.add(wid)
        translator = meta.get("Translator") or ""
        translator_dates = ""
        if translator:
            from ocl_pg_theology_intake import CLEARED_CREDITS
            translator_dates = f"d. {CLEARED_CREDITS[translator]}"
        if credits:
            credit_note = "; ".join(
                f"{role.lower()} {name} (died {death})" for role, name, death in credits
            )
            rights_basis = (
                f"{author} died {item['author_death']}; this edition appeared in {year}. "
                f"The Project Gutenberg metadata credits {credit_note}; each named contributor "
                "died before 1956 and the edition predates 1931. Public domain in the US and "
                "EU/UK. The Project Gutenberg e-text is used under the Project Gutenberg "
                "License, retained verbatim in the raw file."
            )
            notes = (
                "Raw Project Gutenberg text kept verbatim, including its header and licence. "
                f"Philosophy and moral thought; credited contributor(s): {credit_note}."
            )
        else:
            rights_basis = (
                f"{author} died {item['author_death']}; this edition appeared in {year}. "
                "The Project Gutenberg metadata credits no translator, editor or contributor. "
                "Public domain in the US and EU/UK. The Project Gutenberg e-text is used under "
                "the Project Gutenberg License, retained verbatim in the raw file."
            )
            notes = (
                "Raw Project Gutenberg text kept verbatim, including its header and licence. "
                "Philosophy and moral thought; source metadata was checked for absent "
                "translator/editor credits."
            )
        selected.append({
            "pg": int(item["pg"]),
            "id": f"pg{item['pg']}",
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "language": "en",
            "source_id": "project-gutenberg",
            "variant_id": f"en-pg{item['pg']}",
            "source_title": f"Project Gutenberg eBook #{item['pg']}",
            "edition_title": f"{title} ({year}); Project Gutenberg eBook #{item['pg']}",
            "translator": translator,
            "translator_dates": translator_dates,
            "year": year,
            "subject": item["subject"],
            "source_kind": "project_gutenberg",
            "source_page": item["source_page"],
            "source_url": item["source_url"],
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/en-pg{item['pg']}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{item['pg']}; public-domain philosophy; PG License retained verbatim",
            "rights_basis": rights_basis,
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": notes,
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
        })
    if len(selected) < limit and not allow_fewer:
        raise RuntimeError(f"only {len(selected)} valid philosophy candidates, wanted {limit}")
    return {
        "collection_id": "philosophy-gutenberg",
        "collection_title": "Philosophy and moral thought from Project Gutenberg",
        "collection_description": "Public-domain philosophy, moral and political thought from Project Gutenberg, by authors already cleared in CrispFolio.",
        "source": "Project Gutenberg",
        "checked": "2026-12-31",
        "note": "Public-domain PG philosophy works selected through OCL discovery, restricted to authors with previously verified death dates, pre-1931 editions and cleared (or absent) translator/editor/contributor credits in PG metadata; raw files retain the PG License.",
        "works": selected,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--catalog", type=Path, required=True)
    parser.add_argument("--limit", type=int, default=100)
    parser.add_argument("--output", type=Path, default=SNAPSHOT)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--allow-fewer", action="store_true")
    args = parser.parse_args()
    authors = load_authors()
    for name, details in EXTRA_AUTHORS.items():
        authors.setdefault(name, details)
    rows = parse_catalog(args.catalog)
    used = used_pg_ids()
    pool = candidates(rows, authors, used)
    if args.dry_run:
        print(f"known cleared authors: {len(authors)}; candidate philosophy PG rows: {len(pool)}")
        for item in pool:
            print(f"pg{item['pg']}|{item['year']}|{item['author']}|{item['subject']}|{item['title'][:70]}")
        return 0
    snapshot = build_registry(rows, authors, used, args.limit, allow_fewer=args.allow_fewer)
    args.output.write_text(json.dumps(snapshot, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {args.output}: {len(snapshot['works'])} works, "
          f"{sum(w['bytes'] for w in snapshot['works']) / 1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
