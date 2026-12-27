#!/usr/bin/env python3
"""Mirror Aristotle in Greek, with English and German translations aligned
by Bekker column, paragraphs and canonical lines.

    python3 tool/mirror_aristotle.py --output build/hf-crispfolio-sources

Greek: The Aristotle Reader's line corpus (CC0 1.0), except De Plantis
(CC BY-SA 4.0); hold Rhetorica ad Alexandrum pending clearance. The Reader's deployed
book files carry one segment per Bekker column (or synthetic chapter column),
with printed line numbers and a table of contents.  English: the Reader's
primary facing translations, except that translations whose rights were not
cleared for worldwide public domain are replaced by Perseus TEI (CC BY-SA 4.0)
where available, or omitted.  German: Project Gutenberg e-texts of Rolfes
(Topik, Erste Analytik) and Gudemann (Poetik), split at their printed Bekker
marginalia.  Rows are JSON objects {"ref": "1094a", "text": "...", "lines":
[{"n": "1094a1", "offset": 0}, ...]}; offsets are character offsets into text.
The snapshot with per-item clearance is tool/aristotle_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import html
import json
import os
import re
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "aristotle_works.json")
CHECKED = "2026-12-25"
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
ARISTOTLE_REPO = "johnhboyer-sys/aristotle-reader"
ARISTOTLE_COMMIT = "82e392f93282ac0c16764129d475db1fe89d284c"
SITE = "https://aristotle.johnhboyer.com"
PERSEUS_COMMIT = "7d430e754771db61a4ae6dc3e79965bf937623e9"
PERSEUS_REPO = "PerseusDL/canonical-greekLit"

GREEK_LICENCE = "CC0-1.0"
GREEK_CREDIT = (
    "Aristotle (and Porphyry, Isagoge), Greek text from The Aristotle Reader's line corpus, "
    "released CC0 1.0 by John H. Boyer, https://github.com/johnhboyer-sys/aristotle-reader; "
    "editions per work as recorded in the edition field."
)
PERSEUS_LICENCE = "CC-BY-SA-4.0"
PERSEUS_CREDIT = (
    "English translation from the Perseus Digital Library TEI edition, CC BY-SA 4.0 "
    "(https://github.com/PerseusDL/canonical-greekLit); translation as named in the edition field"
)
PD_LICENCE = "LicenseRef-Public-Domain"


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
        books_m = re.search(r"\bbooks:\s*(\d+)", block)
        transl = []
        tr_block = re.search(r"translations:\s*\[(.*?)\n    \]", block, re.S)
        if tr_block:
            body = tr_block.group(1)
            # Drop the spread expression for private translations.
            for item in re.findall(r"\{[^{}]*\}", body, re.S):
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
        if primary is None and transl:
            primary = transl[0]
        slug = re.sub(r"(?<=[a-z])(?=[A-Z0-9])", "-", wid).lower()
        out.append({
            "id": wid,
            "slug": slug,
            "title": ts_string(block, "title") or wid,
            "greek_title": ts_string(block, "greekTitle"),
            "abbr": ts_string(block, "abbr"),
            "author": ts_string(block, "author") or "Aristotle",
            "books": int(books_m.group(1)) if books_m else 1,
            "greek_edition": ts_string(block, "greekEdition"),
            "blurb": ts_string(block, "blurb"),
            "authenticity": ts_string(block, "authenticity"),
            "primary_translation": primary,
        })
    return out


def manifest_info(wid: str) -> dict:
    url = f"https://raw.githubusercontent.com/{ARISTOTLE_REPO}/{ARISTOTLE_COMMIT}/manifests/{wid}.yaml"
    try:
        raw = fetch(url).decode("utf-8", "ignore")
    except Exception:
        return {}
    out = {}
    for key in ("tlg_author", "tlg_work"):
        m = re.search(rf"^\s*{key}:\s*[\"']?([0-9A-Za-z_-]+)", raw, re.S | re.M)
        if m:
            out[key] = m.group(1)
    return out


def clean(text: str) -> str:
    text = text.replace("\r", " ").replace("\n", " ").replace("\t", " ")
    text = text.replace("\u00ad", "")
    return re.sub(r"\s+", " ", text).strip()


def clean_with_map(text: str) -> tuple[str, list[int]]:
    """Collapse whitespace and return a map from old character index to new."""
    out: list[str] = []
    mapping = [0] * (len(text) + 1)
    gap = False
    for i, ch in enumerate(text):
        mapping[i] = len(out)
        if ch.isspace() or ch == "\u00ad":
            gap = len(out) > 0
            continue
        if gap:
            out.append(" ")
            gap = False
        out.append(ch)
    mapping[len(text)] = len(out)
    return "".join(out).strip(), mapping


def rows_with_lines(text: str, lines: list[tuple[str, int]]) -> dict:
    "Make a JSON row; offsets are mapped into the cleaned text if necessary."
    cleaned = clean(text)
    offs = []
    for n, off in lines:
        if not n:
            continue
        # Offset to token boundary: the importer uses the character offset to
        # choose the next token, so a slightly early/late offset is harmless.
        off = max(0, min(len(text), off))
        offs.append((n, off))
    # Keep only ascending line marks.
    last = -1
    good = []
    for n, off in sorted(offs, key=lambda x: x[1]):
        if off < last:
            continue
        last = off
        good.append((n, off))
    # If text needed collapsing, recompute offsets approximately by walking.
    marker = [0] * (len(text) + 1)
    oi = 0
    outlen = 0
    gap = False
    out_chars: list[str] = []
    for i, ch in enumerate(text):
        marker[i] = len(out_chars)
        if ch.isspace() or ch == "\u00ad":
            gap = len(out_chars) > 0
            continue
        if gap:
            out_chars.append(" ")
            gap = False
        out_chars.append(ch)
    marker[len(text)] = len(out_chars)
    # leading/trailing spaces were stripped by clean; adjust by finding clean in joined
    joined = "".join(out_chars)
    start = len(joined) - len(joined.lstrip())
    if start:
        marker = [max(0, m - start) for m in marker]
    return {
        "ref": None,
        "text": cleaned,
        "lines": [{"n": n, "offset": max(0, min(len(cleaned), marker[off]))} for n, off in good],
    }


def merge_rows(rows: list[dict]) -> list[dict]:
    """Merge rows with the same canonical ref (columns split at book bounds)."""
    out: list[dict] = []
    by_ref: dict[str, int] = {}
    for row in rows:
        ref = row["ref"]
        if not ref:
            continue
        if ref in by_ref:
            prev = out[by_ref[ref]]
            off = len(prev["text"]) + 1
            prev["lines"] += [{"n": l["n"], "offset": off + l["offset"]} for l in row.get("lines", [])]
            prev["text"] = (prev["text"] + " " + row["text"]).strip()
        else:
            by_ref[ref] = len(out)
            out.append(row)
    return out


def extract_site_work(w: dict, data: list[tuple[int, dict, str]]) -> dict:
    """Return Greek and English rows from the site's per-book segments."""
    greek_rows = []
    english_rows = []
    source_books = []
    for book_no, book, sha in data:
        segments = book.get("segments") or []
        source_books.append({
            "book": book_no,
            "url": f"{SITE}/data/{w['id']}/book-{book_no:02d}.json",
            "sha256": sha,
            "segments": len(segments),
        })
        for seg in segments:
            ref = str(seg.get("column") or "").strip()
            if not ref:
                continue
            # Greek lines from the Reader's line corpus.
            gtext_parts: list[str] = []
            glines: list[tuple[str, int]] = []
            pos = 0
            for i, line in enumerate(seg.get("greek") or []):
                txt = clean(str(line.get("text") or ""))
                if not txt:
                    continue
                if gtext_parts:
                    # Dehyphenate line-end hyphenated Greek words.
                    if gtext_parts[-1].endswith(("-", "–", "—")) and re.match(r"^[^\W\d_]", txt, re.U):
                        gtext_parts[-1] = gtext_parts[-1][:-1]
                        pos -= 1
                    else:
                        gtext_parts.append(" ")
                        pos += 1
                glines.append((f"{ref}{line.get('n')}" if re.fullmatch(r"\d+", str(line.get("n") or "")) else "", pos))
                gtext_parts.append(txt)
                pos += len(txt)
            greek = "".join(gtext_parts).strip()
            if greek:
                gid = ref
                row = {
                    "ref": gid,
                    "text": greek,
                    "lines": [{"n": n, "offset": off} for n, off in glines if n],
                }
                greek_rows.append(row)

            # English primary with the Reader's Bekker line gutter.
            eng = seg.get("english") or {}
            raw = str(eng.get("text") or "")
            if not raw.strip():
                continue
            # Map raw offsets through whitespace folding.
            markers = []
            for m in eng.get("bekker") or []:
                n = m.get("n")
                off = int(m.get("offset") or 0)
                if n is not None and re.fullmatch(r"\d+", str(n)):
                    markers.append((f"{ref}{n}", off))
            if markers:
                row = rows_with_lines(raw, markers)
            else:
                row = {"ref": ref, "text": clean(raw), "lines": []}
            row["ref"] = ref
            english_rows.append(row)
    return {"grc": merge_rows(greek_rows), "eng": merge_rows(english_rows), "source_books": source_books}


