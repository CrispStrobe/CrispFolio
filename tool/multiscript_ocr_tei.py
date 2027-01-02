#!/usr/bin/env python3
"""Parse sharded multi-script column-OCR JSONL(.gz) output into structured-sense
TEI P5 dictionary entries (`needs_review`) preserving exact PDF page & column
provenance:

- `sen-1841`       — Ramdhun Sen, *Dictionary in Persian and English* (1841, PDM 1.0, Persian script -> English)
- `barb-1886`      — Heinrich Alfred Barb, *Persisch-deutsches Glossar* (1886, PDM 1.0, romanized Persian -> German)
- `wahrmund-1870`  — Adolf Wahrmund, *Handwörterbuch der deutschen und neu-arabischen Sprache* (1870, PDM 1.0, German -> Arabic)

Usage:
    python3 tool/multiscript_ocr_tei.py <kind> <pages.jsonl.gz> <outdir>
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import re
import unicodedata
from dataclasses import dataclass
from pathlib import Path
from xml.sax.saxutils import escape


@dataclass(frozen=True)
class OcrLexiconSpec:
    kind: str
    pack_id: str
    title: str
    lang: str
    item_id: str
    licence: str
    credit: str


OCR_SPECS: dict[str, OcrLexiconSpec] = {
    "sen-1841": OcrLexiconSpec(
        kind="sen-1841",
        pack_id="sen-1841-ocr",
        title="Ramdhun Sen Dictionary in Persian and English (1841, column OCR candidates)",
        lang="fa",
        item_id="bub_gb_3T1bAAAAQAAJ",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Ramdhun Sen, A Dictionary in Persian and English (Calcutta: Baptist Mission Press, "
            "2nd ed. 1841). Internet Archive item bub_gb_3T1bAAAAQAAJ (Public Domain Mark 1.0). "
            "2-column Tesseract fas+eng OCR candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "barb-1886": OcrLexiconSpec(
        kind="barb-1886",
        pack_id="barb-1886-ocr",
        title="Heinrich Alfred Barb Persisch-deutsches Glossar (1886, column OCR candidates)",
        lang="fa",
        item_id="bub_gb_2PlBAAAAYAAJ",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Heinrich Alfred Barb, Persisch-deutsches Glossar zum Transcriptions-Lesebuch der "
            "persischen Sprache (Vienna 1886). Internet Archive item bub_gb_2PlBAAAAYAAJ "
            "(Public Domain Mark 1.0). 2-column Tesseract deu+frk OCR candidate extraction by "
            "CrispFolio, marked needs_review."
        ),
    ),
    "wahrmund-1870": OcrLexiconSpec(
        kind="wahrmund-1870",
        pack_id="wahrmund-1870-ocr",
        title="Wahrmund Handwörterbuch der deutschen und neu-arabischen Sprache (1870, column OCR candidates)",
        lang="de",
        item_id="bub_gb_-xJRAAAAcAAJ",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Adolf Wahrmund, Handwörterbuch der deutschen und neu-arabischen Sprache, Band II: "
            "Deutsch-neuarabischer Theil (Giessen: J. Ricker, 1870). Internet Archive item "
            "bub_gb_-xJRAAAAcAAJ (Public Domain Mark 1.0). 2-column Tesseract frk+deu+ara OCR "
            "candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "freytag-1837": OcrLexiconSpec(
        kind="freytag-1837",
        pack_id="freytag-1837-ocr",
        title="Freytag Lexicon Arabico-Latinum (1837 abridgment, column OCR candidates)",
        lang="ar",
        item_id="bub_gb_4QRaHXuTzAUC",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Georg Wilhelm Freytag, Lexicon Arabico-Latinum ex opere suo maiore in usum tironum "
            "excerptum (Halle: C. A. Schwetschke, 1837). Internet Archive item bub_gb_4QRaHXuTzAUC "
            "(Public Domain Mark 1.0). 2-column Tesseract ara+lat OCR candidate extraction by "
            "CrispFolio, marked needs_review."
        ),
    ),
    "wahrmund-1887-ar": OcrLexiconSpec(
        kind="wahrmund-1887-ar",
        pack_id="wahrmund-1887-ar-de-ocr",
        title="Wahrmund Handwörterbuch der neu-arabischen und deutschen Sprache, Abth. I: أ–ش (1887, column OCR candidates)",
        lang="ar",
        item_id="handwrterbuchde00wahrgoog",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Adolf Wahrmund, Handwörterbuch der neu-arabischen und deutschen Sprache, Erste "
            "Abtheilung: أ–ش (2nd ed., Giessen: J. Ricker, 1887). Internet Archive item "
            "handwrterbuchde00wahrgoog (NOT_IN_COPYRIGHT). 2-column Tesseract ara+frk+deu OCR "
            "candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "zenker-1866": OcrLexiconSpec(
        kind="zenker-1866",
        pack_id="zenker-1866-ocr",
        title="Zenker Türkisch-arabisch-persisches Handwörterbuch · 2 vols. (1866–1876, column OCR candidates)",
        lang="fa",
        item_id="bub_gb_6wxFAAAAYAAJ+bub_gb_lw1FAAAAYAAJ",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Julius Theodor Zenker, Türkisch-arabisch-persisches Handwörterbuch / Dictionnaire "
            "turc-arabe-persan (Leipzig: Wilhelm Engelmann, 1866–1876, Vols. I–II). Internet "
            "Archive items bub_gb_6wxFAAAAYAAJ (Vol. I) and bub_gb_lw1FAAAAYAAJ (Vol. II), both "
            "Public Domain Mark 1.0. 3-column Tesseract fas+deu+fra OCR candidate extraction by "
            "CrispFolio, marked needs_review."
        ),
    ),
    "vullers-1855": OcrLexiconSpec(
        kind="vullers-1855",
        pack_id="vullers-1855-ocr",
        title="Vullers Lexicon Persico-Latinum Etymologicum · Vol. I (آ–د) & 1867 Verbal Roots Supplement (column OCR candidates)",
        lang="fa",
        item_id="bub_gb_jJQA79bq2EEC+verborumlinguaep00vull",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Johann August Vullers, Lexicon Persico-Latinum Etymologicum, Vol. I (Bonn: Adolph "
            "Marcus, 1855; IA bub_gb_jJQA79bq2EEC, Public Domain Mark 1.0) and Supplementum: "
            "Verborum linguae persicae radices (Bonn 1867; IA verborumlinguaep00vull, Library of "
            "Congress: unaware of copyright restrictions). 2-column Tesseract fas+lat OCR candidate "
            "extraction by CrispFolio, marked needs_review."
        ),
    ),
    "vullers-1864-vol2": OcrLexiconSpec(
        kind="vullers-1864-vol2",
        pack_id="vullers-1864-vol2-ocr",
        title="Vullers Lexicon Persico-Latinum Etymologicum · Vol. II (ر–ي, 1864, Tier B MDZ column OCR candidates)",
        lang="fa",
        item_id="bsb10522330+bsb11451720",
        licence="LicenseRef-NoC-NC-1.0",
        credit=(
            "Johann August Vullers, Lexicon Persico-Latinum Etymologicum, Vol. II (Bonn: Adolph "
            "Marcus, 1864; 1,566 pp.). München, Bayerische Staatsbibliothek, call numbers "
            "Hbor/Or.isl.p. 270-2,1 (urn:nbn:de:bvb:12-bsb10522330-4) and Hbor/Or.isl.p. 270-2,2 "
            "(urn:nbn:de:bvb:12-bsb11451720-9), digitized by Google, RightsStatements.org NoC-NC 1.0 "
            "(non-commercial use only). 2-column Tesseract fas+lat OCR candidate extraction by "
            "CrispFolio, marked needs_review."
        ),
    ),
    "pape-1864": OcrLexiconSpec(
        kind="pape-1864",
        pack_id="pape-1864-ocr",
        title="Pape Handwörterbuch der griechischen Sprache · 2 vols. Α–Ω (1864, Marburg column OCR candidates)",
        lang="grc",
        item_id="marburg-2023-0075+marburg-2023-0070",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Wilhelm Pape, Handwörterbuch der griechischen Sprache (2nd ed., Braunschweig: "
            "Friedrich Vieweg und Sohn, 1864, Vols. I–II Α–Ω). Universitätsbibliothek Marburg "
            "digital scans (eb/2023/0075 & eb/2023/0070, Public Domain Mark 1.0). 2-column "
            "Tesseract grc+frk+deu OCR candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "bretschneider-1840": OcrLexiconSpec(
        kind="bretschneider-1840",
        pack_id="bretschneider-1840-ocr",
        title="Bretschneider Lexicon Manuale Graeco-Latinum in libros Novi Testamenti · 1840 (column OCR candidates)",
        lang="grc",
        item_id="lexiconmanualeg04bretgoog",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Karl Gottlieb Bretschneider, Lexicon manuale Graeco-Latinum in libros Novi Testamenti "
            "(3rd ed., Leipzig: J. A. Barth, 1840; complete A–Ω, 499 pp.). Internet Archive item "
            "lexiconmanualeg04bretgoog (NOT_IN_COPYRIGHT). 2-column Tesseract grc+lat OCR "
            "candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "steingass-1892-fa": OcrLexiconSpec(
        kind="steingass-1892-fa",
        pack_id="steingass-1892-fa-ocr",
        title="Steingass Comprehensive Persian-English Dictionary · 1892 (Persian-script column OCR candidates)",
        lang="fa",
        item_id="EkdF_persian-english-dictionary-f.-steingass",
        licence="CC0-1.0",
        credit=(
            "Francis Joseph Steingass, A Comprehensive Persian-English Dictionary (London: "
            "Routledge & Kegan Paul / W. H. Allen, 1892; 1,556 pp.). Internet Archive item "
            "EkdF_persian-english-dictionary-f.-steingass (CC0 1.0). 2-column Tesseract "
            "fas+eng OCR candidate extraction by CrispFolio recovering Persian-script headwords, "
            "marked needs_review."
        ),
    ),
    "steingass-1882-en-ar": OcrLexiconSpec(
        kind="steingass-1882-en-ar",
        pack_id="steingass-1882-en-ar-ocr",
        title="Steingass English-Arabic Dictionary · 1882 (column OCR candidates)",
        lang="en",
        item_id="englisharabicdi00steigoog",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Francis Joseph Steingass, English-Arabic Dictionary for the Use of Both Travellers "
            "and Students (London: W. H. Allen, 1882; 484 pp.). Internet Archive item "
            "englisharabicdi00steigoog (NOT_IN_COPYRIGHT). 2-column Tesseract eng+ara OCR "
            "candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "alexandre-1861": OcrLexiconSpec(
        kind="alexandre-1861",
        pack_id="alexandre-1861-ocr",
        title="Alexandre Dictionnaire grec-français · 1861 (3-column OCR candidates)",
        lang="grc",
        item_id="alexandre-dictionnaire-grec-francais-1861-11th-edition-ucla",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Charles Alexandre, Dictionnaire grec-français (11th ed., Paris: L. Hachette, 1861; "
            "1,662 pp.). Internet Archive item "
            "alexandre-dictionnaire-grec-francais-1861-11th-edition-ucla (Public Domain Mark 1.0). "
            "3-column Tesseract grc+fra OCR candidate extraction by CrispFolio, marked needs_review."
        ),
    ),
    "quicherat-1892": OcrLexiconSpec(
        kind="quicherat-1892",
        pack_id="quicherat-1892-ocr",
        title="Quicherat & Daveluy Dictionnaire Latin-Français · 1892 (OCR candidates)",
        lang="la",
        item_id="quicherat-daveluy-dictionnaire-latin-francais-1892",
        licence="LicenseRef-Public-Domain",
        credit=(
            "Louis Quicherat & Adolphe Daveluy, Dictionnaire Latin-Français (nouvelle éd., "
            "Paris: Hachette, 1892; 1,562 pp.). Internet Archive item "
            "quicherat-daveluy-dictionnaire-latin-francais-1892 (Public Domain Mark 1.0). "
            "Heuristic Latin-French TEI candidate extraction from IA DjVu OCR by CrispFolio, "
            "marked needs_review."
        ),
    ),
}

_BIDI_RE = re.compile(r"[\u200e\u200f\u202a-\u202e\u2066-\u2069]")
_FA_AR_DIACRITICS = re.compile(r"[\u064B-\u065F\u0670\u0640]")
_PERSIAN_ARABIC_SEQ = re.compile(
    r"[\u0621-\u064A\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC]"
    r"[\u0621-\u065F\u0670\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC\u200C]*"
)


def _clean(s: str) -> str:
    s = _BIDI_RE.sub("", s)
    s = "".join(ch if ch == "\t" or ord(ch) >= 32 else " " for ch in s)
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


def _normalize_persian(tok: str) -> str:
    s = _FA_AR_DIACRITICS.sub("", tok)
    s = s.replace("\u064a", "\u06cc").replace("\u0643", "\u06a9")
    s = s.replace("\u0629", "\u0647").replace("\u0649", "\u06cc")
    return re.sub(r"\s+", " ", s).strip()


def _split_semicolon_senses(body: str, *, max_senses: int = 12) -> list[dict[str, str]]:
    parts = [p.strip() for p in re.split(r"\s*;\s*", body) if len(p.strip()) >= 3]
    if len(parts) <= 1:
        return [{"n": "1", "text": body}]
    merged: list[str] = []
    for p in parts:
        if merged and len(merged[-1]) < 3:
            merged[-1] = f"{merged[-1]}; {p}"
        else:
            merged.append(p)
    if len(merged) > max_senses:
        merged = merged[: max_senses - 1] + ["; ".join(merged[max_senses - 1 :])]
    return [{"n": str(i), "text": p} for i, p in enumerate(merged, 1)]


def _iter_column_lines(pages: list[dict]):
    for rec in pages:
        page_num = int(rec["page"])
        for col in rec.get("columns", []):
            col_num = int(col["column"])
            lines = col.get("lines", [])
            for line_idx, raw in enumerate(lines, 1):
                s = _clean(raw)
                if not s:
                    continue
                # Skip lone page numbers or 1-char running-head noise at top of column.
                if line_idx <= 2 and (
                    re.fullmatch(r"[\d۰-۹٠-٩\[\]|().,:\- ]{1,8}", s)
                    or (len(s) <= 3 and not _PERSIAN_ARABIC_SEQ.search(s))
                ):
                    continue
                yield page_num, col_num, line_idx, s


# ── 1. Ramdhun Sen 1841 (Persian script -> English) ─────────────────────────

_SEN_HEAD_RE = re.compile(
    r"^(?:[\d۰-۹٠-٩|\[\]()\-*•]+\s+)*"
    r"([\u0621-\u064A\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC]"
    r"[\u0621-\u065F\u0670\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC\u200C]*"
    r"(?:\s+[\u0621-\u064A\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC]"
    r"[\u0621-\u065F\u0670\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC\u200C]*){0,2})"
    r"\s+([A-Za-z][A-Za-z\-’'āīūáíúàìùâîûäïüöéèë, .;:()]{4,})$"
)


def parse_sen_1841_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        # Skip title/preface pages before actual dictionary body if no Persian headword.
        m = _SEN_HEAD_RE.match(s)
        if m:
            printed = m.group(1).strip()
            rest = m.group(2).strip()
            norm = _normalize_persian(printed)
            if len(norm.replace(" ", "").replace("\u200c", "")) >= 2 and len(re.findall(r"[A-Za-z]", rest)) >= 3:
                current = {
                    "id": f"sen-1841-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": norm,
                    "printed_headword": printed,
                    "parts": [rest],
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 15:
            # Avoid absorbing a new page's unrelated running header.
            if not _PERSIAN_ARABIC_SEQ.search(s) or len(re.findall(r"[A-Za-z]", s)) >= 4:
                current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 6 or len(re.findall(r"[A-Za-z]", body)) < 4:
            continue
        lead = body[:80].lower()
        if re.search(r",\s*to\s+[a-z]", lead) or lead.startswith("to "):
            e["pos"] = "verb"
        elif re.search(r"\b(?:adj\.|adjective)\b", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.|adverb)\b", lead):
            e["pos"] = "adv"
        elif re.search(r"\b(?:prep\.|preposition)\b", lead):
            e["pos"] = "prep"
        elif re.search(r"\b(?:noun|subst\.)\b", lead):
            e["pos"] = "noun"
        e["body"] = body
        e["senses"] = _split_semicolon_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


# ── 2. Heinrich Alfred Barb 1886 (romanized Persian -> German) ──────────────

_BARB_HEAD_RE = re.compile(
    r"^(?:[-*•|]\s+)?"
    r"([a-zäöüßſ][a-zäöüßſA-Z()'\-&@]{1,22}(?::\s*[a-zäöüßſ][a-zäöüßſ()'\-&@]{1,22})?)"
    r"\s+([A-ZÄÖÜa-zäöüß].{3,})$"
)
_BARB_SKIP_HEADS = {
    "der", "die", "das", "den", "dem", "des", "ein", "eine", "einen", "einem", "einer",
    "und", "oder", "mit", "von", "vom", "zur", "zum", "aus", "bei", "für", "auf", "über",
    "unter", "nach", "vor", "durch", "ohne", "gegen", "sich", "nicht", "auch", "noch",
    "aber", "wie", "als", "wenn", "weil", "dass", "daß", "sehr", "mehr", "viel", "alle",
    "alles", "andere", "einige", "jeder", "dieser", "jener", "welcher", "sein", "seine",
    "haben", "werden", "machen", "lassen", "geben", "nehmen", "gehen", "kommen", "stehen",
    "schicken", "neigen", "streben", "vermehren", "beter", "treide", "kammer", "schaft",
    "ung", "heit", "keit", "lich", "isch", "arab", "pers", "plur", "sing", "vgl", "s",
    "od", "u", "v", "z", "d", "h", "b", "m", "f", "n",
}


def parse_barb_1886_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    prev_ended = True
    for page, col, lno, s in _iter_column_lines(pages):
        # Skip frontmatter pages (title, preface) before the glossary proper (~page 10+).
        if page < 9:
            continue
        m = _BARB_HEAD_RE.match(s)
        if m and (prev_ended or (m.group(2)[0].isupper() and not s.startswith("-"))):
            raw_head = m.group(1).strip()
            rest = m.group(2).strip()
            lemma_base = raw_head.split(":")[0].strip("()-'&@ ").replace("ſ", "s")
            if (
                len(lemma_base) >= 2
                and lemma_base.lower() not in _BARB_SKIP_HEADS
                and not lemma_base.endswith(("ung", "heit", "keit", "schaft"))
                and len(re.findall(r"[A-Za-zÄÖÜäöüß]", rest)) >= 3
            ):
                current = {
                    "id": f"barb-1886-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": lemma_base,
                    "printed_headword": raw_head,
                    "parts": [f"{raw_head} {rest}" if ":" in raw_head else rest],
                }
                entries.append(current)
                prev_ended = s.endswith((".", ")", "!", "?"))
                continue
        if current is not None and len(current["parts"]) < 10:
            current["parts"].append(s)
        prev_ended = s.endswith((".", ")", "!", "?"))

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 5 or len(re.findall(r"[A-Za-zÄÖÜäöüß]", body)) < 4:
            continue
        if ":" in e["printed_headword"]:
            e["pos"] = "verb"
        elif re.match(r"^[A-ZÄÖÜ][a-zäöüß]{2,}", body):
            e["pos"] = "noun"
        e["body"] = body
        e["senses"] = _split_semicolon_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


# ── 3. Adolf Wahrmund 1870 (German -> Arabic) ───────────────────────────────

_WAHRMUND_DE_HEAD_RE = re.compile(
    r"^([A-ZÄÖÜa-zäöüß][A-Za-zÄÖÜäöüß\-]{1,30})"
    r"\s+(s\.\s*[mfn]\.|adj\.|adv\.|v\.\s*[anr]\.|prep\.|conj\.|interj\.|pron\.|pl\.|impers\.)"
    r"\s*(.*)$"
)
_WAHRMUND_POS_MAP = {
    "s.": "noun",
    "pl.": "noun",
    "v.": "verb",
    "impers.": "verb",
    "adj.": "adj",
    "adv.": "adv",
    "prep.": "prep",
    "conj.": "conj",
    "interj.": "interj",
    "pron.": "pron",
}


def parse_wahrmund_1870_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 10:
            continue
        m = _WAHRMUND_DE_HEAD_RE.match(s)
        if m:
            head = m.group(1).strip("-")
            pos_raw = m.group(2).strip().lower()
            rest = m.group(3).strip()
            if len(head) >= 2:
                pos_key = pos_raw.split()[0]
                pos = _WAHRMUND_POS_MAP.get(pos_key, "")
                current = {
                    "id": f"wahrmund-1870-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": head,
                    "printed_headword": f"{head} {m.group(2).strip()}",
                    "pos": pos,
                    "parts": [f"{m.group(2).strip()} {rest}".strip()],
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 45:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 8 or len(re.findall(r"[A-Za-zÄÖÜäöüß\u0621-\u064A]", body)) < 5:
            continue
        if not e.get("pos"):
            e.pop("pos", None)
        e["body"] = body
        e["senses"] = _split_semicolon_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_ARABIC_STOP_TOKENS = {
    "من", "في", "فى", "عن", "على", "الى", "إلى", "ان", "أن", "إن", "او", "أو",
    "لا", "ما", "هو", "هي", "هى", "مع", "عن", "قد", "كان", "له", "لها", "به", "بها",
}
_ARABIC_ONLY_WORD = re.compile(r"[\u0621-\u064A\u0671][\u0621-\u065F\u0670\u0671\u0640]*")
_FREYTAG_SENSE_SPLIT = re.compile(
    r"(?=(?:^|\s)(?:(?:I{2,3}|IV|V|VI|VII|VIII|IX|X)\.?|[1-9]\))\s+[A-Z])"
)


def _arabic_norm(tok: str) -> str:
    return _FA_AR_DIACRITICS.sub("", tok).strip()


def _pick_edge_arabic_headword(line: str) -> tuple[str, str] | None:
    """Pick an Arabic headword only when it opens or closes an entry line."""
    tokens = [t for t in _ARABIC_ONLY_WORD.findall(line) if len(_arabic_norm(t)) >= 2]
    if not tokens:
        return None
    left = line.lstrip(" \t([«\"'0-9.°٠١٢٣٤٥٦٧٨٩+*-•|")
    right = line.rstrip(" \t)]»\"'.,;:!?+*-•|")
    chosen: str | None = None
    if left and "\u0621" <= left[0] <= "\u0671":
        chosen = tokens[0]
    elif right and "\u0621" <= right[-1] <= "\u0671":
        chosen = tokens[-1]
    else:
        return None
    norm = _arabic_norm(chosen)
    if len(norm) < 2 or norm in _ARABIC_STOP_TOKENS:
        return None
    return norm, chosen


def _extract_freytag_senses(body: str) -> list[dict[str, str]]:
    chunks = [c.strip() for c in _FREYTAG_SENSE_SPLIT.split(body) if c.strip()]
    if len(chunks) > 1:
        out: list[dict[str, str]] = []
        for idx, ch in enumerate(chunks[:12], 1):
            m = re.match(r"^(I{2,3}|IV|V|VI|VII|VIII|IX|X|[1-9])[.)]?\s+(.*)$", ch)
            if m and m.group(2).strip():
                out.append({"n": m.group(1), "text": m.group(2).strip()})
            elif len(ch) >= 5:
                out.append({"n": str(idx), "text": ch})
        if out:
            return out
    return _split_semicolon_senses(body)


def parse_freytag_1837_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 10:
            continue
        picked = _pick_edge_arabic_headword(s)
        if picked is not None and len(re.findall(r"[A-Za-z]", s)) >= 4:
            norm, printed = picked
            current = {
                "id": f"freytag-1837-p{page}-c{col}-l{lno}",
                "page": page,
                "column": col,
                "line": lno,
                "headword": norm,
                "printed_headword": printed,
                "parts": [s],
            }
            entries.append(current)
            continue
        if current is not None and len(current["parts"]) < 35:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        lead = body[:100]
        if re.search(r"\b(?:n\.\s*a\.|II\.?|III\.?|IV\.?|V\.?|VIII\.?|X\.?)(?=\s|,|;|$)", lead):
            e["pos"] = "verb"
        elif re.search(r"\b(?:Pl\.|pl\.|Fem\.|f\.|m\.)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r"\b(?:Adj\.|adj\.)(?=\s|,|;|$)", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:Adv\.|adv\.)(?=\s|,|;|$)", lead):
            e["pos"] = "adv"
        elif re.search(r"\b(?:Praep\.|prep\.)(?=\s|,|;|$)", lead):
            e["pos"] = "prep"
        e["body"] = body
        e["senses"] = _extract_freytag_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_wahrmund_1887_ar_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 14:
            continue
        picked = _pick_edge_arabic_headword(s)
        if picked is not None and len(re.findall(r"[A-Za-zÄÖÜäöüß]", s)) >= 4:
            norm, printed = picked
            current = {
                "id": f"wahrmund-1887-p{page}-c{col}-l{lno}",
                "page": page,
                "column": col,
                "line": lno,
                "headword": norm,
                "printed_headword": printed,
                "parts": [s],
            }
            entries.append(current)
            continue
        if current is not None and len(current["parts"]) < 30:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-zÄÖÜäöüß]", body)) < 5:
            continue
        lead = body[:100]
        if re.search(r"\b(?:If|II|III|IV|V|VI|VII|VIII|X)(?=\s|\.|,|;|$)", lead):
            e["pos"] = "verb"
        elif re.search(r"\b(?:pl\.|pl\s+v\.|f\.|m\.|s\.\s*[mfn]\.)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r"\b(?:adj\.|Cp\.|Cp)(?=\s|,|;|$)", lead):
            e["pos"] = "adj"
        elif re.search(r"\badv\.(?=\s|,|;|$)", lead):
            e["pos"] = "adv"
        e["body"] = body
        e["senses"] = _split_semicolon_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def _iter_vol_column_lines(pages: list[dict]):
    for rec in pages:
        vol = str(rec.get("volume", "1") or "1")
        page_num = int(rec["page"])
        for col in rec.get("columns", []):
            col_num = int(col.get("column", 1))
            for line_idx, raw in enumerate(col.get("lines", []), 1):
                s = _clean(raw)
                if s:
                    yield vol, page_num, col_num, line_idx, s


_PERSIAN_ARABIC_STOP = _ARABIC_STOP_TOKENS | {
    "از", "در", "به", "با", "که", "را", "یا", "بر", "تا", "آن", "این", "است", "شد", "بود",
}


def _is_persian_arabic_letter(ch: str) -> bool:
    return ("\u0621" <= ch <= "\u064A") or ch in "\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC"


def _pick_edge_persian_headword(line: str) -> tuple[str, str] | None:
    """Return `(normalized_persian_lemma, printed_token)` when a Persian/Ottoman/Arabic
    headword sits at the start or end of a mixed BiDi OCR line."""
    tokens = [t for t in _PERSIAN_ARABIC_SEQ.findall(line) if len(_normalize_persian(t)) >= 2]
    if not tokens:
        return None
    left = line.lstrip(" \t([«\"'0-9.°٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹+*-•|")
    right = line.rstrip(" \t)]»\"'.,;:!?+*-•|")
    chosen: str | None = None
    if left and _is_persian_arabic_letter(left[0]):
        chosen = tokens[0]
    elif right and _is_persian_arabic_letter(right[-1]):
        chosen = tokens[-1]
    else:
        return None
    norm = _normalize_persian(chosen)
    if len(norm) < 2 or norm in _PERSIAN_ARABIC_STOP:
        return None
    return norm, chosen


def _extract_zenker_senses(body: str, *, max_senses: int = 12) -> list[dict[str, str]]:
    """Split Zenker's bilingual French `|` German entries and `;`/numbered senses."""
    raw_parts = re.split(r"\s*(?:\||;|\b[2-9]\.\s+)\s*", body)
    parts = [p.strip(" ,;:|") for p in raw_parts if len(re.findall(r"[A-Za-zÄÖÜäöüßÀ-ÿ]", p)) >= 3]
    if len(parts) <= 1:
        return [{"n": "1", "text": body}]
    if len(parts) > max_senses:
        parts = parts[: max_senses - 1] + ["; ".join(parts[max_senses - 1 :])]
    return [{"n": str(i), "text": p} for i, p in enumerate(parts, 1)]


