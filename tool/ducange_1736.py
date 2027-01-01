#!/usr/bin/env python3
"""Extract Tier A candidate entries from the 6-volume Venice 1736–1740 Benedictine
edition of Du Cange's Glossarium ad Scriptores Mediae et Infimae Latinitatis.

All six Internet Archive volumes are Google Books / Italian National Library
digitizations explicitly carrying Public Domain Mark 1.0 (PDM 1.0), completely
independent of BnF Gallica and of the CC BY-NC-ND 2.0 FR École des chartes XML.

The OCR is unproofread 18th-century typography (with long-s 'f' substitutions and
multi-column artifacts), so every extracted article is explicitly marked
``needs_review`` and retains its exact volume ID and OCR line number.

Usage:
    python3 tool/ducange_1736.py [--input-dir DIR] [--output-dir DIR]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent

VOLUMES = [
    {
        "label": "vol1_A-B",
        "tomus": "Tomus I (A–B, 1736)",
        "ia_id": "bub_gb_Jc3BYN5IZ30C",
        "djvu_name": "bub_gb_Jc3BYN5IZ30C_djvu.txt",
        "bytes": 5188477,
        "sha256": "6af51f3c930be12349a32a71a681c9089acfb68404cfd91b75e29d4117f2131a",
        "letters": "AB",
        "min_line": 5800,  # skips Praefatio de causis corruptae Latinitatis & Index Auctorum
    },
    {
        "label": "vol2_C-D",
        "tomus": "Tomus II (C–D, 1737)",
        "ia_id": "bub_gb_6nJe69AlKR8C",
        "djvu_name": "bub_gb_6nJe69AlKR8C_djvu.txt",
        "bytes": 6427050,
        "sha256": "c6e1a727565afbee3fc1075403376a7c0f0fda70d36d5c8a570fabd0e7889ff4",
        "letters": "CD",
        "min_line": 180,
    },
    {
        "label": "vol3_E-K",
        "tomus": "Tomus III (E–K, 1738)",
        "ia_id": "bub_gb_ZfH3-3lB4p0C",
        "djvu_name": "bub_gb_ZfH3-3lB4p0C_djvu.txt",
        "bytes": 6809869,
        "sha256": "49b1d0ce1c07ff5479173dc94e9718eee0f68a05da7601a847e599ade52800d9",
        "letters": "EFGHIJK",
        "min_line": 115,
    },
    {
        "label": "vol4_L-O",
        "tomus": "Tomus IV (L–O, 1739)",
        "ia_id": "bub_gb_FVdwaKVd0jYC",
        "djvu_name": "bub_gb_FVdwaKVd0jYC_djvu.txt",
        "bytes": 5643131,
        "sha256": "2f770db3b6bff9f1ec355f60281fdca159db708b1b56e487754ed06152df0542",
        "letters": "LMNO",
        "min_line": 110,
    },
    {
        "label": "vol5_P-R",
        "tomus": "Tomus V (P–R, 1739)",
        "ia_id": "bub_gb_iSFDXCKdSvkC",
        "djvu_name": "bub_gb_iSFDXCKdSvkC_djvu.txt",
        "bytes": 5602262,
        "sha256": "466b78812959618d7cf7e072f119b5c6654a0ef721c78dc220bfb1166ee4e6e0",
        "letters": "PQR",
        "min_line": 115,
    },
    {
        "label": "vol6_S-Z",
        "tomus": "Tomus VI (S–Z, 1740)",
        "ia_id": "bub_gb_K25KOd95SBsC",
        "djvu_name": "bub_gb_K25KOd95SBsC_djvu.txt",
        "bytes": 6970540,
        "sha256": "50c072cfcc9a9bbfe92e436f53bf2de8e6530ed0ea4d7dbd62e7fb041c45f761",
        "letters": "STUVWXYZ",
        "min_line": 105,
    },
]

HEADER = (
    "Charles du Fresne, Sieur du Cange, Glossarium ad Scriptores Mediae et Infimae "
    "Latinitatis, Editio nova locupletior et auctior opera et studio Monachorum Ordinis "
    "S. Benedicti e Congregatione S. Mauri (Venice: Sebastianus Coleti, 1736–1740, 6 vols., A–Z). "
    "Internet Archive / Google Books Italian National Library scans (bub_gb_Jc3BYN5IZ30C, "
    "bub_gb_6nJe69AlKR8C, bub_gb_ZfH3-3lB4p0C, bub_gb_FVdwaKVd0jYC, bub_gb_iSFDXCKdSvkC, "
    "bub_gb_K25KOd95SBsC), all Public Domain Mark 1.0 (PDM 1.0). Heuristic candidate "
    "extraction from raw IA DjVu OCR by CrispFolio, marked needs_review."
)

# Stopwords / Roman numerals / running-head fragments that should never start a dictionary article.
BAD_HEADS = {
    "GLOSSARIUM", "LATINITATIS", "MEDIAE", "INFIMAE", "TOMUS", "PRIMUS", "SECUNDUS",
    "TERTIUS", "QUARTUS", "QUINTUS", "SEXTUS", "VENETIIS", "INDEX", "PRAEFATIO",
    "VIDE", "VID", "ITEM", "LIB", "CAP", "ART", "TIT", "COL", "PAG", "FOL", "NUM",
    "ANN", "ANNO", "CHARTA", "TABULAR", "CONCIL", "HIST", "CHRON", "GLOSS", "COD",
    "II", "III", "IV", "VI", "VII", "VIII", "IX", "XI", "XII", "XIII", "XIV", "XV",
    "XVI", "XVII", "XVIII", "XIX", "XX", "XXI", "XXII", "XXIII", "XXIV", "XXV",
    "XXX", "XL", "LX", "LXX", "LXXX", "XC", "CC", "CCC", "CD", "DC", "DCC", "DCCC",
    "CM", "MM", "MDCCXXXVI", "MDCCXXXVII", "MDCCXXXVIII", "MDCCXXXIX", "MDCCXL",
}

# Match an ALL-CAPS headword (allowing OCR 'l' for 'I' inside uppercase), optionally preceded
# by a Maurist addition marker (^, *, †, ‡, %, +, digit).
HEAD_RE = re.compile(
    r"^\s*(?:[\^\*\+\†\‡\%\§\~\-]{1,2}\s*|\d{1,2}\s*\.?\s*)?"
    r"([A-Z][A-Zl]{2,34}(?:-[A-Z][A-Zl]{1,20})?)\s*([,.;:])"
)
# Skip pure running-header lines (e.g., "123 A B A" or "C A B 456" or bare page/column numbers).
RUNNING_HEADER_RE = re.compile(
    r"^\s*(?:\d{1,4}\s+[A-Z](?:\s+[A-Z]){1,5}|[A-Z](?:\s+[A-Z]){1,5}\s+\d{1,4}|\d{1,4})\s*$"
)
ROMAN_RE = re.compile(r"^[IVXLCDM]+$")


def normalize_headword(raw: str) -> str:
    """Fix obvious OCR lowercase 'l' inside an ALL-CAPS Latin headword (e.g., FELPARlA -> FELPARIA)."""
    return re.sub(r"(?<=[A-Z])l(?=[A-Z])", "I", raw).strip(" -.,;:")


def parse_volume(text: str, vol: dict) -> list[dict]:
    """Heuristically segment one Venice 1736–1740 volume into candidate dictionary entries."""
    lines = text.splitlines()
    letters = vol["letters"]
    letter_rank = {ch: idx for idx, ch in enumerate(letters)}
    min_line = vol["min_line"]
    max_rank_seen = 0
    # Wait for 5 consecutive headwords in a new letter before advancing letter monotonicity floor
    letter_counts: dict[int, int] = {}

    entries: list[dict] = []
    current: dict | None = None
    last_col = ""

    for line_no, raw in enumerate(lines, 1):
        if line_no < min_line:
            continue
        s = re.sub(r"\s+", " ", raw).strip()
        if not s:
            continue
        if RUNNING_HEADER_RE.fullmatch(s):
            num_m = re.search(r"\d{1,4}", s)
            if num_m:
                last_col = num_m.group(0)
            continue

        m = HEAD_RE.match(s)
        started = False
        if m:
            raw_hw = m.group(1)
            punct = m.group(2)
            hw = normalize_headword(raw_hw)
            first_ch = hw[0]
            # Check volume letter bounds, stopword exclusion, and non-Roman-numeral filter
            if (
                len(hw) >= 3
                and first_ch in letter_rank
                and hw not in BAD_HEADS
                and not (ROMAN_RE.fullmatch(hw) and len(hw) <= 6)
            ):
                rank = letter_rank[first_ch]
                # Allow same letter, next letter, or 1 letter back (for cross-column/addenda drift)
                if rank >= max(0, max_rank_seen - 1) and rank <= max_rank_seen + 2:
                    # Require either text after punctuation OR Maurist/comma/period headword line
                    rest = s[m.end():].strip()
                    if rest or punct in (".", ","):
                        letter_counts[rank] = letter_counts.get(rank, 0) + 1
                        if rank > max_rank_seen and letter_counts[rank] >= 6:
                            max_rank_seen = rank
                        current = {
                            "headword": hw,
                            "volume": vol["label"],
                            "tomus": vol["tomus"],
                            "ia_id": vol["ia_id"],
                            "line": line_no,
                            "col_hint": last_col,
                            "parts": [s],
                        }
                        entries.append(current)
                        started = True
        if not started and current is not None:
            # Cap runaway OCR tail noise at 12,000 chars per candidate entry
            if sum(len(x) for x in current["parts"]) < 12000:
                current["parts"].append(s)

    for idx, e in enumerate(entries, 1):
        e["id"] = f"ducange1736-{vol['label']}-{e['line']}"
        e["ordinal_in_vol"] = idx
        e["body"] = " ".join(e.pop("parts"))
        e["status"] = "needs_review"
    return entries


def ensure_volume_file(vol: dict, input_dir: Path) -> Path:
    input_dir.mkdir(parents=True, exist_ok=True)
    dest = input_dir / f"{vol['label']}_{vol['ia_id']}_djvu.txt"
    if not dest.exists():
        url = f"https://archive.org/download/{vol['ia_id']}/{vol['djvu_name']}"
        req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-ducange1736/1.0"})
        with urllib.request.urlopen(req, timeout=180) as r:
            dest.write_bytes(r.read())
    raw = dest.read_bytes()
    sha = hashlib.sha256(raw).hexdigest()
    if len(raw) != vol["bytes"] or sha != vol["sha256"]:
        raise SystemExit(
            f"SHA-256/byte mismatch for {vol['ia_id']}: got {len(raw)} / {sha}, "
            f"expected {vol['bytes']} / {vol['sha256']}"
        )
    return dest


def write_outputs(entries: list[dict], out_dir: Path) -> dict:
    out_dir.mkdir(parents=True, exist_ok=True)
    jsonl_path = out_dir / "ducange-1736-candidates.jsonl"
    with jsonl_path.open("w", encoding="utf-8") as jf:
        for e in entries:
            jf.write(json.dumps(e, ensure_ascii=False) + "\n")

    tei_path = out_dir / "ducange-1736-ocr.xml"
    lines: list[str] = [
        '<?xml version="1.0" encoding="UTF-8"?>\n',
        '<TEI xmlns="http://www.tei-c.org/ns/1.0">\n',
        "<teiHeader><fileDesc><titleStmt>",
        "<title>Du Cange, Glossarium ad Scriptores Mediae et Infimae Latinitatis (Venice 1736–1740, OCR candidates)</title>",
        "<author>Charles du Fresne, Sieur du Cange</author>",
        "</titleStmt><publicationStmt><availability><licence>LicenseRef-Public-Domain</licence></availability></publicationStmt>"
        "<sourceDesc><p>",
        escape(HEADER),
        "</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n",
    ]
    for e in entries:
        col_part = f"; col marker {e['col_hint']}" if e.get("col_hint") else ""
        note = f"Du Cange {e['tomus']} ({e['ia_id']}), OCR line {e['line']}{col_part}; needs_review"
        lines.append(
            f'<entry xml:id="{escape(e["id"])}" n="{escape(e["headword"])}">'
            f'<form><orth xml:lang="la">{escape(e["headword"])}</orth></form>'
            f'<sense><def>{escape(e["body"])}</def></sense>'
            f"<note>{escape(note)}</note>"
            f"</entry>\n"
        )
    lines.append("</body></text></TEI>\n")
    tei_bytes = "".join(lines).encode("utf-8")
    tei_path.write_bytes(tei_bytes)

    jsonl_bytes = jsonl_path.read_bytes()
    meta = {
        "id": "ducange-1736-ocr",
        "title": "Glossarium Mediae et Infimae Latinitatis · Venice 1736–1740 (OCR, needs review)",
        "author": "Charles du Fresne, Sieur du Cange; Monachi Ordinis S. Benedicti",
        "edition": "Venice 1736–1740 (6 vols., A–Z) · IA PDM 1.0 OCR candidates",
        "language": "la",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": HEADER,
        "entries": len(entries),
        "tei_file": tei_path.name,
        "tei_bytes": len(tei_bytes),
        "tei_sha256": hashlib.sha256(tei_bytes).hexdigest(),
        "jsonl_file": jsonl_path.name,
        "jsonl_bytes": len(jsonl_bytes),
        "jsonl_sha256": hashlib.sha256(jsonl_bytes).hexdigest(),
        "volumes": [
            {
                "label": v["label"],
                "tomus": v["tomus"],
                "ia_id": v["ia_id"],
                "url": f"https://archive.org/details/{v['ia_id']}",
                "licenseurl": "http://creativecommons.org/publicdomain/mark/1.0/",
                "bytes": v["bytes"],
                "sha256": v["sha256"],
                "entries": sum(1 for e in entries if e["volume"] == v["label"]),
            }
            for v in VOLUMES
        ],
    }
    (out_dir / "metadata.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return meta


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--input-dir", type=Path, default=ROOT / "build" / "ducange-1736-raw")
    ap.add_argument("--output-dir", type=Path, default=ROOT / "build" / "ducange-1736")
    args = ap.parse_args()

    all_entries: list[dict] = []
    for vol in VOLUMES:
        path = ensure_volume_file(vol, args.input_dir)
        text = path.read_text(encoding="utf-8", errors="replace")
        vol_entries = parse_volume(text, vol)
        all_entries.extend(vol_entries)
        print(f"{vol['label']:10s} ({vol['ia_id']}) | {len(vol_entries):5,d} candidate entries")

    meta = write_outputs(all_entries, args.output_dir)
    print(
        f"TOTAL: {meta['entries']:,} candidate entries | "
        f"{meta['tei_bytes']/1e6:.2f} MB TEI | sha256={meta['tei_sha256']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