def extract_secondary_rows(data: list[tuple[int, dict, str]], key: str, overlay: bool = False) -> list[dict]:
    """Rows from the Reader's column chunks for a secondary translation/overlay.

    Each segment already carries the pieces of the secondary translation for
    that Bekker column (sometimes more than one chapter in the same column), so
    joining them in order gives one aligned row per column without guessing.
    """
    rows: list[dict] = []
    for _book_no, book, _sha in data:
        for seg in book.get("segments") or []:
            ref = str(seg.get("column") or "").strip()
            if not ref:
                continue
            arr = (seg.get("overlays") or {}).get(key, []) if overlay else seg.get(key, [])
            parts = [clean(str(x.get("text") or "")) for x in arr if x.get("text")]
            text = clean(" ".join(parts))
            if text:
                rows.append({"ref": ref, "text": text, "lines": []})
    return merge_rows(rows)


def parse_tei_columns(xml: str) -> list[dict]:
    """Perseus English TEI: one row per Bekker column milestone."""
    root = ET.fromstring(xml)
    ns = ""
    if root.tag.startswith("{"):
        ns = root.tag.split("}")[0] + "}"
    rows: list[dict] = []
    state = {"ref": None, "parts": [], "lines": [], "pos": 0, "skip": 0}
    def finish_column():
        if state["ref"] is None:
            return
        raw = "".join(state["parts"])
        if raw.strip():
            row = rows_with_lines(raw, state["lines"])
            row["ref"] = state["ref"]
            rows.append(row)
    def start_column(n: str):
        if state["ref"] == n and not "".join(state["parts"]).strip():
            return
        finish_column()
        state["ref"] = n
        state["parts"] = []
        state["lines"] = []
        state["pos"] = 0
    def add(s: str | None):
        if not s or state["ref"] is None or state["skip"]:
            return
        # Keep whitespace, but collapse later; track offsets in raw string.
        state["parts"].append(s)
        state["pos"] += len(s)
    def walk(e):
        tag = e.tag.split("}")[-1]
        if tag in ("note", "figure", "table", "bibl", "ref"):
            state["skip"] += 1
            for child in e:
                walk(child)
            state["skip"] -= 1
            add(e.tail)
            return
        if tag == "milestone":
            unit = e.attrib.get("unit")
            n = e.attrib.get("n")
            if unit == "page" and n and re.fullmatch(r"\d{1,4}[ab]", str(n)):
                # Start a new column.  Keep any prefix before the first one out.
                start_column(str(n))
            elif unit == "line" and n and state["ref"] is not None:
                state["lines"].append((f"{state['ref']}{n}", state["pos"]))
            add(e.tail)
            return
        if tag == "div" and e.attrib.get("subtype") == "bekker_page" and re.fullmatch(r"\d{1,4}[ab]", str(e.attrib.get("n") or "")):
            start_column(str(e.attrib["n"]))
            for child in e:
                walk(child)
            finish_column()
            state["ref"] = None
            state["parts"] = []
            state["lines"] = []
            state["pos"] = 0
            add(" ")
            add(e.tail)
            return
        if tag in ("p", "head", "div", "ab"):
            if tag == "head":
                # Editorial chapter headings are skipped: only the translation
                # itself belongs in the aligned column rows.
                add(" ")
                add(e.tail)
                return
            for child in e:
                walk(child)
            if tag in ("p", "div", "ab"):
                add(" ")
            add(e.tail)
            return
        add(e.text)
        for child in e:
            walk(child)
        add(e.tail)
    walk(root)
    finish_column()
    return merge_rows(rows)


