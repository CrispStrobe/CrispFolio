"""Extract heuristic candidate TEI P5 dictionary entries from clean Tier A
(`PDM 1.0`, `CC0 1.0`, `NOT_IN_COPYRIGHT`, `publicdomain`) Internet Archive
OCR witnesses of four classical lexica:

- `forcellini`    — Forcellini, *Lexicon Totius Latinitatis* (De-Vit 1864–75, PDM 1.0)
- `ducange`       — Du Cange, *Glossarium Mediae et Infimae Latinitatis* (Niort 1883–87, PDM 1.0)
- `steingass-fa`  — Steingass, *A Comprehensive Persian-English Dictionary* (1892 / 1977 facs., CC0 1.0)
- `payne-smith`   — J. Payne Smith, *A Compendious Syriac Dictionary* (Oxford 1903, publicdomain)

Every output entry is explicitly marked `needs_review` and preserves its source
item ID, witness SHA-256, and 1-based OCR line number in a `<note>` element so
unverified OCR never blends with human-reviewed editions.

Usage:
    python3 tool/classical_lexica_tei.py <kind> <input_djvu.txt> <outdir> [--verify-sha256 HEX]
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from dataclasses import dataclass
from pathlib import Path
from xml.sax.saxutils import escape


@dataclass(frozen=True)
class WitnessSpec:
    kind: str
    title: str
    lang: str
    default_item: str
    default_licence: str
    default_bytes: int
    default_sha256: str
    credit: str


PINNED_WITNESSES: dict[str, WitnessSpec] = {
    "forcellini": WitnessSpec(
        kind="forcellini",
        title="Forcellini Lexicon Totius Latinitatis (De-Vit 1864, OCR candidates)",
        lang="la",
        default_item="forcellini2",
        default_licence="PDM-1.0",
        default_bytes=12545831,
        default_sha256="ff2ad349b8f9acb4a54f05d92fd727449a28e005ea228d912eb480bd1ff446ea",
        credit=(
            "Egidio Forcellini, Lexicon Totius Latinitatis, ed. Vincenzo De-Vit (1864). "
            "Internet Archive item forcellini2, Public Domain Mark 1.0. Heuristic OCR "
            "candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "ducange": WitnessSpec(
        kind="ducange",
        title="Du Cange Glossarium Mediae et Infimae Latinitatis (Niort 1886, OCR candidates)",
        lang="la",
        default_item="bub_gb_b1AJAAAAQAAJ",
        default_licence="PDM-1.0",
        default_bytes=6775698,
        default_sha256="2e0be1f656f29b5c1ae1611410996232b0fcd652d7d2a57b3117c69b9c818afd",
        credit=(
            "Charles du Fresne, sieur du Cange, Glossarium mediae et infimae latinitatis "
            "(Niort: L. Favre, 1883-1887; Oxford copy). Internet Archive item "
            "bub_gb_b1AJAAAAQAAJ, Public Domain Mark 1.0. Heuristic OCR candidate extraction "
            "by CrispFolio, marked needs_review."
        ),
    ),
    "steingass-fa": WitnessSpec(
        kind="steingass-fa",
        title="Steingass Comprehensive Persian-English Dictionary (1892, romanized OCR candidates)",
        lang="fa",
        default_item="EkdF_persian-english-dictionary-f.-steingass",
        default_licence="CC0-1.0",
        default_bytes=7200760,
        default_sha256="7442cdb767ce01d912a30995b37e83e13e0550fe171146efb593d37c360ebcd4",
        credit=(
            "Francis Joseph Steingass, A Comprehensive Persian-English Dictionary "
            "(London 1892; 1977 photomechanical facsimile). Internet Archive item "
            "EkdF_persian-english-dictionary-f.-steingass, CC0 1.0 Universal. Romanized "
            "headword candidate extraction by CrispFolio, marked needs_review; Persian-script "
            "headwords require dedicated column OCR."
        ),
    ),
    "payne-smith": WitnessSpec(
        kind="payne-smith",
        title="Payne Smith Compendious Syriac Dictionary (Oxford 1903, OCR candidates)",
        lang="syc",
        default_item="ACompendiousSyriacDictionary",
        default_licence="LicenseRef-Public-Domain",
        default_bytes=2880892,
        default_sha256="2a0118195364d69cfd7ac45e5e534d41ef9a18cd7e757b623ea3e0e28c5d0204",
        credit=(
            "J. Payne Smith (Mrs. Margoliouth), A Compendious Syriac Dictionary founded upon "
            "the Thesaurus Syriacus of R. Payne Smith (Oxford: Clarendon Press, 1903). "
            "Internet Archive item ACompendiousSyriacDictionary, Public Domain. Heuristic OCR "
            "candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "smith-hall": WitnessSpec(
        kind="smith-hall",
        title="Smith & Hall Copious and Critical English-Latin Dictionary (1871, OCR candidates)",
        lang="en",
        default_item="copiouscriticale00smit",
        default_licence="LicenseRef-Public-Domain",
        default_bytes=11415202,
        default_sha256="",
        credit=(
            "William Smith & Theophilus D. Hall, A Copious and Critical English-Latin Dictionary "
            "(New York: Harper & Brothers, 1871). Internet Archive item copiouscriticale00smit "
            "(NOT_IN_COPYRIGHT). Heuristic OCR candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "steingass-ar": WitnessSpec(
        kind="steingass-ar",
        title="Steingass Student's Arabic-English Dictionary (1884, OCR candidates)",
        lang="ar",
        default_item="steingass-the-students-arabic-english-dictionary",
        default_licence="PDM-1.0",
        default_bytes=4321677,
        default_sha256="",
        credit=(
            "Francis Joseph Steingass, The Student's Arabic-English Dictionary "
            "(London: W. H. Allen, 1884). Internet Archive item "
            "steingass-the-students-arabic-english-dictionary (Public Domain Mark 1.0). "
            "Heuristic Arabic+English OCR candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "kazimirski": WitnessSpec(
        kind="kazimirski",
        title="Kazimirski Dictionnaire arabe-français (1860, 2 vols., OCR candidates)",
        lang="ar",
        default_item="dictionnairearab01bibeuoft+02",
        default_licence="LicenseRef-Public-Domain",
        default_bytes=9060927,
        default_sha256="",
        credit=(
            "Albert de Biberstein-Kazimirski, Dictionnaire arabe-français "
            "(Paris: Maisonneuve, 1860, Vols. I-II). Internet Archive items "
            "dictionnairearab01bibeuoft and dictionnairearab02bibeuoft (NOT_IN_COPYRIGHT). "
            "Heuristic Arabic+French OCR candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
}

_LATIN_ABBREV_SKIP = {
    "II", "III", "IV", "VI", "VII", "VIII", "IX", "XI", "XII", "XIII", "XIV", "XV",
    "XVI", "XVII", "XVIII", "XIX", "XX", "CAP", "LIB", "TOM", "PAG", "COL", "MS",
    "MSS", "PP", "SS", "DD", "NN", "MM", "RR", "TT", "LL", "AU", "TIO", "JIS", "ID",
    "CF", "EX", "IN", "AD", "DE", "ET", "UT", "SI", "NON", "SED", "VEL", "AUT", "NEC",
    "VID", "VIDE", "ART", "TIT", "NUM", "ANN", "COD", "DIG", "EPIST", "HIST", "NAT",
}

_FORCELLINI_HEAD = re.compile(r"^([A-Z][A-Z\-]{2,29})[,.]\s+(.*)$")
_DUCANGE_HEAD = re.compile(r"^(?:(\d+)\.\s+)?([A-Z][A-Z\-]{2,29}(?:\s+[A-Z]{2,18})?)[,.]\s+(.*)$")
_STEINGASS_HEAD = re.compile(
    r"^(?:([APHTG])\.?\s+)?\S{1,24}\s+"
    r"([a-z][a-z\-’'āīūáíúàìùâîûäïüöéèëēō]{1,28})\s*,\s+"
    r"((?:(?:v\.\s*[an]\.|s\.\s*[mf]?\.?|adj\.|adv\.|prep\.|conj\.|interj\.|part\.|pl\.|inf\.|pron\.)\s+)?[A-Z].*)$"
)
_SYRIAC_WORD = re.compile(r"[\u0710-\u072F][\u0710-\u074A\u0308\u0304]*")
_BIDI_CONTROLS = re.compile(r"[\u200e\u200f\u202a-\u202e\u2066-\u2069]")


def _clean_line(s: str) -> str:
    s = s.replace("\x0c", " ").replace("\r", " ")
    s = _BIDI_CONTROLS.sub("", s)
    s = "".join(ch if ch in ("\n", "\t") or ord(ch) >= 32 else " " for ch in s)
    return re.sub(r"[ \t]+", " ", s).strip()


def _join_lines(parts: list[str]) -> str:
    out: list[str] = []
    for part in parts:
        p = part.strip()
        if not p:
            continue
        if out and (out[-1].endswith("¬") or (out[-1].endswith("-") and not out[-1].endswith("--"))):
            out[-1] = out[-1][:-1] + p
        else:
            out.append(p)
    return re.sub(r"\s+", " ", " ".join(out)).strip()


_ORIGIN_NAMES = {
    "A": "Arabic",
    "P": "Persian",
    "H": "Hindi",
    "T": "Turkish",
    "G": "Greek",
}

_LATIN_POS_RE = re.compile(
    r"\b(?:(v\.\s*(?:a\.|n\.|dep\.|pass\.|imp\.)|a\.\s*[1-4]\.|n\.\s*[1-4]\.|dep\.\s*[1-4]\.)"
    r"|(adj\.|adv\.|praep\.|prep\.|conj\.|interj\.|pron\.|part\.|subst\.\s*[mfn]\.|[mfn]\.))(?=\s|,|;|$)"
)
_STEINGASS_POS_RE = re.compile(
    r"\b(v\.\s*[an]\.|s\.\s*[mf]?\.?|adj\.|adv\.|prep\.|conj\.|interj\.|part\.|pl\.|inf\.|pron\.)(?=\s|,|;|$)"
)
_SYRIAC_POS_RE = re.compile(
    r"\b(subst\.|adj\.|adv\.|prep\.|conj\.|interj\.|pl\.|f\.|m\.|verb|part\.)(?=\s|,|;|$)"
)
_FORCELLINI_SENSE_SPLIT = re.compile(r"(?=(?:§\s*\d+\.|(?<=\s)(?:I{1,3}|IV|V|VI|VII|VIII|IX|X)\.\s+[A-Z]))")
_SYRIAC_STEM_SPLIT = re.compile(
    r"(?=\b(?:Peal|Ethpeel|Pael|Ethpaal|Aphel|Ettaphal|Shaphel|Eshtaphal|"
    r"Pe\.|Ethpe\.|Pa\.|Ethpa\.|Aph\.|Ettaph\.|Shaph\.|Eshtaph\.|DERIVATIVES)(?=\s|$))"
)


def _normalize_pos(raw: str) -> str:
    s = re.sub(r"\s+", " ", raw.strip().lower())
    if s.startswith(("v.", "a.", "n. 1", "n. 2", "n. 3", "n. 4", "dep.", "verb", "inf.")):
        return "verb"
    if s.startswith(("subst", "s.", "m.", "f.", "n.")):
        return "noun"
    if s.startswith("adj"):
        return "adj"
    if s.startswith("adv"):
        return "adv"
    if s.startswith(("prep", "praep")):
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


def _extract_latin_senses(body: str) -> list[dict[str, str]]:
    chunks = [c.strip() for c in _FORCELLINI_SENSE_SPLIT.split(body) if c.strip()]
    if len(chunks) <= 1:
        return [{"n": "1", "text": body}]
    out: list[dict[str, str]] = []
    for idx, ch in enumerate(chunks[:12], 1):
        m = re.match(r"^(?:§\s*(\d+)|(I{1,3}|IV|V|VI|VII|VIII|IX|X))\.\s+(.*)$", ch)
        if m:
            num = m.group(1) or m.group(2) or str(idx)
            txt = m.group(3).strip()
            if txt:
                out.append({"n": num, "text": txt})
                continue
        out.append({"n": str(idx), "text": ch})
    return out or [{"n": "1", "text": body}]


def _extract_steingass_senses(body: str, headword: str) -> list[dict[str, str]]:
    stripped = body
    prefix = f"{headword},"
    if stripped.lower().startswith(prefix.lower()):
        stripped = stripped[len(prefix) :].strip()
    parts = [p.strip() for p in stripped.split(";") if p.strip()]
    if len(parts) <= 1:
        return [{"n": "1", "text": stripped or body}]
    merged: list[str] = []
    for p in parts:
        if merged and len(merged[-1]) < 12:
            merged[-1] = f"{merged[-1]}; {p}"
        else:
            merged.append(p)
    if len(merged) > 10:
        merged = merged[:9] + ["; ".join(merged[9:])]
    return [{"n": str(i), "text": p} for i, p in enumerate(merged, 1)]


def _extract_payne_smith_senses(body: str) -> list[dict[str, str]]:
    stem_chunks = [c.strip() for c in _SYRIAC_STEM_SPLIT.split(body) if c.strip()]
    if len(stem_chunks) > 1:
        out: list[dict[str, str]] = []
        for idx, ch in enumerate(stem_chunks[:12], 1):
            m = re.match(
                r"^(Peal|Ethpeel|Pael|Ethpaal|Aphel|Ettaphal|Shaphel|Eshtaphal|"
                r"Pe\.|Ethpe\.|Pa\.|Ethpa\.|Aph\.|Ettaph\.|Shaph\.|Eshtaph\.|DERIVATIVES)\s*(.*)$",
                ch,
            )
            if m and m.group(2).strip():
                out.append({"n": m.group(1).rstrip("."), "label": m.group(1), "text": m.group(2).strip()})
            elif idx == 1 and len(re.findall(r"[A-Za-z]{3,}", ch)) <= 2:
                continue
            else:
                out.append({"n": str(idx), "text": ch})
        if out:
            return out
    parts = [p.strip() for p in body.split(";") if len(p.strip()) >= 4]
    if len(parts) > 1:
        if len(parts) > 10:
            parts = parts[:9] + ["; ".join(parts[9:])]
        return [{"n": str(i), "text": p} for i, p in enumerate(parts, 1)]
    return [{"n": "1", "text": body}]


def parse_forcellini(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    id_prefix = f"forcellini-{vol_tag}" if vol_tag else "forcellini"
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            continue
        m = _FORCELLINI_HEAD.match(s)
        if m:
            head = m.group(1).strip("-")
            rest = m.group(2).strip()
            if (
                len(head) >= 3
                and head not in _LATIN_ABBREV_SKIP
                and not re.fullmatch(r"[IVXLCDM]+", head)
                and len(rest) >= 4
            ):
                current = {
                    "id": f"{id_prefix}-{idx}",
                    "line": idx,
                    "volume": vol_tag,
                    "headword": head.lower(),
                    "printed_headword": head,
                    "parts": [s],
                    "ocr_start": s,
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 40:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 16:
            continue
        pos_m = _LATIN_POS_RE.search(body[:120])
        if pos_m:
            e["pos"] = _normalize_pos(pos_m.group(0))
        e["body"] = body
        e["senses"] = _extract_latin_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_ducange(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    id_prefix = f"ducange-{vol_tag}" if vol_tag else "ducange"
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            continue
        m = _DUCANGE_HEAD.match(s)
        if m:
            num = m.group(1)
            head = m.group(2).strip("-")
            rest = m.group(3).strip()
            first_word = head.split()[0]
            if (
                len(first_word) >= 3
                and first_word not in _LATIN_ABBREV_SKIP
                and not re.fullmatch(r"[IVXLCDM]+", first_word)
                and len(rest) >= 4
            ):
                label = f"{num}. {head}" if num else head
                current = {
                    "id": f"{id_prefix}-{idx}",
                    "line": idx,
                    "volume": vol_tag,
                    "headword": head.lower(),
                    "printed_headword": label,
                    "parts": [s],
                    "ocr_start": s,
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 45:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 16:
            continue
        pos_m = _LATIN_POS_RE.search(body[:120])
        if pos_m:
            e["pos"] = _normalize_pos(pos_m.group(0))
        e["body"] = body
        e["senses"] = _extract_latin_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_steingass_fa(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            continue
        m = _STEINGASS_HEAD.match(s)
        if m:
            origin = m.group(1) or ""
            head = m.group(2).strip("-’'")
            rest = m.group(3).strip()
            if len(head) >= 2 and len(rest) >= 3:
                current = {
                    "id": f"steingass-fa-{idx}",
                    "line": idx,
                    "origin": origin,
                    "headword": head,
                    "printed_headword": f"{origin}. {head}" if origin else head,
                    "parts": [f"{head}, {rest}"],
                    "ocr_start": s,
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 25:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        pos_m = _STEINGASS_POS_RE.search(body[:100])
        if pos_m:
            e["pos"] = _normalize_pos(pos_m.group(0))
        if e.get("origin") in _ORIGIN_NAMES:
            e["etym"] = _ORIGIN_NAMES[e["origin"]]
        e["body"] = body
        e["senses"] = _extract_steingass_senses(body, e["headword"])
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_payne_smith(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    prev_blank = True
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            prev_blank = True
            continue
        syr_tokens = [t for t in _SYRIAC_WORD.findall(s) if len(re.sub(r"[\u0730-\u074A\u0308\u0304]", "", t)) >= 2]
        if prev_blank and syr_tokens:
            # Prefer the rightmost/longest Syriac headword token on the opening line.
            head_tok = max(syr_tokens, key=lambda w: len(re.sub(r"[\u0730-\u074A\u0308\u0304]", "", w)))
            consonantal = re.sub(r"[\u0730-\u074A\u0308\u0304]", "", head_tok)
            current = {
                "id": f"payne-smith-{idx}",
                "line": idx,
                "headword": consonantal,
                "printed_headword": head_tok,
                "parts": [s],
                "ocr_start": s,
            }
            entries.append(current)
        elif current is not None and len(current["parts"]) < 30:
            current["parts"].append(s)
        prev_blank = False

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 12 or len(re.findall(r"[A-Za-z]", body)) < 4:
            continue
        pos_m = _SYRIAC_POS_RE.search(body[:100])
        if pos_m:
            e["pos"] = _normalize_pos(pos_m.group(0))
        e["body"] = body
        e["senses"] = _extract_payne_smith_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_SMITH_HALL_HEAD = re.compile(
    r"^([a-z][a-z'\-]{1,28}(?:\s+[a-z][a-z'\-]{1,18})?)\s*:\s+(.+)$"
)
_SMITH_HALL_SKIP = {
    "phr", "lit", "fig", "esp", "gen", "orig", "obs", "syn", "comp", "contr",
    "cf", "ex", "as", "so", "hence", "thus", "also", "or", "and", "for", "of",
    "in", "to", "with", "from", "by", "on", "at", "but", "not", "viz", "sc",
    "id", "ib", "ibid", "etc", "seq", "trans", "intrans", "pass", "refl",
    "subst", "adj", "adv", "prep", "conj", "interj", "pron", "part", "pl",
    "sing", "fem", "masc", "neut", "poet", "med", "leg", "milit", "naut",
    "gram", "rhet", "phil", "math", "bot", "archit", "mus", "theol", "note",
    "rem", "def", "dist", "opp", "der", "v", "q", "e", "i",
}
_SMITH_HALL_ROMAN_SPLIT = re.compile(
    r"(?=(?:^|\s)(?:I{1,3}|IV|V|VI|VII|VIII|IX|X|\||I\])\.\s+[A-Z])"
)
_SMITH_HALL_NUM_SPLIT = re.compile(r"(?=(?:^|\s)[1-9][.,]\s+[a-zA-Z])")

_ARABIC_WORD = re.compile(r"[\u0621-\u064A\u0671][\u0621-\u065F\u0670\u0671\u0640]*")
_ARABIC_DIACRITICS = re.compile(r"[\u064B-\u065F\u0670\u0640]")
_ARABIC_STEM_SPLIT = re.compile(
    r"(?=(?:—|;—|\b)(?:I{2,3}|IV|V|VI|VII|VIII|IX|X|ii|iii|iv|v|vi|vii|viii|ix|x)\.\s+)"
)
_KAZIMIRSKI_SENSE_SPLIT = re.compile(
    r"(?=(?:^|\s)(?:(?:1[0-5]|[1-9])(?:\.|°)|(?:I{2,3}|IV|V|VI|VII|VIII|IX|X)\.)\s+[A-ZÀ-ÖØ-Ý])"
)


def _arabic_consonantal(tok: str) -> str:
    return _ARABIC_DIACRITICS.sub("", tok).strip()


def _pick_arabic_headword(line: str) -> tuple[str, str] | None:
    """Return (consonantal, printed) Arabic headword from an entry's opening line."""
    tokens = [t for t in _ARABIC_WORD.findall(line) if len(_arabic_consonantal(t)) >= 2]
    if not tokens:
        return None
    stripped = line.lstrip(" \t([«\"'0-9.°٠١٢٣٤٥٦٧٨٩")
    if stripped and "\u0621" <= stripped[0] <= "\u0671":
        chosen = tokens[0]
    else:
        rstripped = line.rstrip(" \t)]»\"'.,;:")
        if rstripped and "\u0621" <= rstripped[-1] <= "\u0671":
            chosen = tokens[-1]
        else:
            chosen = max(tokens, key=lambda w: len(_arabic_consonantal(w)))
    cons = _arabic_consonantal(chosen)
    if len(cons) < 2:
        return None
    return cons, chosen


