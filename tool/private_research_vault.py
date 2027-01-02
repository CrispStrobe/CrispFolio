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
    # --- Wave 2 additions: remaining Bibliotheca Augustana & eckhart.de texts + Evans 1924 (EU-uncertain) ---
    {
        "id": "aug-cusanus-autobiographia",
        "author": "nicholas-of-cusa",
        "work": "autobiographia",
        "title": "Autobiographia (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_auto.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "aug-cusanus-de-deo-abscondito",
        "author": "nicholas-of-cusa",
        "work": "de-deo-abscondito",
        "title": "Dialogus de Deo abscondito (Bibliotheca Augustana)",
        "language": "la",
        "encoding": "utf-8",
        "url": "https://www.tha.de/~harsch/Chronologia/Lspost15/Cusa/cus_deus.html",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Bibliotheca Augustana (educational/research only)",
    },
    {
        "id": "eckhartde-reden-der-unterweisung",
        "author": "meister-eckhart",
        "work": "die-rede-der-underscheidunge",
        "title": "Die rede der underscheidunge (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/reden.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-buch-der-goettlichen-troestung",
        "author": "meister-eckhart",
        "work": "buch-der-goettlichen-troestung",
        "title": "Buch der göttlichen Tröstung (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/tbuch.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-von-dem-edeln-menschen",
        "author": "meister-eckhart",
        "work": "von-dem-edeln-menschen",
        "title": "Von dem edeln Menschen (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/edel.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-paradies",
        "author": "meister-eckhart",
        "work": "paradisus-overview",
        "title": "Paradisus anime intelligentis (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/paradies.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-sermones-latini",
        "author": "meister-eckhart",
        "work": "sermones-latini",
        "title": "Sermones Latini overview & excerpts (eckhart.de)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/sermones.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-ecclesiasticus",
        "author": "meister-eckhart",
        "work": "sermones-super-ecclesiastici",
        "title": "Sermones et lectiones super Ecclesiastici (eckhart.de)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/eccli.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-appellatio",
        "author": "meister-eckhart",
        "work": "appellatio-1327",
        "title": "Appellation to the Holy See (1327, eckhart.de)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/appell.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw2",
        "author": "meister-eckhart",
        "work": "predigt-dw2",
        "title": "Predigt DW 2 Intravit Iesus (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p2.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw7",
        "author": "meister-eckhart",
        "work": "predigt-dw7",
        "title": "Predigt DW 7 Populi eius qui in te est (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p7.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw9",
        "author": "meister-eckhart",
        "work": "predigt-dw9",
        "title": "Predigt DW 9 Quasi stella matutina (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p9.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw19",
        "author": "meister-eckhart",
        "work": "predigt-dw19",
        "title": "Predigt DW 19 Sta in porta domus domini (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p19.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw20b",
        "author": "meister-eckhart",
        "work": "predigt-dw20b",
        "title": "Predigt DW 20b Homo quidam fecit cenam magnam (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p20b.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw32",
        "author": "meister-eckhart",
        "work": "predigt-dw32",
        "title": "Predigt DW 32 Consideravit semitas domus suae (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p32.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw33",
        "author": "meister-eckhart",
        "work": "predigt-dw33",
        "title": "Predigt DW 33 (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p33.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw37",
        "author": "meister-eckhart",
        "work": "predigt-dw37",
        "title": "Predigt DW 37 Vir meus servus tuus mortuus est (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p37.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw38",
        "author": "meister-eckhart",
        "work": "predigt-dw38",
        "title": "Predigt DW 38 In illo tempore missus est angelus (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p38.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw43",
        "author": "meister-eckhart",
        "work": "predigt-dw43",
        "title": "Predigt DW 43 Adolescens tibi dico surge (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p43.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-pr-dw70",
        "author": "meister-eckhart",
        "work": "predigt-dw70",
        "title": "Predigt DW 70 Modicum et iam non videbitis me (eckhart.de)",
        "language": "gmh",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/p70.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-sermo-56",
        "author": "meister-eckhart",
        "work": "sermo-56",
        "title": "Sermo LVI (eckhart.de)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/s56.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "eckhartde-sermo-60",
        "author": "meister-eckhart",
        "work": "sermo-60",
        "title": "Sermo LX (eckhart.de)",
        "language": "la",
        "encoding": "latin-1",
        "url": "http://www.eckhart.de/s60.htm",
        "rights_category": "research_only_non_redistributable",
        "source_label": "eckhart.de (research reference copy)",
    },
    {
        "id": "evans-1924-eckhart-vol1-en",
        "author": "meister-eckhart",
        "work": "pfeiffer-translation-evans-1924-vol1",
        "title": "Meister Eckhart by Franz Pfeiffer, Vol. I, tr. C. de B. Evans (London: Watkins, 1924)",
        "language": "en",
        "encoding": "utf-8",
        "plain_text": True,
        "url": "https://archive.org/download/in.ernet.dli.2015.31707/2015.31707.Meister-Eckhart--Vol-1_djvu.txt",
        "rights_category": "research_only_non_redistributable",
        "source_label": "Internet Archive in.ernet.dli.2015.31707 (US-PD 1924; EU translator death year unconfirmed -> kept private only)",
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
    from huggingface_hub.errors import HfHubHTTPError

    backoffs = [30, 60, 120, 180, 240]
    for attempt in range(len(backoffs) + 1):
        try:
            parent = ensure_private_repo(api, repo_id, create_if_missing=create_if_missing)
            existing_files = set(api.list_repo_files(repo_id, repo_type="dataset", revision=parent))

            upload_map: dict[str, bytes] = {}
            if "README.md" not in existing_files:
                upload_map["README.md"] = PRIVATE_VAULT_README.encode("utf-8")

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
            verify_paths = list(upload_map.keys())
            if len(verify_paths) > 40:
                img_keys = [k for k in verify_paths if k.endswith(".jpg")]
                non_img = [k for k in verify_paths if not k.endswith(".jpg")]
                sampled_imgs = [img_keys[0], img_keys[len(img_keys) // 2], img_keys[-1]] if img_keys else []
                verify_paths = list(dict.fromkeys(non_img + sampled_imgs))
            for path in verify_paths:
                expected = upload_map[path]
                actual = Path(
                    hf_hub_download(repo_id, path, repo_type="dataset", revision=commit.oid, token=api.token)
                ).read_bytes()
                if sha256_bytes(actual) != sha256_bytes(expected):
                    raise RuntimeError(f"Read-back SHA-256 mismatch in private vault for {path}")
            return commit.oid, audit_path
        except HfHubHTTPError as exc:
            status = getattr(getattr(exc, "response", None), "status_code", None)
            if status in (409, 412, 429, 502, 503, 504) and attempt < len(backoffs):
                delay = backoffs[attempt]
                print(f"HF HTTP {status} in private vault (attempt {attempt + 1}); retrying in {delay}s...", flush=True)
                time.sleep(delay)
                continue
            raise
    raise RuntimeError("unreachable")


def stage_manuscript_folios(
    registry: dict[str, Any],
    ms_id: str,
    *,
    start: int | None = None,
    end: int | None = None,
    label_regex: str | None = None,
    max_width: int = 1600,
    max_folios: int = 25,
    skip_paths: set[str] | None = None,
    workers: int = 6,
) -> tuple[dict[str, bytes], list[dict[str, Any]]]:
    from concurrent.futures import ThreadPoolExecutor, as_completed

    ms = find_manuscript(registry, ms_id)
    manifest_raw = http_get_bytes(ms["iiif_manifest"])
    manifest = json.loads(manifest_raw.decode("utf-8"))
    canvases = parse_iiif_canvases(manifest)
    selected = select_canvases(canvases, start=start, end=end, label_regex=label_regex)[:max_folios]
    skip_paths = skip_paths or set()

    files: dict[str, bytes] = {}
    entries: list[dict[str, Any]] = []
    now = datetime.now(timezone.utc).isoformat()

    m_path = f"manuscripts/{ms_id}/iiif-manifest.json"
    if m_path not in skip_paths:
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

    todo: list[tuple[dict[str, Any], str, str]] = []
    for c in selected:
        url = iiif_sized_url(c, max_width=max_width)
        if not url:
            continue
        safe_lbl = re.sub(r"[^a-zA-Z0-9._-]+", "_", c["label"]).strip("_") or f"canvas_{c['index']}"
        f_path = f"manuscripts/{ms_id}/folios/{c['index']:04d}_{safe_lbl}.jpg"
        if f_path in skip_paths:
            continue
        todo.append((c, url, f_path))

    def _dl(item: tuple[dict[str, Any], str, str]):
        c, url, f_path = item
        return c, url, f_path, http_get_bytes(url, timeout=90)

    if todo:
        with ThreadPoolExecutor(max_workers=max(1, min(workers, len(todo)))) as pool:
            futs = [pool.submit(_dl, item) for item in todo]
            results_ok: list[tuple[dict[str, Any], str, str, bytes]] = []
            for fut in as_completed(futs):
                try:
                    results_ok.append(fut.result())
                except Exception as exc:
                    print(f"Warn folio fetch failed in {ms_id}: {exc}", flush=True)
            results_ok.sort(key=lambda x: x[0]["index"])
            for c, url, f_path, img_bytes in results_ok:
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
        print(f"Staged {len(results_ok)}/{len(todo)} new folios for {ms_id} ({sum(len(v) for k, v in files.items() if k.endswith('.jpg')):,} bytes)", flush=True)
    return files, entries


def stage_research_texts(only_ids: set[str] | None = None, skip_paths: set[str] | None = None) -> tuple[dict[str, bytes], list[dict[str, Any]], list[dict[str, Any]]]:
    files: dict[str, bytes] = {}
    entries: list[dict[str, Any]] = []
    held: list[dict[str, Any]] = []
    skip_paths = skip_paths or set()
    now = datetime.now(timezone.utc).isoformat()

    for src in RESEARCH_TEXT_SOURCES:
        if only_ids and src["id"] not in only_ids:
            continue
        txt_path = f"research-texts/{src['author']}/{src['id']}.txt"
        raw_path = f"research-texts/{src['author']}/{src['id']}.html"
        if txt_path in skip_paths and (src.get("plain_text") or raw_path in skip_paths):
            continue
        try:
            raw_bytes = http_get_bytes(src["url"], timeout=90)
            decoded = raw_bytes.decode(src.get("encoding", "utf-8"), errors="replace")
            if src.get("plain_text"):
                txt_bytes = (decoded.strip() + "\n").encode("utf-8")
                pairs = [(txt_path, txt_bytes, "research_text_clean")]
            else:
                cleaned = html_to_clean_text(decoded)
                if len(cleaned) < 200:
                    raise ValueError(f"cleaned text too short ({len(cleaned)} chars)")
                txt_bytes = cleaned.encode("utf-8")
                pairs = [(raw_path, raw_bytes, "research_html_raw"), (txt_path, txt_bytes, "research_text_clean")]
            for path, payload, kind in pairs:
                files[path] = payload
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
            print(f"Staged research text {src['id']}: {len(txt_bytes):,} bytes txt", flush=True)
        except Exception as exc:
            print(f"Held research text {src['id']}: {exc}", flush=True)
            held.append({"id": src["id"], "url": src["url"], "reason": str(exc)[:300]})
    return files, entries, held


def build_htr_pagemap(
    ms: dict[str, Any],
    manifest_rows: list[dict[str, Any]],
    image_dir_rel: str = "images",
) -> dict[str, Any]:
    """Build a tool/manuscript_htr.py-compatible page_map.json from private-vault manifest rows."""
    pages: list[dict[str, Any]] = []
    folio_rows = [
        r for r in manifest_rows
        if r.get("kind") == "manuscript_folio_jpeg" and r.get("manuscript_id") == ms["id"]
    ]
    folio_rows.sort(key=lambda r: int(r.get("canvas_index", 0)))
    for r in folio_rows:
        idx = int(r["canvas_index"])
        fname = Path(r["path"]).name
        pages.append(
            {
                "id": f"canvas-{idx:05d}",
                "image": f"{image_dir_rel}/{fname}",
                "canvas": f"{ms['iiif_manifest']}#canvas-{idx}",
                "image_url": r.get("source_url", ""),
                "leaf": r.get("folio_label", str(idx)),
                "rights": ms["image_licence"],
                "attribution": f"{ms['repository']}, {ms['shelfmark']} ({ms['siglum']})",
            }
        )
    return {
        "schema": "crispfolio.htr-pagemap.v1",
        "manuscript_id": ms["id"],
        "shelfmark": ms["shelfmark"],
        "language": ms["language"],
        "source_image_rights_tier": ms["image_rights_tier"],
        "transcription_publish_tier": "tier_a",
        "transcription_licence": "CC0-1.0",
        "pages": pages,
    }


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

    p_codex = sub.add_parser("archive-codex", help="Resumably archive an entire IIIF codex in chunks into the private vault")
    p_codex.add_argument("--id", required=True, help="Manuscript ID from tool/eckhart_cusa_manuscripts.json")
    p_codex.add_argument("--chunk-size", type=int, default=100)
    p_codex.add_argument("--max-width", type=int, default=1200)
    p_codex.add_argument("--workers", type=int, default=6)

    p_htr = sub.add_parser("export-htr-pagemap", help="Download archived folios from private vault and emit tool/manuscript_htr.py page_map.json")
    p_htr.add_argument("--id", required=True, help="Manuscript ID from tool/eckhart_cusa_manuscripts.json")
    p_htr.add_argument("--out-dir", type=Path, required=True, help="Local directory for images/ and page_map.json")
    p_htr.add_argument("--limit", type=int, help="Optional cap on number of folios to download locally")

    p_texts = sub.add_parser("ingest-research-texts", help="Stage research-only scholarly texts into the private vault")
    p_texts.add_argument("--ids", help="Optional comma-separated subset of source IDs")

    sub.add_parser("bootstrap-eckhart-cusa", help="Populate Wave 1 private vault: key BAV Eckhart/Cusa folios + research texts")

    args = ap.parse_args()
    verify_private_target(args.repo, True)

    if args.cmd == "export-htr-pagemap":
        from huggingface_hub import HfApi, hf_hub_download

        reg = load_registry(REGISTRY_PATH)
        ms = find_manuscript(reg, args.id)
        api = HfApi(token=os.environ["HF_TOKEN"])
        parent = ensure_private_repo(api, args.repo, create_if_missing=False)
        manifest_raw = Path(
            hf_hub_download(args.repo, "vault_manifest.jsonl", repo_type="dataset", revision=parent, token=api.token)
        ).read_bytes()
        rows = [json.loads(line) for line in manifest_raw.splitlines() if line.strip()]
        pm = build_htr_pagemap(ms, rows)
        if args.limit:
            pm["pages"] = pm["pages"][: args.limit]
        img_dir = args.out_dir / "images"
        img_dir.mkdir(parents=True, exist_ok=True)
        by_fname = {Path(r["path"]).name: r["path"] for r in rows if r.get("manuscript_id") == ms["id"]}
        for page in pm["pages"]:
            fname = Path(page["image"]).name
            remote_path = by_fname[fname]
            local_raw = Path(
                hf_hub_download(args.repo, remote_path, repo_type="dataset", revision=parent, token=api.token)
            ).read_bytes()
            (img_dir / fname).write_bytes(local_raw)
        pm_path = args.out_dir / "page_map.json"
        pm_path.write_text(json.dumps(pm, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"Exported HTR page_map ({len(pm['pages'])} pages) for {ms['id']} -> {pm_path}", flush=True)
        return

    if args.cmd == "archive-codex":
        from huggingface_hub import HfApi

        reg = load_registry(REGISTRY_PATH)
        ms = find_manuscript(reg, args.id)
        manifest = json.loads(http_get_bytes(ms["iiif_manifest"]).decode("utf-8"))
        total = len(parse_iiif_canvases(manifest))
        api = HfApi(token=os.environ["HF_TOKEN"]) if args.publish else None
        for lo in range(1, total + 1, args.chunk_size):
            hi = min(total, lo + args.chunk_size - 1)
            skip_paths: set[str] = set()
            if api is not None:
                parent = ensure_private_repo(api, args.repo, create_if_missing=args.init)
                skip_paths = set(api.list_repo_files(args.repo, repo_type="dataset", revision=parent))
            files, entries = stage_manuscript_folios(
                reg, args.id, start=lo, end=hi, max_width=args.max_width, max_folios=args.chunk_size,
                skip_paths=skip_paths, workers=args.workers,
            )
            if not files:
                print(f"Chunk {args.id} {lo}-{hi}/{total}: already archived, skipping.", flush=True)
                continue
            if args.publish and api is not None:
                oid, audit_path = commit_to_private_vault(
                    api, args.repo, files, entries,
                    batch_name=f"{args.id}-{lo:04d}-{hi:04d}", create_if_missing=args.init,
                )
                print(f"Verified PRIVATE HF chunk {args.id} {lo}-{hi}/{total} commit={oid} audit={audit_path} files={len(files)}", flush=True)
        return

    files: dict[str, bytes] = {}
    entries: list[dict[str, Any]] = []
    held: list[dict[str, Any]] = []
    batch_name = args.cmd

    skip_existing: set[str] = set()
    if args.publish:
        from huggingface_hub import HfApi
        _api_pre = HfApi(token=os.environ["HF_TOKEN"])
        try:
            _parent = ensure_private_repo(_api_pre, args.repo, create_if_missing=args.init)
            skip_existing = set(_api_pre.list_repo_files(args.repo, repo_type="dataset", revision=_parent))
        except Exception:
            skip_existing = set()

    if args.cmd == "fetch-folios":
        reg = load_registry(REGISTRY_PATH)
        files, entries = stage_manuscript_folios(
            reg, args.id, start=args.start, end=args.end, label_regex=args.label_regex,
            max_width=args.max_width, max_folios=args.max_folios, skip_paths=skip_existing,
        )
        batch_name = f"folios-{args.id}"
    elif args.cmd == "ingest-research-texts":
        only = {s.strip() for s in args.ids.split(",") if s.strip()} if args.ids else None
        files, entries, held = stage_research_texts(only, skip_paths=skip_existing)
        batch_name = "research-texts-wave2"
    elif args.cmd == "bootstrap-eckhart-cusa":
        reg = load_registry(REGISTRY_PATH)
        folio_specs = [
            ("bav-vat-lat-1086", {"label_regex": r"^(116v|117r|117v|221r|221v|222r|222v)$", "max_folios": 12}),
            ("bav-vat-lat-3899", {"label_regex": r"^(123r|123v|124r|124v|125r|125v|126r|126v|127r|127v|128r|128v|129r|129v|130r|130v)$", "max_folios": 20}),
            ("bav-vat-lat-1244", {"label_regex": r"^(1r|1v|2r|2v|3r)$", "max_folios": 6}),
            ("bav-vat-lat-1245", {"label_regex": r"^(1r|1v|2r|2v|3r)$", "max_folios": 6}),
        ]
        for ms_id, kw in folio_specs:
            f_part, e_part = stage_manuscript_folios(reg, ms_id, skip_paths=skip_existing, **kw)
            files.update(f_part)
            entries.extend(e_part)
        t_files, t_entries, held = stage_research_texts(skip_paths=skip_existing)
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

    if not files:
        print("All requested items are already archived in private vault.")
        return

    from huggingface_hub import HfApi

    api = HfApi(token=os.environ["HF_TOKEN"])
    oid, audit_path = commit_to_private_vault(
        api, args.repo, files, entries, batch_name=batch_name, create_if_missing=args.init,
    )
    print(f"Verified PRIVATE HF vault {args.repo} commit={oid} audit={audit_path} files={len(files)} held={len(held)}", flush=True)


if __name__ == "__main__":
    main()

