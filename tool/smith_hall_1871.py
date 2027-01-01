#!/usr/bin/env python3
"""Build a Tier A TEI P5 candidate dictionary from the public-domain 1871
Smith & Hall *Copious and Critical English–Latin Dictionary* (Internet Archive
`copiouscriticale00smit`, `NOT_IN_COPYRIGHT`).

Every input byte is verified against its pinned SHA-256 before extraction.
Every emitted entry is explicitly marked `needs_review` and preserves its
1-based OCR line number, printed headword, optional POS tag, and segmented
Roman-numeral senses.

Usage:
    python3 tool/smith_hall_1871.py [--input-dir DIR] [--output-dir DIR]
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import re
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent

ITEM_ID = "copiouscriticale00smit"
REMOTE_NAME = "copiouscriticale00smit_djvu.txt"
LOCAL_NAME = "smith_hall_1871.txt"
EXPECTED_BYTES = 11415202
EXPECTED_SHA256 = "f3088c825c86ad5548936c8ec6edfc93d000c09f2d0667b5b7f8235dbaf6b40c"

# Match lowercase English headwords like:
#   abandon: ...
#   abandoning, abandonment: ...
#   abaft (adv.), ...
#   nurturing (subs.): ...
#   abide by: ...
_HEAD_COLON_RE = re.compile(
    r"^([a-z][a-z\-']{1,28}"
    r"(?:(?:,\s+[a-z][a-z\-']{1,28})|(?:\s+[a-z]{2,12}))?)"
    r"(?:\s*\((subs?\.|n\.|v\.?\s*[ti]?\.?|adj\.|adv\.|prep\.|conj\.|interj\.|pron\.|part\.|pl\.|impers\.)\))?"
    r"\s*:\s*(.*)$"
)
_HEAD_POS_COMMA_RE = re.compile(
    r"^([a-z][a-z\-']{1,28})"
    r"\s*\((subs?\.|n\.|v\.?\s*[ti]?\.?|adj\.|adv\.|prep\.|conj\.|interj\.|pron\.|part\.|pl\.|impers\.)\)"
    r"\s*,\s*(.*)$"
)
# Skip prose/abbreviation lines that happen to start lowercase and contain a colon.
_SKIP_STARTS = {
    "cf", "esp", "fig", "met", "phr", "obs", "lit", "prop", "transf", "poet",
    "rare", "also", "note", "syn", "opp", "comp", "dimin", "prov", "med",
    "bot", "anat", "arch", "mil", "naut", "law", "theol", "gram", "rhet",
    "math", "mus", "astr", "eccl", "hist", "geog", "lit", "etc", "e.g", "i.e",
    "viz", "sc", "al", "id", "ib", "ibid", "vid", "vide", "adv", "adj", "subs",
    "subst", "prep", "conj", "interj", "pron", "part", "pl", "sing", "gen",
    "dat", "acc", "abl", "nom", "voc", "inf", "imp", "perf", "fut", "pres",
    "pass", "act", "dep", "trans", "intrans", "abs", "refl", "impers", "freq",
    "incept", "desid", "p", "v", "q", "s", "ex", "in", "ad", "de", "et", "ut",
    "si", "non", "sed", "vel", "aut", "nec", "cum", "per", "pro", "sub", "ab",
    "to", "of", "the", "a", "an", "for", "with", "from", "by", "on", "at", "as",
    "or", "and", "not", "no", "so", "be", "is", "are", "was", "were", "it",
    "he", "she", "we", "they", "his", "her", "its", "our", "one", "two",
}
_ROMAN_SPLIT_RE = re.compile(
    r"(?=(?:^|\s)(?:I{1,3}|IV|V|VI|VII|VIII|IX|X)\.\s+[A-Z])"
)
_BIDI_RE = re.compile(r"[\u200e\u200f\u202a-\u202e\u2066-\u2069]")


def _clean_line(raw: str) -> str:
    s = raw.replace("\x0c", " ").replace("\r", " ")
    s = _BIDI_RE.sub("", s)
    s = "".join(ch if ch in ("\n", "\t") or ord(ch) >= 32 else " " for ch in s)
    # Strip leading OCR column bar artifacts like "| "
    s = re.sub(r"^[|¦]+\s*", "", s.strip())
    return re.sub(r"[ \t]+", " ", s).strip()


def _join_lines(parts: list[str]) -> str:
    out: list[str] = []
    for p in parts:
        p = p.strip()
        if not p:
            continue
        if out and (out[-1].endswith("¬") or (out[-1].endswith("-") and not out[-1].endswith("--"))):
            out[-1] = out[-1][:-1] + p
        else:
            out.append(p)
    return re.sub(r"\s+", " ", " ".join(out)).strip()


def _normalize_pos(raw: str | None) -> str:
    if not raw:
        return ""
    s = re.sub(r"\s+", " ", raw.strip().lower())
    if s.startswith(("subs", "n.")):
        return "noun"
    if s.startswith("v"):
        return "verb"
    if s.startswith("adj"):
        return "adj"
    if s.startswith("adv"):
        return "adv"
    if s.startswith("prep"):
        return "prep"
    if s.startswith("conj"):
        return "conj"
    if s.startswith("interj"):
        return "interj"
    if s.startswith("pron"):
        return "pron"
    if s.startswith("part"):
        return "part"
    return s.rstrip(".")


def _segment_senses(body: str) -> list[dict[str, str]]:
    chunks = [c.strip() for c in _ROMAN_SPLIT_RE.split(body) if c.strip()]
    if len(chunks) <= 1:
        return [{"n": "1", "text": body}]
    out: list[dict[str, str]] = []
    for idx, ch in enumerate(chunks[:16], 1):
        m = re.match(r"^(I{1,3}|IV|V|VI|VII|VIII|IX|X)\.\s+(.*)$", ch)
        if m:
            txt = m.group(2).strip()
            if txt:
                out.append({"n": m.group(1), "text": txt})
                continue
        out.append({"n": str(idx), "text": ch})
    return out or [{"n": "1", "text": body}]


def parse_smith_hall(text: str) -> list[dict]:
    """Extract A–Z English–Latin candidate entries from Smith & Hall 1871 OCR."""
    lines = text.splitlines()
    # Locate body bounds (after abbreviations list, before INDEX OF PROPER NAMES).
    start_idx = 0
    end_idx = len(lines)
    for i, raw in enumerate(lines):
        s = raw.strip()
        if start_idx == 0 and (s.startswith("a, or (before vowels) an:") or s.startswith("abacus:")):
            start_idx = i
        if i > start_idx and s.startswith("INDEX OF PROPER NAMES"):
            end_idx = i
            break

    entries: list[dict] = []
    current: dict | None = None
    prev_blank = True
    # Track current letter monotonically (0='a'..25='z') to reject non-alphabetical false colons.
    cur_letter = 0
    next_letter_streak = 0
    pending_next = 0

    for idx in range(start_idx, end_idx):
        line_no = idx + 1
        s = _clean_line(lines[idx])
        if not s:
            prev_blank = True
            continue
        # Skip ALL-CAPS running page headers (e.g. "UNSOUNDNESS", "ZOOPHYTE")
        if prev_blank and re.fullmatch(r"[A-Z][A-Z\s\-]{2,32}", s):
            continue

        matched = None
        if prev_blank:
            m = _HEAD_COLON_RE.match(s) or _HEAD_POS_COMMA_RE.match(s)
            if m:
                raw_hw = m.group(1).strip()
                raw_pos = m.group(2)
                rest = m.group(3).strip()
                first_word = re.split(r"[\s,]+", raw_hw)[0].strip("-'")
                letter_ord = ord(first_word[0]) - ord("a") if first_word else -1
                # Allow current letter, next letter (or +2 for rare sparse jumps like x->y->z),
                # or immediate predecessor (-1) for occasional 3-column interleaving at letter edges.
                in_window = (cur_letter - 1) <= letter_ord <= (cur_letter + 2)
                if (
                    len(first_word) >= 2
                    and first_word not in _SKIP_STARTS
                    and in_window
                    and len(rest) >= 2
                ):
                    matched = (raw_hw, raw_pos, rest, letter_ord)

        if matched is not None:
            raw_hw, raw_pos, rest, letter_ord = matched
            if letter_ord > cur_letter:
                if letter_ord == pending_next:
                    next_letter_streak += 1
                else:
                    pending_next = letter_ord
                    next_letter_streak = 1
                if next_letter_streak >= 3:
                    cur_letter = letter_ord
                    next_letter_streak = 0
            else:
                next_letter_streak = 0

            hw_parts = [p.strip(" ,-'") for p in raw_hw.split(",") if p.strip(" ,-'")]
            primary = hw_parts[0]
            variants = [v for v in hw_parts[1:] if v and v != primary]
            pos = _normalize_pos(raw_pos)
            printed = f"{raw_hw} ({raw_pos})" if raw_pos else raw_hw
            current = {
                "id": f"smith-hall-1871-{line_no}",
                "line": line_no,
                "headword": primary,
                "variants": variants,
                "printed_headword": printed,
                "pos": pos,
                "parts": [rest],
                "ocr_start": s,
            }
            entries.append(current)
            prev_blank = False
            continue

        if current is not None and len(current["parts"]) < 80:
            current["parts"].append(s)
        prev_blank = False

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 12 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        e["body"] = body
        e["senses"] = _segment_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def fetch_source(input_dir: Path) -> Path:
    input_dir.mkdir(parents=True, exist_ok=True)
    dest = input_dir / LOCAL_NAME
    if not dest.exists():
        url = f"https://archive.org/download/{ITEM_ID}/{REMOTE_NAME}"
        req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-SmithHall/1.0"})
        with urllib.request.urlopen(req, timeout=240) as resp:
            dest.write_bytes(resp.read())
    raw = dest.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if len(raw) != EXPECTED_BYTES or digest != EXPECTED_SHA256:
        raise SystemExit(
            f"SHA-256/byte mismatch for {ITEM_ID}: got {len(raw)} B / {digest}, "
            f"expected {EXPECTED_BYTES} B / {EXPECTED_SHA256}"
        )
    return dest


def build(input_dir: Path, output_dir: Path) -> dict:
    src = fetch_source(input_dir)
    text = src.read_text(encoding="utf-8", errors="replace")
    entries = parse_smith_hall(text)
    if not entries:
        raise SystemExit("No entries extracted from Smith & Hall 1871")

    output_dir.mkdir(parents=True, exist_ok=True)
    jsonl_gz_path = output_dir / "smith-hall-1871-candidates.jsonl.gz"
    tei_path = output_dir / "smith-hall-1871-ocr.xml"

    jsonl_bytes = "".join(json.dumps(e, ensure_ascii=False) + "\n" for e in entries).encode("utf-8")
    with gzip.GzipFile(
        filename="", mode="wb", fileobj=jsonl_gz_path.open("wb"), compresslevel=9, mtime=0
    ) as gz:
        gz.write(jsonl_bytes)

    attribution = (
        "William Smith and Theophilus D. Hall, A Copious and Critical English-Latin Dictionary "
        "(New York: Harper & Brothers / London: John Murray, 1871). Internet Archive item "
        f"{ITEM_ID} (NOT_IN_COPYRIGHT, public domain). Heuristic OCR candidate TEI extraction "
        "by CrispFolio, marked needs_review."
    )
    total_senses = 0
    multi_sense = 0
    with tei_path.open("w", encoding="utf-8") as tf:
        tf.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        tf.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        tf.write("<teiHeader><fileDesc><titleStmt>")
        tf.write("<title>Smith &amp; Hall English–Latin Dictionary · 1871 (OCR, needs review)</title>")
        tf.write("<author>William Smith; Theophilus D. Hall</author>")
        tf.write("</titleStmt><publicationStmt><availability><p>LicenseRef-Public-Domain</p>")
        tf.write("</availability></publicationStmt><sourceDesc><p>")
        tf.write(escape(f"{attribution} Source SHA-256: {EXPECTED_SHA256}."))
        tf.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for e in entries:
            senses = e["senses"]
            total_senses += len(senses)
            if len(senses) > 1:
                multi_sense += 1
            orths = f'<orth xml:lang="en">{escape(e["headword"])}</orth>'
            for v in e.get("variants", []):
                orths += f'<orth xml:lang="en" type="variant">{escape(v)}</orth>'
            gram = f'<gramGrp><pos>{escape(e["pos"])}</pos></gramGrp>' if e.get("pos") else ""
            sense_xml = "".join(
                f'<sense n="{escape(s["n"])}"><def>{escape(s["text"])}</def></sense>'
                for s in senses
            )
            note = (
                f"Smith & Hall 1871 ({ITEM_ID}), OCR line {e['line']}, "
                f"printed headword {e['printed_headword']}, needs_review"
            )
            tf.write(
                f'<entry xml:id="{escape(e["id"])}" n="{escape(e["id"])}">'
                f"<form>{orths}</form>{gram}{sense_xml}<note>{escape(note)}</note>"
                "</entry>\n"
            )
        tf.write("</body></text></TEI>\n")

    tei_bytes = tei_path.read_bytes()
    gz_bytes = jsonl_gz_path.read_bytes()
    meta = {
        "id": "smith-hall-1871-ocr",
        "tier": "A",
        "title": "Smith & Hall English–Latin Dictionary · 1871 (OCR, needs review)",
        "author": "William Smith; Theophilus D. Hall",
        "edition": "London & New York 1871 · IA Public Domain OCR",
        "language": "en",
        "licence": "LicenseRef-Public-Domain",
        "source": f"https://archive.org/details/{ITEM_ID}",
        "attribution": attribution,
        "input_item": ITEM_ID,
        "input_file": REMOTE_NAME,
        "input_bytes": EXPECTED_BYTES,
        "input_sha256": EXPECTED_SHA256,
        "entries": len(entries),
        "senses": total_senses,
        "multi_sense_entries": multi_sense,
        "tei_file": tei_path.name,
        "tei_bytes": len(tei_bytes),
        "tei_sha256": hashlib.sha256(tei_bytes).hexdigest(),
        "jsonl_gz_file": jsonl_gz_path.name,
        "jsonl_gz_bytes": len(gz_bytes),
        "jsonl_gz_sha256": hashlib.sha256(gz_bytes).hexdigest(),
    }
    (output_dir / "metadata.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"smith-hall-1871-ocr | {len(entries):,d} entries ({total_senses:,d} senses, "
        f"{multi_sense:,d} multi-sense) | {len(tei_bytes) / 1e6:.2f} MB TEI | "
        f"sha256={meta['tei_sha256'][:12]}"
    )
    return meta


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--input-dir", type=Path, default=ROOT / "build" / "wave3-tier-a-raw")
    ap.add_argument("--output-dir", type=Path, default=ROOT / "build" / "smith-hall-1871")
    args = ap.parse_args()
    build(args.input_dir, args.output_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