def _extract_vullers_senses(body: str, *, max_senses: int = 12) -> list[dict[str, str]]:
    """Split Vullers' numbered Latin senses `2)`, `3)`, `4)` or fallback `;` glosses."""
    numbered = re.split(r"(?<!\d)(?=[2-9]\)\s+)", body)
    if len(numbered) >= 2:
        senses: list[dict[str, str]] = []
        for idx, chunk in enumerate(numbered, 1):
            c = chunk.strip(" ;,")
            if len(c) < 3:
                continue
            m = re.match(r"^([2-9])\)\s+(.*)$", c)
            if m:
                senses.append({"n": m.group(1), "text": m.group(2).strip()})
            else:
                senses.append({"n": str(idx), "text": c})
        if len(senses) >= 2:
            if len(senses) > max_senses:
                tail = "; ".join(s["text"] for s in senses[max_senses - 1 :])
                senses = senses[: max_senses - 1] + [{"n": str(max_senses), "text": tail}]
            return senses
    return _split_semicolon_senses(body, max_senses=max_senses)


def parse_zenker_1866_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for vol, page, col, lno, s in _iter_vol_column_lines(pages):
        if (vol == "1" and page < 12) or (vol == "2" and page < 6):
            continue
        if re.fullmatch(r"[\d\s.\-–—|]+", s):
            continue
        picked = _pick_edge_persian_headword(s)
        latin_count = len(re.findall(r"[A-Za-zÄÖÜäöüßÀ-ÿ]", s))
        if picked is not None and latin_count >= 3:
            norm, printed = picked
            current = {
                "id": f"zenker-v{vol}-p{page}-c{col}-l{lno}",
                "volume": vol,
                "page": page,
                "column": col,
                "line": lno,
                "headword": norm,
                "printed_headword": printed,
                "parts": [s],
            }
            entries.append(current)
            continue
        if current is not None and len(current["parts"]) < 30:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-zÄÖÜäöüßÀ-ÿ]", body)) < 5:
            continue
        lead = body[:110]
        if re.search(r"\b(?:Vb\.?|Partic\.?|Inf\.?)(?=\s|,|;|$)", lead):
            e["pos"] = "verb"
        elif re.search(r"\b(?:Sbst\.?|Subst\.?|Pl\.|Fem\.?)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r"\b(?:Adj\.?)(?=\s|,|;|$)", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:Adv\.?)(?=\s|,|;|$)", lead):
            e["pos"] = "adv"
        elif re.search(r"\b(?:Präp\.?|Praep\.?|Conj\.?)(?=\s|,|;|$)", lead):
            e["pos"] = "prep"
        e["body"] = body
        e["senses"] = _extract_zenker_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_vullers_1855_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for vol, page, col, lno, s in _iter_vol_column_lines(pages):
        if (vol == "1" and page < 14) or (vol == "suppl" and page < 15):
            continue
        if re.fullmatch(r"[\d\s.\-–—|]+", s):
            continue
        picked = _pick_edge_persian_headword(s)
        latin_count = len(re.findall(r"[A-Za-z]", s))
        if picked is not None and latin_count >= 4:
            norm, printed = picked
            current = {
                "id": f"vullers-v{vol}-p{page}-c{col}-l{lno}",
                "volume": vol,
                "page": page,
                "column": col,
                "line": lno,
                "headword": norm,
                "printed_headword": printed,
                "parts": [s],
            }
            entries.append(current)
            continue
        if current is not None and len(current["parts"]) < 35:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        lead = body[:100]
        if e.get("volume") == "suppl" or re.search(r"\b(?:v\.|verb\.|Verb\.|inf\.|part\.)(?=\s|,|;|$)", lead) or e["headword"].endswith(("دن", "تن")):
            e["pos"] = "verb"
        elif re.search(r"\b(?:n\.\s*[cp]\.|subst\.|s\.\s*[mf]\.)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r"\b(?:adj\.|Adj\.)(?=\s|,|;|$)", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.|Adv\.)(?=\s|,|;|$)", lead):
            e["pos"] = "adv"
        elif re.search(r"\b(?:praep\.|Praep\.)(?=\s|,|;|$)", lead):
            e["pos"] = "prep"
        e["body"] = body
        e["senses"] = _extract_vullers_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_vullers_1864_vol2_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for rec in pages:
        vol = str(rec.get("volume", "bsb10522330") or "bsb10522330")
        page = int(rec["page"])
        canvas_label = str(rec.get("canvas_label", "")).strip()
        if (vol == "bsb10522330" and page < 11) or (vol == "bsb11451720" and page < 9):
            continue
        for col_obj in rec.get("columns", []):
            col = int(col_obj.get("column", 1))
            for lno, raw in enumerate(col_obj.get("lines", []), 1):
                s = _clean(raw)
                if not s or re.fullmatch(r"[\d\s.\-–—|]+", s):
                    continue
                picked = _pick_edge_persian_headword(s)
                latin_count = len(re.findall(r"[A-Za-z]", s))
                if picked is not None and latin_count >= 4:
                    norm, printed = picked
                    current = {
                        "id": f"vullers2-{vol}-p{page}-c{col}-l{lno}",
                        "volume": f"{vol} (scan {canvas_label})" if canvas_label else vol,
                        "page": page,
                        "column": col,
                        "line": lno,
                        "headword": norm,
                        "printed_headword": printed,
                        "parts": [s],
                    }
                    entries.append(current)
                    continue
                if current is not None and len(current["parts"]) < 35:
                    current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        lead = body[:100]
        if re.search(r"\b(?:v\.|verb\.|Verb\.|inf\.|part\.)(?=\s|,|;|$)", lead) or e["headword"].endswith(("دن", "تن")):
            e["pos"] = "verb"
        elif re.search(r"\b(?:n\.\s*[cp]\.|subst\.|s\.\s*[mf]\.)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r"\b(?:adj\.|Adj\.)(?=\s|,|;|$)", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.|Adv\.)(?=\s|,|;|$)", lead):
            e["pos"] = "adv"
        elif re.search(r"\b(?:praep\.|Praep\.)(?=\s|,|;|$)", lead):
            e["pos"] = "prep"
        e["body"] = body
        e["senses"] = _extract_vullers_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_GREEK_SYMBOL_MAP = str.maketrans({
    "ϑ": "θ",
    "ϕ": "φ",
    "ϰ": "κ",
    "ϱ": "ρ",
    "ϵ": "ε",
    "ϖ": "π",
    "ϐ": "β",
    "ς": "ς",
})
_PAPE_HEAD_RE = re.compile(
    r"^(?:[|\]\[()«»\"'.:,;*\-–—\d]{1,4}\s+|[A-Za-z]\s+)*"
    r"([\u0370-\u03FF\u1F00-\u1FFF][\u0370-\u03FF\u1F00-\u1FFF\-]{1,36})"
    r"\s*(?:,\s*|\()(.{3,})$"
)
_PAPE_GREEK_STOPWORDS = {
    "ὁ", "ἡ", "τό", "τοῦ", "τῆς", "τῷ", "τῇ", "τόν", "τήν", "οἱ", "αἱ", "τά",
    "τῶν", "τοῖς", "ταῖς", "τούς", "τάς", "καί", "καὶ", "δέ", "δὲ", "τέ", "τὲ",
    "γάρ", "γὰρ", "μέν", "μὲν", "ἀλλά", "ἀλλὰ", "ἀλλ", "ἤ", "ἢ", "ὡς", "ὅτι",
    "εἰς", "ἐκ", "ἐξ", "ἐν", "ἐπί", "ἐπὶ", "πρός", "πρὸς", "παρά", "παρὰ",
    "περί", "περὶ", "ὑπό", "ὑπὸ", "ἀπό", "ἀπὸ", "διά", "διὰ", "κατά", "κατὰ",
    "μετά", "μετὰ", "σύν", "σὺν", "μή", "μὴ", "οὐ", "οὐκ", "οὐχ", "τις", "τι",
    "τινά", "τινός", "αὐτός", "αὐτὸς", "οὗτος", "ὅς", "ἥ", "ὅ", "οὖν", "εἰ",
    "ἄν", "δ", "τ", "θ", "μ", "σ", "π",
}
_PAPE_AUTHOR_START = re.compile(
    r"^(?:\d+[\.,\s]|Il\.|Od\.|Her\.|Thuc\.|Xen\.|Plat\.|Ar\.|Soph\.|Eur\.|Aesch\.|"
    r"Dem\.|Plut\.|Luc\.|Pol\.|Pind\.|Hes\.|Hipp\.|Arist\.|Strab\.|Diod\.|Dion\.|"
    r"Paus\.|Athen\.|Theocr\.|Call\.|Ap\.|Qu\.|Opp\.|Nonn\.|Anth\.|Ep\.|Schol\.|"
    r"Hom\.|Lycurg\.|Lys\.|Isocr\.|Aeschin\.|Suid\.|Hesych\.|Phot\.|Poll\.|Eust\.|"
    r"Sp\.|vgl\.|s\.|f\.)"
)
_PAPE_GRAM_START = re.compile(
    r"^(?:ὁ|ἡ|τό|οἱ|αἱ|τά|ἢ|οὗ|ή|όν|ός|ά|α|ον|ος|ου|ης|ές|ἐς|εως|ιος|ιδος|ατος|ακος|ονος|"
    r"vgl\.|Adv\.|adv\.|Adj\.|adj\.|ion\.|dor\.|äol\.|att\.|ep\.|poet\.|sp\.|Sp\.|6,|=)"
)