def _extract_smith_hall_senses(body: str) -> list[dict[str, str]]:
    norm = re.sub(r"(?:^|\s)\|\.\s+", " I. ", body)
    norm = re.sub(r"(?:^|\s)I\]\.\s+", " II. ", norm)
    chunks = [c.strip() for c in _SMITH_HALL_ROMAN_SPLIT.split(norm) if c.strip()]
    if len(chunks) > 1:
        out: list[dict[str, str]] = []
        for idx, ch in enumerate(chunks[:12], 1):
            m = re.match(r"^(I{1,3}|IV|V|VI|VII|VIII|IX|X)\.\s+(.*)$", ch)
            if m and m.group(2).strip():
                out.append({"n": m.group(1), "text": m.group(2).strip()})
            elif len(ch) >= 6:
                out.append({"n": str(idx), "text": ch})
        if out:
            return out
    num_chunks = [c.strip() for c in _SMITH_HALL_NUM_SPLIT.split(body) if c.strip()]
    if len(num_chunks) > 1:
        out = []
        for idx, ch in enumerate(num_chunks[:12], 1):
            m = re.match(r"^([1-9])[.,]\s+(.*)$", ch)
            if m and m.group(2).strip():
                out.append({"n": m.group(1), "text": m.group(2).strip()})
            elif len(ch) >= 6:
                out.append({"n": str(idx), "text": ch})
        if out:
            return out
    return [{"n": "1", "text": body}]


