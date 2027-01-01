#!/usr/bin/env python3
"""Mirror verified structured dictionary sources into cstr/crispfolio-sources.

The source bytes are preserved verbatim under `lexicons/` with a metadata record.
Publishing is guarded by the current parent, refuses to replace a different payload,
and verifies every uploaded file by read-back.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import socket
from pathlib import Path
from urllib.request import Request, urlopen

# On hosts where IPv6 is advertised but unreachable, Python prefers IPv6 and
# hangs while curl falls back to IPv4. Prefer IPv4 for this staging tool.
_orig_getaddrinfo = socket.getaddrinfo
socket.getaddrinfo = lambda *a, **k: [
    x for x in _orig_getaddrinfo(*a, **k) if x[0] == socket.AF_INET
]

ROOT = Path(__file__).resolve().parent.parent
STAGE = ROOT / "build/hf-crispfolio-sources"
REPO = "cstr/crispfolio-sources"
RECEIPT = ROOT / "tool/lexicon_sources_published.json"

SOURCES = {
    "abbott-smith": {
        "title": "Abbott-Smith, A Manual Greek Lexicon of the New Testament (1922)",
        "language": "grc",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "G. Abbott-Smith, A Manual Greek Lexicon of the New Testament (Edinburgh 1922); TEI by the Translatable Exegetical Tools contributors; public domain",
        "repository": "translatable-exegetical-tools/Abbott-Smith",
        "revision": "8c00cb244761aa23659421a8cbbbf7a3b27b7d59",
        "file": "abbott-smith.tei.xml",
        "byte_length": 5698817,
        "sha256": "99821bee411626b4aa3e674040297b54b267eff86cb4f9b7ef69a8bdb18b6f90",
        "extra": [("README.md", "README.md")],
    },
    "hebrew-strong": {
        "title": "Open Scriptures HebrewStrong (Strong's Hebrew and Aramaic Dictionary)",
        "language": "hbo",
        "tier": "A",
        "licence": "CC-BY-4.0",
        "attribution": "Open Scriptures Hebrew Bible Project, CC BY 4.0; Strong's Hebrew Dictionary text public domain",
        "repository": "openscriptures/HebrewLexicon",
        "revision": "21c9add13bc727d3a951361778e97e3ff7afd1ce",
        "file": "HebrewStrong.xml",
        "byte_length": 2749042,
        "sha256": "a628f4f89f8bdaf2483fd3faf1abc8653cc6717758dfc9f24beb7571d9bdd0c4",
        "extra": [("readme.md", "README.md")],
    },
    "gesenius-buhl-index-de": {
        "title": "Gesenius–Buhl 1915 German–Hebrew and Aramaic Index (reverse index)",
        "language": "de",
        "tier": "A",
        "licence": "CC-BY-4.0",
        "attribution": "Gesenius–Buhl, Hebräisches und aramäisches Handwörterbuch über das Alte Testament, 17th ed. (Leipzig 1915); index by Friedrich Oswald Kramer, reviewed by A. Walther. Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0.",
        "source": "https://github.com/matt1260/rbt-hebrew-lexicons/releases/tag/v2.0.0",
        "revision": "v2.0.0; gesenius_buhl.jsonl.gz SHA-256 ba98505d38cb87295e8b94d602ff5c6d2a7aa6dfc78d07139661fde10d727723",
        "local_main": "build/rbt-extra/gesenius_buhl.jsonl.gz",
        "file": "gesenius_buhl.jsonl.gz",
        "name": "gesenius_buhl.jsonl.gz",
        "byte_length": 5821890,
        "sha256": "ba98505d38cb87295e8b94d602ff5c6d2a7aa6dfc78d07139661fde10d727723",
        "local_extra": [
            ("build/rbt-extra/README.md", "README.md"),
            ("build/rbt-extra/LICENSE", "LICENSE"),
            ("build/rbt-extra/gesenius-index-de.xml", "gesenius-index-de.xml"),
        ],
        "notes": "Tier A CC BY 4.0. Reverse index extracted from the index section of RBT gesenius_buhl.jsonl.gz by tool/gesenius_index.py: 7,071 German headwords with Hebrew/Aramaic references and page/scan notes; empty rows and the section title omitted. Same raw parent table is mirrored at lexicons/a/gesenius-buhl/; pack packs/gesenius-buhl-index-de.folio.gz built by tool/gesenius_index_pack.dart.",
    },
    "horae-latinae": {
        "title": "Robert Ogilvie, Horae Latinae: Studies in Synonyms and Syntax (1901), Internet Archive OCR and candidates",
        "language": "en",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "Robert Ogilvie, Horae Latinae: Studies in Synonyms and Syntax, edited by Alexander Souter (London/New York: Longmans, Green, 1901), public domain; OCR from Internet Archive item horaelatinaestud00ogilrich; heuristic article extraction by CrispFolio, needs_review.",
        "source": "https://archive.org/details/horaelatinaestud00ogilrich",
        "revision": "Internet Archive OCR SHA-256 771e5575f0902d1a9634ed4a79daa44c952ad5a0ddb51e081424e0569d82e51a",
        "local_main": "build/horae/horae-ocr.txt",
        "file": "horae-ocr.txt",
        "name": "horae-ocr.txt",
        "byte_length": 1044521,
        "sha256": "771e5575f0902d1a9634ed4a79daa44c952ad5a0ddb51e081424e0569d82e51a",
        "local_extra": [
            ("build/horae/horae-latinae.xml", "horae-latinae.xml"),
        ],
        "notes": "Tier A public-domain 1901 print. Raw IA OCR preserved; tool/horae.py extracts 462 English-headword articles (Latin synonym/syntax usage, citations), all marked needs_review. It is an English-headword reference, not a Latin→English dictionary. Pack packs/horae-latinae.folio.gz built by tool/horae_pack.dart.",
    },
    "bdb-unabridged": {
        "title": "Brown-Driver-Briggs Hebrew and English Lexicon (unabridged), public-domain transcription",
        "language": "hbo",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "Francis Brown, S. R. Driver and Charles A. Briggs, A Hebrew and English Lexicon of the Old Testament (Oxford: Clarendon Press, 1906), public domain. Unabridged transcription by Tim Morton (Bible Analyzer), revised/formatted by Eliran Wong, public-domain document.",
        "source": "https://github.com/eliranwong/unabridged-BDB-Hebrew-lexicon",
        "revision": "6e8326c6884f8ef1399c7a365d660da9bb9e2d01 (2018-11-24)",
        "local_main": "build/bdb-unabridged/unabridged-BDB-Hebrew-lexicon.csv.zip",
        "file": "unabridged-BDB-Hebrew-lexicon.csv.zip",
        "name": "unabridged-BDB-Hebrew-lexicon.csv.zip",
        "byte_length": 6735645,
        "sha256": "056276bd606cb394a8b5026dfd3401c3a8e27e9d3f858e45a20a48ce520a98e6",
        "local_extra": [
            ("build/bdb-unabridged/README.md", "README.md"),
            ("build/bdb-unabridged/bdb-unabridged.xml", "bdb-unabridged.xml"),
        ],
        "notes": "Tier A public-domain BDB (1906) unabridged transcription; HTML reduced to plain Unicode text by tool/bdb_unabridged.py, 10,022 entries with Strong numbers where supplied; not independently collated against print. Raw CSV zip and generated TEI mirrored; pack packs/bdb-unabridged.folio.gz built by tool/bdb_unabridged_pack.dart. Separate from the skeletal OpenScriptures bdb entry.",
    },
    "gesenius-hebrew-en": {
        "title": "Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857), full yesudas transcription",
        "language": "hbo",
        "tier": "A",
        "licence": "MIT",
        "attribution": "Wilhelm Gesenius, A Hebrew and Chaldee Lexicon to the Old Testament Scriptures, translated by Samuel Prideaux Tregelles (1857), public domain. Transcription distributed in yesudas/bible-dictionary-app commit da1cd42f36dc75affa0dae8ff8b43972b1c08c7e, MIT License; source wordofgod.in.",
        "source": "https://github.com/yesudas/bible-dictionary-app/tree/da1cd42f36dc75affa0dae8ff8b43972b1c08c7e/gesenius-hebrew-dictionary",
        "revision": "da1cd42f36dc75affa0dae8ff8b43972b1c08c7e (2026-10-01); 8,642 source words, one empty letter row",
        "local_main": "build/gesenius-hebrew-data.tar.gz",
        "file": "gesenius-hebrew-data.tar.gz",
        "name": "gesenius-hebrew-data.tar.gz",
        "byte_length": 3134758,
        "sha256": "017a99a0d5673fd45b80d1bf590fc9b9a48a530324af4ce040fccc994d3ffbe8",
        "local_extra": [
            ("build/yesudas/gesenius-hebrew-full.xml", "gesenius-hebrew-full.xml"),
            ("build/yesudas/LICENSE", "LICENSE"),
            ("build/yesudas/README.md", "README.md"),
        ],
        "notes": "Tier A: printed 1857 Tregelles text public domain; repo code/data under MIT (LICENSE mirrored). Raw archive includes exact yesudas gesenius-hebrew-dictionary files, LICENSE and README. Full HTML entries converted by tool/gesenius_full.py, 8,641 nonempty entries (one empty פ row omitted); not independently collated against print. Pack packs/gesenius-hebrew-en.folio.gz built by tool/gesenius_full_pack.dart.",
    },
    "fuerst-1867": {
        "title": "Julius Fürst, A Hebrew & Chaldee Lexicon to the Old Testament (trans. Samuel Davidson, 1867), full RBT transcription",
        "language": "hbo",
        "tier": "A",
        "licence": "CC-BY-4.0",
        "attribution": "Printed work public domain; transcription and data by Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0.",
        "source": "https://github.com/matt1260/rbt-hebrew-lexicons/releases/tag/v2.0.0",
        "revision": "v2.0.0 (2026-12-26); fuerst.jsonl.gz SHA-256 d06429c89548fbb46a9436e6490a4d34e244d0fbde80103de5895e37aefe7355",
        "local_main": "build/rbt-extra/fuerst.jsonl.gz",
        "file": "fuerst.jsonl.gz",
        "name": "fuerst.jsonl.gz",
        "byte_length": 5368278,
        "sha256": "d06429c89548fbb46a9436e6490a4d34e244d0fbde80103de5895e37aefe7355",
        "local_extra": [
            ("build/rbt-extra/README.md", "README.md"),
            ("build/rbt-extra/LICENSE", "LICENSE"),
            ("build/rbt-extra/CITATION.cff", "CITATION.cff"),
            ("build/rbt-extra/out/fuerst-1867.xml", "fuerst-1867.xml"),
        ],
        "notes": "RBT full-text transcription (CC BY 4.0) of Fürst 1867, 12,293 entries (11,443 Hebrew, 850 Aramaic; 1,094 cross-references). Raw table and generated TEI mirrored; release zip already mirrored with gesenius-buhl. Pack packs/fuerst-1867-en.folio.gz built by tool/rbt_extra_pack.dart.",
    },
    "gesenius-tregelles-1857": {
        "title": "Wilhelm Gesenius, Hebrew and Chaldee Lexicon to the Old Testament Scriptures (trans. S. P. Tregelles, 1857), RBT short extracts",
        "language": "hbo",
        "tier": "A",
        "licence": "CC-BY-4.0",
        "attribution": "Printed work public domain; transcription and data by Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0.",
        "source": "https://github.com/matt1260/rbt-hebrew-lexicons/releases/tag/v2.0.0",
        "revision": "v2.0.0 (2026-12-26); gesenius_tregelles.jsonl.gz SHA-256 342edf9740dd6a1b0df86bc2096c574f9575740d42e9aac91f16c2621203d5b8",
        "local_main": "build/rbt-extra/gesenius_tregelles.jsonl.gz",
        "file": "gesenius_tregelles.jsonl.gz",
        "name": "gesenius_tregelles.jsonl.gz",
        "byte_length": 606681,
        "sha256": "342edf9740dd6a1b0df86bc2096c574f9575740d42e9aac91f16c2621203d5b8",
        "local_extra": [
            ("build/rbt-extra/README.md", "README.md"),
            ("build/rbt-extra/LICENSE", "LICENSE"),
            ("build/rbt-extra/CITATION.cff", "CITATION.cff"),
            ("build/rbt-extra/out/gesenius-tregelles-1857.xml", "gesenius-tregelles-1857.xml"),
        ],
        "notes": "RBT short extracts (7,506 entries, all unchecked/needs_review, CC BY 4.0), not full articles; consult the page scans. Raw table and generated TEI mirrored; release zip already mirrored with gesenius-buhl. Pack packs/gesenius-tregelles-en.folio.gz built by tool/rbt_extra_pack.dart.",
    },
    "doederlein-synonymes": {
        "title": "Döderlein’s Hand-book of Latin Synonymes (Project Gutenberg #33197, 1875 translation)",
        "language": "la",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "Ludwig von Doederlein, Döderlein’s Hand-book of Latin Synonymes, translated by Henry Hamilton Arnold, with an introduction by Samuel H. Taylor (Andover: Warren F. Draper, 1875). Project Gutenberg eBook #33197; public domain in the USA.",
        "source": "https://www.gutenberg.org/ebooks/33197",
        "revision": "Project Gutenberg eBook #33197; text SHA-256 213e18ea524e5f79eedb39da338c4d2bcef43d9de57b566786709bb18f9b0054",
        "local_main": "build/doederlein/33197-0.txt",
        "file": "33197-0.txt",
        "name": "33197-0.txt",
        "byte_length": 579151,
        "sha256": "213e18ea524e5f79eedb39da338c4d2bcef43d9de57b566786709bb18f9b0054",
        "local_extra": [
            ("build/doederlein/doederlein-1875.xml", "doederlein-1875.xml"),
        ],
        "notes": "Tier A public-domain Project Gutenberg text (US public domain; PG trademark/licence header retained verbatim). Converted by tool/doederlein.py into 3,535 synonym-headed entries (594 main articles plus redirects; each synonym heading points to the article). Pack packs/doederlein-synonymes.folio.gz built by tool/doederlein_pack.dart.",
    },
    "ingerslev-1853": {
        "title": "C. F. Ingerslev, Lateinisch-deutsches Schulwörterbuch (Braunschweig 1853), ETH OCR and candidate extraction",
        "language": "la",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "C. F. Ingerslev, Lateinisch-deutsches Schulwörterbuch (Braunschweig: Friedrich Vieweg und Sohn, 1853). ETH-Bibliothek Zürich, Rar 43608, Public Domain Mark 1.0; OCR from e-rara; heuristic candidate extraction by CrispFolio, needs_review.",
        "source": "https://www.e-rara.ch/zut/content/titleinfo/26789026",
        "revision": "ETH OCR text SHA-256 6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d",
        "local_main": "build/ingerslev/ingerslev_ocr.txt",
        "file": "ingerslev_ocr.txt",
        "name": "ingerslev_ocr.txt",
        "byte_length": 4510246,
        "sha256": "6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d",
        "local_extra": [
            ("build/ingerslev/ingerslev-ocr-candidates.jsonl", "ingerslev-ocr-candidates.jsonl"),
            ("build/ingerslev/ingerslev-1853.xml", "ingerslev-1853.xml"),
        ],
        "notes": "Tier A public-domain print; raw ETH OCR preserved. Candidate extraction by tool/ingerslev.py yields 21,169 heuristic entries, marked needs_review; OCR page markers/line numbers retained, but boundaries and page tracking are approximate. Pack packs/ingerslev-de.folio.gz built by tool/ingerslev_pack.dart.",
    },
    "dehkhoda-fa-en": {
        "title": "Dehkhoda Persian–English Lexicon (Maani/Dehkhoda-Lexicon, AI-assisted synonyms and glosses)",
        "language": "fa",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Ali-Akbar Dehkhoda (Dehkhoda Dictionary); Maani/Dehkhoda-Lexicon, curated with AI-assisted English translations, CC BY-SA 4.0",
        "source": "https://huggingface.co/datasets/Maani/Dehkhoda-Lexicon",
        "revision": "201a7147736f15d8464cbb590f51a7e3449e76c0",
        "local_main": "build/dehkhoda/Dehkhoda_Lexicon.json",
        "file": "Dehkhoda_Lexicon.json",
        "byte_length": 9913321,
        "sha256": "530fb457e4054b3d30abf8f627bade0153927155a0a44efba3127ddb224e4bdf",
        "local_extra": [
            ("build/dehkhoda/README.md", "README.md"),
            ("build/dehkhoda/dehkhoda-fa-en.xml", "dehkhoda-fa-en.xml"),
        ],
        "notes": "Tier B CC BY-SA 4.0, download-only, omitted from store builds. Rawn JSON and README mirrored verbatim; generated TEI by tool/dehkhoda.py from 19,895 rows. English translations are AI-assisted and the rows are synonym/antonym glosses, not full Dehkhoda definitions; pack packs/dehkhoda-fa-en.folio.gz is built by tool/dehkhoda_pack.dart.",
    },
    "freedict-deu-lat": {
        "title": "German–Latin FreeDict+WikDict Dictionary",
        "language": "de",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "German–Latin FreeDict+WikDict dictionary created by Karl Bartel from Wiktionary via DBnary; Wiktionary contributors, CC BY-SA 4.0; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/deu-lat/2026.12.07/freedict-deu-lat-2026.12.07.src.tar.xz",
        "revision": "FreeDict 2026.12.07; source archive SHA-256 92b7e52f40610eacdb57ca847e337f5f6a02a070d20e515a7d48dd7029c65775",
        "local_main": "build/freedict3/deu-lat-2026.12.07.src.tar.xz",
        "file": "freedict-deu-lat-2026.12.07.src.tar.xz",
        "byte_length": 699744,
        "sha256": "92b7e52f40610eacdb57ca847e337f5f6a02a070d20e515a7d48dd7029c65775",
        "local_extra": [
            ("build/freedict3/deu-lat/deu-lat/deu-lat.tei", "deu-lat.tei"),
            ("build/freedict3/deu-lat/deu-lat/README", "README"),
            ("build/freedict3/deu-lat/deu-lat/COPYING", "COPYING"),
            ("build/freedict3/deu-lat/deu-lat/ChangeLog", "ChangeLog"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; TEI SHA-256 b7cd56460cebd37af4fc511f1f474aaa76679650efaa5981378de652acdcc073, 11906 entries. Pack packs/freedict-deu-lat.folio.gz built by tool/freedict_pack.dart.",
    },
    "freedict-eng-lat": {
        "title": "English–Latin FreeDict Dictionary",
        "language": "en",
        "tier": "B",
        "licence": "GPL-2.0-or-later",
        "attribution": "English–Latin FreeDict Dictionary converted from the Ergane dictionaries and maintained by FreeDict contributors, GPL-2.0-or-later; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/eng-lat/0.1.2/freedict-eng-lat-0.1.2.src.tar.xz",
        "revision": "FreeDict 0.1.2; source archive SHA-256 b0db480a3984c6fdd3919103bd851aea618bf5d49a861d6d68aa0940dac48bc8",
        "local_main": "build/freedict3/eng-lat-0.1.2.src.tar.xz",
        "file": "freedict-eng-lat-0.1.2.src.tar.xz",
        "byte_length": 102636,
        "sha256": "b0db480a3984c6fdd3919103bd851aea618bf5d49a861d6d68aa0940dac48bc8",
        "local_extra": [
            ("build/freedict3/eng-lat/eng-lat/eng-lat.tei", "eng-lat.tei"),
            ("build/freedict3/eng-lat/eng-lat/COPYING", "COPYING"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; TEI SHA-256 7d702736a2d79fecf2d135e4b604979173420dffe2c25b6bcc1182b74821cc94, 3026 entries. Pack packs/freedict-eng-lat.folio.gz built by tool/freedict_pack.dart.",
    },
    "freedict-ell-deu": {
        "title": "Modern Greek–German FreeDict+WikDict Dictionary",
        "language": "el",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Modern Greek–German FreeDict+WikDict dictionary created by Karl Bartel from Wiktionary via DBnary; Wiktionary contributors, CC BY-SA 4.0; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/ell-deu/2026.12.07/freedict-ell-deu-2026.12.07.src.tar.xz",
        "revision": "FreeDict 2026.12.07; source archive SHA-256 5f539555575918eb1c53523adbbb0786551313e901d8d310ece9f3dd6ea44593",
        "local_main": "build/freedict2/ell-deu-2026.12.07.src.tar.xz",
        "file": "freedict-ell-deu-2026.12.07.src.tar.xz",
        "byte_length": 448212,
        "sha256": "5f539555575918eb1c53523adbbb0786551313e901d8d310ece9f3dd6ea44593",
        "local_extra": [
            ("build/freedict2/ell-deu/ell-deu/ell-deu.tei", "ell-deu.tei"),
            ("build/freedict2/ell-deu/ell-deu/README", "README"),
            ("build/freedict2/ell-deu/ell-deu/COPYING", "COPYING"),
            ("build/freedict2/ell-deu/ell-deu/ChangeLog", "ChangeLog"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; TEI SHA-256 829a2a59c32757e08101b5903335f57b70ac13ca6062d070f3ea64791a28749d, 18605 entries. Pack packs/freedict-ell-deu.folio.gz built by tool/freedict_pack.dart.",
    },
    "freedict-ell-eng": {
        "title": "Modern Greek–English FreeDict+WikDict Dictionary",
        "language": "el",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Modern Greek–English FreeDict+WikDict dictionary created by Karl Bartel from Wiktionary via DBnary; Wiktionary contributors, CC BY-SA 4.0; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/ell-eng/2026.12.07/freedict-ell-eng-2026.12.07.src.tar.xz",
        "revision": "FreeDict 2026.12.07; source archive SHA-256 0c996a6b91351f413eb8c653d773124ac4b162f08b2e12b8ce3212fe9d18046e",
        "local_main": "build/freedict2/ell-eng-2026.12.07.src.tar.xz",
        "file": "freedict-ell-eng-2026.12.07.src.tar.xz",
        "byte_length": 818692,
        "sha256": "0c996a6b91351f413eb8c653d773124ac4b162f08b2e12b8ce3212fe9d18046e",
        "local_extra": [
            ("build/freedict2/ell-eng/ell-eng/ell-eng.tei", "ell-eng.tei"),
            ("build/freedict2/ell-eng/ell-eng/README", "README"),
            ("build/freedict2/ell-eng/ell-eng/COPYING", "COPYING"),
            ("build/freedict2/ell-eng/ell-eng/ChangeLog", "ChangeLog"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; TEI SHA-256 692317b811560a5b96cb4598bf9d136ba95f697159272c8d6ffd1c27fc5fb80d, 43252 entries. Pack packs/freedict-ell-eng.folio.gz built by tool/freedict_pack.dart.",
    },
    "freedict-ara-eng": {
        "title": "Arabeyes.org Arabic–English wordlist",
        "language": "ar",
        "tier": "B",
        "licence": "GPL-2.0-or-later",
        "attribution": "Arabeyes.org wordlist, converted to FreeDict TEI by FreeDict contributors, GPL-2.0-or-later; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/ara-eng/0.6.3/ara-eng-0.6.3.src.tar.xz",
        "revision": "FreeDict 0.6.3; source archive SHA-256 17fe0b62bb63fecd0dd180d2370ddec4bf9793f837e8385277c300e39dbcab7e",
        "local_main": "build/freedict/ara-eng-0.6.3.src.tar.xz",
        "file": "ara-eng-0.6.3.src.tar.xz",
        "byte_length": 817392,
        "sha256": "17fe0b62bb63fecd0dd180d2370ddec4bf9793f837e8385277c300e39dbcab7e",
        "local_extra": [
            ("build/freedict/ara-eng/ara-eng/ara-eng.tei", "ara-eng.tei"),
            ("build/freedict/ara-eng/ara-eng/README", "README"),
            ("build/freedict/ara-eng/ara-eng/COPYING", "COPYING"),
            ("build/freedict/ara-eng/ara-eng/AUTHORS", "AUTHORS"),
            ("build/freedict/ara-eng/ara-eng/ChangeLog", "ChangeLog"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; imported TEI has 52996 entries. Pack packs/freedict-ara-eng.folio.gz is built by tool/freedict_pack.dart.",
    },
    "freedict-tur-deu": {
        "title": "Turkish–German FreeDict Dictionary",
        "language": "tr",
        "tier": "B",
        "licence": "GPL-2.0-or-later",
        "attribution": "Turkish–German FreeDict Dictionary derived from the Ergane project and maintained by FreeDict contributors, GPL-2.0-or-later; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/tur-deu/0.2.3/tur-deu-0.2.3.src.tar.xz",
        "revision": "FreeDict 0.2.3; source archive SHA-256 98dfcb8a16cecafd2ee6b23374417122c481dab51bccb0e691fcab307e1042e0",
        "local_main": "build/freedict/tur-deu-0.2.3.src.tar.xz",
        "file": "tur-deu-0.2.3.src.tar.xz",
        "byte_length": 69412,
        "sha256": "98dfcb8a16cecafd2ee6b23374417122c481dab51bccb0e691fcab307e1042e0",
        "local_extra": [
            ("build/freedict/tur-deu/tur-deu/tur-deu.tei", "tur-deu.tei"),
            ("build/freedict/tur-deu/tur-deu/README", "README"),
            ("build/freedict/tur-deu/tur-deu/COPYING", "COPYING"),
            ("build/freedict/tur-deu/tur-deu/AUTHORS", "AUTHORS"),
            ("build/freedict/tur-deu/tur-deu/ChangeLog", "ChangeLog"),
            ("build/freedict/tur-deu/tur-deu/NEWS", "NEWS"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; imported TEI has 941 entries. Pack packs/freedict-tur-deu.folio.gz is built by tool/freedict_pack.dart.",
    },
    "freedict-tur-eng": {
        "title": "Turkish–English FreeDict Dictionary",
        "language": "tr",
        "tier": "B",
        "licence": "GPL-2.0-or-later",
        "attribution": "Turkish–English FreeDict Dictionary derived from the Ergane project and maintained by FreeDict contributors, GPL-2.0-or-later; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/tur-eng/0.3/tur-eng-0.3.src.tar.xz",
        "revision": "FreeDict 0.3; source archive SHA-256 7d3bf41290bb1a085a05bc0d463aad8460347112cf7a53d62ed9694ac4272ffd",
        "local_main": "build/freedict/tur-eng-0.3.src.tar.xz",
        "file": "tur-eng-0.3.src.tar.xz",
        "byte_length": 68924,
        "sha256": "7d3bf41290bb1a085a05bc0d463aad8460347112cf7a53d62ed9694ac4272ffd",
        "local_extra": [
            ("build/freedict/tur-eng/tur-eng/tur-eng.tei", "tur-eng.tei"),
            ("build/freedict/tur-eng/tur-eng/README", "README"),
            ("build/freedict/tur-eng/tur-eng/COPYING", "COPYING"),
            ("build/freedict/tur-eng/tur-eng/AUTHORS", "AUTHORS"),
            ("build/freedict/tur-eng/tur-eng/ChangeLog", "ChangeLog"),
            ("build/freedict/tur-eng/tur-eng/NEWS", "NEWS"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; imported TEI has 1026 entries. Pack packs/freedict-tur-eng.folio.gz is built by tool/freedict_pack.dart.",
    },
    "freedict-ell-lat": {
        "title": "Modern Greek–Latin FreeDict+WikDict Dictionary",
        "language": "el",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "FreeDict+WikDict Modern Greek–Latin dictionary created by Karl Bartel from Wiktionary via DBnary; Wiktionary contributors, CC BY-SA 4.0; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/ell-lat/2026.12.07/ell-lat-2026.12.07.src.tar.xz",
        "revision": "FreeDict 2026.12.07; source archive SHA-256 cc0fffbddfc85b9d9f64ab5597c784c78004f2159117ab03f7158605af8e479a",
        "local_main": "build/freedict/ell-lat-2026.12.07.src.tar.xz",
        "file": "ell-lat-2026.12.07.src.tar.xz",
        "byte_length": 267496,
        "sha256": "cc0fffbddfc85b9d9f64ab5597c784c78004f2159117ab03f7158605af8e479a",
        "local_extra": [
            ("build/freedict/ell-lat/ell-lat/ell-lat.tei", "ell-lat.tei"),
            ("build/freedict/ell-lat/ell-lat/README", "README"),
            ("build/freedict/ell-lat/ell-lat/COPYING", "COPYING"),
            ("build/freedict/ell-lat/ell-lat/ChangeLog", "ChangeLog"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; imported TEI has 10783 entries. Pack packs/freedict-ell-lat.folio.gz is built by tool/freedict_pack.dart.",
    },
    "freedict-lat-deu": {
        "title": "Sebastian Humenda Latin–German FreeDict Dictionary",
        "language": "la",
        "tier": "B",
        "licence": "GPL-3.0-or-later",
        "attribution": "Sebastian Humenda, Lateinisch-Deutsch FreeDict-Wörterbuch, GPL-3.0-or-later; created from Humenda’s notes; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/lat-deu/1.0.3/lat-deu-1.0.3.src.tar.xz",
        "revision": "FreeDict 1.0.3; source archive SHA-256 01cec93a23d82d15b2df6f711c84779d09fe9d8f9d4faf99662b48c5dd3a53e4",
        "local_main": "build/freedict/lat-deu-1.0.3.src.tar.xz",
        "file": "lat-deu-1.0.3.src.tar.xz",
        "byte_length": 316152,
        "sha256": "01cec93a23d82d15b2df6f711c84779d09fe9d8f9d4faf99662b48c5dd3a53e4",
        "local_extra": [
            ("build/freedict/lat-deu/lat-deu/lat-deu.tei", "lat-deu.tei"),
            ("build/freedict/lat-deu/lat-deu/README", "README"),
            ("build/freedict/lat-deu/lat-deu/COPYING", "COPYING"),
            ("build/freedict/lat-deu/lat-deu/AUTHORS", "AUTHORS"),
            ("build/freedict/lat-deu/lat-deu/ChangeLog", "ChangeLog"),
            ("build/freedict/lat-deu/lat-deu/NEWS", "NEWS"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; imported TEI has 0 entries. Pack packs/freedict-lat-deu.folio.gz is built by tool/freedict_pack.dart.",
    },
    "freedict-lat-eng": {
        "title": "Latin–English FreeDict Dictionary",
        "language": "la",
        "tier": "B",
        "licence": "GPL-2.0-or-later",
        "attribution": "Latin–English FreeDict Dictionary converted from the Ergane dictionaries and maintained by FreeDict contributors, GPL-2.0-or-later; source and licence files mirrored.",
        "source": "https://download.freedict.org/dictionaries/lat-eng/0.1.2/lat-eng-0.1.2.src.tar.xz",
        "revision": "FreeDict 0.1.2; source archive SHA-256 7ecc14bc60fd54a7ed00aa953f1689c57157d1d8129b2c345092c90490d014cc",
        "local_main": "build/freedict/lat-eng-0.1.2.src.tar.xz",
        "file": "lat-eng-0.1.2.src.tar.xz",
        "byte_length": 86584,
        "sha256": "7ecc14bc60fd54a7ed00aa953f1689c57157d1d8129b2c345092c90490d014cc",
        "local_extra": [
            ("build/freedict/lat-eng/lat-eng/lat-eng.tei", "lat-eng.tei"),
            ("build/freedict/lat-eng/lat-eng/README", "README"),
            ("build/freedict/lat-eng/lat-eng/COPYING", "COPYING"),
            ("build/freedict/lat-eng/lat-eng/AUTHORS", "AUTHORS"),
            ("build/freedict/lat-eng/lat-eng/ChangeLog", "ChangeLog"),
            ("build/freedict/lat-eng/lat-eng/NEWS", "NEWS"),
        ],
        "notes": "Tier B, download-only, omitted from store builds. Raw FreeDict .src.tar.xz, extracted TEI and source metadata mirrored; imported TEI has 2305 entries. Pack packs/freedict-lat-eng.folio.gz is built by tool/freedict_pack.dart.",
    },
    "gesenius-buhl": {
        "title": "Gesenius–Buhl, Hebräisches und aramäisches Handwörterbuch über das Alte Testament (17th ed., 1915), RBT German and English JSONL",
        "language": "hbo",
        "tier": "A",
        "licence": "CC-BY-4.0",
        "attribution": "Wilhelm Gesenius and Frants Buhl, Hebräisches und aramäisches Handwörterbuch über das Alte Testament, 17th ed. (Leipzig 1915). Digitization, transcription and English AI translation by the Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0.",
        "source": "https://github.com/matt1260/rbt-hebrew-lexicons/releases/tag/v2.0.0",
        "revision": "v2.0.0 (2026-12-26); gesenius_buhl.jsonl.gz SHA-256 ba98505d38cb87295e8b94d602ff5c6d2a7aa6dfc78d07139661fde10d727723",
        "local_main": "build/rbt-hebrew/gesenius_buhl.jsonl.gz",
        "file": "gesenius_buhl.jsonl.gz",
        "name": "gesenius_buhl.jsonl.gz",
        "byte_length": 5821890,
        "sha256": "ba98505d38cb87295e8b94d602ff5c6d2a7aa6dfc78d07139661fde10d727723",
        "local_extra": [
            ("build/rbt-hebrew/rbt-hebrew-lexicons-jsonl.zip", "rbt-hebrew-lexicons-jsonl.zip"),
            ("build/rbt-hebrew/README.md", "README.md"),
            ("build/rbt-hebrew/LICENSE", "LICENSE"),
            ("build/rbt-hebrew/CITATION.cff", "CITATION.cff"),
            ("build/rbt-hebrew/manifest.json", "manifest.json"),
            ("build/rbt-hebrew/gesenius-buhl-de.xml", "gesenius-buhl-de.xml"),
            ("build/rbt-hebrew/gesenius-buhl-en.xml", "gesenius-buhl-en.xml"),
        ],
        "notes": "Tier A CC BY 4.0 dataset (printed dictionary public domain). Full RBT JSONL release zip and extracted gesenius_buhl.jsonl.gz mirrored verbatim, with README, LICENSE, CITATION, manifest and the CrispFolio TEI conversions generated by tool/gesenius_buhl.py. German text is AI-assisted transcription; English is RBT AI translation; check page scans before quoting. Packs packs/gesenius-buhl-de.folio.gz and packs/gesenius-buhl-en.folio.gz are separate.",
    },
    "thayer-grc": {
        "title": "Thayer's Greek-English Lexicon of the New Testament (1889), digitized",
        "language": "grc",
        "tier": "A",
        "licence": "CC0-1.0",
        "attribution": "Joseph Henry Thayer, A Greek-English Lexicon of the New Testament (1889), public domain; digitization by Nigel M. Sipa and contributors, CC0 1.0",
        "repository": "nigelmsipa/thayers-greek-lexicon-dataset",
        "revision": "e4a42b1cea86c3cb592b3e87c350fac6e9c46b13",
        "file": "data/thayer_lexicon.jsonl",
        "name": "thayer_lexicon.jsonl",
        "byte_length": 15789792,
        "sha256": "837eceefc48f1a05b0f6aa031214c4c675536f3e4bfa0ea2b00dae1c22675526",
        "extra": [("README.md", "README.md")],
        "local_extra": [("tool/thayer_review.json", "thayer_review.json")],
    },
    "elyot-1538": {
        "title": "The Dictionary of Sir Thomas Elyot (1538), EEBO-TCP transcription",
        "language": "la",
        "tier": "A",
        "licence": "CC0-1.0",
        "attribution": "Sir Thomas Elyot, The Dictionary of syr Thomas Eliot knyght (1538); Text Creation Partnership EEBO-TCP A21313 transcription, CC0 1.0",
        "repository": "textcreationpartnership/A21313",
        "revision": "689a801203c938ac3384beca6c745b5fbbdf1fe5",
        "file": "A21313.xml",
        "byte_length": 4289921,
        "sha256": "b2b6b3eecc22041770e30b8156306e84b1ea9f74ed22364468385815ee4919dc",
    },
    "elementary-lewis": {
        "title": "An Elementary Latin Dictionary (1890), Perseus TEI",
        "language": "la",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Charlton T. Lewis, An Elementary Latin Dictionary (New York 1890); Perseus Digital Library, CC BY-SA 4.0",
        "repository": "PerseusDL/lexica",
        "revision": "1c34cdf756c63cf37db61bd366d733431dbd7aa0",
        "file": "CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml",
        "name": "elementary-lewis.xml",
        "byte_length": 14537285,
        "sha256": "f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e",
        "extra": [("README.md", "README.md")],
    },
    "autenrieth": {
        "title": "Autenrieth, A Homeric Dictionary for Schools and Colleges (1891), Perseus/Alpheios TEI",
        "language": "grc",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Georg Autenrieth, A Homeric Dictionary for Schools and Colleges (New York: Harper and Brothers, 1891); TEI from the Perseus Digital Library, converted by the Alpheios Project, CC BY-SA 4.0",
        "repository": "alpheios-project/aut",
        "revision": "7c6322e1f7a9cca9c40f9ac9c12c844893744d79",
        "file": "db/lexica/grc/aut/uautenrieth.xml",
        "name": "uautenrieth.xml",
        "byte_length": 4286227,
        "sha256": "c08cd0fc2880328ae82bf04c9f62d7bec4cc39b63f7c2ec26a4bb0ef3c27e960",
        "notes": "Alpheios holds the Perseus dictionary TEI; the repository has no standalone LICENSE file, so Perseus's CC BY-SA 4.0 terms are recorded with the attribution.",
    },
    "sophocles": {
        "title": "E. A. Sophocles, A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100) (New York, 1887; memorial edition 1914)",
        "language": "grc",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "E. A. Sophocles, A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100) (New York: Charles Scribner's Sons, 1887; memorial edition 1914), public domain; OCR/TEI by the Ionian University Sophocles Lexicon project, taken from open-greek/dilemma@6e56044; compiled by PatristicTextArchive/pta_lexika@7697f2df.",
        "repository": "PatristicTextArchive/pta_lexika",
        "revision": "7697f2df412ddd5386fc4902b13f50e702b34cba",
        "file": "Sophocles.json",
        "byte_length": 9631282,
        "sha256": "b920350c59ed427e393c8bd40b5902e95e6f3fe72c52e5bc417bc4071363a9f8",
        "extra": [("README.md", "README.md"), ("sources/README.md", "SOURCES_README.md")],
        "notes": "Underlying 1887 print and faithful OCR/TEI are public domain; the PTA repository has no standalone LICENSE file. Known machine OCR errors remain (e.g. ΤΙ for II in references); verification against scans is a follow-up.",
    },
    "jastrow": {
        "title": "Marcus Jastrow, A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature (London: Luzac, 1903)",
        "language": "he",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "Marcus Jastrow, A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature (London: Luzac, 1903), public domain; digitized by Sefaria (Public Domain); print-collated 2026-12-31 against London 1903 scans (Internet Archive dictionaryoftarg01jastuoft and dictionaryoftarg02jastuoft)",
        "source": "https://www.sefaria.org/Jastrow",
        "revision": "Sefaria small dump generation 1798681000843629",
        "local_main": "build/dictionaries/Jastrow-1903.xml",
        "file": "Jastrow-1903.xml",
        "byte_length": 22927222,
        "sha256": "055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b",
        "local_extra": [
            ("build/dictionaries/Jastrow-1903-collated.xml", "Jastrow-1903-collated.xml"),
            ("tool/jastrow/collation.json", "collation.json"),
            ("tool/jastrow/README.md", "README.md"),
        ],
        "notes": "Jastrow-1903.xml is the unchanged Sefaria snapshot conversion (32,512 ordered entries). Jastrow-1903-collated.xml applies tool/jastrow/collate.py using collation.json; six entries were checked against the London 1903 print scans, with two printed definitions recovered, two equivalences verified, and two bare printed headings documented without manufactured glosses.",
    },
    "ramminger-nlw": {
        "title": "Neulateinische Wortliste — Latin of Europe 1300–1600, German definitions",
        "language": "la",
        "tier": "B",
        "licence": "CC-BY-NC-SA-4.0",
        "attribution": "Johann Ramminger, Neulateinische Wortliste (NLW), data provided by the author; RDF conversion by Federica Iurescia, Eleonora Litta, Marco Passarotti, Matteo Pellegrini, Giovanni Moretti and Paolo Ruffolo (CIRCSE, Università Cattolica del Sacro Cuore / LiLa), CC BY-NC-SA 4.0",
        "repository": "CIRCSE/NeulateinischeWortliste",
        "revision": "b71eea21453af951dc0d91db6d4adbd08c8bff21",
        "file": "ttl/NLW.ttl",
        "name": "NLW.ttl",
        "byte_length": 45793720,
        "sha256": "e9a6eff5cf0da081c620778bdb3812a059c872e66ac8d6c4a24de302248f640b",
        "extra": [("README.md", "README.md")],
        "local_extra": [("build/lexicon-raw/nlw.jsonl", "nlw.jsonl")],
        "notes": "RDF metadata dct:license points to Wikidata Q42553662 = CC BY-NC-SA 4.0; README has conflicting badge/link text (BY-NC-SA 3.0 badge, BY-SA 4.0 sentence), so the stricter CC BY-NC-SA 4.0 is recorded. nlw.jsonl is generated by tool/import_ramminger.py from the raw TTL.",
    },
    "wikt-enm": {
        "title": "Wiktionary Middle English → English (kaikki/Wiktextract export)",
        "language": "enm",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20English/kaikki.org-dictionary-MiddleEnglish.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20English/kaikki.org-dictionary-MiddleEnglish.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleEnglish.jsonl.gz",
        "name": "wikt-enm.jsonl.gz",
        "byte_length": 8320451,
        "sha256": "e01228e2232a73f3f36e01272abd3a50a35507cc784e6a7be6c3d0b01360eed4",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-enm.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-dum": {
        "title": "Wiktionary Middle Dutch → English (kaikki/Wiktextract export)",
        "language": "dum",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20Dutch/kaikki.org-dictionary-MiddleDutch.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20Dutch/kaikki.org-dictionary-MiddleDutch.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleDutch.jsonl.gz",
        "name": "wikt-dum.jsonl.gz",
        "byte_length": 705874,
        "sha256": "850dedc9390db3914524e56fb060345ec14a5885a96161ea2a221ba2c8d8ad72",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-dum.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-el": {
        "title": "Wiktionary Modern Greek → English (kaikki/Wiktextract export)",
        "language": "el",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Greek/kaikki.org-dictionary-Greek.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Greek/kaikki.org-dictionary-Greek.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Greek.jsonl.gz",
        "name": "wikt-el.jsonl.gz",
        "byte_length": 25208708,
        "sha256": "cbf73c15005e143c496dc46c155a593e8d59880ef2059761d26e89fe2f96ff25",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-el.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-pi": {
        "title": "Wiktionary Pali → English (kaikki/Wiktextract export)",
        "language": "pi",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Pali/kaikki.org-dictionary-Pali.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Pali/kaikki.org-dictionary-Pali.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Pali.jsonl.gz",
        "name": "wikt-pi.jsonl.gz",
        "byte_length": 3372700,
        "sha256": "4bbc9a54511c1fa81361dd816dd6b956540630a3a5481d4556445cfeb273cb35",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-pi.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "qamus-ilc-pilot": {
        "title": "al-Qāmūs al-muḥīṭ — selected Arabic dictionary sections (ILC4CLARIN pilot)",
        "language": "ar",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Al-Fīrūzābādī, al-Qāmūs al-muḥīṭ; digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi, ILC4CLARIN ILC-98, ILC-110, ILC-115 and ILC-128; selected Arabic articles reformatted by CrispFolio without automatic translation links, CC BY-SA 4.0",
        "source": "https://hdl.handle.net/20.500.11752/ILC-97",
        "revision": "ILC4CLARIN reviewed sections ILC-98, ILC-110, ILC-115, ILC-128 (2026-12-31 digests)",
        "local_main": "build/dictionaries/qamus.xml",
        "file": "qamus.xml",
        "byte_length": 4021913 ,
        "sha256": "f0417bf19b20fd15db492b462c5d22f02712d9954fc25e880a9fafbf6a190588",
        "local_extra": [
            ("build/qamus-sources/98.zip", "sources/ILC-98.zip"),
            ("build/qamus-sources/110.zip", "sources/ILC-110.zip"),
            ("build/qamus-sources/115.zip", "sources/ILC-115.zip"),
            ("build/qamus-sources/128.zip", "sources/ILC-128.zip"),
        ],
        "notes": "Tier B share-alike, download-only, omitted from store builds. qamus.xml is generated by tool/qamus.py from the four pinned raw ZIPs; the separate pack packs/qamus-ilc-pilot.folio.gz is built by tool/qamus_pack.dart. Automatic translation links are omitted; counts include homographs and incomplete XML records are skipped.",
    },
    "wikt-ang": {
        "title": "Wiktionary Old English → English (kaikki/Wiktextract export)",
        "language": "ang",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20English/kaikki.org-dictionary-OldEnglish.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20English/kaikki.org-dictionary-OldEnglish.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldEnglish.jsonl.gz",
        "name": "wikt-ang.jsonl.gz",
        "byte_length": 14650323,
        "sha256": "11657ca6c6b78fc31d2cf329f0214449448310f546a0163e35386383a69576e9",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-ang.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-egy": {
        "title": "Wiktionary Egyptian → English (kaikki/Wiktextract export)",
        "language": "egy",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Egyptian/kaikki.org-dictionary-Egyptian.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Egyptian/kaikki.org-dictionary-Egyptian.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Egyptian.jsonl.gz",
        "name": "wikt-egy.jsonl.gz",
        "byte_length": 2085386,
        "sha256": "3aff6c122638760246970cf9ca20c2fbe8b5a1f53aa8e56e1a413fb9273e79ef",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-egy.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-peo": {
        "title": "Wiktionary Old Persian → English (kaikki/Wiktextract export)",
        "language": "peo",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Persian/kaikki.org-dictionary-OldPersian.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Persian/kaikki.org-dictionary-OldPersian.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldPersian.jsonl.gz",
        "name": "wikt-peo.jsonl.gz",
        "byte_length": 255929,
        "sha256": "3597816ed75fc19d84db960e5676d5cadde78b90b5baad38a3735a381aa64dae",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-peo.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-hit": {
        "title": "Wiktionary Hittite → English (kaikki/Wiktextract export)",
        "language": "hit",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Hittite/kaikki.org-dictionary-Hittite.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Hittite/kaikki.org-dictionary-Hittite.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Hittite.jsonl.gz",
        "name": "wikt-hit.jsonl.gz",
        "byte_length": 582554,
        "sha256": "8547a0385f8c3b80bf8688a44f722c26f514529b0572f37c5bd3383a186afbce",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-hit.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-sga": {
        "title": "Wiktionary Old Irish → English (kaikki/Wiktextract export)",
        "language": "sga",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Irish/kaikki.org-dictionary-OldIrish.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Irish/kaikki.org-dictionary-OldIrish.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldIrish.jsonl.gz",
        "name": "wikt-sga.jsonl.gz",
        "byte_length": 2756631,
        "sha256": "da5f7e93a4147d787890cba9fe862f84a7f964bfa8534e146d4481a8bd3df828",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-sga.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-osx": {
        "title": "Wiktionary Old Saxon → English (kaikki/Wiktextract export)",
        "language": "osx",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Saxon/kaikki.org-dictionary-OldSaxon.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Saxon/kaikki.org-dictionary-OldSaxon.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldSaxon.jsonl.gz",
        "name": "wikt-osx.jsonl.gz",
        "byte_length": 791437,
        "sha256": "056d855295860fea5409a25d7637d1c135c3d3f65e79883c3a249df1c9285ce1",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-osx.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-cu": {
        "title": "Wiktionary Old Church Slavonic → English (kaikki/Wiktextract export)",
        "language": "cu",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Church%20Slavonic/kaikki.org-dictionary-OldChurchSlavonic.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Church%20Slavonic/kaikki.org-dictionary-OldChurchSlavonic.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldChurchSlavonic.jsonl.gz",
        "name": "wikt-cu.jsonl.gz",
        "byte_length": 4445214,
        "sha256": "e8a44371b20e7cafbfb7dfbda9a84471405ba2e89373c1d53fee303e2711dc4e",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-cu.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-orv": {
        "title": "Wiktionary Old East Slavic → English (kaikki/Wiktextract export)",
        "language": "orv",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20East%20Slavic/kaikki.org-dictionary-OldEastSlavic.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20East%20Slavic/kaikki.org-dictionary-OldEastSlavic.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldEastSlavic.jsonl.gz",
        "name": "wikt-orv.jsonl.gz",
        "byte_length": 643971,
        "sha256": "fc0e9a5b68bccdb721615277129ccb07ddfa61fbf5a301c5c497f60a37bde496",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-orv.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-pro": {
        "title": "Wiktionary Old Occitan → English (kaikki/Wiktextract export)",
        "language": "pro",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Occitan/kaikki.org-dictionary-OldOccitan.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Occitan/kaikki.org-dictionary-OldOccitan.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldOccitan.jsonl.gz",
        "name": "wikt-pro.jsonl.gz",
        "byte_length": 158936,
        "sha256": "45188c8581c71210f943f0f65f07f7b211d6e61273853914f9fc4e009979928c",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-pro.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-mga": {
        "title": "Wiktionary Middle Irish → English (kaikki/Wiktextract export)",
        "language": "mga",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20Irish/kaikki.org-dictionary-MiddleIrish.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20Irish/kaikki.org-dictionary-MiddleIrish.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleIrish.jsonl.gz",
        "name": "wikt-mga.jsonl.gz",
        "byte_length": 192205,
        "sha256": "2bc3ce1bd2fc15a05eaba371ca2a1e361cce5175fc2b68f25208861f49ab1ec6",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-mga.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-wlm": {
        "title": "Wiktionary Middle Welsh → English (kaikki/Wiktextract export)",
        "language": "wlm",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20Welsh/kaikki.org-dictionary-MiddleWelsh.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20Welsh/kaikki.org-dictionary-MiddleWelsh.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleWelsh.jsonl.gz",
        "name": "wikt-wlm.jsonl.gz",
        "byte_length": 263900,
        "sha256": "e9094fe070374722d43d4514a8a6ac1e9107a9bcb1e7bbfc8bfc11c6166bf1e2",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-wlm.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-nci": {
        "title": "Wiktionary Classical Nahuatl → English (kaikki/Wiktextract export)",
        "language": "nci",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Classical%20Nahuatl/kaikki.org-dictionary-ClassicalNahuatl.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Classical%20Nahuatl/kaikki.org-dictionary-ClassicalNahuatl.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-ClassicalNahuatl.jsonl.gz",
        "name": "wikt-nci.jsonl.gz",
        "byte_length": 905552,
        "sha256": "9af5261b4040cd5856562ef69750a58f6e3f241b9bbd356ffef0035f21bdd8c4",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-nci.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-got": {
        "title": "Wiktionary Gothic → English (kaikki/Wiktextract export)",
        "language": "got",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Gothic/kaikki.org-dictionary-Gothic.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Gothic/kaikki.org-dictionary-Gothic.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Gothic.jsonl.gz",
        "name": "wikt-got.jsonl.gz",
        "byte_length": 4566798,
        "sha256": "0119b06123b0f663a7d7910e392fa18b2ce723b01113acbd23bd1088ca45d477",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-got.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-non": {
        "title": "Wiktionary Old Norse → English (kaikki/Wiktextract export)",
        "language": "non",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Norse/kaikki.org-dictionary-OldNorse.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Norse/kaikki.org-dictionary-OldNorse.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldNorse.jsonl.gz",
        "name": "wikt-non.jsonl.gz",
        "byte_length": 4391924,
        "sha256": "ac9074feab199424c751c42ad6fa7725fff513d1e6deafa67fb8f91fd0b959ea",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-non.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-fro": {
        "title": "Wiktionary Old French → English (kaikki/Wiktextract export)",
        "language": "fro",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20French/kaikki.org-dictionary-OldFrench.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20French/kaikki.org-dictionary-OldFrench.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldFrench.jsonl.gz",
        "name": "wikt-fro.jsonl.gz",
        "byte_length": 3717253,
        "sha256": "b440285db09798ee3970f8540fca5cb53fb220e587e4386afddd4242cfc90578",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-fro.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-frm": {
        "title": "Wiktionary Middle French → English (kaikki/Wiktextract export)",
        "language": "frm",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20French/kaikki.org-dictionary-MiddleFrench.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20French/kaikki.org-dictionary-MiddleFrench.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleFrench.jsonl.gz",
        "name": "wikt-frm.jsonl.gz",
        "byte_length": 1465224,
        "sha256": "4b6a02bcd8300e410842fe395b68b6ea0eda6f7f98a162fb4c41bb6e8e66cda7",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-frm.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-akk": {
        "title": "Wiktionary Akkadian → English (kaikki/Wiktextract export)",
        "language": "akk",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Akkadian/kaikki.org-dictionary-Akkadian.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Akkadian/kaikki.org-dictionary-Akkadian.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Akkadian.jsonl.gz",
        "name": "wikt-akk.jsonl.gz",
        "byte_length": 454941,
        "sha256": "eb788326ac16df24fe9bd1b9e393f69d14ec769abb670168638450e6914935aa",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-akk.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-sux": {
        "title": "Wiktionary Sumerian → English (kaikki/Wiktextract export)",
        "language": "sux",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Sumerian/kaikki.org-dictionary-Sumerian.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Sumerian/kaikki.org-dictionary-Sumerian.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Sumerian.jsonl.gz",
        "name": "wikt-sux.jsonl.gz",
        "byte_length": 276321,
        "sha256": "09d46e80c60361cc937fcc4660b67c4a8198e33ea8d85323ab758392c76c6451",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-sux.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-uga": {
        "title": "Wiktionary Ugaritic → English (kaikki/Wiktextract export)",
        "language": "uga",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Ugaritic/kaikki.org-dictionary-Ugaritic.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Ugaritic/kaikki.org-dictionary-Ugaritic.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Ugaritic.jsonl.gz",
        "name": "wikt-uga.jsonl.gz",
        "byte_length": 195100,
        "sha256": "a76e91f1b44f0dbfb915742803d176ee61addf86cf25185b38be253c16945d20",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-uga.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-sa": {
        "title": "Wiktionary Sanskrit → English (kaikki/Wiktextract export)",
        "language": "sa",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Sanskrit/kaikki.org-dictionary-Sanskrit.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Sanskrit/kaikki.org-dictionary-Sanskrit.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Sanskrit.jsonl.gz",
        "name": "wikt-sa.jsonl.gz",
        "byte_length": 16250755,
        "sha256": "4b3c033ca581e199c47018d0db9e1c4490a368e2763ded22065c25d0879bdd86",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-sa.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def fetch(url: str) -> bytes:
    req = Request(url, headers={"User-Agent": "CrispFolio-lexicon-mirror/1.0"})
    with urlopen(req, timeout=120) as r:
        return r.read()


def stage_one(key: str, meta: dict) -> list[tuple[str, bytes]]:
    if meta.get("local_main"):
        data = (ROOT / meta["local_main"]).read_bytes()
    elif meta.get("url"):
        data = fetch(meta["url"])
    else:
        raw_url = f"https://raw.githubusercontent.com/{meta['repository']}/{meta['revision']}/{meta['file']}"
        data = fetch(raw_url)
    if len(data) != meta["byte_length"] or sha(data) != meta["sha256"]:
        raise SystemExit(f"{key}: source bytes differ from pin")
    # Use the clean id as folder, not repository login, so paths are stable and readable.
    folder = f"lexicons/{meta['tier'].lower()}/{key}"
    source_name = meta.get("name", meta["file"])
    files = [(f"{folder}/{source_name}", data)]
    for remote_name, local_name in meta.get("extra", []):
        url = f"https://raw.githubusercontent.com/{meta['repository']}/{meta['revision']}/{remote_name}"
        files.append((f"{folder}/{local_name}", fetch(url)))
    derived = []
    for local_path, name in meta.get("local_extra", []):
        payload = (ROOT / local_path).read_bytes()
        path = f"{folder}/{name}"
        files.append((path, payload))
        derived.append({"path": path, "bytes": len(payload), "sha256": sha(payload)})
    source = meta.get("source") or meta.get("url") or f"https://github.com/{meta['repository']}"
    record = {
        "id": key,
        "title": meta["title"],
        "language": meta["language"],
        "tier": meta["tier"],
        "licence": meta["licence"],
        "attribution": meta["attribution"],
        "source": source,
        "revision": meta["revision"],
        "upstream_file": meta["file"],
        "path": f"{folder}/{source_name}",
        "bytes": len(data),
        "sha256": meta["sha256"],
        "checked": "2026-12-31",
        "warnings": {
            "thayer-grc": "Automated OCR extraction marked review_status needs_review; verify entries against the 1889 print before treating as critical text.",
        }.get(key, ""),
        **({"notes": meta["notes"]} if meta.get("notes") else {}),
        **({"derived": derived} if derived else {}),
    }
    files.append((f"{folder}/metadata.json", (json.dumps(record, ensure_ascii=False, indent=2) + "\n").encode()))
    for path, payload in files:
        out = STAGE / path
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(payload)
    return files


def publish(files: list[tuple[str, bytes]], receipt_path: Path) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set")
    api = HfApi(token=token)
    parent = api.dataset_info(REPO).sha
    ops = []
    missing = []
    for path, data in files:
        try:
            local = hf_hub_download(
                REPO, path, repo_type="dataset", revision=parent, token=token,
                local_dir=str(STAGE / ".remote" / parent),
            )
        except Exception:
            missing.append((path, data))
            continue
        existing = Path(local).read_bytes()
        if existing != data:
            raise SystemExit(f"refusing to replace differing remote payload {path}")
    if missing:
        for path, data in missing:
            ops.append(CommitOperationAdd(path, data))
        commit = api.create_commit(
            repo_id=REPO, operations=ops, repo_type="dataset", parent_commit=parent,
            commit_message=f"Add {len(ops)} verified dictionary source files",
        )
        revision = commit.oid
        for path, data in missing:
            got = Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=token, local_dir=str(STAGE / ".verify" / revision))).read_bytes()
            if got != data:
                raise SystemExit(f"read-back mismatch: {path}")
    else:
        revision = parent
    old_files = {}
    if receipt_path.exists():
        try:
            old_files = json.loads(receipt_path.read_text(encoding="utf-8")).get("files", {})
        except Exception:
            old_files = {}
    merged_files = dict(old_files)
    merged_files.update({path: {"bytes": len(data), "sha256": sha(data)} for path, data in files})
    receipt = {
        "revision": revision,
        "parent": parent,
        "checked": "2026-12-31",
        "files": {path: merged_files[path] for path in sorted(merged_files)},
    }
    receipt_path.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--only", nargs="*", choices=sorted(SOURCES), default=sorted(SOURCES))
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()
    files: list[tuple[str, bytes]] = []
    for key in args.only:
        files += stage_one(key, SOURCES[key])
        print(f"staged {key}: {len(files)} files")
    if args.publish:
        print("published", publish(files, RECEIPT))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