def _normalize_pape_greek(tok: str) -> str:
    s = unicodedata.normalize("NFC", tok.translate(_GREEK_SYMBOL_MAP))
    s = s.replace("-", "").strip(".,;:()[] ")
    if s.endswith("σ"):
        s = s[:-1] + "ς"
    return s


def _has_greek_diacritic(tok: str) -> bool:
    nfd = unicodedata.normalize("NFD", tok)
    return any(0x0300 <= ord(ch) <= 0x036F for ch in nfd)


def _extract_pape_senses(body: str, *, max_senses: int = 12) -> list[dict[str, str]]:
    """Split Pape's German definitions on numbered markers (`1)`, `2)`), em-dashes (`—`), or `;`."""
    numbered = re.split(r"(?<!\d)(?=[2-9]\)\s+)", body)
    if len(numbered) >= 2:
        senses: list[dict[str, str]] = []
        for idx, chunk in enumerate(numbered, 1):
            c = chunk.strip(" ;,—-")
            if len(c) < 3:
                continue
            m = re.match(r"^([2-9])\)\s+(.*)$", c)
            if m:
                senses.append({"n": m.group(1), "text": m.group(2).strip()})
            else:
                senses.append({"n": str(idx), "text": c})
        if len(senses) >= 2:
            if len(senses) > max_senses:
                tail = " — ".join(s["text"] for s in senses[max_senses - 1 :])
                senses = senses[: max_senses - 1] + [{"n": str(max_senses), "text": tail}]
            return senses

    dashed = [
        p.strip(" ;,—-")
        for p in re.split(r"\s*[;.]?\s*[—–]{1,2}\s*", body)
        if len(p.strip()) >= 5
    ]
    if len(dashed) >= 2:
        if len(dashed) > max_senses:
            dashed = dashed[: max_senses - 1] + [" — ".join(dashed[max_senses - 1 :])]
        return [{"n": str(i), "text": p} for i, p in enumerate(dashed, 1)]
    return _split_semicolon_senses(body, max_senses=max_senses)


