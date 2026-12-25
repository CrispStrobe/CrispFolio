#!/usr/bin/env python3
"""Mirror Project Ben-Yehuda public-domain Hebrew works in unpointed form.

    python3 tool/mirror_ben_yehuda.py --output build/hf-crispfolio-sources

Selects the works whose Project Ben-Yehuda dump entry is public domain in both
Israel and the United States, according to HeOCR/htext's per-entry rights
index (Public Domain source, per-entry creator death years, and source edition
year before 1931), then independently checks those fields. Only `txt_stripped/`
(unpointed) files are downloaded verbatim from the pinned PBY dump commit.

The dump licence says "Public domain" and asks for credit to "Project
Ben-Yehuda volunteers" with a link to https://benyehuda.org.
Writes tool/ben_yehuda_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import gzip
import hashlib
import json
import os
import re
import sys
import time
import unicodedata
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "ben_yehuda_works.json")
PBY_COMMIT = "5e4277fead7b565f32cc4b352abd3565023a77d8"
PBY_REPO = "projectbenyehuda/public_domain_dump"
HTEXT_COMMIT = "dfd22d675b41a2f69730606c99980ed32d5d830b"
HTEXT_BASE = f"https://raw.githubusercontent.com/HeOCR/htext/{HTEXT_COMMIT}"
RIGHTS_URL = f"{HTEXT_BASE}/data/pby/v3/pby_rights_index.v1.jsonl.gz"
CREATORS_URL = f"{HTEXT_BASE}/data/pby/creators.json"
RAW_BASE = f"https://raw.githubusercontent.com/{PBY_REPO}/{PBY_COMMIT}"
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
CREDIT = "Project Ben-Yehuda volunteers, https://benyehuda.org"
MANUAL_AUTHORS = {
    "נחמה פוחצ'בסקי": ("nehama-pochachevsky", "Nehama Pochachevsky"),
    "משה גליקסון": ("moshe-glickson", "Moshe Glickson"),
}
# Existing non-PBY author ids that a PBY slug must not collide with.
RESERVED_AUTHORS = set()


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001
            last = e
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def slugify(s: str) -> str:
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode("ascii")
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-") or "author"


def work_file(w: dict) -> str:
    return f"authors/{w['author_id']}/works/{w['work_id']}/project-ben-yehuda/he-plain.txt"


def load_reserved() -> None:
    for name in ("hf_clearance.json", "vetera_novis_works.json", "idealism_works.json"):
        path = os.path.join(ROOT, "tool", name)
        if not os.path.exists(path):
            continue
        data = json.load(open(path, encoding="utf-8"))
        if name == "hf_clearance.json":
            for it in data.get("items", []):
                cat = it.get("catalog")
                if cat:
                    RESERVED_AUTHORS.add(cat["author"])
        elif name == "vetera_novis_works.json":
            for w in data.get("works", []):
                if w.get("author_id"):
                    RESERVED_AUTHORS.add(w["author_id"])
        elif name == "idealism_works.json":
            RESERVED_AUTHORS.update(data.get("authors", {}))


def make_snapshot() -> dict:
    load_reserved()
    rows = [json.loads(line) for line in gzip.decompress(fetch(RIGHTS_URL)).decode("utf-8").splitlines() if line.strip()]
    creators_doc = json.loads(fetch(CREATORS_URL).decode("utf-8"))
    by_qid = {c["qid"]: c for c in creators_doc.get("creators", []) if c.get("qid")}

    selected = []
    for r in rows:
        if not (r.get("pd_israel") is True and r.get("pd_us") is True):
            continue
        if r.get("pby_public_domain") is not True or r.get("source_licence") != "Public Domain":
            continue
        if r.get("pd_us_basis") != "published_before:1931":
            continue
        year = r.get("source_edition_year")
        if not isinstance(year, int) or year > 1930:
            continue
        creators = list(r.get("authors") or []) + list(r.get("translators") or [])
        if not creators:
            continue
        if any(not isinstance(c.get("death_year"), int) or c["death_year"] > 1955 for c in creators):
            continue
        if any(c.get("wikidata_qid") and c["wikidata_qid"] in by_qid and
               by_qid[c["wikidata_qid"]].get("death_year") not in (None, c["death_year"]) for c in creators):
            # Keep the local audit honest if Wikidata-derived tables disagree.
            raise RuntimeError(f"creator death-year mismatch in {r['pby_path']}")
        selected.append(r)

    author_slugs: dict[str, dict] = {}
    used_slugs: set[str] = set(RESERVED_AUTHORS)
    authors_meta: dict[str, dict] = {}

    def author_for(c: dict, register: bool = True) -> dict:
        name = c.get("name") or ""
        qid = c.get("wikidata_qid")
        entry = author_slugs.get(name)
        if entry is None:
            man = MANUAL_AUTHORS.get(name)
            if man:
                slug, english = man
            elif qid and by_qid.get(qid, {}).get("label_en"):
                english = by_qid[qid]["label_en"]
                slug = slugify(english)
            elif qid:
                english = ""
                slug = qid.lower()
            else:
                english = ""
                slug = "pby-" + hashlib.sha1(name.encode("utf-8")).hexdigest()[:10]
            base, n = slug, 2
            while slug in used_slugs:
                slug = f"{base}-{n}"
                n += 1
            used_slugs.add(slug)
            entry = {"slug": slug, "name": name, "english": english, "qid": qid,
                     "death_year": c.get("death_year")}
            author_slugs[name] = entry
        if register:
            authors_meta[entry["slug"]] = {
                "id": entry["slug"],
                "name": name,
                "english": entry["english"],
                "wikidata": qid,
                "death_year": c.get("death_year"),
                "death_year_source": c.get("death_year_source"),
            }
        return entry

    works = []
    for r in selected:
        authors = r.get("authors") or []
        if not authors:
            continue
        primary = author_for(authors[0])
        extra = [author_for(a) for a in authors[1:]]
        translators = [author_for(t, register=False) for t in (r.get("translators") or [])]
        width = int(r["pby_work_id"])
        wid = f"pby-{width}"
        record = {
            "pby_id": width,
            "pby_path": r["pby_path"],
            "author_id": primary["slug"],
            "title": r["title"],
            "source_edition": r.get("source_edition"),
            "source_edition_year": r["source_edition_year"],
            "genre": r.get("genre") or "",
            "work_id": wid,
            "bytes": 0,
            "sha256": "",
            "creator_deaths": [c["death_year"] for c in list(authors) + list(r.get("translators") or [])],
        }
        if extra:
            record["coauthors"] = [{"id": a["slug"], "name": a["name"]} for a in extra]
        if translators:
            record["translators"] = [{"id": t["slug"], "name": t["name"], "death_year": t.get("death_year")}
                                      for t in translators]
        works.append(record)

    works.sort(key=lambda w: w["pby_id"])
    return {
        "source": f"https://github.com/{PBY_REPO}",
        "pby_commit": PBY_COMMIT,
        "rights_index": f"https://github.com/HeOCR/htext/blob/{HTEXT_COMMIT}/data/pby/v3/pby_rights_index.v1.jsonl.gz",
        "rights_checked": "2026-12-25",
        "credit": CREDIT,
        "note": "Unpointed (txt_stripped) public-domain Hebrew works from the Project Ben-Yehuda dump. "
                "Selection: public domain in Israel and the US per HeOCR/htext per-entry rights index; "
                "independently verified here that every author/translator death year is <=1955 and every "
                "source edition year is <=1930. PBY license: public domain; credit requested, not required.",
        "authors": authors_meta,
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=12)
    ap.add_argument("--refresh-metadata", action="store_true")
    args = ap.parse_args()
    if args.refresh_metadata or not os.path.exists(SNAPSHOT):
        snapshot = make_snapshot()
        with open(SNAPSHOT, "w", encoding="utf-8") as f:
            json.dump(snapshot, f, ensure_ascii=False, indent=2)
            f.write("\n")
    else:
        snapshot = json.load(open(SNAPSHOT, encoding="utf-8"))
    works = snapshot["works"]
    os.makedirs(args.output, exist_ok=True)
    errors = []

    def task(item):
        idx, w = item
        try:
            path = work_file(w)
            dest = os.path.join(args.output, path)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            if os.path.exists(dest) and w.get("sha256"):
                got = sha256_file(dest)
                if got == w["sha256"]:
                    return idx, os.path.getsize(dest), got, None
            rel = "txt_stripped/" + w["pby_path"].lstrip("/") + ".txt"
            raw = fetch(f"{RAW_BASE}/{rel}")
            if len(raw) < 50:
                raise RuntimeError("unexpected empty file")
            with open(dest, "wb") as f:
                f.write(raw)
            return idx, len(raw), hashlib.sha256(raw).hexdigest(), None
        except Exception as e:  # noqa: BLE001
            return idx, 0, "", str(e)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for i, (idx, size, sha, err) in enumerate(ex.map(task, enumerate(works)), 1):
            w = works[idx]
            if err:
                errors.append((work_file(w), err))
                print(f"ERROR {work_file(w)}: {err}", file=sys.stderr, flush=True)
                continue
            w["bytes"], w["sha256"] = size, sha
            if i % 100 == 0 or i == len(works):
                print(f"[{i}/{len(works)}] {work_file(w)}: {size:,} bytes", flush=True)
    if errors:
        return 1
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(works)} Project Ben-Yehuda works, {sum(w['bytes'] for w in works)/1e6:.2f} MB, {len(snapshot['authors'])} authors")
    return 0


if __name__ == "__main__":
    sys.exit(main())
