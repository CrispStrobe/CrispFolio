#!/usr/bin/env python3
"""Build Tier A TEI P5 candidate dictionaries from pinned public-domain / CC0
Internet Archive OCR witnesses:

- ``forcellini-devit-ocr`` — Complete 5-volume A–Z Forcellini–De-Vit *Lexicon
  Totius Latinitatis* (1864–1875), all 5 volumes Public Domain Mark 1.0 (PDM 1.0).
- ``payne-smith-1903-ocr`` — J. Payne Smith, *A Compendious Syriac Dictionary*
  (Oxford 1903), Public Domain.
- ``steingass-1892-ocr``   — F. J. Steingass, *A Comprehensive Persian-English
  Dictionary* (London 1892 / 1977 facs.), CC0 1.0 Universal (romanized headwords).

Every source file is verified against its pinned byte length and SHA-256 before
extraction. Every emitted entry is explicitly marked ``needs_review`` and keeps
its exact Internet Archive item identifier and 1-based OCR line number.

Usage:
    python3 tool/tier_a_classical_packs.py [--input-dir DIR] [--output-dir DIR] [--only ID ...]
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import sys
import urllib.parse
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tool"))

import classical_lexica_tei as clt  # noqa: E402

LEXICA: dict[str, dict] = {
    "forcellini-devit-ocr": {
        "id": "forcellini-devit-ocr",
        "title": "Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, needs review)",
        "author": "Egidio Forcellini; Vincenzo De-Vit",
        "edition": "Prato 1864–1875 (5 vols., A–Z) · IA PDM 1.0 OCR",
        "language": "la",
        "licence": "LicenseRef-Public-Domain",
        "source": "https://archive.org/details/forcellini2",
        "attribution": (
            "Egidio Forcellini, Totius Latinitatis Lexicon, ed. Vincenzo De-Vit "
            "(Prato: Typis Aldinianis, 1858–1875; 5 vols. I–IVb, A–Z). Internet Archive "
            "items forcellini2, forcellini3, forcellini4, 5forcellini, and forcellini6, "
            "all Public Domain Mark 1.0 (PDM 1.0). Heuristic candidate extraction from raw "
            "IA DjVu OCR by CrispFolio, marked needs_review."
        ),
        "notes": [
            "Tier A public-domain 5-volume Forcellini–De-Vit Lexicon Totius Latinitatis (A–Z), sourced exclusively from institutional Internet Archive PDM 1.0 scans.",
            "Heuristic candidate extraction from unproofread IA DjVu OCR; every entry is marked needs_review and retains its exact volume ID and 1-based OCR line number.",
            "Generated TEI, compressed candidate JSONL, and per-volume SHA-256 provenance metadata are mirrored under lexicons/a/forcellini-devit-ocr/.",
        ],
        "parser": "forcellini",
        "volumes": [
            {
                "label": "vol1-a-c",
                "range": "A–C",
                "item_id": "forcellini2",
                "remote_name": "2 Forcellini_djvu.txt",
                "local_name": "forcellini_vol1_a-c.txt",
                "bytes": 12545831,
                "sha256": "ff2ad349b8f9acb4a54f05d92fd727449a28e005ea228d912eb480bd1ff446ea",
                "licence": "PDM-1.0",
            },
            {
                "label": "vol2-d-k",
                "range": "D–K",
                "item_id": "forcellini3",
                "remote_name": "3 Forcellini_djvu.txt",
                "local_name": "forcellini_vol2_d-k.txt",
                "bytes": 12748374,
                "sha256": "44058fe7ed0284da28bb64bcc40a8b93c3884ab29115b8d4008e5d138d0b706d",
                "licence": "PDM-1.0",
            },
            {
                "label": "vol3-l-q",
                "range": "L–Q",
                "item_id": "forcellini4",
                "remote_name": "4 Forcellini_djvu.txt",
                "local_name": "forcellini_vol3_l-q.txt",
                "bytes": 12736010,
                "sha256": "8720aa0c552dab5f061d54c1a1a158e83d77b4220190ecc0da676bb5dd86ccfd",
                "licence": "PDM-1.0",
            },
            {
                "label": "vol4a-r-s",
                "range": "R–S",
                "item_id": "5forcellini",
                "remote_name": "5 Forcellini_djvu.txt",
                "local_name": "forcellini_vol4a_r-s.txt",
                "bytes": 7790470,
                "sha256": "97d6102be7bc7ed0fe75d30e5958f61becb1947adf7f162389d27bbdb5081bc8",
                "licence": "PDM-1.0",
            },
            {
                "label": "vol4b-t-z",
                "range": "T–Z",
                "item_id": "forcellini6",
                "remote_name": "6 Forcellini_djvu.txt",
                "local_name": "forcellini_vol4b_t-z.txt",
                "bytes": 4892717,
                "sha256": "3a5f9ebbc1689e1408892b2eb96197980b3c600f62af6ca30e68457047f03fbd",
                "licence": "PDM-1.0",
            },
        ],
    },
    "payne-smith-1903-ocr": {
        "id": "payne-smith-1903-ocr",
        "title": "Payne Smith Compendious Syriac Dictionary · 1903 (OCR, needs review)",
        "author": "J. Payne Smith (Mrs. Margoliouth); R. Payne Smith",
        "edition": "Oxford 1903 · IA Public Domain OCR (Unicode Syriac + English)",
        "language": "syc",
        "licence": "LicenseRef-Public-Domain",
        "source": "https://archive.org/details/ACompendiousSyriacDictionary",
        "attribution": (
            "J. Payne Smith (Mrs. Margoliouth), A Compendious Syriac Dictionary founded upon "
            "the Thesaurus Syriacus of R. Payne Smith (Oxford: Clarendon Press, 1903). "
            "Internet Archive item ACompendiousSyriacDictionary (Public Domain). Heuristic "
            "candidate extraction from IA DjVu OCR by CrispFolio, marked needs_review."
        ),
        "notes": [
            "Tier A public-domain Oxford 1903 Compendious Syriac Dictionary, independent of ND-restricted Internet Archive uploads and Wellcome InC scans.",
            "Heuristic candidate extraction from unproofread IA DjVu OCR preserving Unicode Syriac headwords and English definitions; every entry is marked needs_review with its exact 1-based OCR line number.",
            "Generated TEI, compressed candidate JSONL, and SHA-256 provenance metadata are mirrored under lexicons/a/payne-smith-1903-ocr/.",
        ],
        "parser": "payne-smith",
        "volumes": [
            {
                "label": "vol1",
                "range": "ܐ–ܬ",
                "item_id": "ACompendiousSyriacDictionary",
                "remote_name": "ACompendiousSyriacDictionary_djvu.txt",
                "local_name": "payne_smith_1903.txt",
                "bytes": 2880892,
                "sha256": "2a0118195364d69cfd7ac45e5e534d41ef9a18cd7e757b623ea3e0e28c5d0204",
                "licence": "LicenseRef-Public-Domain",
            },
        ],
    },
    "steingass-1892-ocr": {
        "id": "steingass-1892-ocr",
        "title": "Steingass Comprehensive Persian–English Dictionary · 1892 (romanized OCR, needs review)",
        "author": "Francis Joseph Steingass",
        "edition": "London 1892 (1977 facs.) · IA CC0 1.0 OCR, romanized headwords",
        "language": "fa",
        "licence": "CC0-1.0",
        "source": "https://archive.org/details/EkdF_persian-english-dictionary-f.-steingass",
        "attribution": (
            "Francis Joseph Steingass, A Comprehensive Persian-English Dictionary (London: "
            "W. H. Allen, 1892; 1977 unmodified photomechanical facsimile). Internet Archive "
            "item EkdF_persian-english-dictionary-f.-steingass, CC0 1.0 Universal (independent "
            "of the CC BY-NC-ND 2.0 DSAL digital edition). Heuristic romanized headword "
            "candidate extraction from IA DjVu OCR by CrispFolio, marked needs_review."
        ),
        "notes": [
            "Tier A CC0 1.0 scan of Steingass 1892, completely independent of the excluded CC BY-NC-ND 2.0 DSAL University of Chicago digital edition.",
            "Heuristic candidate extraction from unproofread IA DjVu OCR indexing Steingass's romanized transliteration headwords; Persian-script headwords are absent from IA DjVu OCR and require dedicated column image OCR. Every entry is marked needs_review with its exact 1-based OCR line number.",
            "Generated TEI, compressed candidate JSONL, and SHA-256 provenance metadata are mirrored under lexicons/a/steingass-1892-ocr/.",
        ],
        "parser": "steingass-fa",
        "volumes": [
            {
                "label": "vol1",
                "range": "ا–ی (romanized)",
                "item_id": "EkdF_persian-english-dictionary-f.-steingass",
                "remote_name": "Persian English Dictionary - F. Steingass_djvu.txt",
                "local_name": "steingass_1892.txt",
                "bytes": 7200760,
                "sha256": "7442cdb767ce01d912a30995b37e83e13e0550fe171146efb593d37c360ebcd4",
                "licence": "CC0-1.0",
            },
        ],
    },
}


def fetch_volume(vol: dict, input_dir: Path) -> Path:
    input_dir.mkdir(parents=True, exist_ok=True)
    dest = input_dir / vol["local_name"]
    if not dest.exists():
        url = (
            f"https://archive.org/download/{vol['item_id']}/"
            f"{urllib.parse.quote(vol['remote_name'])}"
        )
        req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-TierA/1.0"})
        with urllib.request.urlopen(req, timeout=240) as resp:
            dest.write_bytes(resp.read())
    raw = dest.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if len(raw) != vol["bytes"] or digest != vol["sha256"]:
        raise SystemExit(
            f"SHA-256/byte mismatch for {vol['item_id']} ({vol['local_name']}): "
            f"got {len(raw)} B / {digest}, expected {vol['bytes']} B / {vol['sha256']}"
        )
    return dest


def build_lexicon(spec: dict, input_dir: Path, output_dir: Path) -> dict:
    parser = clt.PARSERS[spec["parser"]]
    all_entries: list[dict] = []
    volume_stats: list[dict] = []

    for vol in spec["volumes"]:
        path = fetch_volume(vol, input_dir)
        text = path.read_text(encoding="utf-8", errors="replace")
        entries = parser(text)
        for e in entries:
            e["volume"] = vol["label"]
            e["item_id"] = vol["item_id"]
            e["id"] = f"{spec['id']}-{vol['label']}-{e['line']}"
            all_entries.append(e)
        volume_stats.append({
            "label": vol["label"],
            "range": vol["range"],
            "item_id": vol["item_id"],
            "remote_name": vol["remote_name"],
            "bytes": vol["bytes"],
            "sha256": vol["sha256"],
            "licence": vol["licence"],
            "entries": len(entries),
        })

    lex_dir = output_dir / spec["id"]
    lex_dir.mkdir(parents=True, exist_ok=True)
    jsonl_gz_path = lex_dir / f"{spec['id']}-candidates.jsonl.gz"
    tei_path = lex_dir / f"{spec['id']}.xml"

    jsonl_bytes = "".join(
        json.dumps(e, ensure_ascii=False) + "\n" for e in all_entries
    ).encode("utf-8")
    with gzip.GzipFile(filename="", mode="wb", fileobj=jsonl_gz_path.open("wb"), compresslevel=9, mtime=0) as gz:
        gz.write(jsonl_bytes)

    with tei_path.open("w", encoding="utf-8") as tf:
        tf.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        tf.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        tf.write("<teiHeader><fileDesc><titleStmt>")
        tf.write(f"<title>{escape(spec['title'])}</title>")
        tf.write(f"<author>{escape(spec['author'])}</author>")
        tf.write("</titleStmt><publicationStmt><availability><p>")
        tf.write(escape(spec["licence"]))
        tf.write("</p></availability></publicationStmt><sourceDesc><p>")
        tf.write(escape(spec["attribution"]))
        tf.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for e in all_entries:
            note = (
                f"{spec['id']} · {e['volume']} ({e['item_id']}), OCR line {e['line']}, "
                f"printed headword {e['printed_headword']}, needs_review"
            )
            tf.write(
                f'<entry xml:id="{escape(e["id"])}" n="{escape(e["id"])}">'
                f'<form><orth xml:lang="{escape(spec["language"])}">{escape(e["headword"])}</orth></form>'
                f'<sense><def>{escape(e["body"])}</def></sense>'
                f"<note>{escape(note)}</note>"
                "</entry>\n"
            )
        tf.write("</body></text></TEI>\n")

    tei_bytes = tei_path.read_bytes()
    gz_bytes = jsonl_gz_path.read_bytes()
    meta = {
        "id": spec["id"],
        "tier": "A",
        "title": spec["title"],
        "author": spec["author"],
        "edition": spec["edition"],
        "language": spec["language"],
        "licence": spec["licence"],
        "source": spec["source"],
        "attribution": spec["attribution"],
        "notes": spec["notes"],
        "entries": len(all_entries),
        "tei_file": tei_path.name,
        "tei_bytes": len(tei_bytes),
        "tei_sha256": hashlib.sha256(tei_bytes).hexdigest(),
        "jsonl_gz_file": jsonl_gz_path.name,
        "jsonl_gz_bytes": len(gz_bytes),
        "jsonl_gz_sha256": hashlib.sha256(gz_bytes).hexdigest(),
        "volumes": volume_stats,
    }
    (lex_dir / "metadata.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"{spec['id']:28s} | {len(all_entries):6,d} entries | "
        f"{len(tei_bytes) / 1e6:5.2f} MB TEI | sha256={meta['tei_sha256'][:12]}"
    )
    return meta


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--input-dir", type=Path, default=ROOT / "build" / "tier-a-classical-raw")
    ap.add_argument("--output-dir", type=Path, default=ROOT / "build" / "tier-a-classical")
    ap.add_argument("--only", nargs="*", choices=sorted(LEXICA.keys()))
    args = ap.parse_args()

    selected = args.only or list(LEXICA.keys())
    args.output_dir.mkdir(parents=True, exist_ok=True)
    summary = [build_lexicon(LEXICA[lid], args.input_dir, args.output_dir) for lid in selected]
    (args.output_dir / "summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