def parse_pape_1864_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for rec in pages:
        vol = str(rec.get("volume", "1") or "1")
        page = int(rec["page"])
        canvas_label = str(rec.get("canvas_label", "")).strip()
        if (vol == "1" and page < 19) or (vol == "2" and page < 8):
            continue
        for col_obj in rec.get("columns", []):
            col = int(col_obj.get("column", 1))
            prev_ended = False
            for lno, raw in enumerate(col_obj.get("lines", []), 1):
                s = _clean(raw)
                if not s or re.fullmatch(r"[\d\s.\-–—|]+", s):
                    continue
                # Skip top-of-column running headers (e.g. `182 ᾿Αμφιπεριίσταμαι` or `᾿Αμφίπταμαι`).
                if lno <= 2 and "," not in s and "(" not in s:
                    continue
                m = _PAPE_HEAD_RE.match(s)
                if m:
                    raw_head = m.group(1).strip("-")
                    rest = m.group(2).strip()
                    norm = _normalize_pape_greek(raw_head)
                    greek_letters = re.findall(r"[\u0370-\u03FF\u1F00-\u1FFF]", norm)
                    has_de = len(re.findall(r"[A-Za-zÄÖÜäöüßſ]", rest)) >= 3
                    is_hyphenated = "-" in raw_head
                    has_gram = bool(_PAPE_GRAM_START.match(rest))
                    has_accent = _has_greek_diacritic(norm)
                    starts_citation = bool(_PAPE_AUTHOR_START.match(rest)) and not has_gram
                    looks_headword = (
                        len(greek_letters) >= 2
                        and norm.lower() not in _PAPE_GREEK_STOPWORDS
                        and (has_de or has_gram)
                        and not starts_citation
                        and (has_accent or is_hyphenated or has_gram)
                        and (prev_ended or is_hyphenated or has_gram)
                    )
                    if looks_headword:
                        sep = " (" if f"{m.group(1)} (" in s or f"{m.group(1)}(" in s else ", "
                        current = {
                            "id": f"pape-v{vol}-p{page}-c{col}-l{lno}",
                            "volume": f"{vol} (scan {canvas_label})" if canvas_label else vol,
                            "page": page,
                            "column": col,
                            "line": lno,
                            "headword": norm,
                            "printed_headword": raw_head,
                            "parts": [f"{raw_head}{sep}{rest}"],
                        }
                        entries.append(current)
                        prev_ended = s.endswith((".", ")", "!", "?", ";"))
                        continue
                if current is not None and len(current["parts"]) < 45:
                    current["parts"].append(s)
                prev_ended = s.endswith((".", ")", "!", "?", ";"))

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts")).replace("ſ", "s")
        if len(body) < 10 or len(re.findall(r"[A-Za-zÄÖÜäöüß]", body)) < 4:
            continue
        lead = body[:90]
        hw_plain = re.sub(r"[\u0300-\u036f]", "", unicodedata.normalize("NFD", e["headword"])).lower()
        if re.search(r",\s*(?:ὁ|ἡ|τό|οἱ|αἱ|τά|ἢ|οὗ|6)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(
            r",\s*(?:ή,\s*όν|ά,\s*όν|α,\s*ον|ος,\s*ον|εια,\s*υ|ης,\s*ες|ές|ἐς|ον|Adv\.)",
            lead,
        ):
            e["pos"] = "adj"
        elif re.search(r"\b(?:Adv\.|adv\.)\b", lead) or hw_plain.endswith(("ως", "δην", "δον")):
            e["pos"] = "adv"
        elif hw_plain.endswith(("ω", "μαι", "μι")):
            e["pos"] = "verb"
        e["body"] = body
        e["senses"] = _extract_pape_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_BRET_HEAD_RE = re.compile(
    r"^(?:[;:,.\"'«»*“”’᾿᾽|\]\[()\-\s]{1,5})?"
    r"([\u0370-\u03FF\u1F00-\u1FFF][\u0370-\u03FF\u1F00-\u1FFF]{1,32})"
    r"\s*(?:[,.\u00bb»]\s*|\()(.{3,})$"
)
_BRET_GRAM_OR_ETYM = re.compile(
    r"^(?:οῦ|οὔ|οὐ|ῆς|ἧς|ης|εως|εος|ος|ου|ον|α|η|ι|ιδος|ατος|ή|όν|ός|ό|ὁ|ἡ|τό|τὸ|"
    r"a\s|ab\s|ex\s|e\s|pro\s|f\.\s|fut\.|perf\.|aor\.|cognatum|nom\.|nomen|in\s|vide|vid\.|"
    r"ov,|oU,|we,|qc,|«oc,|5,|3,|\$)"
)