# German books.  Each entry gives the PG number, work id, translator and dates.
GERMAN_PG = [
    {
        "pg": 78739, "wid": "Top", "title": "Topik", "translator": "Eugen Rolfes",
        "dates": "1852–1932", "year": "1922",
        "basis": "Eugen Rolfes died 1932; translation published 1922 (1st ed. 1919). Public domain in the US (pre-1931) and EU/UK (life+70 expired 2002).",
        "kind": "sidenote",
    },
    {
        "pg": 78423, "wid": "APr", "title": "Lehre vom Schluss (Erste Analytik)",
        "translator": "Eugen Rolfes", "dates": "1852–1932", "year": "1921",
        "basis": "Eugen Rolfes died 1932; translation published 1921. Public domain in the US (pre-1931) and EU/UK (life+70 expired 2002).",
        "kind": "sidenote",
    },
    {
        "pg": 16880, "wid": "Poet", "title": "Über die Dichtkunst",
        "translator": "Alfred Gudemann", "dates": "1862–1942", "year": "1921",
        "basis": "Alfred Gudemann died 1942; translation published 1921. Public domain in the US (pre-1931) and EU/UK (life+70 expired 2012).",
        "kind": "gudemann",
    },
]


def pg_body(raw: str) -> str:
    text = raw.replace("\r\n", "\n").replace("\r", "\n")
    m = re.search(r"\*\*\* START OF (?:THE PROJECT GUTENBERG EBOOK|THIS PROJECT GUTENBERG EBOOK).*?\*\*\*(.*?)(?:\*\*\* END OF|\Z)", text, re.S | re.I)
    if m:
        return m.group(1).strip("\n")
    return text


