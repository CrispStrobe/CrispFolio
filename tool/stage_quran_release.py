#!/usr/bin/env python3
"""Fetch, verify, stage, and optionally publish CrispFolio's two-tier Quran release
to cstr/crispfolio-sources with independent unauthenticated SHA-256 read-back.

Tier A (store_eligible=True):
  - 5 worldwide Public Domain English Quran translations (6,236 ayahs each):
    Pickthall (1930), Rodwell (1861), Yusuf Ali (1934 orig.), Palmer (1880), Sale (1734)
  - Tier A landmark early Quranic codices IIIF index (Etalab 2.0 / OGL-UK-3.0 / CC BY 3.0)

Tier B (store_eligible=False, opt-in open builds only):
  - Arabic Wikisource vocalized Quran (CC-BY-SA-4.0, 6,236 ayahs)
  - Quranic Arabic Corpus stand-off morphology & root/lemma lexicon (GPL-3.0-or-later,
    column 2 Arabic surface text stripped so zero ND Tanzil bytes are redistributed)
  - Cambridge Digital Library MS Add. 1125 IIIF metadata summary (CC-BY-NC-4.0)
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import urllib.request
from collections import defaultdict
from pathlib import Path
from typing import Any

from mirror_quran import stage_payload, verify_staged_audit, write_audit_receipt
from publish_quran import publish, readback_verify

ROOT = Path(__file__).resolve().parent.parent
SURA_LENGTHS = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135,
    112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53,
    89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12,
    12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26,
    30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
]
assert sum(SURA_LENGTHS) == 6236


def fetch_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-Quran-Release/1.0"})
    with urllib.request.urlopen(req, timeout=45) as resp:
        return resp.read()


def to_canonical_quran_json(rows: list[dict[str, Any]], label: str) -> bytes:
    """Validate all 114 suras / 6,236 verses and convert to CrispFolio quran-json."""
    by_sura: dict[int, dict[int, str]] = defaultdict(dict)
    for r in rows:
        s = int(r["chapter"])
        a = int(r["verse"])
        t = str(r["text"]).strip()
        if not t:
            raise ValueError(f"Empty verse text at {s}:{a} in {label}")
        by_sura[s][a] = t
    if len(by_sura) != 114:
        raise ValueError(f"{label}: expected 114 suras, got {len(by_sura)}")
    chapters = []
    total = 0
    for s in range(1, 115):
        expected = SURA_LENGTHS[s - 1]
        verses_map = by_sura[s]
        if len(verses_map) != expected:
            raise ValueError(f"{label} sura {s}: expected {expected} verses, got {len(verses_map)}")
        verses = [{"id": a, "text": verses_map[a]} for a in range(1, expected + 1)]
        total += len(verses)
        chapters.append({"id": s, "verses": verses})
    if total != 6236:
        raise ValueError(f"{label}: expected 6236 verses, got {total}")
    return json.dumps(chapters, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def build_decoupled_qac_standoff(raw_tsv: str) -> tuple[bytes, bytes, dict[str, int]]:
    """Strip column 2 (Arabic surface text) so zero ND Tanzil bytes remain, emitting
    pure GPL-3.0 stand-off morphology TSV.gz + frequency-ranked root lexicon JSON."""
    out_lines = [
        "# CrispFolio Stand-Off Quranic Arabic Corpus Morphology (Tier B, GNU GPL-3.0-or-later)",
        "# Upstream: Quranic Arabic Corpus v0.4 (Kais Dukes, University of Leeds) via mustafa0x/quran-morphology",
        "# Surface Arabic text (column 2) intentionally omitted to keep GPL annotations decoupled from ND base text.",
        "location\ttag\tfeatures",
    ]
    root_counts: dict[str, int] = defaultdict(int)
    root_lemmas: dict[str, set[str]] = defaultdict(set)
    root_suras: dict[str, set[int]] = defaultdict(set)
    root_samples: dict[str, list[str]] = defaultdict(list)
    verses: set[str] = set()
    words: set[str] = set()
    seg_count = 0

    for line in raw_tsv.splitlines():
        if not line.strip():
            continue
        parts = line.split("\t")
        if len(parts) != 4:
            continue
        loc, _surface, tag, feats = parts
        segs = loc.split(":")
        if len(segs) != 4:
            continue
        sura = int(segs[0])
        ayah = int(segs[1])
        ref = f"{sura}.{ayah}"
        verses.add(ref)
        words.add(f"{sura}:{ayah}:{segs[2]}")
        seg_count += 1
        out_lines.append(f"{loc}\t{tag}\t{feats}")

        root = None
        lemma = None
        for f in feats.split("|"):
            if f.startswith("ROOT:"):
                root = f[5:].strip()
            elif f.startswith("LEM:"):
                lemma = f[4:].strip()
        if root:
            root_counts[root] += 1
            if lemma:
                root_lemmas[root].add(lemma)
            root_suras[root].add(sura)
            if len(root_samples[root]) < 5 and ref not in root_samples[root]:
                root_samples[root].append(ref)

    if len(verses) != 6236 or len(words) != 77429:
        raise ValueError(f"Unexpected QAC coverage: verses={len(verses)}, words={len(words)}")

    tsv_gz = gzip.compress(("\n".join(out_lines) + "\n").encode("utf-8"), mtime=0)
    lexicon = [
        {
            "root": r,
            "occurrences": c,
            "suraCount": len(root_suras[r]),
            "lemmas": sorted(root_lemmas[r]),
            "sampleRefs": root_samples[r],
        }
        for r, c in sorted(root_counts.items(), key=lambda kv: (-kv[1], kv[0]))
    ]
    lex_doc = {
        "schema": "crispfolio-qac-root-lexicon-v1",
        "licence": "GPL-3.0-or-later",
        "credit": "Quranic Arabic Corpus v0.4 (Kais Dukes, University of Leeds) via mustafa0x/quran-morphology; GNU GPL-3.0-or-later",
        "source": "https://corpus.quran.com/download/",
        "rootsCount": len(lexicon),
        "segmentsCount": seg_count,
        "wordsCount": len(words),
        "versesCount": len(verses),
        "roots": lexicon,
    }
    lex_bytes = json.dumps(lex_doc, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    return tsv_gz, lex_bytes, {"segments": seg_count, "words": len(words), "verses": len(verses), "roots": len(lexicon)}


def load_hf_token() -> str | None:
    if os.environ.get("HF_TOKEN"):
        return os.environ["HF_TOKEN"]
    env_file = ROOT.parent / ".env"
    if env_file.is_file():
        for line in env_file.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.startswith("HF_TOKEN="):
                return line.split("=", 1)[1].strip().strip('"').strip("'")
    return None


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--staging", type=Path, default=ROOT / "build" / "hf-quran")
    ap.add_argument("--publish", action="store_true", help="Publish to cstr/crispfolio-sources and readback verify")
    ap.add_argument("--receipt", type=Path, default=ROOT / "tool" / "quran_release_receipt.json")
    args = ap.parse_args()

    staging = args.staging
    staging.mkdir(parents=True, exist_ok=True)
    records: list[dict[str, Any]] = []

    # 1. Tier A: 5 Worldwide Public Domain English Quran Translations (6,236 ayahs each)
    pd_translations = [
        ("quran-en-pickthall-1930", "pickthall", "Marmaduke Pickthall", "quran-pickthall-1930",
         "The Meaning of the Glorious Koran (1930)", "eng-mohammedmarmadu",
         "Marmaduke Pickthall (1930), worldwide Public Domain; sourced via fawazahmed0/quran-api (Unlicense).",
         "Kufan 6,236 verse numbering."),
        ("quran-en-rodwell-1861", "rodwell", "J. M. Rodwell", "quran-rodwell-1861",
         "The Koran (J. M. Rodwell, 1861/1876)", "eng-johnmedowsrodwe",
         "J. M. Rodwell (1861/1876), worldwide Public Domain; sourced via fawazahmed0/quran-api (Unlicense).",
         "Aligned to Kufan 6,236 ayahs; originally published in chronological order with Flügel numbering."),
        ("quran-en-yusuf-ali-1934", "yusuf-ali", "Abdullah Yusuf Ali", "quran-yusuf-ali-1934",
         "The Holy Qur'an (Abdullah Yusuf Ali, 1934 original)", "eng-yusufaliorig",
         "Abdullah Yusuf Ali (1934 original edition), worldwide Public Domain; sourced via fawazahmed0/quran-api (Unlicense).",
         "Original 1934 edition (distinct from later copyrighted revisions)."),
        ("quran-en-palmer-1880", "palmer", "E. H. Palmer", "quran-palmer-1880",
         "The Qur'ân (E. H. Palmer, 1880)", "eng-edwardhenrypalm",
         "E. H. Palmer (1880, Sacred Books of the East), worldwide Public Domain; sourced via fawazahmed0/quran-api (Unlicense).",
         "Aligned to Kufan 6,236 ayahs; original print uses Flügel verse numbering."),
        ("quran-en-sale-1734", "sale", "George Sale", "quran-sale-1734",
         "The Koran (George Sale, 1734)", "eng-georgesale",
         "George Sale (1734), worldwide Public Domain; sourced via fawazahmed0/quran-api (Unlicense).",
         "Historical 1734 English translation aligned to 6,236 ayahs."),
    ]
    for item_id, aid, aname, wid, title, slug, credit, note in pd_translations:
        url = f"https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/{slug}.json"
        raw = json.loads(fetch_bytes(url).decode("utf-8"))
        payload = to_canonical_quran_json(raw["quran"], item_id)
        rec = stage_payload(
            staging_dir=staging,
            item_id=item_id,
            author_id=aid,
            author_name=aname,
            work_id=wid,
            work_title=title,
            source_id="public-domain-quran-api",
            variant_id="en",
            language="en",
            licence="LicenseRef-Public-Domain",
            credit=credit,
            source_url=url,
            payload=payload,
            ext="json",
            notes=note,
        )
        records.append(rec)
        print(f"Staged Tier A {item_id}: {len(payload):,} bytes sha256={rec['variant']['sha256'][:16]}")

    # 2. Tier A: Landmark Early Quranic Codices IIIF Registry (CC0-1.0 metadata)
    tier_a_mss = {
        "schema": "crispfolio-quran-manuscripts-v1",
        "tier": "A",
        "licence": "CC0-1.0",
        "codices": [
            {
                "id": "bnf-arabe-328a",
                "title": "Codex Parisino-petropolitanus (BnF Arabe 328a)",
                "shelfmark": "Paris, BnF, Arabe 328a",
                "script": "Hijazi",
                "dating": "late 7th c. CE (1st c. AH)",
                "provider": "bnfGallica",
                "scopedId": "gallica:btv1b8415207g",
                "manifestUrl": "https://gallica.bnf.fr/iiif/ark:/12148/btv1b8415207g/manifest.json",
                "recordUrl": "https://gallica.bnf.fr/ark:/12148/btv1b8415207g",
                "licence": "LicenseRef-Etalab-2.0",
            },
            {
                "id": "bl-or-2165",
                "title": "British Library Or. 2165 (Early Hijazi Codex)",
                "shelfmark": "London, British Library, Or. 2165",
                "script": "Hijazi",
                "dating": "late 7th–early 8th c. CE (1st–2nd c. AH)",
                "provider": "qdlBl",
                "scopedId": "qdl:vdc_100023514755.0x000001",
                "manifestUrl": "https://www.qdl.qa/iiif/81055/vdc_100023514755.0x000001/manifest",
                "recordUrl": "https://www.qdl.qa/en/archive/81055/vdc_100023514755.0x000001",
                "licence": "LicenseRef-OGL-UK-3.0",
            },
            {
                "id": "cc-sanaa-palimpsest",
                "title": "Sanaa Palimpsest (DAM 01-27.1 · Corpus Coranicum metadata)",
                "shelfmark": "Sanaa, Dār al-Maḫṭūṭāt, 01-27.1",
                "script": "Hijazi (palimpsest lower/upper)",
                "dating": "7th c. CE (1st c. AH)",
                "provider": "corpusCoranicum",
                "scopedId": "cc:150",
                "recordUrl": "https://corpuscoranicum.de/en/manuscripts/150",
                "licence": "CC-BY-3.0",
            },
        ],
    }
    rec_mss_a = stage_payload(
        staging_dir=staging,
        item_id="quran-manuscripts-tier-a-iiif",
        author_id="crispfolio",
        author_name="CrispFolio Manuscript Index",
        work_id="quran-manuscripts-tier-a",
        work_title="Early Quranic Codices IIIF Registry (Tier A)",
        source_id="iiif-tier-a",
        variant_id="index",
        language="mul",
        licence="CC0-1.0",
        credit="CrispFolio CC0-1.0 metadata registry referencing BnF Gallica (Etalab 2.0), QDL/BL (OGL-UK-3.0), and Corpus Coranicum (CC BY 3.0).",
        source_url="https://github.com/CrispStrobe/CrispFolio",
        payload=json.dumps(tier_a_mss, ensure_ascii=False, indent=2).encode("utf-8"),
        ext="json",
        notes="Metadata and IIIF manifest links only; no scan images mirrored.",
    )
    records.append(rec_mss_a)

    # 3. Tier B: Arabic Wikisource Vocalized Quran (CC-BY-SA-4.0, 6,236 ayahs)
    ar_ws_url = "https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/ara-quranspelled.json"
    ar_ws_raw = json.loads(fetch_bytes(ar_ws_url).decode("utf-8"))
    ar_ws_payload = to_canonical_quran_json(ar_ws_raw["quran"], "quran-ar-wikisource")
    rec_ar_b = stage_payload(
        staging_dir=staging,
        item_id="quran-ar-wikisource-cc-by-sa",
        author_id="quran",
        author_name="القرآن الكريم",
        work_id="quran-arabic-wikisource",
        work_title="القرآن الكريم (Arabic Wikisource vocalized)",
        source_id="arabic-wikisource",
        variant_id="ar",
        language="ar",
        licence="CC-BY-SA-4.0",
        credit="Arabic Wikisource (https://ar.wikisource.org/wiki/القرآن_الكريم), CC BY-SA 4.0; packaged via fawazahmed0/quran-api (Unlicense).",
        source_url="https://ar.wikisource.org/wiki/%D8%A7%D9%84%D9%82%D8%B1%D8%A2%D9%86_%D8%A7%D9%84%D9%83%D8%B1%D9%8A%D9%85",
        payload=ar_ws_payload,
        ext="json",
        tier_b_opt_in=True,
        notes="Tier B CC BY-SA 4.0 optional download; excluded from store builds. 6,236 vocalized verses.",
    )
    records.append(rec_ar_b)
    print(f"Staged Tier B Arabic Wikisource Quran: {len(ar_ws_payload):,} bytes sha256={rec_ar_b['variant']['sha256'][:16]}")

    # 4. Tier B: QAC Stand-Off Morphology & Root/Lemma Lexicon (GPL-3.0-or-later, decoupled from Tanzil text)
    qac_url = "https://raw.githubusercontent.com/mustafa0x/quran-morphology/master/quran-morphology.txt"
    qac_raw = fetch_bytes(qac_url).decode("utf-8")
    qac_tsv_gz, qac_lex_bytes, qac_stats = build_decoupled_qac_standoff(qac_raw)
    rec_qac_seg = stage_payload(
        staging_dir=staging,
        item_id="qac-standoff-morphology-gpl",
        author_id="qac",
        author_name="Kais Dukes (University of Leeds) / Quranic Arabic Corpus",
        work_id="quran-morphology-standoff",
        work_title="Quranic Arabic Corpus Stand-Off Morphology (v0.4 fork, decoupled)",
        source_id="qac-0.4-standoff",
        variant_id="segments",
        language="ar",
        licence="GPL-3.0-or-later",
        credit="Quranic Arabic Corpus © 2011 Kais Dukes (University of Leeds, GNU GPL-3.0) via mustafa0x/quran-morphology. Surface Arabic text omitted to remain decoupled from ND Tanzil bytes.",
        source_url="https://corpus.quran.com/download/",
        payload=qac_tsv_gz,
        ext="tsv.gz",
        tier_b_opt_in=True,
        notes=f"Tier B GPL-3.0-or-later stand-off layer: {qac_stats['segments']} segments, {qac_stats['words']} words, {qac_stats['verses']} verses.",
    )
    records.append(rec_qac_seg)
    rec_qac_lex = stage_payload(
        staging_dir=staging,
        item_id="qac-root-lexicon-gpl",
        author_id="qac",
        author_name="Kais Dukes (University of Leeds) / Quranic Arabic Corpus",
        work_id="quran-root-lexicon",
        work_title="Quranic Arabic Corpus Root & Lemma Frequency Lexicon",
        source_id="qac-0.4-standoff",
        variant_id="root-lexicon",
        language="ar",
        licence="GPL-3.0-or-later",
        credit="Quranic Arabic Corpus © 2011 Kais Dukes (University of Leeds, GNU GPL-3.0) via mustafa0x/quran-morphology.",
        source_url="https://corpus.quran.com/download/",
        payload=qac_lex_bytes,
        ext="json",
        tier_b_opt_in=True,
        notes=f"Tier B GPL-3.0-or-later: {qac_stats['roots']} distinct roots across {qac_stats['verses']} verses.",
    )
    records.append(rec_qac_lex)
    print(f"Staged Tier B QAC stand-off: {qac_stats}")

    # 5. Tier B: Live-verified CUDL MS Add. 1125 IIIF Metadata Summary (CC-BY-NC-4.0)
    cudl_url = "https://cudl.lib.cam.ac.uk/iiif/MS-ADD-01125"
    cudl_manifest = json.loads(fetch_bytes(cudl_url).decode("utf-8"))
    cudl_summary = {
        "schema": "crispfolio-iiif-summary-v1",
        "provider": "cudl",
        "scopedId": "cudl:MS-ADD-01125",
        "manifestUrl": cudl_url,
        "recordUrl": "https://cudl.lib.cam.ac.uk/view/MS-ADD-01125",
        "licence": "CC-BY-NC-4.0",
        "tier": "B",
        "label": cudl_manifest.get("label"),
        "attribution": cudl_manifest.get("attribution"),
        "canvasCount": len((cudl_manifest.get("sequences") or [{}])[0].get("canvases") or []),
        "metadata": cudl_manifest.get("metadata", [])[:12],
    }
    rec_cudl = stage_payload(
        staging_dir=staging,
        item_id="cudl-ms-add-01125-iiif-summary",
        author_id="cudl",
        author_name="Cambridge University Library",
        work_id="ms-add-01125",
        work_title="Cambridge UL MS Add. 1125 (Early Kufic Quran Fragment · IIIF metadata)",
        source_id="cudl-iiif",
        variant_id="summary",
        language="ar",
        licence="CC-BY-NC-4.0",
        credit="Cambridge University Library Digital Library (CC BY-NC 4.0), https://cudl.lib.cam.ac.uk/view/MS-ADD-01125",
        source_url=cudl_url,
        payload=json.dumps(cudl_summary, ensure_ascii=False, indent=2).encode("utf-8"),
        ext="json",
        tier_b_opt_in=True,
        notes="Tier B CC BY-NC 4.0 metadata summary only; excluded from store builds. No scan images mirrored.",
    )
    records.append(rec_cudl)
    print(f"Staged Tier B CUDL MS Add. 1125 summary: {cudl_summary['canvasCount']} canvases")

    audit_path = write_audit_receipt(staging, records)
    verified = verify_staged_audit(staging, audit_path)
    print(f"Verified {len(verified)} staged payloads in {audit_path.name}")

    receipt: dict[str, Any] = {
        "schema": "crispfolio-quran-release-receipt-v1",
        "repo": "cstr/crispfolio-sources",
        "auditFile": f"audit/{audit_path.name}",
        "auditSha256": hashlib.sha256(audit_path.read_bytes()).hexdigest(),
        "recordCount": len(records),
        "records": [
            {
                "itemId": r["item_id"],
                "id": r["variant"]["id"],
                "path": r["variant"]["path"],
                "licence": r["variant"]["licence"],
                "tier": r["variant"]["licence_tier"],
                "storeEligible": r["variant"]["store_eligible"],
                "bytes": r["variant"]["bytes"],
                "sha256": r["variant"]["sha256"],
            }
            for r in records
        ],
    }

    if args.publish:
        token = load_hf_token()
        if not token:
            raise SystemExit("HF_TOKEN not found in env or ../.env")
        os.environ["HF_TOKEN"] = token
        oid = publish(staging, audit_path)
        print(f"Published atomic HF commit: {oid}")
        checked_n = readback_verify(audit_path, oid)
        print(f"Independent unauthenticated read-back verified ALL {checked_n} payloads at {oid}!")
        receipt["revision"] = oid
        receipt["readbackVerified"] = True

    args.receipt.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote receipt to {args.receipt}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