def parse_bretschneider_1840_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 15:
            continue
        if lno <= 2 and "," not in s and "(" not in s and len(s) <= 28:
            continue
        m = _BRET_HEAD_RE.match(s)
        if m:
            raw_head = m.group(1).strip()
            rest = m.group(2).strip()
            norm_raw = _normalize_pape_greek(raw_head)
            norm_lower = norm_raw.lower()
            if norm_lower.endswith("σ"):
                norm_lower = norm_lower[:-1] + "ς"
            greek_letters = re.findall(r"[\u0370-\u03FF\u1F00-\u1FFF]", norm_lower)
            has_lat = len(re.findall(r"[A-Za-z]", rest)) >= 4
            starts_upper_or_gram = norm_raw[0].isupper() or bool(_BRET_GRAM_OR_ETYM.match(rest))
            if (
                len(greek_letters) >= 2
                and norm_lower not in _PAPE_GREEK_STOPWORDS
                and has_lat
                and starts_upper_or_gram
            ):
                sep = " (" if f"{m.group(1)} (" in s or f"{m.group(1)}(" in s else ", "
                current = {
                    "id": f"bret-1840-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": norm_lower,
                    "printed_headword": norm_raw,
                    "parts": [f"{norm_raw}{sep}{rest}"],
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 50:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        lead = body[:90]
        hw_plain = re.sub(r"[\u0300-\u036f]", "", unicodedata.normalize("NFD", e["headword"])).lower()
        if re.search(r",\s*(?:ὁ|ἡ|τό|τὸ|οῦ|οὔ|ῆς|ἧς|εως|εος|5|3)(?=\s|,|\.|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r",\s*(?:ου,\s*ὁ,\s*ἡ|η,\s*ον|α,\s*ον|ον|ov)(?=\s|,|\.|;|$)", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.|Adv\.)\b", lead) or hw_plain.endswith(("ως", "δην", "δον")):
            e["pos"] = "adv"
        elif hw_plain.endswith(("ω", "μαι", "μι")):
            e["pos"] = "verb"
        e["body"] = body
        e["senses"] = _extract_pape_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_STEINGASS_FA_HEAD_RE = re.compile(
    r"^(?:(?:[APTHSG]{1,2}|[0-9۰-۹٠-٩a-z_•\-|«»\"'.:,;]{1,3})\s+)*"
    r"([\u0621-\u064A\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC]"
    r"[\u0621-\u065F\u0670\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC\u200C]*"
    r"(?:\s+[\u0621-\u064A\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC]"
    r"[\u0621-\u065F\u0670\u0671\u067E\u0686\u0698\u06A9\u06AF\u06CC\u200C]*){0,2})"
    r"\s+([A-Za-zÀ-ÿāīūéíóúâîûäëïöü\-’'`]{2,32}(?:\s+[a-zÀ-ÿāīū\-’'`]{2,20})?)"
    r"(\s*[,(].{2,})$"
)


def parse_steingass_1892_fa_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 11:
            continue
        if lno <= 2 and len(s) <= 22:
            continue
        norm: str | None = None
        printed: str | None = None
        romanized = ""
        m = _STEINGASS_FA_HEAD_RE.match(s)
        if m:
            printed = m.group(1).strip()
            norm = _normalize_persian(printed)
            romanized = m.group(2).strip(" ,.;:()")
        else:
            picked = _pick_edge_persian_headword(s)
            if picked is not None and len(re.findall(r"[A-Za-z]", s)) >= 5:
                norm, printed = picked
        if (
            norm is not None
            and printed is not None
            and len(norm.replace(" ", "").replace("\u200c", "")) >= 2
            and norm not in _PERSIAN_ARABIC_STOP
            and len(re.findall(r"[A-Za-z]", s)) >= 5
        ):
            current = {
                "id": f"steingass-fa-p{page}-c{col}-l{lno}",
                "page": page,
                "column": col,
                "line": lno,
                "headword": norm,
                "printed_headword": printed,
                "romanized": romanized if len(re.findall(r"[A-Za-z]", romanized)) >= 2 else "",
                "parts": [s],
            }
            entries.append(current)
            continue
        if current is not None and len(current["parts"]) < 30:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-z]", body)) < 5:
            continue
        lead = body[:100].lower()
        if re.search(r"(?:,\s*to\s+[a-z]|\bv\.?n\.|\binf\.|\bpart\.)", lead) or e["headword"].endswith(("دن", "تن")):
            e["pos"] = "verb"
        elif re.search(r"\b(?:adj\.|adjective)\b", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.|adverb)\b", lead):
            e["pos"] = "adv"
        elif re.search(r"\b(?:prep\.|preposition)\b", lead):
            e["pos"] = "prep"
        elif re.search(r"\b(?:s\.|subst\.|noun|pl\.)\b", lead):
            e["pos"] = "noun"
        if not e.get("romanized"):
            e.pop("romanized", None)
        e["body"] = body
        e["senses"] = _extract_pape_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_STEINGASS_EN_AR_HEAD_RE = re.compile(
    r"^([A-Z][A-Za-z\-]{1,28})"
    r",\s*"
    r"(v\.?\s*[an]?\.?|va\.|vn\.|s\.|8\.|2\.|a\.|adj\.|ad\.|adv\.|prep\.|pr\.|conj\.|interj\.|pron\.|pl\.)"
    r"\s*(.{3,})$"
)
_STEINGASS_EN_POS_MAP = {
    "v": "verb",
    "va": "verb",
    "vn": "verb",
    "2": "verb",
    "s": "noun",
    "8": "noun",
    "pl": "noun",
    "a": "adj",
    "adj": "adj",
    "ad": "adv",
    "adv": "adv",
    "prep": "prep",
    "pr": "prep",
    "conj": "conj",
    "interj": "interj",
    "pron": "pron",
}