def clean_german_markup(text: str) -> str:
    # Project Gutenberg typographic markers: italics _x_, bold =x=,
    # letter-spaced +x+, and inline page references (S. n).
    text = re.sub(r"\(S\.\s*\d+\)", " ", text)
    text = re.sub(r"\[Sidenote:[^\]]*\]", " ", text)
    text = text.replace("_", "").replace("=", "")
    text = re.sub(r"\+([^+\n]{1,30})\+", r"\1", text)
    text = re.sub(r"\[(\d+)\]", r"[\1]", text)
    return text


def parse_german_sidenote(raw: str) -> list[dict]:
    body = pg_body(raw)
    marks = list(re.finditer(r"\[Sidenote:\s*(\d{2,4})\s*([ab])(?:\s+(\d{1,2}))?\]", body))
    if not marks:
        return []
    start = marks[0].start()
    end = len(body)
    # Stop before the endnotes/register.
    for pat in (r"\nAnmerkungen\.?\s*\n", r"\nAnmerkungen\s*\n", r"\nNamen- und Sachverzeichnis", r"\nSachregister"):
        m = re.search(pat, body[marks[-1].end():], re.I)
        if m:
            pos = marks[-1].end() + m.start()
            if pos < end:
                end = pos
    rows: list[dict] = []
    for i, m in enumerate(marks):
        nxt = marks[i + 1].start() if i + 1 < len(marks) else end
        if m.start() >= end:
            break
        raw_text = body[m.end():min(nxt, end)]
        # Drop chapter headings in parentheses lost in OCR? Keep them as text.
        text = clean_german_markup(raw_text)
        # Footnotes markers [12] are kept; line breaks folded.
        text = clean(text)
        ref = f"{m.group(1)}{m.group(2)}"
        if not text:
            continue
        lines = []
        # The Sidenote line number is the Bekker line at which the column begins.
        if m.group(3):
            lines.append({"n": f"{ref}{int(m.group(3))}", "offset": 0})
        else:
            lines.append({"n": f"{ref}1", "offset": 0})
        if rows and rows[-1]["ref"] == ref:
            prev = rows[-1]
            off = len(prev["text"]) + 1
            prev["text"] = (prev["text"] + " " + text).strip()
            prev["lines"] += [{"n": l["n"], "offset": off + l["offset"]} for l in lines]
        else:
            rows.append({"ref": ref, "text": text, "lines": lines})
    return rows


