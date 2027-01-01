#!/usr/bin/env python3
"""Private Research-Only Vault Manager for CrispFolio (HuggingFace private=True).

Stores non-redistributable research-only corpora, study-only digitized
manuscript folios (e.g. BAV DigiVatLib Vat. lat. 1086, 3899, 1244, 1245),
non-commercial manuscript images for HTR, and educational/TDM research texts
in a STRICTLY PRIVATE HuggingFace dataset (`cstr/crispfolio-research-private`).

Safety invariants:
1. REFUSES to upload to `cstr/crispfolio-sources` or ANY non-private repository.
2. Verifies `api.repo_info(repo_id, repo_type="dataset").private is True`
   before EVERY commit (creating the repo with `private=True` if `--init`).
3. Writes an explicit `README.md` banner, append-only `vault_manifest.jsonl`,
   immutable `audit/*.json` receipt, and SHA-256 read-back verification.
4. Only independent `CC0-1.0` / `CC-BY-4.0` transcriptions of 14th/15th-century
   public-domain texts (zero restricted images) may ever be promoted from this
   private vault into public `cstr/crispfolio-sources`.
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from urllib.parse import urljoin
from urllib.request import Request, urlopen

from tool.iiif_manuscript_fetch import (
    REGISTRY_PATH,
    find_manuscript,
    iiif_sized_url,
    load_registry,
    parse_iiif_canvases,
    select_canvases,
)

DEFAULT_PRIVATE_REPO = "cstr/crispfolio-research-private"
FORBIDDEN_PUBLIC_REPOS = frozenset({"cstr/crispfolio-sources"})
UA = {
    "User-Agent": "CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio; private scholarly research)",
    "Accept": "text/html, application/ld+json, application/json;q=0.9, */*;q=0.5",
}

PRIVATE_VAULT_README = """---
pretty_name: CrispFolio Private Research Vault (Non-Redistributable)
license: other
---

# CrispFolio Private Research-Only Vault (`private=true`)