def parse_smith_hall(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    prev_blank = True
    prev_ended = True
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            prev_blank = True
            prev_ended = True
            continue
        m = _SMITH_HALL_HEAD.match(s)
        if m and (prev_blank or prev_ended):
            head = re.sub(r"\s+", " ", m.group(1).strip("'- "))
            rest = m.group(2).strip()
            first_word = head.split()[0]
            if (
                len(head) >= 2
                and first_word not in _SMITH_HALL_SKIP
                and len(rest) >= 4
                and not rest[0].islower()
            ):
                current = {
                    "id": f"smith-hall-{idx}",
                    "line": idx,
                    "headword": head,
                    "printed_headword": head,
                    "parts": [rest],
                    "ocr_start": s,
                }
                entries.append(current)
                prev_blank = False
                prev_ended = s.endswith((".", ")", "!", "?"))
                continue
        if current is not None and len(current["parts"]) < 50:
            current["parts"].append(s)
        prev_blank = False
        prev_ended = s.endswith((".", ")", "!", "?"))

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 12 or len(re.findall(r"[A-Za-z]", body)) < 6:
            continue
        lead = body[:90]
        if re.search(r"\b(?:Trans\.|Intrans\.|v\.\s*[an]\.|To\s+[a-z])", lead):
            e["pos"] = "verb"
        elif re.search(r"\b(?:adj\.)", lead, re.IGNORECASE):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.)", lead, re.IGNORECASE):
            e["pos"] = "adv"
        elif re.search(r"\b(?:prep\.)", lead, re.IGNORECASE):
            e["pos"] = "prep"
        elif re.search(r"\b(?:conj\.)", lead, re.IGNORECASE):
            e["pos"] = "conj"
        elif re.search(r"\b(?:interj\.)", lead, re.IGNORECASE):
            e["pos"] = "interj"
        elif re.search(r"\b(?:subst\.|n\.)", lead):
            e["pos"] = "noun"
        e["body"] = body
        e["senses"] = _extract_smith_hall_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def _extract_steingass_ar_senses(body: str) -> list[dict[str, str]]:
    stem_chunks = [c.strip(" ;—-") for c in _ARABIC_STEM_SPLIT.split(body) if c.strip(" ;—-")]
    if len(stem_chunks) > 1:
        out: list[dict[str, str]] = []
        for idx, ch in enumerate(stem_chunks[:12], 1):
            m = re.match(r"^(I{2,3}|IV|V|VI|VII|VIII|IX|X|ii|iii|iv|v|vi|vii|viii|ix|x)\.\s+(.*)$", ch)
            if m and m.group(2).strip():
                form = m.group(1).upper()
                out.append({"n": form, "label": f"Form {form}", "text": m.group(2).strip()})
            else:
                out.append({"n": "I" if idx == 1 else str(idx), "text": ch})
        if out:
            return out
    parts = [p.strip() for p in re.split(r"\s*;\s*(?:—\s*)?", body) if len(p.strip()) >= 3]
    if len(parts) > 1:
        merged: list[str] = []
        for p in parts:
            if merged and len(merged[-1]) < 12:
                merged[-1] = f"{merged[-1]}; {p}"
            else:
                merged.append(p)
        if len(merged) > 10:
            merged = merged[:9] + ["; ".join(merged[9:])]
        return [{"n": str(i), "text": p} for i, p in enumerate(merged, 1)]
    return [{"n": "1", "text": body}]