def parse_german_gudemann(raw: str) -> list[dict]:
    body = pg_body(raw)
    # Printed column markers are normally `(1447a)`; one `1459b` lost its
    # parentheses in the transcription and appears as a bare number.
    marks = list(re.finditer(r"\((\d{3,4}[ab])\)|(?<![\d(])(\d{3,4}[ab])(?![\d)])", body))
    if not marks:
        return []
    def mark_ref(m: re.Match) -> str:
        return m.group(1) or m.group(2)
    body_start = body.find("KAPITEL I")
    if body_start < 0:
        body_start = marks[0].start()
    end = len(body)
    for pat in (r"\nNAMENVERZEICHNIS", r"\nNamenverzeichnis", r"\nANMERKUNGEN"):
        m = re.search(pat, body[marks[-1].end():])
        if m:
            end = min(end, marks[-1].end() + m.start())
    # The first marker appears inside the first sentence; keep the text from
    # the start of the body up to it as part of the first column.
    rows: list[dict] = []
    first = marks[0]
    first_text = body[body_start:first.start()] + " " + body[first.end():min(marks[1].start() if len(marks) > 1 else end, end)]
    first_text = re.sub(r"(?m)^\s*KAPITEL\s+[IVXL]+\s*$", " ", first_text)
    first_text = clean(clean_german_markup(first_text))
    rows.append({"ref": mark_ref(first), "text": first_text, "lines": [{"n": f"{mark_ref(first)}1", "offset": 0}]})
    for i, m in enumerate(marks[1:], 1):
        nxt = marks[i + 1].start() if i + 1 < len(marks) else end
        text = body[m.end():min(nxt, end)]
        text = re.sub(r"(?m)^\s*KAPITEL\s+[IVXL]+\s*$", " ", text)
        text = clean(clean_german_markup(text))
        ref = mark_ref(m)
        if not text:
            continue
        rows.append({"ref": ref, "text": text, "lines": [{"n": f"{ref}1", "offset": 0}]})
    return rows


# Translations whose primary English text is cleared worldwide and PD, keyed
# by the Reader's translation id.  Unlisted primary translations are either
# replaced from Perseus or omitted.
PD_TRANSLATIONS = {
    "owen": ("Octavius Freire Owen", "1816–1873", "1853",
             "Octavius Freire Owen died 1873; translation published 1853. Public domain in the US and EU/UK."),
    "hardie": ("R. P. Hardie and R. K. Gaye", "1864–1942; 1875–1939", "1930",
               "Both translators died more than 70 years ago; translation published 1930. Public domain in the US (pre-1931) and EU/UK."),
    "stocks": ("J. L. Stocks", "1882–1937", "1922",
               "J. L. Stocks died 1937; translation published 1922. Public domain in the US and EU/UK."),
    "joachim": ("H. H. Joachim", "1868–1938", "1922",
                "H. H. Joachim died 1938; translations published 1908–1922. Public domain in the US and EU/UK."),
    "webster": ("E. W. Webster", "1860–1931", "1923",
                "E. W. Webster died 1931; translation published 1923. Public domain in the US and EU/UK."),
    "beare": ("J. I. Beare", "1855–1922", "1908",
              "J. I. Beare died 1922; translations published 1908. Public domain in the US and EU/UK."),
    "ross": ("G. R. T. Ross", "1878–1946", "1908",
             "G. R. T. Ross died 1946; Parva Naturalia translations published 1908. Public domain in the US and EU/UK."),
    "thompson": ("D’Arcy Wentworth Thompson", "1860–1948", "1910",
                 "D’Arcy Wentworth Thompson died 1948; translation published 1910. Public domain in the US and EU/UK."),
    "ogle": ("William Ogle", "1827–1912", "1912",
             "William Ogle died 1912; translation published 1912. Public domain in the US and EU/UK."),
    "farquharson": ("A. S. L. Farquharson", "1871–1942", "1912",
                    "A. S. L. Farquharson died 1942; translations published 1912. Public domain in the US and EU/UK."),
    "platt": ("Arthur Platt", "1860–1925", "1910",
              "Arthur Platt died 1925; translation published 1910. Public domain in the US and EU/UK."),
    "jenkinson": ("A. J. Jenkinson", "1874–1941", "1928",
                  "A. J. Jenkinson died 1941; translation published 1928. Public domain in the US (pre-1931) and EU/UK."),
    "pickard": ("W. A. Pickard-Cambridge", "1873–1952", "1928",
                "W. A. Pickard-Cambridge died 1952; translation published 1928. Public domain in the US (pre-1931) and EU/UK."),
    "solomon": ("J. Solomon", "1878–1953", "1915",
                "J. Solomon died 1953; translations published 1915. Public domain in the US and EU/UK."),
    "stock": ("St. George Stock", "1850–1922", "1915",
              "St. George Stock died 1922; translation published 1915. Public domain in the US and EU/UK."),
    "forster": ("E. S. Forster", "1879–1950", "1913–1927",
                "E. S. Forster died 1950; translations published 1913–1927. Public domain in the US and EU/UK."),
    "loveday_forster": ("T. Loveday and E. S. Forster", "1873–1952; 1879–1950", "1913",
                        "Both translators died more than 70 years ago; translations published 1913. Public domain in the US and EU/UK."),
    "dobson": ("J. F. Dobson", "1879–1945", "1914",
               "J. F. Dobson died 1945; translation published 1914. Public domain in the US and EU/UK."),
    "dowdall": ("L. D. Dowdall", "1878–1935", "1909",
                "L. D. Dowdall died 1935; translation published 1909. Public domain in the US and EU/UK."),
    "kenyon": ("Frederic G. Kenyon", "1863–1952", "1921",
               "Frederic G. Kenyon died 1952; translation published 1921. Public domain in the US and EU/UK."),
}