> **WARNING — DO NOT MAKE THIS DATASET PUBLIC.**
>
> This repository stores **non-redistributable research-only assets** solely for
> private scholarly study, philological verification, and HTR/OCR transcription:
>
> - Study-only manuscript folios (e.g., BAV DigiVatLib `Vat. lat. 1086`, `3899`,
>   `1244`, `1245`) fetched via public IIIF for private HTR/transcription.
> - Non-commercial manuscript folios (`CC-BY-NC-4.0` / Gallica NC) staged for
>   local HTR so restricted images never enter public packs.
> - Research-only scholarly web editions (e.g., Bibliotheca Augustana,
>   `eckhart.de`) archived solely for private research / § 60d UrhG TDM.
>
> **Promotion rule:** Never copy restricted images or non-redistributable texts
> from this vault into public `cstr/crispfolio-sources` or CrispFolio app builds.
> Only **independent `CC0-1.0` / `CC-BY-4.0` diplomatic or HTR transcriptions**
> of 14th/15th-century public-domain texts (with zero restricted images bundled)
> may be promoted to the public corpus.
"""

# Curated research-only scholarly pages (private vault ONLY — never public HF).
RESEARCH_TEXT_SOURCES: list[dict[str, Any]] = [
    # --- Bibliotheca Augustana (Meister Eckhart & Nicholas of Cusa) ---
    {
        "id": "aug-eckhart-quaestiones-parisienses",
        "author": "meister-eckhart",
        "work": "quaestiones-parisienses",
        "title": "Quaestiones Parisienses una cum quaestione magistri Consalvi",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost14/Echardus/ech_qu00.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (ed. Geyer LW V via B. Mojsisch; educational/research only)",
    },
    {
        "id": "aug-cusanus-de-mathematica-perfectione",
        "author": "nicholas-of-cusa",
        "work": "de-mathematica-perfectione",
        "title": "De mathematica perfectione",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_math.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-vaterunser-auslegung-de",
        "author": "nicholas-of-cusa",
        "work": "vaterunser-auslegung",
        "title": "Auslegung des Vaterunsers (Sermo XXIV, 15th-c. German)",
        "language": "de",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/germanica/Chronologie/15Jh/Nikolaus/nik_ausl.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-fragmenta",
        "author": "nicholas-of-cusa",
        "work": "fragmenta-augustana",
        "title": "Fragmenta & Excerpta (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_frag.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-apologia",
        "author": "nicholas-of-cusa",
        "work": "apologia-doctae-ignorantiae",
        "title": "Apologia doctae ignorantiae (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_apol.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-de-beryllo",
        "author": "nicholas-of-cusa",
        "work": "de-beryllo",
        "title": "De beryllo (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_bery.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-trialogus-de-possest",
        "author": "nicholas-of-cusa",
        "work": "trialogus-de-possest",
        "title": "Trialogus de possest (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_tria.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-de-apice-theoriae",
        "author": "nicholas-of-cusa",
        "work": "de-apice-theoriae",
        "title": "De apice theoriae (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_theo.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    # --- eckhart.de (Meister Eckhart primary witness transcriptions & trial records) ---
    {
        "id": "eckhartde-bulle-in-agro-dominico",
        "author": "meister-eckhart",
        "work": "in-agro-dominico-1329",
        "title": "Papal Bull In agro dominico (27 March 1329)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/bulle.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-votum-avignon",
        "author": "meister-eckhart",
        "work": "votum-avenionense-1328",
        "title": "Avignon Commission Votum on 28 Articles (Vat. lat. 3899)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/votum.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-protestatio-1327",
        "author": "meister-eckhart",
        "work": "protestatio-1327",
        "title": "Cologne Public Protestation (13 February 1327)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/protest.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-opus-tripartitum-prologi",
        "author": "meister-eckhart",
        "work": "opus-tripartitum-prologi",
        "title": "Opus tripartitum Prologues & Overview",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/opus.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-collatio-sententiarum",
        "author": "meister-eckhart",
        "work": "collatio-in-libros-sententiarum",
        "title": "Collatio in libros Sententiarum (Principium)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/collatio.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-granum-sinapis",
        "author": "meister-eckhart",
        "work": "granum-sinapis",
        "title": "Granum sinapis (MHG poem & Latin commentary)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/granum.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-quaestio",
        "author": "meister-eckhart",
        "work": "quaestiones-parisienses-overview",
        "title": "Quaestiones Parisienses (eckhart.de witness notes & excerpts)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/quaestio.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
]


class PrivateVaultSecurityError(PermissionError):
    """Raised if an upload targets a public or forbidden HuggingFace dataset."""


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def verify_private_target(repo_id: str, is_private: bool | None) -> None:
    if repo_id.strip() in FORBIDDEN_PUBLIC_REPOS:
        raise PrivateVaultSecurityError(
            f"REFUSED: {repo_id!r} is a public CrispFolio corpus repository and cannot receive research-only assets."
        )
    if is_private is not True:
        raise PrivateVaultSecurityError(
            f"REFUSED: target repository {repo_id!r} is NOT private (private={is_private!r}). "
            "Research-only assets may ONLY be uploaded to a verified private HuggingFace dataset."
        )


def html_to_clean_text(raw_html: str) -> str:
    text = re.sub(r"<script[^>]*>.*?</script>", "", raw_html, flags=re.S | re.I)
    text = re.sub(r"<style[^>]*>.*?</style>", "", text, flags=re.S | re.I)
    text = re.sub(r"<head[^>]*>.*?</head>", "", text, flags=re.S | re.I)
    text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
    text = re.sub(r"</(?:p|div|h[1-6]|li|tr|blockquote|table|hr)>", "\n\n", text, flags=re.I)
    text = re.sub(r"<[^>]+>", "", text)
    text = html.unescape(text)
    lines = [re.sub(r"[ \t]+", " ", line).strip() for line in text.splitlines()]
    cleaned = "\n".join(lines)
    cleaned = re.sub(r"\n{3,}", "\n\n", cleaned).strip()
    return cleaned + "\n" if cleaned else ""


def http_get_bytes(url: str, timeout: int = 60) -> bytes:
    last_err: Exception | None = None
    for attempt in range(3):
        try:
            with urlopen(Request(url, headers=UA), timeout=timeout) as resp:
                return resp.read()
        except Exception as exc:
            last_err = exc
            if getattr(exc, "code", None) in (401, 403, 404):
                break
            if attempt < 2:
                time.sleep(2 ** attempt)
    assert last_err is not None
    raise last_err


def ensure_private_repo(api: Any, repo_id: str, create_if_missing: bool = False) -> str:
    verify_private_target(repo_id, True)  # First check against forbidden public list
    try:
        info = api.repo_info(repo_id, repo_type="dataset")
    except Exception:
        if not create_if_missing:
            raise
        api.create_repo(repo_id=repo_id, repo_type="dataset", private=True, exist_ok=True)
        info = api.repo_info(repo_id, repo_type="dataset")
    verify_private_target(repo_id, getattr(info, "private", False))
    return info.sha


def commit_to_private_vault(
    api: Any,
    repo_id: str,
    files: dict[str, bytes],
    manifest_entries: list[dict[str, Any]],
    batch_name: str,
    create_if_missing: bool = False,
) -> tuple[str, str]:
    from huggingface_hub import CommitOperationAdd, hf_hub_download

    parent = ensure_private_repo(api, repo_id, create_if_missing=create_if_missing)
    existing_files = set(api.list_repo_files(repo_id, repo_type="dataset", revision=parent))

    upload_map: dict[str, bytes] = {}
    if "README.md" not in existing_files:
        upload_map["README.md"] = PRIVATE_VAULT_README.encode("utf-8")

    # Read existing vault_manifest.jsonl if present
    existing_manifest_raw = b""
    existing_paths: set[str] = set()
    if "vault_manifest.jsonl" in existing_files:
        existing_manifest_raw = Path(
            hf_hub_download(repo_id, "vault_manifest.jsonl", repo_type="dataset", revision=parent, token=api.token)
        ).read_bytes()
        for line in existing_manifest_raw.splitlines():
            if line.strip():
                row = json.loads(line)
                if "path" in row:
                    existing_paths.add(row["path"])

    new_manifest_rows: list[dict[str, Any]] = []
    added_summary: list[dict[str, Any]] = []
    for path, raw in files.items():
        if path in existing_files:
            continue
        upload_map[path] = raw
    for entry in manifest_entries:
        if entry["path"] in existing_paths:
            continue
        new_manifest_rows.append(entry)
        added_summary.append(
            {
                "path": entry["path"],
                "bytes": entry["bytes"],
                "sha256": entry["sha256"],
                "rights_category": entry["rights_category"],
            }
        )

    if new_manifest_rows:
        prefix = existing_manifest_raw
        if prefix and not prefix.endswith(b"\n"):
            prefix += b"\n"
        appended = "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in new_manifest_rows).encode("utf-8")
        upload_map["vault_manifest.jsonl"] = prefix + appended

    audit = {
        "schema": "crispfolio.private_vault_audit.v1",
        "repo": repo_id,
        "private_verified": True,
        "batch": batch_name,
        "timestamp_utc": datetime.now(timezone.utc).isoformat(),
        "parent_commit": parent,
        "added_count": len(added_summary),
        "added": added_summary,
    }
    audit_raw = (json.dumps(audit, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    audit_path = f"audit/vault-{batch_name}-{sha256_bytes(audit_raw)[:16]}.json"
    upload_map[audit_path] = audit_raw

    # Final double-check before network write
    info_before = api.repo_info(repo_id, repo_type="dataset")
    verify_private_target(repo_id, getattr(info_before, "private", False))

    ops = [CommitOperationAdd(path_in_repo=p, path_or_fileobj=raw) for p, raw in upload_map.items()]
    commit = api.create_commit(
        repo_id=repo_id,
        repo_type="dataset",
        revision="main",
        parent_commit=parent,
        operations=ops,
        commit_message=f"Private vault ({batch_name}): archive {len(added_summary)} research-only files",
    )
    # Independent SHA-256 read-back verification
    for path, expected in upload_map.items():
        actual = Path(
            hf_hub_download(repo_id, path, repo_type="dataset", revision=commit.oid, token=api.token)
        ).read_bytes()
        if sha256_bytes(actual) != sha256_bytes(expected):
            raise RuntimeError(f"Read-back SHA-256 mismatch in private vault for {path}")
    return commit.oid, audit_path


def stage_manuscript_folios(
    registry: dict[str, Any],
    ms_id: str,
    *,
    start: int | None = None,
    end: int | None = None,
    label_regex: str | None = None,
    max_width: int = 1600,
    max_folios: int = 25,
) -> tuple[dict[str, bytes], list[dict[str, Any]]]:
    ms = find_manuscript(registry, ms_id)
    manifest_raw = http_get_bytes(ms["iiif_manifest"])
    manifest = json.loads(manifest_raw.decode("utf-8"))
    canvases = parse_iiif_canvases(manifest)
    selected = select_canvases(canvases, start=start, end=end, label_regex=label_regex)[:max_folios]

    files: dict[str, bytes] = {}
    entries: list[dict[str, Any]] = []
    now = datetime.now(timezone.utc).isoformat()

    # Store IIIF manifest JSON for reproducible canvas coordinates
    m_path = f"manuscripts/{ms_id}/iiif-manifest.json"
    files[m_path] = manifest_raw
    entries.append(
        {
            "path": m_path,
            "kind": "iiif_manifest",
            "manuscript_id": ms_id,
            "author": ms["author"],
            "shelfmark": ms["shelfmark"],
            "source_url": ms["iiif_manifest"],
            "rights_category": ms["image_rights_tier"],
            "bytes": len(manifest_raw),
            "sha256": sha256_bytes(manifest_raw),
            "fetched_at": now,
        }
    )

    for c in selected:
        url = iiif_sized_url(c, max_width=max_width)
        if not url:
            continue
        img_bytes = http_get_bytes(url, timeout=90)
        safe_lbl = re.sub(r"[^a-zA-Z0-9._-]+", "_", c["label"]).strip("_") or f"canvas_{c['index']}"
        f_path = f"manuscripts/{ms_id}/folios/{c['index']:04d}_{safe_lbl}.jpg"
        files[f_path] = img_bytes
        entries.append(
            {
                "path": f_path,
                "kind": "manuscript_folio_jpeg",
                "manuscript_id": ms_id,
                "author": ms["author"],
                "shelfmark": ms["shelfmark"],
                "canvas_index": c["index"],
                "folio_label": c["label"],
                "source_url": url,
                "rights_category": ms["image_rights_tier"],
                "bytes": len(img_bytes),
                "sha256": sha256_bytes(img_bytes),
                "fetched_at": now,
            }
        )
        print(f"Staged folio {ms_id} #{c['index']} ({c['label']}): {len(img_bytes):,} bytes", flush=True)
    return files, entries


def stage_research_texts(only_ids: set[str] | None = None) -> tuple[dict[str, bytes], list[dict[str, Any]], list[dict[str, Any]]]:
    files: dict[str, bytes] = {}
    entries: list[dict[str, Any]] = []
    held: list[dict[str, Any]] = []
    now = datetime.now(timezone.utc).isoformat()

    for src in RESEARCH_TEXT_SOURCES:
        if only_ids and src["id"] not in only_ids:
            continue
        try:
            raw_html = http_get_bytes(src["url"], timeout=45)
            decoded = raw_html.decode(src.get("encoding", "utf-8"), errors="replace")
            cleaned = html_to_clean_text(decoded)
            if len(cleaned) < 200:
                raise ValueError(f"cleaned text too short ({len(cleaned)} chars)")
            raw_path = f"research-texts/{src['author']}/{src['id']}.html"
            txt_path = f"research-texts/{src['author']}/{src['id']}.txt"
            txt_bytes = cleaned.encode("utf-8")
            files[raw_path] = raw_html
            files[txt_path] = txt_bytes
            for path, payload, kind in ((raw_path, raw_html, "research_html_raw"), (txt_path, txt_bytes, "research_text_clean")):
                entries.append(
                    {
                        "path": path,
                        "kind": kind,
                        "id": src["id"],
                        "author": src["author"],
                        "work": src["work"],
                        "title": src["title"],
                        "language": src["language"],
                        "source_url": src["url"],
                        "source_label": src["source_label"],
                        "rights_category": src["rights_category"],
                        "bytes": len(payload),
                        "sha256": sha256_bytes(payload),
                        "fetched_at": now,
                    }
                )
            print(f"Staged research text {src['id']}: {len(txt_bytes):,} bytes txt ({len(raw_html):,} B html)", flush=True)
        except Exception as exc:
            print(f"Held research text {src['id']}: {exc}", flush=True)
            held.append({"id": src["id"], "url": src["url"], "reason": str(exc)[:300]})
    return files, entries, held


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--repo", default=DEFAULT_PRIVATE_REPO, help="Private HF dataset ID (must have private=True)")
    ap.add_argument("--init", action="store_true", help="Create the private HF dataset if it does not yet exist")
    ap.add_argument("--publish", action="store_true", help="Commit staged files to the private HF vault")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_folios = sub.add_parser("fetch-folios", help="Stage IIIF manuscript folios into the private vault")
    p_folios.add_argument("--id", required=True, help="Manuscript ID from tool/eckhart_cusa_manuscripts.json")
    p_folios.add_argument("--start", type=int)
    p_folios.add_argument("--end", type=int)
    p_folios.add_argument("--label-regex")
    p_folios.add_argument("--max-width", type=int, default=1600)
    p_folios.add_argument("--max-folios", type=int, default=25)

    p_texts = sub.add_parser("ingest-research-texts", help="Stage research-only scholarly texts into the private vault")
    p_texts.add_argument("--ids", help="Optional comma-separated subset of source IDs")

    sub.add_parser("bootstrap-eckhart-cusa", help="Populate Wave 1 private vault: key BAV Eckhart/Cusa folios + research texts")

    args = ap.parse_args()
    verify_private_target(args.repo, True)

    files: dict[str, bytes] = {}
    entries: list[dict[str, Any]] = []
    held: list[dict[str, Any]] = []
    batch_name = args.cmd

    if args.cmd == "fetch-folios":
        reg = load_registry(REGISTRY_PATH)
        files, entries = stage_manuscript_folios(
            reg,
            args.id,
            start=args.start,
            end=args.end,
            label_regex=args.label_regex,
            max_width=args.max_width,
            max_folios=args.max_folios,
        )
        batch_name = f"folios-{args.id}"
    elif args.cmd == "ingest-research-texts":
        only = {s.strip() for s in args.ids.split(",") if s.strip()} if args.ids else None
        files, entries, held = stage_research_texts(only)
        batch_name = "research-texts"
    elif args.cmd == "bootstrap-eckhart-cusa":
        reg = load_registry(REGISTRY_PATH)
        # 1. Key BAV study-only folios for Eckhart Parisian Questions, Avignon Votum, and Cusa Sermones pilots
        folio_specs = [
            ("bav-vat-lat-1086", {"label_regex": r"^(116v|117r|117v|221r|221v|222r|222v)$", "max_folios": 12}),
            ("bav-vat-lat-3899", {"label_regex": r"^(123r|123v|124r|124v|125r|125v|126r|126v|127r|127v|128r|128v|129r|129v|130r|130v)$", "max_folios": 20}),
            ("bav-vat-lat-1244", {"label_regex": r"^(1r|1v|2r|2v|3r)$", "max_folios": 6}),
            ("bav-vat-lat-1245", {"label_regex": r"^(1r|1v|2r|2v|3r)$", "max_folios": 6}),
        ]
        for ms_id, kw in folio_specs:
            f_part, e_part = stage_manuscript_folios(reg, ms_id, **kw)
            files.update(f_part)
            entries.extend(e_part)
        # 2. Research-only scholarly web texts (Bibliotheca Augustana + eckhart.de)
        t_files, t_entries, held = stage_research_texts()
        files.update(t_files)
        entries.extend(t_entries)
        batch_name = "eckhart-cusa-wave1"

    if not args.publish:
        print(
            json.dumps(
                {
                    "published": False,
                    "target_repo": args.repo,
                    "staged_files": len(files),
                    "total_bytes": sum(len(b) for b in files.values()),
                    "held": held,
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return

    from huggingface_hub import HfApi

    api = HfApi(token=os.environ["HF_TOKEN"])
    oid, audit_path = commit_to_private_vault(
        api,
        args.repo,
        files,
        entries,
        batch_name=batch_name,
        create_if_missing=args.init,
    )
    print(f"Verified PRIVATE HF vault {args.repo} commit={oid} audit={audit_path} files={len(files)} held={len(held)}", flush=True)


if __name__ == "__main__":
    main()