def parse_steingass_ar(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    prev_blank = True
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            prev_blank = True
            continue
        if prev_blank:
            picked = _pick_arabic_headword(s)
            if picked is not None:
                cons, printed = picked
                current = {
                    "id": f"steingass-ar-{idx}",
                    "line": idx,
                    "headword": cons,
                    "printed_headword": printed,
                    "parts": [s],
                    "ocr_start": s,
                }
                entries.append(current)
            else:
                current = None
        elif current is not None and len(current["parts"]) < 30:
            current["parts"].append(s)
        prev_blank = False

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        lead = body[:100]
        if re.search(r"\(\s*[\u0621-\u065F]+\s*\)|\bINF\.|\binf\.", lead):
            e["pos"] = "verb"
        elif re.search(r"\badj\.", lead):
            e["pos"] = "adj"
        elif re.search(r"\badv\.", lead):
            e["pos"] = "adv"
        elif re.search(r"\bprep\.", lead):
            e["pos"] = "prep"
        elif re.search(r"\b(?:pl\.|s\.|f\.|m\.)", lead):
            e["pos"] = "noun"
        e["body"] = body
        e["senses"] = _extract_steingass_ar_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def _extract_kazimirski_senses(body: str) -> list[dict[str, str]]:
    chunks = [c.strip() for c in _KAZIMIRSKI_SENSE_SPLIT.split(body) if c.strip()]
    if len(chunks) > 1:
        out: list[dict[str, str]] = []
        for idx, ch in enumerate(chunks[:12], 1):
            m = re.match(r"^(1[0-5]|[1-9]|I{2,3}|IV|V|VI|VII|VIII|IX|X)(?:\.|°)\s+(.*)$", ch)
            if m and m.group(2).strip():
                num = m.group(1)
                if num in {"II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"}:
                    out.append({"n": num, "label": f"Forme {num}", "text": m.group(2).strip()})
                else:
                    out.append({"n": num, "text": m.group(2).strip()})
            elif idx == 1 and len(re.findall(r"[A-Za-zÀ-ÖØ-öø-ÿ]", ch)) < 3:
                continue
            elif len(ch) >= 5:
                out.append({"n": str(idx), "text": ch})
        if out:
            return out
    return [{"n": "1", "text": body}]


def parse_kazimirski(text: str, *, vol_tag: str = "") -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
    prev_blank = True
    id_prefix = f"kazimirski-{vol_tag}" if vol_tag else "kazimirski"
    for idx, raw in enumerate(lines, 1):
        s = _clean_line(raw)
        if not s:
            prev_blank = True
            continue
        if prev_blank:
            picked = _pick_arabic_headword(s)
            if picked is not None:
                cons, printed = picked
                current = {
                    "id": f"{id_prefix}-{idx}",
                    "line": idx,
                    "volume": vol_tag,
                    "headword": cons,
                    "printed_headword": printed,
                    "parts": [s],
                    "ocr_start": s,
                }
                entries.append(current)
            else:
                current = None
        elif current is not None and len(current["parts"]) < 40:
            current["parts"].append(s)
        prev_blank = False

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 12 or len(re.findall(r"[A-Za-zÀ-ÖØ-öø-ÿ]", body)) < 6:
            continue
        lead = body[:100]
        if re.search(r"n\.\s*d['’]act\.|\b(?:II|III|IV|V|VI|VII|VIII|X)\.", lead):
            e["pos"] = "verb"
        elif re.search(r"\b(?:fém\.|pl\.|Pl\.|s\.\s*[mf]\.)", lead):
            e["pos"] = "noun"
        elif re.search(r"\badj\.", lead):
            e["pos"] = "adj"
        elif re.search(r"\badv\.", lead):
            e["pos"] = "adv"
        e["body"] = body
        e["senses"] = _extract_kazimirski_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


PARSERS = {
    "forcellini": parse_forcellini,
    "ducange": parse_ducange,
    "steingass-fa": parse_steingass_fa,
    "payne-smith": parse_payne_smith,
    "smith-hall": parse_smith_hall,
    "steingass-ar": parse_steingass_ar,
    "kazimirski": parse_kazimirski,
}


def write_tei_and_jsonl(
    spec: WitnessSpec,
    entries: list[dict],
    outdir: Path,
    *,
    source_sha256: str,
    item_id: str | None = None,
) -> tuple[Path, Path]:
    outdir.mkdir(parents=True, exist_ok=True)
    item = item_id or spec.default_item
    jsonl_path = outdir / f"{spec.kind}-ocr-candidates.jsonl"
    tei_path = outdir / f"{spec.kind}.xml"

    with jsonl_path.open("w", encoding="utf-8") as jf:
        for e in entries:
            jf.write(json.dumps(e, ensure_ascii=False) + "\n")

    with tei_path.open("w", encoding="utf-8") as tf:
        tf.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        tf.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        tf.write("<teiHeader><fileDesc><titleStmt>")
        tf.write(f"<title>{escape(spec.title)}</title>")
        tf.write("</titleStmt><sourceDesc><p>")
        tf.write(escape(f"{spec.credit} Source SHA-256: {source_sha256}."))
        tf.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for e in entries:
            vol_note = f" {e['volume']}" if e.get("volume") else ""
            note = (
                f"{spec.kind} ({item}{vol_note}), OCR line {e['line']}, "
                f"printed headword {e['printed_headword']}, needs_review"
            )
            printed = e.get("printed_headword", e["headword"])
            label_attr = printed if printed != e["headword"] else e["id"]
            variant_orth = (
                f'<orth type="printed" xml:lang="{escape(spec.lang)}">{escape(printed)}</orth>'
                if printed != e["headword"] and spec.lang in ("syc", "ar")
                else ""
            )
            gram_xml = f"<gramGrp><pos>{escape(e['pos'])}</pos></gramGrp>" if e.get("pos") else ""
            etym_xml = f"<etym>{escape(e['etym'])}</etym>" if e.get("etym") else ""
            senses = e.get("senses") or [{"n": "1", "text": e["body"]}]
            senses_xml_parts: list[str] = []
            for s_idx, s_item in enumerate(senses, 1):
                sn = s_item.get("n") or str(s_idx)
                lbl = f"<lbl>{escape(s_item['label'])}</lbl>" if s_item.get("label") else ""
                senses_xml_parts.append(
                    f'<sense n="{escape(sn)}">{lbl}<def>{escape(s_item["text"])}</def></sense>'
                )
            tf.write(
                f'<entry xml:id="{escape(e["id"])}" n="{escape(label_attr)}">'
                f'<form><orth xml:lang="{escape(spec.lang)}">{escape(e["headword"])}</orth>{variant_orth}</form>'
                f"{gram_xml}{etym_xml}"
                f"{''.join(senses_xml_parts)}"
                f'<note type="review">needs_review</note>'
                f"<note>{escape(note)}</note>"
                "</entry>\n"
            )
        tf.write("</body></text></TEI>\n")
    return jsonl_path, tei_path


def main() -> None:
    ap = argparse.ArgumentParser(description="Extract Tier A classical lexicon TEI candidates from IA OCR")
    ap.add_argument("kind", choices=sorted(PARSERS.keys()))
    ap.add_argument("input", type=Path, help="Primary DjVu OCR text file (or first volume)")
    ap.add_argument("outdir", type=Path)
    ap.add_argument(
        "--extra-inputs",
        type=Path,
        nargs="*",
        default=[],
        help="Additional volume DjVu OCR text files to merge in volume order",
    )
    ap.add_argument("--verify-sha256", default=None, help="Require exact input SHA-256 (single-input mode)")
    ap.add_argument("--item-id", default=None, help="Override Internet Archive item identifier")
    args = ap.parse_args()

    spec = PINNED_WITNESSES[args.kind]
    inputs = [args.input, *args.extra_inputs]
    entries: list[dict] = []
    combined_hash = hashlib.sha256()
    total_bytes = 0
    for vol_i, path in enumerate(inputs, 1):
        raw = path.read_bytes()
        total_bytes += len(raw)
        digest = hashlib.sha256(raw).hexdigest()
        combined_hash.update(digest.encode("ascii"))
        if len(inputs) == 1 and args.verify_sha256 and digest != args.verify_sha256:
            raise SystemExit(f"SHA-256 mismatch for {args.kind}: got {digest}, expected {args.verify_sha256}")
        vol_tag = f"v{vol_i}" if len(inputs) > 1 else ""
        entries.extend(PARSERS[args.kind](raw.decode("utf-8", errors="replace"), vol_tag=vol_tag))

    final_digest = digest if len(inputs) == 1 else combined_hash.hexdigest()
    jsonl_path, tei_path = write_tei_and_jsonl(
        spec, entries, args.outdir, source_sha256=final_digest, item_id=args.item_id
    )
    tei_bytes = tei_path.read_bytes()
    multi_sense = sum(1 for e in entries if len(e.get("senses") or []) >= 2)
    with_pos = sum(1 for e in entries if e.get("pos"))
    summary = {
        "kind": args.kind,
        "item_id": args.item_id or spec.default_item,
        "volumes": len(inputs),
        "licence": spec.default_licence,
        "input_bytes": total_bytes,
        "input_sha256": final_digest,
        "entries": len(entries),
        "multi_sense_entries": multi_sense,
        "entries_with_pos": with_pos,
        "tei_bytes": len(tei_bytes),
        "tei_sha256": hashlib.sha256(tei_bytes).hexdigest(),
        "jsonl": str(jsonl_path),
        "tei": str(tei_path),
    }
    print(json.dumps(summary, ensure_ascii=False))


if __name__ == "__main__":
    main()