# Perseus eng2 files replace unsafe primary translations.  The key is the work
# id; the value is (TLG work id, translation id, translator, year).
PERSEUS_ENGLISH = {
    "Meta": ("025", "tredennick", "Hugh Tredennick", "1933"),
    "Pol": ("035", "rackham", "Harris Rackham", "1932"),
}
# These primary translations are Perseus TEI files whose encoding is CC BY-SA.
PERSEUS_PRIMARY = {
    "EN": ("010", "rackham", "Harris Rackham", "1926"),
    "Poet": ("034", "fyfe", "W. H. Fyfe", "1932"),
    "Rhet": ("038", "freese", "John Henry Freese", "1926"),
}
SKIP_ENGLISH: set[str] = set()
# When the primary English facing translation is not cleared worldwide, use
# the Reader's already-column-aligned public-domain secondary/overlay text.
SECONDARY_ENGLISH = {
    "Cat": ("owen", True, "Octavius Freire Owen", "1816–1873", "1853",
            "Octavius Freire Owen died 1873; translation published 1853 (Bohn). Public domain in the US and EU/UK."),
    "Int": ("owen", True, "Octavius Freire Owen", "1816–1873", "1853",
            "Octavius Freire Owen died 1873; translation published 1853 (Bohn). Public domain in the US and EU/UK."),
    "DA": ("ross", False, "Edwin Wallace", "1848–1884", "1882",
           "Edwin Wallace died 1884; translation published 1882 (Cambridge). Public domain in the US and EU/UK."),
    "APo": ("third", False, "Octavius Freire Owen", "1816–1873", "1853",
            "Octavius Freire Owen died 1873; translation published 1853 (Bohn). Public domain in the US and EU/UK."),
}
# The Reader's built-in Greek output for these works takes its column refs
# from a synthetic scheme; all are already covered by the Reader's segments.


def perseus_english(wid: str, tlg: str) -> list[dict]:
    url = (
        f"https://raw.githubusercontent.com/{PERSEUS_REPO}/{PERSEUS_COMMIT}/data/tlg0086/tlg{tlg}/"
        f"tlg0086.tlg{tlg}.perseus-eng2.xml"
    )
    return parse_tei_columns(fetch(url).decode("utf-8", "ignore"))


def german_rows(spec: dict) -> tuple[list[dict], bytes]:
    raw = fetch(f"https://www.gutenberg.org/ebooks/{spec['pg']}.txt.utf-8")
    text = raw.decode("utf-8", "ignore")
    if spec["kind"] == "sidenote":
        rows = parse_german_sidenote(text)
    else:
        rows = parse_german_gudemann(text)
    return rows, raw


