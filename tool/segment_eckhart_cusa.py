#!/usr/bin/env python3
"""Deterministic structural segmentation for monolithic Eckhart & Cusa witnesses (EC-02).

Segments immutable HF witnesses without modifying source bytes:
  1. Franz Pfeiffer (1857 / 1906), Deutsche Mystiker II (gmh) -> 4 historical
     divisions (Predigten, Tractate, Sprueche, Liber positionum) + individual
     sermon slices (~100-110 Predigten tagged with canonical EC-01 concordance
     IDs) + individual treatise slices (up to 18 Tractate).
  2. Paris 1514 Badius/Lefevre (badius-1514/la-ocr.txt) -> 20 individual Latin
     treatises of Nicholas of Cusa with exact line-range receipts.
  3. F. A. Scharpff (1862) German Cusa (de-ocr.txt) -> 13 individual German
     treatises & sermon divisions (long-s normalized, honest provisional Fraktur
     OCR quality metrics preserved).
  4. Philipp Strauch (1919) Paradisus anime intelligentis (gmh) -> individual
     sermons (1-64) with the 32 authentic Meister Eckhart sermons linked to
     EC-01 DW & Paradisus identifiers.
  5. Gustav Landauer (1903) Meister Eckharts mystische Schriften (de) ->
     individual Predigten (1-23), Traktate (1-7), Fragmente, and Sprueche.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
CONCORDANCE_PATH = ROOT / "tool" / "eckhart_concordance.json"

ROMAN_VALUES = {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100}

# Verified monotonic line boundaries in authors/nicholas-of-cusa/works/opera/badius-1514/la-ocr.txt
BADIUS_1514_PARENT_LINES = 41598
BADIUS_1514_TREATISES: list[dict[str, Any]] = [
    {"slug": "de-docta-ignorantia", "title": "De docta ignorantia", "start_line": 1264, "end_line": 5555},
    {"slug": "apologia-doctae-ignorantiae", "title": "Apologia doctae ignorantiae", "start_line": 5556, "end_line": 6453},
    {"slug": "de-coniecturis", "title": "De coniecturis", "start_line": 6454, "end_line": 9219},
    {"slug": "de-filiatione-dei", "title": "De filiatione Dei", "start_line": 9220, "end_line": 9745},
    {"slug": "de-genesi", "title": "De genesi", "start_line": 9746, "end_line": 10495},
    {"slug": "idiota-de-sapientia", "title": "Idiota de sapientia", "start_line": 10496, "end_line": 11224},
    {"slug": "idiota-de-mente", "title": "Idiota de mente", "start_line": 11225, "end_line": 12999},
    {"slug": "idiota-de-staticis-experimentis", "title": "Idiota de staticis experimentis", "start_line": 13000, "end_line": 13771},
    {"slug": "de-visione-dei", "title": "De visione Dei", "start_line": 13772, "end_line": 15753},
    {"slug": "de-pace-fidei", "title": "De pace fidei", "start_line": 15754, "end_line": 16622},
    {"slug": "cribratio-alkorani", "title": "Cribratio Alkorani", "start_line": 16623, "end_line": 20750},
    {"slug": "de-ludo-globi", "title": "De ludo globi", "start_line": 20751, "end_line": 22826},
    {"slug": "compendium", "title": "Compendium", "start_line": 22827, "end_line": 23481},
    {"slug": "trialogus-de-possest", "title": "Trialogus de possest", "start_line": 23482, "end_line": 24811},
    {"slug": "de-beryllo", "title": "De beryllo", "start_line": 24812, "end_line": 26048},
    {"slug": "de-dato-patris-luminum", "title": "De dato patris luminum", "start_line": 26049, "end_line": 26512},
    {"slug": "de-quaerendo-deum", "title": "De quaerendo Deum", "start_line": 26513, "end_line": 26969},
    {"slug": "de-venatione-sapientiae", "title": "De venatione sapientiae", "start_line": 26970, "end_line": 29411},
    {"slug": "de-apice-theoriae", "title": "De apice theoriae", "start_line": 29412, "end_line": 29989},
    {"slug": "de-concordantia-catholica", "title": "De concordantia catholica", "start_line": 29990, "end_line": 40830},
]

# Verified monotonic line boundaries in authors/nicholas-of-cusa/works/wichtigste-schriften/ia-bub-gb-huttxihrspcc/de-ocr.txt
SCHARPFF_1862_PARENT_LINES = 30178
SCHARPFF_1862_TREATISES: list[dict[str, Any]] = [
    {"slug": "de-docta-ignorantia", "title": "Von der Wissenschaft des Nichtwissens (De docta ignorantia)", "start_line": 421, "end_line": 5482},
    {"slug": "de-coniecturis", "title": "Von den Muthmaßungen (De coniecturis)", "start_line": 5483, "end_line": 7220},
    {"slug": "de-quaerendo-deum", "title": "Ueber das Gott Suchen (De quaerendo Deum)", "start_line": 7221, "end_line": 7542},
    {"slug": "de-dato-patris-luminum", "title": "Ueber die Gabe des Vaters der Lichter (De dato patris luminum)", "start_line": 7543, "end_line": 7854},
    {"slug": "de-genesi", "title": "Dialog über die Entstehung der Welt (De genesi)", "start_line": 7855, "end_line": 8132},
    {"slug": "de-visione-dei", "title": "Ueber das Sehen Gottes (De visione Dei)", "start_line": 8133, "end_line": 10175},
    {"slug": "trialogus-de-possest", "title": "Gespräch über das Seinkönnen (Trialogus de possest)", "start_line": 10176, "end_line": 10469},
    {"slug": "de-ludo-globi", "title": "Ueber das Globusspiel (De ludo globi)", "start_line": 10470, "end_line": 12986},
    {"slug": "de-venatione-sapientiae", "title": "Von der Jagd auf die Weisheit (De venatione sapientiae)", "start_line": 12987, "end_line": 14466},
    {"slug": "cribratio-alkorani", "title": "Sichtung (Kritik) des Alchoran (Cribratio Alkorani)", "start_line": 14467, "end_line": 18394},
    {"slug": "de-pace-fidei", "title": "Ueber den Frieden oder die Uebereinstimmung unter den Religionen (De pace fidei)", "start_line": 18395, "end_line": 19689},
    {"slug": "dogmatisch-ethische-exzerpte", "title": "Speciell Dogmatisch-Ethisches (Thematic Extracts from Cusa's Works & Sermons)", "start_line": 19690, "end_line": 28659},
    {"slug": "sermones-scharpff-auswahl", "title": "Predigten des Cardinals Nicolaus von Cusa (German Selection)", "start_line": 28660, "end_line": 30178},
]

# Known titles of the 18 Pfeiffer (1857) Tractate
PFEIFFER_TRACTATE_TITLES: dict[int, tuple[str, str | None]] = {
    1: ("Von der edelkeit der sêle", None),
    2: ("Von den drîn frâgen", None),
    3: ("Von dem anefluzze des vaters", None),
    4: ("Von dem adel der sêle", None),
    5: ("Daz buoch der götlîchen troestunge", "eckhart.tr.bgt"),
    6: ("Swester Katrei", None),
    7: ("Von der sêle werden", None),
    8: ("Von der geburt des êwigen wortes in der sêle", None),
    9: ("Von abegescheidenheit", "eckhart.tr.vab"),
    10: ("Von armuot des geistes", None),
    11: ("Von der übervart der gotheit", None),
    12: ("Von dem überschalle", None),
    13: ("Von dem schouwenden lebene", None),
    14: ("Sant Johannes sprichet", None),
    15: ("Von den zwein wegen", None),
    16: ("Von dem zorne der sêle", None),
    17: ("Die rede der underscheidunge", "eckhart.tr.rdu"),
    18: ("Diu glôse über daz êwangelium S. Johannis", None),
}

LANDAUER_1903_UNITS: list[tuple[str, str, str]] = [
    ("predigt", "1", "Vom Schweigen"),
    ("predigt", "2", "Vom Unwissen"),
    ("predigt", "3", "Von der Dunkelheit"),
    ("predigt", "4", "Von stetiger Freude"),
    ("predigt", "5", "Von der Stadt der Seele"),
    ("predigt", "6", "Vom namenlosen Gott"),
    ("predigt", "7", "Vom innersten Grunde"),
    ("predigt", "8", "Von der Vollendung der Zeit"),
    ("predigt", "9", "Ein Zweites vom namenlosen Gott"),
    ("predigt", "10", "Von guten Gaben"),
    ("predigt", "11", "Von unsagbaren Dingen"),
    ("predigt", "12", "Vom Leiden Gottes"),
    ("predigt", "13", "Von der Einheit der Dinge"),
    ("predigt", "14", "Wie Jesus am Stricke zog"),
    ("predigt", "15", "Von der Erkenntnis Gottes"),
    ("predigt", "16", "Von der Armut"),
    ("predigt", "17", "Von Gott und der Welt"),
    ("predigt", "18", "Von der Erneuerung des Geistes"),
    ("predigt", "19", "Von der Natur"),
    ("predigt", "20", "Von Gott und Mensch"),
    ("predigt", "21", "Vom Tod"),
    ("predigt", "22", "Was ist Gott?"),
    ("predigt", "23", "Vom persönlichen Wesen"),
    ("traktat", "1", "Von den Stufen der Seele"),
    ("traktat", "2", "Gespräch zwischen Schwester Kathrei und dem Beichtvater"),
    ("traktat", "3", "Von der Abgeschiedenheit"),
    ("traktat", "4", "Von der Ueberfreude"),
    ("traktat", "5", "Die Seele auf der Suche nach Gott"),
    ("traktat", "6", "Von der Ueberfahrt zur Gottheit"),
    ("traktat", "7", "Vom Zorn der Seele"),
]


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


CANONICAL_ROMAN_RE = re.compile(r"^C?(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3})$")


def roman_to_int(s: str) -> int | None:
    s = s.strip().upper()
    if not s or not CANONICAL_ROMAN_RE.match(s):
        return None
    total = 0
    prev = 0
    for ch in reversed(s):
        v = ROMAN_VALUES[ch]
        if v < prev:
            total -= v
        else:
            total += v
            prev = v
    return total if 1 <= total <= 120 else None


def fuzzy_roman_to_int(tok: str) -> int | None:
    """Parse OCR-corrupted Roman numerals (e.g. IL->II, Xlll->XIII, CIU->CIII, CViJ->CVII, Lxxvin->LXXVIII)."""
    t = tok.strip().rstrip(".,:;").replace("l", "I").replace("1", "I").replace("!", "I").replace("|", "I").replace("J", "I").upper()
    if not t:
        return None
    exact = roman_to_int(t)
    if exact is not None:
        return exact
    t = re.sub(r"IN$", "III", t)
    t = re.sub(r"U$", "II", t)
    t = re.sub(r"^U", "II", t)
    t = re.sub(r"([IVX])L$", r"\1I", t)
    t = re.sub(r"([IVX])LL$", r"\1II", t)
    t = re.sub(r"([IVX])LLL$", r"\1III", t)
    return roman_to_int(t)


def ocr_cleanliness_metrics(text: str) -> dict[str, Any]:
    """Compute honest lexical/character cleanliness metrics for scanned OCR text."""
    words = re.findall(r"\S+", text)
    if not words:
        return {"words": 0, "chars": 0, "alpha_ratio": 0.0, "suspicious_token_ratio": 1.0, "long_s_count": 0, "needs_reocr": True}
    alpha_chars = sum(1 for c in text if c.isalpha())
    non_ws = sum(1 for c in text if not c.isspace())
    alpha_ratio = round(alpha_chars / max(non_ws, 1), 4)
    suspicious = sum(
        1 for w in words
        if re.search(r"[A-Za-z][0-9]|[0-9][A-Za-z]|[\^\{\}\|\[\]\\]|[^\w.,;:!?\"'()\-–—«»„“‚‘/äöüÄÖÜßîâêôûæœſ]", w)
    )
    susp_ratio = round(suspicious / len(words), 4)
    long_s_count = text.count("ſ")
    return {
        "words": len(words),
        "chars": len(text),
        "alpha_ratio": alpha_ratio,
        "suspicious_token_ratio": susp_ratio,
        "long_s_count": long_s_count,
        "needs_reocr": susp_ratio > 0.12 or alpha_ratio < 0.78,
    }


def load_concordance(path: Path = CONCORDANCE_PATH) -> dict[str, dict[str, Any]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    by_pf: dict[str, dict[str, Any]] = {}
    for entry in data.get("sermons", []):
        pf = entry.get("pfeiffer")
        if pf:
            by_pf[str(pf)] = entry
    return by_pf


def load_concordance_by_paradisus(path: Path = CONCORDANCE_PATH) -> dict[str, dict[str, Any]]:
    data = json.loads(path.read_text(encoding="utf-8"))
    by_par: dict[str, dict[str, Any]] = {}
    for entry in data.get("sermons", []):
        par = entry.get("paradisus")
        if par:
            by_par[str(par)] = entry
    return by_par


def _extract_monotonic_roman_headers(
    lines: list[str],
    lo: int,
    hi: int,
    max_num: int,
    max_jump: int = 5,
    min_line_gap: int = 12,
) -> list[tuple[int, int, str]]:
    """Find monotonic Roman numeral headers in lines[lo:hi], tolerating OCR line-number prefixes/suffixes."""
    if (hi - lo) < 500:
        max_jump = max_num
        min_line_gap = 1
    pat = re.compile(r"^\s*(?:\d{1,2}\s+)?([IVXLC1!|JlUijnv]{1,9})[.,:;]?(?:\s+\d{1,2})?\s*$", re.I)
    found: list[tuple[int, int, str]] = []
    last = 0
    last_line = lo - min_line_gap
    for i in range(lo, hi):
        if i - last_line < min_line_gap:
            continue
        m = pat.match(lines[i])
        if not m:
            continue
        raw_tok = m.group(1)
        if raw_tok.islower() and len(raw_tok) <= 3:
            continue
        val = fuzzy_roman_to_int(raw_tok)
        if val is None or not (last < val <= max_num):
            continue
        if (val - last) > max_jump:
            continue
        found.append((i, val, raw_tok))
        last = val
        last_line = i
    return found


def _fill_pfeiffer_gaps_by_incipit(
    lines: list[str],
    found: list[tuple[int, int, str]],
    end_idx: int,
    concordance_by_pf: dict[str, dict[str, Any]],
) -> list[tuple[int, int, str]]:
    """Search inside monotonic gaps between detected Roman headers for concordance Latin incipits."""
    if not found or not concordance_by_pf:
        return found
    enriched = list(found)
    anchors = found + [(end_idx, 111, "END")]
    additions: list[tuple[int, int, str]] = []
    for idx in range(len(anchors) - 1):
        l_lo, n_lo, _ = anchors[idx]
        l_hi, n_hi, _ = anchors[idx + 1]
        if n_hi - n_lo <= 1:
            continue
        cursor = l_lo + 10
        for missing_n in range(n_lo + 1, min(n_hi, 111)):
            conc = concordance_by_pf.get(str(missing_n))
            if not conc:
                continue
            lemma = (conc.get("latin_lemma") or "").strip()
            words = [w for w in re.findall(r"[A-Za-z]{4,}", lemma) if w.lower() not in ("et", "in", "de", "ad", "ut", "non", "est", "qui", "quod")][:2]
            if len(words) < 2:
                continue
            rx = re.compile(re.escape(words[0][:5]) + r".{0,25}" + re.escape(words[1][:5]), re.I)
            for li in range(cursor, max(cursor, l_hi - 5)):
                if rx.search(lines[li]):
                    start_li = li - 1 if (li > cursor and len(lines[li - 1].strip()) <= 14) else li
                    additions.append((start_li, missing_n, f"incipit:{missing_n}"))
                    cursor = li + 10
                    break
    if additions:
        enriched.extend(additions)
        enriched.sort(key=lambda x: x[0])
    return enriched


def _fill_pfeiffer_tractate_gaps(
    lines: list[str],
    found: list[tuple[int, int, str]],
    end_idx: int,
) -> list[tuple[int, int, str]]:
    """Fill missing Pfeiffer Tractate (1..18) inside monotonic gaps using known MHG uppercase titles."""
    title_hints: dict[int, str] = {
        2: r"DR[IÎ1]N\s+FR",
        3: r"ANEFLUZ",
        7: r"S[EÊ]LE\s+WERDEN",
        13: r"SCHOUWEND",
        15: r"ZWEIN\s+WEGEN",
        18: r"GL[OÖÔ]SE.*JOHANN",
    }
    if not found:
        return found
    enriched = list(found)
    anchors = found + [(end_idx, 19, "END")]
    additions: list[tuple[int, int, str]] = []
    for idx in range(len(anchors) - 1):
        l_lo, n_lo, _ = anchors[idx]
        l_hi, n_hi, _ = anchors[idx + 1]
        if n_hi - n_lo <= 1:
            continue
        cursor = l_lo + 10
        for missing_n in range(n_lo + 1, min(n_hi, 19)):
            pat = title_hints.get(missing_n)
            if not pat:
                continue
            rx = re.compile(pat, re.I)
            for li in range(cursor, max(cursor, l_hi - 5)):
                if len(lines[li].strip()) < 80 and rx.search(lines[li]):
                    start_li = li - 1 if (li > cursor and len(lines[li - 1].strip()) <= 14) else li
                    additions.append((start_li, missing_n, f"title:{missing_n}"))
                    cursor = li + 10
                    break
    if additions:
        enriched.extend(additions)
        enriched.sort(key=lambda x: x[0])
    return enriched


def segment_pfeiffer_1857(raw_text: str, concordance_by_pf: dict[str, dict[str, Any]] | None = None) -> dict[str, Any]:
    """Segment Pfeiffer (1857 / 1906) Vol. II into 4 divisions + keyed Predigten + Tractate."""
    lines = raw_text.splitlines()
    concordance_by_pf = concordance_by_pf or {}

    def find_heading(pattern: str, start: int = 0) -> int | None:
        rx = re.compile(pattern, re.I)
        for i in range(start, len(lines)):
            s = lines[i].strip()
            if len(s) < 60 and rx.search(s):
                return i
        return None

    idx_pred = find_heading(r"^PREDIGTEN\.?$", 0)
    idx_trac = find_heading(r"^TRACTATE\.?$", (idx_pred or 0) + 1)
    idx_spru = find_heading(r"^SPR[ÜU]CHE\.?$", (idx_trac or 0) + 1)
    idx_lib = find_heading(r"LIBER\s+POSITIONUM", (idx_spru or 0) + 1)

    sermon_starts: list[tuple[int, int, str]] = []
    if idx_pred is not None and idx_trac is not None:
        sermon_starts = _extract_monotonic_roman_headers(lines, idx_pred + 1, idx_trac, max_num=110, max_jump=5, min_line_gap=15)
        sermon_starts = _fill_pfeiffer_gaps_by_incipit(lines, sermon_starts, idx_trac, concordance_by_pf)

    sermons: list[dict[str, Any]] = []
    for pos, (start_i, pf_num, roman) in enumerate(sermon_starts):
        end_i = sermon_starts[pos + 1][0] if pos + 1 < len(sermon_starts) else (idx_trac or len(lines))
        body = "\n".join(lines[start_i:end_i]).strip()
        conc = concordance_by_pf.get(str(pf_num))
        sermons.append({
            "pfeiffer": str(pf_num),
            "roman": roman,
            "canonical_id": conc["id"] if conc else f"eckhart.pr.pf{pf_num}",
            "dw": conc.get("dw") if conc else None,
            "paradisus": conc.get("paradisus") if conc else None,
            "bible_ref": conc.get("bible_ref", "") if conc else "",
            "latin_lemma": conc.get("latin_lemma", "") if conc else "",
            "authenticity": conc.get("authenticity", "Pfeiffer 1857 historical attribution") if conc else "Pfeiffer 1857 historical attribution",
            "start_line": start_i + 1,
            "end_line": end_i,
            "metrics": ocr_cleanliness_metrics(body),
            "text": body,
        })

    treatise_starts: list[tuple[int, int, str]] = []
    if idx_trac is not None and idx_spru is not None:
        treatise_starts = _extract_monotonic_roman_headers(lines, idx_trac + 1, idx_spru, max_num=18, max_jump=4, min_line_gap=20)
        treatise_starts = _fill_pfeiffer_tractate_gaps(lines, treatise_starts, idx_spru)

    treatises: list[dict[str, Any]] = []
    for pos, (start_i, tr_num, roman) in enumerate(treatise_starts):
        end_i = treatise_starts[pos + 1][0] if pos + 1 < len(treatise_starts) else (idx_spru or len(lines))
        body = "\n".join(lines[start_i:end_i]).strip()
        tr_title, canonical_tr = PFEIFFER_TRACTATE_TITLES.get(tr_num, (f"Tractat {tr_num}", None))
        treatises.append({
            "pfeiffer_tractat": str(tr_num),
            "roman": roman,
            "canonical_id": canonical_tr or f"eckhart.tr.pf{tr_num}",
            "title": tr_title,
            "start_line": start_i + 1,
            "end_line": end_i,
            "metrics": ocr_cleanliness_metrics(body),
            "text": body,
        })

    divisions: dict[str, dict[str, Any]] = {}
    div_specs = [
        ("editorial_frontmatter", 0, idx_pred),
        ("predigten", idx_pred, idx_trac),
        ("tractate", idx_trac, idx_spru),
        ("sprueche", idx_spru, idx_lib or len(lines)),
    ]
    if idx_lib is not None:
        div_specs.append(("liber_positionum", idx_lib, len(lines)))

    for name, lo, hi in div_specs:
        if lo is None or hi is None or hi <= lo:
            continue
        body = "\n".join(lines[lo:hi]).strip()
        divisions[name] = {
            "start_line": lo + 1,
            "end_line": hi,
            "metrics": ocr_cleanliness_metrics(body),
            "text": body,
        }

    return {
        "schema": "crispfolio.segmented-pfeiffer-1857.v2",
        "total_lines": len(lines),
        "divisions": divisions,
        "sermons_detected": len(sermons),
        "sermons": sermons,
        "treatises_detected": len(treatises),
        "treatises": treatises,
    }


def segment_badius_1514(raw_text: str, *, normalize_long_s: bool = False) -> dict[str, Any]:
    """Deterministically slice Paris 1514 Badius/Lefevre into 20 individual Cusa treatises."""
    lines = raw_text.splitlines()
    raw_bytes = raw_text.encode("utf-8")
    treatises: list[dict[str, Any]] = []
    for spec in BADIUS_1514_TREATISES:
        lo = spec["start_line"]
        hi = min(spec["end_line"], len(lines))
        if lo > len(lines) or hi < lo:
            continue
        chunk = "\n".join(lines[lo - 1 : hi]).strip()
        if normalize_long_s:
            chunk = chunk.replace("ſ", "s")
        chunk_bytes = (chunk + "\n").encode("utf-8")
        treatises.append({
            "slug": spec["slug"],
            "title": spec["title"],
            "start_line": lo,
            "end_line": hi,
            "bytes": len(chunk_bytes),
            "sha256": sha256_bytes(chunk_bytes),
            "metrics": ocr_cleanliness_metrics(chunk),
            "text": chunk + "\n",
        })
    return {
        "schema": "crispfolio.segmented-badius-1514.v1",
        "parent_lines": len(lines),
        "parent_sha256": sha256_bytes(raw_bytes),
        "treatise_count": len(treatises),
        "treatises": treatises,
    }


def segment_scharpff_1862(raw_text: str, *, normalize_long_s: bool = True) -> dict[str, Any]:
    """Deterministically slice Scharpff 1862 German Cusa into 13 individual treatises & sermon divisions."""
    lines = raw_text.splitlines()
    raw_bytes = raw_text.encode("utf-8")
    treatises: list[dict[str, Any]] = []
    for spec in SCHARPFF_1862_TREATISES:
        lo = spec["start_line"]
        hi = min(spec["end_line"], len(lines))
        if lo > len(lines) or hi < lo:
            continue
        chunk = "\n".join(lines[lo - 1 : hi]).strip()
        if normalize_long_s:
            chunk = chunk.replace("ſ", "s")
        chunk_bytes = (chunk + "\n").encode("utf-8")
        treatises.append({
            "slug": spec["slug"],
            "title": spec["title"],
            "start_line": lo,
            "end_line": hi,
            "bytes": len(chunk_bytes),
            "sha256": sha256_bytes(chunk_bytes),
            "metrics": ocr_cleanliness_metrics(chunk),
            "text": chunk + "\n",
        })
    return {
        "schema": "crispfolio.segmented-scharpff-1862.v1",
        "parent_lines": len(lines),
        "parent_sha256": sha256_bytes(raw_bytes),
        "treatise_count": len(treatises),
        "treatises": treatises,
    }


def segment_strauch_1919(raw_text: str, concordance_by_par: dict[str, dict[str, Any]] | None = None) -> dict[str, Any]:
    """Segment Philipp Strauch (1919) Paradisus anime intelligentis into sermons 1-64."""
    lines = raw_text.splitlines()
    concordance_by_par = concordance_by_par or {}
    body_end = next(
        (i for i in range(9000, len(lines)) if re.search(r"Namen.*verzeichnis|Wortverzeichnis|Verzeichnis der", lines[i], re.I)),
        len(lines),
    )
    # Match opener headers like "1. Meister Eckhart. 15", "5.9. Meister Eckhart.", "56. Sermo de sanctis."
    opener_pat = re.compile(
        r"^\s*(?:\d{1,2}\s+)?(\d\.?\d?)\.\s+([A-ZÄÖÜ][A-Za-zäöüÄÖÜß\s.,'-]{3,55})\.?(?:\s+\d{1,2})?\s*$"
    )
    starts: list[tuple[int, int, str]] = []
    seen: set[int] = set()
    last_n = 0
    for i in range(min(3000, len(lines)), body_end):
        m = opener_pat.match(lines[i])
        if not m:
            continue
        num_str = m.group(1).replace(".", "")
        if not num_str.isdigit():
            continue
        num = int(num_str)
        author_lbl = re.sub(r"\s+\d{1,2}$", "", m.group(2)).strip()
        if not (last_n < num <= 64) or (num - last_n) > 4 or num in seen:
            continue
        # Exclude running page headers ("10. Meister Eckhart, De tempore.") while allowing "56. Sermo de sanctis."
        if "," in author_lbl and re.search(r"De\s+(?:tempore|sanctis)", author_lbl, re.I):
            continue
        window = " ".join(lines[i + 1 : min(body_end, i + 6)])
        if re.search(r"Sermo|De\s+(?:tempore|sanctis|adventu)|[A-Z][a-z]+\s+[a-z]+", window):
            starts.append((i, num, author_lbl))
            seen.add(num)
            last_n = num

    sermons: list[dict[str, Any]] = []
    for pos, (start_i, par_num, author_lbl) in enumerate(starts):
        end_i = starts[pos + 1][0] if pos + 1 < len(starts) else body_end
        body = "\n".join(lines[start_i:end_i]).strip()
        conc = concordance_by_par.get(str(par_num))
        is_eckhart = conc is not None or ("eckhart" in author_lbl.lower() and "rübe" not in author_lbl.lower() and "rube" not in author_lbl.lower())
        sermons.append({
            "paradisus": str(par_num),
            "author_label": author_lbl,
            "is_eckhart": is_eckhart,
            "canonical_id": conc["id"] if conc else f"paradisus.pr.{par_num}",
            "dw": conc.get("dw") if conc else None,
            "pfeiffer": conc.get("pfeiffer") if conc else None,
            "latin_lemma": conc.get("latin_lemma", "") if conc else "",
            "start_line": start_i + 1,
            "end_line": end_i,
            "metrics": ocr_cleanliness_metrics(body),
            "text": body + "\n",
        })
    return {
        "schema": "crispfolio.segmented-strauch-1919.v1",
        "total_lines": len(lines),
        "sermons_detected": len(sermons),
        "eckhart_sermons_detected": sum(1 for s in sermons if s["is_eckhart"]),
        "sermons": sermons,
    }


def segment_landauer_1903(raw_text: str) -> dict[str, Any]:
    """Segment Gustav Landauer (1903) Meister Eckharts mystische Schriften into Predigten, Traktate, Fragmente, Sprueche."""
    lines = raw_text.splitlines()
    body_start = next((i for i in range(150, len(lines)) if re.match(r"^\s*Predigten\.?\s*$", lines[i])), 0)
    idx_frag = next((i for i in range(body_start, len(lines)) if re.match(r"^\s*Fragmente\s+und\s+Sprüche\.?\s*$", lines[i], re.I)), len(lines))
    idx_spru = next((i for i in range(idx_frag, len(lines)) if re.match(r"^\s*Sprüche\.?\s*$", lines[i], re.I)), len(lines))
    idx_bem = next((i for i in range(idx_spru, len(lines)) if re.match(r"^\s*Bemerkungen\.?\s*$", lines[i], re.I)), len(lines))

    anchors: list[tuple[int, str, str, str]] = []
    cursor = body_start
    for kind, num, title in LANDAUER_1903_UNITS:
        words = [w for w in re.findall(r"[A-Za-zäöüÄÖÜß]+", title) if len(w) >= 3]
        key_pat = r"\W+".join(re.escape(w[: min(len(w), 6)]) for w in words[: min(len(words), 3)])
        rx = re.compile(key_pat, re.I)
        for i in range(cursor, idx_frag):
            s = lines[i].strip()
            # Exclude running headers ending with page numbers and long prose lines
            if not s or len(s) > 65 or re.search(r"\d+\s*$", s):
                continue
            if rx.search(s):
                anchors.append((i, kind, num, title))
                cursor = i + 15
                break

    units: list[dict[str, Any]] = []
    for pos, (start_i, kind, num, title) in enumerate(anchors):
        end_i = anchors[pos + 1][0] if pos + 1 < len(anchors) else idx_frag
        body = "\n".join(lines[start_i:end_i]).strip()
        units.append({
            "kind": kind,
            "number": num,
            "slug": f"{kind}-{int(num):02d}-{re.sub(r'[^a-z0-9]+', '-', title.lower()).strip('-')}",
            "title": title,
            "start_line": start_i + 1,
            "end_line": end_i,
            "metrics": ocr_cleanliness_metrics(body),
            "text": body + "\n",
        })
    if idx_frag < idx_spru:
        body = "\n".join(lines[idx_frag:idx_spru]).strip()
        units.append({"kind": "fragmente", "number": "1", "slug": "fragmente", "title": "Fragmente", "start_line": idx_frag + 1, "end_line": idx_spru, "metrics": ocr_cleanliness_metrics(body), "text": body + "\n"})
    if idx_spru < idx_bem:
        body = "\n".join(lines[idx_spru:idx_bem]).strip()
        units.append({"kind": "sprueche", "number": "1", "slug": "sprueche", "title": "Sprüche", "start_line": idx_spru + 1, "end_line": idx_bem, "metrics": ocr_cleanliness_metrics(body), "text": body + "\n"})

    return {
        "schema": "crispfolio.segmented-landauer-1903.v1",
        "total_lines": len(lines),
        "units_detected": len(units),
        "units": units,
    }


def audit_scharpff_1862(raw_text: str) -> dict[str, Any]:
    """Audit Fraktur OCR cleanliness of Scharpff 1862 German Cusa witness."""
    norm = raw_text.replace("ſ", "s")
    raw_metrics = ocr_cleanliness_metrics(raw_text)
    norm_metrics = ocr_cleanliness_metrics(norm)
    return {
        "schema": "crispfolio.scharpff-1862-audit.v1",
        "raw_metrics": raw_metrics,
        "after_long_s_normalization": norm_metrics,
        "recommendation": (
            "reocr_with_fraktur_model"
            if norm_metrics["needs_reocr"]
            else "ready_for_segmentation"
        ),
    }


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--pfeiffer", type=Path, help="Path to Pfeiffer 1857/1906 gmh-ocr.txt")
    ap.add_argument("--badius", type=Path, help="Path to Paris 1514 la-ocr.txt")
    ap.add_argument("--scharpff", type=Path, help="Path to Scharpff 1862 de-ocr.txt")
    ap.add_argument("--strauch", type=Path, help="Path to Strauch 1919 Paradisus gmh-ocr.txt")
    ap.add_argument("--landauer", type=Path, help="Path to Landauer 1903 de-ocr.txt")
    ap.add_argument("--out-dir", type=Path, help="Optional directory to write segmented text files")
    args = ap.parse_args()

    summary: dict[str, Any] = {}
    if args.pfeiffer:
        conc = load_concordance()
        res = segment_pfeiffer_1857(args.pfeiffer.read_text(encoding="utf-8", errors="replace"), conc)
        summary["pfeiffer"] = {
            "total_lines": res["total_lines"],
            "divisions": {k: {kk: vv for kk, vv in v.items() if kk != "text"} for k, v in res["divisions"].items()},
            "sermons_detected": res["sermons_detected"],
            "dw_linked_sermons": sum(1 for s in res["sermons"] if s["dw"]),
            "treatises_detected": res["treatises_detected"],
        }
        if args.out_dir:
            pdir = args.out_dir / "pfeiffer"
            pdir.mkdir(parents=True, exist_ok=True)
            for name, d in res["divisions"].items():
                (pdir / f"division_{name}.txt").write_text(d["text"] + "\n", encoding="utf-8")
            for s in res["sermons"]:
                (pdir / f"sermon_pf{int(s['pfeiffer']):03d}_{s['canonical_id']}.txt").write_text(s["text"] + "\n", encoding="utf-8")
            for t in res["treatises"]:
                (pdir / f"tractat_pf{int(t['pfeiffer_tractat']):02d}_{t['canonical_id']}.txt").write_text(t["text"] + "\n", encoding="utf-8")

    if args.badius:
        res_b = segment_badius_1514(args.badius.read_text(encoding="utf-8", errors="replace"), normalize_long_s=True)
        summary["badius_1514"] = {
            "parent_lines": res_b["parent_lines"],
            "treatise_count": res_b["treatise_count"],
            "treatises": [{k: v for k, v in t.items() if k != "text"} for t in res_b["treatises"]],
        }
        if args.out_dir:
            bdir = args.out_dir / "badius_1514"
            bdir.mkdir(parents=True, exist_ok=True)
            for t in res_b["treatises"]:
                (bdir / f"{t['slug']}.txt").write_text(t["text"], encoding="utf-8")

    if args.scharpff:
        raw_s = args.scharpff.read_text(encoding="utf-8", errors="replace")
        res_s = segment_scharpff_1862(raw_s, normalize_long_s=True)
        summary["scharpff_1862"] = {
            "audit": audit_scharpff_1862(raw_s),
            "treatise_count": res_s["treatise_count"],
            "treatises": [{k: v for k, v in t.items() if k != "text"} for t in res_s["treatises"]],
        }
        if args.out_dir:
            sdir = args.out_dir / "scharpff_1862"
            sdir.mkdir(parents=True, exist_ok=True)
            for t in res_s["treatises"]:
                (sdir / f"{t['slug']}.txt").write_text(t["text"], encoding="utf-8")

    if args.strauch:
        conc_par = load_concordance_by_paradisus()
        res_st = segment_strauch_1919(args.strauch.read_text(encoding="utf-8", errors="replace"), conc_par)
        summary["strauch_1919"] = {
            "total_lines": res_st["total_lines"],
            "sermons_detected": res_st["sermons_detected"],
            "eckhart_sermons_detected": res_st["eckhart_sermons_detected"],
        }
        if args.out_dir:
            stdir = args.out_dir / "strauch_1919"
            stdir.mkdir(parents=True, exist_ok=True)
            for s in res_st["sermons"]:
                (stdir / f"paradisus_{int(s['paradisus']):02d}_{s['canonical_id']}.txt").write_text(s["text"], encoding="utf-8")

    if args.landauer:
        res_la = segment_landauer_1903(args.landauer.read_text(encoding="utf-8", errors="replace"))
        summary["landauer_1903"] = {
            "total_lines": res_la["total_lines"],
            "units_detected": res_la["units_detected"],
        }
        if args.out_dir:
            ldir = args.out_dir / "landauer_1903"
            ldir.mkdir(parents=True, exist_ok=True)
            for u in res_la["units"]:
                (ldir / f"{u['slug']}.txt").write_text(u["text"], encoding="utf-8")

    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
