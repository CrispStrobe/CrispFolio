#!/usr/bin/env python3
"""Mirror the Greek and English Plato corpus of The Plato Reader.

    python3 tool/mirror_plato.py --output build/hf-crispfolio-sources

The source is The Plato Reader by John H. Boyer,
https://github.com/johnhboyer-sys/plato-reader (code MIT), at the deployed data
of the commit recorded in PLATO_READER_COMMIT.  Its Greek text is John Burnet's
Oxford edition, released by the project as CC0 1.0; its primary English
translations are the public-domain Loeb translations, taken through the Perseus
TEI files whose encoding is CC BY-SA 4.0; its alternate Jowett translations are
public domain (Project Gutenberg).  The reader's row alignment is used to make
the texts line up by Stephanus section.

We mirror only the text rows, not the reader's morphology/LSJ data or web app.
Each work gets separate JSON files for its Greek, primary English and optional
Jowett variants at

    authors/plato/works/<work>/plato-reader/<variant>.json

Each JSON file is a list of {"ref": "17a", "text": "..."} rows.  The snapshot
with per-source book hashes and all attribution is tool/plato_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "plato_works.json")
PLATO_READER_COMMIT = "2042e5abe12b1db32bdecd5747a51032e20e5dd3"
REPO = "johnhboyer-sys/plato-reader"
SITE = "https://plato.johnhboyer.com"
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
WORK_SOURCE_URL = f"https://raw.githubusercontent.com/{REPO}/{PLATO_READER_COMMIT}/shared/lib/works.ts"

GREEK_LICENCE = "CC0-1.0"
GREEK_CREDIT = (
    "Plato, Opera, ed. John Burnet (Oxford Classical Text, 1900–1907); Greek line text "
    "released CC0 1.0 by The Plato Reader, John H. Boyer, "
    "https://github.com/johnhboyer-sys/plato-reader"
)
ENGLISH_LICENCE = "CC-BY-SA-4.0"
ENGLISH_CREDIT = (
    "Plato in Twelve Volumes (Loeb Classical Library), public-domain translations by "
    "Harold North Fowler, Walter Rangeley Maitland Lamb, Robert Gregg Bury and Paul Shorey; "
    "Perseus TEI encoding CC BY-SA 4.0, https://github.com/PerseusDL/canonical-greekLit; "
    "row alignment from The Plato Reader (MIT), https://github.com/johnhboyer-sys/plato-reader"
)
JOWETT_LICENCE = "CC-BY-SA-4.0"
JOWETT_CREDIT = (
    "Benjamin Jowett, The Dialogues of Plato, 3rd ed. (Oxford, 1892), public domain, "
    "Project Gutenberg; row alignment from The Plato Reader (MIT), "
    "https://github.com/johnhboyer-sys/plato-reader; reference TEI encoding "
    "CC BY-SA 4.0, https://github.com/PerseusDL/canonical-greekLit"
)


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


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


def ts_string(block: str, key: str) -> str | None:
    m = re.search(rf"\b{re.escape(key)}:\s*'((?:\\.|[^'\\])*)'", block)
    if not m:
        return None
    raw = m.group(1)
    return re.sub(r"\\(.)", lambda x: {"n": "\n", "t": "\t"}.get(x.group(1), x.group(1)), raw)


def ts_blocks(text: str) -> list[str]:
    """The object literals of WORKS[], ignoring braces in strings and comments."""
    m = re.search(r"export const WORKS[^=]*=\s*\[", text)
    if not m:
        return []
    start = m.end()
    depth, i, n = 1, start, len(text)
    blocks: list[str] = []
    block_start = None
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            i = text.find("\n", i)
            if i < 0:
                break
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            end = text.find("*/", i + 2)
            i = n if end < 0 else end + 2
            continue
        if c in "'\"`":
            quote, i = c, i + 1
            while i < n:
                if text[i] == "\\":
                    i += 2
                    continue
                if text[i] == quote:
                    break
                i += 1
            i += 1
            continue
        if c == "[":
            depth += 1
        elif c == "]":
            depth -= 1
            if depth == 0:
                break
        elif c == "{":
            if depth == 1 and block_start is None:
                block_start = i
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 1 and block_start is not None:
                blocks.append(text[block_start:i + 1])
                block_start = None
        i += 1
    return blocks


def parse_works(text: str) -> list[dict]:
    out = []
    for block in ts_blocks(text):
        wid = ts_string(block, "id")
        if not wid:
            continue
        greek_source = re.search(
            r"greekSource:\s*\{\s*short:\s*'((?:\\.|[^'\\])*)',\s*full:\s*'((?:\\.|[^'\\])*)'",
            block,
        )
        books_m = re.search(r"\bbooks:\s*(\d+)", block)
        transl = []
        tr_block = re.search(r"translations:\s*\[(.*?)\n    \]", block, re.S)
        if tr_block:
            for item in re.findall(r"\{[^{}]*\}", tr_block.group(1), re.S):
                tid = ts_string(item, "id")
                if not tid:
                    continue
                transl.append({
                    "id": tid,
                    "name": ts_string(item, "name"),
                    "short": ts_string(item, "short"),
                    "slot": ts_string(item, "slot"),
                })
        primary = next((t for t in transl if t.get("slot") == "english"), None)
        if primary is None:
            primary = next((t for t in transl if t["id"] != "jowett"), None)
        jowett = next((t for t in transl if t["id"] == "jowett"), None)
        slug = re.sub(r"(?<=[a-z])(?=[A-Z0-9])", "-", wid).lower()
        out.append({
            "id": wid,
            "slug": slug,
            "tlg": None,  # filled by the order of WORKS: TLG 0059 works 001..036
            "title": ts_string(block, "title") or wid,
            "greek_title": ts_string(block, "greekTitle"),
            "abbr": ts_string(block, "abbr"),
            "author": ts_string(block, "author") or "Plato",
            "books": int(books_m.group(1)) if books_m else 1,
            "greek_edition": ts_string(block, "greekEdition"),
            "greek_source_short": greek_source.group(1) if greek_source else None,
            "greek_source_full": greek_source.group(2) if greek_source else None,
            "blurb": ts_string(block, "blurb"),
            "period": ts_string(block, "period"),
            "authenticity": ts_string(block, "authenticity"),
            "narrator": ts_string(block, "narrator"),
            "primary_translation": primary,
            "jowett": bool(jowett),
        })
    for n, w in enumerate(out, 1):
        w["tlg"] = f"0059-{n:03d}"
    return out


def splice_labels(text: str, events: list[tuple[int, str]]) -> str:
    """Put speaker labels into text at the offsets the source gives."""
    if not events:
        return text
    events = sorted((max(0, min(len(text), off)), label) for off, label in events if label)
    if not events:
        return text
    out: list[str] = []
    last = 0
    for off, label in events:
        if off < last:
            continue
        out.append(text[last:off])
        if out and out[-1] and not out[-1][-1].isspace():
            out.append(" ")
        out.append(label.strip())
        if off < len(text) and not text[off:off + 1].isspace():
            out.append(" ")
        last = off
    out.append(text[last:])
    return "".join(out)


def clean(text: str) -> str:
    text = text.replace("\r", " ").replace("\n", " ").replace("\t", " ")
    text = text.replace("\u00ad", "")
    return re.sub(r"\s+", " ", text).strip()


def extract_work(work: dict, book_data: list[tuple[int, dict, str]]) -> dict:
    """Return rows for grc/eng and optional jowett, plus source book hashes."""
    rows: dict[str, list[dict]] = {"grc": [], "eng": []}
    jowett_rows: dict[str, list[str]] = {}
    jowett_order: list[str] = []
    used: dict[str, int] = {}
    source_stats = []

    for book_no, data, sha in book_data:
        segments = data.get("segments") or []
        source_stats.append({
            "book": book_no,
            "url": f"{SITE}/data/{work['id']}/book-{book_no:02d}.json",
            "sha256": sha,
            "segments": len(segments),
        })
        for seg in segments:
            base_ref = str(seg.get("column") or "").strip()
            if not base_ref:
                continue
            k = used.get(base_ref, 0) + 1
            used[base_ref] = k
            ref = base_ref if k == 1 else f"{base_ref}.{k}"

            # Greek: join the printed lines, then splice the printed sigla.
            lines = seg.get("greek") or []
            joined_parts: list[str] = []
            starts: dict[int, int] = {}
            pos = 0
            for i, line in enumerate(lines):
                if i:
                    joined_parts.append(" ")
                    pos += 1
                starts[int(line.get("n", i + 1))] = pos
                txt = str(line.get("text") or "")
                joined_parts.append(txt)
                pos += len(txt)
            greek = "".join(joined_parts)
            events = []
            for s in seg.get("speakers") or []:
                line_no = int(s.get("line", -1))
                if line_no in starts:
                    events.append((starts[line_no] + int(s.get("offset", 0)), str(s.get("label") or "")))
            greek = clean(splice_labels(greek, events))
            if greek:
                rows["grc"].append({"ref": ref, "text": greek})

            # Primary English: the chunk text with its turn lead-ins spliced in.
            eng = seg.get("english") or {}
            eng_text = str(eng.get("text") or "")
            eng_events = [
                (int(t.get("offset", 0)), str(t.get("display") or ""))
                for t in (eng.get("turns") or [])
            ]
            eng_text = clean(splice_labels(eng_text, eng_events))
            if eng_text:
                rows["eng"].append({"ref": ref, "text": eng_text})

        # Alternate translation is carried on the book's turnFlow.
        flow = data.get("turnFlow") or {}
        for t in flow.get("turns") or []:
            alt = (t.get("alt") or {}).get("jowett") or {}
            alt_text = alt.get("e")
            g = t.get("g") or {}
            col = str(g.get("c") or "").strip()
            if alt_text and col:
                if col not in jowett_rows:
                    jowett_rows[col] = []
                    jowett_order.append(col)
                label = t.get("d")
                piece = f"{label} {alt_text}" if label else str(alt_text)
                jowett_rows[col].append(clean(piece))

    if jowett_rows:
        # Keep the same section order as the Greek rows; append any turnFlow-only refs.
        grc_refs = [r["ref"] for r in rows["grc"]]
        order = [r for r in grc_refs if r in jowett_rows] + [r for r in jowett_order if r not in grc_refs]
        rows["jowett"] = [
            {"ref": ref, "text": clean(" ".join(jowett_rows[ref]))}
            for ref in order
            if clean(" ".join(jowett_rows[ref]))
        ]
    return {"rows": rows, "source_books": source_stats}


def make_snapshot(works: list[dict]) -> dict:
    entries = []
    for w in works:
        primary = w["primary_translation"] or {"id": "loeb", "name": "Loeb Classical Library", "short": "Loeb"}
        variants = [{
            "variant_id": "grc",
            "language": "grc",
            "edition": w.get("greek_source_full") or w.get("greek_edition") or "",
            "licence": GREEK_LICENCE,
            "credit": GREEK_CREDIT,
        }, {
            "variant_id": "eng",
            "language": "en",
            "edition": f"Plato in Twelve Volumes, Loeb Classical Library; {primary['name']}",
            "translator": primary["name"],
            "translator_short": primary["short"],
            "licence": ENGLISH_LICENCE,
            "credit": ENGLISH_CREDIT,
        }]
        if w.get("jowett"):
            variants.append({
                "variant_id": "jowett",
                "language": "en",
                "edition": "The Dialogues of Plato, 3rd ed. (Oxford, 1892); Benjamin Jowett",
                "translator": "Benjamin Jowett (3rd ed., 1892)",
                "translator_short": "Jowett",
                "licence": JOWETT_LICENCE,
                "credit": JOWETT_CREDIT,
            })
        entry = {
            **{k: w[k] for k in (
                "id", "slug", "tlg", "title", "greek_title", "abbr", "author", "books",
                "greek_edition", "greek_source_short", "greek_source_full", "blurb", "period",
                "authenticity", "narrator",
            )},
            "source_id": "plato-reader",
            "primary_translation": primary,
            "jowett": bool(w.get("jowett")),
            "variants_meta": variants,
        }
        for v in variants:
            entry.setdefault("variants", {})[v["variant_id"]] = {
                **v,
                "file": f"authors/plato/works/{w['slug']}/plato-reader/{v['variant_id']}.json",
                "bytes": 0,
                "sha256": "",
            }
        entries.append(entry)
    return {
        "source": f"https://github.com/{REPO}",
        "site": SITE,
        "commit": PLATO_READER_COMMIT,
        "works_ts_url": WORK_SOURCE_URL,
        "checked": "2026-12-25",
        "note": "36-work Thrasyllan Plato corpus of The Plato Reader. Greek: Burnet OCT, released CC0 1.0 by the project. Primary English: public-domain Loeb translations, Perseus TEI encoding CC BY-SA 4.0. Alternate English for 12 works: Jowett 3rd ed. 1892, public domain; this aligned variant is distributed under CC BY-SA 4.0 because its row alignment is derived from the Perseus reference flow. Reader code is MIT; morphology/LSJ data are not mirrored.",
        "works": entries,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--refresh-metadata", action="store_true")
    ap.add_argument("--only", action="append", default=None, help="work id (for testing)")
    args = ap.parse_args()

    works_ts = fetch(WORK_SOURCE_URL).decode("utf-8")
    works = parse_works(works_ts)
    if not works:
        print("could not parse works.ts", file=sys.stderr)
        return 1
    if args.only:
        wanted = set(args.only)
        works = [w for w in works if w["id"] in wanted]

    snapshot = make_snapshot(works) if (args.refresh_metadata or not os.path.exists(SNAPSHOT) or args.only) else json.load(open(SNAPSHOT, encoding="utf-8"))
    snapshot_by_id = {w["id"]: w for w in snapshot["works"]}

    # Download all book files first (small and parallel).
    tasks = [(w, n) for w in works for n in range(1, int(w["books"]) + 1)]
    raw_books: dict[tuple[str, int], tuple[dict, str]] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        def get_book(item):
            w, n = item
            url = f"{SITE}/data/{w['id']}/book-{n:02d}.json"
            raw = fetch(url)
            return w["id"], n, json.loads(raw.decode("utf-8")), sha256_bytes(raw)
        for wid, n, data, sha in ex.map(get_book, tasks):
            raw_books[(wid, n)] = (data, sha)

    os.makedirs(args.output, exist_ok=True)
    for w in works:
        book_data = [(n, raw_books[(w["id"], n)][0], raw_books[(w["id"], n)][1]) for n in range(1, int(w["books"]) + 1)]
        extracted = extract_work(w, book_data)
        entry = snapshot_by_id[w["id"]]
        for vid, rows in extracted["rows"].items():
            if vid == "jowett" and not entry.get("jowett"):
                continue
            payload = json.dumps(rows, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
            meta = entry["variants"][vid]
            dest = os.path.join(args.output, meta["file"])
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with open(dest, "wb") as f:
                f.write(payload)
            meta["bytes"] = len(payload)
            meta["sha256"] = sha256_bytes(payload)
            meta["rows"] = len(rows)
            meta["source_books"] = extracted["source_books"]
        print(f"{w['id']}: grc={len(extracted['rows']['grc'])} eng={len(extracted['rows']['eng'])}" +
              (f" jowett={len(extracted['rows'].get('jowett', []))}" if entry.get("jowett") else ""))

    if not args.only:
        with open(SNAPSHOT, "w", encoding="utf-8") as f:
            json.dump(snapshot, f, ensure_ascii=False, indent=2)
            f.write("\n")
    total = sum(v["bytes"] for w in snapshot["works"] for v in w["variants"].values() if v.get("bytes"))
    print(f"Mirrored {len(snapshot['works'])} Plato works, {total/1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