def write_json(path: str, data: object) -> tuple[bytes, str]:
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(payload)
    return payload, sha256_bytes(payload)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--only", action="append", default=None, help="work id (for testing)")
    args = ap.parse_args()

    works_url = f"https://raw.githubusercontent.com/{ARISTOTLE_REPO}/{ARISTOTLE_COMMIT}/shared/lib/works.ts"
    works = parse_works(fetch(works_url).decode("utf-8", "ignore"))
    if not works:
        print("could not parse works.ts", file=sys.stderr)
        return 1
    if args.only:
        wanted = set(args.only)
        works = [w for w in works if w["id"] in wanted]

    # Fetch the site's books for all works.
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

    # Fetch manifests and Perseus replacements concurrently.
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        manifests = dict(zip([w["id"] for w in works], ex.map(lambda w: manifest_info(w["id"]), works)))
        p_eng: dict[str, list[dict]] = {}
        for wid, (tlg, *_rest) in {**PERSEUS_ENGLISH, **PERSEUS_PRIMARY}.items():
            if any(w["id"] == wid for w in works):
                p_eng[wid] = perseus_english(wid, tlg)

    os.makedirs(args.output, exist_ok=True)
    # TLG 0086-001 contains both Analytics; keep their pack bases separate.
    base_counts: dict[str, int] = {}
    for w in works:
        mf = manifests.get(w["id"], {})
        ta = mf.get("tlg_author") or ("2034" if w["id"] == "Isa" else "0086")
        tw = mf.get("tlg_work")
        base_counts[f"tlg{ta}.tlg{tw}"] = base_counts.get(f"tlg{ta}.tlg{tw}", 0) + 1
    entries = []
    for w in works:
        wid = w["id"]
        mf = manifests.get(wid, {})
        tlg_author = mf.get("tlg_author") or ("2034" if wid == "Isa" else "0086")
        tlg_work = mf.get("tlg_work")
        base_id = f"tlg{tlg_author}.tlg{tlg_work}" if tlg_work else f"aristotle.{w['slug']}"
        if base_counts.get(base_id, 0) > 1:
            base_id = f"{base_id}.{w['slug']}"
        data = [(n, raw_books[(wid, n)][0], raw_books[(wid, n)][1]) for n in range(1, int(w["books"]) + 1)]
        extracted = extract_site_work(w, data)
        variants: dict[str, dict] = {}
        author_id = "porphyry" if wid == "Isa" else "aristotle"
        work_dir = f"authors/{author_id}/works/{w['slug']}"
        gpath = f"{work_dir}/aristotle-reader/grc.json"
        # The CC0 corpus README explicitly excludes Plant and RhetAl.
        # Plant comes from First1KGreek (CC BY-SA 4.0); the 1966 Fuhrmann/TLG
        # derivation for RhetAl requires a separate redistribution grant.
        if wid != "RhetAl":
            gbytes, gsha = write_json(os.path.join(args.output, gpath), extracted["grc"])
            variants["grc"] = {
                "variant_id": "grc", "pack_suffix": "reader-grc", "language": "grc",
                "licence": ("CC-BY-SA-4.0" if wid == "Plant" else GREEK_LICENCE),
                "credit": ("Open Greek and Latin First1KGreek, Bekker (Oxford, 1837), lineation by John H. Boyer; CC BY-SA 4.0." if wid == "Plant" else GREEK_CREDIT),
                "edition": w.get("greek_edition") or "",
                "translator": None, "source": "The Aristotle Reader (line corpus)",
                "file": gpath, "rows": len(extracted["grc"]), "bytes": len(gbytes), "sha256": gsha,
                "source_books": extracted["source_books"],
            }

        # English
        if wid not in SKIP_ENGLISH:
            primary = w.get("primary_translation") or {}
            tid = primary.get("id") or ""
            translation_label = primary.get("name") or tid
            if wid in SECONDARY_ENGLISH:
                skey, is_overlay, person, dates, year, basis = SECONDARY_ENGLISH[wid]
                rows = extract_secondary_rows(data, skey, overlay=is_overlay)
                vedition = f"{person} ({year})"
                vcredit = f"{person} ({dates}) translation, public domain; column rows from The Aristotle Reader, John H. Boyer"
                vlicence = PD_LICENCE
                translator = person
            elif wid in PERSEUS_ENGLISH:
                tlg, pid, person, year = PERSEUS_ENGLISH[wid]
                rows = p_eng[wid]
                vedition = f"{person} ({year}); Perseus Digital Library"
                vcredit = PERSEUS_CREDIT
                vlicence = PERSEUS_LICENCE
                basis = ("English translation reproduced from the Perseus TEI edition; Perseus TEI encoding is CC BY-SA 4.0.")
                translator = person
            elif wid in PERSEUS_PRIMARY and tid in ("rackham", "fyfe", "freese"):
                # The Reader's primary text is the same Perseus translation.
                rows = extracted["eng"]
                person, year = (PERSEUS_PRIMARY[wid][2], PERSEUS_PRIMARY[wid][3])
                vedition = f"{person} ({year}); Perseus Digital Library"
                vcredit = PERSEUS_CREDIT
                vlicence = PERSEUS_LICENCE
                basis = "Translation and Perseus TEI source are CC BY-SA 4.0; rows and line gutter from The Aristotle Reader."
                translator = person
            elif tid in PD_TRANSLATIONS and not (wid == "Meta" and tid == "ross"):
                rows = extracted["eng"]
                person, dates, year, basis = PD_TRANSLATIONS[tid]
                vedition = f"{translation_label}"
                vcredit = f"{person} ({dates}) translation, public domain; row and line alignment from The Aristotle Reader, John H. Boyer"
                vlicence = PD_LICENCE
                translator = person
            else:
                rows = []
            if rows:
                epath = f"{work_dir}/aristotle-reader/eng.json"
                ebytes, esha = write_json(os.path.join(args.output, epath), rows)
                variants["eng"] = {
                    "variant_id": "eng", "pack_suffix": "reader-eng", "language": "en",
                    "licence": vlicence, "credit": vcredit, "edition": vedition,
                    "translator": translator, "source": "The Aristotle Reader / Perseus" if vlicence == PERSEUS_LICENCE else "The Aristotle Reader",
                    "file": epath, "rows": len(rows), "bytes": len(ebytes), "sha256": esha,
                    "rights_basis": basis,
                }

        # German Project Gutenberg translations, for the works they cover.
        for spec in GERMAN_PG:
            if spec["wid"] != wid:
                continue
            rows, raw = german_rows(spec)
            if not rows:
                continue
            dpath = f"{work_dir}/project-gutenberg/de-pg{spec['pg']}.json"
            dbytes, dsha = write_json(os.path.join(args.output, dpath), rows)
            rpath = f"{work_dir}/project-gutenberg/de-pg{spec['pg']}.txt"
            os.makedirs(os.path.dirname(os.path.join(args.output, rpath)), exist_ok=True)
            with open(os.path.join(args.output, rpath), "wb") as f:
                f.write(raw)
            variants["deu"] = {
                "variant_id": "deu", "pack_suffix": f"gutenberg-deu", "language": "de",
                "licence": PD_LICENCE,
                "credit": f"Project Gutenberg eBook #{spec['pg']}; {spec['translator']} ({spec['dates']}), public domain; split by Bekker marginalia",
                "edition": f"{spec['title']}; tr. {spec['translator']} ({spec['dates']}), {spec['year']}",
                "translator": spec["translator"], "source": "Project Gutenberg",
                "file": dpath, "raw_file": rpath, "rows": len(rows), "bytes": len(dbytes),
                "sha256": dsha, "raw_bytes": len(raw), "raw_sha256": sha256_bytes(raw),
                "source_url": f"https://www.gutenberg.org/ebooks/{spec['pg']}",
                "rights_basis": spec["basis"],
            }

        entries.append({
            "id": wid,
            "slug": w["slug"],
            "tlg_author": tlg_author,
            "tlg_work": tlg_work,
            "base_id": base_id,
            "title": w["title"],
            "greek_title": w.get("greek_title"),
            "abbr": w.get("abbr"),
            "author": w["author"],
            "author_id": author_id,
            "books": w["books"],
            "greek_edition": w.get("greek_edition"),
            "blurb": w.get("blurb"),
            "authenticity": w.get("authenticity"),
            "source_id": "aristotle-reader",
            "primary_translation": w.get("primary_translation"),
            "variants": variants,
        })
        print(f"{wid}: grc={len(extracted['grc'])}" + (f" eng={len(variants['eng']['rows'])}" if False else "") +
              f" variants={','.join(variants)}")

    snapshot = {
        "source": f"https://github.com/{ARISTOTLE_REPO}",
        "site": SITE,
        "commit": ARISTOTLE_COMMIT,
        "works_ts_url": works_url,
        "checked": CHECKED,
        "note": (
            "Aristotle (and Porphyry's Isagoge) from The Aristotle Reader's deployed corpus, "
            "with Greek line corpus CC0 1.0, De Plantis CC BY-SA 4.0 and Rhetorica ad Alexandrum Greek held pending clearance. English translations are the Reader's primary facing "
            "translations where worldwide public-domain clearance was verified, or Perseus TEI "
            "translations under CC BY-SA 4.0 (Meta, Pol and works whose primary may not be used). "
            "Where a primary translation was not cleared worldwide (Cat, Int, APo, DA), the "
            "Reader's column-aligned public-domain secondary translations are used instead: Owen "
            "for Cat, Int and APo, Wallace for DA. German Project Gutenberg translations (Rolfes, Gudemann) are public domain "
            "and split at their printed Bekker marginalia. Rows are per Bekker column; line "
            "milestones give canonical Bekker line starts. Only text rows are mirrored, not the "
            "Reader's morphology, LSJ, or web app."
        ),
        "works": entries,
    }
    if not args.only:
        with open(SNAPSHOT, "w", encoding="utf-8") as f:
            json.dump(snapshot, f, ensure_ascii=False, indent=2)
            f.write("\n")
    total = sum(v["bytes"] for w in entries for v in w["variants"].values())
    print(f"Mirrored {len(entries)} Aristotle works, {total/1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
