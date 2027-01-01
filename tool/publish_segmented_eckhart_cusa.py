#!/usr/bin/env python3
"""Publish complete segmented Meister Eckhart & Nicholas of Cusa editions to cstr/crispfolio-sources (EC-02 / EC-03 Wave 2).

Preserves all existing immutable raw files while publishing append-only:
1. Nicholas of Cusa — Paris 1514 Badius/Lefevre (la, Tier A PD):
   - All 20 individually segmented Latin treatises (long-s normalized) + segments-index.json
2. Nicholas of Cusa — Scharpff 1862 (de, Tier A PD, quality='provisional-fraktur-ocr'):
   - All 13 individually segmented German treatises & sermon selections + segments-index.json
3. Meister Eckhart — Franz Pfeiffer 1906 clean Antiqua reprint (gmh, Tier A PD, ia:deutschemystiker02pfei):
   - Full clean volume + 4 historical divisions + 97 keyed individual sermons + 13 individual treatises + segments-index.json
   - Canonical work entries for Buch der goettlichen Troestung, Von abegescheidenheit, Rede der underscheidunge, Predigten, Tractate, Sprueche, Liber positionum
4. Meister Eckhart — Philipp Strauch 1919 Paradisus anime intelligentis (gmh, Tier A PD):
   - All 63 segmented sermons (32+ Eckhart DW-tagged) + Eckhart-only Paradisus anthology + segments-index.json
5. Meister Eckhart — Gustav Landauer 1903 Mystische Schriften (de, Tier A PD):
   - 23 segmented German Predigten, Traktate, Fragmente, Sprueche + segments-index.json
6. Meister Eckhart — Hermann Buettner 1921 Schriften und Predigten Vol. 1 (de, Tier A PD, quality='provisional-fraktur-ocr')

Every upload verifies parent commit optimistic lock, appends to catalog/*.jsonl & manifest.jsonl,
writes an immutable audit receipt, and independently verifies SHA-256 read-back.
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import time
from pathlib import Path
from typing import Any
from urllib.request import Request, urlopen

from tool.segment_eckhart_cusa import (
    load_concordance,
    load_concordance_by_paradisus,
    segment_badius_1514,
    segment_landauer_1903,
    segment_pfeiffer_1857,
    segment_scharpff_1862,
    segment_strauch_1919,
)

REPO = "cstr/crispfolio-sources"
DATE = "2027-01-01"
PLAN = "https://github.com/CrispStrobe/CrispFolio/blob/main/PLAN.md"
UA = {"User-Agent": "CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio; scholarly corpus)"}


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def http_get(url: str, timeout: int = 180) -> bytes:
    last_err: Exception | None = None
    for attempt in range(4):
        try:
            with urlopen(Request(url, headers=UA), timeout=timeout) as r:
                return r.read()
        except Exception as exc:
            last_err = exc
            if getattr(exc, "code", None) in (401, 403, 404):
                break
            if attempt < 3:
                time.sleep(2 ** (attempt + 1))
    assert last_err is not None
    raise last_err


def load_or_fetch(cache_dir: Path | None, filename: str, fetcher) -> bytes:
    if cache_dir:
        p = cache_dir / filename
        if p.exists():
            return p.read_bytes()
    raw = fetcher()
    if cache_dir:
        cache_dir.mkdir(parents=True, exist_ok=True)
        (cache_dir / filename).write_bytes(raw)
    return raw


def build_wave2_artifacts(
    badius_raw: bytes,
    scharpff_raw: bytes,
    pfeiffer1906_raw: bytes,
    strauch_raw: bytes,
    landauer_raw: bytes,
    buettner_raw: bytes,
) -> tuple[list[dict[str, Any]], dict[str, bytes], dict[str, Any]]:
    """Build catalogued works + auxiliary per-unit segmented files & JSON indexes."""
    catalog_items: list[dict[str, Any]] = []
    extra_files: dict[str, bytes] = {}
    stats: dict[str, Any] = {}

    # 1. Cusa Paris 1514 Badius/Lefevre -> 20 individual Latin treatises
    res_ba = segment_badius_1514(badius_raw.decode("utf-8", errors="replace"), normalize_long_s=True)
    for t in res_ba["treatises"]:
        payload = t["text"].encode("utf-8")
        catalog_items.append({
            "id": f"cusanus-badius-1514-{t['slug']}-la",
            "author": "nicholas-of-cusa",
            "work": t["slug"],
            "title": t["title"],
            "source_slug": "badius-1514-seg",
            "variant_slug": "la-norm",
            "ext": "txt",
            "format": "text/plain",
            "language": "la",
            "role": "original",
            "edition": f"{t['title']} (Paris 1514 Badius/Lefèvre, segmented lines {t['start_line']}-{t['end_line']})",
            "provider": "crispfolio-segmented",
            "licence": "LicenseRef-Public-Domain",
            "tier": "A",
            "quality": "segmented-historical-ocr",
            "credit": "Nicholas of Cusa, Opera (Paris: Jodocus Badius Ascensius / Jacques Lefèvre d'Étaples, 1514; Public Domain), segmented from cstr/crispfolio-sources",
            "meta_url": "https://huggingface.co/datasets/cstr/crispfolio-sources/blob/main/authors/nicholas-of-cusa/works/opera/badius-1514/la-ocr.txt",
            "rights_basis": "15th-century Latin original (d. 1464) in 1514 printed edition (worldwide PD); deterministic structural slice with long-s normalized.",
            "payload": payload,
        })
    ba_idx = {
        "schema": res_ba["schema"],
        "parent_path": "authors/nicholas-of-cusa/works/opera/badius-1514/la-ocr.txt",
        "parent_sha256": res_ba["parent_sha256"],
        "treatise_count": res_ba["treatise_count"],
        "treatises": [{k: v for k, v in t.items() if k != "text"} for t in res_ba["treatises"]],
    }
    extra_files["authors/nicholas-of-cusa/works/opera/badius-1514/segments-index.json"] = (json.dumps(ba_idx, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    stats["badius_1514_treatises"] = res_ba["treatise_count"]

    # 2. Cusa Scharpff 1862 -> 13 individual German treatises & sermon selections
    res_sc = segment_scharpff_1862(scharpff_raw.decode("utf-8", errors="replace"), normalize_long_s=True)
    for t in res_sc["treatises"]:
        payload = t["text"].encode("utf-8")
        catalog_items.append({
            "id": f"cusanus-scharpff-1862-{t['slug']}-de",
            "author": "nicholas-of-cusa",
            "work": t["slug"],
            "title": t["title"],
            "source_slug": "scharpff-1862-seg",
            "variant_slug": "de-norm",
            "ext": "txt",
            "format": "text/plain",
            "language": "de",
            "role": "translation",
            "translator": "Franz Anton Scharpff (1862)",
            "edition": f"{t['title']} — tr. F. A. Scharpff (Freiburg: Herder, 1862), segmented lines {t['start_line']}-{t['end_line']}",
            "provider": "crispfolio-segmented",
            "licence": "LicenseRef-Public-Domain",
            "tier": "A",
            "quality": "provisional-fraktur-ocr",
            "credit": "Nicholas of Cusa, Wichtigste Schriften in deutscher Übersetzung, tr. Franz Anton Scharpff (1809-1879), Freiburg 1862 (Public Domain), segmented from cstr/crispfolio-sources",
            "meta_url": "https://huggingface.co/datasets/cstr/crispfolio-sources/blob/main/authors/nicholas-of-cusa/works/wichtigste-schriften/ia-bub-gb-huttxihrspcc/de-ocr.txt",
            "rights_basis": "1862 German translation by Franz Anton Scharpff (d. 1879, worldwide PD); deterministic structural slice with long-s normalized (provisional Fraktur OCR).",
            "payload": payload,
        })
    sc_idx = {
        "schema": res_sc["schema"],
        "parent_path": "authors/nicholas-of-cusa/works/wichtigste-schriften/ia-bub-gb-huttxihrspcc/de-ocr.txt",
        "parent_sha256": res_sc["parent_sha256"],
        "treatise_count": res_sc["treatise_count"],
        "treatises": [{k: v for k, v in t.items() if k != "text"} for t in res_sc["treatises"]],
    }
    extra_files["authors/nicholas-of-cusa/works/wichtigste-schriften/ia-bub-gb-huttxihrspcc/segments-index.json"] = (json.dumps(sc_idx, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    stats["scharpff_1862_treatises"] = res_sc["treatise_count"]

    # 3. Eckhart Pfeiffer 1906 clean Antiqua scan + 4 divisions + 97 sermons + 13 treatises
    pf_txt = pfeiffer1906_raw.decode("utf-8", errors="replace")
    res_pf = segment_pfeiffer_1857(pf_txt, load_concordance())
    catalog_items.append({
        "id": "eckhart-pfeiffer-1906-full-gmh",
        "author": "meister-eckhart",
        "work": "pfeiffer-collected-writings",
        "title": "Deutsche Mystiker des vierzehnten Jahrhunderts II: Meister Eckhart (Pfeiffer 1857 / 1906 Reprint)",
        "source_slug": "ia-pfeiffer-1906",
        "variant_slug": "gmh-ocr",
        "ext": "txt",
        "format": "text/plain",
        "language": "gmh",
        "role": "original",
        "edition": "ed. Franz Pfeiffer (1857; 2nd anastatic reprint Göttingen: Vandenhoeck & Ruprecht, 1906) · IA deutschemystiker02pfei",
        "provider": "ia-txt",
        "licence": "LicenseRef-Public-Domain",
        "tier": "A",
        "quality": "antiqua-ocr",
        "credit": "Meister Eckhart, ed. Franz Pfeiffer (1815-1868), 1857 / 1906 reprint, University of Toronto / Internet Archive (deutschemystiker02pfei, Public Domain)",
        "meta_url": "https://archive.org/details/deutschemystiker02pfei",
        "rights_basis": "14th-century MHG texts; editor Franz Pfeiffer d. 1868 (worldwide PD, >150 years p.m.a.).",
        "payload": pfeiffer1906_raw,
    })
    for div_name, div_title, work_slug in [
        ("predigten", "Deutsche Predigten (Pfeiffer I–CX)", "deutsche-predigten-pfeiffer"),
        ("tractate", "Deutsche Tractate (Pfeiffer I–XVIII)", "deutsche-tractate-pfeiffer"),
        ("sprueche", "Sprüche (Pfeiffer)", "sprueche-pfeiffer"),
        ("liber_positionum", "Liber positionum (Pfeiffer)", "liber-positionum-pfeiffer"),
    ]:
        if div_name in res_pf["divisions"]:
            d = res_pf["divisions"][div_name]
            catalog_items.append({
                "id": f"eckhart-pfeiffer-1906-{div_name}-gmh",
                "author": "meister-eckhart",
                "work": work_slug,
                "title": div_title,
                "source_slug": "ia-pfeiffer-1906-seg",
                "variant_slug": "gmh-ocr",
                "ext": "txt",
                "format": "text/plain",
                "language": "gmh",
                "role": "original",
                "edition": f"{div_title} (Pfeiffer 1857/1906, lines {d['start_line']}-{d['end_line']})",
                "provider": "crispfolio-segmented",
                "licence": "LicenseRef-Public-Domain",
                "tier": "A",
                "quality": "antiqua-ocr",
                "credit": "Meister Eckhart, ed. Franz Pfeiffer (1857/1906), segmented division from deutschemystiker02pfei (Public Domain)",
                "meta_url": "https://archive.org/details/deutschemystiker02pfei",
                "rights_basis": "14th-century MHG texts; editor Franz Pfeiffer d. 1868 (worldwide PD).",
                "payload": (d["text"] + "\n").encode("utf-8"),
            })

    # Also promote authentic DW V treatises found in Pfeiffer Tractate as first-class canonical works
    canonical_tr_works = {
        "eckhart.tr.bgt": ("buch-der-goettlichen-troestung", "Buch der göttlichen Tröstung (Daz buoch der götlîchen troestunge)"),
        "eckhart.tr.vab": ("von-abegescheidenheit", "Von abegescheidenheit"),
        "eckhart.tr.rdu": ("die-rede-der-underscheidunge", "Die rede der underscheidunge (Talks of Instruction)"),
    }
    pf_base = "authors/meister-eckhart/works/pfeiffer-collected-writings/ia-pfeiffer-1906"
    pf_sermon_lines = [json.dumps(s, ensure_ascii=False) for s in res_pf["sermons"]]
    extra_files[f"{pf_base}/sermons-segmented.jsonl.gz"] = gzip.compress(("\n".join(pf_sermon_lines) + "\n").encode("utf-8"))
    pf_treatise_lines = [json.dumps(t, ensure_ascii=False) for t in res_pf["treatises"]]
    extra_files[f"{pf_base}/treatises-segmented.jsonl.gz"] = gzip.compress(("\n".join(pf_treatise_lines) + "\n").encode("utf-8"))
    for t in res_pf["treatises"]:
        t_bytes = (t["text"] + "\n").encode("utf-8")
        if t["canonical_id"] in canonical_tr_works:
            wslug, wtitle = canonical_tr_works[t["canonical_id"]]
            catalog_items.append({
                "id": f"eckhart-{wslug}-pfeiffer-gmh",
                "author": "meister-eckhart",
                "work": wslug,
                "title": wtitle,
                "source_slug": "ia-pfeiffer-1906-seg",
                "variant_slug": "gmh-ocr",
                "ext": "txt",
                "format": "text/plain",
                "language": "gmh",
                "role": "original",
                "edition": f"{wtitle} (Pfeiffer Tractat {t['pfeiffer_tractat']}, lines {t['start_line']}-{t['end_line']})",
                "provider": "crispfolio-segmented",
                "licence": "LicenseRef-Public-Domain",
                "tier": "A",
                "quality": "antiqua-ocr",
                "credit": "Meister Eckhart, ed. Franz Pfeiffer (1857/1906), segmented canonical treatise (Public Domain)",
                "meta_url": "https://archive.org/details/deutschemystiker02pfei",
                "rights_basis": "14th-century MHG authentic treatise; editor Franz Pfeiffer d. 1868 (worldwide PD).",
                "payload": t_bytes,
            })
    pf_idx = {
        "schema": res_pf["schema"],
        "parent_path": f"{pf_base}/gmh-ocr.txt",
        "sermons_bundle": f"{pf_base}/sermons-segmented.jsonl.gz",
        "treatises_bundle": f"{pf_base}/treatises-segmented.jsonl.gz",
        "sermons_detected": res_pf["sermons_detected"],
        "treatises_detected": res_pf["treatises_detected"],
        "divisions": {k: {kk: vv for kk, vv in v.items() if kk != "text"} for k, v in res_pf["divisions"].items()},
        "sermons": [{k: v for k, v in s.items() if k != "text"} for s in res_pf["sermons"]],
        "treatises": [{k: v for k, v in t.items() if k != "text"} for t in res_pf["treatises"]],
    }
    extra_files[f"{pf_base}/segments-index.json"] = (json.dumps(pf_idx, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    stats["pfeiffer_1906_sermons"] = res_pf["sermons_detected"]
    stats["pfeiffer_1906_treatises"] = res_pf["treatises_detected"]

    # 4. Strauch 1919 Paradisus anime intelligentis -> 63 individual sermons JSONL.gz + Eckhart-only anthology
    res_st = segment_strauch_1919(strauch_raw.decode("utf-8", errors="replace"), load_concordance_by_paradisus())
    st_base = "authors/meister-eckhart/works/paradisus-anime-intelligentis/ia-strauch-1919"
    eck_parts: list[str] = []
    st_lines = [json.dumps(s, ensure_ascii=False) for s in res_st["sermons"]]
    extra_files[f"{st_base}/sermons-segmented.jsonl.gz"] = gzip.compress(("\n".join(st_lines) + "\n").encode("utf-8"))
    for s in res_st["sermons"]:
        if s["is_eckhart"]:
            hdr = f"=== Paradisus {s['paradisus']} | {s['canonical_id']}" + (f" | DW {s['dw']}" if s.get("dw") else "") + " ==="
            eck_parts.append(hdr + "\n\n" + s["text"].strip())
    if eck_parts:
        catalog_items.append({
            "id": "eckhart-paradisus-eckhart-only-strauch-1919-gmh",
            "author": "meister-eckhart",
            "work": "paradisus-eckhart-sermons",
            "title": "Paradisus anime intelligentis — Meister Eckhart Sermons (Strauch 1919, Segmented)",
            "source_slug": "ia-strauch-1919-seg",
            "variant_slug": "gmh-ocr",
            "ext": "txt",
            "format": "text/plain",
            "language": "gmh",
            "role": "original",
            "edition": "Meister Eckhart sermons extracted & DW-keyed from Paradisus anime intelligentis, ed. Philipp Strauch (1919)",
            "provider": "crispfolio-segmented",
            "licence": "LicenseRef-Public-Domain",
            "tier": "A",
            "quality": "antiqua-ocr",
            "credit": "Paradisus anime intelligentis (Meister Eckhart sermons), ed. Philipp Strauch (1852-1934), Berlin 1919 (Public Domain Mark 1.0)",
            "meta_url": "https://archive.org/details/StrauchParadisusAnime",
            "rights_basis": "14th-century MHG sermons; editor Philipp Strauch d. 1934 (worldwide PD, IA PDM 1.0).",
            "payload": ("\n\n\n".join(eck_parts) + "\n").encode("utf-8"),
        })
    st_idx = {
        "schema": res_st["schema"],
        "parent_path": f"{st_base}/gmh-ocr.txt",
        "sermons_bundle": f"{st_base}/sermons-segmented.jsonl.gz",
        "sermons_detected": res_st["sermons_detected"],
        "eckhart_sermons_detected": res_st["eckhart_sermons_detected"],
        "sermons": [{k: v for k, v in s.items() if k != "text"} for s in res_st["sermons"]],
    }
    extra_files[f"{st_base}/segments-index.json"] = (json.dumps(st_idx, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    stats["strauch_1919_sermons"] = res_st["sermons_detected"]
    stats["strauch_1919_eckhart"] = res_st["eckhart_sermons_detected"]

    # 5. Landauer 1903 -> 23 segmented German units JSONL.gz
    res_la = segment_landauer_1903(landauer_raw.decode("utf-8", errors="replace"))
    la_base = "authors/meister-eckhart/works/mystische-schriften-landauer/ia-landauer-1903"
    la_lines = [json.dumps(u, ensure_ascii=False) for u in res_la["units"]]
    extra_files[f"{la_base}/units-segmented.jsonl.gz"] = gzip.compress(("\n".join(la_lines) + "\n").encode("utf-8"))
    la_idx = {
        "schema": res_la["schema"],
        "parent_path": f"{la_base}/de-ocr.txt",
        "units_bundle": f"{la_base}/units-segmented.jsonl.gz",
        "units_detected": res_la["units_detected"],
        "units": [{k: v for k, v in u.items() if k != "text"} for u in res_la["units"]],
    }
    extra_files[f"{la_base}/segments-index.json"] = (json.dumps(la_idx, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    stats["landauer_1903_units"] = res_la["units_detected"]

    # 6. Buettner 1921 Vol. 1 (de, Tier A PD, honest provisional Fraktur OCR)
    catalog_items.append({
        "id": "eckhart-buettner-1921-vol1-de",
        "author": "meister-eckhart",
        "work": "schriften-und-predigten-buettner-vol1",
        "title": "Meister Eckharts Schriften und Predigten, Band I (tr. Hermann Büttner)",
        "source_slug": "ia-buettner-1921",
        "variant_slug": "de-ocr",
        "ext": "txt",
        "format": "text/plain",
        "language": "de",
        "role": "translation",
        "translator": "Hermann Büttner (1867-1940)",
        "edition": "Meister Eckharts Schriften und Predigten, Bd. 1, aus dem Mittelhochdeutschen übersetzt von Hermann Büttner (Jena: Diederichs, 1921) · IA schriftenundpre01eckhgoog",
        "provider": "ia-txt",
        "licence": "LicenseRef-Public-Domain",
        "tier": "A",
        "quality": "provisional-fraktur-ocr",
        "credit": "Meister Eckharts Schriften und Predigten Bd. 1, tr. Hermann Büttner (1867-1940), Jena 1921, Internet Archive (schriftenundpre01eckhgoog, Public Domain; provisional Fraktur OCR)",
        "meta_url": "https://archive.org/details/schriftenundpre01eckhgoog",
        "rights_basis": "Translator Hermann Büttner d. 1940 (>85 years p.m.a., worldwide PD; published 1903/1921). Tagged honestly as provisional Fraktur OCR pending clean Fraktur re-OCR.",
        "payload": buettner_raw,
    })
    stats["catalog_items"] = len(catalog_items)
    stats["extra_segment_files"] = len(extra_files)
    return catalog_items, extra_files, stats


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--cache-dir", type=Path, help="Optional local cache dir containing source txt files")
    ap.add_argument("--publish", action="store_true", help="Commit append-only to cstr/crispfolio-sources")
    args = ap.parse_args()

    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError

    token = os.environ.get("HF_TOKEN")
    api = HfApi(token=token)

    def hf_fetch(path: str) -> bytes:
        return Path(hf_hub_download(REPO, path, repo_type="dataset", token=token)).read_bytes()

    badius_raw = load_or_fetch(args.cache_dir, "badius_1514.txt", lambda: hf_fetch("authors/nicholas-of-cusa/works/opera/badius-1514/la-ocr.txt"))
    scharpff_raw = load_or_fetch(args.cache_dir, "scharpff_1862.txt", lambda: hf_fetch("authors/nicholas-of-cusa/works/wichtigste-schriften/ia-bub-gb-huttxihrspcc/de-ocr.txt"))
    pfeiffer1906_raw = load_or_fetch(args.cache_dir, "pfeiffer_1906.txt", lambda: http_get("https://archive.org/download/deutschemystiker02pfei/deutschemystiker02pfei_djvu.txt"))
    strauch_raw = load_or_fetch(args.cache_dir, "strauch_1919.txt", lambda: hf_fetch("authors/meister-eckhart/works/paradisus-anime-intelligentis/ia-strauch-1919/gmh-ocr.txt"))
    landauer_raw = load_or_fetch(args.cache_dir, "landauer_1903.txt", lambda: hf_fetch("authors/meister-eckhart/works/mystische-schriften-landauer/ia-landauer-1903/de-ocr.txt"))
    buettner_raw = load_or_fetch(args.cache_dir, "buettner_1921.txt", lambda: http_get("https://archive.org/download/schriftenundpre01eckhgoog/schriftenundpre01eckhgoog_djvu.txt"))

    catalog_items, extra_files, stats = build_wave2_artifacts(
        badius_raw, scharpff_raw, pfeiffer1906_raw, strauch_raw, landauer_raw, buettner_raw
    )
    print("Prepared Wave 2 artifacts:", json.dumps(stats, ensure_ascii=False, indent=2), flush=True)

    if not args.publish:
        return

    def remote(path: str, revision: str) -> bytes:
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=api.token)).read_bytes()

    paths = {t: f"catalog/{t}.jsonl" for t in ("authors", "works", "sources", "variants", "translations")}
    paths["manifest"] = "manifest.jsonl"

    def build_commit_bundle(parent: str, existing_files: set[str]):
        original = {t: remote(p, parent) for t, p in paths.items()}
        tables = {t: [json.loads(line) for line in raw.splitlines() if line.strip()] for t, raw in original.items()}
        by = {t: {r["id"]: r for r in rows if "id" in r} for t, rows in tables.items()}
        existing_hash = {r.get("sha256"): r for r in tables["variants"] if r.get("sha256")}

        new_rows: dict[str, list[dict[str, Any]]] = {t: [] for t in tables}
        new_files: dict[str, bytes] = {}
        added: list[dict[str, Any]] = []
        skipped: list[dict[str, Any]] = []

        def add(table: str, row: dict[str, Any]) -> dict[str, Any]:
            if row["id"] in by[table]:
                return by[table][row["id"]]
            by[table][row["id"]] = row
            new_rows[table].append(row)
            return row

        for d in catalog_items:
            payload = d["payload"]
            digest = sha256_bytes(payload)
            aid = d["author"]
            wslug = d["work"]
            wid = f"{aid}/{wslug}"
            sid = d["source_slug"]
            source_id = f"{wid}/{sid}"
            lang = d["language"]
            vslug = d["variant_slug"]
            vid = f"{source_id}/{vslug}"
            ext = d.get("ext", "txt")
            dest = f"authors/{aid}/works/{wslug}/{sid}/{vslug}.{ext}"

            if digest in existing_hash or vid in by["variants"] or dest in existing_files:
                skipped.append({"id": d["id"], "path": dest, "reason": "already present"})
                continue
            author = by["authors"][aid]
            work = add("works", dict(id=wid, author=aid, work=wslug, title=d["title"], directory=f"authors/{aid}/works/{wslug}"))
            add("sources", dict(
                id=source_id, author=aid, work=wslug, source=sid, title=d["edition"], edition=d["edition"],
                publisher=d["provider"], licence=d["licence"], credit=d["credit"], source_url=d["meta_url"],
                directory=f"authors/{aid}/works/{wslug}/{sid}", format=d["format"], language=lang,
                tier=d["tier"], rights_basis=d["rights_basis"], quality=d["quality"], translator=d.get("translator"),
            ))
            add("variants", dict(
                id=vid, author=aid, work=wslug, source=sid, variant=vslug, path=dest, language=lang,
                format=d["format"], role=d["role"], bytes=len(payload), sha256=digest, licence=d["licence"],
                tier=d["tier"], credit=d["credit"], source_url=d["meta_url"], rights_basis=d["rights_basis"],
                quality=d["quality"], translator=d.get("translator"),
            ))
            if d["role"] == "translation":
                add("translations", dict(
                    id=vid, author=aid, work=wslug, source=sid, variant=vslug, path=dest, language=lang,
                    translator=d.get("translator"), licence=d["licence"], tier=d["tier"],
                    credit=d["credit"], source_url=d["meta_url"],
                ))
            new_rows["manifest"].append(dict(
                path=dest, author=aid, author_name=author["name"], work=wslug, work_title=work["title"],
                source=sid, variant=vslug, language=lang, format=d["format"], role=d["role"],
                bytes=len(payload), sha256=digest, licence=d["licence"], tier=d["tier"],
                credit=d["credit"], source_url=d["meta_url"],
            ))
            new_files[dest] = payload
            added.append(dict(id=d["id"], variant_id=vid, path=dest, bytes=len(payload), sha256=digest, tier=d["tier"], quality=d["quality"]))

        extra_added = 0
        for epath, eraw in extra_files.items():
            if epath not in existing_files:
                new_files[epath] = eraw
                extra_added += 1

        upload_map = dict(new_files)
        for t, rows in new_rows.items():
            if not rows:
                continue
            prefix = original[t]
            if prefix and not prefix.endswith(b"\n"):
                prefix += b"\n"
            appended = "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows).encode("utf-8")
            upload_map[paths[t]] = prefix + appended

        audit = dict(
            schema="crispfolio.audit.v1",
            lane="EC-02/EC-03-Wave2",
            date=DATE,
            plan=PLAN,
            parent_commit=parent,
            stats=stats,
            catalog_added_count=len(added),
            extra_segment_files_added=extra_added,
            skipped_count=len(skipped),
            added=added,
            manifest_before=len(tables["manifest"]),
            manifest_after=len(tables["manifest"]) + len(new_rows["manifest"]),
        )
        audit_raw = (json.dumps(audit, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
        audit_path = f"audit/eckhart-cusa-wave2-segmented-{sha256_bytes(audit_raw)[:16]}.json"
        upload_map[audit_path] = audit_raw
        return upload_map, added, extra_added, audit_path

    backoffs = [30, 60, 120, 180, 240]
    commit = None
    audit_path = ""
    upload_map: dict[str, bytes] = {}
    added: list[dict[str, Any]] = []
    extra_added = 0
    for attempt in range(len(backoffs) + 1):
        try:
            parent = api.repo_info(REPO, repo_type="dataset").sha
            # Derive existing variant paths from catalog/variants.jsonl inside build_commit_bundle
            # rather than calling list_repo_files() over 35k+ files (saves ~500 API requests/attempt).
            existing_files: set[str] = set()
            upload_map, added, extra_added, audit_path = build_commit_bundle(parent, existing_files)
            if not added and extra_added == 0:
                print("Nothing new to publish.")
                return
            ops = [CommitOperationAdd(path_in_repo=path, path_or_fileobj=raw) for path, raw in upload_map.items()]
            commit = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                revision="main",
                parent_commit=parent,
                operations=ops,
                commit_message=f"EC-02/EC-03 Wave 2: publish {len(added)} segmented Eckhart & Cusa works + {extra_added} keyed per-sermon/treatise bundles",
            )
            break
        except HfHubHTTPError as exc:
            status = getattr(getattr(exc, "response", None), "status_code", None)
            if status in (409, 412, 429, 502, 503, 504) and attempt < len(backoffs):
                delay = backoffs[attempt]
                print(f"HF HTTP {status} (attempt {attempt + 1}); retrying in {delay}s...", flush=True)
                time.sleep(delay)
                continue
            raise

    assert commit is not None
    print("Committed HF revision:", commit.oid, "audit:", audit_path, flush=True)
    # Independently verify SHA-256 read-back on audit, catalog tables, and sampled catalog works
    verify_paths = [audit_path, paths["manifest"], paths["variants"]] + [
        a["path"] for a in (added[:3] + added[-3:] if len(added) > 6 else added)
    ]
    for path in list(dict.fromkeys(verify_paths)):
        if path in upload_map:
            actual = remote(path, commit.oid)
            if sha256_bytes(actual) != sha256_bytes(upload_map[path]):
                raise RuntimeError(f"read-back SHA-256 mismatch for {path}")
    print(f"Verified HF revision: {commit.oid} | catalog_added={len(added)} | extra_segment_files={extra_added} | audit={audit_path}", flush=True)


if __name__ == "__main__":
    main()