def parse_steingass_1882_en_ar_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 10:
            continue
        if lno <= 2 and len(s) <= 14:
            continue
        m = _STEINGASS_EN_AR_HEAD_RE.match(s)
        if m:
            raw_head = m.group(1).strip("-")
            pos_raw = m.group(2).strip()
            rest = m.group(3).strip()
            if len(raw_head) >= 2 and raw_head.isascii():
                pos_key = re.sub(r"[^a-z0-9]", "", pos_raw.lower())
                if pos_key.startswith("v") and pos_key not in _STEINGASS_EN_POS_MAP:
                    pos_key = "v"
                pos = _STEINGASS_EN_POS_MAP.get(pos_key, "")
                current = {
                    "id": f"steingass-en-ar-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": raw_head.lower(),
                    "printed_headword": raw_head,
                    "pos": pos,
                    "parts": [f"{pos_raw} {rest}".strip()],
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 40:
            current["parts"].append(s)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 6 or len(re.findall(r"[A-Za-z\u0621-\u064A]", body)) < 4:
            continue
        if not e.get("pos"):
            e.pop("pos", None)
        e["body"] = body
        e["senses"] = _extract_pape_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


_FR_SENSE_SPLIT_RE = re.compile(
    r"\s*\|\|\s*|\s+\|\s+|\s+(?=[1-9]\s*[°º]\s)"
)


def _extract_french_senses(body: str) -> list[dict]:
    chunks = [c.strip(" ;,|") for c in _FR_SENSE_SPLIT_RE.split(body) if c.strip(" ;,|")]
    if len(chunks) <= 1 and ";" in body:
        chunks = [c.strip(" ;,|") for c in body.split(";") if len(c.strip(" ;,|")) >= 4]
    if not chunks:
        return [{"n": "1", "text": body}]
    out: list[dict] = []
    for i, ch in enumerate(chunks[:12], 1):
        if len(ch) < 3:
            continue
        m_num = re.match(r"^([1-9])\s*[°º]\s*(.*)$", ch)
        if m_num and len(m_num.group(2).strip()) >= 3:
            out.append({"n": m_num.group(1), "text": m_num.group(2).strip()})
        else:
            out.append({"n": str(len(out) + 1), "text": ch})
    return out or [{"n": "1", "text": body}]


_ALEXANDRE_HEAD_RE = re.compile(
    r"^(?:[*†+#;:,.\"'«»“”’᾿᾽|¦\[\]()\-\s]{1,6})?"
    r"(?:(?:ὁ|ἡ|τὸ|τό)\s+)?"
    r"([\u0370-\u03FF\u1F00-\u1FFF][\u0370-\u03FF\u1F00-\u1FFF\-]{1,34})"
    r"\s*(?:[,.\u00bb»]\s*|\()(.{3,})$"
)
_ALEXANDRE_GRAM_RE = re.compile(
    r"^(?:οῦ|οὔ|οὐ|ῆς|ἧς|ης|ας|ᾶς|εως|εος|ος|ου|ον|α|η|ι|ιδος|ατος|ή|όν|ός|ό|ὁ|ἡ|τό|τὸ|"
    r"\(ὁ\)|\(ἡ\)|\(τὸ\)|\(τό\)|f\.|fut\.|aor\.|p\.|pf\.|adv\.|prép\.|conj\.|interj\.|Poët\.|"
    r"Voy\.|V\.|c\.|p\.|ov,|05,|α,|η,)"
)


def parse_alexandre_1861_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for page, col, lno, s in _iter_column_lines(pages):
        if page < 15:
            continue
        if lno <= 3 and "," not in s and "(" not in s and len(s) <= 22:
            continue
        s_clean = re.sub(r"^[|¦•·]+\s*", "", s).strip()
        if not s_clean:
            continue
        m = _ALEXANDRE_HEAD_RE.match(s_clean)
        if m:
            raw_head = m.group(1).strip("-")
            rest = m.group(2).strip()
            norm_raw = _normalize_pape_greek(raw_head)
            norm_lower = norm_raw.replace("-", "").lower()
            if norm_lower.endswith("σ"):
                norm_lower = norm_lower[:-1] + "ς"
            greek_letters = re.findall(r"[\u0370-\u03FF\u1F00-\u1FFF]", norm_lower)
            has_fr = len(re.findall(r"[A-Za-zÀ-ÿ]", rest)) >= 3
            starts_upper_or_gram = (
                bool(norm_raw) and norm_raw[0].isupper()
            ) or bool(_ALEXANDRE_GRAM_RE.match(rest))
            if (
                len(greek_letters) >= 2
                and norm_lower not in _PAPE_GREEK_STOPWORDS
                and has_fr
                and starts_upper_or_gram
            ):
                sep = " (" if f"{m.group(1)} (" in s_clean or f"{m.group(1)}(" in s_clean else ", "
                current = {
                    "id": f"alex-1861-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": norm_lower,
                    "printed_headword": norm_raw,
                    "parts": [f"{norm_raw}{sep}{rest}"],
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 55:
            current["parts"].append(s_clean)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-zÀ-ÿ]", body)) < 4:
            continue
        lead = body[:100]
        hw_plain = re.sub(r"[\u0300-\u036f]", "", unicodedata.normalize("NFD", e["headword"])).lower()
        if re.search(r"\((?:ὁ|ἡ|τὸ|τό|À)\)", lead):
            e["pos"] = "noun"
        elif re.search(r",\s*(?:ος,\s*ον|α,\s*ον|η,\s*ον|ης,\s*ες|05,\s*ον|α,\s*av)", lead):
            e["pos"] = "adj"
        elif re.search(r"\b(?:adv\.|Adv\.)\b", lead) or hw_plain.endswith(("ως", "δην", "δον")):
            e["pos"] = "adv"
        elif re.search(r"\bprép\.", lead, re.I):
            e["pos"] = "prep"
        elif re.search(r"\bconj\.", lead, re.I):
            e["pos"] = "conj"
        elif re.search(r"\bf\.\s|\baor\.\s", lead) or hw_plain.endswith(("ω", "μαι", "μι")):
            e["pos"] = "verb"
        e["body"] = body
        e["senses"] = _extract_french_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


def _normalize_quicherat_latin(raw: str) -> str:
    s = raw.strip().replace("æ", "ae").replace("Æ", "Ae").replace("œ", "oe").replace("Œ", "Oe")
    s = unicodedata.normalize("NFD", s)
    s = "".join(ch for ch in s if unicodedata.category(ch) != "Mn")
    s = re.sub(r"[^A-Za-z\-]", "", s).lower().strip("-")
    return s


_QUICHERAT_RUNHEAD_RE = re.compile(r"^[A-ZÆŒ]{2,5}(?:\s+\d{1,4})?$")
_QUICHERAT_HEAD_RE = re.compile(
    r"^(?:[*†+•·.\-\"'|¦\s]{0,6})?(?:([1-9])\.\s+)?"
    r"([A-Za-zæœÆŒÀ-ÿ][A-Za-zæœÆŒÀ-ÿ\-]{1,34})"
    r"(?:,\s+|\.\s+(?=(?:Voy\.|V\.)\s*))(.{3,})$"
)
_QUICHERAT_GRAM_RE = re.compile(
    r"^(?:[æaeious14?]{1,2},|is,|es,|us,|um,|a,|e,|i,|ii,|inis,|atis,|onis,|idis,|oris,|eris,|"
    r"arum,|orum,|ium,|ium\b|m\.|f\.|n\.|pl\.|adj\.|adv\.|tr\.|intr\.|dép\.|pass\.|prép\.|conj\.|"
    r"interj\.|pron\.|indécl\.|Voy\.|V\.|anci|gén\.|dat\.|abl\.|acc\.|p\.|part\.|comp\.|sup\.|"
    r"éra,|érum,|ära,|ôrum,|ärum,|dtis,|ätis,|ônis,|18,|4,|1,|et\s|ou\s|\()"
)
_QUICHERAT_NON_HEAD_UPPER = frozenset(
    {
        "CIC", "PLIN", "LIV", "VIRG", "OV", "TAC", "PLAUT", "SEN", "HOR", "VARR",
        "TER", "GLOSS", "STAT", "JUV", "MART", "LUC", "LUCR", "CAES", "SALL",
        "QUINT", "SUET", "VAL", "PROP", "TIB", "CAT", "CATULL", "PERS", "SIL",
        "SOLIN", "JUST", "VELL", "NEP", "GELL", "MACROB", "APUL", "ARN", "AUG",
        "TERT", "HIER", "LACT", "ISID", "SERV", "FEST", "NON", "DIG", "COD",
        "PETR", "COL", "CELS", "VITR", "FRONT", "FLOR", "EUTROP", "CURT", "CLAUD",
        "AUS", "PRUD", "SID", "BOETH", "CASS", "AMMIAN", "HIST", "VOP", "LAMPR",
        "LAT", "GR", "POET", "VOY",
    }
)


def parse_quicherat_1892_ocr(pages: list[dict]) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    multi_page = len(pages) > 25
    for page, col, lno, s in _iter_column_lines(pages):
        if multi_page and page < 18:
            continue
        s_clean = re.sub(r"^[|¦]+\s*", "", s).strip()
        if not s_clean:
            continue
        if _QUICHERAT_RUNHEAD_RE.match(s_clean) or re.fullmatch(r"\d{1,4}", s_clean):
            continue
        m = _QUICHERAT_HEAD_RE.match(s_clean)
        if m:
            hom_num = m.group(1) or ""
            raw_head = m.group(2).strip("-")
            rest = m.group(3).strip()
            norm = _normalize_quicherat_latin(raw_head)
            if (
                len(norm) >= 2
                and norm.upper() not in _QUICHERAT_NON_HEAD_UPPER
                and not raw_head.isupper()
                and _QUICHERAT_GRAM_RE.match(rest)
            ):
                printed = f"{hom_num}. {raw_head}" if hom_num else raw_head
                sep = ". " if f"{raw_head}. " in s_clean[: len(raw_head) + 10] else ", "
                current = {
                    "id": f"quich-1892-p{page}-c{col}-l{lno}",
                    "page": page,
                    "column": col,
                    "line": lno,
                    "headword": norm,
                    "printed_headword": printed,
                    "parts": [f"{printed}{sep}{rest}"],
                }
                entries.append(current)
                continue
        if current is not None and len(current["parts"]) < 60:
            current["parts"].append(s_clean)

    out: list[dict] = []
    for e in entries:
        body = _join_lines(e.pop("parts"))
        if len(body) < 10 or len(re.findall(r"[A-Za-zÀ-ÿ]", body)) < 5:
            continue
        lead = body[:90]
        if re.search(r"(?:^|[\s,])(?:tr\.|intr\.|dép\.|v\.)(?=\s|,|;|$)", lead) or re.search(
            r",\s*(?:āre|are|ēre|ere|īre|ire|āvi|avi|ui|si)(?=\s|,|;|$)", lead
        ):
            e["pos"] = "verb"
        elif re.search(r"(?:^|[\s,])(?:m\.|f\.|n\.|m\.\s*pl\.|f\.\s*pl\.|n\.\s*pl\.)(?=\s|,|;|$)", lead):
            e["pos"] = "noun"
        elif re.search(r"(?:^|[\s,])adj\.|,\s*(?:a,\s*um|is,\s*e|e,|éra,\s*érum|era,\s*erum)", lead):
            e["pos"] = "adj"
        elif re.search(r"(?:^|[\s,])adv\.(?=\s|,|;|$)", lead):
            e["pos"] = "adv"
        elif re.search(r"(?:^|[\s,])prép\.(?=\s|,|;|$)", lead):
            e["pos"] = "prep"
        elif re.search(r"(?:^|[\s,])conj\.(?=\s|,|;|$)", lead):
            e["pos"] = "conj"
        elif re.search(r"(?:^|[\s,])interj\.(?=\s|,|;|$)", lead):
            e["pos"] = "interj"
        elif re.search(r"(?:^|[\s,])pron\.(?=\s|,|;|$)", lead):
            e["pos"] = "pron"
        e["body"] = body
        e["senses"] = _extract_french_senses(body)
        e["status"] = "needs_review"
        out.append(e)
    return out


OCR_PARSERS = {
    "sen-1841": parse_sen_1841_ocr,
    "barb-1886": parse_barb_1886_ocr,
    "wahrmund-1870": parse_wahrmund_1870_ocr,
    "freytag-1837": parse_freytag_1837_ocr,
    "wahrmund-1887-ar": parse_wahrmund_1887_ar_ocr,
    "zenker-1866": parse_zenker_1866_ocr,
    "vullers-1855": parse_vullers_1855_ocr,
    "vullers-1864-vol2": parse_vullers_1864_vol2_ocr,
    "pape-1864": parse_pape_1864_ocr,
    "bretschneider-1840": parse_bretschneider_1840_ocr,
    "steingass-1892-fa": parse_steingass_1892_fa_ocr,
    "steingass-1882-en-ar": parse_steingass_1882_en_ar_ocr,
    "alexandre-1861": parse_alexandre_1861_ocr,
    "quicherat-1892": parse_quicherat_1892_ocr,
}


def load_pages_jsonl(path: Path) -> list[dict]:
    if path.name.endswith(".txt") or path.name.endswith(".txt.gz"):
        opener = gzip.open if path.suffix == ".gz" else open
        with opener(path, "rt", encoding="utf-8", errors="replace") as f:
            raw = f.read()
        chunks = raw.split("\f") if "\f" in raw else [raw]
        pages: list[dict] = []
        for idx, chunk in enumerate(chunks, 1):
            lines = [ln for ln in chunk.splitlines() if ln.strip()]
            if lines:
                pages.append({"page": idx, "columns": [{"column": 1, "lines": lines}]})
        return pages
    opener = gzip.open if path.suffix == ".gz" else open
    pages = []
    with opener(path, "rt", encoding="utf-8") as f:
        for line in f:
            s = line.strip()
            if s:
                pages.append(json.loads(s))
    pages.sort(key=lambda r: (int(r.get("volume_order", 1)), int(r["page"])))
    return pages


def write_ocr_tei(
    spec: OcrLexiconSpec,
    entries: list[dict],
    outdir: Path,
    *,
    source_sha256: str,
) -> tuple[Path, Path]:
    outdir.mkdir(parents=True, exist_ok=True)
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
        tf.write(escape(f"{spec.credit} Source OCR JSONL SHA-256: {source_sha256}."))
        tf.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for e in entries:
            printed = e.get("printed_headword", e["headword"])
            label_attr = printed if printed != e["headword"] else e["id"]
            vol_prefix = f"vol. {e['volume']} " if e.get("volume") else ""
            note = (
                f"{spec.kind} ({spec.item_id}), {vol_prefix}p. {e['page']} col. {e['column']} line {e['line']}, "
                f"printed headword {printed}, needs_review"
            )
            variant_orth = (
                f'<orth type="printed" xml:lang="{escape(spec.lang)}">{escape(printed)}</orth>'
                if printed != e["headword"] and spec.lang in ("fa", "ar", "syc", "grc", "la")
                else ""
            )
            romanized = e.get("romanized", "")
            roman_orth = (
                f'<orth type="romanized" xml:lang="{escape(spec.lang)}-Latn">{escape(romanized)}</orth>'
                if romanized and romanized != e["headword"]
                else ""
            )
            gram_xml = f"<gramGrp><pos>{escape(e['pos'])}</pos></gramGrp>" if e.get("pos") else ""
            senses = e.get("senses") or [{"n": "1", "text": e["body"]}]
            senses_xml = "".join(
                f'<sense n="{escape(s.get("n") or str(i))}"><def>{escape(s["text"])}</def></sense>'
                for i, s in enumerate(senses, 1)
            )
            tf.write(
                f'<entry xml:id="{escape(e["id"])}" n="{escape(label_attr)}">'
                f'<form><orth xml:lang="{escape(spec.lang)}">{escape(e["headword"])}</orth>{variant_orth}{roman_orth}</form>'
                f"{gram_xml}{senses_xml}"
                f'<note type="review">needs_review</note>'
                f"<note>{escape(note)}</note>"
                "</entry>\n"
            )
        tf.write("</body></text></TEI>\n")
    return jsonl_path, tei_path


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("kind", choices=sorted(OCR_PARSERS.keys()))
    ap.add_argument("pages_jsonl", type=Path, help="Merged page OCR JSONL, JSONL.gz, or DjVu .txt")
    ap.add_argument("outdir", type=Path)
    args = ap.parse_args()

    spec = OCR_SPECS[args.kind]
    raw_bytes = args.pages_jsonl.read_bytes()
    src_sha = hashlib.sha256(raw_bytes).hexdigest()
    pages = load_pages_jsonl(args.pages_jsonl)
    entries = OCR_PARSERS[args.kind](pages)
    jsonl_path, tei_path = write_ocr_tei(spec, entries, args.outdir, source_sha256=src_sha)
    tei_bytes = tei_path.read_bytes()
    summary = {
        "kind": args.kind,
        "pack_id": spec.pack_id,
        "item_id": spec.item_id,
        "licence": spec.licence,
        "ocr_pages": len(pages),
        "ocr_jsonl_sha256": src_sha,
        "entries": len(entries),
        "multi_sense_entries": sum(1 for e in entries if len(e.get("senses") or []) >= 2),
        "entries_with_pos": sum(1 for e in entries if e.get("pos")),
        "tei_bytes": len(tei_bytes),
        "tei_sha256": hashlib.sha256(tei_bytes).hexdigest(),
        "jsonl": str(jsonl_path),
        "tei": str(tei_path),
    }
    (args.outdir / "metadata.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(summary, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
