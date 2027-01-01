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
    r"([a-z][a-z\-’'āīūáíúàìùâîûäïüöéèëēō]{1,28})\s*,\s+([A-Z].*)$"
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


def parse_forcellini(text: str) -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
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
                    "id": f"forcellini-{idx}",
                    "line": idx,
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
        e["body"] = body
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_ducange(text: str) -> list[dict]:
    lines = text.splitlines()
    entries: list[dict] = []
    current: dict | None = None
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
                    "id": f"ducange-{idx}",
                    "line": idx,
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
        e["body"] = body
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_steingass_fa(text: str) -> list[dict]:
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
        e["body"] = body
        e["status"] = "needs_review"
        out.append(e)
    return out


def parse_payne_smith(text: str) -> list[dict]:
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
        e["body"] = body
        e["status"] = "needs_review"
        out.append(e)
    return out


PARSERS = {
    "forcellini": parse_forcellini,
    "ducange": parse_ducange,
    "steingass-fa": parse_steingass_fa,
    "payne-smith": parse_payne_smith,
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
            note = (
                f"{spec.kind} ({item}), OCR line {e['line']}, "
                f"printed headword {e['printed_headword']}, needs_review"
            )
            tf.write(
                f'<entry xml:id="{escape(e["id"])}" n="{escape(e["id"])}">'
                f'<form><orth xml:lang="{escape(spec.lang)}">{escape(e["headword"])}</orth></form>'
                f'<sense><def>{escape(e["body"])}</def></sense>'
                f"<note>{escape(note)}</note>"
                "</entry>\n"
            )
        tf.write("</body></text></TEI>\n")
    return jsonl_path, tei_path


def main() -> None:
    ap = argparse.ArgumentParser(description="Extract Tier A classical lexicon TEI candidates from IA OCR")
    ap.add_argument("kind", choices=sorted(PARSERS.keys()))
    ap.add_argument("input", type=Path)
    ap.add_argument("outdir", type=Path)
    ap.add_argument("--verify-sha256", default=None, help="Require exact input SHA-256")
    ap.add_argument("--item-id", default=None, help="Override Internet Archive item identifier")
    args = ap.parse_args()

    spec = PINNED_WITNESSES[args.kind]
    raw = args.input.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if args.verify_sha256 and digest != args.verify_sha256:
        raise SystemExit(f"SHA-256 mismatch for {args.kind}: got {digest}, expected {args.verify_sha256}")

    entries = PARSERS[args.kind](raw.decode("utf-8", errors="replace"))
    jsonl_path, tei_path = write_tei_and_jsonl(
        spec, entries, args.outdir, source_sha256=digest, item_id=args.item_id
    )
    tei_bytes = tei_path.read_bytes()
    summary = {
        "kind": args.kind,
        "item_id": args.item_id or spec.default_item,
        "licence": spec.default_licence,
        "input_bytes": len(raw),
        "input_sha256": digest,
        "entries": len(entries),
        "tei_bytes": len(tei_bytes),
        "tei_sha256": hashlib.sha256(tei_bytes).hexdigest(),
        "jsonl": str(jsonl_path),
        "tei": str(tei_path),
    }
    print(json.dumps(summary, ensure_ascii=False))


if __name__ == "__main__":
    main()
